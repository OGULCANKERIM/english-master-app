import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';

/// Kartta ve quizde büyük puntoyla yazılan kelime: uzun sözcük harf ortasından bölünmez.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const stil = TextStyle(fontSize: 50, height: 1.0);

  Future<void> goster(WidgetTester tester, String metin, {double genislik = 240}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: genislik, child: KelimeBasligi(metin, stil: stil)))),
    ));
  }

  testWidgets('sığmayan uzun sözcük tek satırda kalır ve genişliğe sığacak kadar küçülür', (tester) async {
    await goster(tester, 'internationalization');
    final boyut = tester.getSize(find.byType(KelimeBasligi));
    expect(boyut.width, lessThanOrEqualTo(240));
    // İki satıra bölünseydi yükseklik en az 100 olurdu.
    expect(boyut.height, lessThan(50));
    expect(find.text('internationalization'), findsOneWidget);
  });

  testWidgets('sığan kısa kelime küçültülmez', (tester) async {
    await goster(tester, 'cat');
    expect(tester.getSize(find.byType(KelimeBasligi)).height, 50);
  });

  testWidgets('birden çok sözcük yalnızca sözcük aralarında alt satıra geçer', (tester) async {
    await goster(tester, 'take care of');
    // Test yazı tipinde her harf 50 birim: "take care" 240'a sığmaz, sözcükler alt alta dizilir.
    expect(tester.getSize(find.byType(KelimeBasligi)).height, 150);
    for (final sozcuk in ['take', 'care', 'of']) {
      expect(tester.getSize(find.text(sozcuk)).height, 50, reason: sozcuk);
    }
    expect(find.bySemanticsLabel('take care of'), findsOneWidget);
  });

  testWidgets('quiz sorusundaki uzun kelime harf ortasından bölünmez', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final liste = [
      for (var i = 0; i < 4; i++) {'ing': 'internationalization$i', 'tr': 'anlam$i', 'type': 'n', 'lvl': 'A1', 'sentence': ''},
    ];
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[0], home: TestEkrani(tumKelimeler: liste)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('START TEST'));
    await tester.pump(const Duration(milliseconds: 600));

    final boyut = tester.getSize(find.byType(KelimeBasligi));
    expect(boyut.width, lessThanOrEqualTo(360));
    expect(boyut.height, lessThan(70));
  });
}
