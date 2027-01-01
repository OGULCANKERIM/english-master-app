import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/randevu.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';
import 'package:yeni_english/hesap/randevu_bolumu.dart';

/// WCAG karşıtlık oranı (1–21).
double karsitlik(Color a, Color b) {
  final double la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Uygulamanın varsayılan teması gibi açık bir tema; form ise her temada koyu zeminlidir.
  final acikTema = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6366F1)),
  );

  Future<void> paneliAc(WidgetTester tester, {ThemeData? tema}) async {
    await tester.pumpWidget(MaterialApp(
      theme: tema ?? acikTema,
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

  Color etiketRengi(WidgetTester tester, String etiket) {
    final yazi = tester.widget<RichText>(
      find.descendant(of: find.widgetWithText(ChoiceChip, etiket), matching: find.byType(RichText)),
    );
    return yazi.text.style!.color!;
  }

  testWidgets('hiç kayıt yokken boş durum yazısı görünür, örnek öğrenci çıkmaz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester);

    expect(find.text('Speaking randevuları (0)'), findsOneWidget);
    expect(find.textContaining('Henüz öğrenci eklemedin'), findsOneWidget);
    expect(find.text('Elif Kaya'), findsNothing);
    expect(find.text('Can Demir'), findsNothing);
  });

  testWidgets('açık temada form çiplerinin yazısı koyu zeminde okunur', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester);
    await formuAc(tester);

    final Color zemin = tester.widget<BottomSheet>(find.byType(BottomSheet)).backgroundColor!;
    expect(zemin.computeLuminance(), lessThan(0.05), reason: 'form zemini koyu olmalı');

    for (final etiket in [...seviyeler, ...randevuGunleri]) {
      final cip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, etiket));
      final Color cipZemini = cip.selected ? cip.selectedColor! : Color.alphaBlend(cip.backgroundColor!, zemin);
      // WCAG AA: normal boyutlu yazı için en az 4,5:1.
      expect(karsitlik(etiketRengi(tester, etiket), cipZemini), greaterThan(4.5), reason: etiket);
    }
  });

  testWidgets('seçili çip seçili olmayandan ayırt edilir ve dokununca seçim değişir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester);
    await formuAc(tester);

    ChoiceChip cip(String etiket) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, etiket));
    final Color zemin = tester.widget<BottomSheet>(find.byType(BottomSheet)).backgroundColor!;

    expect(cip('A2').selected, isTrue);
    expect(cip('B1').selected, isFalse);
    expect(cip('A2').selectedColor, hesapVurgu);
    // Seçili dolgu, seçili olmayan dolgudan ve form zemininden belirgin biçimde farklıdır.
    final Color seciliDegil = Color.alphaBlend(cip('B1').backgroundColor!, zemin);
    expect(karsitlik(cip('A2').selectedColor!, seciliDegil), greaterThan(2.0));
    expect(cip('A2').showCheckmark, isNot(false));

    await tester.tap(find.widgetWithText(ChoiceChip, 'B1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(cip('B1').selected, isTrue);
    expect(cip('A2').selected, isFalse);
  });

  testWidgets('koyu temada da aynı renkler kullanılır', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await paneliAc(tester, tema: ThemeData(brightness: Brightness.dark));
    await formuAc(tester);

    expect(etiketRengi(tester, 'A1'), Colors.white);
    expect(etiketRengi(tester, 'Pazartesi'), Colors.white);
  });
}
