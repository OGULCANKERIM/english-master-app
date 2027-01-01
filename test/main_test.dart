import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/destek_bilgisi.dart';
import 'package:yeni_english/core/icerik_onbellek.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/core/uzak_ayar.dart';
import 'package:yeni_english/main.dart';
import 'package:yeni_english/screens/ana_menu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Sistem kanalına giden çağrılar (ekran yönü isteği buradan geçer).
  final List<MethodCall> sistemCagrilari = [];

  // Test ortamında Poppins yazı tipi indirilemez; temalar ilk kez burada, yazı tipi hatasını
  // yutan bir bölgede kurulur. Yoksa bu dosya tek başına koşunca (CI böyle koşar) temayı ilk
  // kuran test düşer.
  setUpAll(() async {
    await runZonedGuarded(() async {
      AppThemes.themes;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }, (_, _) {});
  });

  setUp(() {
    sistemCagrilari.clear();
    SharedPreferences.setMockInitialValues({});
    firebaseBaslatmaHatasi = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (cagri) async {
      sistemCagrilari.add(cagri);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('uzaktan gelen içerik adresi içerik önbelleğine bağlanır', () {
    addTearDown(() {
      UzakAyar.icerikAdresiDinleyici = null;
      icerikTabanAdresiniAyarla(null);
    });
    uzakAyarlariBagla();

    UzakAyar.icerikAdresiDinleyici!('https://ornek.example/tablo');
    expect(icerikTabanAdresi, 'https://ornek.example/tablo');

    // Bozuk değer varsayılana döndürür.
    UzakAyar.icerikAdresiDinleyici!('http://guvensiz.example');
    expect(icerikTabanAdresi, varsayilanIcerikTabanAdresi);
  });

  test('açılışta ekran yönü dikeye kilitlenir', () async {
    await uygulamayiHazirla(firebaseBaslat: () async {});

    final yon = sistemCagrilari.where((c) => c.method == 'SystemChrome.setPreferredOrientations').toList();
    expect(yon, hasLength(1));
    expect(yon.single.arguments, ['DeviceOrientation.portraitUp']);
  });

  test('Firebase başlatılınca hata kaydı boş kalır', () async {
    firebaseBaslatmaHatasi = 'eski hata';
    await uygulamayiHazirla(firebaseBaslat: () async {});
    expect(firebaseBaslatmaHatasi, isNull);
  });

  testWidgets('Firebase hiç yanıt vermezse 15 saniye sonra beklemeden vazgeçilir', (tester) async {
    bool bitti = false;
    unawaited(uygulamayiHazirla(firebaseBaslat: () => Completer<void>().future).then((_) => bitti = true));

    await tester.pump(const Duration(seconds: 14));
    expect(bitti, isFalse);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(bitti, isTrue);
    expect(firebaseBaslatmaHatasi, startsWith('TimeoutException'));
  });

  testWidgets('Firebase başlatılamazsa uygulama yine ana menüye açılır', (tester) async {
    tester.view.physicalSize = const Size(400, 850);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(() => uygulamayiHazirla(firebaseBaslat: () async => throw StateError('google-services yok')));
    expect(firebaseBaslatmaHatasi, 'StateError: Bad state: google-services yok');

    await tester.pumpWidget(const IngilizceUygulamam());
    // Açılış kapısı: 1 sn bekleme, 1,2 sn büyüme, 0,8 sn geçiş.
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(AnaMenuEkrani), findsOneWidget);

    // Menüdeki sürekli animasyonlar test bitmeden dursun.
    await tester.pumpWidget(const SizedBox());
  });
}
