import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/ayarlar.dart';
import 'package:yeni_english/core/destek_bilgisi.dart';
import 'package:yeni_english/core/globals.dart';
import 'package:yeni_english/core/nova_dili.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/ayarlar_ekrani.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Sesli okuma eklentisinin yerine geçer; yapılan çağrıları toplar.
  final List<MethodCall> ttsCagrilari = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');

  setUp(() {
    ttsCagrilari.clear();
    SharedPreferences.setMockInitialValues({});
    sonHatayiUnut();
    firebaseBaslatmaHatasi = null;
    appThemeNotifier.value = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return 1;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(ttsKanali, null);
  });

  Future<void> ekraniAc(WidgetTester tester, {Future<DestekBilgisi> Function()? destekBilgisiTopla}) async {
    // Bütün bölümler görünsün diye uzun bir ekran.
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ValueListenableBuilder<int>(
        valueListenable: appThemeNotifier,
        builder: (context, secili, _) => MaterialApp(
          theme: AppThemes.themes[secili],
          home: AyarlarEkrani(destekBilgisiTopla: destekBilgisiTopla),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('başlıklar, beş tema ve sürüm satırı görünür', (tester) async {
    await ekraniAc(tester);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('AI Voice'), findsOneWidget);
    expect(find.text("Nova's Language"), findsOneWidget);
    for (final ad in temaAdlari) {
      expect(find.text(ad), findsOneWidget);
    }
    expect(find.text('English Master $uygulamaSurumu'), findsOneWidget);
  });

  test('uygulamaSurumu pubspec.yaml içindeki sürümle aynıdır', () {
    // Testler paket kökünden çalışır. İki değer birlikte güncellenmezse güncelleme penceresi yanılır.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final eslesme = RegExp(r'^version:\s*(\d+\.\d+\.\d+)\+\d+\s*$', multiLine: true).firstMatch(pubspec);
    expect(eslesme, isNotNull, reason: 'pubspec.yaml içinde "version: X.Y.Z+N" satırı bulunamadı');
    expect(uygulamaSurumu, eslesme!.group(1));
  });

  testWidgets('temaya basınca tema değişir ve telefona kaydedilir', (tester) async {
    await ekraniAc(tester);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.tap(find.text('Velvet Violet'));
    await tester.pumpAndSettle();

    expect(appThemeNotifier.value, 2);
    expect((await SharedPreferences.getInstance()).getInt('app_theme_index'), 2);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('Nova dili varsayılan Türkçedir; English seçilince kaydedilir', (tester) async {
    await ekraniAc(tester);
    SegmentedButton<NovaDili> dugme() => tester.widget(find.byType(SegmentedButton<NovaDili>));
    expect(dugme().selected, {NovaDili.turkce});

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(dugme().selected, {NovaDili.ingilizce});
    expect(await novaDiliniOku(), NovaDili.ingilizce);
  });

  testWidgets('kayıtlı Nova dili ekran açılınca seçili gelir', (tester) async {
    SharedPreferences.setMockInitialValues({'nova_dili': 'en'});
    await ekraniAc(tester);
    final dugme = tester.widget<SegmentedButton<NovaDili>>(find.byType(SegmentedButton<NovaDili>));
    expect(dugme.selected, {NovaDili.ingilizce});
  });

  testWidgets('kayıtlı ses ayarları kaydırıcılara yüklenir', (tester) async {
    SharedPreferences.setMockInitialValues({'tts_perde': 1.5, 'tts_hiz': 0.8});
    await ekraniAc(tester);
    final kaydiricilar = tester.widgetList<Slider>(find.byType(Slider)).toList();
    expect(kaydiricilar.length, 2);
    expect(kaydiricilar[0].value, 1.5);
    expect(kaydiricilar[1].value, 0.8);
  });

  testWidgets('"Save & Listen" ses ayarını kaydeder ve örnek cümleyi okutur', (tester) async {
    await ekraniAc(tester);

    await tester.tap(find.text('Save & Listen'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('tts_perde'), varsayilanTtsPerde);
    expect(prefs.getDouble('tts_hiz'), varsayilanTtsHiz);
    expect(ttsCagrilari.map((c) => c.method), containsAllInOrder(['setLanguage', 'setPitch', 'setSpeechRate', 'speak']));
    expect(find.text('Voice settings saved.'), findsOneWidget);
  });

  group('destek bilgisi', () {
    // Pano çağrılarını toplar; [hata] verilirse pano yazmayı reddeder.
    List<MethodCall> panoyuDinle({bool hata = false}) {
      final cagrilar = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (cagri) async {
        if (cagri.method == 'Clipboard.setData') {
          cagrilar.add(cagri);
          if (hata) throw PlatformException(code: 'pano-yok');
        }
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      return cagrilar;
    }

    const ornek = DestekBilgisi(
      surum: '9.9.9',
      derlemeTuru: 'yayın',
      hesap: 'd***@g***.com (öğrenci)',
      yapayZekaAnahtari: 'var',
      firebase: 'başlatıldı',
      telefonDili: 'tr_TR',
      platform: 'android 14',
      sonHata: '2027-01-05 09:07 — StateError: Bad state: bozuldu',
      sonYapayZekaHatasi: '2027-01-05 09:10 — HTTP 401 - authentication_error',
      uzakAyar: 'yapay zekâ açık | model: derlemedeki | içerik adresi: varsayılan | duyuru: yok',
    );

    testWidgets('Firebase yokken ve girişsiz çökmeden görünür', (tester) async {
      await ekraniAc(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Destek bilgisi'), findsOneWidget);
      expect(find.text('Sürüm'), findsOneWidget);
      expect(find.text(uygulamaSurumu), findsOneWidget);
      expect(find.text('Derleme'), findsOneWidget);
      expect(find.text('hata ayıklama'), findsOneWidget);
      expect(find.text('Hesap'), findsOneWidget);
      expect(find.text('giriş yok'), findsOneWidget);
      expect(find.text('Yapay zekâ anahtarı'), findsOneWidget);
      expect(find.text('Firebase'), findsOneWidget);
      expect(find.text('başlatılamadı'), findsOneWidget);
      expect(find.text('Telefon dili'), findsOneWidget);
      expect(find.text('Platform'), findsOneWidget);
      expect(find.text('Son hata'), findsOneWidget);
      expect(find.text('Kopyala'), findsOneWidget);
    });

    testWidgets('"Kopyala" bütün satırları düz metin olarak panoya koyar', (tester) async {
      final pano = panoyuDinle();
      await ekraniAc(tester, destekBilgisiTopla: () async => ornek);
      expect(find.text('d***@g***.com (öğrenci)'), findsOneWidget);

      await tester.tap(find.text('Kopyala'));
      await tester.pumpAndSettle();

      expect(pano, hasLength(1));
      expect((pano.single.arguments as Map)['text'], ornek.duzMetin);
      expect(find.textContaining('Destek bilgisi kopyalandı'), findsOneWidget);
    });

    testWidgets('pano yazılamazsa çökmez, ekran görüntüsü önerir', (tester) async {
      panoyuDinle(hata: true);
      await ekraniAc(tester, destekBilgisiTopla: () async => ornek);

      await tester.tap(find.text('Kopyala'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Kopyalanamadı'), findsOneWidget);
    });

    testWidgets('bilgi toplanamazsa ekranın geri kalanı yine açılır', (tester) async {
      await ekraniAc(tester, destekBilgisiTopla: () async => throw StateError('okunamadı'));

      expect(tester.takeException(), isNull);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.textContaining('Destek bilgisi okunamadı'), findsOneWidget);
      expect(find.text('Kopyala'), findsNothing);
    });
  });
}
