part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: sesli okuma (cihaz seslerini bulma, ses profilini uygulama)
// ==========================================
extension _KonusmaSesi on _KonusmaPratigiEkraniState {
  // YENİ: CİHAZDAKİ FARKLI AKSANLARI BULARAK GERÇEK KİŞİLER YARATMA
  Future<void> _cihazSesleriniBul() async {
    try {
      var rawVoices = await _flutterTts.getVoices;
      if (rawVoices != null) {
        List<dynamic> sesler = rawVoices;

        for (var ses in sesler) {
          if (ses["locale"] == null) continue;
          String loc = ses["locale"].toString().toLowerCase();
          String name = ses["name"].toString().toLowerCase();

          // Erkek olup olmadığını isimdeki şifrelerden anlıyoruz
          bool isMale = name.contains("male") || name.contains("daniel") || name.contains("arthur") || name.contains("iom") || name.contains("tpm") || name.contains("rjs") || name.contains("bruce");
          bool isFemale = !isMale; // Erkek değilse muhtemelen kadındır (TTS genelde kadın default'tur)

          if (loc.contains("en-us")) {
            if (isFemale && _kadinSesiUS == null) _kadinSesiUS = ses;
            if (isMale && _erkekSesiUS == null) _erkekSesiUS = ses;
          } else if (loc.contains("en-gb")) {
            if (isFemale && _kadinSesiGB == null) _kadinSesiGB = ses;
            if (isMale && _erkekSesiGB == null) _erkekSesiGB = ses;
          } else if (loc.contains("en-au") || loc.contains("en-ie") || loc.contains("en-in")) {
            if (isMale && _erkekSesiAU == null) _erkekSesiAU = ses;
          }
        }

        // Eğer cihazda İngiliz veya Avustralya aksanı yüklü değilse, uygulamanın çökmemesi için kopyalama (Fallback) yapıyoruz
        _kadinSesiGB ??= _kadinSesiUS;
        _erkekSesiUS ??= _kadinSesiUS;
        _erkekSesiGB ??= _erkekSesiUS;
        _erkekSesiAU ??= _erkekSesiUS;
      }
    } catch (e) { debugPrint("Ses arama hatası: $e"); }
  }

  // YENİ: AKSAN + PITCH + RATE KOMBİNASYONUNU UYGULAMA
  Future<void> _ttsAyarlariniUygula({bool okumaYap = true}) async {
    final profil = _sesProfilleri[_seciliSesProfili]!;
    try {
      await _flutterTts.setPitch(profil["pitch"]);
      await _flutterTts.setSpeechRate(profil["rate"]);
    } catch (e) { debugPrint("TTS ayar hatası: $e"); }

    Map<dynamic, dynamic>? secilecekSes;
    switch (profil["kimlik"]) {
      case "f_us": secilecekSes = _kadinSesiUS; break;
      case "f_gb": secilecekSes = _kadinSesiGB; break;
      case "m_us": secilecekSes = _erkekSesiUS; break;
      case "m_gb": secilecekSes = _erkekSesiGB; break;
      case "m_au": secilecekSes = _erkekSesiAU; break;
    }

    try {
      if (secilecekSes != null) {
        await _flutterTts.setVoice({"name": secilecekSes["name"].toString(), "locale": secilecekSes["locale"].toString()});
      } else {
        await _flutterTts.setLanguage("en-US"); // Hiçbir şey bulamazsa varsayılan
      }
    } catch (e) { debugPrint("Ses seçilemedi: $e"); }

    if (okumaYap) {
      _sesliOku("Setting applied. How do I sound?");
    }
  }

  Future<void> _sesliOku(String metin) async {
    try {
      await _flutterTts.speak(metin);
    } catch (e) {
      debugPrint("Sesli okuma hatası: $e");
    }
  }
}
