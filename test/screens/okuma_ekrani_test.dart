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
import 'package:yeni_english/core/dikte.dart';
import 'package:yeni_english/core/okuma.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/hocama_gonder.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/screens/reading_modulu.dart';

import 'sahte_konusma_tanima.dart';

/// Reading ekranının mikrofon akışı: sesli okuma ve konuşma tanıma eklentilerinin yerine
/// sahte kanallar, Claude'un yerine sahte bir HTTP istemcisi geçer.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const String metin = 'Hello there friend. How are you today?';
  final List<MethodCall> ttsCagrilari = [];
  final List<String> degerlendirilenler = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final kanal = SahteKonusmaKanali();

  http.Response yanit(String yazi) => http.Response.bytes(
        utf8.encode(jsonEncode({
          'content': [
            {'type': 'text', 'text': yazi}
          ]
        })),
        200,
        headers: {'content-type': 'application/json'},
      );

  // Metin isteğine okuma parçasını, değerlendirme isteğine puanı döndürür.
  ClaudeServisi sahteClaude() => ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          final String istem = (jsonDecode(istek.body)['messages'] as List).last['content'].toString();
          final okunan = RegExp(r'What I said: "(.*)"').firstMatch(istem);
          if (okunan == null) return yanit(metin);
          degerlendirilenler.add(okunan.group(1)!);
          return yanit('{"skor": 90, "geribildirim": "Great reading."}');
        }),
      );

  // İstekleri sırayla [yanitlar] ile karşılar (ilki metin isteği, sonrakiler değerlendirme).
  ClaudeServisi siraliClaude(List<http.Response Function()> yanitlar) {
    var sira = 0;
    return ClaudeServisi(
      anahtar: 'test-anahtar',
      model: 'claude-haiku-5-5',
      istemci: MockClient((_) async => yanitlar[sira++]()),
    );
  }

  // Değerlendirme yanıtını [yanitBekleyen] tamamlanana kadar bekleten servis.
  ClaudeServisi bekletenClaude(Completer<void> yanitBekleyen) => ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          final String istem = (jsonDecode(istek.body)['messages'] as List).last['content'].toString();
          final okunan = RegExp(r'What I said: "(.*)"').firstMatch(istem);
          if (okunan == null) return yanit(metin);
          degerlendirilenler.add(okunan.group(1)!);
          await yanitBekleyen.future;
          return yanit('{"skor": 90, "geribildirim": "Great reading."}');
        }),
      );

  Iterable<String> seslendirilenler() =>
      ttsCagrilari.where((c) => c.method == 'speak').map((c) => c.arguments.toString());

  setUp(() {
    ttsCagrilari.clear();
    degerlendirilenler.clear();
    SharedPreferences.setMockInitialValues({});
    mesajci.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return cagri.method == 'getVoices' ? <dynamic>[] : 1;
    });
    kanal
      ..kurulumSonucu = true
      ..yerellerDonmez = false
      ..dinlemeReddedilir = false
      ..kur();
  });

  tearDown(() {
    mesajci.setMockMethodCallHandler(ttsKanali, null);
    kanal.kaldir();
  });

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, stt.SpeechToText tanima, {Object? anahtar, ClaudeServisi? claude}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: OkumaPratigiEkrani(key: ValueKey(anahtar), konusmaTanima: tanima, claude: claude ?? sahteClaude()),
    ));
    await bekle(tester);
  }

  Future<void> ekraniKapat(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // Ekran kapanırken kendi sessizlik sayacını durdurur ve dinlemeyi iptal eder; eklentiye süre
    // verilmediği için onun dinleme zamanlayıcısı da kalmaz (kalan zamanlayıcı testi düşürür).
    // Yalnızca ekranın yarıda kalmış kısa beklemeleri (en çok 2,5 sn) bitsin.
    await tester.pump(const Duration(seconds: 3));
  }

  // Kartlar: tam metin (0), sonra cümleler (1, 2, ...).
  Finder mikrofon(int kart) => find.byIcon(Icons.mic_rounded).at(kart);

  testWidgets('metin gelince tam metin ve cümle kartları çizilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    expect(find.text('FULL PASSAGE'), findsOneWidget);
    expect(find.text(metin), findsOneWidget);
    expect(find.text('Hello there friend.'), findsOneWidget);
    expect(find.text('How are you today?'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsNWidgets(3));
    await ekraniKapat(tester);
  });

  // Telefonun hiçbir şey duymadan bitirdiği parça: dinleme kapanır, ardından sessizlik hatası gelir.
  Future<void> sessizlik() => kanal.hata('error_speech_timeout');

  int dinlemeSayisi() => kanal.sayi('listen');

  testWidgets('ekrana ikinci girişte de okuma puanlanır', (tester) async {
    // Uygulamada konuşma tanıma tek nesnedir; iki giriş de aynı nesneyi kullanır.
    final tanima = stt.SpeechToText.withMethodChannel();

    for (var giris = 1; giris <= 2; giris++) {
      degerlendirilenler.clear();
      await ekraniAc(tester, tanima, anahtar: giris);

      await tester.tap(mikrofon(1));
      await bekle(tester);
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '$giris. giriş');

      await kanal.soz('hello there');
      await kanal.parcayiBitir('hello there');
      await bekle(tester);
      // Öğrenci susar: boş geçen parçadan sonra okuma değerlendirilir.
      await sessizlik();
      await bekle(tester);

      expect(degerlendirilenler, ['Hello there'], reason: '$giris. giriş: okuma değerlendirilmedi');
      expect(find.text('67%'), findsOneWidget, reason: '$giris. giriş');
      expect(find.text('Great reading.'), findsOneWidget, reason: '$giris. giriş');

      await ekraniKapat(tester);
      expect(tanima.statusListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
      expect(tanima.errorListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
    }
  });

  testWidgets('mikrofon izni ekran açılırken değil, ilk mikrofon dokunuşunda istenir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
    expect(kanal.sayi('initialize'), 0);
    expect(dinlemeSayisi(), 0);

    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(kanal.sayi('initialize'), 1);
    expect(dinlemeSayisi(), 1);
    // Telefonda en_US yoksa yüklü olan İngilizce seçilir (sahte telefonda tr_TR ve en_GB var).
    final Map<dynamic, dynamic> dinleme = kanal.cagrilar.lastWhere((c) => c.method == 'listen').arguments as Map;
    expect(dinleme['localeId'], 'en_GB');
    await ekraniKapat(tester);
  });

  testWidgets('telefon dil listesini hiç vermezse mikrofon ölmez: ilk dokunuşta en_US ile dinlenir', (tester) async {
    // Bazı Android 13+ telefonlarda eklenti "hangi diller var" sorusunu yanıtsız bırakır.
    kanal.yerellerDonmez = true;
    final tanima = stt.SpeechToText.withMethodChannel();
    await ekraniAc(tester, tanima);

    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(dinlemeSayisi(), 0, reason: 'dil listesi 2 sn beklenir');
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();

    expect(dinlemeSayisi(), 1, reason: 'mikrofon ilk dokunuşta açılmalı');
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect((kanal.cagrilar.lastWhere((c) => c.method == 'listen').arguments as Map)['localeId'], 'en_US');

    // Sonuç saklanır: ekrandan çıkıp girince (uygulamada nesne tektir) yeniden beklenmez.
    await ekraniKapat(tester);
    await ekraniAc(tester, tanima, anahtar: 'ikinci');
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(dinlemeSayisi(), 2);
    expect(kanal.sayi('locales'), 1);
    expect((kanal.cagrilar.lastWhere((c) => c.method == 'listen').arguments as Map)['localeId'], 'en_US');
    await ekraniKapat(tester);
  });

  testWidgets('tam metin duraklayarak okunur: parçalar birleşir, boş parçadan sonra değerlendirilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(0));
    await bekle(tester);
    await kanal.soz('hello');
    await kanal.parcayiBitir('hello there');
    await bekle(tester);
    // Nefes arası: okuma puanlanmaz, yeni parça dinlenir.
    expect(degerlendirilenler, isEmpty);
    expect(dinlemeSayisi(), 2);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(find.text('"Hello there"'), findsOneWidget);

    await kanal.soz('how are you');
    expect(degerlendirilenler, isEmpty);
    await kanal.parcayiBitir('how are you today');
    await bekle(tester);
    expect(degerlendirilenler, isEmpty);
    expect(dinlemeSayisi(), 3);
    expect(find.text('"Hello there how are you today"'), findsOneWidget);

    await sessizlik();
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there how are you today']);
    expect(dinlemeSayisi(), 3);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    // Yedi kelimeden altısı tanındı ("friend" atlandı).
    expect(find.text('86%'), findsOneWidget);
    expect(find.byKey(const ValueKey('okunamayanlar--1')), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('duraklayarak okunan uzun metin yarıda kesilmez: kırk saniyelik okuma sonunda bir kez değerlendirilir',
      (tester) async {
    const List<String> cumleler = [
      'the sun is warm today',
      'birds sing in the tall trees',
      'we walk to the small park',
      'my friend brings a red ball',
      'we play until the evening',
      'then we go home happy',
    ];
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
    await tester.tap(mikrofon(0));
    await bekle(tester);

    for (final String cumle in cumleler) {
      // Cümle 4 sn sürer; telefon yarım saniyede bir o ana kadar tanıdığını yollar.
      final List<String> kelimeler = cumle.split(' ');
      for (var adim = 1; adim <= 8; adim++) {
        await tester.pump(const Duration(milliseconds: 500));
        expect(kanal.dinliyor, isTrue, reason: 'öğrenci "$cumle" derken mikrofon kapanmamalı');
        await kanal.soz(kelimeler.take((kelimeler.length * adim / 8).ceil()).join(' '));
      }
      // 2,5 sn nefes arası: telefon 1,5 sn sessizlikte parçayı kendiliğinden bitirir.
      await tester.pump(const Duration(milliseconds: 1500));
      await kanal.parcayiBitir(cumle);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(degerlendirilenler, isEmpty, reason: '"$cumle" sonrasında okuma sürüyor, değerlendirilmemeli');
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    }
    expect(kanal.sayi('stop'), 0, reason: 'okuma sırasında dinleme hiç durdurulmamalı');
    expect(dinlemeSayisi(), cumleler.length + 1);

    // Öğrenci bitirdi: son parçada 3 sn hiçbir şey duyulmayınca okuma değerlendirilir.
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(degerlendirilenler, ['The${cumleler.join(' ').substring(3)}']);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    // Okunan cümleler ekrandaki metinle ilgisizdir: yalnızca "today" eşleşir (7 kelimeden 1).
    expect(find.text('14%'), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('konuşma tanımaya süre verilmez: sessizliği ekran kendi sayacıyla izler', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello there');

    // Telefon parçayı kendisi bitirmese de 3 sn yeni söz gelmeyince ekran parçayı kapatır.
    await tester.pump(const Duration(milliseconds: 2900));
    expect(kanal.sayi('stop'), 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(kanal.sayi('stop'), 1);
    expect(degerlendirilenler, isEmpty);
    // Parçada söz vardı: son sonuç gelince dinleme yeni parçayla sürer (nefes arası olabilir).
    await kanal.soz('hello there', son: true);
    await bekle(tester);
    expect(dinlemeSayisi(), 2);
    expect(degerlendirilenler, isEmpty);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    // Yeni parçada da 3 sn hiçbir şey duyulmaz: öğrenci susmuştur, okuma değerlendirilir.
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    await ekraniKapat(tester);
  });

  testWidgets('telefon dinlemeyi başlatmazsa mikrofon açık görünüp kalmaz, öğrenci uyarılır', (tester) async {
    kanal.dinlemeReddedilir = true;
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    // Hiç bildirim gelmez: sayaç önce parçayı kapatmayı dener, yine ses çıkmazsa kaydı bitirir.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsOneWidget);
    expect(degerlendirilenler, isEmpty);
    await ekraniKapat(tester);
  });

  testWidgets('aynı mikrofona ikinci dokunuş kaydı durdurur; son sonuç beklenip değerlendirilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    expect(kanal.sayi('stop'), 1);
    // Telefon son sonucu durdurduktan biraz sonra yollar; o gelmeden puanlanmaz.
    expect(degerlendirilenler, isEmpty);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);

    await kanal.soz('hello there', son: true);
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);
    expect(dinlemeSayisi(), 1, reason: 'durdurulan kayıt yeni parça başlatmamalı');
    expect(find.text('Great reading.'), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('durdurulunca telefon "bitti" demese de o ana kadar okunan değerlendirilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello there');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(degerlendirilenler, isEmpty);
    await tester.pump(const Duration(seconds: 2));
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);
    await ekraniKapat(tester);
  });

  testWidgets('okur okumaz durdurulursa geç gelen son sonuç kaybolmaz, değerlendirilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    // Telefon henüz hiçbir ara sonuç yollamadan öğrenci durdurur: telefon "sonuçsuz bitti" der.
    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(kanal.sayi('stop'), 1);
    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing, reason: 'son sonuç beklenmeli');

    // Söz birkaç yüz ms sonra gelir.
    await kanal.soz('hello there', son: true);
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);
    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing);
    expect(find.text('Great reading.'), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('hiçbir şey söylemeden durdurulursa kısa beklemeden sonra öğrenci uyarılır', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsOneWidget);
    expect(degerlendirilenler, isEmpty);
    expect(find.text('You said:'), findsNothing);
    await ekraniKapat(tester);
  });

  testWidgets('hiçbir şey duyulmazsa kart eski hâline döner ve öğrenci uyarılır', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(find.text('You said:'), findsOneWidget);
    await sessizlik();
    await bekle(tester);

    expect(degerlendirilenler, isEmpty);
    expect(find.text('You said:'), findsNothing);
    expect(find.byIcon(Icons.mic_rounded), findsNWidgets(3));
    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('internet kesilirse Türkçe uyarı çıkar, yarım okuma puanlanmaz', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello');
    await kanal.hata('error_network');
    await bekle(tester);

    expect(find.text(konusmaHatasiMesaji('error_network')!), findsOneWidget);
    expect(degerlendirilenler, isEmpty);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Okunan kısım kartta kalır; öğrenci yenile düğmesiyle sıfırlayıp tekrar deneyebilir.
    expect(find.text('"Hello"'), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('mikrofon izni verilmezse açıklama ekranda kalır; izin verilince yeniden dokunmak yeter', (tester) async {
    kanal.kurulumSonucu = false;
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
    expect(find.text(mikrofonKurulamadiMesaji), findsNothing);

    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(find.text(mikrofonKurulamadiMesaji), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(dinlemeSayisi(), 0);

    // İzin hâlâ yok: kurulum yeniden denenir, açıklama yerinde durur.
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(kanal.sayi('initialize'), 2);
    expect(find.text(mikrofonKurulamadiMesaji), findsOneWidget);
    expect(dinlemeSayisi(), 0);

    // Öğrenci ayarlardan izni verip geri döner: ekrandan çıkmadan mikrofon açılır.
    kanal.kurulumSonucu = true;
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(find.text(mikrofonKurulamadiMesaji), findsNothing);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(dinlemeSayisi(), 1);
    await ekraniKapat(tester);
  });

  // Telefonda hata, parçanın "sonuçsuz bitti" bildiriminden SONRA gelir. Ekran o bildirimde
  // hemen kapanırsa hata kaybolur ve öğrenci her seferinde yalnızca "Seni duyamadım" görür.
  for (final String kod in ['error_network', 'error_permission', 'error_language_unavailable']) {
    testWidgets('hiç söz tanınmadan gelen $kod kendi mesajını gösterir, "Seni duyamadım" demez', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

      await tester.tap(mikrofon(1));
      await bekle(tester);
      await kanal.hata(kod);
      await bekle(tester);

      expect(find.widgetWithText(SnackBar, konusmaHatasiMesaji(kod)!), findsOneWidget);
      expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing);
      expect(degerlendirilenler, isEmpty);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(find.text('You said:'), findsNothing);
      await ekraniKapat(tester);
    });
  }

  testWidgets('parça sonuçsuz bitti denip son sonuç hemen ardından gelirse söz kaybolmaz, dinleme sürer', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    // Telefon ara sonuç yollamadı: parça "sonuçsuz" kapanır, son sonuç biraz sonra gelir.
    await kanal.parcayiBitir('hello there');
    await bekle(tester);

    expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing);
    expect(find.text('"Hello there"'), findsOneWidget);
    expect(degerlendirilenler, isEmpty);
    expect(dinlemeSayisi(), 2, reason: 'söz gelen parçadan sonra dinleme sürmeli');
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('dinleme sırasında izin hatası gelirse ne yapılacağı ekranda kalır', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.hata('error_permission');
    await bekle(tester);

    // Hem kısa uyarıda hem ekranda duran açıklamada.
    expect(find.text(konusmaHatasiMesaji('error_permission')!), findsNWidgets(2));
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    // Uyarı kapandıktan sonra da açıklama durur.
    await tester.pump(const Duration(seconds: 5));
    await bekle(tester);
    expect(find.text(konusmaHatasiMesaji('error_permission')!), findsOneWidget);
    await ekraniKapat(tester);
  });

  testWidgets('değerlendirme sürerken aynı mikrofona basmak okumayı silmez, sonuç karta yazılır', (tester) async {
    // İpucu B1 ve üstünde İngilizcedir ve seslendirilir.
    SharedPreferences.setMockInitialValues({'userLevel': 'B1'});
    final yanitBekleyen = Completer<void>();
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: bekletenClaude(yanitBekleyen));

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello there');
    await kanal.parcayiBitir('hello there');
    await bekle(tester);
    await sessizlik();
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final int oncekiDinleme = dinlemeSayisi();

    // Öğrenci "durdur" niyetiyle aynı mikrofona basar: yeni kayıt açılmaz, okuma kartta kalır.
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(dinlemeSayisi(), oncekiDinleme);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.text('"Hello there"'), findsOneWidget);

    yanitBekleyen.complete();
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there'], reason: 'ikinci (ücretli) değerlendirme isteği gitmemeli');
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('Great reading.'), findsOneWidget);
    expect(seslendirilenler(), ['Great reading.']);

    // Değerlendirme bitince aynı mikrofon yeniden kayıt açar.
    await tester.tap(mikrofon(1));
    await bekle(tester);
    expect(dinlemeSayisi(), oncekiDinleme + 1);
    await ekraniKapat(tester);
  });

  testWidgets('başka kart kaydedilirken gelen geri bildirim seslendirilmez (mikrofon onu yazardı)', (tester) async {
    final yanitBekleyen = Completer<void>();
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: bekletenClaude(yanitBekleyen));

    // İlk cümle okunur ve değerlendirmeye gider; yanıt henüz gelmemiştir.
    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello there');
    await kanal.parcayiBitir('hello there');
    await bekle(tester);
    await sessizlik();
    await bekle(tester);
    expect(degerlendirilenler, ['Hello there']);

    // Öğrenci beklemeden ikinci cümleyi kaydetmeye başlar.
    await tester.tap(mikrofon(2));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    yanitBekleyen.complete();
    await bekle(tester);
    expect(find.text('Great reading.'), findsOneWidget);
    expect(seslendirilenler(), isEmpty);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: 'ikinci kartın kaydı sürmeli');
    await ekraniKapat(tester);
  });

  testWidgets('öğretmen okurken mikrofona basılıp hemen yeni metin istenirse mikrofon açılmaz', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    // Öğretmen ilk cümleyi okumaya başlar (sesli okuma eklentisi "başladı" der).
    await tester.tap(find.byIcon(Icons.volume_up_rounded).at(1));
    await tester.pump();
    await mesajci.handlePlatformMessage(
      ttsKanali.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('speak.onStart')),
      (_) {},
    );
    await tester.pump();
    final int oncekiSusturma = ttsCagrilari.where((c) => c.method == 'stop').length;

    // Mikrofona basılır: öğretmen susturulur, mikrofon 300 ms sonra açılacaktır.
    await tester.tap(mikrofon(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(ttsCagrilari.where((c) => c.method == 'stop').length, oncekiSusturma + 1);
    expect(dinlemeSayisi(), 0);

    // O 300 ms içinde yeni metin istenir: eski metnin kartı için mikrofon açılmamalı.
    await tester.tap(find.text('Generate New Text'));
    await bekle(tester);
    expect(dinlemeSayisi(), 0);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.text('You said:'), findsNothing);
    await ekraniKapat(tester);
  });

  testWidgets('kayıt sürerken yeni metin istenirse yarım okuma değerlendirilmez', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    await tester.tap(mikrofon(1));
    await bekle(tester);
    await kanal.soz('hello');
    await tester.tap(find.text('Generate New Text'));
    await bekle(tester);
    expect(kanal.sayi('cancel'), 1);
    // İptal edilen kaydın geç gelen bildirimleri yok sayılır.
    await kanal.parcayiBitir('hello there');
    await bekle(tester);

    expect(degerlendirilenler, isEmpty);
    expect(dinlemeSayisi(), 1);
    expect(find.text('You said:'), findsNothing);
    expect(find.byIcon(Icons.mic_rounded), findsNWidgets(3));
    await ekraniKapat(tester);
  });

  group('metin yüklenirken ücretli istek yinelenmez', () {
    // Metin isteklerini sayar ve [yanitBekleyen] tamamlanana kadar bekletir.
    ({ClaudeServisi servis, int Function() istekSayisi}) sayanClaude(Completer<void> Function() yanitBekleyen) {
      var sayi = 0;
      final servis = ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((_) async {
          sayi++;
          await yanitBekleyen().future;
          return yanit(metin);
        }),
      );
      return (servis: servis, istekSayisi: () => sayi);
    }

    ElevatedButton yeniMetinDugmesi(WidgetTester tester) =>
        tester.widget<ElevatedButton>(find.ancestor(of: find.text('Generate New Text'), matching: find.bySubtype<ElevatedButton>()));

    PopupMenuButton<String> seviyeMenusu(WidgetTester tester) =>
        tester.widget<PopupMenuButton<String>>(find.byType(PopupMenuButton<String>));

    testWidgets('"Generate New Text" ve seviye menüsü metin gelene kadar kilitlidir', (tester) async {
      var bekleyen = Completer<void>();
      final claude = sayanClaude(() => bekleyen);
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: claude.servis);

      // İlk metin yolda: düğmeler kilitli, dokunuşlar yeni istek başlatmaz.
      expect(claude.istekSayisi(), 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(yeniMetinDugmesi(tester).onPressed, isNull);
      expect(seviyeMenusu(tester).enabled, isFalse);
      await tester.tap(find.text('Generate New Text'), warnIfMissed: false);
      await tester.tap(find.text('Generate New Text'), warnIfMissed: false);
      await tester.tap(find.byType(PopupMenuButton<String>), warnIfMissed: false);
      await bekle(tester);
      expect(find.text('Level C1'), findsNothing);
      expect(claude.istekSayisi(), 1);

      // Metin gelince düğmeler açılır.
      bekleyen.complete();
      await bekle(tester);
      expect(find.text('FULL PASSAGE'), findsOneWidget);
      expect(yeniMetinDugmesi(tester).onPressed, isNotNull);
      expect(seviyeMenusu(tester).enabled, isTrue);

      // Yeni metin istenir: tek istek gider, yüklenirken yine kilitlenir.
      bekleyen = Completer<void>();
      await tester.tap(find.text('Generate New Text'));
      await tester.pump();
      await tester.tap(find.text('Generate New Text'), warnIfMissed: false);
      await bekle(tester);
      expect(claude.istekSayisi(), 2);
      expect(yeniMetinDugmesi(tester).onPressed, isNull);
      bekleyen.complete();
      await bekle(tester);

      // Seviye seçimi yeni metin ister.
      await tester.tap(find.byType(PopupMenuButton<String>));
      await bekle(tester);
      await tester.tap(find.text('Level C1'));
      await bekle(tester);
      expect(claude.istekSayisi(), 3);
      await ekraniKapat(tester);
    });

    testWidgets('metin hata verince düğme yeniden açılır', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([() => http.Response('{}', 529), () => yanit(metin)]),
      );
      expect(find.text(ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(yeniMetinDugmesi(tester).onPressed, isNotNull);
      await tester.tap(find.text('Generate New Text'));
      await bekle(tester);
      expect(find.text('FULL PASSAGE'), findsOneWidget);
      await ekraniKapat(tester);
    });

    testWidgets('metin isteği kendi sınırıyla gider; yarıda kesilen metin karta düşmez', (tester) async {
      final sinirlar = <Object?>[];
      final claude = ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          sinirlar.add((jsonDecode(istek.body) as Map)['max_tokens']);
          return http.Response.bytes(
            utf8.encode(jsonEncode({
              'stop_reason': 'max_tokens',
              'content': [
                {'type': 'text', 'text': 'Hello there. How are'}
              ]
            })),
            200,
          );
        }),
      );
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: claude);
      expect(sinirlar, [okumaMetniTokenSiniri('A2')]);
      expect(find.text(ClaudeServisi.yanitKesildiMesaji), findsOneWidget);
      expect(find.text('FULL PASSAGE'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('değerlendirme kendi sınırıyla gider', (tester) async {
      final sinirlar = <Object?>[];
      final claude = ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          final govde = jsonDecode(istek.body) as Map;
          sinirlar.add(govde['max_tokens']);
          final bool degerlendirme = (govde['messages'] as List).last['content'].toString().contains('What I said');
          return yanit(degerlendirme ? '{"skor": 90, "geribildirim": "Great reading."}' : metin);
        }),
      );
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: claude);
      await tester.tap(mikrofon(1));
      await bekle(tester);
      await kanal.soz('hello there');
      await kanal.parcayiBitir('hello there');
      await bekle(tester);
      await sessizlik();
      await bekle(tester);
      expect(sinirlar, [okumaMetniTokenSiniri('A2'), ClaudeServisi.jsonTokenSiniri]);
      expect(find.text('67%'), findsOneWidget);
      await ekraniKapat(tester);
    });
  });

  group('yapay zekâ hataları Türkçe gösterilir', () {
    // İkinci cümleyi okur ve susar: okuma değerlendirmeye gider.
    Future<void> okuVeBitir(WidgetTester tester) async {
      await tester.tap(mikrofon(1));
      await bekle(tester);
      await kanal.soz('hello there');
      await kanal.parcayiBitir('hello there');
      await bekle(tester);
      await sessizlik();
      await bekle(tester);
    }

    testWidgets('metin alınamazsa servisin Türkçe mesajı çıkar, pratik kartı çizilmez', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([() => http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529)]),
      );

      expect(find.text(ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.text('FULL PASSAGE'), findsNothing);
      expect(find.textContaining('Overloaded'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('beklenmeyen hatada İngilizce "Connection error." yerine Türkçe genel mesaj çıkar', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: _BozukClaude());

      expect(find.text(ClaudeServisi.genelHataMesaji), findsOneWidget);
      expect(find.textContaining('Connection'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('değerlendirme alınamazsa kartta servisin Türkçe mesajı yazar, seslendirilmez', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([
          () => yanit(metin),
          () => http.Response('{"error": {"type": "authentication_error", "message": "invalid x-api-key"}}', 401),
        ]),
      );
      await okuVeBitir(tester);

      expect(find.text(ClaudeServisi.anahtarGecersizMesaji), findsOneWidget);
      expect(find.textContaining('x-api-key'), findsNothing);
      // Puan uygulamada hesaplanır; ipucu alınamasa da görünür. Eski yanıltıcı ad kullanılmaz.
      expect(find.text('Pronunciation Score'), findsNothing);
      expect(find.text('Reading accuracy'), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(ttsCagrilari.where((c) => c.method == 'speak'), isEmpty);
      await ekraniKapat(tester);
    });

    testWidgets('değerlendirmede beklenmeyen hata Türkçe genel mesajla gösterilir', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: _BozukClaude(metin: metin));
      await okuVeBitir(tester);

      expect(find.text(ClaudeServisi.genelHataMesaji), findsOneWidget);
      expect(find.textContaining('Connection'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('geri bildirimi boş gelen değerlendirmede Türkçe açıklama yazar', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([() => yanit(metin), () => yanit('{"skor": 70, "geribildirim": ""}')]),
      );
      await okuVeBitir(tester);

      expect(find.text(ClaudeServisi.bosYanitMesaji), findsOneWidget);
      expect(find.textContaining('Could not'), findsNothing);
      expect(find.text('67%'), findsOneWidget, reason: 'puan yapay zekânın verdiği sayı değil, tanınan kelime oranıdır');
      expect(ttsCagrilari.where((c) => c.method == 'speak'), isEmpty);
      await ekraniKapat(tester);
    });
  });
  group('ilerleme kaydı', () {
    late IlerlemeServisi ilerleme;
    setUp(() => ilerleme = IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false));

    Future<void> okuVeBitir(WidgetTester tester) async {
      await tester.tap(mikrofon(1));
      await bekle(tester);
      await kanal.soz('hello there');
      await kanal.parcayiBitir('hello there');
      await bekle(tester);
      await sessizlik();
      await bekle(tester);
    }

    testWidgets('değerlendirilen okumanın puanı ilerlemeye yazılır', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
      expect(ilerleme.ozet.value.okumaSayisi, 0, reason: 'metin üretmek okuma sayılmaz');
      await okuVeBitir(tester);
      expect(find.text('67%'), findsOneWidget);

      expect(ilerleme.ozet.value.okumaSayisi, 1);
      expect(ilerleme.ozet.value.okumaSonPuan, 67);
      expect(ilerleme.ozet.value.okumaOrtalamasi, 67);
      expect(ilerleme.ozet.value.sonTur, 'okuma');
      await ekraniKapat(tester);
    });

    testWidgets('ipucu alınamasa da okuma sayılır: puan yapay zekâya bağlı değildir', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([
          () => yanit(metin),
          () => http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529),
        ]),
      );
      await okuVeBitir(tester);
      expect(find.text(ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(ilerleme.ozet.value.okumaSayisi, 1);
      expect(ilerleme.ozet.value.okumaSonPuan, 67);
      await ekraniKapat(tester);
    });
  });

  group('eğitmenime gönder', () {
    late List<String> giden;
    late int hedefAramasi;
    Future<void> kaydet({required String ogrenciId, required String egitmenId, required String metin}) async {
      giden.add('$ogrenciId|$egitmenId|$metin');
    }

    HocaHedefiBulucu profille(Map<String, dynamic> veri, {String uid = 'o1'}) => () async {
          hedefAramasi++;
          return hocaHedefi(Kullanici.belgeden(uid, veri));
        };
    final ogrenci = <String, dynamic>{'rol': 'ogrenci', 'egitmenId': 'e1'};

    setUp(() {
      giden = [];
      hedefAramasi = 0;
      hocamaGonderBelleginiSifirla();
      IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
    });

    Future<void> ac(
      WidgetTester tester, {
      HocaHedefiBulucu? hedefBul,
      ClaudeServisi? claude,
      Size boyut = const Size(1080, 2400),
    }) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: OkumaPratigiEkrani(
          konusmaTanima: stt.SpeechToText.withMethodChannel(),
          claude: claude ?? sahteClaude(),
          hocaHedefiBul: hedefBul,
          hocaGonderici: kaydet,
        ),
      ));
      await bekle(tester);
    }

    /// [kart] numaralı kartı okur (0 tam metin, 1 ilk cümle, ...) ve değerlendirme gelene kadar bekler.
    Future<void> okuVeBitir(WidgetTester tester, {int kart = 1, String soz = 'hello there'}) async {
      await tester.ensureVisible(mikrofon(kart));
      await tester.pump();
      await tester.tap(mikrofon(kart));
      await bekle(tester);
      await kanal.soz(soz);
      await kanal.parcayiBitir(soz);
      await bekle(tester);
      await sessizlik();
      await bekle(tester);
    }

    final dugme = find.widgetWithText(OutlinedButton, 'Eğitmenime gönder');
    final gonderildi = find.widgetWithText(OutlinedButton, 'Eğitmenine gönderildi');

    testWidgets('giriş yokken (Firebase yok) puan gelse de düğme çizilmez', (tester) async {
      await ac(tester);
      await okuVeBitir(tester);
      expect(find.text('67%'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('eğitmen seçilmemişse ya da hesap eğitmense düğme çizilmez', (tester) async {
      final bulucular = [
        profille({'rol': 'ogrenci'}),
        profille({'rol': 'egitmen', 'egitmenId': 'e2'}, uid: 'e1'),
      ];
      for (final bulucu in bulucular) {
        await ac(tester, hedefBul: bulucu);
        await okuVeBitir(tester);
        expect(find.text('67%'), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNothing);
        await ekraniKapat(tester);
      }
      expect(giden, isEmpty);
    });

    testWidgets('puan gelmeden düğme çizilmez ve eğitmen aranmaz', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      expect(hedefAramasi, 0, reason: 'ekran açılırken profil okunmaz');
      expect(find.byType(OutlinedButton), findsNothing);

      // Kayıt sürerken de düğme yoktur.
      await tester.tap(mikrofon(1));
      await bekle(tester);
      await kanal.soz('hello there');
      await bekle(tester);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(hedefAramasi, 0);
      await ekraniKapat(tester);
    });

    testWidgets('ipucu alınamasa da puan eğitmene gönderilebilir', (tester) async {
      await ac(
        tester,
        hedefBul: profille(ogrenci),
        claude: siraliClaude([
          () => yanit(metin),
          () => http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529),
        ]),
      );
      await okuVeBitir(tester);
      expect(find.text(ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.text('67%'), findsOneWidget);
      expect(dugme, findsOneWidget);
      expect(hedefAramasi, 1);
      await ekraniKapat(tester);
    });

    testWidgets('ipucu alınamayan kartın da puanı ve düğmesi çizilir', (tester) async {
      http.Response yogun() => http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529);
      await ac(
        tester,
        hedefBul: profille(ogrenci),
        claude: siraliClaude([
          () => yanit(metin),
          () => yanit('{"skor": 90, "geribildirim": "Great reading."}'),
          yogun,
          yogun,
          yogun,
          yogun,
        ]),
      );
      // İlk kart puanlanır: eğitmen bulunur, düğmesi çizilir.
      await okuVeBitir(tester);
      expect(find.text('67%'), findsOneWidget);
      expect(dugme, findsOneWidget);
      expect(hedefAramasi, 1);

      // İkinci kartın ipucu alınamaz: puan uygulamada hesaplandığı için kart yine puanlanır.
      await okuVeBitir(tester, kart: 0, soz: 'hello there how are you today');
      expect(find.text(ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.text('86%'), findsOneWidget);
      expect(dugme, findsNWidgets(2));
      expect(giden, isEmpty);
      await ekraniKapat(tester);
    });

    testWidgets('onaydan sonra yalnızca puan, bölüm ve seviye gider; aynı puan ikinci kez gitmez', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await okuVeBitir(tester);
      expect(find.text('67%'), findsOneWidget);
      expect(dugme, findsOneWidget);

      await tester.ensureVisible(dugme);
      await tester.pump();
      await tester.tap(dugme);
      await bekle(tester);
      const mesaj = 'Okuma puanım: 67/100. Metin: 1. cümle. Seviye: A2.';
      expect(find.text('Eğitmenine gönderilsin mi?'), findsOneWidget);
      expect(find.text(mesaj), findsOneWidget);
      expect(giden, isEmpty, reason: 'onaydan önce gönderilmez');

      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, ['o1|e1|$mesaj']);
      // Okunan metin, öğrencinin söyledikleri ve geri bildirim mesaja girmez.
      final String gidenKucuk = giden.single.toLowerCase();
      expect(gidenKucuk, isNot(contains('hello')));
      expect(gidenKucuk, isNot(contains('how are you')));
      expect(gidenKucuk, isNot(contains('great reading')));
      expect(gonderildi, findsOneWidget);
      expect(tester.widget<OutlinedButton>(gonderildi).onPressed, isNull);

      await tester.tap(gonderildi, warnIfMissed: false);
      await bekle(tester);
      expect(giden, hasLength(1));
      await tester.pump(const Duration(seconds: 5));
      await ekraniKapat(tester);
    });

    testWidgets('her puanın kendi düğmesi vardır; eğitmen ekran başına bir kez aranır', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await okuVeBitir(tester);
      await okuVeBitir(tester, kart: 0, soz: 'hello there how are you today');
      expect(dugme, findsNWidgets(2));
      expect(hedefAramasi, 1);

      // Tam metnin puanı gönderilir; cümlenin düğmesi kullanılabilir kalır.
      await tester.ensureVisible(dugme.first);
      await tester.pump();
      await tester.tap(dugme.first);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, ['o1|e1|Okuma puanım: 86/100. Metin: Tam metin. Seviye: A2.']);
      expect(gonderildi, findsOneWidget);
      expect(dugme, findsOneWidget);
      await tester.pump(const Duration(seconds: 5));

      // Kart sıfırlanıp yeniden okununca yeni bir sonuç olur: yeniden gönderilebilir.
      await tester.ensureVisible(find.byIcon(Icons.refresh_rounded).first);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.refresh_rounded).first);
      await bekle(tester);
      expect(gonderildi, findsNothing);
      expect(dugme, findsOneWidget);
      await okuVeBitir(tester, kart: 0, soz: 'hello there how are you today');
      expect(gonderildi, findsNothing);
      expect(dugme, findsNWidgets(2));
      expect(hedefAramasi, 1);
      await ekraniKapat(tester);
    });

    testWidgets('yeni metin istenince eski puanın düğmesi kalkar', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await okuVeBitir(tester);
      expect(dugme, findsOneWidget);
      await tester.tap(find.text('Generate New Text'));
      await bekle(tester);
      expect(find.byType(OutlinedButton), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('küçük ekranda (360x640) puanlı kart ve düğme taşmaz', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci), boyut: const Size(720, 1280));
      // Test yazı tipinde her harf kare olduğu için üst başlık ("Reading Practice") bu genişlikte
      // düğmeden bağımsız olarak taşar; o bildirim burada alınır, sonrası düğmeyle ilgilidir.
      expect(tester.takeException(), isFlutterError);
      await okuVeBitir(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(dugme);
      await tester.pump();
      final kutu = tester.getRect(dugme);
      expect(kutu.left, greaterThanOrEqualTo(0));
      expect(kutu.right, lessThanOrEqualTo(360));

      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, hasLength(1));
      expect(gonderildi, findsOneWidget);
      expect(tester.getRect(gonderildi).right, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
      await ekraniKapat(tester);
    });
  });
  group('okuma doğruluğu ve anlama soruları', () {
    late IlerlemeServisi ilerleme;
    setUp(() => ilerleme = IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false));

    final String soruluYanit = jsonEncode({
      'metin': metin,
      'sorular': [
        {
          'soru': 'Who is greeted?',
          'secenekler': ['A friend', 'A teacher', 'A dog'],
          'dogru': 0,
        },
        {
          'soru': 'What is asked?',
          'secenekler': ['The time', 'How you are', 'The way'],
          'dogru': 1,
        },
        {
          'soru': 'When?',
          'secenekler': ['Yesterday', 'Tomorrow', 'Today'],
          'dogru': 2,
        },
      ],
    });

    // Metin isteğine sorulu JSON, ipucu isteğine [ipucu] döner; ipucu isteklerinin istemini toplar.
    ClaudeServisi soruluClaude(List<String> ipucuIstemleri, {String ipucu = 'Great reading.'}) => ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((istek) async {
            final String istem = (jsonDecode(istek.body)['messages'] as List).last['content'].toString();
            if (!istem.contains('What I said')) return yanit(soruluYanit);
            ipucuIstemleri.add(istem);
            return yanit(jsonEncode({'geribildirim': ipucu}));
          }),
        );

    // Soru kartı listeyi uzatır; liste ekran dışındaki kartları çizmediği için bu testlerde
    // ekran, bütün kartlar aynı anda çizilecek kadar uzun tutulur.
    Future<void> uzunEkran(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 8000);
      await tester.pump();
    }

    Future<void> oku(WidgetTester tester, int kart, String soz) async {
      await tester.ensureVisible(mikrofon(kart));
      await tester.pump();
      await tester.tap(mikrofon(kart));
      await bekle(tester);
      await kanal.soz(soz);
      await kanal.parcayiBitir(soz);
      await bekle(tester);
      await kanal.hata('error_speech_timeout');
      await bekle(tester);
    }

    Future<void> sec(WidgetTester tester, int soru, int secenek) async {
      final sik = find.byKey(ValueKey('anlama-$soru-$secenek'));
      await tester.scrollUntilVisible(sik, 120, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tap(sik);
      await bekle(tester);
    }

    testWidgets('sorulu metin: metin, cümle kartları ve üç anlama sorusu çizilir', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: soruluClaude([]));
      expect(find.text(metin), findsOneWidget);
      expect(find.text('Hello there friend.'), findsOneWidget);
      expect(find.text('COMPREHENSION QUESTIONS'), findsOneWidget);
      expect(find.text('1. Who is greeted?'), findsOneWidget);
      expect(find.text('3. When?'), findsOneWidget);
      expect(find.text('A teacher'), findsOneWidget);
      expect(find.byKey(const ValueKey('anlama-sonucu')), findsNothing);
      expect(find.textContaining('"sorular"'), findsNothing, reason: 'ham JSON ekrana düşmez');
      await ekraniKapat(tester);
    });

    testWidgets('düz metin gelen yanıtta soru kartı çizilmez, okuma yine yapılır', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel());
      expect(find.text('FULL PASSAGE'), findsOneWidget);
      expect(find.text('COMPREHENSION QUESTIONS'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('metni boş gelen JSON hata sayılır', (tester) async {
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: siraliClaude([() => yanit('{"metin": "", "sorular": []}')]),
      );
      expect(find.text(ClaudeServisi.beklenmedikYanitMesaji), findsOneWidget);
      expect(find.text('FULL PASSAGE'), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('şıklar yanıtlanınca doğru ve yanlış işaretlenir; hepsi bitince sonuç ilerlemeye yazılır', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: soruluClaude([]));

      await sec(tester, 0, 0);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.cancel_rounded), findsNothing);
      expect(ilerleme.ozet.value.anlamaToplam, 0, reason: 'sorular bitmeden kayıt yok');

      // Yanlış şık: hem seçilen (kırmızı) hem doğru şık (yeşil) görünür.
      await sec(tester, 1, 0);
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

      // Yanıtlanmış soru değiştirilemez.
      await sec(tester, 1, 1);
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);

      await sec(tester, 2, 2);
      expect(find.text('Score: 2 / 3'), findsOneWidget);
      expect(ilerleme.ozet.value.anlamaDogru, 2);
      expect(ilerleme.ozet.value.anlamaToplam, 3);
      expect(ilerleme.ozet.value.sonTur, 'okuma');
      await ekraniKapat(tester);
    });

    testWidgets('yeni metin istenince yanıtlar sıfırlanır', (tester) async {
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: soruluClaude([]));
      await sec(tester, 0, 1);
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
      await tester.tap(find.text('Generate New Text'));
      await bekle(tester);
      expect(find.text('COMPREHENSION QUESTIONS'), findsOneWidget);
      expect(find.byIcon(Icons.cancel_rounded), findsNothing);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      await ekraniKapat(tester);
    });

    testWidgets('bütün kelimeler tanınırsa puan 100 olur ve yapay zekâya ipucu sorulmaz', (tester) async {
      final istemler = <String>[];
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: soruluClaude(istemler));
      await uzunEkran(tester);
      await oku(tester, 1, 'hello there friend');

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Reading accuracy'), findsOneWidget);
      expect(find.text(tamOkumaNotu('A2')), findsOneWidget);
      expect(find.byKey(const ValueKey('okunamayanlar-0')), findsNothing);
      expect(istemler, isEmpty, reason: 'tam okumada ücretli istek gitmez');
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(ilerleme.ozet.value.okumaSonPuan, 100);
      expect(seslendirilenler(), isEmpty);
      await ekraniKapat(tester);
    });

    testWidgets('atlanan kelimeler kırmızı listelenir; A2 öğrencisine Türkçe ipucu istenir ve seslendirilmez', (tester) async {
      final istemler = <String>[];
      await ekraniAc(
        tester,
        stt.SpeechToText.withMethodChannel(),
        claude: soruluClaude(istemler, ipucu: '"friend" kelimesini atladın; yeniden dene.'),
      );
      await uzunEkran(tester);
      await oku(tester, 1, 'hello there');

      expect(find.text('67%'), findsOneWidget);
      final okunamayanlar = tester.widget<Text>(find.byKey(const ValueKey('okunamayanlar-0')));
      expect(okunamayanlar.textSpan!.toPlainText(), 'Not recognized: friend');
      expect(find.textContaining('telaffuz ölçümü değildir'), findsOneWidget);
      expect(find.text('"friend" kelimesini atladın; yeniden dene.'), findsOneWidget);

      expect(istemler, hasLength(1));
      expect(istemler.single, contains('in Turkish'));
      expect(istemler.single, contains('not recognized: friend'));
      expect(seslendirilenler(), isEmpty, reason: 'Türkçe ipucu İngilizce sesle okunmaz');
      await ekraniKapat(tester);
    });

    testWidgets('B1 öğrencisine ipucu İngilizce istenir ve seslendirilir', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'B1'});
      final istemler = <String>[];
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: soruluClaude(istemler));
      await uzunEkran(tester);
      await oku(tester, 1, 'hello there');

      expect(istemler.single, isNot(contains('in Turkish')));
      expect(find.text('Great reading.'), findsOneWidget);
      expect(seslendirilenler(), ['Great reading.']);
      await ekraniKapat(tester);
    });

    testWidgets('ipucu beklenirken puan kartta görünür', (tester) async {
      final yanitBekleyen = Completer<void>();
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: bekletenClaude(yanitBekleyen));
      await oku(tester, 1, 'hello there');

      expect(find.text('67%'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text("Teacher's Note"), findsNothing);

      yanitBekleyen.complete();
      await bekle(tester);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text("Teacher's Note"), findsOneWidget);
      await ekraniKapat(tester);
    });

    testWidgets('metin isteği seviyenin sınırıyla ve uzunluğuyla gider', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      final istekler = <Map<dynamic, dynamic>>[];
      final claude = ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          istekler.add(jsonDecode(istek.body) as Map);
          return yanit(soruluYanit);
        }),
      );
      await ekraniAc(tester, stt.SpeechToText.withMethodChannel(), claude: claude);
      expect(istekler.single['max_tokens'], okumaMetniTokenSiniri('C1'));
      final String istem = (istekler.single['messages'] as List).last['content'].toString();
      expect(istem, contains('170-220 words'));
      expect(istem, contains('C1 level'));
      await ekraniKapat(tester);
    });

    testWidgets('küçük ekranda (360x640) soru kartı ve puanlı kart taşmaz', (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: OkumaPratigiEkrani(konusmaTanima: stt.SpeechToText.withMethodChannel(), claude: soruluClaude([])),
      ));
      await bekle(tester);
      // Üst başlık bu genişlikte test yazı tipiyle taşar (soru kartından bağımsız, eskiden beri).
      expect(tester.takeException(), isFlutterError);
      await oku(tester, 0, 'hello there');
      expect(find.text('29%'), findsOneWidget);
      await sec(tester, 0, 1);
      await sec(tester, 1, 1);
      await sec(tester, 2, 2);
      expect(find.text('Score: 2 / 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await ekraniKapat(tester);
    });
  });
}

/// Beklenmeyen bir hata fırlatan servis: [metin] verilirse okuma metnini döndürür, yalnızca
/// değerlendirme bozulur; verilmezse metin isteği de bozulur.
class _BozukClaude extends ClaudeServisi {
  _BozukClaude({this.metin}) : super(anahtar: 'test-anahtar', model: 'claude-haiku-5-5');

  final String? metin;

  @override
  Future<String> sor({
    required String sistem,
    required String istem,
    int maxTokens = ClaudeServisi.sohbetTokenSiniri,
    bool kesilirseHata = false,
  }) async {
    return metin ?? (throw StateError('beklenmeyen'));
  }

  @override
  Future<Map<String, dynamic>> jsonIste({
    required String sistem,
    required String istem,
    int maxTokens = ClaudeServisi.jsonTokenSiniri,
  }) async {
    throw StateError('beklenmeyen');
  }
}
