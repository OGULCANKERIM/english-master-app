part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: mikrofonla dinleme (parça parça dikte, bitirme, iptal)
// ==========================================
extension _KonusmaDinleme on _KonusmaPratigiEkraniState {
  void _kutuyuGuncelle(String metin) {
    _yazi.value = TextEditingValue(text: metin, selection: TextSelection.collapsed(offset: metin.length));
  }

  /// Bu ekranın durum ve hata dinleyicileri; ekran açıkken bir kez kurulur.
  KonusmaDinleyicileri _dinleyicileriKur() {
    return KonusmaDinleyicileri(
      durum: (durum) {
        // Telefon kısa bir sessizlikte parçayı kendiliğinden bitirir.
        if (durum == 'done') _parcaBitti();
      },
      hata: (hata) {
        debugPrint('Konuşma tanıma hatası: ${hata.errorMsg}');
        if (sessizlikHatasiMi(hata.errorMsg)) {
          _parcaBitti();
          return;
        }
        final String? mesaj = konusmaHatasiMesaji(hata.errorMsg);
        if (mesaj == null) return;
        _dinlemeyiBitir(gonder: false, sessizUyari: true);
        _uyar(mesaj);
      },
    );
  }

  /// Konuşma tanımayı bir kez kurar; kurulamazsa false döner.
  Future<bool> _konusmayiHazirla() async {
    if (_speechHazir) {
      // Kurulum bu ekranda daha önce yapıldı; araya başka bir ekran girmiş olabilir.
      _dinleyiciler.bagla(_speechToText);
      // İlk dokunuş dil listesini hâlâ bekliyorsa aynı sonuç beklenir; dilsiz dinlenmez.
      _yerelKimlik = await ingilizceDinlemeDili(_speechToText);
      return true;
    }
    _speechHazir = await _speechToText.initialize(onStatus: _dinleyiciler.durum, onError: _dinleyiciler.hata);
    // Kurulum sürerken (izin penceresi açıkken) ekran kapandıysa dinleyici bağlanmaz.
    if (!mounted) return false;
    // Konuşma tanımayı başka bir ekran daha önce kurduysa initialize dinleyicileri kaydetmez;
    // bu yüzden sonucu ne olursa olsun burada elle bağlanır.
    _dinleyiciler.bagla(_speechToText);
    if (_speechHazir) {
      // Telefondaki İngilizce seçilir; yoksa ya da telefon dil listesini vermezse en_US istenir.
      // Dil verilmezse telefon kendi diliyle (Türkçe) dinler.
      _yerelKimlik = await ingilizceDinlemeDili(_speechToText);
    }
    return _speechHazir;
  }

  // Mikrofona dokunma: dinlemiyorsa başlatır, dinliyorsa bitirir.
  Future<void> _mikrofonuTetikle() async {
    if (_aiDusunuyor || _sonlandiriliyor) return;
    if (_isListening) {
      await _dinlemeyiBitir();
      return;
    }

    try {
      final bool hazir = await _konusmayiHazirla();
      if (!mounted) return;
      if (!hazir) {
        _uyar("Mikrofon izni alınamadı ya da telefonda konuşma tanıma yok. Yazarak da devam edebilirsin.");
        return;
      }

      // Öğretmen konuşurken dinlemeye başlarsak mikrofon öğretmenin sesini yazar.
      await _flutterTts.stop();
      if (!mounted) return;
      // Hazırlık sürerken gelen ikinci dokunuş mikrofonu açtıysa ikinci bir dinleme başlatılmaz.
      if (_isListening) return;
      _yaziOdak.unfocus();
      _dikte.basla(_yazi.text);
      _dinlemeOncesiMetin = _yazi.text.trim();
      _yenile(() => _isListening = true);
      await _parcayiDinle();
    } catch (e) {
      debugPrint("Mikrofon başlatılamadı: $e");
      _isListening = false;
      _parcaAcik = false;
      if (mounted) _yenile(() {});
      _uyar("Mikrofon başlatılamadı. Tekrar dene ya da yazarak devam et.");
    }
  }

  /// Bir dinleme parçası başlatır. Kullanıcı durdurana ya da susana kadar parçalar art arda
  /// eklenir; böylece cümle ortasında düşünmek için durmak sözü kesmez.
  Future<void> _parcayiDinle() async {
    _parcaAcik = true;
    await _speechToText.listen(
      onResult: (sonuc) {
        if (!mounted || !(_isListening || _sonlandiriliyor)) return;
        _dikte.parcaGuncelle(sonuc.recognizedWords);
        _kutuyuGuncelle(_dikte.metin);
      },
      onSoundLevelChange: (duzey) => _sesDuzeyi.value = sesDuzeyiOrani(duzey),
      localeId: _yerelKimlik,
      pauseFor: const Duration(seconds: 3),
      listenFor: const Duration(minutes: 2),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
        cancelOnError: false,
        autoPunctuation: true,
      ),
    );
  }

  /// Telefon bir parçayı bitirdiğinde çağrılır: söz varsa dinlemeye devam eder, yoksa bitirir.
  Future<void> _parcaBitti() async {
    if (!_isListening || !_parcaAcik) return;
    _parcaAcik = false;
    final bool sozVardi = _dikte.parcayiBitir();
    if (!sozVardi) {
      await _dinlemeyiBitir();
      return;
    }
    // Biten parçanın gecikmeli bildirimleri yeni parçayla karışmasın diye kısa bir ara verilir.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || !_isListening) return;
    try {
      await _parcayiDinle();
    } catch (e) {
      debugPrint("Dinleme sürdürülemedi: $e");
      await _dinlemeyiBitir();
    }
  }

  // Hem "durdur" dokunuşu hem de sessizlik buraya gelir; _isListening bayrağı sayesinde
  // yalnızca BİR kez çalışır. [gonder] verilmezse "otomatik gönder" ayarı geçerlidir.
  Future<void> _dinlemeyiBitir({bool? gonder, bool sessizUyari = false}) async {
    if (!_isListening) return;
    final int buSohbet = _sohbetNo;
    _isListening = false;
    _parcaAcik = false;
    _sonlandiriliyor = true;
    _sesDuzeyi.value = 0;
    if (mounted) _yenile(() {});
    try { await _speechToText.stop(); } catch (e) { debugPrint("Dinleme durdurulamadı: $e"); }
    // Durdurulduktan hemen sonra gelen son sonucu da metne kat.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _sonlandiriliyor = false;
    // Bu arada başka sohbete geçildiyse söylenen o sohbete yazılmaz.
    if (!mounted || buSohbet != _sohbetNo) return;
    _dikte.parcayiBitir();
    _kutuyuGuncelle(_dikte.metin);
    _yenile(() {});
    // Hiçbir şey duyulmadıysa uyarılır; kutuda önceden yazılmış metin kendiliğinden gönderilmez.
    if (_yazi.text.trim() == _dinlemeOncesiMetin) {
      if (!sessizUyari) _uyar(konusmaHatasiMesaji('error_no_match')!);
      return;
    }
    if (gonder ?? _otomatikGonder) await _yazilaniGonder();
  }

  // Dinlemeyi, söyleneni göndermeden keser (yeni sohbete geçerken).
  void _dinlemeyiIptalEt() {
    if (!_isListening) return;
    _isListening = false;
    _parcaAcik = false;
    _sesDuzeyi.value = 0;
    _speechToText.cancel().catchError((Object e) { debugPrint("Dinleme iptal edilemedi: $e"); });
  }
}
