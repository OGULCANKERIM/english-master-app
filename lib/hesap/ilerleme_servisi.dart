import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding, WidgetsBindingObserver;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ilerleme.dart';
import 'hesap_servisi.dart';

/// [HesapServisi.ilerlemeBelgesiniOku]'nun döndürdüğü: rol, belgedeki özet ve alanın varlığı.
typedef IlerlemeBelgesi = ({String rol, Ilerleme ilerleme, bool alanVar});

/// Öğrenme ekranlarının "şu oldu" bildirimlerini toplar, özeti telefonda saklar ve giriş yapmış
/// öğrencinin kendi `users/{uid}` belgesine seyrek yazar.
///
/// Kurallar:
/// - **Önce telefon.** Her olay hemen SharedPreferences'a yazılır; giriş gerekmez. Telefona ya da
///   Firestore'a yazılamazsa sessizce geçilir: hiçbir çağrı hata fırlatmaz ve ekranı bekletmez.
/// - **Kayıt kimliğe bağlıdır.** Her hesabın telefonda ayrı kaydı vardır (`ilerleme_ozet_<uid>`),
///   girişsiz kullanımın kaydı ayrıdır (`ilerleme_ozet_misafir`). Hesap değişince öteki hesabın
///   sayıları yeni hesaba geçmez.
/// - **Girişsizken biriken kayıt** yalnızca bu telefonda HİÇ hesap kullanılmamışken giriş yapan ilk
///   hesaba devredilir (uygulamayı önce girişsiz deneyip sonra kayıt olan öğrenci emeğini
///   yitirmesin). Telefonda bir kez hesap kullanıldıktan sonra girişsiz biriken kayıt hiçbir
///   hesaba yazılmaz; yalnızca girişsizken görünür.
/// - **Belgeye yalnızca öğrenci yazar.** Rol, oturumun ilk eşitlemesinde belgeden okunur; eğitmen
///   belgesini giriş yapan herkes okuyabildiği için eğitmenin özeti belgeye yazılmaz, belgede
///   eskiden kalan alan varsa silinir. Rol uygulama açıkken değişirse (eğitmen hesabı konsoldan
///   yapılır) profili dinleyen ekran bunu [rolBildir] ile haber verir; servis belgeyi kendisi
///   yeniden okumaz.
/// - **Seyrek yazma.** İlk değişiklikten [yazmaBeklemesi] sonra ve uygulama arka plana geçerken tek
///   bir `update` gider; arada biriken olaylar aynı yazmada toplanır. Belgedekiyle aynı özet
///   yeniden yazılmaz.
/// - **Yeni telefon.** Oturumda bir kez belge okunur ve telefondaki kayıtla [birlestir] kuralıyla
///   birleştirilir (sayılarda büyük olan, "son" değerlerde yeni olan).
class IlerlemeServisi {
  IlerlemeServisi({
    String? Function()? uidOku,
    Future<IlerlemeBelgesi?> Function()? belgeOku,
    Future<void> Function(Map<String, Object?>? ilerleme)? belgeYaz,
    DateTime Function()? saat,
    this.yazmaBeklemesi = const Duration(minutes: 2),
    this.arkaPlaniIzle = true,
  })  : _uidOku = uidOku ?? (() => HesapServisi.uid),
        _belgeOku = belgeOku ?? HesapServisi.ilerlemeBelgesiniOku,
        _belgeYaz = belgeYaz ?? HesapServisi.ilerlemeyiYaz,
        _saat = saat ?? DateTime.now;

  /// Uygulamanın kullandığı tekil servis; öğrenme ekranları olaylarını buna bildirir.
  /// Ekran testleri burayı girişsiz, boş bir servisle değiştirir.
  static IlerlemeServisi varsayilan = IlerlemeServisi();

  static const String _misafir = 'misafir';
  static const String _ozetAnahtari = 'ilerleme_ozet_';
  static const String _kelimeAnahtari = 'ilerleme_kelimeler_';
  static const String _hesapKullanildiAnahtari = 'ilerleme_hesap_kullanildi';

  final String? Function() _uidOku;
  final Future<IlerlemeBelgesi?> Function() _belgeOku;
  final Future<void> Function(Map<String, Object?>? ilerleme) _belgeYaz;
  final DateTime Function() _saat;

  /// İlk değişiklikten belgeye yazmaya kadar beklenen süre; bu sürede gelen olaylar tek yazmada toplanır.
  final Duration yazmaBeklemesi;

  /// Uygulama arka plana geçerken bekleyen yazma hemen gönderilsin mi (testte kapatılır).
  final bool arkaPlaniIzle;

  final ValueNotifier<Ilerleme> _ozet = ValueNotifier<Ilerleme>(Ilerleme.bos);

  /// Şu anki kimliğin (girişli hesap ya da misafir) özeti. İlk [yukle] ya da ilk olaydan önce boştur.
  ValueListenable<Ilerleme> get ozet => _ozet;

  /// Sıradaki son iş; sıra boşken null.
  Future<void>? _kuyruk;
  String? _kimlik;
  Set<String> _kelimeler = <String>{};

  /// Belgede durduğu bilinen (ya da bu oturumda gönderilmiş) özetin JSON metni. Telefonda
  /// saklanmaz: her oturumun ilk eşitlemesinde belgeden okunan özetle kurulur.
  String? _sonYazilan;
  bool _esitlendi = false;
  bool _yazmaYok = false;

  /// Bu kimlik için dışarıdan "rol eğitmen" bildirildi ([rolBildir]).
  bool _egitmenBildirildi = false;
  Timer? _zamanlayici;
  Future<void>? _esitlemeIsi;
  bool _tekrarGerek = false;
  _ArkaPlanGozcusu? _gozcu;

  // ---------------------------------------------------------------- Ekranların bildirimleri

  /// Kelime testi bitti: [puan] doğru, [toplam] soru, [seviye] seçilen seviye.
  void testBitti({required int puan, required int toplam, required String seviye}) =>
      _kaydet((ozet, simdi) => ozet.testBitti(puan: puan, toplam: toplam, seviye: seviye, simdi: simdi));

  /// Word Vault'ta bir kelime "öğrendim" diye yukarı kaydırıldı. Aynı kelime bu telefonda yalnızca
  /// bir kez sayılır; kelimenin kendisi telefonda kalır, belgeye yalnızca sayı gider.
  void kelimeOgrenildi(String kelime) {
    final anahtar = kelime.trim().toLowerCase();
    if (anahtar.isEmpty) return;
    _sirayaKoy(() async {
      await _hazirla();
      final yeniKelime = _kelimeler.add(anahtar);
      final simdi = _saat();
      await _yereleYaz(yeniKelime ? _ozet.value.kelimeOgrenildi(simdi) : _ozet.value.kelimeCalisildi(simdi));
      if (yeniKelime) await _kelimeleriYaz();
      _yazmayiPlanla();
    });
  }

  /// Word Match'te masadaki bütün çiftler bulundu.
  void eslestirmeTamamlandi() => _kaydet((ozet, simdi) => ozet.eslestirmeTamamlandi(simdi));

  /// Reading'de bir okuma değerlendirildi; [puan] 0-100.
  void okumaDegerlendirildi(int puan) => _kaydet((ozet, simdi) => ozet.okumaDegerlendirildi(puan, simdi));

  /// Reading'de bir metnin anlama soruları yanıtlandı: [dogru] doğru, [toplam] soru.
  void anlamaSorulariYanitlandi({required int dogru, required int toplam}) =>
      _kaydet((ozet, simdi) => ozet.anlamaSorulariYanitlandi(dogru: dogru, toplam: toplam, simdi: simdi));

  /// Voice Studio'da öğrencinin mesajına yanıt alındı. [yeniSohbet]: sohbetin ilk turu.
  void konusmaTuru({required bool yeniSohbet}) =>
      _kaydet((ozet, simdi) => ozet.konusmaTuru(yeniSohbet: yeniSohbet, simdi: simdi));

  // ---------------------------------------------------------------- Okuma ve eşitleme

  /// Oturumdaki hesabın profilinde görülen rolü bildirir; profil belgesini zaten dinleyen ekran
  /// (ana menü) her profil değişiminde çağırır. Servis rolü oturumda bir kez okuduğu için uygulama
  /// açıkken eğitmen yapılan hesabı ancak böyle öğrenir.
  ///
  /// [rol] eğitmense bu hesabın özeti artık belgeye yazılmaz, bekleyen yazma iptal edilir ve
  /// belgede özet varsa bir kez silinir. [uid] oturumdaki hesap değilse (geç gelen bildirim)
  /// yok sayılır. Başka rol bildirimi bir şey değiştirmez: "yazma" kararı yalnızca sıkılaşır;
  /// eğitmenlikten öğrenciliğe dönen hesap uygulama yeniden açılınca yazmaya başlar.
  /// Belge okumaz (silinecek alanın varlığı bilinmiyorsa ilk eşitlemeyi başlatır); hata fırlatmaz.
  void rolBildir({required String uid, required String rol}) {
    if (rol != rolEgitmen) return;
    _sirayaKoy(() async {
      await _hazirla();
      if (_guvenliUid() != uid || _kimlik != uid || _yazmaYok) return;
      _egitmenBildirildi = true;
      if (!_esitlendi) {
        // Belgede alan var mı bilinmiyor: ilk eşitleme okur, bildirilen role göre davranır.
        unawaited(_belgeyleEsitle());
        return;
      }
      unawaited(_egitmenOlarakKapat(uid, alanVar: _sonYazilan != null));
    });
  }

  /// Şu anki kimliğin telefondaki özetini yükler ve döndürür. Giriş yapılmışsa belgeyle eşitlemeyi
  /// arka planda başlatır (yeni telefonda özet geri gelir); sonucu [ozet] duyurur. Hata fırlatmaz.
  Future<Ilerleme> yukle() async {
    try {
      await _sirala(_hazirla);
      if (_guvenliUid() != null && !_esitlendi && !_yazmaYok) unawaited(_belgeyleEsitle());
    } catch (e) {
      debugPrint('İlerleme yüklenemedi: $e');
    }
    return _ozet.value;
  }

  /// Bekleyen yazmayı beklemeden gönderir (ör. ana menüye dönünce). Hata fırlatmaz.
  Future<void> simdiYaz() {
    _zamanlayici?.cancel();
    _zamanlayici = null;
    return _belgeyleEsitle();
  }

  /// Sıradaki telefon işlemlerinin bitmesini bekler.
  @visibleForTesting
  Future<void> bosalt() => _kuyruk ?? Future<void>.value();

  /// Bekleyen zamanlayıcıyı ve arka plan gözcüsünü bırakır.
  @visibleForTesting
  void kapat() {
    _zamanlayici?.cancel();
    _zamanlayici = null;
    final gozcu = _gozcu;
    if (gozcu != null) WidgetsBinding.instance.removeObserver(gozcu);
    _gozcu = null;
  }

  /// Zamanlanmış bir belge yazması bekliyor mu.
  @visibleForTesting
  bool get yazmaBekliyor => _zamanlayici != null;

  // ---------------------------------------------------------------- İç işleyiş

  String? _guvenliUid() {
    try {
      return _uidOku();
    } catch (e) {
      debugPrint('Oturum okunamadı: $e');
      return null;
    }
  }

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('İlerleme kaydı açılamadı: $e');
      return null;
    }
  }

  /// İşleri sıraya dizer: oku-değiştir-yaz adımları birbirine karışmaz.
  Future<T> _sirala<T>(Future<T> Function() isi) {
    final onceki = _kuyruk;
    final Future<T> sonuc = onceki == null ? Future<T>.sync(isi) : onceki.then((_) => isi());
    late final Future<void> kuyruk;
    kuyruk = sonuc.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_kuyruk, kuyruk)) _kuyruk = null;
    });
    _kuyruk = kuyruk;
    return sonuc;
  }

  /// [_sirala] gibi, ama sonucu beklenmez ve hata yutulur (ekran bildirimleri için).
  void _sirayaKoy(Future<void> Function() isi) {
    unawaited(_sirala(isi).catchError((Object e) => debugPrint('İlerleme kaydedilemedi: $e')));
  }

  void _kaydet(Ilerleme Function(Ilerleme ozet, DateTime simdi) olay) {
    _sirayaKoy(() async {
      await _hazirla();
      await _yereleYaz(olay(_ozet.value, _saat()));
      _yazmayiPlanla();
    });
  }

  Ilerleme _ozetiOku(SharedPreferences? prefs, String kimlik) {
    try {
      final ham = prefs?.getString('$_ozetAnahtari$kimlik');
      return ham == null ? Ilerleme.bos : Ilerleme.haritadan(jsonDecode(ham));
    } catch (e) {
      debugPrint('İlerleme kaydı okunamadı: $e');
      return Ilerleme.bos;
    }
  }

  Set<String> _kelimeleriOku(SharedPreferences? prefs, String kimlik) {
    try {
      return {...?prefs?.getStringList('$_kelimeAnahtari$kimlik')};
    } catch (e) {
      debugPrint('Kelime kaydı okunamadı: $e');
      return <String>{};
    }
  }

  /// Oturumdaki kimlik değiştiyse (giriş, çıkış, başka hesap) o kimliğin telefondaki kaydını yükler.
  Future<void> _hazirla() async {
    final uid = _guvenliUid();
    final kimlik = uid ?? _misafir;
    if (kimlik == _kimlik) return;

    // Önceki kimliğin bekleyen yazması başka hesaba gitmesin. Telefondaki kaydı durur; o hesap
    // yeniden giriş yapınca belgeye yazılır.
    _zamanlayici?.cancel();
    _zamanlayici = null;
    _esitlendi = false;
    _yazmaYok = false;
    _egitmenBildirildi = false;

    final prefs = await _prefs();
    var ozet = _ozetiOku(prefs, kimlik);
    var kelimeler = _kelimeleriOku(prefs, kimlik);
    if (uid != null && prefs != null) {
      try {
        if (prefs.getBool(_hesapKullanildiAnahtari) != true) {
          // Bu telefondaki ilk hesap: girişsizken biriken kayıt bu hesaba devredilir.
          final misafirOzeti = _ozetiOku(prefs, _misafir);
          final misafirKelimeleri = _kelimeleriOku(prefs, _misafir);
          if (!misafirOzeti.bosMu || misafirKelimeleri.isNotEmpty) {
            ozet = birlestir(ozet, misafirOzeti);
            kelimeler = {...kelimeler, ...misafirKelimeleri};
            await prefs.setString('$_ozetAnahtari$kimlik', jsonEncode(ozet.haritaya()));
            await prefs.setStringList('$_kelimeAnahtari$kimlik', kelimeler.toList());
            await prefs.remove('$_ozetAnahtari$_misafir');
            await prefs.remove('$_kelimeAnahtari$_misafir');
          }
          await prefs.setBool(_hesapKullanildiAnahtari, true);
        }
      } catch (e) {
        debugPrint('İlerleme kaydı hazırlanamadı: $e');
      }
    }
    _kimlik = kimlik;
    _kelimeler = kelimeler;
    _sonYazilan = null;
    _ozet.value = ozet;
  }

  Future<void> _yereleYaz(Ilerleme yeni) async {
    _ozet.value = yeni;
    try {
      final prefs = await _prefs();
      await prefs?.setString('$_ozetAnahtari$_kimlik', jsonEncode(yeni.haritaya()));
    } catch (e) {
      debugPrint('İlerleme telefona yazılamadı: $e');
    }
  }

  Future<void> _kelimeleriYaz() async {
    try {
      final prefs = await _prefs();
      await prefs?.setStringList('$_kelimeAnahtari$_kimlik', _kelimeler.toList());
    } catch (e) {
      debugPrint('Kelime kaydı yazılamadı: $e');
    }
  }

  /// Giriş yapılmışsa belgeye yazmayı [yazmaBeklemesi] sonrasına kurar. Bekleyen yazma varsa
  /// yenisi kurulmaz: art arda gelen olaylar aynı yazmada toplanır.
  void _yazmayiPlanla() {
    if (_guvenliUid() == null || _yazmaYok || _zamanlayici != null) return;
    _zamanlayici = Timer(yazmaBeklemesi, () {
      _zamanlayici = null;
      unawaited(_belgeyleEsitle());
    });
    if (arkaPlaniIzle && _gozcu == null) {
      final gozcu = _ArkaPlanGozcusu(() {
        if (_zamanlayici != null) unawaited(simdiYaz());
      });
      _gozcu = gozcu;
      WidgetsBinding.instance.addObserver(gozcu);
    }
  }

  /// Aynı anda tek eşitleme çalışır; sürerken gelen istek bittiğinde yeni bir yazma planlar.
  Future<void> _belgeyleEsitle() {
    final suren = _esitlemeIsi;
    if (suren != null) {
      _tekrarGerek = true;
      return suren;
    }
    final Future<void> yeni = _esitlemeAdimlari().whenComplete(() {
      _esitlemeIsi = null;
      if (_tekrarGerek) {
        _tekrarGerek = false;
        _yazmayiPlanla();
      }
    });
    _esitlemeIsi = yeni;
    return yeni;
  }

  /// Eğitmen belgesini giriş yapan herkes okur: bu hesabın özeti artık yazılmaz, bekleyen yazma
  /// iptal edilir ve belgede eskiden kalan alan ([alanVar]) silinir. Silme, daha önce gönderilmiş
  /// bir yazmanın ardından sıraya girer (Firestore yazmaları gönderiliş sırasıyla uygular).
  Future<void> _egitmenOlarakKapat(String uid, {required bool alanVar}) async {
    _yazmaYok = true;
    _esitlendi = true;
    _zamanlayici?.cancel();
    _zamanlayici = null;
    if (!alanVar || _guvenliUid() != uid || _kimlik != uid) return;
    _sonYazilan = null;
    try {
      await _belgeYaz(null);
    } catch (e) {
      debugPrint('Eğitmen belgesindeki ilerleme alanı silinemedi: $e');
    }
  }

  Future<void> _esitlemeAdimlari() async {
    String? gonderilen;
    String? uid;
    try {
      await _sirala(_hazirla);
      uid = _guvenliUid();
      if (uid == null || _yazmaYok) return;

      if (!_esitlendi) {
        final belge = await _belgeOku();
        if (_guvenliUid() != uid || _kimlik != uid) return;
        // Profil belgesi henüz yok: yazılacak yer yok, sonraki denemede yeniden bakılır.
        if (belge == null) return;
        if (belge.rol == rolEgitmen || _egitmenBildirildi) {
          await _egitmenOlarakKapat(uid, alanVar: belge.alanVar);
          return;
        }
        await _sirala(() async {
          if (_kimlik != uid) return;
          final birlesik = birlestir(_ozet.value, belge.ilerleme);
          if (jsonEncode(birlesik.haritaya()) != jsonEncode(_ozet.value.haritaya())) await _yereleYaz(birlesik);
          _sonYazilan = belge.alanVar ? jsonEncode(belge.ilerleme.haritaya()) : null;
          _esitlendi = true;
        });
        if (!_esitlendi) return;
      }

      // Buradan yazmaya kadar bekleme (await) yok: denetlenen hesap ile yazılan hesap aynıdır.
      if (_guvenliUid() != uid || _kimlik != uid || _yazmaYok) return;
      if (_egitmenBildirildi) {
        // Rol, belge okunduktan sonra bildirildi.
        await _egitmenOlarakKapat(uid, alanVar: _sonYazilan != null);
        return;
      }
      final ozet = _ozet.value;
      if (ozet.bosMu) return;
      final harita = ozet.haritaya();
      final metin = jsonEncode(harita);
      if (metin == _sonYazilan) return;
      _sonYazilan = metin;
      gonderilen = metin;
      await _belgeYaz(harita);
    } on TimeoutException {
      // İnternet yokken Firestore yazmayı kendi kuyruğunda tutar ve bağlanınca gönderir;
      // aynı özet bu oturumda yeniden gönderilmez.
      debugPrint('İlerleme belgesine ulaşılamadı; gönderilen yazma varsa bağlantı gelince gider.');
    } catch (e) {
      debugPrint('İlerleme belgeye yazılamadı: $e');
      // Yazma reddedildiyse sonraki denemede yeniden gönderilsin.
      if (gonderilen != null && _kimlik == uid && _sonYazilan == gonderilen) _sonYazilan = null;
    }
  }
}

/// Uygulama arka plana geçince [arkaPlanda]'yı çağırır.
class _ArkaPlanGozcusu with WidgetsBindingObserver {
  _ArkaPlanGozcusu(this.arkaPlanda);

  final VoidCallback arkaPlanda;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) arkaPlanda();
  }
}
