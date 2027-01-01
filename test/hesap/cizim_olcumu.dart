import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

// Çiplerin okunurluğunu widget'a verilen renklerden değil, çizim ağacından ölçer. Çip, verilen
// dolgunun altına kendi Material'i ile tema zeminini de boyayabilir; yalnızca backgroundColor'a
// bakan hesap bunu görmez.

/// WCAG karşıtlık oranı (1–21).
double karsitlik(Color a, Color b) {
  final double la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

/// Bir çipin çizim ağacından okunan renkleri.
class CipOlcumu {
  const CipOlcumu({required this.yazi, required this.govde, required this.zeminler});

  final Color yazi;

  /// Çipin kendi Material'inin boyadığı renk (tema zemini buradan sızar).
  final Color govde;

  /// Çipin ekranda görünen zemini. Altta gradyan varsa her durağı için bir renk vardır.
  final List<Color> zeminler;

  /// Yazının çip zeminiyle en düşük karşıtlığı.
  double get enDusukKarsitlik => zeminler.map((zemin) => karsitlik(yazi, zemin)).reduce((a, b) => a < b ? a : b);
}

/// Bir dekorun zemine boyadığı renkler: düz renk tek, gradyan durak sayısı kadar.
List<Color> _dekorRenkleri(Decoration dekor) {
  final (Color? renk, Gradient? gradyan) = switch (dekor) {
    BoxDecoration() => (dekor.color, dekor.gradient),
    ShapeDecoration() => (dekor.color, dekor.gradient),
    _ => (null, null),
  };
  return gradyan?.colors ?? [?renk];
}

/// [eleman]'ın kendi alanına boyadığı zemin renkleri; boyamıyorsa boş liste.
List<Color> _boyananRenkler(Element eleman) {
  final Widget widget = eleman.widget;
  if (widget is ColoredBox) return [widget.color];
  final RenderObject? cizim = eleman is RenderObjectElement ? eleman.renderObject : null;
  return switch (cizim) {
    RenderPhysicalShape() => [cizim.color],
    RenderPhysicalModel() => [cizim.color],
    RenderDecoratedBox(position: DecorationPosition.background) => _dekorRenkleri(cizim.decoration),
    _ => const [],
  };
}

/// [cip] bulucusunun gösterdiği tek çipi ölçer. Zemin, çizilen katmanlar üst üste bindirilerek
/// bulunur: en üstte çipin dolgusu (Ink), altında çipin Material'inin rengi, onun altında da opak
/// bir katmana ulaşana dek çipin atalarının boyadığı zeminler.
CipOlcumu cipiOlc(WidgetTester tester, Finder cip) {
  expect(cip, findsOneWidget);
  final Color? yazi =
      tester.widget<RichText>(find.descendant(of: cip, matching: find.byType(RichText))).text.style?.color;
  if (yazi == null) fail('Çip yazısının rengi yok.');
  expect(yazi.a, 1.0, reason: 'yarı saydam yazı zeminle birleştirilmeden ölçülemez');

  final Color govde =
      tester.renderObject<RenderPhysicalShape>(find.descendant(of: cip, matching: find.byType(PhysicalShape))).color;
  final dolgular = _dekorRenkleri(tester.widget<Ink>(find.descendant(of: cip, matching: find.byType(Ink))).decoration!);
  expect(dolgular, hasLength(1), reason: 'çip dolgusu düz renk olmalı');

  // Üstten alta: her katman bir renk listesi (gradyan birden çok renk taşır).
  final katmanlar = <List<Color>>[dolgular, [govde]];
  if (govde.a < 1.0) {
    tester.element(cip).visitAncestorElements((ata) {
      final renkler = _boyananRenkler(ata);
      if (renkler.isEmpty) return true;
      katmanlar.add(renkler);
      return renkler.any((renk) => renk.a < 1.0);
    });
  }
  if (katmanlar.last.any((renk) => renk.a < 1.0)) fail('Çipin altında opak bir zemin bulunamadı.');

  // Alttan üste bindir.
  var zeminler = katmanlar.last;
  for (final katman in katmanlar.reversed.skip(1)) {
    zeminler = [
      for (final alt in zeminler)
        for (final ust in katman) Color.alphaBlend(ust, alt),
    ];
  }
  return CipOlcumu(yazi: yazi, govde: govde, zeminler: zeminler);
}

/// Ekrandaki bütün çiplerde (seviye, gün) yazı, çizilen zeminde WCAG AA'yı (normal yazı için
/// 4,5:1) sağlamalı. Seçili ve seçili olmayan çipin ikisi de ölçülmüş olmalı.
void cipleriDenetle(WidgetTester tester, {required int beklenenSayi, required String ortam}) {
  final Finder cipler = find.byType(RawChip);
  expect(cipler, findsNWidgets(beklenenSayi), reason: ortam);
  final olculen = <bool>{};
  for (var i = 0; i < beklenenSayi; i++) {
    final Finder cip = cipler.at(i);
    final bool secili = tester.widget<RawChip>(cip).selected;
    final String etiket =
        tester.widget<RichText>(find.descendant(of: cip, matching: find.byType(RichText))).text.toPlainText();
    final CipOlcumu olcum = cipiOlc(tester, cip);
    expect(
      olcum.enDusukKarsitlik,
      greaterThanOrEqualTo(4.5),
      reason: '$ortam, ${secili ? 'seçili' : 'seçili olmayan'} "$etiket" çipi: yazı ${olcum.yazi}, '
          'çizilen zemin ${olcum.zeminler}, çipin kendi Material rengi ${olcum.govde}',
    );
    olculen.add(secili);
  }
  expect(olculen, {true, false}, reason: '$ortam: hem seçili hem seçili olmayan çip ölçülmeli');
}
