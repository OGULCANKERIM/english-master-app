import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ayarlar.dart';
import 'uzak_ayar.dart';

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

/// Kullanıcıya dönen son yapay zekâ hatası: ne zaman oldu ve teknik ayrıntısı (tek satır, kısa).
typedef SonClaudeHatasi = ({DateTime zaman, String ayrinti, bool gecici});

SonClaudeHatasi? _sonClaudeHatasi;

/// Bu oturumda kullanıcıya dönen son yapay zekâ hatası; yoksa null. Destek bilgisi okur.
/// Yalnızca bellekte durur, uygulama kapanınca silinir. Geçici bir hata (internet yok, servis
/// yoğun) kalıcı bir arızanın (anahtar, bakiye, model) kaydını ezmez.
SonClaudeHatasi? get sonClaudeHatasi => _sonClaudeHatasi;

/// Testler arasında son hata kaydını siler.
@visibleForTesting
void sonClaudeHatasiniUnut() => _sonClaudeHatasi = null;

const int _enUzunAyrinti = 200;
final RegExp _anahtarDeseni = RegExp(r'sk-ant-[A-Za-z0-9_\-]*');

// Ayrıntıda anahtar yer almaz; yine de kayda geçmeden önce anahtara benzeyen her şey örtülür.
ClaudeHatasi _kaydet(ClaudeHatasi hata) {
  final SonClaudeHatasi? onceki = _sonClaudeHatasi;
  if (hata.baglantiSorunu && onceki != null && !onceki.gecici) return hata;
  String ayrinti = (hata.ayrinti ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (claudeApiKey.isNotEmpty) ayrinti = ayrinti.replaceAll(claudeApiKey, '<anahtar>');
  ayrinti = ayrinti.replaceAll(_anahtarDeseni, '<anahtar>');
  if (ayrinti.length > _enUzunAyrinti) ayrinti = '${ayrinti.substring(0, _enUzunAyrinti)}…';
  _sonClaudeHatasi = (zaman: DateTime.now(), ayrinti: ayrinti, gecici: hata.baglantiSorunu);
  return hata;
}

/// Claude'un bir yanıtı.
class ClaudeYaniti {
  const ClaudeYaniti({required this.metin, required this.icerik, this.kesildi = false});

  /// Yanıttaki metin bloklarının birleşimi.
  final String metin;

  /// Ham içerik blokları; sohbet geçmişine `assistant` mesajı olarak eklenir.
  final List<dynamic> icerik;

  /// Yanıt token sınırına takılıp yarıda kesildi mi (`stop_reason: max_tokens`)?
  final bool kesildi;
}

/// Uygulamadaki bütün yapay zekâ çağrılarının geçtiği tek nokta.
class ClaudeServisi {
  ClaudeServisi({
    http.Client? istemci,
    this.anahtar = claudeApiKey,
    this.model = claudeModel,
    this.enCokYenidenDeneme = 0,
    Future<void> Function(Duration sure)? bekle,
    UzakAyarlar Function()? uzakAyar,
  })  : _istemci = istemci ?? http.Client(),
        _bekle = bekle ?? _gercekBekleme,
        _uzakAyar = uzakAyar ?? _uygulamaninUzakAyari;

  /// Uygulamanın kullandığı servis: geçici hatalarda [varsayilanYenidenDeneme] kez yeniden dener.
  static final ClaudeServisi varsayilan = ClaudeServisi(enCokYenidenDeneme: varsayilanYenidenDeneme);

  /// Geçici hatada (429, 529, 5xx, bağlantı) en çok kaç kez yeniden denenir.
  static const int varsayilanYenidenDeneme = 2;

  // Yanıt uzunluğu sınırları (max_tokens). Her yanıt ücretlidir; sınır, çağrının gerçek
  // ihtiyacına göre seçilir. Modelin düşünme payı da bu sınırdan düştüğü için pay geniş tutulur.

  /// Sohbet yanıtı (Voice Studio): istem en çok 2-3 kısa cümle ister. [gonder]'in varsayılanıdır.
  static const int sohbetTokenSiniri = 800;

  /// Kısa JSON yanıtı (Reading ipucu: 1-2 cümle). [jsonIste]'nin varsayılanıdır.
  static const int jsonTokenSiniri = 600;

  // Reading'in okuma metni ve anlama soruları seviyeye göre uzar; sınırı
  // `okumaMetniTokenSiniri(seviye)` verir (core/okuma.dart).

  /// Voice Studio seans özeti: en çok dört düzeltme, dört kelime ve iki cümle (JSON).
  static const int seansOzetiTokenSiniri = 1000;

  /// Nova'nın 2-3 cümlelik tavsiyesi.
  static const int tavsiyeTokenSiniri = 400;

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

  /// Yanıt uzunluk sınırına takılıp yarıda kesildi (`stop_reason: max_tokens`).
  static const String yanitKesildiMesaji = "Yapay zekânın yanıtı yarıda kesildi. Tekrar dene.";

  /// Sahibi yapay zekâyı uzaktan kapattı (Remote Config `ai_acik`).
  static const String aiKapaliMesaji = "Yapay zekâ şu an geçici olarak kapalı. Daha sonra tekrar dene.";

  final http.Client _istemci;
  final String anahtar;

  /// Derlemedeki model. Remote Config'te `claude_model` doluysa istekler onunla gider
  /// (bkz. [gecerliModel]).
  final String model;

  /// Geçici hatada en çok kaç kez yeniden denenir. Kurucunun varsayılanı 0'dır (testler
  /// beklemesin diye); uygulamanın servisi ([varsayilan]) yeniden dener.
  final int enCokYenidenDeneme;

  // Yeniden denemeden önceki bekleme; testte sahtesi verilir.
  final Future<void> Function(Duration sure) _bekle;
  final UzakAyarlar Function() _uzakAyar;

  static Future<void> _gercekBekleme(Duration sure) => Future<void>.delayed(sure);

  // Uzak ayarları arka planda tazeler (en sık 15 dakikada bir ağa gider) ve eldeki değeri
  // döndürür; istek bu yüklemeyi beklemez.
  static UzakAyarlar _uygulamaninUzakAyari() {
    unawaited(UzakAyar.yukle());
    return UzakAyar.deger;
  }

  bool get anahtarVar => anahtar.isNotEmpty;

  /// Yapay zekâ uzaktan kapatılmadıysa true.
  bool get aiAcik => _uzakAyar().aiAcik;

  /// İsteklerin gittiği model: Remote Config'teki `claude_model`, boşsa derlemedeki model.
  String get gecerliModel {
    final String uzak = _uzakAyar().claudeModel;
    return uzak.isEmpty ? model : uzak;
  }

  // Haiku sunucu tarafı yedek modeli desteklemez.
  static bool _yedekDestekli(String model) => claudeYedekDestekli && model != 'claude-haiku-5-5';

  /// Geçici bir hatadan sonra yeniden denemeden önce beklenecek süre; yeniden denenmeyecekse null.
  /// [deneme] 0'dan başlar. Sunucu `retry-after` ile daha uzun bir süre istediyse ona uyulur;
  /// 10 saniyeden uzun isterse beklenmez, hata hemen gösterilir.
  static Duration? yenidenDenemeBeklemesi(int deneme, {String? retryAfter}) {
    final Duration taban = Duration(seconds: deneme == 0 ? 1 : 3);
    final int? istenen = int.tryParse((retryAfter ?? '').trim());
    if (istenen == null || istenen <= taban.inSeconds) return taban;
    return istenen > 10 ? null : Duration(seconds: istenen);
  }

  /// Sohbet geçmişini ([mesajlar]) gönderir, Claude'un yanıtını döndürür.
  /// Her başarısızlıkta [ClaudeHatasi] atar. Geçici hatalarda (429, 529, 5xx, bağlantı
  /// kurulamadı, zaman aşımı) kısa bir bekleyip en çok [enCokYenidenDeneme] kez yeniden dener;
  /// 400/401/403/404 gibi kalıcı hatalarda yeniden denemez.
  Future<ClaudeYaniti> gonder({
    required String sistem,
    required List<Map<String, dynamic>> mesajlar,
    int maxTokens = sohbetTokenSiniri,
  }) async {
    if (!aiAcik) throw _hata(aiKapaliMesaji, "Remote Config: ai_acik kapalı");
    if (!anahtarVar) throw _hata(anahtarYokMesaji, "Uygulama ANTHROPIC_API_KEY verilmeden derlenmiş");

    String kullanilanModel = gecerliModel;
    int deneme = 0;
    while (true) {
      http.Response? response;
      ClaudeHatasi hata;
      Duration? bekleme;
      try {
        response = await _istekAt(kullanilanModel, sistem, mesajlar, maxTokens);
      } on TimeoutException {
        // Zaman aşımı bir dakika sürdüğü için yalnızca bir kez yeniden denenir.
        hata = _hata(zamanAsimiMesaji, "60 saniyede yanıt gelmedi", baglantiSorunu: true);
        bekleme = deneme == 0 ? yenidenDenemeBeklemesi(deneme) : null;
        if (bekleme == null || deneme >= enCokYenidenDeneme) throw _kaydet(hata);
        await _bekle(bekleme);
        deneme++;
        continue;
      } catch (e) {
        hata = _hata(baglantiMesaji, "Bağlantı hatası: $e", baglantiSorunu: true);
        bekleme = yenidenDenemeBeklemesi(deneme);
        if (bekleme == null || deneme >= enCokYenidenDeneme) throw _kaydet(hata);
        await _bekle(bekleme);
        deneme++;
        continue;
      }

      dynamic govde;
      try {
        govde = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        govde = null;
      }

      final int kod = response.statusCode;
      if (kod == 200) return _yanitiCoz(govde);

      // Remote Config'e yanlış bir model adı yazıldıysa istek derlemedeki modelle yinelenir;
      // konsoldaki bir yazım hatası yapay zekâyı herkeste durdurmasın.
      if (kod == 404 && kullanilanModel != model) {
        if (kDebugMode) debugPrint("Claude: uzak model bulunamadı, derlemedeki modele dönülüyor");
        kullanilanModel = model;
        continue;
      }

      final String mesaj = switch (kod) {
        401 || 403 => anahtarGecersizMesaji,
        404 => modelYokMesaji,
        429 => cokIstekMesaji,
        >= 500 => servisYogunMesaji,
        _ => genelHataMesaji,
      };
      // 429, 529 ve 5xx geçicidir; 401/403/404 gibi hatalar yeniden denemekle düzelmez.
      final bool gecici = kod == 429 || kod >= 500;
      hata = _hata(mesaj, _apiAyrintisi(kod, govde), baglantiSorunu: gecici);
      bekleme = gecici ? yenidenDenemeBeklemesi(deneme, retryAfter: response.headers['retry-after']) : null;
      if (bekleme == null || deneme >= enCokYenidenDeneme) throw _kaydet(hata);
      await _bekle(bekleme);
      deneme++;
    }
  }

  Future<http.Response> _istekAt(
    String istekModeli,
    String sistem,
    List<Map<String, dynamic>> mesajlar,
    int maxTokens,
  ) {
    final bool yedek = _yedekDestekli(istekModeli);
    return _istemci
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'content-type': 'application/json',
            'x-api-key': anahtar,
            'anthropic-version': '2026-10-21',
            // Model güvenlik nedeniyle yanıt vermezse istek sunucuda yedek modelle yeniden denenir.
            if (yedek) 'anthropic-beta': 'server-side-fallback-2026-07-01',
            // Tarayıcıdan (web sürümü) doğrudan çağrı için gerekli.
            if (kIsWeb) 'anthropic-dangerous-direct-browser-access': 'true',
          },
          body: jsonEncode({
            'model': istekModeli,
            'max_tokens': maxTokens,
            'system': sistem,
            // Kısa yanıtlar için düşük efor yeterli ve daha hızlı.
            'output_config': {'effort': 'low'},
            if (yedek) 'fallbacks': 'default',
            'messages': mesajlar,
          }),
        )
        .timeout(const Duration(seconds: 60));
  }

  ClaudeYaniti _yanitiCoz(dynamic govde) {
    final Object? bitis = govde is Map ? govde['stop_reason'] : null;
    if (bitis == 'refusal') {
      throw _hata(yanitlanmadiMesaji, "stop_reason: refusal");
    }
    final bool kesildi = bitis == 'max_tokens';

    final List<dynamic> icerik =
        (govde is Map && govde['content'] is List) ? govde['content'] as List<dynamic> : const [];
    final String metin = icerik
        .where((b) => b is Map && b['type'] == 'text')
        .map((b) => (b['text'] ?? '').toString())
        .join(' ')
        .trim();
    if (metin.isEmpty) {
      // Sınırın tamamı düşünmeye gittiyse metin hiç gelmez.
      if (kesildi) throw _hata(yanitKesildiMesaji, "stop_reason: max_tokens, metin yok");
      throw _hata(bosYanitMesaji, "Yanıtta metin bloğu yok");
    }
    return ClaudeYaniti(metin: metin, icerik: icerik, kesildi: kesildi);
  }

  /// Tek seferlik bir istek gönderir, yanıtın metnini döndürür.
  /// [kesilirseHata] true ise yarıda kesilen yanıt (token sınırı) metin olarak dönmez,
  /// [yanitKesildiMesaji] ile [ClaudeHatasi] atılır.
  Future<String> sor({
    required String sistem,
    required String istem,
    int maxTokens = sohbetTokenSiniri,
    bool kesilirseHata = false,
  }) async {
    final yanit = await gonder(
      sistem: sistem,
      mesajlar: [
        {'role': 'user', 'content': istem}
      ],
      maxTokens: maxTokens,
    );
    if (kesilirseHata && yanit.kesildi) {
      throw _hata(yanitKesildiMesaji, "stop_reason: max_tokens ($maxTokens token)");
    }
    return yanit.metin;
  }

  /// Tek seferlik bir istek gönderir ve yanıttaki ilk JSON nesnesini çözer.
  /// Yanıt ```json bloğu içinde ya da düz metnin arasında gelse de çalışır.
  /// Yarıda kesilen yanıt bozuk JSON demektir; [yanitKesildiMesaji] ile bildirilir.
  Future<Map<String, dynamic>> jsonIste({
    required String sistem,
    required String istem,
    int maxTokens = jsonTokenSiniri,
  }) async {
    final metin = await sor(sistem: sistem, istem: istem, maxTokens: maxTokens, kesilirseHata: true);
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
/// telefon günlüğüne düşmez, [ClaudeHatasi.ayrinti] alanında ve [sonClaudeHatasi] kaydında kalır.
/// Kalıcı hata hemen kayda geçer; geçici hata yeniden denenebildiği için ancak kullanıcıya
/// dönerken ([ClaudeServisi.gonder] içinde) kaydedilir.
ClaudeHatasi _hata(String kullaniciMesaji, String ayrinti, {bool baglantiSorunu = false}) {
  if (kDebugMode) debugPrint("Claude hatası: $ayrinti");
  final hata = ClaudeHatasi(kullaniciMesaji, baglantiSorunu: baglantiSorunu, ayrinti: ayrinti);
  return baglantiSorunu ? hata : _kaydet(hata);
}
