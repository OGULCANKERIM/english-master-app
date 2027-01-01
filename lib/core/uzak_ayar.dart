import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

// ==========================================
// UZAKTAN YÖNETİM (FIREBASE REMOTE CONFIG)
// ==========================================
// Sahibi bu değerleri Firebase konsolundan değiştirir; yeni APK gerekmez.
// Remote Config'e ASLA anahtar ya da parola konmaz: depo herkese açık olduğu için
// oradaki her değeri uygulamayı kuran herkes okuyabilir.

/// Remote Config alan adları.
const String uzakAlanGuncelSurum = 'current_version';
const String uzakAlanClaudeModel = 'claude_model';
const String uzakAlanAiAcik = 'ai_acik';
const String uzakAlanDuyuru = 'duyuru';
const String uzakAlanIcerikAdresi = 'icerik_adresi';

/// Konsolda hiçbir değer yokken (ya da internet yokken) geçerli olan varsayılanlar.
const Map<String, Object> uzakAyarVarsayilanlari = {
  uzakAlanGuncelSurum: '',
  uzakAlanClaudeModel: '',
  uzakAlanAiAcik: true,
  uzakAlanDuyuru: '',
  uzakAlanIcerikAdresi: '',
};

/// Değerler sunucudan en sık bu aralıkla çekilir (Remote Config'in minimumFetchInterval'ı).
/// Konsolda yapılan değişiklik çoğunlukla bu süre dolduktan sonraki ilk açılışta, uygulama öne
/// gelince ya da ilk yapay zekâ isteğinde telefona iner. En kötü durumda yaklaşık iki katı (30 dakika) sürer:
/// Remote Config'in sayacı telefonda kalıcıdır; uygulama son gerçek çekimden kısa süre sonra
/// yeniden açılırsa sunucuya gidilmez, ama buradaki sayaç yeniden açılıştan başlar.
const Duration uzakAyarTazelemeAraligi = Duration(minutes: 15);

/// Ana menüdeki duyuru en çok bu kadar karakter olur; uzunu kırpılır.
const int duyuruEnCokKarakter = 200;

/// Remote Config'ten okunan değerlerin doğrulanmış hâli.
@immutable
class UzakAyarlar {
  const UzakAyarlar({
    this.guncelSurum = '',
    this.claudeModel = '',
    this.aiAcik = true,
    this.duyuru = '',
    this.icerikAdresi = '',
  });

  /// Ham metinlerden kurar. Bozuk ya da beklenmeyen değer varsayılana düşer; hiçbir değer
  /// uygulamayı kullanılmaz hâle getirmez.
  factory UzakAyarlar.hamdan(Map<String, String> ham) {
    final String model = (ham[uzakAlanClaudeModel] ?? '').trim();
    final String adres = (ham[uzakAlanIcerikAdresi] ?? '').trim();
    final Uri? uri = Uri.tryParse(adres);
    return UzakAyarlar(
      guncelSurum: (ham[uzakAlanGuncelSurum] ?? '').trim(),
      // Model adı dışında bir şey yazıldıysa (boşluk, tırnak, cümle) yok sayılır.
      claudeModel: RegExp(r'^[A-Za-z0-9._:@-]{1,100}$').hasMatch(model)
          ? model
          : '',
      aiAcik: !_kapaliDegerler.contains(
        (ham[uzakAlanAiAcik] ?? '').trim().toLowerCase(),
      ),
      duyuru: duyuruyuKirp(ham[uzakAlanDuyuru] ?? ''),
      // Yalnızca https adresi kabul edilir.
      icerikAdresi:
          (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty)
          ? adres
          : '',
    );
  }

  // Yalnızca açıkça "kapalı" yazılırsa kapanır; boş ya da tanınmayan değer açık sayılır.
  static const Set<String> _kapaliDegerler = {
    'false',
    '0',
    'hayir',
    'hayır',
    'kapali',
    'kapalı',
    'off',
  };

  /// Yayımlanan son sürüm (güncelleme penceresi bunu kullanır).
  final String guncelSurum;

  /// Boş değilse yapay zekâ istekleri bu modelle gider; boşsa derlemedeki model kullanılır.
  final String claudeModel;

  /// false ise yapay zekâya hiç istek atılmaz.
  final bool aiAcik;

  /// Boş değilse ana menüde şerit olarak gösterilir.
  final String duyuru;

  /// Değiştikçe [UzakAyar.icerikAdresiDinleyici]'ye verilir; boş değer varsayılan adres demektir.
  final String icerikAdresi;

  @override
  bool operator ==(Object other) =>
      other is UzakAyarlar &&
      other.guncelSurum == guncelSurum &&
      other.claudeModel == claudeModel &&
      other.aiAcik == aiAcik &&
      other.duyuru == duyuru &&
      other.icerikAdresi == icerikAdresi;

  @override
  int get hashCode =>
      Object.hash(guncelSurum, claudeModel, aiAcik, duyuru, icerikAdresi);
}

/// Duyuruyu tek satıra indirir ve [duyuruEnCokKarakter] karakterde keser.
String duyuruyuKirp(String ham) {
  final String tek = ham.replaceAll(RegExp(r'\s+'), ' ').trim();
  final List<int> harfler = tek.runes.toList();
  if (harfler.length <= duyuruEnCokKarakter) return tek;
  return '${String.fromCharCodes(harfler.take(duyuruEnCokKarakter - 1)).trimRight()}…';
}

/// Değerlerin okunduğu kaynak. Uygulamada Firebase'dir; testte sahtesi verilir.
abstract class UzakAyarOkuyucu {
  /// Ağa gitmeden, telefonda saklı son değerler. Kaynak hazır değilse null.
  Future<Map<String, String>?> sakliDegerler();

  /// Sunucudan çeker ve etkinleştirir. Kaynak hazır değilse null; çekilemezse hata atar.
  Future<Map<String, String>?> cek();
}

/// Firebase Remote Config okuyucusu. Firebase başlatılmamışsa (web önizlemesi, test) null döner.
class FirebaseUzakAyarOkuyucu implements UzakAyarOkuyucu {
  bool _kuruldu = false;

  Future<FirebaseRemoteConfig?> _kur() async {
    if (Firebase.apps.isEmpty) return null;
    final FirebaseRemoteConfig uzak = FirebaseRemoteConfig.instance;
    if (!_kuruldu) {
      await uzak.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: uzakAyarTazelemeAraligi,
        ),
      );
      await uzak.setDefaults(uzakAyarVarsayilanlari);
      _kuruldu = true;
    }
    return uzak;
  }

  Map<String, String> _oku(FirebaseRemoteConfig uzak) => {
    for (final String alan in uzakAyarVarsayilanlari.keys)
      alan: uzak.getString(alan),
  };

  @override
  Future<Map<String, String>?> sakliDegerler() async {
    final uzak = await _kur();
    return uzak == null ? null : _oku(uzak);
  }

  @override
  Future<Map<String, String>?> cek() async {
    final uzak = await _kur();
    if (uzak == null) return null;
    await uzak.fetchAndActivate();
    return _oku(uzak);
  }
}

/// Uzaktan yönetilen değerlerin tek okuma noktası. Hiçbir çağrısı hata atmaz: Firebase hazır
/// değilse ya da internet yoksa varsayılanlarla (ya da telefonda saklı son değerlerle) sürer.
class UzakAyar {
  UzakAyar._();

  /// Değerlerin okunduğu kaynak; testte sahtesiyle değiştirilir.
  static UzakAyarOkuyucu okuyucu = FirebaseUzakAyarOkuyucu();

  /// Saat; testte sahtesiyle değiştirilir.
  static DateTime Function() saat = DateTime.now;

  /// Geçerli değerler. Değişince dinleyenlere haber verilir (ör. ana menüdeki duyuru).
  static final ValueNotifier<UzakAyarlar> degisim = ValueNotifier<UzakAyarlar>(
    const UzakAyarlar(),
  );

  static UzakAyarlar get deger => degisim.value;

  static Future<bool>? _suren;
  static DateTime? _sonBasari;
  static bool _sakliOkundu = false;
  static String? _sonVerilenAdres;
  static void Function(String adres)? _icerikDinleyici;

  /// `icerik_adresi` bu kancaya telefonda saklı değer okunur okunmaz, sonra da her çekimde
  /// yalnızca değiştiyse verilir. Dolu bir adres verildikten sonra değer boşaltılırsa boş metin
  /// de verilir (varsayılan adrese dönüş); hiç dolu adres verilmediyse boş değer için çağrılmaz.
  /// Kanca yüklemeden sonra atanırsa eldeki adres atandığı anda verilir.
  static void Function(String adres)? get icerikAdresiDinleyici =>
      _icerikDinleyici;
  static set icerikAdresiDinleyici(void Function(String adres)? dinleyici) {
    // Yeni kanca öncekine verileni görmedi; eldeki adres ona baştan verilir.
    if (!identical(dinleyici, _icerikDinleyici)) _sonVerilenAdres = null;
    _icerikDinleyici = dinleyici;
    _icerikAdresiniVer();
  }

  /// Değerleri yükler: önce telefonda saklı son değerler, sonra sunucudaki güncel değerler.
  /// Sunucudan çekilebildiyse true döner. Son başarılı çekimin üstünden
  /// [uzakAyarTazelemeAraligi] geçmediyse ağa gitmez. Aynı anda gelen çağrılar tek isteği paylaşır.
  static Future<bool> yukle() {
    final Future<bool>? suren = _suren;
    if (suren != null) return suren;
    final DateTime? son = _sonBasari;
    final bool taze = son != null && saat().difference(son).abs() < uzakAyarTazelemeAraligi;
    if (taze) return Future<bool>.value(true);
    final Future<bool> istek = _yukle().whenComplete(() => _suren = null);
    _suren = istek;
    return istek;
  }

  static Future<bool> _yukle() async {
    final UzakAyarOkuyucu kaynak = okuyucu;
    bool basarili = false;
    try {
      if (!_sakliOkundu) {
        final Map<String, String>? sakli = await kaynak.sakliDegerler();
        if (sakli != null) {
          _sakliOkundu = true;
          degisim.value = UzakAyarlar.hamdan(sakli);
          // Çekim yavaş sürerken açılan içerik ekranı da saklı adresi kullansın.
          _icerikAdresiniVer();
        }
      }
      final Map<String, String>? guncel = await kaynak.cek();
      if (guncel != null) {
        degisim.value = UzakAyarlar.hamdan(guncel);
        _sonBasari = saat();
        basarili = true;
      }
    } catch (e) {
      // İnternet yok ya da Remote Config yanıt vermedi: eldeki değerlerle sürer.
      if (kDebugMode) debugPrint("Uzak ayar okunamadı: $e");
    }
    _icerikAdresiniVer();
    return basarili;
  }

  static void _icerikAdresiniVer() {
    final dinleyici = _icerikDinleyici;
    final String adres = deger.icerikAdresi;
    if (dinleyici == null || adres == _sonVerilenAdres) return;
    // Hiç dolu adres verilmediyse boş değer zaten geçerli olan varsayılandır.
    if (_sonVerilenAdres == null && adres.isEmpty) return;
    _sonVerilenAdres = adres;
    try {
      dinleyici(adres);
    } catch (e) {
      if (kDebugMode) debugPrint("İçerik adresi işlenemedi: $e");
    }
  }

  /// Testler arasında durumu sıfırlar.
  @visibleForTesting
  static void sifirla() {
    okuyucu = FirebaseUzakAyarOkuyucu();
    saat = DateTime.now;
    degisim.value = const UzakAyarlar();
    _suren = null;
    _sonBasari = null;
    _sakliOkundu = false;
    _sonVerilenAdres = null;
    _icerikDinleyici = null;
  }
}
