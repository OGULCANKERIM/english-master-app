import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/ayarlar.dart';
import '../../core/globals.dart';

// ==========================================
// WORD VAULT: veri yardımcıları (ekrandan bağımsız)
// ==========================================

/// Tablodan gelen satırları uygulamanın kullandığı düzgün biçime çevirir:
/// bütün alanlar kırpılmış metin olur (eksik hücre = boş metin), seviye büyük harfe
/// ("a1" -> "A1"), tür küçük harfe çevrilir. İngilizcesi ya da Türkçesi olmayan satırlar atılır.
List<Map<String, String>> kelimeleriDuzenle(List<dynamic> satirlar) {
  final List<Map<String, String>> sonuc = [];
  for (final satir in satirlar) {
    if (satir is! Map) continue;
    final String ing = alan(satir, "ing");
    final String tr = alan(satir, "tr");
    if (ing.isEmpty || tr.isEmpty) continue;
    sonuc.add({
      "ing": ing,
      "tr": tr,
      "type": alan(satir, "type").toLowerCase(),
      "lvl": alan(satir, "lvl").toUpperCase(),
      "sentence": alan(satir, "sentence"),
    });
  }
  return sonuc;
}

/// Seçili seviye, tür ve baş harfe uyan kelimeler; sıra korunur. [seciliTur] ve [seciliHarf]
/// için "All" hepsi demektir. Tür, seçilenle aynıysa ya da onunla başlıyorsa uyar.
List<dynamic> kelimeleriFiltrele(List<dynamic> tumKelimeler, {required String seciliSeviye, required String seciliTur, required String seciliHarf}) {
  return tumKelimeler.where((k) {
    String gelenSeviye = alan(k, "lvl"); bool seviyeUyuyor = gelenSeviye == seciliSeviye;
    String kelime = alan(k, "ing"); bool harfUyuyor = seciliHarf == "All" || kelime.toUpperCase().startsWith(seciliHarf);
    String gelenTur = alan(k, "type").toLowerCase(); bool turUyuyor = seciliTur == "All" ? true : (gelenTur == seciliTur || gelenTur.startsWith(seciliTur));
    return seviyeUyuyor && turUyuyor && harfUyuyor;
  }).toList();
}

/// Kelimeleri tür sırasına dizer (isim, fiil, sıfat, ...); her tür kendi içinde karıştırılır.
/// Türü tanınmayan ya da boş olan kelime isimlerin arasına girer. [rastgele] yalnızca testler içindir.
List<dynamic> tureGoreDiz(List<dynamic> filtrelenmis, {Random? rastgele}) {
  List<String> siralama = ["n", "v", "adj", "adv", "prep", "conj", "pron", "det", "excl", "int", "poss", "dis"];
  Map<String, List<dynamic>> gruplar = {};
  for (var type in siralama) { gruplar[type] = []; }

  for(var k in filtrelenmis) {
     String t = alan(k, "type").toLowerCase();
     if(gruplar.containsKey(t)) {
       gruplar[t]!.add(k);
     } else if (t.isNotEmpty && siralama.contains(t.split(" ")[0])) {
       gruplar[t.split(" ")[0]]!.add(k);
     } else {
       gruplar["n"]!.add(k);
     }
  }

  List<dynamic> siraliDeste = [];
  for(var type in siralama) {
     if(gruplar[type]!.isNotEmpty) {
        gruplar[type]!.shuffle(rastgele);
        siraliDeste.addAll(gruplar[type]!);
     }
  }
  return siraliDeste;
}

/// Kelime için Pixabay'den bir çizim adresi getirir. Anahtar yoksa, sonuç yoksa ya da
/// herhangi bir hata olursa null döner; kart o zaman resimsiz gösterilir.
Future<String?> kelimeResmiGetir(String kelime, {http.Client? istemci, String anahtar = pixabayApiKey}) async {
  if (anahtar.isEmpty || kelime.trim().isEmpty) return null;
  try {
    final url = Uri.https('pixabay.com', '/api/', {
      'key': anahtar,
      'q': kelime.trim(),
      'image_type': 'illustration',
      'per_page': '3',
      'safesearch': 'true',
    });
    final response = await (istemci?.get(url) ?? http.get(url)).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return null;
    final data = json.decode(utf8.decode(response.bodyBytes));
    if (data is! Map || data["hits"] is! List || (data["hits"] as List).isEmpty) return null;
    final ilk = (data["hits"] as List).first;
    final adres = ilk is Map ? ilk["webformatURL"] : null;
    return adres is String && adres.isNotEmpty ? adres : null;
  } catch (e) {
    debugPrint("Pixabay hatası: $e");
    return null;
  }
}
