import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/profil_ekrani.dart';

import 'cizim_olcumu.dart';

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
        cipleriDenetle(tester, beklenenSayi: haftaGunleri.length, ortam: temaAdlari[tema]);
      });
    }
  });
}
