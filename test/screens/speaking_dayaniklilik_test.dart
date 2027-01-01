import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/ekran_acik.dart';
import 'package:yeni_english/core/konusma_istemi.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/speaking_modulu.dart';

import 'sahte_konusma_tanima.dart';

/// Voice Studio dayanıklılık testleri: uzun sohbet, yarıda kapanan uygulama, arka plana geçiş.
/// Sesli okuma ve konuşma tanıma sahte kanallardır; Claude yerine sahte bir istemci yanıt verir.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final List<MethodCall> ttsCagrilari = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // Claude'a giden isteklerin gövdeleri.
  final List<Map<String, dynamic>> istekler = [];

  setUp(() {
    ttsCagrilari.clear();
    istekler.clear();
    SharedPreferences.setMockInitialValues({});
    mesajci.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return cagri.method == 'getVoices' ? <dynamic>[] : 1;
    });
  });

  tearDown(() {
    mesajci.setMockMethodCallHandler(ttsKanali, null);
  });

  http.Response metinYaniti(String yazi) => http.Response.bytes(
        utf8.encode(jsonEncode({
          'content': [
            {'type': 'text', 'text': yazi}
          ]
        })),
        200,
        headers: {'content-type': 'application/json'},
      );

  /// Her isteğe [yanit] ile karşılık veren Claude; [yanit] isteğin sırasını (1, 2, ...) alır.
  ClaudeServisi sahteClaude([FutureOr<http.Response> Function(int sira)? yanit]) => ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          istekler.add(jsonDecode(istek.body) as Map<String, dynamic>);
          return yanit == null ? metinYaniti('Reply ${istekler.length}.') : await yanit(istekler.length);
        }),
      );

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, ClaudeServisi claude, {Size boyut = const Size(1080, 2400)}) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: claude)));
    await bekle(tester);
  }

  Future<void> konuSec(WidgetTester tester, String konu) async {
    await tester.tap(find.text(konu));
    await bekle(tester);
  }

  Future<void> yazVeGonder(WidgetTester tester, String metin) async {
    await tester.enterText(find.byType(TextField), metin);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await bekle(tester);
  }

  /// [uzunluk] girişli (gizli başlatma mesajı dahil) kayıtlı bir sohbet.
  String kayitliSohbet(int uzunluk, {String konu = 'Party Stories'}) => jsonEncode([
        {
          'konu': konu,
          'mod': 'classic',
          'seviye': 'B1',
          'sistem': 'sistem',
          'mesajlar': <Map<String, String>>[],
          'gecmis': [
            for (var i = 0; i < uzunluk; i++) {'role': i.isEven ? 'user' : 'assistant', 'content': 'eski mesaj $i'},
          ],
        }
      ]);

  Future<void> kayitliSohbetiAc(WidgetTester tester, String konu) async {
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await bekle(tester);
    await tester.tap(find.text(konu));
    await bekle(tester);
  }

  group('Claude\'a giden geçmiş', () {
    testWidgets('uzun sohbette yalnızca son mesajlar gider; ilk mesaj user, roller sırayla', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(60)});
      await ekraniAc(tester, sahteClaude());
      await kayitliSohbetiAc(tester, 'Party Stories');

      await yazVeGonder(tester, 'My new sentence.');

      final List<dynamic> giden = istekler.single['messages'] as List<dynamic>;
      expect(giden.length, lessThanOrEqualTo(gonderilenGecmisSiniri));
      expect(giden.first['role'], 'user');
      expect(giden.last, {'role': 'user', 'content': 'My new sentence.'});
      for (var i = 1; i < giden.length; i++) {
        expect(giden[i]['role'], isNot(giden[i - 1]['role']), reason: '$i. mesajın rolü öncekiyle aynı');
      }
      // Sohbetin en eski mesajları istekte yoktur.
      expect(giden.map((m) => m['content']), isNot(contains('eski mesaj 1')));
      // Uzun sohbette de yeni yanıt ekranda görünür.
      expect(find.text('Reply 1.'), findsOneWidget);
    });

    testWidgets('öğretmen yanıtı beklenirken ikinci mesaj gönderilemez', (tester) async {
      final Completer<http.Response> bekleyen = Completer<http.Response>();
      await ekraniAc(tester, sahteClaude((_) => bekleyen.future));
      await konuSec(tester, 'Small Talk');

      await yazVeGonder(tester, 'First message.');
      expect(istekler.length, 1);

      // Yanıt beklenirken kutuya yazılsa da gönder düğmesi çıkmaz, mikrofon dinlemeye geçmez.
      await tester.enterText(find.byType(TextField), 'Second message.');
      await tester.pump();
      expect(find.byIcon(Icons.send_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(istekler.length, 1);

      bekleyen.complete(metinYaniti('Here I am.'));
      await bekle(tester);
      expect(find.text('Here I am.'), findsOneWidget);
      // Yanıt gelince yazılan mesaj gönderilebilir.
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });
  });

  group('konuşmanın saklanması', () {
    Future<List<dynamic>> kayitlar() async {
      final prefs = await SharedPreferences.getInstance();
      final String? ham = prefs.getString('konusmaKayitlari');
      return ham == null ? <dynamic>[] : jsonDecode(ham) as List<dynamic>;
    }

    testWidgets('her öğretmen yanıtından sonra saklanır; ekrandan çıkmak gerekmez', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      expect(await kayitlar(), isEmpty, reason: 'yalnızca açılış cümlesi olan sohbet saklanmaz');

      await yazVeGonder(tester, 'I like football.');
      // Ekran hâlâ açık: uygulama şimdi kapansa da konuşma cihazdadır.
      final ilk = await kayitlar();
      expect(ilk.length, 1);
      expect(ilk.single['konu'], 'Small Talk');
      expect((ilk.single['gecmis'] as List).last, {'role': 'assistant', 'content': 'Reply 1.'});
    });

    testWidgets('aynı sohbet iki kez kaydedilmez: yanıtlar ve çıkış tek kaydı günceller', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');

      await yazVeGonder(tester, 'First.');
      await yazVeGonder(tester, 'Second.');
      expect((await kayitlar()).length, 1);
      expect(((await kayitlar()).single['gecmis'] as List).length, 6);

      // Konu ekranına dönüp ekrandan çıkınca da kayıt tektir.
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
      final son = await kayitlar();
      expect(son.length, 1);
      expect((son.single['gecmis'] as List).last, {'role': 'assistant', 'content': 'Reply 2.'});
    });

    testWidgets('yeni sohbete geçince önceki sohbet bir kez kalır, yenisi ayrı kaydedilir', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First.');

      // Yeni sohbet düğmesi (aynı konu, yeni konuşma).
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await bekle(tester);
      expect((await kayitlar()).length, 1);

      await yazVeGonder(tester, 'Another start.');
      final son = await kayitlar();
      expect(son.length, 2);
      expect((son[0]['gecmis'] as List).last['content'], 'Reply 1.');
      expect((son[1]['gecmis'] as List)[2]['content'], 'Another start.');
    });

    testWidgets('açılan kayıtlı sohbet listeden silinmez; sürdükçe aynı kayıt güncellenir', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(4)});
      await ekraniAc(tester, sahteClaude());
      await kayitliSohbetiAc(tester, 'Party Stories');

      // Sohbet açılır açılmaz uygulama kapansa da kayıt yerindedir.
      final acilinca = await kayitlar();
      expect(acilinca.length, 1);
      expect((acilinca.single['gecmis'] as List).length, 4);

      await yazVeGonder(tester, 'My friends.');
      final son = await kayitlar();
      expect(son.length, 1);
      expect((son.single['gecmis'] as List).length, 6);
      expect((son.single['gecmis'] as List).last, {'role': 'assistant', 'content': 'Reply 1.'});
    });

    testWidgets('yanıt alınamayan mesaj kaydı bozmaz', (tester) async {
      await ekraniAc(tester, sahteClaude((sira) => sira == 2 ? http.Response('{}', 500) : metinYaniti('Reply $sira.')));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First.');
      await yazVeGonder(tester, 'This one fails.');

      final son = await kayitlar();
      expect(son.length, 1);
      expect((son.single['gecmis'] as List).length, 4);
      expect((son.single['gecmis'] as List).last, {'role': 'assistant', 'content': 'Reply 1.'});
    });
  });

  group('yarıda kesilen yanıt (token sınırı)', () {
    http.Response kesikYanit(String yazi) => http.Response.bytes(
          utf8.encode(jsonEncode({
            'stop_reason': 'max_tokens',
            'content': [
              {'type': 'text', 'text': yazi}
            ]
          })),
          200,
          headers: {'content-type': 'application/json'},
        );

    Iterable<String> okunanlar() =>
        ttsCagrilari.where((c) => c.method == 'speak').map((c) => c.arguments.toString());

    testWidgets('son tam cümlesinde kesilir: yarım cümle okunmaz, saklanmaz, sonraki isteğe gitmez', (tester) async {
      await ekraniAc(
        tester,
        sahteClaude((sira) => sira == 1 ? kesikYanit('Nice try! You should say I went to the') : metinYaniti('Ok.')),
      );
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed to school.');

      expect(find.text('Nice try!'), findsOneWidget);
      expect(find.textContaining('You should say'), findsNothing);
      expect(okunanlar().last, 'Nice try!');
      final prefs = await SharedPreferences.getInstance();
      final String kayit = prefs.getString('konusmaKayitlari')!;
      expect(kayit, contains('Nice try!'));
      expect(kayit, isNot(contains('You should say')));

      await yazVeGonder(tester, 'Thanks.');
      final List<dynamic> giden = istekler.last['messages'] as List<dynamic>;
      expect(giden[giden.length - 2], {'role': 'assistant', 'content': 'Nice try!'});
    });

    testWidgets('hiç tam cümle yoksa hata balonu çıkar: okunmaz, saklanmaz, geçmişe girmez', (tester) async {
      await ekraniAc(
        tester,
        sahteClaude((sira) => sira == 1 ? kesikYanit('You should say I went to the') : metinYaniti('Ok.')),
      );
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed to school.');

      expect(find.text(ClaudeServisi.yanitKesildiMesaji), findsOneWidget);
      expect(find.textContaining('You should say'), findsNothing);
      expect(okunanlar().length, 1, reason: 'yalnızca açılış cümlesi okunmuş olmalı');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('konusmaKayitlari'), isNull);

      // Yanıtsız kalan mesaj geçmişten çıkar; sonraki istekte ne o ne yarım yanıt vardır.
      await yazVeGonder(tester, 'Thanks.');
      final List<dynamic> giden = istekler.last['messages'] as List<dynamic>;
      expect(giden.length, 3);
      expect(giden.map((m) => m['content']), isNot(contains('I goed to school.')));
      expect(giden.last, {'role': 'user', 'content': 'Thanks.'});
    });

    testWidgets('kesilen çeviri gösterilmez ve saklanmaz; uyarı çıkar, yeniden istenebilir', (tester) async {
      await ekraniAc(tester, sahteClaude((sira) => sira == 1 ? kesikYanit('Merhaba! Bugün') : metinYaniti('Merhaba!')));
      await konuSec(tester, 'Small Talk');

      await tester.tap(find.text('Translate'));
      await bekle(tester);
      expect(find.textContaining('Merhaba'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.yanitKesildiMesaji), findsOneWidget);

      // Yarım çeviri saklanmadığı için ikinci dokunuş yeni bir istek yapar.
      await tester.tap(find.text('Translate'));
      await bekle(tester);
      expect(istekler.length, 2);
      expect(find.textContaining('Merhaba!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('kesilen ipucu penceresi açılmaz, uyarı çıkar', (tester) async {
      await ekraniAc(tester, sahteClaude((_) => kesikYanit('• I am fine.\n• Not')));
      await konuSec(tester, 'Small Talk');

      await tester.tap(find.byIcon(Icons.lightbulb_rounded));
      await bekle(tester);

      expect(find.text('You can say:'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.yanitKesildiMesaji), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('ekrandan çıkış ve arka plan', () {
    // Telefondaki sıra: resumed -> inactive -> hidden -> paused ve tersi. Ara durumlar
    // atlanmaz; framework geçersiz geçişte hata verir.
    const List<AppLifecycleState> sira = [
      AppLifecycleState.resumed,
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    AppLifecycleState simdiki = AppLifecycleState.resumed;

    void gecis(WidgetTester tester, AppLifecycleState hedef) {
      final int yon = sira.indexOf(hedef) > sira.indexOf(simdiki) ? 1 : -1;
      while (simdiki != hedef) {
        simdiki = sira[sira.indexOf(simdiki) + yon];
        tester.binding.handleAppLifecycleStateChanged(simdiki);
      }
    }

    Future<void> durum(WidgetTester tester, AppLifecycleState yeni) async {
      gecis(tester, yeni);
      await bekle(tester);
    }

    // Sonraki testler uygulamayı önde bulsun.
    void ondeBitir(WidgetTester tester) => addTearDown(() => gecis(tester, AppLifecycleState.resumed));

    Iterable<String> okunanlar() =>
        ttsCagrilari.where((c) => c.method == 'speak').map((c) => c.arguments.toString());

    testWidgets('kısa odak kaybında (inactive: bildirim perdesi, izin penceresi) dinleme ve ses kesilmez',
        (tester) async {
      ondeBitir(tester);
      final tanima = stt.SpeechToText.withMethodChannel();
      final kanal = SahteKonusmaKanali()..kur();
      addTearDown(kanal.kaldir);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[1],
        home: KonusmaPratigiEkrani(konusmaTanima: tanima, claude: sahteClaude()),
      ));
      await bekle(tester);
      await konuSec(tester, 'Small Talk');
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);
      expect(kanal.dinliyor, isTrue);
      ttsCagrilari.clear();

      await durum(tester, AppLifecycleState.inactive);
      expect(kanal.dinliyor, isTrue, reason: 'perde açılınca mikrofon kapanmamalı');
      expect(kanal.sayi('cancel'), 0);
      expect(ttsCagrilari.map((c) => c.method), isNot(contains('stop')), reason: 'öğretmenin sesi kesilmemeli');
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

      // Odak geri gelince de bir şey değişmez.
      await durum(tester, AppLifecycleState.resumed);
      expect(kanal.dinliyor, isTrue);
      expect(ttsCagrilari.map((c) => c.method), isNot(contains('stop')));

      // Gerçekten arka plana geçince (inactive -> hidden) mikrofon kapanır, öğretmen susar.
      await durum(tester, AppLifecycleState.hidden);
      expect(kanal.dinliyor, isFalse);
      expect(ttsCagrilari.map((c) => c.method), contains('stop'));

      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
    });

    testWidgets('kısa odak kaybı sırasında (inactive) gelen yanıt seslendirilir', (tester) async {
      ondeBitir(tester);
      final Completer<http.Response> bekleyen = Completer<http.Response>();
      await ekraniAc(tester, sahteClaude((_) => bekleyen.future));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First message.');
      expect(okunanlar().length, 1, reason: 'yalnızca açılış cümlesi okunmuş olmalı');

      await durum(tester, AppLifecycleState.inactive);
      bekleyen.complete(metinYaniti('Reply behind the shade.'));
      await bekle(tester);

      expect(okunanlar().last, 'Reply behind the shade.');
      expect(find.text('Reply behind the shade.'), findsOneWidget);
    });

    for (final AppLifecycleState arkaPlan in [AppLifecycleState.hidden, AppLifecycleState.paused]) {
      testWidgets('dinlerken uygulama arka plana geçince ($arkaPlan) mikrofon kapanır, söylenen gönderilmez',
          (tester) async {
        ondeBitir(tester);
        final tanima = stt.SpeechToText.withMethodChannel();
        final kanal = SahteKonusmaKanali()..kur();
        addTearDown(kanal.kaldir);
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: AppThemes.themes[1],
          home: KonusmaPratigiEkrani(konusmaTanima: tanima, claude: sahteClaude()),
        ));
        await bekle(tester);
        await konuSec(tester, 'Small Talk');

        await tester.tap(find.byIcon(Icons.mic_rounded));
        await bekle(tester);
        await kanal.soz('i like football');
        await tester.pump();
        expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
        expect(kanal.dinliyor, isTrue);

        await durum(tester, arkaPlan);
        expect(kanal.dinliyor, isFalse, reason: 'telefonun mikrofonu kapanmalı');
        expect(kanal.sayi('cancel'), 1);

        // Sessizlik süresi ve bekleyen işler dolsa da söylenen kendiliğinden gitmez.
        await tester.pump(const Duration(seconds: 5));
        expect(istekler, isEmpty, reason: 'arka planda duyulan Claude\'a gönderilmemeli');
        expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isNotEmpty,
            reason: 'söylenen yazı kutusunda kalmalı');

        // Geri gelince dinleme kendiliğinden başlamaz; düğme "dinliyor" görünüp kalmaz.
        // (Test ortamı arka plandayken ekranı çizmez; görünüm geri gelince denetlenir.)
        await durum(tester, AppLifecycleState.resumed);
        await tester.pump(const Duration(seconds: 5));
        expect(kanal.sayi('listen'), 1);
        expect(kanal.dinliyor, isFalse);
        expect(find.byIcon(Icons.stop_rounded), findsNothing);
        expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
        expect(istekler, isEmpty);

        await tester.pumpWidget(const SizedBox());
        await bekle(tester);
      });
    }

    testWidgets('uygulama arka plana geçince öğretmen susar', (tester) async {
      ondeBitir(tester);
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      ttsCagrilari.clear();

      await durum(tester, AppLifecycleState.paused);
      expect(ttsCagrilari.map((c) => c.method), contains('stop'));
    });

    testWidgets('arka plandayken gelen yanıt seslendirilmez ama sohbete yazılır ve saklanır', (tester) async {
      ondeBitir(tester);
      final Completer<http.Response> bekleyen = Completer<http.Response>();
      await ekraniAc(tester, sahteClaude((_) => bekleyen.future));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First message.');
      expect(okunanlar().length, 1, reason: 'yalnızca açılış cümlesi okunmuş olmalı');

      await durum(tester, AppLifecycleState.paused);
      bekleyen.complete(metinYaniti('Late reply.'));
      await bekle(tester);

      expect(okunanlar().length, 1, reason: 'arka planda gelen yanıt okunmamalı');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('konusmaKayitlari'), contains('Late reply.'));
      // Geri gelince yanıt sohbette yazılı durur; sonradan da okunmaz.
      await durum(tester, AppLifecycleState.resumed);
      expect(find.text('Late reply.'), findsOneWidget);
      expect(okunanlar().length, 1);
    });

    testWidgets('konu ekranına dönüldükten sonra gelen yanıt seslendirilmez', (tester) async {
      final Completer<http.Response> bekleyen = Completer<http.Response>();
      await ekraniAc(tester, sahteClaude((_) => bekleyen.future));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First message.');

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      expect(find.text('Discovery'), findsOneWidget);
      bekleyen.complete(metinYaniti('Late reply.'));
      await bekle(tester);

      expect(okunanlar().length, 1, reason: 'konu ekranındayken gelen yanıt okunmamalı');
      // Yanıt kaybolmaz: konuşma saklanmıştır.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('konusmaKayitlari'), contains('Late reply.'));
    });

    testWidgets('yan menüdeki Topic Library de öğretmeni susturur ve konu ekranına döner', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      ttsCagrilari.clear();

      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await bekle(tester);
      await tester.tap(find.text('Topic Library'));
      await bekle(tester);

      expect(find.text('Discovery'), findsOneWidget);
      expect(ttsCagrilari.map((c) => c.method), contains('stop'));
    });

    testWidgets('ekran kapanırken öğretmen susar ve mikrofon iptal edilir', (tester) async {
      final tanima = stt.SpeechToText.withMethodChannel();
      final kanal = SahteKonusmaKanali()..kur();
      addTearDown(kanal.kaldir);
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[1],
        home: KonusmaPratigiEkrani(konusmaTanima: tanima, claude: sahteClaude()),
      ));
      await bekle(tester);
      await konuSec(tester, 'Small Talk');
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);
      expect(kanal.dinliyor, isTrue);
      ttsCagrilari.clear();

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));

      expect(kanal.dinliyor, isFalse);
      expect(ttsCagrilari.map((c) => c.method), contains('stop'));
      expect(istekler, isEmpty);
    });
  });

  group('sohbet açıkken ekran açık tutulur', () {
    // Android tarafına giden "acikTut" çağrılarının değerleri, sırayla.
    final List<Object?> ekranCagrilari = [];

    setUp(() {
      ekranCagrilari.clear();
      mesajci.setMockMethodCallHandler(ekranKanali, (cagri) async {
        if (cagri.method == 'acikTut') ekranCagrilari.add(cagri.arguments);
        return null;
      });
    });

    tearDown(() => mesajci.setMockMethodCallHandler(ekranKanali, null));

    testWidgets('konu ekranında istenmez; sohbet açılınca açılır, konu ekranına dönünce kapanır', (tester) async {
      await ekraniAc(tester, sahteClaude());
      expect(ekranCagrilari, isEmpty, reason: 'konu ekranında ekran telefonun ayarıyla kapanmalı');

      await konuSec(tester, 'Small Talk');
      expect(ekranCagrilari, [true]);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      expect(find.text('Discovery'), findsOneWidget);
      expect(ekranCagrilari, [true, false]);
    });

    testWidgets('kayıtlı sohbet açılınca da açılır', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(4)});
      await ekraniAc(tester, sahteClaude());
      await kayitliSohbetiAc(tester, 'Party Stories');

      expect(ekranCagrilari, [true]);
    });

    testWidgets('sohbet açıkken ekrandan çıkılınca kapanır', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      expect(ekranCagrilari, [true]);

      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
      expect(ekranCagrilari.last, false);
    });
  });

  group('sohbet yeni mesajda en alta kayar', () {
    // Kısa bir telefon ekranı (400x640): birkaç mesaj listeyi doldurur. Test yazı tipi gerçeğinden
    // geniş olduğu için 360 genişlikte konu ekranının başlığı taşar; bu testin konusu değildir.
    const Size kucukEkran = Size(800, 1280);
    const String uzunYanit =
        'This is a long answer from the teacher so that a few messages are enough to fill the whole screen and more.';

    ScrollPosition liste(WidgetTester tester) => tester
        .state<ScrollableState>(find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first)
        .position;

    testWidgets('gönderilen mesaj ve gelen yanıt görünür kalır', (tester) async {
      await ekraniAc(tester, sahteClaude((sira) => metinYaniti('$uzunYanit $sira')), boyut: kucukEkran);
      await konuSec(tester, 'Small Talk');

      for (var i = 1; i <= 4; i++) {
        await yazVeGonder(tester, 'My message number $i.');
        expect(liste(tester).extentAfter, 0, reason: '$i. yanıttan sonra liste en altta olmalı');
        expect(find.text('$uzunYanit $i').hitTestable(), findsOneWidget, reason: '$i. yanıt görünmeli');
      }
      expect(liste(tester).maxScrollExtent, greaterThan(0), reason: 'liste ekrana sığmamalı');
    });

    testWidgets('yanıt beklenirken yazma göstergesi çıkınca gönderilen mesaj görünür kalır', (tester) async {
      Completer<http.Response>? bekleyen;
      await ekraniAc(
        tester,
        sahteClaude((sira) => sira <= 3 ? metinYaniti('$uzunYanit $sira') : (bekleyen = Completer<http.Response>()).future),
        boyut: kucukEkran,
      );
      await konuSec(tester, 'Small Talk');
      for (var i = 1; i <= 3; i++) {
        await yazVeGonder(tester, 'My message number $i.');
      }

      await yazVeGonder(tester, 'Waiting for you.');
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(liste(tester).extentAfter, 0);
      expect(find.text('Waiting for you.').hitTestable(), findsOneWidget);

      bekleyen!.complete(metinYaniti('Done.'));
      await bekle(tester);
      expect(find.text('Done.').hitTestable(), findsOneWidget);
    });

    testWidgets('kullanıcı yukarı kaydırmış okurken gelen yanıt listeyi aşağı çekmez', (tester) async {
      Completer<http.Response>? bekleyen;
      await ekraniAc(
        tester,
        sahteClaude((sira) => sira <= 3 ? metinYaniti('$uzunYanit $sira') : (bekleyen = Completer<http.Response>()).future),
        boyut: kucukEkran,
      );
      await konuSec(tester, 'Small Talk');
      for (var i = 1; i <= 3; i++) {
        await yazVeGonder(tester, 'My message number $i.');
      }
      await yazVeGonder(tester, 'Waiting for you.');

      // Yanıt beklenirken eski mesajlara bakmak için yukarı kaydırır.
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await bekle(tester);
      final double okunanYer = liste(tester).pixels;
      expect(liste(tester).extentAfter, greaterThan(200));

      bekleyen!.complete(metinYaniti('Late reply.'));
      await bekle(tester);
      expect(liste(tester).pixels, okunanYer, reason: 'okuyan kullanıcı zorla aşağı çekilmemeli');

      // Kendi mesajını gönderince liste yine en alta gelir.
      await yazVeGonder(tester, 'I am back.');
      expect(liste(tester).extentAfter, 0);

      // Liste yeniden en altta olduğu için sonraki yanıt yine izlenir.
      bekleyen!.complete(metinYaniti('Welcome back.'));
      await bekle(tester);
      expect(liste(tester).extentAfter, 0);
      expect(find.text('Welcome back.').hitTestable(), findsOneWidget);
    });

    testWidgets('klavye açılınca son mesaj klavyenin arkasında kalmaz', (tester) async {
      await ekraniAc(tester, sahteClaude((sira) => metinYaniti('$uzunYanit $sira')), boyut: kucukEkran);
      await konuSec(tester, 'Small Talk');
      for (var i = 1; i <= 3; i++) {
        await yazVeGonder(tester, 'My message number $i.');
      }
      expect(liste(tester).extentAfter, 0);

      // Klavye ekranın alt yarısını kaplar.
      tester.view.viewInsets = const FakeViewPadding(bottom: 500);
      addTearDown(tester.view.resetViewInsets);
      await bekle(tester);

      expect(liste(tester).extentAfter, 0);
      expect(tester.takeException(), isNull);

      // Klavye kapalıyken yukarı kaydırıp okuyan kullanıcı klavye açılınca aşağı çekilmez.
      tester.view.resetViewInsets();
      await bekle(tester);
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await bekle(tester);
      final double okunanYer = liste(tester).pixels;
      tester.view.viewInsets = const FakeViewPadding(bottom: 500);
      await bekle(tester);
      expect(liste(tester).pixels, okunanYer);

      // Elle en alta dönünce liste yeniden son mesajı izler.
      tester.view.resetViewInsets();
      await bekle(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await bekle(tester);
      expect(liste(tester).extentAfter, 0);
      tester.view.viewInsets = const FakeViewPadding(bottom: 500);
      await bekle(tester);
      expect(liste(tester).extentAfter, 0);
    });

    testWidgets('kayıtlı uzun sohbet son mesajından açılır', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(60)});
      await ekraniAc(tester, sahteClaude(), boyut: kucukEkran);
      await kayitliSohbetiAc(tester, 'Party Stories');

      expect(liste(tester).extentAfter, 0);
      expect(find.text('eski mesaj 59').hitTestable(), findsOneWidget);
    });
  });

  group('kayıtlı sohbeti silme', () {
    Future<List<dynamic>> kayitlar() async {
      final prefs = await SharedPreferences.getInstance();
      return jsonDecode(prefs.getString('konusmaKayitlari') ?? '[]') as List<dynamic>;
    }

    Future<void> menuyuAc(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
    }

    testWidgets('silme onay ister; Vazgeç sohbeti korur, Sil siler', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(4)});
      await ekraniAc(tester, sahteClaude());
      await menuyuAc(tester);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await bekle(tester);
      expect(find.text('Sohbet silinsin mi?'), findsOneWidget);
      expect(find.textContaining('"Party Stories" sohbeti'), findsOneWidget);
      expect(find.textContaining('geri getirilemez'), findsOneWidget);
      expect((await kayitlar()).length, 1, reason: 'onaylanmadan silinmemeli');

      await tester.tap(find.text('Vazgeç'));
      await bekle(tester);
      expect(find.text('Sohbet silinsin mi?'), findsNothing);
      expect(find.text('Party Stories'), findsOneWidget);
      expect((await kayitlar()).length, 1);

      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await bekle(tester);
      await tester.tap(find.text('Sil'));
      await bekle(tester);
      expect(find.text('Party Stories'), findsNothing);
      expect(find.text('No past conversations'), findsOneWidget);
      expect(await kayitlar(), isEmpty);
    });

    testWidgets('açık sohbetin kaydı silinince yeni sohbete geçerken geri gelmez', (tester) async {
      await ekraniAc(tester, sahteClaude());
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'First.');
      expect((await kayitlar()).length, 1);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      await menuyuAc(tester);
      await tester.tap(find.byIcon(Icons.delete_outline_rounded));
      await bekle(tester);
      await tester.tap(find.text('Sil'));
      await bekle(tester);
      expect(await kayitlar(), isEmpty);

      // Menü kapanır, başka bir konu seçilir: silinen sohbet yeniden kaydedilmez.
      await tester.tap(find.text('Topic Library'));
      await bekle(tester);
      await konuSec(tester, 'Friendship Dynamics');
      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
      expect(await kayitlar(), isEmpty);
    });
  });
}
