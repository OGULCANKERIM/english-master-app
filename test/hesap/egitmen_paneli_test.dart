import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/hesap/egitmen/ogrenci_listesi.dart';
import 'package:yeni_english/hesap/egitmen_ekranlari.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/randevu_bolumu.dart';

Kullanici kisi(String uid, String ad, {String rol = rolOgrenci}) => Kullanici(
  uid: uid,
  ad: ad,
  rol: rol,
  seviye: 'A2',
  hedef: '',
  egitmenId: rol == rolOgrenci ? 'e1' : null,
  tanitim: '',
  uzmanliklar: const [],
  diller: '',
  musaitGunler: const [],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  late StreamController<List<Kullanici>> ogrenciler;
  late StreamController<List<Sohbet>> sohbetler;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ogrenciler = StreamController<List<Kullanici>>();
    sohbetler = StreamController<List<Sohbet>>();
  });

  // Hiç dinlenmemiş akışın close() Future'ı tamamlanmaz; beklenmez.
  tearDown(() {
    unawaited(ogrenciler.close());
    unawaited(sohbetler.close());
  });

  Future<void> paneliAc(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: EgitmenPaneliEkrani(
          egitmen: kisi('e1', 'Ayşe Hoca', rol: rolEgitmen),
          ogrenciAkisi: () => ogrenciler.stream,
          sohbetAkisi: () => sohbetler.stream,
          saat: () => DateTime(2027, 1, 20, 12),
        ),
      ),
    );
    // Yükleme göstergesi sonsuz döner; pumpAndSettle yerine sabit pump.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('öğrenciler tek listede ve randevuların üstünde', (tester) async {
    await paneliAc(tester);
    ogrenciler.add([kisi('o1', 'Ali'), kisi('o2', 'Veli')]);
    await tester.pump();
    sohbetler.add(const []);
    await tester.pump();

    expect(find.byType(OgrenciListesiBolumu), findsOneWidget);
    expect(find.byType(RandevuBolumu), findsOneWidget);
    expect(find.text('Öğrencilerim (2)'), findsOneWidget);
    expect(find.text('Speaking randevuları (0)'), findsOneWidget);
    // Her öğrenci bir kez listelenir.
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('Veli'), findsOneWidget);
    expect(find.byType(OgrenciKarti), findsNWidgets(2));

    final ogrenciBasligi = tester.getTopLeft(find.text('Öğrencilerim (2)')).dy;
    final sonKart = tester.getBottomLeft(find.byType(OgrenciKarti).last).dy;
    final randevuBasligi = tester
        .getTopLeft(find.text('Speaking randevuları (0)'))
        .dy;
    expect(ogrenciBasligi, lessThan(randevuBasligi));
    expect(sonKart, lessThan(randevuBasligi));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hiç öğrenci yokken açıklama randevuların üstünde görünür', (
    tester,
  ) async {
    await paneliAc(tester);
    ogrenciler.add(const []);
    await tester.pump();

    expect(find.text(ogrenciYokAciklamasi), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text(ogrenciYokAciklamasi)).dy,
      lessThan(tester.getTopLeft(find.text('Speaking randevuları (0)')).dy),
    );
    // Randevu bölümü olduğu gibi çalışır.
    expect(find.text('Öğrenci ekle'), findsOneWidget);
    expect(find.textContaining('Henüz öğrenci eklemedin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Eğitmen değiştirme onayı', () {
    Future<void> ac(WidgetTester tester, {required bool baskaEgitmenVar}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: EgitmenProfilEkrani(egitmen: kisi('e2', 'Ayşe Hoca', rol: rolEgitmen), baskaEgitmenVar: baskaEgitmenVar),
        ),
      );
      await tester.pump();
      await tester.ensureVisible(find.text('Bu eğitmeni seç'));
      await tester.tap(find.text('Bu eğitmeni seç'));
      await tester.pump();
    }

    testWidgets('başka eğitmeni olan öğrenci seçmeden önce uyarılır', (tester) async {
      await ac(tester, baskaEgitmenVar: true);

      expect(find.text('Eğitmeni değiştir'), findsOneWidget);
      expect(find.textContaining('sohbetin kapanır'), findsOneWidget);
      expect(find.textContaining('Ayşe Hoca ilerleme özetini görür'), findsOneWidget);

      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      // Vazgeçince seçim başlamaz; düğme yerinde ve ekran açık kalır.
      expect(find.text('Eğitmeni değiştir'), findsNothing);
      expect(find.text('Bu eğitmeni seç'), findsOneWidget);
    });

    testWidgets('eğitmeni olmayan öğrenciye onay sorulmaz', (tester) async {
      await ac(tester, baskaEgitmenVar: false);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Eğitmeni değiştir'), findsNothing);
    });
  });
}
