import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/hocama_gonder.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  List<Map<String, String>> kelimeler(int adet, {String lvl = 'A1'}) => [
        for (var i = 0; i < adet; i++) {'ing': 'word$i', 'tr': 'anlam$i', 'type': 'n', 'lvl': lvl, 'sentence': ''},
      ];
  Future<void> bekle(WidgetTester tester, [int ms = 600]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  String dogruCevap(WidgetTester tester) {
    final soru = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').firstWhere((m) => m.startsWith('word'));
    return soru.replaceFirst('word', 'anlam');
  }

  testWidgets('gönderim sürerken sonuç penceresi kapatılırsa bildirim hata atmaz', (tester) async {
    SharedPreferences.setMockInitialValues({});
    hocamaGonderBelleginiSifirla();
    IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final bekleyen = Completer<void>();
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.themes[0],
      home: TestEkrani(
        tumKelimeler: kelimeler(5),
        hocaHedefiBul: () async => const HocaHedefi(ogrenciId: 'o1', egitmenId: 'e1'),
        hocaGonderici: ({required String ogrenciId, required String egitmenId, required String metin}) => bekleyen.future,
      ),
    ));
    await bekle(tester);
    await tester.tap(find.text('START TEST'));
    await bekle(tester);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text(dogruCevap(tester)));
      await bekle(tester, 1700);
    }
    await tester.tap(find.widgetWithText(OutlinedButton, 'Eğitmenime gönder'));
    await bekle(tester);
    await tester.tap(find.text('Gönder'));
    await bekle(tester);
    // Çevrimdışı: gönderim bekliyor. Öğrenci pencereyi kapatır.
    await tester.tap(find.text('Close'));
    await bekle(tester);
    expect(find.text('Select Level for Quiz'), findsOneWidget);
    // Süre dolunca "sırada" bildirimi kapanmış pencerenin bildirim alanına gitmeye çalışır.
    await tester.pump(const Duration(seconds: 16));
    await bekle(tester);
    expect(tester.takeException(), isNull);
  });
}
