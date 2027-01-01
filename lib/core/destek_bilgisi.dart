import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hesap/hesap_servisi.dart';
import 'ayarlar.dart';
import 'claude_servisi.dart';
import 'uzak_ayar.dart';

// ==========================================
// DESTEK BİLGİSİ VE HATA YAKALAMA
// ==========================================
// Geliştirici başında değilken bir şey bozulursa: çöken ekran anlaşılır bir mesaj gösterir,
// son hata telefona yazılır ve Ayarlar > Destek bilgisi bunu kopyalanabilir metne çevirir.
// Hiçbir şey dışarı gönderilmez; bilgiyi kullanıcı kendi eliyle iletir.

const String _sonHataOzetAnahtari = 'son_hata_ozeti';
const String _sonHataZamanAnahtari = 'son_hata_zamani';
const int _enUzunHataMesaji = 100;
const int _enUzunYapayZekaAyrintisi = 160;

/// Çöken ekranın yerinde gösterilen metin.
const String cokenEkranMesaji =
    'Bu bölüm açılamadı.\n\n'
    'Geri dönüp tekrar dene. Sorun sürerse Ayarlar (ana menüdeki dişli simgesi) > Destek bilgisi '
    'bölümündeki bilgiyi kopyalayıp eğitmenine ya da uygulamayı sana verene gönder.';

/// Yakalanan son hatanın kısa özeti ve ne zaman olduğu.
class SonHata {
  const SonHata({required this.ozet, required this.zaman});

  final String ozet;
  final String zaman;

  @override
  String toString() => '$zaman — $ozet';
}

SonHata? _sonHata;

/// Firebase açılışta başlatılamadıysa hatanın özeti; başlatıldıysa null. `main.dart` yazar.
String? firebaseBaslatmaHatasi;

final RegExp _adresDeseni = RegExp(r'[a-zA-Z][a-zA-Z0-9+.-]*://\S+');
final RegExp _epostaDeseni = RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+');
final RegExp _uzunDiziDeseni = RegExp(r'[A-Za-z0-9_\-]{24,}');
final RegExp _modelAdiDeseni = RegExp(r'^[A-Za-z0-9._:@-]{1,100}$');
const int _yerTutucuTabani = 0xE000;
final RegExp _yerTutucuDeseni = RegExp('[\uE000-\uF8FF]');

bool _anahtarTasimiyor(String metin) {
  for (final anahtar in const [claudeApiKey, pixabayApiKey]) {
    if (anahtar.isNotEmpty && metin.contains(anahtar)) return false;
  }
  return !metin.contains('sk-');
}
final RegExp _konumDeseni = RegExp(r'package:yeni_english/([\w/]+\.dart:\d+)');

/// Metindeki anahtarı, adresleri, e-postaları ve anahtara benzeyen uzun dizileri örter.
String gizliyiOrt(String metin) {
  var sonuc = metin;
  for (final anahtar in const [claudeApiKey, pixabayApiKey]) {
    if (anahtar.isNotEmpty) sonuc = sonuc.replaceAll(anahtar, '<anahtar>');
  }
  return sonuc
      .replaceAll(_adresDeseni, '<adres>')
      .replaceAll(_epostaDeseni, '<e-posta>')
      .replaceAll(_uzunDiziDeseni, '<gizli>');
}

/// Hatanın tek satırlık özeti: tür, örtülmüş kısa mesaj ve uygulama kodundaki ilk konum.
String hataOzeti(Object hata, [StackTrace? yigin]) {
  String mesaj;
  try {
    mesaj = hata.toString().split('\n').first.trim();
  } catch (_) {
    mesaj = '';
  }
  mesaj = gizliyiOrt(mesaj);
  if (mesaj.length > _enUzunHataMesaji) {
    mesaj = '${mesaj.substring(0, _enUzunHataMesaji)}…';
  }
  final tur = hata.runtimeType.toString();
  final konum = yigin == null
      ? null
      : _konumDeseni.firstMatch(yigin.toString())?.group(1);
  final govde = mesaj.isEmpty || mesaj == tur
      ? tur
      : mesaj.startsWith(tur)
      ? mesaj
      : '$tur: $mesaj';
  return konum == null ? govde : '$govde ($konum)';
}

String _ikiHane(int sayi) => sayi.toString().padLeft(2, '0');

String _zamanMetni(DateTime an) =>
    '${an.year}-${_ikiHane(an.month)}-${_ikiHane(an.day)} ${_ikiHane(an.hour)}:${_ikiHane(an.minute)}';

/// Hatayı bellekte tutar ve telefona yazar. Kendisi hiçbir koşulda hata fırlatmaz.
void hatayiKaydet(Object hata, [StackTrace? yigin, DateTime? an]) {
  try {
    final ozet = hataOzeti(hata, yigin);
    // Her karede yinelenen aynı hata telefona tekrar tekrar yazılmasın.
    if (_sonHata?.ozet == ozet) return;
    final kayit = SonHata(ozet: ozet, zaman: _zamanMetni(an ?? DateTime.now()));
    _sonHata = kayit;
    unawaited(_sonHatayiYaz(kayit));
  } catch (_) {
    // Hata kaydı uygulamayı asla düşürmemeli.
  }
}

Future<void> _sonHatayiYaz(SonHata kayit) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sonHataOzetAnahtari, kayit.ozet);
    await prefs.setString(_sonHataZamanAnahtari, kayit.zaman);
  } catch (_) {
    // Telefona yazılamadıysa kayıt bu oturum için bellekte kalır.
  }
}

/// Bu oturumda ya da önceki bir açılışta yakalanan son hata; yoksa null.
Future<SonHata?> sonHatayiOku() async {
  final bellekteki = _sonHata;
  if (bellekteki != null) return bellekteki;
  try {
    final prefs = await SharedPreferences.getInstance();
    final ozet = prefs.getString(_sonHataOzetAnahtari);
    if (ozet == null || ozet.isEmpty) return null;
    return SonHata(
      ozet: ozet,
      zaman: prefs.getString(_sonHataZamanAnahtari) ?? '',
    );
  } catch (_) {
    return null;
  }
}

/// Bellekteki hata kaydını siler (testler arasında temiz başlamak için).
@visibleForTesting
void sonHatayiUnut() => _sonHata = null;

/// Çöken ekranın yerine çizilen kutu. Tema ve yön bilgisi olmayan yerde de çizilebilir.
class CokenEkranKutusu extends StatelessWidget {
  const CokenEkranKutusu({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFF1B1B2F),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const Text(
            cokenEkranMesaji,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w400,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// Yakalanmamış hataları kaydeder ve yayın derlemesinde çöken ekranın yerine
/// [CokenEkranKutusu] koyar. Hata ayıklama derlemesinde Flutter'ın ayrıntılı kırmızı ekranı
/// ve konsol çıktısı olduğu gibi kalır.
void hataYakalamayiKur({bool yayin = kReleaseMode}) {
  final FlutterExceptionHandler? oncekiCizim = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails ayrinti) {
    hatayiKaydet(ayrinti.exception, ayrinti.stack);
    oncekiCizim?.call(ayrinti);
  };

  final oncekiPlatform = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (Object hata, StackTrace yigin) {
    hatayiKaydet(hata, yigin);
    // false: motor hatayı günlüğe (logcat) yazmayı sürdürür.
    return oncekiPlatform?.call(hata, yigin) ?? false;
  };

  if (yayin) {
    ErrorWidget.builder = (FlutterErrorDetails ayrinti) =>
        const CokenEkranKutusu();
  }
}

/// E-postanın yalnızca ilk harfini, alan adının ilk harfini ve uzantısını bırakır.
String epostaMaskele(String eposta) {
  final temiz = eposta.trim();
  final et = temiz.lastIndexOf('@');
  if (et <= 0 || et >= temiz.length - 1) return '***';
  final ad = temiz.substring(0, et);
  final alanAdi = temiz.substring(et + 1);
  final nokta = alanAdi.lastIndexOf('.');
  final uzanti = nokta > 0 ? alanAdi.substring(nokta) : '';
  return '${ad.characters.first}***@${alanAdi.characters.first}***$uzanti';
}

/// Destek bilgisindeki hesap satırı. [rol] okunamadıysa null verilir.
String hesapDurumu({
  required String? eposta,
  required String? rol,
  required bool girisVar,
}) {
  if (!girisVar) return 'giriş yok';
  final String rolMetni;
  if (rol == rolEgitmen) {
    rolMetni = 'eğitmen';
  } else if (rol == rolOgrenci) {
    rolMetni = 'öğrenci';
  } else {
    rolMetni = 'rol okunamadı';
  }
  final adres = (eposta == null || eposta.trim().isEmpty)
      ? 'e-posta yok'
      : epostaMaskele(eposta);
  return '$adres ($rolMetni)';
}

/// Destek bilgisindeki "Son yapay zekâ hatası" satırı: zaman ve örtülmüş, kısa teknik ayrıntı
/// (ör. "HTTP 400 - invalid_request_error - ..."). Sohbet metni ve anahtar taşımaz.
///
/// Derlemedeki ve uzak ayardaki model adı örtülmez: tarihli model adları 24 karakteri geçer ve
/// "model bulunamadı" hatasında asıl gereken bilgi odur. [bilinenModeller] yalnızca test içindir.
String yapayZekaHatasiSatiri(
  SonClaudeHatasi? hata, {
  Iterable<String>? bilinenModeller,
}) {
  if (hata == null) return 'yok';
  final List<String> modeller = [
    for (final model
        in bilinenModeller ?? [claudeModel, UzakAyar.deger.claudeModel])
      if (_modelAdiDeseni.hasMatch(model) && _anahtarTasimiyor(model)) model,
  ];
  // Model adı yalnızca tek başına bir sözcükse korunur; bir adresin, e-postanın ya da daha uzun
  // bir dizinin parçasıysa örtme kuralları olduğu gibi işler. Yer tutucu özel kullanım
  // alanından tek bir karakterdir; metinde zaten varsa önce silinir.
  String ayrinti = hata.ayrinti.replaceAll(_yerTutucuDeseni, ' ');
  for (var i = 0; i < modeller.length; i++) {
    ayrinti = ayrinti.replaceAll(
      RegExp(
        '(?<![\\w.@+\\-])${RegExp.escape(modeller[i])}(?![\\w@\\-]|\\.\\w)',
      ),
      String.fromCharCode(_yerTutucuTabani + i),
    );
  }
  ayrinti = gizliyiOrt(ayrinti);
  for (var i = 0; i < modeller.length; i++) {
    ayrinti = ayrinti.replaceAll(
      String.fromCharCode(_yerTutucuTabani + i),
      modeller[i],
    );
  }
  if (ayrinti.length > _enUzunYapayZekaAyrintisi) {
    ayrinti = '${ayrinti.substring(0, _enUzunYapayZekaAyrintisi)}…';
  }
  return '${_zamanMetni(hata.zaman)} — ${ayrinti.isEmpty ? 'ayrıntı yok' : ayrinti}';
}

/// Telefonun o an gördüğü uzak ayarların (Remote Config) özeti. Konsoldaki değer telefona
/// gecikmeyle indiği için ikisi farklı olabilir. Duyurunun metni ve içerik adresi yazılmaz.
String uzakAyarOzeti(UzakAyarlar ayar) => [
  'yapay zekâ ${ayar.aiAcik ? 'açık' : 'kapalı'}',
  'model: ${ayar.claudeModel.isEmpty ? 'derlemedeki' : ayar.claudeModel}',
  'içerik adresi: ${ayar.icerikAdresi.isEmpty ? 'varsayılan' : 'özel'}',
  'duyuru: ${ayar.duyuru.isEmpty ? 'yok' : 'var'}',
].join(' | ');

String _derlemeTuru() {
  if (kReleaseMode) return 'yayın';
  if (kProfileMode) return 'profil';
  return 'hata ayıklama';
}

String _telefonDili() {
  try {
    if (!kIsWeb) return Platform.localeName;
  } catch (_) {
    // Aşağıdaki yedeğe düş.
  }
  return PlatformDispatcher.instance.locale.toLanguageTag();
}

String _platform() {
  if (kIsWeb) return 'web';
  try {
    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  } catch (_) {
    return 'bilinmiyor';
  }
}

bool _firebaseHazir() {
  try {
    return Firebase.apps.isNotEmpty;
  } catch (_) {
    return false;
  }
}

Future<String> _hesapSatiri(Duration rolSuresi) async {
  try {
    if (HesapServisi.uid == null) {
      return hesapDurumu(eposta: null, rol: null, girisVar: false);
    }
    final eposta = HesapServisi.eposta;
    String? rol;
    try {
      rol = (await HesapServisi.profilimiIzle().first.timeout(rolSuresi))?.rol;
    } catch (_) {
      // İnternet yoksa ya da profil okunamıyorsa rol bilinmez; satır yine yazılır.
    }
    return hesapDurumu(eposta: eposta, rol: rol, girisVar: true);
  } catch (_) {
    return 'okunamadı';
  }
}

/// Ayarlar'daki "Destek bilgisi" bölümünün içeriği. Anahtar değeri, açık e-posta ya da
/// kullanıcı metni taşımaz.
class DestekBilgisi {
  const DestekBilgisi({
    required this.surum,
    required this.derlemeTuru,
    required this.hesap,
    required this.yapayZekaAnahtari,
    required this.firebase,
    required this.telefonDili,
    required this.platform,
    required this.sonHata,
    required this.sonYapayZekaHatasi,
    required this.uzakAyar,
  });

  final String surum;
  final String derlemeTuru;
  final String hesap;
  final String yapayZekaAnahtari;
  final String firebase;
  final String telefonDili;
  final String platform;
  final String sonHata;
  final String sonYapayZekaHatasi;
  final String uzakAyar;

  /// Telefonun o anki durumunu toplar. Firebase yokken ve girişsiz de çalışır.
  static Future<DestekBilgisi> topla({
    Duration rolSuresi = const Duration(seconds: 3),
  }) async {
    final baslatmaHatasi = firebaseBaslatmaHatasi;
    final String firebase;
    if (_firebaseHazir()) {
      firebase = 'başlatıldı';
    } else if (baslatmaHatasi == null) {
      firebase = 'başlatılamadı';
    } else {
      firebase = 'başlatılamadı ($baslatmaHatasi)';
    }
    final hata = await sonHatayiOku();
    return DestekBilgisi(
      surum: uygulamaSurumu,
      derlemeTuru: _derlemeTuru(),
      hesap: await _hesapSatiri(rolSuresi),
      yapayZekaAnahtari: claudeApiKey.isNotEmpty ? 'var' : 'yok',
      firebase: firebase,
      telefonDili: _telefonDili(),
      platform: _platform(),
      sonHata: hata?.toString() ?? 'yok',
      sonYapayZekaHatasi: yapayZekaHatasiSatiri(sonClaudeHatasi),
      uzakAyar: uzakAyarOzeti(UzakAyar.deger),
    );
  }

  /// Ekranda ve kopyalanan metinde aynı sırayla görünen satırlar.
  List<({String etiket, String deger})> get satirlar => [
    (etiket: 'Sürüm', deger: surum),
    (etiket: 'Derleme', deger: derlemeTuru),
    (etiket: 'Hesap', deger: hesap),
    (etiket: 'Yapay zekâ anahtarı', deger: yapayZekaAnahtari),
    (etiket: 'Firebase', deger: firebase),
    (etiket: 'Telefon dili', deger: telefonDili),
    (etiket: 'Platform', deger: platform),
    (etiket: 'Son hata', deger: sonHata),
    (etiket: 'Son yapay zekâ hatası', deger: sonYapayZekaHatasi),
    (etiket: 'Uzak ayar', deger: uzakAyar),
  ];

  /// Panoya konan düz metin.
  String get duzMetin => [
    'English Master destek bilgisi',
    for (final satir in satirlar) '${satir.etiket}: ${satir.deger}',
  ].join('\n');
}
