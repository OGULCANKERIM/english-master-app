import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/widgets.dart' show StringCharacters;

import '../core/ilerleme.dart';
import '../core/seviye.dart';

/// Eğitmenin müsait gün olarak işaretleyebileceği günler.
const List<String> haftaGunleri = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// Seçilen günleri [haftaGunleri] sırasına dizer; tanınmayan ve yinelenen günler atılır.
List<String> musaitGunleriSirala(List<String> secilen) => [
      for (final gun in haftaGunleri)
        if (secilen.contains(gun)) gun,
    ];

const String rolOgrenci = 'ogrenci';
const String rolEgitmen = 'egitmen';

/// `users/{uid}` belgesinde ilerleme özetinin durduğu tek harita alanı.
const String ilerlemeAlani = 'ilerleme';

/// Kayıt formundan gelen seviye listedeyse kendisi, değilse [varsayilanSeviye].
@visibleForTesting
String kayitSeviyesi(String seviye) => seviyeler.contains(seviye) ? seviye : varsayilanSeviye;

/// Yeni `users/{uid}` belgesine yazılan alanlar. `olusturma` damgasını belgeyi yazan yer ekler.
@visibleForTesting
Map<String, Object?> yeniProfilVerisi({required String ad, required String seviye}) => <String, Object?>{
      'ad': ad,
      'rol': rolOgrenci,
      'seviye': seviye,
      'hedef': '',
      'tanitim': '',
      'uzmanliklar': <String>[],
      'diller': '',
      'musaitGunler': <String>[],
    };

/// Kullanıcıya gösterilecek Türkçe mesajı taşıyan hata.
class HesapHatasi implements Exception {
  const HesapHatasi(this.mesaj);
  final String mesaj;

  @override
  String toString() => mesaj;
}

/// Firestore'daki `users/{uid}` belgesi.
class Kullanici {
  const Kullanici({
    required this.uid,
    required this.ad,
    required this.rol,
    required this.seviye,
    required this.hedef,
    required this.egitmenId,
    required this.tanitim,
    required this.uzmanliklar,
    required this.diller,
    required this.musaitGunler,
    this.ilerleme = Ilerleme.bos,
  });

  factory Kullanici.belgeden(String uid, Map<String, dynamic> veri) {
    final egitmenId = _metin(veri['egitmenId']);
    return Kullanici(
      uid: uid,
      ad: _metin(veri['ad']),
      rol: veri['rol'] == rolEgitmen ? rolEgitmen : rolOgrenci,
      seviye: seviyeler.contains(veri['seviye']) ? veri['seviye'] as String : seviyeler.first,
      hedef: _metin(veri['hedef']),
      egitmenId: egitmenId.isEmpty ? null : egitmenId,
      tanitim: _metin(veri['tanitim']),
      uzmanliklar: _liste(veri['uzmanliklar']),
      diller: _metin(veri['diller']),
      musaitGunler: _liste(veri['musaitGunler']),
      ilerleme: Ilerleme.haritadan(veri[ilerlemeAlani]),
    );
  }

  final String uid;
  final String ad;
  final String rol;
  final String seviye;
  final String hedef;
  final String? egitmenId;
  final String tanitim;
  final List<String> uzmanliklar;
  final String diller;
  final List<String> musaitGunler;

  /// Öğrencinin ilerleme özeti (`ilerleme` alanı); alan yoksa ya da bozuksa boş özet.
  /// Eğitmen belgesinde bu alan tutulmaz (eğitmen belgesini giriş yapan herkes okur).
  final Ilerleme ilerleme;

  bool get egitmenMi => rol == rolEgitmen;

  /// Ad boşsa gösterilecek yedek metinle birlikte ad.
  String get gorunenAd => ad.isEmpty ? 'İsimsiz' : ad;

  /// Avatar yerine gösterilen baş harf. Emoji gibi birden çok kod biriminden oluşan ilk
  /// karakter bölünmeden alınır; yarım karakter metin çizimini bozar.
  String get basHarf => ad.isEmpty ? '?' : ad.characters.first.toUpperCase();

  static String _metin(Object? deger) => deger is String ? deger.trim() : '';

  static List<String> _liste(Object? deger) {
    if (deger is! List) return const [];
    return [
      for (final oge in deger)
        if (oge is String && oge.trim().isNotEmpty) oge.trim(),
    ];
  }
}

/// Firebase Auth + Firestore işlemleri. Firebase başlatılamadıysa (ör. web)
/// [hazir] false döner; ekranlar bu durumda "bu platformda yok" gösterir.
class HesapServisi {
  HesapServisi._();

  static const Duration _yazmaSuresi = Duration(seconds: 15);

  static String? _bekleyenAd;
  static String? _bekleyenSeviye;
  static Future<void>? _garantiIsi;
  static String? _garantiUid;

  static bool get hazir => Firebase.apps.isNotEmpty;

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static CollectionReference<Map<String, dynamic>> get _users =>
      FirebaseFirestore.instance.collection('users');

  static String? get uid => hazir ? _auth.currentUser?.uid : null;

  static String? get eposta => hazir ? _auth.currentUser?.email : null;

  static void _hazirOlmali() {
    if (!hazir) {
      throw const HesapHatasi('Hesap özellikleri bu platformda kullanılamıyor.');
    }
  }

  static String _gerekliUid() {
    _hazirOlmali();
    final id = _auth.currentUser?.uid;
    if (id == null) throw const HesapHatasi('Önce giriş yapmalısın.');
    return id;
  }

  // ---------------------------------------------------------------- Oturum

  /// Giriş yapan kullanıcının uid'sini, çıkışta null yayınlar.
  static Stream<String?> oturumuIzle() {
    if (!hazir) return Stream<String?>.value(null);
    return _auth.authStateChanges().map((kullanici) => kullanici?.uid);
  }

  /// Hesabı açar ve profil belgesini [ad] ile [seviye] yazarak oluşturur.
  static Future<void> kayitOl({
    required String ad,
    required String eposta,
    required String sifre,
    required String seviye,
  }) async {
    _hazirOlmali();
    UserCredential? sonuc;
    await kayitAdimlari(
      ad: ad,
      seviye: seviye,
      hesapAc: () async {
        sonuc = await _auth.createUserWithEmailAndPassword(email: eposta.trim(), password: sifre);
      },
      gorunenAdiYaz: (temizAd) async {
        await sonuc?.user?.updateDisplayName(temizAd);
      },
      profilYaz: profiliGarantile,
    );
  }

  /// [kayitOl]'un sırası. Firebase'e dokunan üç adım dışarıdan verilir; böylece seçilen
  /// seviyenin telefona ve profile gidişi Firebase olmadan sınanabilir.
  @visibleForTesting
  static Future<void> kayitAdimlari({
    required String ad,
    required String seviye,
    required Future<void> Function() hesapAc,
    required Future<void> Function(String temizAd) gorunenAdiYaz,
    required Future<void> Function() profilYaz,
  }) async {
    final temizAd = ad.trim();
    final secilenSeviye = kayitSeviyesi(seviye);
    _bekleyenAd = temizAd;
    _bekleyenSeviye = secilenSeviye;
    try {
      await hesapAc();
    } catch (_) {
      _bekleyenAd = null;
      _bekleyenSeviye = null;
      rethrow;
    }
    // Profil belgesi şimdi yazılamayıp sonra oluşturulursa da aynı seviye kullanılsın;
    // modüller çıkış yapıldığında da bu seviyeyle açılsın.
    await yerelSeviyeyiKaydet(secilenSeviye);
    try {
      await gorunenAdiYaz(temizAd);
    } catch (_) {
      // Görünen ad yalnızca yedek; asıl ad Firestore belgesinde durur.
    }
    try {
      await profilYaz();
    } catch (_) {
      // Veritabanı henüz açılmamış olabilir. Hesap oluştu; profil belgesi
      // kullanıcı hesap ekranlarına girdiğinde yeniden denenir.
    }
  }

  static Future<void> girisYap({required String eposta, required String sifre}) async {
    _hazirOlmali();
    await _auth.signInWithEmailAndPassword(email: eposta.trim(), password: sifre);
  }

  static Future<void> sifreSifirla(String eposta) async {
    _hazirOlmali();
    await _auth.sendPasswordResetEmail(email: eposta.trim());
  }

  /// Şifreyi değiştirir. Firebase yakın zamanda giriş ister; bu yüzden önce
  /// eski şifreyle kimlik doğrulanır.
  static Future<void> sifreDegistir({required String eskiSifre, required String yeniSifre}) async {
    _hazirOlmali();
    final kullanici = _auth.currentUser;
    final eposta = kullanici?.email;
    if (kullanici == null || eposta == null) throw const HesapHatasi('Önce giriş yapmalısın.');
    if (yeniSifre.length < 6) throw const HesapHatasi('Yeni şifre en az 6 karakter olmalı.');
    await kullanici.reauthenticateWithCredential(EmailAuthProvider.credential(email: eposta, password: eskiSifre));
    await kullanici.updatePassword(yeniSifre);
  }

  static Future<void> cikisYap() async {
    _hazirOlmali();
    _bekleyenAd = null;
    _bekleyenSeviye = null;
    await _auth.signOut();
  }

  // ---------------------------------------------------------------- Kendi profilim

  /// `users/{uid}` belgesi yoksa öğrenci rolüyle oluşturur. Var olan belgeye
  /// dokunmaz. Aynı anda birden çok çağrı tek işleme bağlanır.
  static Future<void> profiliGarantile() {
    final id = _gerekliUid();
    final suren = _garantiIsi;
    if (suren != null && _garantiUid == id) return suren;
    _garantiUid = id;
    final Future<void> yeni = _profilOlustur(id).whenComplete(() => _garantiIsi = null);
    _garantiIsi = yeni;
    return yeni;
  }

  /// Yeni profil belgesine yazılacak alanlar. Ad: kayıt formundaki, yoksa [gorunenAd].
  /// Seviye: kayıt formunda seçilen; belge sonradan oluşturuluyorsa telefondaki kayıt, o da yoksa A2.
  @visibleForTesting
  static Future<Map<String, Object?>> olusturulacakProfil({String? gorunenAd}) async {
    final ad = _bekleyenAd ?? gorunenAd?.trim() ?? '';
    final seviye = _bekleyenSeviye ?? await yerelSeviye();
    return yeniProfilVerisi(ad: ad, seviye: seviye);
  }

  static Future<void> _profilOlustur(String id) async {
    final belge = _users.doc(id);
    final veri = await olusturulacakProfil(gorunenAd: _auth.currentUser?.displayName);
    // Transaction çevrimdışıyken çalışmaz; böylece önbellekteki "belge yok"
    // bilgisine güvenip var olan bir profilin üzerine yazılmaz.
    return FirebaseFirestore.instance.runTransaction<void>((islem) async {
      final mevcut = await islem.get(belge);
      if (mevcut.exists) return;
      islem.set(belge, <String, Object?>{...veri, 'olusturma': FieldValue.serverTimestamp()});
    }).timeout(_yazmaSuresi);
  }

  /// Girişli kullanıcının profili; belge henüz yoksa null yayınlar.
  static Stream<Kullanici?> profilimiIzle() {
    final id = _gerekliUid();
    return _users.doc(id).snapshots().map(_belgeyiCevir);
  }

  static Future<void> ogrenciProfiliniGuncelle({
    required String ad,
    required String seviye,
    required String hedef,
  }) {
    return _guncelle(<String, Object?>{
      'ad': ad.trim(),
      'seviye': seviyeler.contains(seviye) ? seviye : seviyeler.first,
      'hedef': hedef.trim(),
    });
  }

  static Future<void> egitmenProfiliniGuncelle({
    required String ad,
    required String tanitim,
    required List<String> uzmanliklar,
    required String diller,
    required List<String> musaitGunler,
  }) {
    return _guncelle(<String, Object?>{
      'ad': ad.trim(),
      'tanitim': tanitim.trim(),
      'uzmanliklar': uzmanliklar,
      'diller': diller.trim(),
      'musaitGunler': musaitGunleriSirala(musaitGunler),
    });
  }

  static Future<void> egitmenSec(String egitmenId) {
    return _guncelle(<String, Object?>{'egitmenId': egitmenId});
  }

  static Future<void> egitmeniBirak() {
    return _guncelle(<String, Object?>{'egitmenId': FieldValue.delete()});
  }

  /// Kendi belgesini günceller. `rol` (ve `olusturma`) hiçbir koşulda gönderilmez;
  /// rol yalnızca Firebase konsolundan değişir.
  static Future<void> _guncelle(Map<String, Object?> veri) async {
    final id = _gerekliUid();
    final temiz = Map<String, Object?>.of(veri)
      ..remove('rol')
      ..remove('olusturma');
    await _users.doc(id).update(temiz).timeout(_yazmaSuresi);
    final ad = temiz['ad'];
    if (ad is String && ad.isNotEmpty) {
      try {
        await _auth.currentUser?.updateDisplayName(ad);
      } catch (_) {
        // Görünen ad yalnızca yedek; asıl ad Firestore belgesinde durur.
      }
    }
  }

  // ---------------------------------------------------------------- İlerleme özeti

  /// Girişli kullanıcının kendi belgesini bir kez okur: rol, ilerleme özeti ve belgede
  /// `ilerleme` alanının bulunup bulunmadığı. Belge henüz yoksa null döner.
  /// Kural: kullanıcı kendi `users/{uid}` belgesini okuyabilir.
  static Future<({String rol, Ilerleme ilerleme, bool alanVar})?> ilerlemeBelgesiniOku() async {
    final id = _gerekliUid();
    final belge = await _users.doc(id).get().timeout(_yazmaSuresi);
    final veri = belge.data();
    if (veri == null) return null;
    return (
      rol: veri['rol'] == rolEgitmen ? rolEgitmen : rolOgrenci,
      ilerleme: Ilerleme.haritadan(veri[ilerlemeAlani]),
      alanVar: veri.containsKey(ilerlemeAlani),
    );
  }

  /// Kendi belgesindeki `ilerleme` alanını [ilerleme] ile değiştirir; null verilirse alanı siler.
  /// Başka hiçbir alana dokunmaz (`update`); belge yoksa oluşturmaz, hata verir.
  /// Kimin belgesine yazılacağına (yalnızca öğrenci) [IlerlemeServisi] karar verir.
  static Future<void> ilerlemeyiYaz(Map<String, Object?>? ilerleme) {
    return _guncelle(<String, Object?>{ilerlemeAlani: ilerleme ?? FieldValue.delete()});
  }

  // ---------------------------------------------------------------- Diğer kullanıcılar

  /// Tüm eğitmenler, ada göre sıralı. Sorgu kurallarla eşleşir: `rol == egitmen`.
  static Stream<List<Kullanici>> egitmenleriIzle() {
    _gerekliUid();
    return _users.where('rol', isEqualTo: rolEgitmen).snapshots().map(_listeyiCevir);
  }

  /// Giriş yapan eğitmeni seçmiş öğrenciler. Sorgu kurallarla eşleşir:
  /// `egitmenId == kendi uid'si`.
  static Stream<List<Kullanici>> ogrencilerimiIzle() {
    final id = _gerekliUid();
    return _users.where('egitmenId', isEqualTo: id).snapshots().map(_listeyiCevir);
  }

  /// Tek bir kullanıcı (ör. seçili eğitmen); belge yoksa null yayınlar.
  static Stream<Kullanici?> kullaniciyiIzle(String kullaniciId) {
    _gerekliUid();
    return _users.doc(kullaniciId).snapshots().map(_belgeyiCevir);
  }

  static Kullanici? _belgeyiCevir(DocumentSnapshot<Map<String, dynamic>> belge) {
    final veri = belge.data();
    return veri == null ? null : Kullanici.belgeden(belge.id, veri);
  }

  static List<Kullanici> _listeyiCevir(QuerySnapshot<Map<String, dynamic>> sonuc) {
    final liste = [
      for (final belge in sonuc.docs) Kullanici.belgeden(belge.id, belge.data()),
    ];
    liste.sort((a, b) => a.ad.toLowerCase().compareTo(b.ad.toLowerCase()));
    return liste;
  }

  // ---------------------------------------------------------------- Hata mesajları

  /// Firebase hata kodlarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
  static String hataMesaji(Object hata) {
    if (hata is HesapHatasi) return hata.mesaj;
    if (hata is TimeoutException) {
      return 'Sunucuya ulaşılamadı. İnternet bağlantını kontrol edip tekrar dene.';
    }
    if (hata is FirebaseException) {
      switch (hata.code) {
        case 'invalid-email':
          return 'E-posta adresi geçerli değil.';
        case 'user-disabled':
          return 'Bu hesap devre dışı bırakılmış.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'E-posta veya şifre hatalı.';
        case 'email-already-in-use':
          return 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene.';
        case 'weak-password':
          return 'Şifre çok zayıf. En az 6 karakter kullan.';
        case 'operation-not-allowed':
          return 'E-posta ile giriş henüz açılmamış. Uygulama sahibine haber ver.';
        case 'too-many-requests':
          return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
        case 'network-request-failed':
        case 'unavailable':
        case 'deadline-exceeded':
          return 'İnternet bağlantısı yok gibi görünüyor. Bağlantını kontrol edip tekrar dene.';
        case 'requires-recent-login':
          return 'Bu işlem için yeniden giriş yapman gerekiyor.';
        case 'permission-denied':
          return 'Bu işlem için iznin yok.';
        case 'not-found':
          return 'Kayıt bulunamadı. Veritabanı henüz hazır olmayabilir.';
      }
    }
    return 'Bir şeyler ters gitti. Lütfen tekrar dene.';
  }
}
