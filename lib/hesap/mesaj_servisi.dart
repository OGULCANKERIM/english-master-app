import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import 'hesap_servisi.dart';

const int mesajUzunlukSiniri = 1000;

/// Sohbet listesinde gösterilen son mesaj özetinin en fazla uzunluğu.
const int sonMesajOzetSiniri = 100;

/// Sohbet ekranının canlı dinlediği mesaj sayısı; daha eskisi sayfa sayfa okunur.
const int canliMesajSiniri = 100;

/// "Daha eski mesajlar" bir seferde bu kadar mesaj okur.
const int eskiMesajSayfasi = 50;

/// Gönderimin sunucu onayı için beklenen süre. Dolarsa mesaj telefonda sırada kalır.
const Duration gonderimBeklemeSuresi = Duration(seconds: 15);

/// [MesajServisi.gonder] ile aynı imza; testte Firebase'in yerine geçer.
typedef MesajGonderici = Future<void> Function({
  required String ogrenciId,
  required String egitmenId,
  required String metin,
});

/// Süreli gönderimin sonucu.
enum GonderimDurumu {
  /// Sunucu mesajı kabul etti.
  gonderildi,

  /// Süre doldu; mesaj telefonda sırada, bağlantı gelince kendiliğinden gider.
  /// Yeniden göndermek aynı mesajı iki kez yollar.
  sirada,
}

/// Sohbet belgesinin kimliği; `firestore.rules` aynı biçimi bekler.
String sohbetKimligi(String ogrenciId, String egitmenId) => '${ogrenciId}_$egitmenId';

/// Gönderilecek mesajı kırpar. Boşsa null döner (gönderilmez);
/// [mesajUzunlukSiniri] aşılırsa [HesapHatasi] atar.
String? mesajMetniniHazirla(String metin) {
  final temiz = metin.trim();
  if (temiz.isEmpty) return null;
  if (temiz.length > mesajUzunlukSiniri) {
    throw const HesapHatasi('Mesaj en fazla $mesajUzunlukSiniri karakter olabilir.');
  }
  return temiz;
}

/// Sohbet belgesine yazılan `sonMesaj` değeri: mesajın ilk [sonMesajOzetSiniri] karakteri.
/// Ekranda görünen karakterler sayılır; emoji ortasından kesilmez.
String sonMesajOzeti(String temiz) => temiz.characters.take(sonMesajOzetSiniri).toString();

/// `sohbetler/{ogrenciId}_{egitmenId}` belgesi.
class Sohbet {
  const Sohbet({
    required this.ogrenciId,
    required this.egitmenId,
    required this.sonMesaj,
    required this.okunmamisOgrenci,
    required this.okunmamisEgitmen,
    this.sonGonderen = '',
    this.sonZaman,
    this.onbellekten = false,
  });

  factory Sohbet.belgeden(Map<String, dynamic> veri, {bool onbellekten = false}) {
    return Sohbet(
      ogrenciId: veri['ogrenciId'] is String ? veri['ogrenciId'] as String : '',
      egitmenId: veri['egitmenId'] is String ? veri['egitmenId'] as String : '',
      sonMesaj: veri['sonMesaj'] is String ? veri['sonMesaj'] as String : '',
      okunmamisOgrenci: _sayi(veri['okunmamisOgrenci']),
      okunmamisEgitmen: _sayi(veri['okunmamisEgitmen']),
      sonGonderen: veri['sonGonderen'] is String ? veri['sonGonderen'] as String : '',
      sonZaman: veri['sonZaman'] is Timestamp ? (veri['sonZaman'] as Timestamp).toDate() : null,
      onbellekten: onbellekten,
    );
  }

  final String ogrenciId;
  final String egitmenId;
  final String sonMesaj;
  final int okunmamisOgrenci;
  final int okunmamisEgitmen;

  /// Son mesajı yazanın uid'si; bilinmiyorsa boş.
  final String sonGonderen;

  /// Son mesajın sunucu zamanı; henüz sunucuya ulaşmadıysa null.
  final DateTime? sonZaman;

  /// Görüntü sunucudan değil telefonun önbelleğinden geldiyse true (bağlantı yokken).
  /// Bu durumda sayaçlar bayat olabilir; okundu işareti yazılmaz.
  final bool onbellekten;

  /// [uid] için okunmamış mesaj sayısı.
  int okunmamis(String? uid) {
    if (uid == ogrenciId) return okunmamisOgrenci;
    if (uid == egitmenId) return okunmamisEgitmen;
    return 0;
  }

  /// [uid]'nin karşısındaki tarafın henüz okumadığı mesaj sayısı; [uid] taraf değilse null.
  int? karsiOkunmamis(String? uid) {
    if (uid == ogrenciId) return okunmamisEgitmen;
    if (uid == egitmenId) return okunmamisOgrenci;
    return null;
  }

  static int _sayi(Object? deger) => deger is num && deger > 0 ? deger.toInt() : 0;
}

class Mesaj {
  const Mesaj({
    required this.id,
    required this.gonderen,
    required this.metin,
    required this.zaman,
    required this.bekliyor,
  });

  final String id;
  final String gonderen;
  final String metin;
  final DateTime? zaman;

  /// Henüz sunucuya ulaşmadı (ör. çevrimdışı gönderildi).
  final bool bekliyor;
}

/// Öğrenci ile seçtiği eğitmen arasındaki birebir mesajlaşma.
class MesajServisi {
  MesajServisi._();

  static CollectionReference<Map<String, dynamic>> get _sohbetler =>
      FirebaseFirestore.instance.collection('sohbetler');

  static DocumentReference<Map<String, dynamic>> _sohbet(String ogrenciId, String egitmenId) =>
      _sohbetler.doc(sohbetKimligi(ogrenciId, egitmenId));

  static String _gerekliUid() {
    final id = HesapServisi.uid;
    if (id == null) throw const HesapHatasi('Önce giriş yapmalısın.');
    return id;
  }

  /// Tek sohbet; henüz mesaj yazılmadıysa null yayınlar.
  static Stream<Sohbet?> sohbetiIzle(String ogrenciId, String egitmenId) {
    _gerekliUid();
    // Metadata değişimleri de dinlenir: bağlantı gelince önbellek görüntüsünün yerini sunucununki alır.
    return _sohbet(ogrenciId, egitmenId).snapshots(includeMetadataChanges: true).map((belge) {
      final veri = belge.data();
      return veri == null ? null : Sohbet.belgeden(veri, onbellekten: belge.metadata.isFromCache);
    });
  }

  /// Giriş yapan eğitmenin tüm sohbetleri. Kurallarla eşleşir: `egitmenId == uid`.
  static Stream<List<Sohbet>> egitmenSohbetleriniIzle() {
    final id = _gerekliUid();
    return _sohbetler.where('egitmenId', isEqualTo: id).snapshots().map(
          (sonuc) => [for (final belge in sonuc.docs) Sohbet.belgeden(belge.data())],
        );
  }

  static Mesaj _mesaj(QueryDocumentSnapshot<Map<String, dynamic>> belge) {
    final veri = belge.data();
    final zaman = veri['zaman'];
    return Mesaj(
      id: belge.id,
      gonderen: veri['gonderen'] is String ? veri['gonderen'] as String : '',
      metin: veri['metin'] is String ? veri['metin'] as String : '',
      zaman: zaman is Timestamp ? zaman.toDate() : null,
      bekliyor: belge.metadata.hasPendingWrites,
    );
  }

  /// Son [canliMesajSiniri] mesaj, en yenisi başta.
  static Stream<List<Mesaj>> mesajlariIzle(String ogrenciId, String egitmenId) {
    _gerekliUid();
    return _sohbet(ogrenciId, egitmenId)
        .collection('mesajlar')
        .orderBy('zaman', descending: true)
        .limit(canliMesajSiniri)
        .snapshots(includeMetadataChanges: true)
        .map((sonuc) => [for (final belge in sonuc.docs) _mesaj(belge)]);
  }

  /// [onceki] anından daha eski en çok [adet] mesajı bir kez okur, en yenisi başta.
  /// Dinleyici açmaz: eski sayfalar değişmez (mesaj düzenlenemez, silinemez), kota
  /// yalnızca okunan mesaj kadar harcanır. Sıralama tek alanla (`zaman`) yapılır;
  /// bileşik dizin gerekmez.
  ///
  /// Yalnızca sunucudan okur: çevrimdışıyken önbellekteki eksik (çoğu zaman boş) sonuç
  /// "geçmiş bitti" sanılmasın diye hata atar, ekran uyarı gösterip düğmeyi bırakır.
  static Future<List<Mesaj>> eskiMesajlariGetir(
    String ogrenciId,
    String egitmenId, {
    required DateTime onceki,
    int adet = eskiMesajSayfasi,
  }) async {
    _gerekliUid();
    final sonuc = await _sohbet(ogrenciId, egitmenId)
        .collection('mesajlar')
        .orderBy('zaman', descending: true)
        .startAfter(<Object?>[Timestamp.fromDate(onceki)])
        .limit(adet)
        .get(const GetOptions(source: Source.server));
    return [for (final belge in sonuc.docs) _mesaj(belge)];
  }

  /// Mesajı ekler ve sohbet belgesini (son mesaj, karşı tarafın okunmamış sayacı)
  /// tek toplu yazımla günceller. Çevrimdışıyken sıraya girer; dönen Future
  /// sunucu onaylayınca tamamlanır.
  static Future<void> gonder({
    required String ogrenciId,
    required String egitmenId,
    required String metin,
  }) {
    final ben = _gerekliUid();
    final temiz = mesajMetniniHazirla(metin);
    if (temiz == null) return Future<void>.value();
    final sohbet = _sohbet(ogrenciId, egitmenId);
    final karsiSayac = ben == ogrenciId ? 'okunmamisEgitmen' : 'okunmamisOgrenci';
    final toplu = FirebaseFirestore.instance.batch()
      ..set(sohbet.collection('mesajlar').doc(), <String, Object?>{
        'gonderen': ben,
        'metin': temiz,
        'zaman': FieldValue.serverTimestamp(),
      })
      ..set(
        sohbet,
        <String, Object?>{
          'ogrenciId': ogrenciId,
          'egitmenId': egitmenId,
          'sonMesaj': sonMesajOzeti(temiz),
          'sonGonderen': ben,
          'sonZaman': FieldValue.serverTimestamp(),
          karsiSayac: FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    return toplu.commit();
  }

  /// [gonder] gibi gönderir ama sunucu onayını en çok [sure] bekler. Boş metni reddeder
  /// ([gonder] sessizce atlar). Süre dolarsa [GonderimDurumu.sirada] döner: yazma telefonda
  /// sıradadır ve bağlantı gelince gider; sonradan reddedilirse bu çağrı bunu bildiremez.
  static Future<GonderimDurumu> sureliGonder({
    required String ogrenciId,
    required String egitmenId,
    required String metin,
    Duration sure = gonderimBeklemeSuresi,
    MesajGonderici? gonderici,
  }) async {
    if (mesajMetniniHazirla(metin) == null) throw const HesapHatasi('Mesaj boş olamaz.');
    final Future<void> gonderim = (gonderici ?? gonder)(ogrenciId: ogrenciId, egitmenId: egitmenId, metin: metin);
    return gonderim
        .then<GonderimDurumu>((_) => GonderimDurumu.gonderildi)
        .timeout(sure, onTimeout: () => GonderimDurumu.sirada);
  }

  /// Giriş yapan tarafın okunmamış sayacını sıfırlar.
  static Future<void> okunduIsaretle(String ogrenciId, String egitmenId) {
    final ben = _gerekliUid();
    final sayac = ben == ogrenciId ? 'okunmamisOgrenci' : 'okunmamisEgitmen';
    return _sohbet(ogrenciId, egitmenId).update(<String, Object?>{sayac: 0});
  }

  /// Ana menü için: giriş yapan kullanıcının toplam okunmamış mesaj sayısı.
  /// Giriş yoksa, Firebase yoksa veya hata olursa 0 yayınlar.
  static Stream<int> okunmamisSayisiniIzle() {
    if (!HesapServisi.hazir) return Stream<int>.value(0);
    return _degistir<String?, int>(HesapServisi.oturumuIzle(), (uid) {
      if (uid == null) return Stream<int>.value(0);
      return _degistir<Kullanici?, int>(HesapServisi.profilimiIzle(), (ben) {
        if (ben == null) return Stream<int>.value(0);
        if (ben.egitmenMi) {
          // Yalnızca hâlâ öğrencim olanların sohbetleri sayılır.
          return _birlestir<List<Kullanici>, List<Sohbet>, int>(
            HesapServisi.ogrencilerimiIzle(),
            egitmenSohbetleriniIzle(),
            (ogrenciler, sohbetler) => egitmenOkunmamisi(ogrenciler, sohbetler).values.fold(0, (a, b) => a + b),
          );
        }
        final egitmenId = ben.egitmenId;
        if (egitmenId == null) return Stream<int>.value(0);
        return sohbetiIzle(ben.uid, egitmenId).map((sohbet) => sohbet?.okunmamisOgrenci ?? 0);
      });
    });
  }

  /// Öğrenci uid'si -> eğitmenin o öğrenciden okunmamış mesaj sayısı.
  static Map<String, int> egitmenOkunmamisi(List<Kullanici> ogrenciler, List<Sohbet> sohbetler) {
    final kimlikler = {for (final ogrenci in ogrenciler) ogrenci.uid};
    return {
      for (final sohbet in sohbetler)
        if (kimlikler.contains(sohbet.ogrenciId) && sohbet.okunmamisEgitmen > 0)
          sohbet.ogrenciId: sohbet.okunmamisEgitmen,
    };
  }
}

/// [kaynak] her değer verdiğinde [sec] ile yeni bir akışa geçer (öncekini bırakır).
/// Hatalar yutulur ve 0 benzeri bir varsayılan yerine sessiz kalınır.
Stream<R> _degistir<T, R>(Stream<T> kaynak, Stream<R> Function(T deger) sec) {
  late final StreamController<R> denetleyici;
  StreamSubscription<T>? dis;
  StreamSubscription<R>? ic;
  denetleyici = StreamController<R>(
    onListen: () {
      dis = kaynak.listen(
        (deger) {
          unawaited(ic?.cancel());
          try {
            ic = sec(deger).listen(denetleyici.add, onError: (Object _) {});
          } catch (_) {
            ic = null;
          }
        },
        onError: (Object _) {},
      );
    },
    onCancel: () async {
      await ic?.cancel();
      await dis?.cancel();
    },
  );
  return denetleyici.stream;
}

/// İki akışın son değerlerini birleştirir (ikisi de en az bir değer verdikten sonra).
Stream<R> _birlestir<A, B, R>(Stream<A> a, Stream<B> b, R Function(A a, B b) birlestir) {
  late final StreamController<R> denetleyici;
  StreamSubscription<A>? aboneA;
  StreamSubscription<B>? aboneB;
  A? sonA;
  B? sonB;
  var varA = false;
  var varB = false;
  void yayinla() {
    if (varA && varB) denetleyici.add(birlestir(sonA as A, sonB as B));
  }

  denetleyici = StreamController<R>(
    onListen: () {
      aboneA = a.listen((deger) {
        sonA = deger;
        varA = true;
        yayinla();
      }, onError: denetleyici.addError);
      aboneB = b.listen((deger) {
        sonB = deger;
        varB = true;
        yayinla();
      }, onError: denetleyici.addError);
    },
    onCancel: () async {
      await aboneA?.cancel();
      await aboneB?.cancel();
    },
  );
  return denetleyici.stream;
}
