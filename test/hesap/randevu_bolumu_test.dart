import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/randevu.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';
import 'package:yeni_english/hesap/randevu_bolumu.dart';

import 'cizim_olcumu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  // [tema] uygulamanın tema listesindeki sıradır; 0 varsayılan (açık) temadır. Form her temada
  // koyu zeminlidir. Tema listesi yazı tipi istediği için test gövdesinde kurulur.
  Future<void> paneliAc(WidgetTester tester, {int tema = 0}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.themes[tema],
      home: const Scaffold(
        backgroundColor: Color(0xFF0f0c29),
        body: SingleChildScrollView(child: RandevuBolumu(egitmenId: 'e1')),
      ),
    ));
    // Yükleme göstergesi sonsuz döner; pumpAndSettle yerine sabit pump.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> formuAc(WidgetTester tester) async {
    await tester.tap(find.text('Öğrenci ekle'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('hiç kayıt yokken boş durum yazısı görünür, örnek öğrenci çıkmaz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester);

    expect(find.text('Speaking randevuları (0)'), findsOneWidget);
    expect(find.textContaining('Henüz öğrenci eklemedin'), findsOneWidget);
    expect(find.text('Elif Kaya'), findsNothing);
    expect(find.text('Can Demir'), findsNothing);
  });

  // Çipin zemini widget'a verilen renkten değil çizim ağacından okunur; çipin kendi Material'i
  // açık temalarda neredeyse beyaz bir zemin boyarsa bu testler kırılır.
  for (var tema = 0; tema < temaAdlari.length; tema++) {
    testWidgets('${temaAdlari[tema]} temasında form çiplerinin yazısı çizilen zeminde okunur', (tester) async {
      SharedPreferences.setMockInitialValues({});
      expect(AppThemes.themes, hasLength(temaAdlari.length));
      await paneliAc(tester, tema: tema);
      await formuAc(tester);

      cipleriDenetle(tester, beklenenSayi: seviyeler.length + randevuGunleri.length, ortam: temaAdlari[tema]);
    });
  }

  testWidgets('seçili çip seçili olmayandan ayırt edilir ve dokununca seçim değişir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester);
    await formuAc(tester);

    ChoiceChip cip(String etiket) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, etiket));
    Color cizilenZemin(String etiket) => cipiOlc(tester, find.widgetWithText(RawChip, etiket)).zeminler.single;

    expect(cip('A2').selected, isTrue);
    expect(cip('B1').selected, isFalse);
    expect(cizilenZemin('A2'), isSameColorAs(hesapVurgu));
    // Seçili çipin çizilen zemini, seçili olmayanınkinden belirgin biçimde farklıdır.
    expect(karsitlik(cizilenZemin('A2'), cizilenZemin('B1')), greaterThan(2.0));
    expect(cip('A2').showCheckmark, isNot(false));

    await tester.tap(find.widgetWithText(ChoiceChip, 'B1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(cip('B1').selected, isTrue);
    expect(cip('A2').selected, isFalse);
  });

  testWidgets('çiplerin çizilen renkleri açık ve koyu temada aynıdır', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final olcumler = <List<Color>>[];
    for (final tema in [0, 1]) {
      await paneliAc(tester, tema: tema);
      await formuAc(tester);
      final CipOlcumu secili = cipiOlc(tester, find.widgetWithText(RawChip, 'A2'));
      final CipOlcumu seciliDegil = cipiOlc(tester, find.widgetWithText(RawChip, 'C2'));
      expect(seciliDegil.yazi, Colors.white);
      olcumler.add([secili.yazi, ...secili.zeminler, seciliDegil.yazi, ...seciliDegil.zeminler]);
      // Sonraki tema için açık formu kapat.
      await tester.pumpWidget(const SizedBox());
    }
    expect(olcumler[0], olcumler[1]);
  });
}
