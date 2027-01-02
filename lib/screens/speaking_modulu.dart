import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/claude_servisi.dart';
import '../core/dikte.dart';
import '../core/ekran_acik.dart';
import '../core/konusma_istemi.dart';
import '../core/konusma_kaydi.dart';
import '../core/konusma_tanima.dart';
import '../core/okuma.dart' show turkceAciklamaSeviyesiMi;
import '../core/seviye.dart';
import '../hesap/hocama_gonder.dart';
import '../hesap/ilerleme_servisi.dart';
import '../hesap/mesaj_servisi.dart';
import '../services/ai_coach_system.dart';

part 'speaking/konusma_verisi.dart';
part 'speaking/konusma_sesi.dart';
part 'speaking/konusma_dinleme.dart';
part 'speaking/konusma_panelleri.dart';
part 'speaking/konusma_vitrini.dart';
part 'speaking/sohbet_gorunumu.dart';

/// İpucu isteğinin sistem metnine eklenen güvenlik cümlesi. Öğretmen yanıtlarındaki Türkçe
/// kural (konusmaGuvenlikKurali) öğretmen rolüne yazılmıştır; ipucu isteği ayrı bir İngilizce
/// istem olduğu için aynı korumanın kısa İngilizce karşılığı kullanılır.
const String ipucuGuvenlikKurali =
    "The student may be a minor: never suggest romantic, sexual or insulting sentences; keep suggestions about the topic.";

// ==========================================
// YAPAY ZEKA DESTEKLİ KONUŞMA PRATİĞİ (GERÇEKÇİ 5 FARKLI SES & 3 KARAKTER)
// ==========================================
class KonusmaPratigiEkrani extends StatefulWidget {
  const KonusmaPratigiEkrani({super.key, this.konusmaTanima, this.claude, this.hocaHedefiBul, this.hocaGonderici});

  /// Testlerde sahte bir konuşma tanıma nesnesi ve Claude servisi vermek içindir; verilmezse
  /// uygulamanın tekil nesneleri kullanılır.
  final stt.SpeechToText? konusmaTanima;
  final ClaudeServisi? claude;

  /// Testlerde "Eğitmenime gönder" düğmesine sahte hedef ve sahte gönderici vermek içindir;
  /// verilmezse giriş yapan öğrencinin seçili eğitmeni ve mesaj servisi kullanılır.
  final HocaHedefiBulucu? hocaHedefiBul;
  final MesajGonderici? hocaGonderici;

  @override
  State<KonusmaPratigiEkrani> createState() => _KonusmaPratigiEkraniState();
}

class _KonusmaPratigiEkraniState extends State<KonusmaPratigiEkrani> with WidgetsBindingObserver {
  late final stt.SpeechToText _speechToText = widget.konusmaTanima ?? stt.SpeechToText();
  bool _speechHazir = false;
  // Konuşma tanıma tekil nesnedir; bu ekranın dinleyicileri her dinlemeden önce elle
  // bağlanır, ekran kapanırken bırakılır (bkz. core/konusma_tanima.dart).
  late final KonusmaDinleyicileri _dinleyiciler = _dinleyicileriKur();
  ClaudeServisi get _claude => widget.claude ?? ClaudeServisi.varsayilan;
  late FlutterTts _flutterTts;
  bool _isListening = false;
  // Yazı kutusu: sesle söylenen de buraya yazılır, istenirse elle düzeltilip gönderilir.
  final TextEditingController _yazi = TextEditingController();
  final FocusNode _yaziOdak = FocusNode();
  final DikteMetni _dikte = DikteMetni();
  // Mikrofonun o anki ses düzeyi (0..1); dalga göstergesini besler.
  final ValueNotifier<double> _sesDuzeyi = ValueNotifier<double>(0);
  // Bir dinleme parçası sürüyor mu (aynı parçanın bitişi iki kez işlenmesin diye).
  bool _parcaAcik = false;
  // Süren parçada sessizliği izler: parça başlayınca ve her sonuçta yeniden kurulur
  // (bkz. core/konusma_tanima.dart, sessizlikSuresi).
  Timer? _sessizlikSayaci;
  // Sessizlik dolduğu için parça kapatıldı, telefonun "bitti" demesi bekleniyor.
  bool _parcaKapatiliyor = false;
  // Durdurulduktan sonra gelen son sonucu kaçırmamak için kısa bekleme süresi.
  bool _sonlandiriliyor = false;
  // Konuşma bitince mesaj kendiliğinden gönderilsin mi (kapalıysa önce düzeltilebilir).
  bool _otomatikGonder = true;
  String? _yerelKimlik;
  // Dinleme başlarken yazı kutusunda duran metin (yeni bir şey söylendi mi diye bakılır).
  String _dinlemeOncesiMetin = '';

  final List<Map<String, String>> _mesajlar = [];
  // Sohbet listesinin kaydırması (bkz. speaking/sohbet_gorunumu.dart, _altaKaydir).
  final ScrollController _kaydirma = ScrollController();
  // Liste en altta mı duruyor. Kullanıcı eski mesajları okumak için yukarı kaydırdıysa false
  // olur; o zaman gelen yanıt listeyi zorla aşağı çekmez.
  bool _altaYapisik = true;
  // Listenin son çizilen yüksekliği; klavye ya da yazma göstergesi daraltınca fark edilir.
  double _listeYuksekligi = 0;
  bool _aiDusunuyor = false;
  bool _ipucuBekleniyor = false;
  bool _konuSecimEkraninda = true;
  // Konu ekranındaki "kendi konunu yaz" kutusu.
  final TextEditingController _serbestKonu = TextEditingController();
  // Seans özeti isteği yolda mı; son alınan özet ve alındığı andaki geçmiş uzunluğu. Sohbet
  // ilerlemediyse aynı özet yeniden istenmez (her istek ücretlidir).
  bool _ozetBekleniyor = false;
  SeansOzeti? _sonOzet;
  int _sonOzetUzunlugu = 0;

  // Sohbetin Claude geçmişi (user / assistant sırayla, düz metin); isteğe son mesajları gider
  // (bkz. core/konusma_istemi.dart, gonderilecekGecmis).
  final List<Map<String, dynamic>> _sohbetGecmisi = [];
  // Açık sohbetin sistem metni (karakter + seviye + konu); sohbet başlarken belirlenir.
  String _aktifSistem = "";
  // Her yeni/yüklenen sohbette artar; geç gelen bir yanıt başka sohbete yazılmasın diye kullanılır.
  int _sohbetNo = 0;
  final List<KayitliSohbet> _kayitliSohbetler = [];
  static const String _kayitAnahtari = 'konusmaKayitlari';
  // Açık sohbetin kayıtlı sohbetler listesindeki kaydı; sohbet henüz saklanmadıysa null.
  // Sohbet her öğretmen yanıtında saklandığı için aynı sohbet listeye ikinci kez eklenmesin
  // diye tutulur: kayıt varsa yerinde güncellenir.
  KayitliSohbet? _acikKayit;
  // Açık sohbetin en son saklanan geçmiş uzunluğu; yeni yanıt gelmediyse yeniden yazılmaz.
  int _saklananUzunluk = 0;

  // "Eğitmenime gönder" düğmesinin hedefi (öğrencinin seçili eğitmeni). Ekran açılırken değil,
  // ilk tur konuşulunca ve ekran başına bir kez aranır. Giriş yoksa, eğitmen seçilmemişse ya da
  // hesap eğitmense null kalır ve düğme çizilmez.
  HocaHedefi? _hocaHedefi;
  bool _hocaHedefiArandi = false;
  /// Açık sohbeti eğitmene gönderirken tanıtan kimlik; tur sayısıyla birlikte "aynı sonuç"u belirler.
  /// Sohbetin değişmeyen başından (açılış çifti ve ilk tur) türetilir: sohbet yan menüden ya da
  /// ekrandan çıkılıp yeniden girildikten sonra açılsa da kimlik aynı kalır. Yalnızca bellekte
  /// karşılaştırılır; hiçbir yere gönderilmez ve saklanmaz. Tur konuşulmadıysa boştur.
  String get _sohbetKimligi {
    if (_sohbetGecmisi.length < 4) return '';
    // FNV-1a (32 bit): çalıştırmadan çalıştırmaya değişmeyen özet.
    int ozet = 0x811c9dc5;
    for (final Map<String, dynamic> giris in _sohbetGecmisi.take(4)) {
      for (final int birim in '${giris['content']}\n'.codeUnits) {
        ozet = ((ozet ^ birim) * 0x01000193) & 0xffffffff;
      }
    }
    return 'voice-${ozet.toRadixString(16)}';
  }

  /// Açık sohbette yanıt alınmış tur sayısı. Geçmiş açılış çiftiyle başlar; yanıtı beklenen son
  /// mesaj sayılmaz.
  int get _turSayisi => _sohbetGecmisi.length < 4 ? 0 : (_sohbetGecmisi.length - 2) ~/ 2;

  Future<void> _hocaHedefiniAra() async {
    if (_hocaHedefiArandi) return;
    _hocaHedefiArandi = true;
    HocaHedefi? hedef;
    try {
      hedef = await (widget.hocaHedefiBul ?? hocaHedefiniBul)();
    } catch (e) {
      // Profil okunamadı (bağlantı yok vb.): sonraki turda yeniden denenir.
      debugPrint("Eğitmen bilgisi okunamadı: $e");
      _hocaHedefiArandi = false;
    }
    if (!mounted || hedef == null) return;
    setState(() => _hocaHedefi = hedef);
  }

  final List<String> _seviyeler = ["A1", "A2", "B1", "B2", "C1", "C2"];
  String _seciliSeviye = "A2";

  // İlk açılışta ve kayıtlı karakter artık yoksa (kaldırılan "toxic" / "flirt") kullanılan karakter.
  static const String _varsayilanAiModu = "classic";
  String _seciliAiModu = _varsayilanAiModu;
  String _seciliSesProfili = "m_us_deep";

  // Cihazdan çekilecek gerçek farklı ses dosyaları
  Map<dynamic, dynamic>? _kadinSesiUS;
  Map<dynamic, dynamic>? _kadinSesiGB;
  Map<dynamic, dynamic>? _erkekSesiUS;
  Map<dynamic, dynamic>? _erkekSesiGB;
  Map<dynamic, dynamic>? _erkekSesiAU;

  late String _seciliKategori;
  late String _seciliKonu;

  /// Ayrı dosyalardaki parçalar (dinleme, paneller, görünümler) ekranı bununla yeniler;
  /// `setState` yalnızca State sınıfının içinden çağrılabilir.
  void _yenile(VoidCallback degisiklik) => setState(degisiklik);

  @override
  void initState() {
    super.initState();
    // Uygulama arka plana geçince haber alınır (bkz. didChangeAppLifecycleState).
    WidgetsBinding.instance.addObserver(this);
    _flutterTts = FlutterTts();

    _seciliKategori = _kategoriHavuzu.keys.first;
    _seciliKonu = _kategoriHavuzu[_seciliKategori]!.first;

    _ilkKurulum();
  }

  Future<void> _ilkKurulum() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Kayıtlı sohbetler en başta yüklenir: sonradan yüklenseydi bu arada saklanan
      // bir sohbet eski kayıtların üzerine yazardı.
      _sohbetleriYukle(prefs);

      // Kayıtlı karakter kaldırılmışsa varsayılan karakter kalır.
      String? kayitliMod = prefs.getString('aiMode');
      if (kayitliMod != null && _aiModlari.containsKey(kayitliMod)) _seciliAiModu = kayitliMod;

      String? kayitliSes = prefs.getString('aiVoice');
      if (kayitliSes != null && _sesProfilleri.containsKey(kayitliSes)) _seciliSesProfili = kayitliSes;
      _otomatikGonder = prefs.getBool('speakingAutoSend') ?? true;
      if (mounted) setState(() {});

      final String kayitliSeviye = await mevcutSeviye();
      // Kullanıcı bu arada sohbete başladıysa seviyesi değiştirilmez.
      if (mounted && _konuSecimEkraninda && _seviyeler.contains(kayitliSeviye)) setState(() => _seciliSeviye = kayitliSeviye);
    } catch (e) {
      debugPrint("Konuşma ayarları yüklenemedi: $e");
    }
    await _cihazSesleriniBul();
    await _ttsAyarlariniUygula(okumaYap: false);
    if (mounted) setState(() {});
  }

  Future<void> _ayarlariKaydet(String tur, String deger) async {
    final prefs = await SharedPreferences.getInstance();
    if (tur == "mod") {
      setState(() => _seciliAiModu = deger);
      await prefs.setString('aiMode', deger);
      // Konu seçim ekranındayken sohbet başlatılmaz; seçilen karakter ilk sohbette kullanılır.
      if (mounted && !_konuSecimEkraninda) _yeniSohbetBaslat();
    } else if (tur == "ses") {
      setState(() => _seciliSesProfili = deger);
      await prefs.setString('aiVoice', deger);
      _ttsAyarlariniUygula(okumaYap: true);
    }
  }

  void _sohbetleriYukle(SharedPreferences prefs) {
    // Bu oturumda eklenmiş sohbet varsa korunur (kayıtlılar başa eklenir).
    _kayitliSohbetler.insertAll(0, kayitliSohbetleriCoz(prefs.getString(_kayitAnahtari)));
  }

  Future<void> _sohbetleriKaydet() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kayitAnahtari, kayitliSohbetleriKodla(_kayitliSohbetler));
    } catch (e) {
      debugPrint("Sohbetler kaydedilemedi: $e");
    }
  }

  /// Açık sohbette kullanıcı en az bir yanıt aldıysa onu kayıtlı sohbetlere yazar. Her öğretmen
  /// yanıtından sonra, başka sohbete geçerken, uygulama arka plana geçerken ve ekrandan
  /// çıkarken çağrılır; uygulama yarıda kapansa da o ana kadarki konuşma kaybolmaz.
  void _acikSohbetiSakla() {
    // Yanıtı gelmemiş son mesaj ile hata/uyarı balonları saklanmaz; kullanıcı hiç yanıt
    // almadıysa (yalnızca açılış cümlesi varsa) saklanacak bir sohbet yoktur.
    final KayitliSohbet? kayit = kaydaHazirla(
      konu: _seciliKonu,
      mod: _seciliAiModu,
      seviye: _seciliSeviye,
      sistem: _aktifSistem,
      gecmis: _sohbetGecmisi,
    );
    // Son saklamadan beri yeni yanıt yoksa yazılacak bir şey de yoktur.
    if (kayit == null || kayit.gecmis.length == _saklananUzunluk) return;
    final KayitliSohbet? onceki = _acikKayit;
    final int yer = onceki == null ? -1 : _kayitliSohbetler.indexOf(onceki);
    if (yer >= 0) {
      _kayitliSohbetler[yer] = kayit;
    } else {
      _kayitliSohbetler.add(kayit);
    }
    _acikKayit = kayit;
    _saklananUzunluk = kayit.gecmis.length;
    _sohbetleriKaydet();
  }

  void _konuyuSecVeBasla(String kategori, String konu) {
    setState(() {
      _seciliKategori = kategori;
      _seciliKonu = konu;
      _konuSecimEkraninda = false;
    });
    // Sohbet boyunca ekrana dokunulmasa da ekran kapanmaz; kapanırsa ses ve mikrofon kesilir.
    ekraniAcikTut(true);
    _yeniSohbetBaslat();
  }

  void _yeniSohbetBaslat() {
    _acikSohbetiSakla();
    _dinlemeyiIptalEt();
    _sohbetNo++;
    // Yeni sohbetin henüz kaydı yoktur.
    _acikKayit = null;
    _saklananUzunluk = 0;
    _sonOzet = null;
    _ozetBekleniyor = false;

    _altaYapisik = true;
    setState(() {
      _mesajlar.clear();
      _sohbetGecmisi.clear();
      _yazi.clear();
      _aiDusunuyor = false;
    });

    _yapayZekayiBaslat();
  }

  void _eskiSohbetiYukle(int index) {
    if (index < 0 || index >= _kayitliSohbetler.length) return;
    // Açık sohbet kaybolmasın; kaydı yerinde güncellenir ya da sona eklenir, index değişmez.
    _acikSohbetiSakla();
    _dinlemeyiIptalEt();
    _flutterTts.stop();
    // Açılan sohbet listeden silinmez (uygulama kapanırsa kaybolmasın); en yeni sohbet olarak
    // sona taşınır ve sohbet sürdükçe aynı kayıt güncellenir.
    final KayitliSohbet kayit = _kayitliSohbetler.removeAt(index);
    _kayitliSohbetler.add(kayit);
    _acikKayit = kayit;
    _saklananUzunluk = kayit.gecmis.length;
    final bool karakterVar = _aiModlari.containsKey(kayit.mod);
    _sohbetNo++;
    _sonOzet = null;
    _ozetBekleniyor = false;
    ekraniAcikTut(true);
    setState(() {
      _konuSecimEkraninda = false;
      // Sohbet kendi konusu, karakteri ve seviyesiyle açılır; eski kayıtlarda bunlar yoksa
      // ekrandaki seçimler kalır.
      if (kayit.konu.isNotEmpty) _seciliKonu = kayit.konu;
      if (karakterVar) {
        _seciliAiModu = kayit.mod;
      } else if (kayit.mod.isNotEmpty) {
        // Sohbetin karakteri kaldırılmış: varsayılan karakterle sürer.
        _seciliAiModu = _varsayilanAiModu;
      }
      if (_seviyeler.contains(kayit.seviye)) _seciliSeviye = kayit.seviye;
      _aiDusunuyor = false;
      _yazi.clear();
      // Kaldırılan bir karakterin sohbeti o karakterin metniyle değil, güncel metinle sürer;
      // güvenlik kuralından önce kaydedilmiş sohbetlere kural eklenir.
      _aktifSistem = eskiSohbetSistemi(kayitli: kayit.sistem, karakterVar: karakterVar, guncel: _sistemMetni());
      _mesajlar
        ..clear()
        ..addAll(kayit.mesajlar.map((m) => Map<String, String>.from(m)));
      _sohbetGecmisi
        ..clear()
        ..addAll(kayit.gecmis.map((m) => Map<String, dynamic>.from(m)));
    });
    _sohbetleriKaydet();
    // Daha önce konuşulmuş sohbet eğitmene gönderilebilir.
    if (_turSayisi >= 1) unawaited(_hocaHedefiniAra());
    // Sohbet son mesajından açılır.
    _altaKaydir(zorla: true, aninda: true);
    Navigator.pop(context);
  }

  /// Kayıtlı sohbeti onay alarak siler; silinen sohbet geri getirilemez.
  Future<void> _sohbetiSil(int index) async {
    if (index < 0 || index >= _kayitliSohbetler.length) return;
    final KayitliSohbet silinen = _kayitliSohbetler[index];
    final String ad = silinen.konu.isNotEmpty ? '"${silinen.konu}" sohbeti' : 'Bu sohbet';
    final bool? onay = await showDialog<bool>(
      context: context,
      builder: (diyalog) => AlertDialog(
        title: const Text('Sohbet silinsin mi?'),
        content: Text('$ad bu telefondan silinir ve geri getirilemez.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(diyalog).pop(false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.of(diyalog).pop(true), child: const Text('Sil')),
        ],
      ),
    );
    // Pencere açıkken liste değişmiş olabilir; sıra numarasıyla değil kaydın kendisiyle silinir.
    if (onay != true || !mounted || !_kayitliSohbetler.contains(silinen)) return;
    // Açık sohbetin kaydı silindiyse yeni bir yanıt gelmedikçe yeniden saklanmaz.
    if (identical(silinen, _acikKayit)) _acikKayit = null;
    setState(() => _kayitliSohbetler.remove(silinen));
    _sohbetleriKaydet();
  }

  /// Seçili karakter, seviye ve konuya göre Claude'a verilen sistem metni.
  String _sistemMetni() {
    final mod = _aiModlari[_seciliAiModu]!;
    return konusmaSistemMetni(karakterIstemi: mod['prompt'], seviye: _seciliSeviye, konu: _seciliKonu);
  }

  void _yapayZekayiBaslat() {
    final mod = _aiModlari[_seciliAiModu]!;
    final List<String> acilislar = List<String>.from(mod["acilislar"]);
    final rastgeleMesaj = "${acilislar[Random().nextInt(acilislar.length)]} Let's talk about '$_seciliKonu'.";

    _aktifSistem = _sistemMetni();
    // Claude geçmişi "user" ile başlamak zorunda; açılış cümlesi asistanın ilk yanıtı sayılır.
    _sohbetGecmisi.add({"role": "user", "content": "Hi! Let's start our conversation about '$_seciliKonu'."});
    _sohbetGecmisi.add({"role": "assistant", "content": rastgeleMesaj});

    _mesajEkle("AI", rastgeleMesaj);
    if (!_claude.anahtarVar) _mesajEkle("Hata", ClaudeServisi.anahtarYokMesaji);
    _sesliOku(rastgeleMesaj);
  }

  void _mesajEkle(String gonderen, String metin) {
    if (!mounted) return;
    setState(() => _mesajlar.add({"gonderen": gonderen, "metin": metin, "ceviriGoster": "false"}));
    // Kullanıcının kendi mesajı her zaman görünür; gelen yanıt, kullanıcı yukarıda eski
    // mesajları okumuyorsa görünür.
    _altaKaydir(zorla: gonderen == "Sen");
  }

  Future<void> _ceviriYap(int index, String metin) async {
    if (index < 0 || index >= _mesajlar.length) return;
    final Map<String, String> mesaj = _mesajlar[index];
    if (mesaj["ceviriGoster"] == "yukleniyor") return;
    if (mesaj.containsKey("ceviri")) {
      setState(() => mesaj["ceviriGoster"] = mesaj["ceviriGoster"] == "true" ? "false" : "true");
      return;
    }
    setState(() => mesaj["ceviriGoster"] = "yukleniyor");
    try {
      final String ceviri = await _claude.sor(
        sistem: "You are a translator. Translate the user's English text into natural Turkish. Reply with only the translation, nothing else.",
        istem: metin,
        maxTokens: 800,
        // Yarım çeviri tam çeviri gibi saklanmasın; hata verir, kullanıcı yeniden ister.
        kesilirseHata: true,
      );
      if (!mounted) return;
      setState(() { mesaj["ceviri"] = ceviri; mesaj["ceviriGoster"] = "true"; });
      // Son mesajın çevirisi ekranın altında kalmasın.
      if (identical(_mesajlar.lastOrNull, mesaj)) _altaKaydir();
    } on ClaudeHatasi catch (e) {
      if (!mounted) return;
      setState(() => mesaj["ceviriGoster"] = "false");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.kullaniciMesaji)));
    } catch (e) {
      debugPrint("Çeviri hatası: $e");
      if (mounted) setState(() => mesaj["ceviriGoster"] = "false");
    }
  }

  Future<void> _ipucuIste() async {
    if (_aiDusunuyor || _ipucuBekleniyor || !gecmisGecerli(_sohbetGecmisi)) return;
    setState(() => _ipucuBekleniyor = true);
    String? ipuclari;
    String? hata;
    try {
      // Konuşmanın tamamı tek bir metin olarak verilir; böylece sohbetin kendi akışı bozulmaz.
      final String dokum = konusmaDokumu(_sohbetGecmisi);
      ipuclari = await _claude.sor(
        sistem: "You help an English learner at $_seciliSeviye level keep a conversation going. $ipucuGuvenlikKurali Plain text only, no markdown.",
        istem: "Here is our conversation about $_seciliKonu so far:\n\n$dokum\n\nSuggest 3 very short and natural English sentences the Student can say next to reply to the Teacher. Only output the 3 sentences, each on its own line starting with '• '. Do not translate to Turkish, do not write explanations.",
        maxTokens: 400,
        kesilirseHata: true,
      );
    } on ClaudeHatasi catch (e) {
      hata = e.kullaniciMesaji;
    } catch (e) {
      debugPrint("İpucu hatası: $e");
      hata = ClaudeServisi.genelHataMesaji;
    }
    if (!mounted) return;
    setState(() => _ipucuBekleniyor = false);
    // İpucu alınamadıysa hata, "You can say:" penceresinde ipucu gibi gösterilmez.
    if (ipuclari == null) {
      _uyar(hata ?? ClaudeServisi.genelHataMesaji);
      return;
    }
    _ipucuPenceresiniGoster(ipuclari);
  }

  /// Konu ekranındaki kutuya yazılan konuyla sohbet başlatır.
  void _serbestKonuylaBasla() {
    final String konu = serbestKonuyuTemizle(_serbestKonu.text);
    if (konu.isEmpty) {
      _uyar("Önce konuşmak istediğin konuyu yaz. Örnek: My favourite food");
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _serbestKonu.clear();
    _konuyuSecVeBasla(_serbestKonuKategorisi, konu);
  }

  /// Seans sonu geri bildirimi: öğrencinin hataları, işe yarar kelimeler, güçlü yön ve öneri.
  /// Öğrenci istediğinde, tek istekle alınır; sohbet ilerlemediyse son özet yeniden gösterilir.
  Future<void> _seansOzetiIste() async {
    if (_ozetBekleniyor || _aiDusunuyor) return;
    if (_turSayisi < 1 || !gecmisGecerli(_sohbetGecmisi)) {
      _uyar("Geri bildirim için önce biraz konuş: en az bir mesaj gönder.");
      return;
    }
    final SeansOzeti? onceki = _sonOzet;
    if (onceki != null && _sonOzetUzunlugu == _sohbetGecmisi.length) {
      _seansOzetiniGoster(onceki);
      return;
    }
    final int buSohbet = _sohbetNo;
    final int uzunluk = _sohbetGecmisi.length;
    setState(() => _ozetBekleniyor = true);
    SeansOzeti? ozet;
    String? hata;
    try {
      final Map<String, dynamic> yanit = await _claude.jsonIste(
        sistem: seansOzetiSistemi,
        istem: seansOzetiIstemi(seviye: _seciliSeviye, konu: _seciliKonu, dokum: konusmaDokumu(_sohbetGecmisi)),
        maxTokens: ClaudeServisi.seansOzetiTokenSiniri,
      );
      ozet = seansOzetiniCoz(yanit);
      if (ozet.bosMu) {
        ozet = null;
        hata = ClaudeServisi.beklenmedikYanitMesaji;
      }
    } on ClaudeHatasi catch (e) {
      hata = e.kullaniciMesaji;
    } catch (e) {
      debugPrint("Seans özeti hatası: $e");
      hata = ClaudeServisi.genelHataMesaji;
    }
    // Bu arada başka sohbete geçildiyse sonuç gösterilmez.
    if (!mounted || buSohbet != _sohbetNo) return;
    setState(() => _ozetBekleniyor = false);
    if (ozet != null) {
      _sonOzet = ozet;
      _sonOzetUzunlugu = uzunluk;
    }
    // Öğrenci bu arada konu ekranına döndüyse ne özet sayfası ne de hata uyarısı orada çıkar.
    if (_konuSecimEkraninda) return;
    if (ozet == null) {
      _uyar(hata ?? ClaudeServisi.genelHataMesaji);
      return;
    }
    // Öğretmen konuşurken özet açılırsa ses özetin üstüne binmesin.
    _flutterTts.stop();
    _seansOzetiniGoster(ozet);
  }

  void _uyar(String mesaj) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mesaj), duration: const Duration(seconds: 4)));
  }

  /// Yazı kutusundaki metni gönderir (elle yazılmış ya da sesle söylenmiş).
  Future<void> _yazilaniGonder() async {
    if (_isListening) {
      // Dinlerken gönder'e basıldı: dinleme kapatılır, kutudaki metin aşağıda gönderilir.
      await _dinlemeyiBitir(gonder: false, sessizUyari: true);
      if (!mounted) return;
    }
    final String metin = _yazi.text.trim();
    if (metin.isEmpty || _aiDusunuyor) return;
    _yazi.clear();
    await _yapayZekayaGonder(metin);
  }

  Future<void> _otomatikGonderiDegistir() async {
    setState(() => _otomatikGonder = !_otomatikGonder);
    _uyar(_otomatikGonder
        ? "Otomatik gönder açık: konuşman bitince mesaj kendiliğinden gider."
        : "Otomatik gönder kapalı: söylediğin yazı kutusunda kalır, düzeltip gönderebilirsin.");
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('speakingAutoSend', _otomatikGonder);
    } catch (e) {
      debugPrint("Ayar kaydedilemedi: $e");
    }
  }

  Future<void> _yapayZekayaGonder(String mesaj) async {
    if (mesaj.trim().isEmpty || _aiDusunuyor || !mounted) return;

    _mesajEkle("Sen", mesaj.trim());
    setState(() => _aiDusunuyor = true);

    // Yanıt gelene kadar kullanıcı başka sohbete geçerse (yeni konu, kayıtlı sohbet, ekrandan
    // çıkış) bu yanıt yok sayılır: o sohbetin ne balonlarına ne geçmişine ne de durumuna dokunulur.
    final int buSohbet = _sohbetNo;
    bool guncel() => mounted && buSohbet == _sohbetNo;

    _sohbetGecmisi.add({"role": "user", "content": mesaj.trim()});
    String? hata;
    try {
      // Uzun sohbette yalnızca son mesajlar gider; ekranda ve kayıtta sohbetin tamamı kalır.
      final yanit = await _claude.gonder(sistem: _aktifSistem, mesajlar: gonderilecekGecmis(_sohbetGecmisi));
      if (!guncel()) return;
      // Token sınırına takılan yanıt son tam cümlesinde kesilir; yarım cümle okunmaz, saklanmaz
      // ve sonraki isteklere gitmez. Hiç tam cümle yoksa yanıt alınamamış sayılır.
      final String metin = yanit.kesildi ? tamCumleyeKirp(yanit.metin) : yanit.metin;
      if (metin.isEmpty) throw const ClaudeHatasi(ClaudeServisi.yanitKesildiMesaji);
      _sohbetGecmisi.add({"role": "assistant", "content": metin});
      _mesajEkle("AI", metin);
      // İlerleme özeti: yalnızca tur sayılır, konuşmanın içeriği kaydedilmez. Geçmiş açılış çiftiyle
      // başlar; dört kayıt (açılış çifti + bu tur) sohbetin ilk turudur.
      IlerlemeServisi.varsayilan.konusmaTuru(yeniSohbet: _sohbetGecmisi.length == 4);
      // Uygulama kapanırsa konuşma kaybolmasın diye her yanıttan sonra saklanır.
      _acikSohbetiSakla();
      unawaited(_hocaHedefiniAra());
      // Kullanıcı bu arada konu ekranına döndüyse ya da uygulama arka plandaysa yanıt
      // seslendirilmez; sohbette yazılı durur.
      if (_onPlanda && !_konuSecimEkraninda) _sesliOku(metin);
    } on ClaudeHatasi catch (e) {
      hata = e.kullaniciMesaji;
    } catch (e) {
      debugPrint("AI hatası: $e");
      hata = ClaudeServisi.genelHataMesaji;
    }
    if (!guncel()) return;
    if (hata != null) {
      // Yanıt alınamadı: kullanıcı mesajını geçmişten çıkar; yoksa sıra (user/assistant) bozulur.
      if (_sohbetGecmisi.length > 1 && _sohbetGecmisi.last['role'] == 'user') _sohbetGecmisi.removeLast();
      // Hata balonu öğretmen cümlesi değildir: çevrilmez, seslendirilmez, sohbetle saklanmaz.
      _mesajEkle("Hata", hata);
    }
    setState(() => _aiDusunuyor = false);
  }

  /// Kısa odak kaybı da (inactive) önde sayılır; bkz. [_onPlanda].
  static bool _ondeMi(AppLifecycleState durum) =>
      durum == AppLifecycleState.resumed || durum == AppLifecycleState.inactive;

  /// Uygulama önde mi (ekranı görünüyor mu). Durum henüz bildirilmediyse önde sayılır.
  ///
  /// Bildirim perdesi, izin penceresi ya da ses paneli açılınca uygulama ekranda durduğu hâlde
  /// odağı yitirir (inactive); bu da önde sayılır, yoksa öğretmenin sesi cümlenin ortasında kesilir.
  bool get _onPlanda {
    final AppLifecycleState? durum = WidgetsBinding.instance.lifecycleState;
    return durum == null || _ondeMi(durum);
  }

  /// Uygulama arka plana geçince (başka uygulama, ana ekran, ekran kilidi) mikrofon ve öğretmenin
  /// sesi kapanır, konuşma saklanır. Söylenen yazı kutusunda kalır ama gönderilmez; geri gelince
  /// dinleme kendiliğinden başlamaz, mikrofona yeniden dokunulur.
  ///
  /// Kısa odak kaybında (inactive) hiçbir şey kesilmez. Arka plana geçerken telefon inactive'in
  /// ardından hidden ve paused yollar; susma o zaman olur.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_ondeMi(state)) return;
    final bool dinliyordu = _isListening;
    _dinlemeyiIptalEt();
    _flutterTts.stop();
    _acikSohbetiSakla();
    // Mikrofon düğmesi "dinliyor" görünüp kalmasın.
    if (dinliyordu && mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Ekrandan çıkınca sohbet saklanır; öğretmen konuşmaya ve mikrofon dinlemeye devam etmez.
    _acikSohbetiSakla();
    _sohbetNo++;
    _dinleyiciler.birak(_speechToText);
    _sessizlikSayaci?.cancel();
    _speechToText.cancel();
    _flutterTts.stop();
    // Ekran başka ekranlarda telefonun kendi zaman aşımıyla kapanır.
    ekraniAcikTut(false);
    _kaydirma.dispose();
    _serbestKonu.dispose();
    _yazi.dispose();
    _yaziOdak.dispose();
    _sesDuzeyi.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Sohbet açıkken telefonun geri tuşu ana menüye değil, konu ekranına döner.
    return PopScope(
      canPop: _konuSecimEkraninda,
      onPopInvokedWithResult: (bool cikildi, Object? sonuc) {
        if (!cikildi) _konuEkraninaDon();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        drawer: _buildDrawer(theme, isDark),
        // Sohbet açıkken Nova düğmesi gönder düğmesinin üstüne binmesin diye gizlenir.
        floatingActionButton: _konuSecimEkraninda ? AiCoachSystem.globalCoachButton(context, "SpeakingView") : null,
        body: _konuSecimEkraninda ? _buildVitrinEkrani(theme, isDark) : _buildSohbetEkrani(theme, isDark),
      ),
    );
  }

  /// Sohbetten konu ekranına döner; öğretmen susar, mikrofon kapanır, ekran yeniden telefonun
  /// kendi zaman aşımıyla kapanır.
  void _konuEkraninaDon() {
    _dinlemeyiIptalEt();
    _flutterTts.stop();
    ekraniAcikTut(false);
    setState(() => _konuSecimEkraninda = true);
  }
}
