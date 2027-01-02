import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/claude_servisi.dart';
import '../core/dikte.dart';
import '../core/globals.dart';
import '../core/konusma_tanima.dart';
import '../core/okuma.dart';
import '../core/seviye.dart';
import '../hesap/hocama_gonder.dart';
import '../hesap/ilerleme_servisi.dart';
import '../hesap/mesaj_servisi.dart';
import '../services/ai_coach_system.dart';

/// Claude'un okuma yanıtını güvenli şekilde okur: puan 0-100 arasına çekilir, eksik ya da
/// beklenmeyen türde alanlar çökme yapmaz. Ekran yalnızca [geribildirim]'i kullanır; okuma
/// doğruluğu uygulamada hesaplanır (bkz. core/okuma.dart, okumaKarsilastir).
({int skor, String geribildirim}) okumaDegerlendirmesiniCoz(Map<String, dynamic> veri) {
  final dynamic ham = veri['skor'];
  final num sayi = ham is num ? ham : (num.tryParse((ham ?? '').toString().trim()) ?? 0);
  final int skor = sayi.isFinite ? sayi.round().clamp(0, 100) : 0;
  return (skor: skor, geribildirim: (veri['geribildirim'] ?? '').toString().trim());
}

/// Konuşma tanıma kurulamadığında (mikrofon izni verilmedi ya da telefonda konuşma tanıma yok)
/// Reading ekranında duran açıklama.
const String mikrofonKurulamadiMesaji =
    "Mikrofon kullanılamıyor. İzin vermediysen Telefon Ayarları > Uygulamalar > English Master > İzinler "
    "bölümünden mikrofona izin ver, sonra mikrofona yeniden dokun. İzin verdiysen telefonunda Google'ın "
    "konuşma tanıması kurulu olmayabilir. Bu arada metni hoparlör düğmesiyle dinleyebilirsin.";

/// Metni cümlelere böler (. ! ? sonrasındaki boşluklardan).
List<String> cumlelereBol(String metin) {
  return metin.trim().split(RegExp(r'(?<=[.!?])\s+')).map((c) => c.trim()).where((c) => c.isNotEmpty).toList();
}

// ==========================================
// YAPAY ZEKA DESTEKLİ OKUMA (READING) EKRANI (TOK VE YUMUŞAK ERKEK SESİ)
// ==========================================
class OkumaPratigiEkrani extends StatefulWidget {
  const OkumaPratigiEkrani({super.key, this.konusmaTanima, this.claude, this.hocaHedefiBul, this.hocaGonderici});

  /// Testlerde sahte bir konuşma tanıma nesnesi ve Claude servisi vermek içindir;
  /// verilmezse uygulamanın tekil nesneleri kullanılır.
  final stt.SpeechToText? konusmaTanima;
  final ClaudeServisi? claude;

  /// Testlerde "Eğitmenime gönder" düğmesine sahte hedef ve sahte gönderici vermek içindir;
  /// verilmezse giriş yapan öğrencinin seçili eğitmeni ve mesaj servisi kullanılır.
  final HocaHedefiBulucu? hocaHedefiBul;
  final MesajGonderici? hocaGonderici;

  @override
  State<OkumaPratigiEkrani> createState() => _OkumaPratigiEkraniState();
}

class _OkumaPratigiEkraniState extends State<OkumaPratigiEkrani> {
  late FlutterTts _flutterTts;
  late stt.SpeechToText _speechToText;
  // Konuşma tanıma tekil nesnedir; bu ekranın dinleyicileri her dinlemeden önce elle bağlanır,
  // ekran kapanırken bırakılır (bkz. core/konusma_tanima.dart).
  late final KonusmaDinleyicileri _dinleyiciler = KonusmaDinleyicileri(durum: _durumGeldi, hata: _hataGeldi);

  ClaudeServisi get _claude => widget.claude ?? ClaudeServisi.varsayilan;

  final List<String> _seviyeler = ["A1", "A2", "B1", "B2", "C1", "C2"];
  String _seciliSeviye = "A2";

  String _okumaMetni = "";
  List<String> _cumleler = [];
  // Metnin anlama soruları ve öğrencinin seçtiği şıklar (soru sırası -> şık sırası).
  List<OkumaSorusu> _sorular = [];
  final Map<int, int> _soruYanitlari = {};

  // Seviye okunurken de true'dur: ilk metin gelene kadar düğmeler kilitli kalır.
  bool _metinYukleniyor = true;
  int? _aktifOkumaIndex;
  int? _aktifDinlemeIndex;
  bool _isSpeaking = false;

  bool _sttHazirMi = false;
  String? _yerelKimlik;
  // Mikrofon açılırken (izin penceresi dahil) gelen ikinci dokunuş yok sayılır.
  bool _mikrofonAciliyor = false;
  // Mikrofon kullanılamıyorsa ekranda duran açıklama; mikrofon açılınca kalkar.
  String? _mikrofonSorunu;
  // Okuma parça parça dinlenir: telefon kısa bir sessizlikte dinlemeyi bitirir, öğrenci nefes
  // alınca okuma yarıda kesilmesin diye yeni parça başlatılır. Parçalar burada toplanır.
  final DikteMetni _dikte = DikteMetni();
  // Bir dinleme parçası sürüyor mu (aynı parçanın bitişi iki kez işlenmesin diye).
  bool _parcaAcik = false;
  // Süren parçada telefondan en az bir sonuç geldi mi.
  bool _parcadaSonucVar = false;
  // Süren parçada sessizliği izler: parça başlayınca ve her sonuçta yeniden kurulur
  // (bkz. core/konusma_tanima.dart, sessizlikSuresi).
  Timer? _sessizlikSayaci;
  // Sessizlik dolduğu için parça kapatıldı, telefonun "bitti" demesi bekleniyor.
  bool _parcaKapatiliyor = false;
  // Kayıt durduruldu, son sonuç bekleniyor.
  bool _sonlandiriliyor = false;
  Completer<void>? _bitisBekleyen;
  // Her yeni kayıtta ve iptalde artar; eski kaydın geç gelen bildirimleri yok sayılır.
  int _dinlemeNo = 0;
  int _metinIstegi = 0; // en son başlatılan metin isteği; eskiler yok sayılır
  bool _metinHatasi = false; // metin üretilemedi: ekranda pratik kartı yerine hata gösterilir
  // Metin isteği yoldayken yenisi başlatılmaz: her istek ücretlidir.
  bool _metinIsteniyor = false;

  final Map<int, Map<String, dynamic>> _kullaniciVerileri = {};

  // "Eğitmenime gönder" düğmesinin hedefi (öğrencinin seçili eğitmeni). Ekran açılırken değil,
  // ilk puan geldiğinde ve ekran başına bir kez aranır: her kart kendi profil okumasını yapmaz.
  // Giriş yoksa, eğitmen seçilmemişse ya da hesap eğitmense null kalır ve düğme çizilmez.
  HocaHedefi? _hocaHedefi;
  bool _hocaHedefiArandi = false;

  @override
  void initState() {
    super.initState();
    _flutterTts = FlutterTts();
    _speechToText = widget.konusmaTanima ?? stt.SpeechToText();
    _sistemleriHazirla();
    _seviyeyiCekVeBasla();
  }

  Future<void> _seviyeyiCekVeBasla() async {
    final String seviye = await mevcutSeviye();
    if (!mounted) return;
    if (_seviyeler.contains(seviye)) setState(() => _seciliSeviye = seviye);
    _yeniMetinUret();
  }

  Future<void> _sistemleriHazirla() async {
    // 1. TTS (SESLİ OKUMA) KURULUMU - KALIN VE SOFT AYARI
    try {
      final ayar = await ttsAyarlariniOku();
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(ayar.hiz * 0.8); // okuma için biraz daha sakin
      await _flutterTts.setPitch(ayar.perde);
    } catch (e) { debugPrint("TTS ayar hatası: $e"); }

    try {
      var rawVoices = await _flutterTts.getVoices;
      if (rawVoices != null) {
        List<dynamic> sesler = rawVoices;
        Map<dynamic, dynamic>? erkekSesi;

        for (var ses in sesler) {
          if (ses["locale"] != null && ses["locale"].toString().startsWith("en-US")) {
            String sesIsmi = ses["name"].toString().toLowerCase();

            // YENİ: Yüksek kaliteli (network) erkek seslerini önceliklendir
            if (sesIsmi.contains("network-male") ||
                sesIsmi.contains("male") ||
                sesIsmi.contains("alex") ||
                sesIsmi.contains("fred") ||
                sesIsmi.contains("iom") ||
                sesIsmi.contains("tpm") ||
                sesIsmi.contains("jtv")) {
              erkekSesi = ses;
              break;
            }
          }
        }

        if (erkekSesi != null) {
          await _flutterTts.setVoice({"name": erkekSesi["name"], "locale": erkekSesi["locale"]});
        } else {
           var herhangiBir = sesler.firstWhere((v) => v is Map && v["locale"].toString().startsWith("en-US"), orElse: () => null);
           if (herhangiBir != null) {
             await _flutterTts.setVoice({"name": herhangiBir["name"], "locale": herhangiBir["locale"]});
           }
        }
      }
    } catch (e) { debugPrint("Ses arama hatası: $e"); }

    _flutterTts.setStartHandler(() { if (mounted) setState(() => _isSpeaking = true); });
    _flutterTts.setCompletionHandler(() { if (mounted) setState(() { _isSpeaking = false; _aktifOkumaIndex = null; }); });
    _flutterTts.setCancelHandler(() { if (mounted) setState(() { _isSpeaking = false; _aktifOkumaIndex = null; }); });
    // Mikrofon (konuşma tanıma) burada kurulmaz: izin ilk mikrofon dokunuşunda sorulur.
  }

  /// Konuşma tanımayı ilk mikrofon dokunuşunda kurar; mikrofon izni o zaman sorulur.
  /// Kurulamadıysa her dokunuşta yeniden dener: izin sonradan verilince ekrandan çıkıp
  /// girmek gerekmez.
  Future<bool> _konusmayiHazirla() async {
    if (!_sttHazirMi) {
      try {
        _sttHazirMi = await _speechToText.initialize(onStatus: _dinleyiciler.durum, onError: _dinleyiciler.hata);
      } catch (e) {
        debugPrint("STT Başlatılamadı: $e");
      }
      // Kurulum sürerken (izin penceresi açıkken) ekran kapandıysa dinleyici bağlanmaz.
      if (!mounted) return false;
    }
    if (_sttHazirMi) {
      // Telefondaki İngilizce seçilir; yoksa ya da telefon dil listesini vermezse en_US istenir
      // (telefonun varsayılan dili Türkçe olabilir, okuma Türkçe dinlenmemeli). Sonuç uygulama
      // boyunca saklanır; telefon yanıt vermese de mikrofon en çok bir kez, 2 sn bekler.
      _yerelKimlik = await ingilizceDinlemeDili(_speechToText);
      if (!mounted) return false;
    }
    // Konuşma tanımayı başka bir ekran daha önce kurduysa initialize dinleyicileri kaydetmez;
    // araya başka bir ekran da girmiş olabilir. Bu yüzden her dinlemeden önce elle bağlanır.
    _dinleyiciler.bagla(_speechToText);
    return _sttHazirMi;
  }

  void _durumGeldi(String durum) {
    if (durum != 'done') return;
    // Kayıt sürüyorsa telefon kısa bir sessizlikte parçayı kendiliğinden bitirmiştir.
    if (!_sonlandiriliyor) {
      _parcaBitti();
      return;
    }
    // Kayıt durdurulmuş, son sonuç bekleniyor. Parçada sonuç geldiyse "done" son sonuçtan
    // sonra gelir: beklenen bitiştir. Henüz hiç sonuç gelmediyse telefon "done"ı hemen,
    // son sonucu ise ondan sonra yollar; o durumda bitişi son sonuç (ya da süre) haber verir.
    if (_parcadaSonucVar) _bitisiHaberVer();
  }

  void _bitisiHaberVer() {
    final Completer<void>? bekleyen = _bitisBekleyen;
    if (bekleyen != null && !bekleyen.isCompleted) bekleyen.complete();
  }

  void _hataGeldi(SpeechRecognitionError hata) {
    debugPrint("Konuşma tanıma hatası: ${hata.errorMsg}");
    if (_aktifDinlemeIndex == null) return;
    if (sessizlikHatasiMi(hata.errorMsg)) {
      _parcaBitti();
      return;
    }
    final String? mesaj = konusmaHatasiMesaji(hata.errorMsg);
    if (mesaj == null) return;
    // Hata alan parçanın "done" bildirimi beklenmez.
    _parcaAcik = false;
    if (izinHatasiMi(hata.errorMsg) && mounted) setState(() => _mikrofonSorunu = mesaj);
    _dinlemeyiBitir(hataMesaji: mesaj);
  }

  void _uyar(String mesaj) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mesaj), duration: const Duration(seconds: 4)));
  }

  Future<void> _yeniMetinUret() async {
    if (_metinIsteniyor) return;
    _metinIsteniyor = true;
    try {
      await _metniIste();
    } finally {
      _metinIsteniyor = false;
    }
  }

  Future<void> _metniIste() async {
    final int istek = ++_metinIstegi;
    _dinlemeyiIptalEt();
    try { await _flutterTts.stop(); } catch (_) {}
    if (!mounted) return;

    setState(() {
      _isSpeaking = false;
      _aktifOkumaIndex = null;
      _metinYukleniyor = true;
      _metinHatasi = false;
      _kullaniciVerileri.clear();
      _cumleler = [];
      _sorular = [];
      _soruYanitlari.clear();
      _aktifDinlemeIndex = null;
      _okumaMetni = "Generating a fresh text for $_seciliSeviye level...";
    });

    String yeniMetin;
    List<String> yeniCumleler = [];
    List<OkumaSorusu> yeniSorular = [];
    bool hata = false;
    try {
      // Metin ve anlama soruları tek istekte gelir; uzunluk ve yanıt sınırı seviyeye göre seçilir.
      final String yanit = await _claude.sor(
        sistem: okumaMetniSistemi,
        istem: okumaMetniIstemi(_seciliSeviye),
        maxTokens: okumaMetniTokenSiniri(_seciliSeviye),
        // Yarım metin pratik kartına düşmesin.
        kesilirseHata: true,
      );
      final icerik = okumaIceriginiCoz(yanit);
      if (icerik.metin.isEmpty) throw const ClaudeHatasi(ClaudeServisi.beklenmedikYanitMesaji);
      yeniMetin = icerik.metin;
      yeniCumleler = cumlelereBol(icerik.metin);
      yeniSorular = icerik.sorular;
    } on ClaudeHatasi catch (e) {
      yeniMetin = e.kullaniciMesaji;
      hata = true;
    } catch (e) {
      debugPrint("Okuma metni üretilemedi: $e");
      yeniMetin = ClaudeServisi.genelHataMesaji;
      hata = true;
    }

    // Bu arada yeni bir istek başladıysa (seviye değişti vb.) eski sonucu gösterme.
    if (!mounted || istek != _metinIstegi) return;
    setState(() {
      _okumaMetni = yeniMetin;
      _cumleler = yeniCumleler;
      _sorular = yeniSorular;
      _metinHatasi = hata;
      _metinYukleniyor = false;
    });
  }

  Future<void> _metniSesliDinle(int index) async {
    if (_aktifDinlemeIndex != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Sen konuşurken öğretmeni dinleyemezsin!"), backgroundColor: Colors.redAccent));
      return;
    }

    if (_aktifOkumaIndex != null) {
      int? oncekiIndex = _aktifOkumaIndex;
      try { await _flutterTts.stop(); } catch (_) {}
      if (!mounted) return;
      setState(() { _isSpeaking = false; _aktifOkumaIndex = null; });
      if (oncekiIndex == index) return;
    }

    if (index != -1 && index >= _cumleler.length) return;
    setState(() => _aktifOkumaIndex = index);
    String okunacakMetin = index == -1 ? _okumaMetni : _cumleler[index];
    try { await _flutterTts.speak(okunacakMetin); } catch (e) { debugPrint("Okuma hatası: $e"); }
  }

  // Mikrofona dokunma: dinlemiyorsa kaydı başlatır; aynı mikrofona ikinci dokunuş kaydı
  // durdurur ve okumayı değerlendirir.
  Future<void> _mikrofonuTetikle(int index) async {
    if (_mikrofonAciliyor || _sonlandiriliyor) return;
    // Bu kartın okuması değerlendirilirken gelen dokunuş yok sayılır: yeni kayıt okumayı siler,
    // yoldaki değerlendirme de boşa giderdi. Kart yenile düğmesiyle sıfırlanabilir.
    if (_kullaniciVerileri[index]?['degerlendiriliyor'] == true) return;
    if (_aktifDinlemeIndex == index) {
      await _dinlemeyiBitir();
      return;
    }

    _mikrofonAciliyor = true;
    final int metinNo = _metinIstegi;
    try {
      // Başka bir kart dinleniyorsa önce o bitirilir ve değerlendirilir.
      if (_aktifDinlemeIndex != null) await _dinlemeyiBitir();
      if (!mounted) return;

      // Mikrofon izni ekran açılırken değil, burada (ilk dokunuşta) sorulur.
      final bool hazir = await _konusmayiHazirla();
      if (!mounted) return;
      if (!hazir) {
        // Açıklama ekranda kalır; öğrenci izni verip yeniden dokununca kurulum yeniden denenir.
        if (_mikrofonSorunu != null) _uyar("Mikrofon hâlâ açılamadı. Yukarıdaki adımları dene.");
        setState(() => _mikrofonSorunu = mikrofonKurulamadiMesaji);
        return;
      }

      // Öğretmen okurken dinlemeye başlanırsa mikrofon öğretmenin sesini yazar.
      if (_isSpeaking) {
        try { await _flutterTts.stop(); } catch (_) {}
        if (!mounted) return;
        setState(() => _isSpeaking = false);
        await Future.delayed(const Duration(milliseconds: 300));
      }
      // Beklerken ekran kapandıysa ya da metin değiştiyse mikrofon açılmaz.
      if (!mounted || metinNo != _metinIstegi) return;

      _dinlemeNo++;
      _dikte.basla('');
      setState(() {
        _mikrofonSorunu = null;
        _aktifDinlemeIndex = index;
        _kullaniciVerileri[index] = {
          'okuma': 'Listening...',
          'degerlendiriliyor': false,
          'geribildirim': '',
          'skor': 0,
          'puanlandi': false,
          'okunamayanlar': const <String>[],
        };
      });
    } finally {
      _mikrofonAciliyor = false;
    }

    final int buDinleme = _dinlemeNo;
    try {
      await _parcayiDinle();
    } catch (e) {
      debugPrint("Mikrofon dinleyemedi: $e");
      if (!mounted || buDinleme != _dinlemeNo) return;
      _parcaAcik = false;
      _sessizlikSayaci?.cancel();
      setState(() {
        _aktifDinlemeIndex = null;
        _kullaniciVerileri.remove(index);
      });
      _uyar("Mikrofon başlatılamadı. Tekrar dene.");
    }
  }

  /// Bir dinleme parçası başlatır. Öğrenci durdurana ya da susana kadar parçalar art arda
  /// eklenir; böylece uzun metinde nefes almak için durmak okumayı yarıda kesmez.
  Future<void> _parcayiDinle() async {
    final int buDinleme = _dinlemeNo;
    final int? index = _aktifDinlemeIndex;
    _parcaAcik = true;
    _parcadaSonucVar = false;
    _parcaKapatiliyor = false;
    await _speechToText.listen(
      onResult: (sonuc) {
        // Başka kayda geçildiyse ya da değerlendirme başladıysa geç gelen sonuç yok sayılır.
        if (!mounted || buDinleme != _dinlemeNo) return;
        if (_aktifDinlemeIndex == null && !_sonlandiriliyor) return;
        final Map<String, dynamic>? kayit = _kullaniciVerileri[index];
        if (kayit == null) return;
        _parcadaSonucVar = true;
        // Söz geliyor: sessizlik süresi baştan başlar.
        if (_parcaAcik && !_sonlandiriliyor) _sessizligiIzle(buDinleme);
        _dikte.parcaGuncelle(sonuc.recognizedWords);
        if (_dikte.metin.isNotEmpty) setState(() => kayit['okuma'] = _dikte.metin);
        // Durdurulan kaydın beklenen son sonucu geldi.
        if (_sonlandiriliyor && sonuc.finalResult) _bitisiHaberVer();
      },
      localeId: _yerelKimlik,
      // pauseFor / listenFor bilerek verilmez: eklentinin bu zamanlayıcıları parçalar arasında
      // birikip okumayı yarıda kesiyor. Sessizliği aşağıdaki sayaç izler.
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
        cancelOnError: false,
      ),
    );
    // Beklerken kayıt bitmediyse ve parça hâlâ açıksa sessizlik izlenmeye başlar.
    if (mounted && buDinleme == _dinlemeNo && _aktifDinlemeIndex != null && _parcaAcik) _sessizligiIzle(buDinleme);
  }

  void _sessizligiIzle(int buDinleme) {
    _sessizlikSayaci?.cancel();
    _sessizlikSayaci = Timer(sessizlikSuresi, () => _sessizlikDoldu(buDinleme));
  }

  /// Süren parçada [sessizlikSuresi] boyunca hiçbir sonuç gelmedi: parça kapatılır. Telefon
  /// "bitti" deyince _parcaBitti karar verir: parçada söz varsa dinleme yeni parçayla sürer,
  /// parça boşsa öğrenci susmuştur ve okuma değerlendirilir.
  void _sessizlikDoldu(int buDinleme) {
    if (!mounted || buDinleme != _dinlemeNo || _aktifDinlemeIndex == null || !_parcaAcik) return;
    if (_parcaKapatiliyor) {
      // Parça kapatıldı ama telefon "bitti" demedi (ya da dinlemeyi hiç başlatmadı):
      // mikrofon açık görünüp kalmasın diye kayıt burada bitirilir.
      _dinlemeyiBitir();
      return;
    }
    _parcaKapatiliyor = true;
    _sessizligiIzle(buDinleme);
    _speechToText.stop().catchError((Object e) { debugPrint("Parça kapatılamadı: $e"); });
  }

  /// Telefon bir parçayı bitirdiğinde çağrılır: söz varsa dinleme yeni parçayla sürer; parça
  /// boş geçtiyse öğrenci susmuş demektir, okuma değerlendirilir.
  Future<void> _parcaBitti() async {
    if (_aktifDinlemeIndex == null || !_parcaAcik) return;
    _parcaAcik = false;
    _sessizlikSayaci?.cancel();
    final int buDinleme = _dinlemeNo;
    if (_dikte.parcayiBitir()) {
      // Biten parçanın gecikmeli bildirimleri yeni parçayla karışmasın diye kısa bir ara verilir.
      await Future<void>.delayed(const Duration(milliseconds: 250));
    } else {
      // Parça sonuçsuz bitti. Telefon bunun nedenini (izin, internet, dil paketi) "bitti"
      // bildiriminden sonra yollar; dinleme hemen kapatılırsa o hata kaybolur. Kapatmadan kısa
      // süre beklenir: gerçek bir hata gelirse _hataGeldi kaydı kendi mesajıyla bitirir.
      await Future<void>.delayed(bosParcaHataBeklemesi);
      if (!mounted || buDinleme != _dinlemeNo || _aktifDinlemeIndex == null) return;
      // Beklerken parçanın geç kalan sonucu geldiyse parça boş değildi, dinleme sürer;
      // gelmediyse öğrenci susmuştur.
      if (!_dikte.parcayiBitir()) {
        await _dinlemeyiBitir();
        return;
      }
    }
    if (!mounted || buDinleme != _dinlemeNo || _aktifDinlemeIndex == null) return;
    try {
      await _parcayiDinle();
    } catch (e) {
      debugPrint("Dinleme sürdürülemedi: $e");
      _parcaAcik = false;
      await _dinlemeyiBitir();
    }
  }

  // Hem "durdur" dokunuşu hem de boş geçen parça buraya gelir: kayıt kapanır, bir şey
  // okunduysa değerlendirilir. [hataMesaji] verilirse (internet yok vb.) okuma yarım kalmıştır;
  // değerlendirilmez, mesaj gösterilir.
  Future<void> _dinlemeyiBitir({String? hataMesaji}) async {
    final int? index = _aktifDinlemeIndex;
    if (index == null) return;
    final int buDinleme = _dinlemeNo;
    final bool parcaSuruyordu = _parcaAcik;
    _parcaAcik = false;
    _sessizlikSayaci?.cancel();
    _sonlandiriliyor = true;
    final Completer<void> bitis = _bitisBekleyen = Completer<void>();
    if (mounted) {
      setState(() {
        _aktifDinlemeIndex = null;
        if (hataMesaji == null) _kullaniciVerileri[index]?['degerlendiriliyor'] = true;
      });
    }
    try { await _speechToText.stop(); } catch (e) { debugPrint("Dinleme durdurulamadı: $e"); }
    // Süren parçanın son sonucu durdurduktan biraz sonra gelir; yarım metin puanlanmasın diye
    // telefon "bitti" diyene kadar (en çok 2,5 sn) beklenir. Parçada henüz hiç sonuç gelmediyse
    // (öğrenci okur okumaz durdurdu) telefon "bitti"yi hemen der, sözü ardından yollar; söz
    // kaybolmasın diye o durumda son sonuç kısa bir süre (en çok 0,8 sn) beklenir.
    if (parcaSuruyordu) {
      final Duration enCok = Duration(milliseconds: _parcadaSonucVar ? 2500 : 800);
      await bitis.future.timeout(enCok, onTimeout: () {});
    }
    // Bu arada kayıt iptal edildiyse (yeni metin, kart sıfırlama, çıkış) yapılacak bir şey yoktur.
    if (!mounted || buDinleme != _dinlemeNo) return;
    _sonlandiriliyor = false;
    _bitisBekleyen = null;
    _dikte.parcayiBitir();
    final String okunan = _dikte.metin;
    final Map<String, dynamic>? kayit = _kullaniciVerileri[index];
    if (kayit == null) return;
    if (okunan.isEmpty) {
      // Hiçbir şey duyulmadı: kart eski hâline döner, öğrenci uyarılır.
      setState(() => _kullaniciVerileri.remove(index));
      _uyar(hataMesaji ?? konusmaHatasiMesaji('error_no_match')!);
      return;
    }
    setState(() {
      kayit['okuma'] = okunan;
      kayit['degerlendiriliyor'] = false;
    });
    if (hataMesaji != null) {
      _uyar(hataMesaji);
      return;
    }
    // Değerlendirme beklenmez: öğrenci bu arada başka bir kartı kaydetmeye başlayabilir.
    unawaited(_okumayiDegerlendir(index));
  }

  // Kaydı, okunanı değerlendirmeden keser (yeni metin, kartı sıfırlama, ekrandan çıkış).
  void _dinlemeyiIptalEt() {
    _dinlemeNo++;
    _parcaAcik = false;
    _sessizlikSayaci?.cancel();
    _sonlandiriliyor = false;
    final Completer<void>? bekleyen = _bitisBekleyen;
    _bitisBekleyen = null;
    if (bekleyen != null && !bekleyen.isCompleted) bekleyen.complete();
    _aktifDinlemeIndex = null;
    _speechToText.cancel().catchError((Object e) { debugPrint("Dinleme iptal edilemedi: $e"); });
  }

  void _cumleyiSifirla(int index) {
    setState(() {
      _kullaniciVerileri.remove(index);
      if (_aktifDinlemeIndex == index) _dinlemeyiIptalEt();
    });
  }

  Future<void> _hocaHedefiniAra() async {
    if (_hocaHedefiArandi) return;
    _hocaHedefiArandi = true;
    HocaHedefi? hedef;
    try {
      hedef = await (widget.hocaHedefiBul ?? hocaHedefiniBul)();
    } catch (e) {
      // Profil okunamadı (bağlantı yok vb.): sonraki puanda yeniden denenir.
      debugPrint("Eğitmen bilgisi okunamadı: $e");
      _hocaHedefiArandi = false;
    }
    if (!mounted || hedef == null) return;
    setState(() => _hocaHedefi = hedef);
  }

  /// Puanlanan kartın altındaki "Eğitmenime gönder" düğmesi. Yalnızca puan, okunan bölüm
  /// (tam metin ya da kaçıncı cümle) ve seviye gider; metnin kendisi, öğrencinin söyledikleri
  /// ve geri bildirim gönderilmez.
  Widget _hocamaGonderDugmesi(int index, Map<String, dynamic> veri) {
    final int puan = veri['skor'] as int;
    final String seviye = _seciliSeviye;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerRight,
        // Ekranın zemini temadan bağımsız koyudur; düğme açık renkle çizilir.
        child: Theme(
          data: Theme.of(context).copyWith(
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white54,
                side: const BorderSide(color: Colors.white38),
              ),
            ),
          ),
          child: HocamaGonderDugmesi(
            sonucKimligi: veri['sonucKimligi'] as String,
            metinUret: () => okumaPuaniMesaji(puan: puan, baslik: index == -1 ? 'Tam metin' : '${index + 1}. cümle', seviye: seviye),
            hedefBul: () async => _hocaHedefi,
            gonderici: widget.hocaGonderici,
          ),
        ),
      ),
    );
  }

  Future<void> _okumayiDegerlendir(int index) async {
    final Map<String, dynamic>? kayit = _kullaniciVerileri[index];
    if (kayit == null || !mounted) return;
    if (index != -1 && index >= _cumleler.length) return;
    // Bu okumanın değerlendirmesi yoldaysa aynı istek ikinci kez gönderilmez.
    if (kayit['degerlendiriliyor'] == true) return;
    setState(() => kayit['degerlendiriliyor'] = true);

    final String hedefMetin = index == -1 ? _okumaMetni : _cumleler[index];
    final String kullaniciOkumasi = (kayit['okuma'] ?? '').toString();
    final String seviye = _seciliSeviye;

    // Okuma doğruluğu uygulamada hesaplanır: asıl metnin kelimelerinden kaçı tanındı. Puan yapay
    // zekâya bağlı değildir; istek başarısız olsa da görünür, sayılır ve eğitmene gönderilebilir.
    final karsilastirma = okumaKarsilastir(hedefMetin, kullaniciOkumasi);
    final int skor = karsilastirma.puan;
    final bool tamOkundu = karsilastirma.okunamayanlar.isEmpty;
    setState(() {
      kayit['skor'] = skor;
      kayit['okunamayanlar'] = karsilastirma.okunamayanlar;
      kayit['puanlandi'] = true;
      // Bütün kelimeler tanındıysa ipucu istenmez (her istek ücretlidir).
      kayit['geribildirim'] = tamOkundu ? tamOkumaNotu(seviye) : '';
      kayit['degerlendiriliyor'] = !tamOkundu;
      // Bu değerlendirmeye özgü kimlik: aynı puan eğitmene ikinci kez gönderilemez.
      kayit['sonucKimligi'] = 'okuma-${DateTime.now().microsecondsSinceEpoch}-$index';
    });
    // İlerleme özeti: yalnızca puan kaydedilir; okunan metin ve geri bildirim kaydedilmez.
    IlerlemeServisi.varsayilan.okumaDegerlendirildi(skor);
    unawaited(_hocaHedefiniAra());
    if (tamOkundu) return;

    String geriBildirim;
    bool basarili = false;
    try {
      final Map<String, dynamic> yanit = await _claude.jsonIste(
        sistem: okumaIpucuSistemi,
        istem: okumaIpucuIstemi(seviye: seviye, hedefMetin: hedefMetin, okunan: kullaniciOkumasi, okunamayanlar: karsilastirma.okunamayanlar),
      );
      final sonuc = okumaDegerlendirmesiniCoz(yanit);
      geriBildirim = sonuc.geribildirim.isEmpty ? ClaudeServisi.bosYanitMesaji : sonuc.geribildirim;
      basarili = sonuc.geribildirim.isNotEmpty;
    } on ClaudeHatasi catch (e) {
      geriBildirim = e.kullaniciMesaji;
    } catch (e) {
      debugPrint("Okuma ipucu alınamadı: $e");
      geriBildirim = ClaudeServisi.genelHataMesaji;
    }

    // Kart bu arada sıfırlandıysa ya da metin değiştiyse sonucu yazma.
    if (!mounted || !identical(_kullaniciVerileri[index], kayit)) return;
    setState(() {
      kayit['geribildirim'] = geriBildirim;
      kayit['degerlendiriliyor'] = false;
    });
    // İpucu A1-A2 öğrencisine Türkçe yazılır; İngilizce ses Türkçe metni okuyamadığı için
    // seslendirilmez. Öğrenci bu arada başka bir kartı kaydediyorsa da seslendirilmez (mikrofon
    // onu yazardı).
    if (basarili && !turkceAciklamaSeviyesiMi(seviye) && _aktifDinlemeIndex == null) {
      try { await _flutterTts.speak(geriBildirim); } catch (e) { debugPrint("Okuma hatası: $e"); }
    }
  }

  /// Anlama sorusunda bir şık seçildi. Seçim değiştirilemez; son soru da yanıtlanınca doğru
  /// sayısı ilerleme özetine yazılır (yalnızca sayılar).
  void _soruyuYanitla(int soru, int secenek) {
    if (_soruYanitlari.containsKey(soru) || soru >= _sorular.length) return;
    setState(() => _soruYanitlari[soru] = secenek);
    if (_soruYanitlari.length == _sorular.length) {
      IlerlemeServisi.varsayilan.anlamaSorulariYanitlandi(dogru: _dogruYanitSayisi, toplam: _sorular.length);
    }
  }

  int get _dogruYanitSayisi => [for (final giris in _soruYanitlari.entries) if (_sorular[giris.key].dogru == giris.value) 1].length;

  /// Metnin anlama soruları: her sorunun şıklarına dokunulur, doğru şık yeşil, yanlış seçim
  /// kırmızı görünür. Sorular yapay zekâya yeniden sorulmaz; yanıt uygulamada denetlenir.
  Widget _anlamaSorulariKarti() {
    final bool bitti = _soruYanitlari.length == _sorular.length;
    return Container(
      key: const ValueKey('anlama-sorulari'),
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("COMPREHENSION QUESTIONS", style: GoogleFonts.poppins(color: Colors.deepOrangeAccent, fontWeight: FontWeight.bold, fontSize: 14)),
          for (int soru = 0; soru < _sorular.length; soru++) ...[
            const SizedBox(height: 16),
            Text("${soru + 1}. ${_sorular[soru].soru}", style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (int secenek = 0; secenek < _sorular[soru].secenekler.length; secenek++) _secenekSatiri(soru, secenek),
          ],
          if (bitti) ...[
            const SizedBox(height: 14),
            Text("Score: $_dogruYanitSayisi / ${_sorular.length}", key: const ValueKey('anlama-sonucu'), style: GoogleFonts.poppins(color: _getSkorRengi((_dogruYanitSayisi * 100 / _sorular.length).round()), fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ],
      ),
    );
  }

  Widget _secenekSatiri(int soru, int secenek) {
    final int? secilen = _soruYanitlari[soru];
    final bool yanitlandi = secilen != null;
    final bool dogruSik = _sorular[soru].dogru == secenek;
    Color kenar = Colors.white24;
    Color yazi = Colors.white70;
    IconData? ikon;
    if (yanitlandi && dogruSik) { kenar = Colors.greenAccent; yazi = Colors.greenAccent; ikon = Icons.check_circle_rounded; }
    else if (yanitlandi && secilen == secenek) { kenar = Colors.redAccent; yazi = Colors.redAccent; ikon = Icons.cancel_rounded; }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: !yanitlandi,
        child: InkWell(
          key: ValueKey('anlama-$soru-$secenek'),
          borderRadius: BorderRadius.circular(12),
          onTap: yanitlandi ? null : () => _soruyuYanitla(soru, secenek),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: kenar)),
            child: Row(children: [
              Expanded(child: Text(_sorular[soru].secenekler[secenek], style: GoogleFonts.poppins(color: yazi, fontSize: 14))),
              if (ikon != null) Padding(padding: const EdgeInsets.only(left: 8), child: Icon(ikon, color: yazi, size: 18)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    // Ekrandan çıkınca mikrofon dinlemeye devam etmez; yarım okuma değerlendirilmez.
    // Sessizlik sayacı da burada durur.
    _dinlemeyiIptalEt();
    _dinleyiciler.birak(_speechToText);
    super.dispose();
  }

  Widget _pratikKartiOlustur(String metin, int index, String baslik) {
    bool isOkunuyor = _aktifOkumaIndex == index;
    bool isDinleniyor = _aktifDinlemeIndex == index;

    Map<String, dynamic>? veri = _kullaniciVerileri[index];
    bool veriVar = veri != null;
    bool degerlendiriliyor = veriVar && veri['degerlendiriliyor'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: index == -1 ? Colors.white.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isOkunuyor ? Colors.blueAccent : (isDinleniyor ? Colors.greenAccent : Colors.white.withValues(alpha: 0.1))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (index == -1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(baslik, style: GoogleFonts.poppins(color: Colors.deepOrangeAccent, fontWeight: FontWeight.bold, fontSize: 14)),
            ),

          Text(
            metin,
            style: GoogleFonts.lora(color: Colors.white, fontSize: index == -1 ? 18 : 20, height: 1.5, fontWeight: FontWeight.w500),
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (veriVar && !isDinleniyor)
                GestureDetector(
                  onTap: () => _cumleyiSifirla(index),
                  child: Container(
                    margin: const EdgeInsets.only(right: 15),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.refresh_rounded, color: Colors.white54, size: 24),
                  ),
                ),

              GestureDetector(
                onTap: () => _metniSesliDinle(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isOkunuyor ? Colors.redAccent.withValues(alpha: 0.2) : Colors.blueAccent.withValues(alpha: 0.2),
                    shape: BoxShape.circle
                  ),
                  child: Icon(isOkunuyor ? Icons.stop_rounded : Icons.volume_up_rounded, color: isOkunuyor ? Colors.redAccent : Colors.blueAccent, size: 24),
                ),
              ),
              const SizedBox(width: 15),
              GestureDetector(
                onTap: () => _mikrofonuTetikle(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDinleniyor ? Colors.greenAccent.withValues(alpha: 0.2) : Colors.deepOrangeAccent.withValues(alpha: 0.2),
                    shape: BoxShape.circle
                  ),
                  child: Icon(isDinleniyor ? Icons.stop_rounded : Icons.mic_rounded, color: isDinleniyor ? Colors.greenAccent : Colors.deepOrangeAccent, size: 24),
                ),
              ),
            ],
          ),

          if (veriVar) ...[
            const Divider(color: Colors.white24, height: 30),
            Text("You said:", style: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 12)),
            const SizedBox(height: 5),
            Text("\"${veri['okuma']}\"", style: GoogleFonts.poppins(color: isDinleniyor ? Colors.greenAccent : Colors.white70, fontSize: 14, fontStyle: FontStyle.italic)),
            const SizedBox(height: 15),

            if (veri['puanlandi'] == true) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Reading accuracy", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12)),
                  Text("${veri['skor']}%", style: GoogleFonts.poppins(color: _getSkorRengi(veri['skor']), fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: veri['skor'] / 100,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(_getSkorRengi(veri['skor'])),
                ),
              ),
              const SizedBox(height: 6),
              // Puanın neyi ölçtüğü açıkça söylenir: telaffuz değil, tanınan kelimeler.
              Text("Telefonun tanıdığı kelimelerin oranıdır; telaffuz ölçümü değildir.", style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11)),
              if ((veri['okunamayanlar'] as List).isNotEmpty) ...[
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: "Not recognized: ", style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
                    TextSpan(text: (veri['okunamayanlar'] as List).join(', '), style: GoogleFonts.poppins(color: Colors.redAccent, fontSize: 13, fontWeight: FontWeight.w600)),
                  ]),
                  key: ValueKey('okunamayanlar-$index'),
                ),
              ],
              const SizedBox(height: 15),
            ],

            if (degerlendiriliyor)
              const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
            else if (veri['geribildirim'].toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.blueAccent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.stars_rounded, color: Colors.blueAccent, size: 18),
                        const SizedBox(width: 5),
                        Text("Teacher's Note", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(veri['geribildirim'], style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
            ],

            if (_hocaHedefi != null && veri['sonucKimligi'] != null) _hocamaGonderDugmesi(index, veri),
          ]
        ],
      ),
    );
  }

  Color _getSkorRengi(int skor) {
    if (skor >= 85) return Colors.greenAccent;
    if (skor >= 60) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: AiCoachSystem.globalCoachButton(context, "ReadingView"),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF13131F), Color(0xFF1E1E2C), Color(0xFF2A2A3D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white), onPressed: () => Navigator.pop(context)),
                    Text("Reading Practice", style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    PopupMenuButton<String>(
                      // Metin yüklenirken seviye değiştirilemez: her seçim ücretli yeni istektir.
                      enabled: !_metinYukleniyor,
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.deepOrangeAccent.withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: Text(_seciliSeviye, style: const TextStyle(color: Colors.deepOrangeAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                      color: const Color(0xFF2A2A3D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      offset: const Offset(0, 50),
                      onSelected: (seviye) {
                        setState(() => _seciliSeviye = seviye);
                        _yeniMetinUret();
                      },
                      itemBuilder: (context) => _seviyeler.map((s) => PopupMenuItem<String>(
                        value: s,
                        child: Text("Level $s", style: TextStyle(color: s == _seciliSeviye ? Colors.deepOrangeAccent : Colors.white)),
                      )).toList(),
                    ),
                  ],
                ),
              ),

              if (_mikrofonSorunu != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.mic_off_rounded, color: Colors.orangeAccent, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_mikrofonSorunu!, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13))),
                    ],
                  ),
                ),

              Expanded(
                child: _metinYukleniyor
                  ? const Center(child: CircularProgressIndicator(color: Colors.deepOrangeAccent))
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        if (_metinHatasi)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 10),
                            child: Column(
                              children: [
                                const Icon(Icons.cloud_off_rounded, color: Colors.white54, size: 56),
                                const SizedBox(height: 15),
                                Text(_okumaMetni, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 15)),
                              ],
                            ),
                          )
                        else if (_okumaMetni.isNotEmpty)
                          _pratikKartiOlustur(_okumaMetni, -1, "FULL PASSAGE"),

                        if (!_metinHatasi && _sorular.isNotEmpty) _anlamaSorulariKarti(),

                        if (_cumleler.length > 1) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Row(
                              children: [
                                const Expanded(child: Divider(color: Colors.white24)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Text("SENTENCE BY SENTENCE", style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                                const Expanded(child: Divider(color: Colors.white24)),
                              ],
                            ),
                          ),

                          ..._cumleler.asMap().entries.map((entry) {
                            return _pratikKartiOlustur(entry.value, entry.key, "");
                          }),
                        ]
                      ],
                    ),
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, -5))],
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
                ),
                child: Center(
                  child: ElevatedButton.icon(
                    // Metin yüklenirken kilitlidir: her dokunuş ücretli yeni istektir.
                    onPressed: _metinYukleniyor ? null : _yeniMetinUret,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text("Generate New Text"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.1),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white.withValues(alpha: 0.05),
                      disabledForegroundColor: Colors.white38,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}