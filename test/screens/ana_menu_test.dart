import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/hesap/mesaj_rozeti.dart';
import 'package:yeni_english/hesap/sohbet_ekrani.dart';
import 'package:yeni_english/screens/ana_menu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Menüyü verilen ekran boyutunda açar; çizim sırasında bildirilen hataları döndürür.
  /// Nova düğmesi sürekli döndüğü için pumpAndSettle yerine sabit pump kullanılır.
  Future<List<FlutterErrorDetails>> menuyuAc(WidgetTester tester, Size boyut, {Stream<int>? okunmamis}) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final hatalar = <FlutterErrorDetails>[];
    final eski = FlutterError.onError;
    FlutterError.onError = hatalar.add;
    await tester.pumpWidget(MaterialApp(home: AnaMenuEkrani(okunmamis: okunmamis ?? Stream<int>.value(0))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    FlutterError.onError = eski;
    return hatalar;
  }

  /// Başlığı [baslik] olan kartın ekrandaki yeri.
  Rect kart(WidgetTester tester, String baslik) =>
      tester.getRect(find.ancestor(of: find.text(baslik), matching: find.byType(ClipRRect)).first);

  /// Kartın yazıları 22 piksellik iç boşluğun dışına taşmıyor mu?
  void kartaSigiyor(WidgetTester tester, String baslik, String altMetin) {
    final ic = kart(tester, baslik).deflate(22);
    for (final yazi in [baslik, altMetin]) {
      final yer = tester.getRect(find.text(yazi));
      expect(yer.bottom, lessThanOrEqualTo(ic.bottom + 0.01), reason: '"$yazi" kartın altından taşıyor');
      expect(yer.right, lessThanOrEqualTo(ic.right + 0.01), reason: '"$yazi" kartın sağından taşıyor');
    }
  }

  bool yatayTasma(FlutterErrorDetails hata) {
    final metin = hata.exceptionAsString();
    return metin.contains('overflowed') && (metin.contains('on the right') || metin.contains('on the left'));
  }

  /// [baslik] kartının içinden bildirilen taşma hataları (ekranda sarı-siyah şerit).
  /// Hata, taşan çizim nesnesini ayrıntılarında taşır; kartın içinde mi diye ona bakılır.
  List<FlutterErrorDetails> karttakiTasmalar(WidgetTester tester, List<FlutterErrorDetails> hatalar, String baslik) {
    final kartNesnesi = tester.renderObject(find.ancestor(of: find.text(baslik), matching: find.byType(ClipRRect)).first);
    bool karttan(FlutterErrorDetails hata) {
      if (!hata.exceptionAsString().contains('overflowed')) return false;
      for (final bilgi in hata.informationCollector?.call() ?? const <DiagnosticsNode>[]) {
        for (Object? nesne = bilgi.value; nesne is RenderObject; nesne = nesne.parent) {
          if (identical(nesne, kartNesnesi)) return true;
        }
      }
      return false;
    }

    return hatalar.where(karttan).toList();
  }

  testWidgets('taşma denetimi gerçek bir taşmayı yakalar ve doğru karta yazar', (tester) async {
    final hatalar = <FlutterErrorDetails>[];
    final eski = FlutterError.onError;
    FlutterError.onError = hatalar.add;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(height: 40, child: ClipRRect(child: Column(children: [Text('Dar'), SizedBox(height: 100)]))),
              SizedBox(height: 40, child: ClipRRect(child: Column(children: [Text('Geniş')]))),
            ],
          ),
        ),
      ),
    );
    FlutterError.onError = eski;

    expect(karttakiTasmalar(tester, hatalar, 'Dar'), hasLength(1));
    expect(karttakiTasmalar(tester, hatalar, 'Geniş'), isEmpty);
  });

  for (final boyut in const [Size(360, 640), Size(412, 915)]) {
    final ad = '${boyut.width.toInt()}x${boyut.height.toInt()}';

    testWidgets('$ad: My Tutor kartı en üstte, kaydırmadan görünür ve yazısı taşmaz', (tester) async {
      final hatalar = await menuyuAc(tester, boyut);

      final egitmen = kart(tester, 'My\nTutor');
      expect(egitmen.top, lessThan(kart(tester, 'Cinematic\nMode').top));
      expect(egitmen.top, lessThan(kart(tester, 'Voice\nStudio').top));
      expect(egitmen.bottom, lessThanOrEqualTo(boyut.height), reason: 'kart ilk ekrana sığmıyor');
      kartaSigiyor(tester, 'My\nTutor', 'Chat with your tutor');
      expect(karttakiTasmalar(tester, hatalar, 'My\nTutor'), isEmpty);
      // Yerinden çıkan kartın eski komşusu artık tam genişlikte; o da taşmamalı.
      kartaSigiyor(tester, 'Favorite\nReels', 'Your saved scenes');
      expect(karttakiTasmalar(tester, hatalar, 'Favorite\nReels'), isEmpty);
      // Başlık satırı ve kartlar yatayda hiçbir yerde taşmaz.
      expect(hatalar.where(yatayTasma), isEmpty);
    });

    testWidgets('$ad: okunmamış mesaj başlıktaki rozette ve karttaki noktada görünür', (tester) async {
      final tutamac = tester.ensureSemantics();
      var dinleyen = 0;
      final akis = StreamController<int>(onListen: () => dinleyen++);
      addTearDown(akis.close);
      final hatalar = await menuyuAc(tester, boyut, okunmamis: akis.stream);

      // Henüz sayı yok: sade ikon, nokta yok.
      expect(find.byTooltip('Mesajlar'), findsOneWidget);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsNothing);

      akis.add(120);
      await tester.pump();
      await tester.pump();

      // Rozet ve nokta tek aboneliği paylaşır.
      expect(dinleyen, 1);
      expect(find.descendant(of: find.byType(MesajRozeti), matching: find.text('99+')), findsOneWidget);
      expect(find.byTooltip('120 okunmamış mesaj'), findsOneWidget);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsOneWidget);

      // Rozet başlıkta, ekranın içinde; nokta ilk ekranda ve Nova düğmesinin altında değil.
      final rozet = tester.getRect(find.byType(MesajRozeti));
      expect(rozet.left, greaterThanOrEqualTo(0));
      expect(rozet.bottom, lessThan(kart(tester, 'My\nTutor').top));
      final nokta = tester.getRect(find.byType(OkunmamisNoktasi));
      expect(nokta.size, const Size(14, 14));
      expect(nokta.bottom, lessThan(boyut.height));
      expect(nokta.overlaps(tester.getRect(find.byType(FloatingActionButton))), isFalse);

      // Dört düğme başlığı yatayda taşırmaz.
      expect(hatalar.where(yatayTasma), isEmpty);
      expect(tester.getRect(find.text('ENGLISH\nMASTER')).right, lessThanOrEqualTo(rozet.left));
      tutamac.dispose();
    });
  }

  testWidgets('rozete dokununca My Tutor kartının açtığı ekran açılır', (tester) async {
    await menuyuAc(tester, const Size(412, 915), okunmamis: Stream<int>.value(2));

    await tester.tap(find.byType(MesajRozeti));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Testte Firebase yok: Eğitmenim ekranı çökmeden "bu platformda yok" mesajını gösterir.
    expect(find.text('Eğitmenim'), findsOneWidget);
  });
}
