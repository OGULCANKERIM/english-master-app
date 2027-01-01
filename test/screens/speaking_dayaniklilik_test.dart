import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/konusma_istemi.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/speaking_modulu.dart';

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
}
