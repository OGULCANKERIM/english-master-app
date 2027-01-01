import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ayarlar.dart';

/// Claude'dan yanıt alınamadığında atılır. [kullaniciMesaji] ekranda gösterilecek metindir:
/// Türkçedir, kısadır ve ne yapılacağını söyler; sunucunun ham metnini ya da geliştiriciye dönük talimat içermez.
class ClaudeHatasi implements Exception {
  const ClaudeHatasi(this.kullaniciMesaji, {this.baglantiSorunu = false, this.ayrinti});

  final String kullaniciMesaji;

  /// Geçici bir sorun mu (internet yok, zaman aşımı, servis meşgul)? Yeniden denemek işe yarayabilir.
  final bool baglantiSorunu;

  /// Teknik ayrıntı (HTTP kodu, hata türü, sunucunun metni). Tanı içindir; ekranda gösterilmez.
  final String? ayrinti;

  @override
  String toString() => 'ClaudeHatasi: $kullaniciMesaji';
}

/// Claude'un bir yanıtı.
class ClaudeYaniti {
  const ClaudeYaniti({required this.metin, required this.icerik});

  /// Yanıttaki metin bloklarının birleşimi.
  final String metin;

  /// Ham içerik blokları; sohbet geçmişine `assistant` mesajı olarak eklenir.
  final List<dynamic> icerik;
}

/// Uygulamadaki bütün yapay zekâ çağrılarının geçtiği tek nokta.
class ClaudeServisi {
  ClaudeServisi({http.Client? istemci, this.anahtar = claudeApiKey, this.model = claudeModel})
      : _istemci = istemci ?? http.Client();

  static final ClaudeServisi varsayilan = ClaudeServisi();

  // Kullanıcıya gösterilen hata metinleri. Hepsi Türkçedir ve ne yapılacağını söyler.

  /// Uygulama anahtarsız derlenmiş (ör. web önizlemesi).
  static const String anahtarYokMesaji =
      "Yapay zekâ bu sürümde bağlı değil. Uygulamanın yeni sürümünü kur; sorun sürerse eğitmenine haber ver.";

  /// 401 ve 403: anahtar geçersiz, süresi dolmuş ya da yetkisiz.
  static const String anahtarGecersizMesaji =
      "Yapay zekâ şu an kullanılamıyor (anahtar geçersiz ya da süresi dolmuş). "
      "Uygulamanın yeni sürümünü kur; sorun sürerse eğitmenine haber ver.";

  /// 404: uygulamaya gömülü model artık yok.
  static const String modelYokMesaji =
      "Yapay zekâ şu an kullanılamıyor. Uygulamanın yeni sürümünü kur; sorun sürerse eğitmenine haber ver.";

  /// 429: hız sınırı.
  static const String cokIstekMesaji = "Şu an çok fazla istek var. Birkaç saniye sonra tekrar dene.";

  /// 500 ve üstü (503, 529 dahil).
  static const String servisYogunMesaji = "Yapay zekâ servisi şu an yoğun. Biraz sonra tekrar dene.";

  static const String zamanAsimiMesaji = "Yanıt gelmedi. İnternet bağlantını kontrol edip tekrar dene.";
  static const String baglantiMesaji = "Bağlantı kurulamadı. İnternet bağlantını kontrol edip tekrar dene.";

  /// Tanınmayan bütün hatalar (ör. bakiye bitti).
  static const String genelHataMesaji =
      "Yapay zekâ şu an yanıt veremiyor. Biraz sonra tekrar dene; sorun sürerse eğitmenine haber ver.";

  /// Model isteği yanıtlamayı reddetti.
  static const String yanitlanmadiMesaji = "Yapay zekâ bu isteği yanıtlamadı. Başka bir şey deneyip tekrar dene.";
  static const String bosYanitMesaji = "Yapay zekâdan boş yanıt geldi. Tekrar dene.";
  static const String beklenmedikYanitMesaji = "Yapay zekâ beklenmedik bir yanıt verdi. Tekrar dene.";

  final http.Client _istemci;
  final String anahtar;
  final String model;

  bool get anahtarVar => anahtar.isNotEmpty;

  // Haiku sunucu tarafı yedek modeli desteklemez.
  bool get _yedekDestekli => claudeYedekDestekli && model != 'claude-haiku-5-5';

  /// Sohbet geçmişini ([mesajlar]) gönderir, Claude'un yanıtını döndürür.
  /// Her başarısızlıkta [ClaudeHatasi] atar.
  Future<ClaudeYaniti> gonder({
    required String sistem,
    required List<Map<String, dynamic>> mesajlar,
    int maxTokens = 4096,
  }) async {
    if (!anahtarVar) throw _hata(anahtarYokMesaji, "Uygulama ANTHROPIC_API_KEY verilmeden derlenmiş");

    final http.Response response;
    try {
      response = await _istemci
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'content-type': 'application/json',
              'x-api-key': anahtar,
              'anthropic-version': '2026-10-21',
              // Model güvenlik nedeniyle yanıt vermezse istek sunucuda yedek modelle yeniden denenir.
              if (_yedekDestekli) 'anthropic-beta': 'server-side-fallback-2026-07-01',
              // Tarayıcıdan (web sürümü) doğrudan çağrı için gerekli.
              if (kIsWeb) 'anthropic-dangerous-direct-browser-access': 'true',
            },
            body: jsonEncode({
              'model': model,
              'max_tokens': maxTokens,
              'system': sistem,
              // Kısa yanıtlar için düşük efor yeterli ve daha hızlı.
              'output_config': {'effort': 'low'},
              if (_yedekDestekli) 'fallbacks': 'default',
              'messages': mesajlar,
            }),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw _hata(zamanAsimiMesaji, "60 saniyede yanıt gelmedi", baglantiSorunu: true);
    } catch (e) {
      throw _hata(baglantiMesaji, "Bağlantı hatası: $e", baglantiSorunu: true);
    }

    dynamic govde;
    try {
      govde = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      govde = null;
    }

    if (response.statusCode != 200) {
      final int kod = response.statusCode;
      final String mesaj = switch (kod) {
        401 || 403 => anahtarGecersizMesaji,
        404 => modelYokMesaji,
        429 => cokIstekMesaji,
        >= 500 => servisYogunMesaji,
        _ => genelHataMesaji,
      };
      // 429, 529 ve 5xx geçicidir; 401/403/404 gibi hatalar yeniden denemekle düzelmez.
      throw _hata(mesaj, _apiAyrintisi(kod, govde), baglantiSorunu: kod == 429 || kod >= 500);
    }

    if (govde is Map && govde['stop_reason'] == 'refusal') {
      throw _hata(yanitlanmadiMesaji, "stop_reason: refusal");
    }

    final List<dynamic> icerik =
        (govde is Map && govde['content'] is List) ? govde['content'] as List<dynamic> : const [];
    final String metin = icerik
        .where((b) => b is Map && b['type'] == 'text')
        .map((b) => (b['text'] ?? '').toString())
        .join(' ')
        .trim();
    if (metin.isEmpty) {
      throw _hata(bosYanitMesaji, "Yanıtta metin bloğu yok");
    }
    return ClaudeYaniti(metin: metin, icerik: icerik);
  }

  /// Tek seferlik bir istek gönderir, yanıtın metnini döndürür.
  Future<String> sor({required String sistem, required String istem, int maxTokens = 4096}) async {
    final yanit = await gonder(
      sistem: sistem,
      mesajlar: [
        {'role': 'user', 'content': istem}
      ],
      maxTokens: maxTokens,
    );
    return yanit.metin;
  }

  /// Tek seferlik bir istek gönderir ve yanıttaki ilk JSON nesnesini çözer.
  /// Yanıt ```json bloğu içinde ya da düz metnin arasında gelse de çalışır.
  Future<Map<String, dynamic>> jsonIste({required String sistem, required String istem}) async {
    final metin = await sor(sistem: sistem, istem: istem);
    final bas = metin.indexOf('{');
    final son = metin.lastIndexOf('}');
    if (bas >= 0 && son > bas) {
      try {
        final cozulen = jsonDecode(metin.substring(bas, son + 1));
        if (cozulen is Map) return Map<String, dynamic>.from(cozulen);
      } catch (_) {
        // aşağıda hata olarak bildirilir
      }
    }
    // Yanıtın kendisi (ör. öğrencinin okuma değerlendirmesi) ayrıntıya yazılmaz, yalnızca uzunluğu.
    throw _hata(beklenmedikYanitMesaji, "Yanıtta JSON nesnesi yok (${metin.length} karakter)");
  }
}

/// Sunucunun hata gövdesinden teknik ayrıntıyı çıkarır: "HTTP 400 - tür - sunucunun metni".
String _apiAyrintisi(int kod, dynamic govde) {
  final Object? hata = govde is Map ? govde['error'] : null;
  if (hata is! Map) return "HTTP $kod";
  final String tur = (hata['type'] ?? '').toString();
  final String mesaj = (hata['message'] ?? '').toString();
  return ["HTTP $kod", if (tur.isNotEmpty) tur, if (mesaj.isNotEmpty) mesaj].join(' - ');
}

/// Hatayı kurar. Teknik ayrıntı yalnızca hata ayıklama kipinde günlüğe yazılır; yayın sürümünde
/// telefon günlüğüne düşmez, yalnızca [ClaudeHatasi.ayrinti] alanında kalır.
ClaudeHatasi _hata(String kullaniciMesaji, String ayrinti, {bool baglantiSorunu = false}) {
  if (kDebugMode) debugPrint("Claude hatası: $ayrinti");
  return ClaudeHatasi(kullaniciMesaji, baglantiSorunu: baglantiSorunu, ayrinti: ayrinti);
}
