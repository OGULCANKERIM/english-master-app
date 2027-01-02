import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/hesap/profil_ekrani.dart';

import 'cizim_olcumu.dart';

/// `simdiYaz` çağrılarını sayar ve verilen işi döndürür; telefona ve belgeye dokunmaz.
class _SahteIlerlemeServisi extends IlerlemeServisi {
  _SahteIlerlemeServisi(this._gonder) : super(uidOku: () => null, arkaPlaniIzle: false);

  final Future<void> Function() _gonder;
  int simdiYazSayisi = 0;

  @override
  Future<void> simdiYaz() {
    simdiYazSayisi++;
    return _gonder();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final ogrenci = Kullanici.belgeden('o1', {'ad': 'Deniz', 'rol': 'ogrenci', 'seviye': 'B1'});
  final egitmen = Kullanici.belgeden('e1', {
    'ad': 'Ayşe',
    'rol': 'egitmen',
    'seviye': 'A1',
    'musaitGunler': ['Salı', 'Cuma'],
  });

  // Profil formu Firebase'siz kurulur. Form uzundur; bütün alanlar çizilsin diye ekran yüksek tutulur.
  Future<void> formuAc(WidgetTester tester, Kullanici kullanici, {int tema = 0}) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.themes[tema],
      home: HesapSayfasi(baslik: 'Profilim', child: ProfilFormu(kullanici: kullanici)),
    ));
    await tester.pump();
  }

  group('çip okunurluğu', () {
    // Çipin zemini çizim ağacından okunur; çipin kendi Material'i tema zeminini boyarsa kırılır.
    for (var tema = 0; tema < temaAdlari.length; tema++) {
      testWidgets('${temaAdlari[tema]} temasında öğrencinin seviye çipleri okunur', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await formuAc(tester, ogrenci, tema: tema);

        cipleriDenetle(tester, beklenenSayi: seviyeler.length, ortam: temaAdlari[tema]);
      });

      testWidgets('${temaAdlari[tema]} temasında eğitmenin müsait gün çipleri okunur', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await formuAc(tester, egitmen, tema: tema);

        expect(find.byType(FilterChip), findsNWidgets(haftaGunleri.length));
        cipleriDenetle(tester, beklenenSayi: haftaGunleri.length + seviyeler.length, ortam: temaAdlari[tema]);
      });
    }
  });

  group('eğitmenin seviyesi', () {
    const aciklama = 'Reading, Voice Studio ve Nova bu seviyeyle açılır. Yalnızca bu telefonda saklanır.';

    ChoiceChip cip(WidgetTester tester, String seviye) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, seviye));

    Future<void> kaydet(WidgetTester tester) async {
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('formda seviye seçilir; belgedeki A1 değil telefondaki kayıt seçili gelir', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      await formuAc(tester, egitmen);

      expect(find.text('Seviye'), findsOneWidget);
      expect(find.text(aciklama), findsOneWidget);
      for (final seviye in seviyeler) {
        expect(cip(tester, seviye).selected, seviye == 'C1', reason: seviye);
      }
    });

    testWidgets('telefonda kayıt yoksa A2 seçili gelir', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await formuAc(tester, egitmen);

      expect(cip(tester, 'A2').selected, isTrue);
      expect(cip(tester, 'A1').selected, isFalse);
    });

    testWidgets('seçilen seviye Kaydet ile telefona yazılır (profil kaydı başarısız olsa da)', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      await formuAc(tester, egitmen);

      await tester.tap(find.widgetWithText(ChoiceChip, 'B2'));
      await tester.pump();
      expect(cip(tester, 'B2').selected, isTrue);
      // Kaydet'e basılmadan telefondaki kayıt değişmez.
      expect(await yerelSeviye(), 'C1');

      await kaydet(tester);
      expect(await yerelSeviye(), 'B2');
      // Testte Firebase yok; profilin kalanı kaydedilemez ama seviye telefonda durur.
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsOneWidget);
      // Modüllerin okuduğu yer de aynı kaydı verir; belgedeki A1 kullanılmaz.
      expect(await mevcutSeviye(profilOku: () async => egitmen), 'B2');
    });

    testWidgets('seviyeye dokunmadan Kaydet telefondaki kaydı değiştirmez', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      await formuAc(tester, egitmen);

      await kaydet(tester);
      expect(await yerelSeviye(), 'C1');
    });

    testWidgets('öğrenci formunda profildeki seviye seçili gelir, telefon açıklaması yoktur', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      await formuAc(tester, ogrenci);

      expect(find.byType(ChoiceChip), findsNWidgets(seviyeler.length));
      expect(cip(tester, 'B1').selected, isTrue);
      expect(find.text(aciklama), findsNothing);
    });
  });

  group('çıkış onayı', () {
    Finder penceredeki(String etiket) => find.widgetWithText(TextButton, etiket);

    testWidgets('"Çıkış yap" önce onay sorar; "Vazgeç" hesabı açık bırakır', (tester) async {
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();

      expect(find.text('Hesaptan çıkılsın mı?'), findsOneWidget);
      // Onay verilmeden çıkış denenmez (Firebase'siz testte denenirse hata mesajı çıkardı).
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(penceredeki('Vazgeç'));
      await tester.pumpAndSettle();

      expect(find.text('Hesaptan çıkılsın mı?'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(ProfilFormu), findsOneWidget);
    });

    testWidgets('onay verilince çıkış denenir', (tester) async {
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      await tester.tap(penceredeki('Çıkış yap'));
      await tester.pumpAndSettle();

      expect(find.text('Hesaptan çıkılsın mı?'), findsNothing);
      // Testte Firebase yok: çıkışın denendiği, servisin verdiği mesajdan anlaşılır.
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsOneWidget);
    });

    testWidgets('pencere dışına dokunup kapatmak çıkış yapmaz', (tester) async {
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.text('Hesaptan çıkılsın mı?'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('çıkıştan önce ilerleme', () {
    final IlerlemeServisi asilServis = IlerlemeServisi.varsayilan;
    tearDown(() => IlerlemeServisi.varsayilan = asilServis);

    Finder penceredeki(String etiket) => find.widgetWithText(TextButton, etiket);

    test('bekleyen özet gönderilir ve bitmesi beklenir', () async {
      var bitti = false;
      final servis = _SahteIlerlemeServisi(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bitti = true;
      });

      await cikistanOnceIlerlemeyiGonder(servis: servis);

      expect(servis.simdiYazSayisi, 1);
      expect(bitti, isTrue);
    });

    test('internet yokken (gönderim bitmiyorken) en çok verilen süre kadar bekler', () async {
      final bitmeyen = Completer<void>();
      final servis = _SahteIlerlemeServisi(() => bitmeyen.future);
      final kronometre = Stopwatch()..start();

      await cikistanOnceIlerlemeyiGonder(servis: servis, sure: const Duration(milliseconds: 50));

      expect(servis.simdiYazSayisi, 1);
      expect(kronometre.elapsedMilliseconds, lessThan(1000));
    });

    test('gönderim hata verirse hata yutulur', () async {
      final servis = _SahteIlerlemeServisi(() async => throw StateError('yazılamadı'));

      await expectLater(cikistanOnceIlerlemeyiGonder(servis: servis), completes);
      await expectLater(
        cikistanOnceIlerlemeyiGonder(servis: _SahteIlerlemeServisi(() => throw StateError('hemen'))),
        completes,
      );
    });

    testWidgets('onaydan önce gönderilmez; onaydan sonra, çıkıştan önce gönderilir', (tester) async {
      final gonderim = Completer<void>();
      final servis = _SahteIlerlemeServisi(() => gonderim.future);
      IlerlemeServisi.varsayilan = servis;
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      expect(servis.simdiYazSayisi, 0);

      await tester.tap(penceredeki('Çıkış yap'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(servis.simdiYazSayisi, 1);
      // Gönderim sürerken çıkış henüz denenmedi (Firebase'siz testte denenirse hata mesajı çıkardı).
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsNothing);

      gonderim.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsOneWidget);
      expect(servis.simdiYazSayisi, 1);
    });

    testWidgets('gönderim bitmezse çıkış iki saniye sonra yine yapılır', (tester) async {
      final servis = _SahteIlerlemeServisi(() => Completer<void>().future);
      IlerlemeServisi.varsayilan = servis;
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      await tester.tap(penceredeki('Çıkış yap'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsNothing);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsOneWidget);
    });

    testWidgets('"Vazgeç" denirse hiçbir şey gönderilmez', (tester) async {
      final servis = _SahteIlerlemeServisi(() async {});
      IlerlemeServisi.varsayilan = servis;
      await formuAc(tester, ogrenci);

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      await tester.tap(penceredeki('Vazgeç'));
      await tester.pumpAndSettle();

      expect(servis.simdiYazSayisi, 0);
    });
  });
}
