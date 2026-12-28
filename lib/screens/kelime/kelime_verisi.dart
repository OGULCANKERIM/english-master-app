import 'dart:convert';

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
