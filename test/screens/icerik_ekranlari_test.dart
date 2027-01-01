import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/icerik_onbellek.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/eslestirme_modulu.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';
import 'package:yeni_english/screens/reels_modulu.dart';

class BellekDeposu implements IcerikDeposu {
  final Map<String, List<int>> kayit = {};

  @override
  Future<List<int>?> oku(String sayfa) async => kayit[sayfa];

  @override
  Future<void> yaz(String sayfa, List<int> baytlar) async => kayit[sayfa] = baytlar;
}

/// Word Vault, Word Match ve Cinematic Mode: liste indirilemeyince çıkış yolu ve önbellek.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  late BellekDeposu depo;
  final eskiDepo = IcerikOnbellek.depo;
  int istekSayisi = 0;
  bool agVar = false;
  String govde = '[]';

  String kelimeler(int adet) => json.encode([
        for (var i = 0; i < adet; i++) {'ing': 'word$i', 'tr': 'anlam$i', 'type': 'n', 'lvl': 'A1', 'sentence': ''},
      ]);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    depo = BellekDeposu();
    IcerikOnbellek.depo = depo;
    istekSayisi = 0;
    agVar = false;
    govde = '[]';
    IcerikOnbellek.istemci = MockClient((_) async {
      istekSayisi++;
      if (!agVar) throw const SocketException('internet yok');
      return http.Response.bytes(utf8.encode(govde), 200);
    });
  });

  tearDown(() {
    IcerikOnbellek.istemci = null;
    IcerikOnbellek.depo = eskiDepo;
  });

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester, [int ms = 1000]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> ac(WidgetTester tester, Widget ekran) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[0], home: ekran));
    await bekle(tester);
  }

  group('Word Vault', () {
    testWidgets('internet ve önbellek yoksa Türkçe açıklama ve "Tekrar dene" çıkar; düğme listeyi getirir', (tester) async {
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('İçerik indirilemedi'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(istekSayisi, 1);

      agVar = true;
      govde = kelimeler(6);
      await tester.tap(find.text('Tekrar dene'));
      await bekle(tester);
      expect(istekSayisi, 2);
      expect(find.text('Tekrar dene'), findsNothing);
      expect(find.text('0 / 6 Learned'), findsOneWidget);
    });

    testWidgets('internet yokken son indirilen liste gösterilir ve not düşülür', (tester) async {
      depo.kayit['WORD'] = utf8.encode(kelimeler(5));
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(find.text('0 / 5 Learned'), findsOneWidget);
      expect(find.text(icerikOnbellekNotu), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('sunucu boş liste verince eski liste gösterilir ama "internete ulaşılamadı" denmez', (tester) async {
      depo.kayit['WORD'] = utf8.encode(kelimeler(5));
      agVar = true;
      govde = '[]';
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(find.text('0 / 5 Learned'), findsOneWidget);
      expect(find.text(icerikBosYanitNotu), findsOneWidget);
      expect(find.text(icerikOnbellekNotu), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('başarılı indirme telefona yazılır', (tester) async {
      agVar = true;
      govde = kelimeler(4);
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(find.text('0 / 4 Learned'), findsOneWidget);
      expect(find.text(icerikOnbellekNotu), findsNothing);
      expect(utf8.decode(depo.kayit['WORD']!), govde);
    });
  });

  group('Word Vault boş deste', () {
    testWidgets('süzgeç boş sonuç verince kupa değil açıklama çıkar; "Süzgeçleri temizle" desteyi geri getirir', (tester) async {
      agVar = true;
      govde = kelimeler(5);
      await ac(tester, const SeviyeliKelimeEkrani());

      // Yan menüden "Z" harfini seç: "word..." kelimelerinin hiçbiri uymaz.
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.text('Letter'));
      await bekle(tester);
      await tester.tap(find.text('Z'));
      await bekle(tester);
      Navigator.of(tester.element(find.text('FILTERS'))).pop();
      await bekle(tester);

      expect(find.text('Amazing!'), findsNothing);
      expect(find.text('Bu süzgeçte kelime yok'), findsOneWidget);

      await tester.tap(find.text('Süzgeçleri temizle'));
      await bekle(tester);
      expect(find.text('Bu süzgeçte kelime yok'), findsNothing);
      expect(find.text('0 / 5 Learned'), findsOneWidget);
    });

    testWidgets('seviyede hiç kelime yoksa bunu söyler, temizlenecek süzgeç düğmesi göstermez', (tester) async {
      agVar = true;
      govde = kelimeler(5).replaceAll('"A1"', '"B1"');
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(find.text('Amazing!'), findsNothing);
      expect(find.text('Bu seviyede henüz kelime yok'), findsOneWidget);
      expect(find.text('Süzgeçleri temizle'), findsNothing);
    });

    testWidgets('bütün kartlar öğrenilince tebrik ekranı eskisi gibi çıkar', (tester) async {
      agVar = true;
      govde = kelimeler(1);
      await ac(tester, const SeviyeliKelimeEkrani());
      await tester.tap(find.byIcon(Icons.check_circle_rounded));
      await bekle(tester);
      expect(find.text('Amazing!'), findsOneWidget);
      expect(find.text('Bu süzgeçte kelime yok'), findsNothing);
    });
  });

  group('Word Vault sesli okuma', () {
    const kanal = MethodChannel('flutter_tts');
    late List<String> cagrilar;

    setUp(() {
      cagrilar = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (cagri) async {
        cagrilar.add(cagri.method);
        return cagri.method == 'getVoices' ? <dynamic>[] : 1;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(kanal, null);
    });

    testWidgets('ekrandan çıkınca okuma durdurulur', (tester) async {
      agVar = true;
      govde = kelimeler(5);
      await ac(tester, const SeviyeliKelimeEkrani());
      expect(cagrilar, isNot(contains('stop')));

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pump();
      expect(cagrilar, contains('stop'));
    });

    testWidgets('quize geçerken okuma durdurulur', (tester) async {
      agVar = true;
      govde = kelimeler(5);
      await ac(tester, const SeviyeliKelimeEkrani());
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.text('Vocabulary Test'));
      await bekle(tester);
      expect(find.text('Select Level for Quiz'), findsOneWidget);
      expect(cagrilar, contains('stop'));
    });
  });

  testWidgets('Word Vault kartındaki uzun kelime harf ortasından bölünmez', (tester) async {
    agVar = true;
    govde = json.encode([
      {'ing': 'internationalization', 'tr': 'uluslararasılaştırma', 'type': 'n', 'lvl': 'A1', 'sentence': ''},
    ]);
    await ac(tester, const SeviyeliKelimeEkrani());

    final boyut = tester.getSize(find.byType(KelimeBasligi));
    // Kartın iç genişliği 540 - 48 - 70 = 422; iki satıra bölünseydi yükseklik 100'ü geçerdi.
    expect(boyut.width, lessThanOrEqualTo(422));
    expect(boyut.height, lessThan(80));
  });

  group('Word Match', () {
    testWidgets('liste gelmezse "Tekrar dene" çıkar; düğme oyunu kurar', (tester) async {
      await ac(tester, const EslestirmeModulu());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('İçerik indirilemedi'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

      agVar = true;
      govde = kelimeler(8);
      await tester.tap(find.text('Tekrar dene'));
      await bekle(tester);
      expect(find.text('Tekrar dene'), findsNothing);
      expect(find.byType(GridView), findsOneWidget);
    });

    testWidgets('internet yokken önbellekteki kelimelerle oynanır', (tester) async {
      depo.kayit['WORD'] = utf8.encode(kelimeler(8));
      await ac(tester, const EslestirmeModulu());
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text(icerikOnbellekNotu), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('dörtten az kelime varsa Türkçe açıklama çıkar', (tester) async {
      agVar = true;
      govde = kelimeler(3);
      await ac(tester, const EslestirmeModulu());
      expect(find.textContaining('yeterli sayıda farklı kelime yok'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });
  });

  group('Cinematic Mode', () {
    testWidgets('liste gelmezse açıklama, geri oku ve "Tekrar dene" çıkar; düğme yeniden dener', (tester) async {
      await ac(tester, const FilmKesitleriEkrani());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('İçerik indirilemedi'), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(istekSayisi, 1);

      await tester.tap(find.text('Tekrar dene'));
      await bekle(tester);
      expect(istekSayisi, 2);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });

    testWidgets('tabloda video yoksa bunu söyler', (tester) async {
      agVar = true;
      govde = '[{"videoUrl":""}]';
      await ac(tester, const FilmKesitleriEkrani());
      expect(find.textContaining('Henüz video eklenmemiş'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);
    });
  });
}
