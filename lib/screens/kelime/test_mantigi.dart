import 'dart:math';

import '../../core/globals.dart';
import '../../core/tekrar.dart';

// ==========================================
// KELİME TESTİ: soru ve şık seçimi (ekrandan bağımsız)
// ==========================================

/// Bir testteki en çok soru sayısı.
const int testSoruSayisi = 10;

/// Testte zorlanılan kelimelere ayrılan en çok soru; kalanı seviyenin öteki kelimelerinden gelir.
const int testZorKelimePayi = 5;

/// [seviye] için test kelimelerini seçer: en çok [testSoruSayisi] kelime.
///
/// Öğrencinin zorlandığı ([oncelikli], küçük harfli İngilizce yazılış) ve bu seviyede olan
/// kelimelerden en çok [testZorKelimePayi] tanesi teste girer; kalan sorular seviyenin öteki
/// kelimelerinden rastgele seçilir. Aynı İngilizce kelime iki kez sorulmaz. Sonuç karışık sıradadır.
List<dynamic> testKelimeleriniSec(
  List<dynamic> tumKelimeler, {
  required String seviye,
  Iterable<String> oncelikli = const [],
  Random? rastgele,
}) {
  final gorulen = <String>{};
  final seviyedekiler = <dynamic>[
    for (final k in tumKelimeler)
      if (alan(k, "lvl") == seviye &&
          alan(k, "ing").isNotEmpty &&
          alan(k, "tr").isNotEmpty)
        if (gorulen.add(TekrarDestesi.anahtar(alan(k, "ing")))) k,
  ]..shuffle(rastgele);
  final zorlar = oncelikli.toSet();
  final secilen = <dynamic>[
    ...seviyedekiler
        .where((k) => zorlar.contains(TekrarDestesi.anahtar(alan(k, "ing"))))
        .take(testZorKelimePayi),
  ];
  for (final k in seviyedekiler) {
    if (secilen.length >= testSoruSayisi) break;
    if (!secilen.contains(k)) secilen.add(k);
  }
  return secilen..shuffle(rastgele);
}

/// [dogru] kelimesi için üç yanlış şık (Türkçe anlam) seçer.
///
/// Şıklar önce aynı seviye ve aynı türdeki kelimelerden, yetmezse aynı seviyeden, o da yetmezse
/// bütün listeden gelir: fiil sorusunun şıkları fiil, A1 sorusunun şıkları A1 olur; doğru yanıt
/// türünden ya da zorluğundan belli olmaz. Doğru anlamla aynı olan ve yinelenen anlamlar şık olmaz.
/// Listede yeterli farklı anlam yoksa üçten az şık döner.
List<String> celdiricileriSec(
  dynamic dogru,
  List<dynamic> tumKelimeler, {
  Random? rastgele,
}) {
  final dogruAnlam = alan(dogru, "tr");
  final seviye = alan(dogru, "lvl");
  final tur = alan(dogru, "type").toLowerCase();
  final secilen = <String>[];

  void ekle(bool Function(dynamic k) uyar) {
    if (secilen.length >= 3) return;
    final adaylar = <String>{
      for (final k in tumKelimeler)
        if (uyar(k) &&
            alan(k, "tr").isNotEmpty &&
            alan(k, "tr") != dogruAnlam &&
            !secilen.contains(alan(k, "tr")))
          alan(k, "tr"),
    }.toList()..shuffle(rastgele);
    secilen.addAll(adaylar.take(3 - secilen.length));
  }

  ekle(
    (k) =>
        alan(k, "lvl") == seviye &&
        tur.isNotEmpty &&
        alan(k, "type").toLowerCase() == tur,
  );
  ekle((k) => alan(k, "lvl") == seviye);
  ekle((k) => true);
  return secilen;
}

/// Testte yanlış yanıtlanan bir soru: sorulan kelime ve öğrencinin seçtiği şık.
typedef TestYanlisi = ({dynamic kelime, String verilen});
