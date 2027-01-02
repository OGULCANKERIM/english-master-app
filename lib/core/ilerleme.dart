// ==========================================
// İLERLEME ÖZETİ (saf model ve hesaplar)
// ==========================================
//
// Öğrencinin etkinliğinin küçük özeti: yalnızca sayı, puan, tarih ve seviye tutar.
// Kelime, okunan metin ya da konuşma içeriği burada YER ALMAZ. Aynı harita hem telefonda
// (SharedPreferences, JSON) hem öğrencinin `users/{uid}` belgesindeki `ilerleme` alanında
// durur. Bu dosya Firebase'e, telefona ve saate dokunmaz; saat dışarıdan verilir.

/// Özetin kapsadığı gün sayısı (bugün dahil).
const int ilerlemeGunSayisi = 14;

/// Günlük hedef: bir günde çalışılacak kelime sayısı (Word Vault'ta yukarı kaydırılan kelime ve
/// kelime testinde doğru yanıt). Hedefin öteki yarısı en az bir okuma ya da bir konuşma turudur.
const int gunlukKelimeHedefi = 10;

/// Özette tutulan modül türleri. [kod] saklanır, [ad] ekranda gösterilir.
enum EtkinlikTuru {
  test('test', 'Kelime testi'),
  kelime('kelime', 'Word Vault'),
  eslestirme('eslestirme', 'Word Match'),
  okuma('okuma', 'Reading Lounge'),
  konusma('konusma', 'Voice Studio');

  const EtkinlikTuru(this.kod, this.ad);

  final String kod;
  final String ad;

  /// Saklanan koddan tür; tanınmayan kod için null.
  static EtkinlikTuru? koddan(Object? kod) {
    for (final tur in values) {
      if (tur.kod == kod) return tur;
    }
    return null;
  }
}

// ---------------------------------------------------------------- Gün hesapları

String _iki(int sayi) => sayi.toString().padLeft(2, '0');

/// [zaman]'in takvim günü, "YYYY-AA-GG". Gün, verilen DateTime'in kendi alanlarından okunur:
/// telefonun yerel saati verilirse gün de yerel gündür (gece 00:30'daki çalışma yeni güne yazılır).
String gunAnahtari(DateTime zaman) => '${zaman.year.toString().padLeft(4, '0')}-${_iki(zaman.month)}-${_iki(zaman.day)}';

final RegExp _gunKalibi = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// "YYYY-AA-GG" metnini güne çevirir; biçim ya da tarih geçersizse (ör. 2027-02-30) null.
/// Sonuç UTC gece yarısıdır: günler arası fark yaz saati geçişlerinden etkilenmez.
DateTime? gunuCoz(Object? anahtar) {
  if (anahtar is! String) return null;
  final eslesme = _gunKalibi.firstMatch(anahtar);
  if (eslesme == null) return null;
  final gun = DateTime.utc(int.parse(eslesme[1]!), int.parse(eslesme[2]!), int.parse(eslesme[3]!));
  return gunAnahtari(gun) == anahtar ? gun : null;
}

/// İki anın takvim günleri arasındaki fark ([sonra] - [once]); aynı gün 0, dün 1.
/// Saatler değil günler karşılaştırılır: 23:50 ile ertesi gün 00:10 arası 1 gündür.
int gunFarki(DateTime once, DateTime sonra) =>
    DateTime.utc(sonra.year, sonra.month, sonra.day).difference(DateTime.utc(once.year, once.month, once.day)).inDays;

/// Gün listesini ayıklar: geçersiz ve yinelenen günler atılır, [bugun]'den sonraki günler
/// (saat ileri alınmışsa) ve [ilerlemeGunSayisi] günden eski günler düşürülür, sonuç eskiden yeniye dizilir.
List<String> gunleriAyikla(Iterable<Object?> gunler, DateTime bugun) {
  final gecerli = <String>{};
  for (final gun in gunler) {
    final cozulen = gunuCoz(gun);
    if (cozulen == null) continue;
    final fark = gunFarki(cozulen, bugun);
    if (fark < 0 || fark >= ilerlemeGunSayisi) continue;
    gecerli.add(gun as String);
  }
  return gecerli.toList()..sort();
}

/// [simdi]'nin gününü aktif günlere ekler ve listeyi [gunleriAyikla] ile son 14 güne indirir.
List<String> aktifGunleriGuncelle(List<String> gunler, DateTime simdi) =>
    gunleriAyikla([...gunler, gunAnahtari(simdi)], simdi);

/// Son [ilerlemeGunSayisi] günün şeridi: ilk öğe 13 gün öncesi, son öğe [bugun]. Aktif gün true.
/// Sıralı gün listesinin sonundaki kesintisiz (art arda) gün sayısı; liste boşsa 0.
/// Seri alanı yazılmadan önce kaydedilmiş özetlerde seriyi aktif günlerden çıkarmak içindir.
int ardisikGunSayisi(List<String> gunler) {
  var sayi = 0;
  DateTime? sonraki;
  for (final anahtar in gunler.reversed) {
    final gun = gunuCoz(anahtar);
    if (gun == null) break;
    if (sonraki != null && sonraki.difference(gun).inDays != 1) break;
    sayi++;
    sonraki = gun;
  }
  return sayi;
}

List<bool> etkinlikSeridi(List<String> gunler, DateTime bugun) {
  final aktif = gunler.toSet();
  final bugunUtc = DateTime.utc(bugun.year, bugun.month, bugun.day);
  return [
    for (var geri = ilerlemeGunSayisi - 1; geri >= 0; geri--)
      aktif.contains(gunAnahtari(bugunUtc.subtract(Duration(days: geri)))),
  ];
}

/// [zaman]'i [simdi]'ye göre okunur yazar: "Az önce", "12 dk önce", "3 saat önce", "Dün",
/// "3 gün önce", "2 hafta önce"; 30 günden eskiyse tarih. Gelecekteki zaman (saat farkı) "Az önce" sayılır.
String goreliZaman(DateTime zaman, DateTime simdi) {
  final gecen = simdi.difference(zaman);
  if (gecen.inMinutes < 1) return 'Az önce';
  if (gecen.inMinutes < 60) return '${gecen.inMinutes} dk önce';
  final gun = gunFarki(zaman, simdi);
  if (gun <= 0) return '${gecen.inHours} saat önce';
  if (gun == 1) return 'Dün';
  if (gun < 7) return '$gun gün önce';
  if (gun < 30) return '${gun ~/ 7} hafta önce';
  return '${_iki(zaman.day)}.${_iki(zaman.month)}.${zaman.year}';
}

// ---------------------------------------------------------------- Model

/// Saklanan sayıyı güvenli tam sayıya çevirir: sayı değilse 0, eksi ise 0, [enCok]'tan büyükse [enCok].
int _sayi(Object? deger, {int enCok = 1000000000}) {
  if (deger is! num || !deger.isFinite) return 0;
  return deger.round().clamp(0, enCok);
}

/// Bir kullanıcının ilerleme özeti. Değişmez; her olay yeni bir özet döndürür.
class Ilerleme {
  const Ilerleme({
    this.testSayisi = 0,
    this.testSonPuan = 0,
    this.testSonToplam = 0,
    this.testEnIyi = 0,
    this.testSeviye = '',
    this.kelimeSayisi = 0,
    this.eslestirmeSayisi = 0,
    this.okumaSayisi = 0,
    this.okumaSonPuan = 0,
    this.okumaPuanToplami = 0,
    this.konusmaSohbet = 0,
    this.konusmaMesaj = 0,
    this.sonZaman = 0,
    this.sonTur = '',
    this.gunler = const [],
    this.gunKelime = 0,
    this.gunOkuma = 0,
    this.gunKonusma = 0,
    this.seri = 0,
    this.anlamaDogru = 0,
    this.anlamaToplam = 0,
  });

  /// Saklanan haritadan (telefon ya da Firestore) özet. Eksik, yanlış türde ya da sınır dışı
  /// alanlar çökme yapmaz; güvenli değerle dolar. Harita değilse boş özet döner.
  factory Ilerleme.haritadan(Object? veri) {
    if (veri is! Map) return bos;
    final gunler = veri['gunler'];
    final gecerliGunler = <String>{
      if (gunler is List)
        for (final gun in gunler)
          if (gunuCoz(gun) != null) gun as String,
    }.toList()
      ..sort();
    final seviye = veri['testSeviye'];
    return Ilerleme(
      testSayisi: _sayi(veri['testSayisi']),
      testSonPuan: _sayi(veri['testSonPuan']),
      testSonToplam: _sayi(veri['testSonToplam']),
      testEnIyi: _sayi(veri['testEnIyi'], enCok: 100),
      testSeviye: seviye is String && seviye.length <= 4 ? seviye : '',
      kelimeSayisi: _sayi(veri['kelimeSayisi']),
      eslestirmeSayisi: _sayi(veri['eslestirmeSayisi']),
      okumaSayisi: _sayi(veri['okumaSayisi']),
      okumaSonPuan: _sayi(veri['okumaSonPuan'], enCok: 100),
      okumaPuanToplami: _sayi(veri['okumaPuanToplami']),
      konusmaSohbet: _sayi(veri['konusmaSohbet']),
      konusmaMesaj: _sayi(veri['konusmaMesaj']),
      sonZaman: _sayi(veri['sonZaman'], enCok: 9999999999999),
      sonTur: EtkinlikTuru.koddan(veri['sonTur'])?.kod ?? '',
      // En yeni 14 kayıt yeter; şerit zaten bundan fazlasını göstermez.
      gunler: gecerliGunler.length > ilerlemeGunSayisi
          ? gecerliGunler.sublist(gecerliGunler.length - ilerlemeGunSayisi)
          : gecerliGunler,
      gunKelime: _sayi(veri['gunKelime'], enCok: 100000),
      gunOkuma: _sayi(veri['gunOkuma'], enCok: 100000),
      gunKonusma: _sayi(veri['gunKonusma'], enCok: 100000),
      seri: _sayi(veri['seri'], enCok: 100000),
      anlamaDogru: _sayi(veri['anlamaDogru']),
      anlamaToplam: _sayi(veri['anlamaToplam']),
    );
  }

  static const Ilerleme bos = Ilerleme();

  /// Çözülen kelime testi sayısı.
  final int testSayisi;

  /// Son testin doğru sayısı ve soru sayısı ("8 / 10").
  final int testSonPuan;
  final int testSonToplam;

  /// En iyi test sonucu, yüzde (0-100).
  final int testEnIyi;

  /// Son testin seviyesi ("B1").
  final String testSeviye;

  /// Word Vault'ta öğrenildi olarak işaretlenen kelime sayısı.
  final int kelimeSayisi;

  /// Word Match'te tamamlanan tur sayısı.
  final int eslestirmeSayisi;

  /// Reading'de değerlendirilen okuma sayısı, son puan (0-100) ve puanların toplamı.
  final int okumaSayisi;
  final int okumaSonPuan;
  final int okumaPuanToplami;

  /// Voice Studio'da başlatılan sohbet ve yanıt alınan mesaj turu sayısı.
  final int konusmaSohbet;
  final int konusmaMesaj;

  /// Son etkinliğin zamanı (Unix milisaniye; hiç yoksa 0) ve türü ([EtkinlikTuru.kod]).
  final int sonZaman;
  final String sonTur;

  /// Son 14 günün aktif günleri, "YYYY-AA-GG", eskiden yeniye.
  final List<String> gunler;

  /// Son aktif günün ([gunler]'in son ögesi) sayaçları: çalışılan kelime (Word Vault'ta yukarı
  /// kaydırılan kelime ve testte doğru yanıt), okuma (değerlendirilen okuma ya da yanıtlanan anlama
  /// soruları) ve Voice Studio turu. Yeni bir günde ilk etkinlikle sıfırlanır; bugünün değerleri
  /// için [bugunku] kullanılır.
  final int gunKelime;
  final int gunOkuma;
  final int gunKonusma;

  /// Son aktif günde biten kesintisiz gün serisi. Bugünün serisi için [guncelSeri] kullanılır.
  final int seri;

  /// Reading'de yanıtlanan anlama sorularının toplamı ve doğru sayısı.
  final int anlamaDogru;
  final int anlamaToplam;

  /// Son aktif gün ("YYYY-AA-GG"); hiç etkinlik yoksa null.
  String? get sonGun => gunler.isEmpty ? null : gunler.last;

  /// [bugun]'ün sayaçları; son aktif gün bugün değilse hepsi sıfırdır.
  ({int kelime, int okuma, int konusma}) bugunku(DateTime bugun) => sonGun == gunAnahtari(bugun)
      ? (kelime: gunKelime, okuma: gunOkuma, konusma: gunKonusma)
      : (kelime: 0, okuma: 0, konusma: 0);

  /// [bugun] itibarıyla süren seri (gün). Son aktif gün bugün ya da dünse seri sürüyordur; bir gün
  /// atlandıysa 0'dır. Seri alanı yazılmamış eski kayıtta aktif günlerden hesaplanır.
  int guncelSeri(DateTime bugun) {
    final son = gunuCoz(sonGun);
    if (son == null) return 0;
    final fark = gunFarki(son, bugun);
    if (fark < 0 || fark > 1) return 0;
    return _gecerliSeri;
  }

  int get _gecerliSeri => seri > 0 ? seri : ardisikGunSayisi(gunler);

  /// [bugun]'ün günlük hedefi tamam mı: [gunlukKelimeHedefi] kelime ve en az bir okuma ya da
  /// bir konuşma turu.
  bool hedefTamam(DateTime bugun) {
    final gun = bugunku(bugun);
    return gun.kelime >= gunlukKelimeHedefi && (gun.okuma > 0 || gun.konusma > 0);
  }

  bool get bosMu =>
      sonZaman == 0 &&
      testSayisi == 0 &&
      kelimeSayisi == 0 &&
      eslestirmeSayisi == 0 &&
      okumaSayisi == 0 &&
      konusmaSohbet == 0 &&
      konusmaMesaj == 0;

  /// Son etkinliğin yerel zamanı; hiç etkinlik yoksa null.
  DateTime? get sonEtkinlik => sonZaman == 0 ? null : DateTime.fromMillisecondsSinceEpoch(sonZaman);

  /// Son etkinliğin modülü; bilinmiyorsa null.
  EtkinlikTuru? get sonEtkinlikTuru => EtkinlikTuru.koddan(sonTur);

  /// Okuma puanlarının ortalaması (0-100); hiç okuma yoksa null.
  int? get okumaOrtalamasi => okumaSayisi == 0 ? null : (okumaPuanToplami / okumaSayisi).round().clamp(0, 100);

  /// [bugun] dahil son 14 günde kaç gün çalışıldı.
  int aktifGunSayisi(DateTime bugun) => etkinlikSeridi(gunler, bugun).where((aktif) => aktif).length;

  /// Saklanacak harita. Alan sırası sabittir; aynı özet her zaman aynı JSON metnini verir,
  /// böylece "değişmediyse yeniden yazma" denetimi metin karşılaştırmasıyla yapılır.
  Map<String, Object?> haritaya() => <String, Object?>{
        'testSayisi': testSayisi,
        'testSonPuan': testSonPuan,
        'testSonToplam': testSonToplam,
        'testEnIyi': testEnIyi,
        'testSeviye': testSeviye,
        'kelimeSayisi': kelimeSayisi,
        'eslestirmeSayisi': eslestirmeSayisi,
        'okumaSayisi': okumaSayisi,
        'okumaSonPuan': okumaSonPuan,
        'okumaPuanToplami': okumaPuanToplami,
        'konusmaSohbet': konusmaSohbet,
        'konusmaMesaj': konusmaMesaj,
        'sonZaman': sonZaman,
        'sonTur': sonTur,
        'gunler': gunler,
        'gunKelime': gunKelime,
        'gunOkuma': gunOkuma,
        'gunKonusma': gunKonusma,
        'seri': seri,
        'anlamaDogru': anlamaDogru,
        'anlamaToplam': anlamaToplam,
      };

  Ilerleme _kopya({
    int? testSayisi,
    int? testSonPuan,
    int? testSonToplam,
    int? testEnIyi,
    String? testSeviye,
    int? kelimeSayisi,
    int? eslestirmeSayisi,
    int? okumaSayisi,
    int? okumaSonPuan,
    int? okumaPuanToplami,
    int? konusmaSohbet,
    int? konusmaMesaj,
    int? sonZaman,
    String? sonTur,
    List<String>? gunler,
    int? gunKelime,
    int? gunOkuma,
    int? gunKonusma,
    int? seri,
    int? anlamaDogru,
    int? anlamaToplam,
  }) =>
      Ilerleme(
        testSayisi: testSayisi ?? this.testSayisi,
        testSonPuan: testSonPuan ?? this.testSonPuan,
        testSonToplam: testSonToplam ?? this.testSonToplam,
        testEnIyi: testEnIyi ?? this.testEnIyi,
        testSeviye: testSeviye ?? this.testSeviye,
        kelimeSayisi: kelimeSayisi ?? this.kelimeSayisi,
        eslestirmeSayisi: eslestirmeSayisi ?? this.eslestirmeSayisi,
        okumaSayisi: okumaSayisi ?? this.okumaSayisi,
        okumaSonPuan: okumaSonPuan ?? this.okumaSonPuan,
        okumaPuanToplami: okumaPuanToplami ?? this.okumaPuanToplami,
        konusmaSohbet: konusmaSohbet ?? this.konusmaSohbet,
        konusmaMesaj: konusmaMesaj ?? this.konusmaMesaj,
        sonZaman: sonZaman ?? this.sonZaman,
        sonTur: sonTur ?? this.sonTur,
        gunler: gunler ?? this.gunler,
        gunKelime: gunKelime ?? this.gunKelime,
        gunOkuma: gunOkuma ?? this.gunOkuma,
        gunKonusma: gunKonusma ?? this.gunKonusma,
        seri: seri ?? this.seri,
        anlamaDogru: anlamaDogru ?? this.anlamaDogru,
        anlamaToplam: anlamaToplam ?? this.anlamaToplam,
      );

  /// Her olayın ortak kısmı: son etkinlik, aktif gün, günlük sayaçlar ve seri. [simdi] telefonun
  /// yerel saatidir. Yeni bir günün ilk etkinliğinde günlük sayaçlar sıfırlanır; önceki aktif gün
  /// dünse seri bir artar, arada gün atlandıysa (ya da saat geri alındıysa) 1'den başlar.
  Ilerleme _etkinlik(EtkinlikTuru tur, DateTime simdi, {int kelime = 0, int okuma = 0, int konusma = 0}) {
    final bugun = gunAnahtari(simdi);
    final ayniGun = sonGun == bugun;
    final onceki = gunuCoz(sonGun);
    final int yeniSeri;
    if (ayniGun) {
      yeniSeri = _gecerliSeri < 1 ? 1 : _gecerliSeri;
    } else if (onceki != null && gunFarki(onceki, simdi) == 1) {
      yeniSeri = _gecerliSeri + 1;
    } else {
      yeniSeri = 1;
    }
    return _kopya(
      sonZaman: simdi.millisecondsSinceEpoch,
      sonTur: tur.kod,
      gunler: aktifGunleriGuncelle(gunler, simdi),
      gunKelime: (ayniGun ? gunKelime : 0) + kelime,
      gunOkuma: (ayniGun ? gunOkuma : 0) + okuma,
      gunKonusma: (ayniGun ? gunKonusma : 0) + konusma,
      seri: yeniSeri,
    );
  }

  /// Kelime testi bitti: [puan] doğru, [toplam] soru, [seviye] seçilen seviye.
  /// Sorusu olmayan test (toplam 0) kaydedilmez.
  Ilerleme testBitti({required int puan, required int toplam, required String seviye, required DateTime simdi}) {
    if (toplam <= 0) return this;
    final dogru = puan.clamp(0, toplam);
    final yuzde = (dogru * 100 / toplam).round();
    return _etkinlik(EtkinlikTuru.test, simdi, kelime: dogru)._kopya(
      testSayisi: testSayisi + 1,
      testSonPuan: dogru,
      testSonToplam: toplam,
      testEnIyi: yuzde > testEnIyi ? yuzde : testEnIyi,
      testSeviye: seviye,
    );
  }

  /// Word Vault'ta yeni bir kelime öğrenildi. Aynı kelimenin ikinci kez sayılmaması çağıranın işidir.
  Ilerleme kelimeOgrenildi(DateTime simdi) =>
      _etkinlik(EtkinlikTuru.kelime, simdi, kelime: 1)._kopya(kelimeSayisi: kelimeSayisi + 1);

  /// Word Vault'ta daha önce sayılmış bir kelime yeniden çalışıldı: toplam sayı artmaz, gün aktif
  /// sayılır ve günlük kelime sayacı artar.
  Ilerleme kelimeCalisildi(DateTime simdi) => _etkinlik(EtkinlikTuru.kelime, simdi, kelime: 1);

  /// Word Match'te bir tur (masadaki bütün çiftler) tamamlandı.
  Ilerleme eslestirmeTamamlandi(DateTime simdi) =>
      _etkinlik(EtkinlikTuru.eslestirme, simdi)._kopya(eslestirmeSayisi: eslestirmeSayisi + 1);

  /// Reading'de bir okuma değerlendirildi; [puan] 0-100.
  Ilerleme okumaDegerlendirildi(int puan, DateTime simdi) {
    final gecerli = puan.clamp(0, 100);
    return _etkinlik(EtkinlikTuru.okuma, simdi, okuma: 1)._kopya(
      okumaSayisi: okumaSayisi + 1,
      okumaSonPuan: gecerli,
      okumaPuanToplami: okumaPuanToplami + gecerli,
    );
  }

  /// Reading'de bir metnin anlama soruları yanıtlandı: [dogru] doğru, [toplam] soru.
  /// Sorusu olmayan metin (toplam 0) kaydedilmez.
  Ilerleme anlamaSorulariYanitlandi({required int dogru, required int toplam, required DateTime simdi}) {
    if (toplam <= 0) return this;
    return _etkinlik(EtkinlikTuru.okuma, simdi, okuma: 1)._kopya(
      anlamaDogru: anlamaDogru + dogru.clamp(0, toplam),
      anlamaToplam: anlamaToplam + toplam,
    );
  }

  /// Voice Studio'da öğrencinin bir mesajına yanıt alındı. [yeniSohbet]: bu, sohbetin ilk turu.
  Ilerleme konusmaTuru({required bool yeniSohbet, required DateTime simdi}) =>
      _etkinlik(EtkinlikTuru.konusma, simdi, konusma: 1)._kopya(
        konusmaSohbet: konusmaSohbet + (yeniSohbet ? 1 : 0),
        konusmaMesaj: konusmaMesaj + 1,
      );
}

int _buyuk(int a, int b) => a > b ? a : b;

/// Aynı kullanıcının iki kaydını (telefondaki ve belgedeki) tek özette birleştirir. Kural:
/// - Sayaçlar (test, kelime, eşleştirme, okuma, sohbet, mesaj) ve en iyi puan: BÜYÜK olan.
///   İki taraf toplanmaz; aynı etkinlik iki tarafta da sayılmış olabilir.
/// - Bir modülün "son" değerleri (son test puanı ve seviyesi, son okuma puanı ve puan toplamı):
///   o modülde sayısı büyük olan taraftan; sayılar eşitse son etkinliği YENİ olan taraftan.
/// - Son etkinlik zamanı ve türü: yeni olan.
/// - Aktif günler: iki tarafın birleşimi, en yeni güne göre son 14 gün.
/// - Günlük sayaçlar: son aktif günü YENİ olan taraftan; son günler aynıysa her birinde büyük olan.
/// - Seri: aynı kuralla seçilir, ama birleşen günler kesintisizse kısalmaz: öteki tarafın serisi
///   yeni tarafın son gününe kadar aralıksız sürüyorsa üstüne eklenir (yeni telefonda ilk gün
///   çalışıp sonra eşitlenen öğrencinin serisi 1'e düşmesin).
/// - Anlama soruları: toplam soru sayısı büyük olan taraftan.
/// Son etkinlik zamanları da eşitse [a] "yeni" sayılır.
Ilerleme birlestir(Ilerleme a, Ilerleme b) {
  final yeni = b.sonZaman > a.sonZaman ? b : a;
  final eski = identical(yeni, a) ? b : a;
  Ilerleme secilen(int sayiA, int sayiB) => sayiA == sayiB ? yeni : (sayiA > sayiB ? a : b);
  final test = secilen(a.testSayisi, b.testSayisi);
  final okuma = secilen(a.okumaSayisi, b.okumaSayisi);

  final anlama = secilen(a.anlamaToplam, b.anlamaToplam);
  // Gün anahtarları sözlük sırasıyla karşılaştırılabilir ("YYYY-AA-GG").
  final gunFarkiAB = (a.sonGun ?? '').compareTo(b.sonGun ?? '');
  final gunTarafi = gunFarkiAB == 0 ? null : (gunFarkiAB > 0 ? a : b);

  final tumGunler = <String>{...a.gunler, ...b.gunler}.toList()..sort();
  final sonGun = tumGunler.isEmpty ? null : gunuCoz(tumGunler.last);

  final birlesikGunler = sonGun == null ? const <String>[] : gunleriAyikla(tumGunler, sonGun);
  final ardisik = ardisikGunSayisi(birlesikGunler);
  var seri = gunTarafi?.seri ?? _buyuk(a.seri, b.seri);
  // Seri alanı boşsa (eski kayıt) birleşen günlerden hesaplanan seri yazılmaz; okurken zaten
  // günlerden çıkarılır. Dolu seri, birleşen kesintisiz günlerden kısa olamaz.
  if (seri > 0 && ardisik > seri) seri = ardisik;
  if (gunTarafi != null) {
    final eskiTaraf = identical(gunTarafi, a) ? b : a;
    final eskiSon = gunuCoz(eskiTaraf.sonGun);
    final yeniSon = gunuCoz(gunTarafi.sonGun);
    if (eskiSon != null && yeniSon != null && eskiTaraf.seri > 0) {
      final fark = yeniSon.difference(eskiSon).inDays;
      // Eski tarafın son günü, yeni tarafın son gününe kadar aralıksız sürüyor.
      if (fark < ardisik && eskiTaraf.seri + fark > seri) seri = eskiTaraf.seri + fark;
    }
  }

  return Ilerleme(
    testSayisi: test.testSayisi,
    testSonPuan: test.testSonPuan,
    testSonToplam: test.testSonToplam,
    testEnIyi: _buyuk(a.testEnIyi, b.testEnIyi),
    testSeviye: test.testSeviye,
    kelimeSayisi: _buyuk(a.kelimeSayisi, b.kelimeSayisi),
    eslestirmeSayisi: _buyuk(a.eslestirmeSayisi, b.eslestirmeSayisi),
    okumaSayisi: okuma.okumaSayisi,
    okumaSonPuan: okuma.okumaSonPuan,
    okumaPuanToplami: okuma.okumaPuanToplami,
    konusmaSohbet: _buyuk(a.konusmaSohbet, b.konusmaSohbet),
    konusmaMesaj: _buyuk(a.konusmaMesaj, b.konusmaMesaj),
    sonZaman: yeni.sonZaman,
    sonTur: yeni.sonTur.isEmpty ? eski.sonTur : yeni.sonTur,
    gunler: birlesikGunler,
    gunKelime: gunTarafi?.gunKelime ?? _buyuk(a.gunKelime, b.gunKelime),
    gunOkuma: gunTarafi?.gunOkuma ?? _buyuk(a.gunOkuma, b.gunOkuma),
    gunKonusma: gunTarafi?.gunKonusma ?? _buyuk(a.gunKonusma, b.gunKonusma),
    seri: seri,
    anlamaDogru: anlama.anlamaDogru,
    anlamaToplam: anlama.anlamaToplam,
  );
}
