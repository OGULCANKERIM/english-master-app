// ==========================================
// ZOR KELİMELER VE ARALIKLI TEKRAR (saf model ve hesaplar)
// ==========================================
//
// Öğrencinin bilemediği kelimeler "zor kelimelerim" destesine girer ve Leitner kutularıyla
// aralıklı olarak yeniden sorulur. Deste yalnızca telefonda durur (bkz. hesap/tekrar_servisi.dart);
// Firestore'a yazılmaz. Bu dosya telefona ve saate dokunmaz; gün dışarıdan verilir.

import 'ilerleme.dart' show gunAnahtari, gunuCoz;

/// Kutuların tekrar aralıkları (gün): 1. kutudaki kelime 1 gün sonra, 5. kutudaki 15 gün sonra
/// yeniden sorulur.
const List<int> tekrarAraliklari = [1, 2, 4, 7, 15];

/// Kutu sayısı; son kutudaki kelime bir kez daha bilinirse desteden çıkar.
const int tekrarKutuSayisi = 5;

/// Destede tutulan en çok kelime. Sınır aşılırsa en ileri kutudaki (en iyi bilinen) kelime düşer.
const int tekrarDesteSiniri = 300;

/// Destedeki bir kelimenin durumu.
class TekrarKaydi {
  const TekrarKaydi({
    required this.kutu,
    required this.sonraki,
    this.yanlis = 1,
  });

  /// Leitner kutusu, 1-[tekrarKutuSayisi]. Bilinemeyen kelime 1. kutuya döner.
  final int kutu;

  /// Kelimenin yeniden sorulacağı gün, "YYYY-AA-GG".
  final String sonraki;

  /// Kelimenin kaç kez bilinemediği.
  final int yanlis;

  Map<String, Object?> haritaya() => <String, Object?>{
    'k': kutu,
    's': sonraki,
    'y': yanlis,
  };

  /// Saklanan haritadan kayıt; alanlar geçersizse null.
  static TekrarKaydi? haritadan(Object? veri) {
    if (veri is! Map) return null;
    final kutu = veri['k'];
    final sonraki = veri['s'];
    final yanlis = veri['y'];
    if (kutu is! int || kutu < 1 || kutu > tekrarKutuSayisi) return null;
    if (gunuCoz(sonraki) == null) return null;
    return TekrarKaydi(
      kutu: kutu,
      sonraki: sonraki as String,
      yanlis: yanlis is int && yanlis > 0 ? yanlis : 1,
    );
  }
}

/// [bugun]'den [gun] gün sonrasının anahtarı. Günler UTC üzerinden sayılır; yaz saati geçişi
/// sonucu kaydırmaz.
String _gunSonra(DateTime bugun, int gun) => gunAnahtari(
  DateTime.utc(bugun.year, bugun.month, bugun.day).add(Duration(days: gun)),
);

/// Zor kelimeler destesi. Değişmez; her olay yeni bir deste döndürür. Kelimeler İngilizce
/// yazılışlarının küçük harfli hâliyle ([anahtar]) tutulur.
class TekrarDestesi {
  const TekrarDestesi([this._kayitlar = const <String, TekrarKaydi>{}]);

  /// Saklanan haritadan (telefon) deste. Bozuk kayıtlar atılır; harita değilse boş deste döner.
  factory TekrarDestesi.haritadan(Object? veri) {
    if (veri is! Map) return bos;
    final kayitlar = <String, TekrarKaydi>{};
    for (final giris in veri.entries) {
      final kelime = giris.key;
      final kayit = TekrarKaydi.haritadan(giris.value);
      if (kelime is! String ||
          kelime.isEmpty ||
          kelime != anahtar(kelime) ||
          kayit == null) {
        continue;
      }
      kayitlar[kelime] = kayit;
    }
    return TekrarDestesi(kayitlar);
  }

  static const TekrarDestesi bos = TekrarDestesi();

  final Map<String, TekrarKaydi> _kayitlar;

  /// Kelimenin destedeki adı: kırpılmış ve küçük harfli İngilizce yazılışı.
  static String anahtar(String kelime) => kelime.trim().toLowerCase();

  int get sayi => _kayitlar.length;
  bool get bosMu => _kayitlar.isEmpty;

  bool icinde(String kelime) => _kayitlar.containsKey(anahtar(kelime));

  /// Kelimenin kaydı; destede değilse null.
  TekrarKaydi? kayit(String kelime) => _kayitlar[anahtar(kelime)];

  Map<String, Object?> haritaya() => <String, Object?>{
    for (final giris in _kayitlar.entries) giris.key: giris.value.haritaya(),
  };

  /// Kelime bilinemedi (Word Vault'ta aşağı kaydırıldı ya da testte yanlış yanıtlandı):
  /// 1. kutuya döner ve yarın yeniden sorulur. Destede yoksa eklenir.
  TekrarDestesi bilemedi(String kelime, DateTime bugun) {
    final ad = anahtar(kelime);
    if (ad.isEmpty) return this;
    final onceki = _kayitlar[ad];
    final yeni = <String, TekrarKaydi>{
      ..._kayitlar,
      ad: TekrarKaydi(
        kutu: 1,
        sonraki: _gunSonra(bugun, tekrarAraliklari.first),
        yanlis: (onceki?.yanlis ?? 0) + 1,
      ),
    };
    while (yeni.length > tekrarDesteSiniri) {
      // En ileri kutudaki kelime düşer; eşitlikte tekrarı en uzak olan. Yeni eklenen kelime kalır.
      final dusen = yeni.entries.where((g) => g.key != ad).reduce((a, b) {
        if (a.value.kutu != b.value.kutu) {
          return a.value.kutu > b.value.kutu ? a : b;
        }
        return a.value.sonraki.compareTo(b.value.sonraki) >= 0 ? a : b;
      });
      yeni.remove(dusen.key);
    }
    return TekrarDestesi(yeni);
  }

  /// Kelime bilindi (Word Vault'ta yukarı kaydırıldı ya da testte doğru yanıtlandı).
  ///
  /// Yalnızca destedeki ve tekrarı gelmiş kelimeyi etkiler: bir üst kutuya çıkar ve o kutunun
  /// aralığı kadar sonra yeniden sorulur; son kutudaki kelime desteden çıkar (öğrenilmiştir).
  /// Tekrarı gelmemiş kelime (ör. bugün bilinemeyip hemen ardından bilinen) yerinde kalır:
  /// aynı gün içindeki ikinci deneme kelimeyi ilerletmez.
  TekrarDestesi bildi(String kelime, DateTime bugun) {
    final ad = anahtar(kelime);
    final onceki = _kayitlar[ad];
    if (onceki == null || onceki.sonraki.compareTo(gunAnahtari(bugun)) > 0) {
      return this;
    }
    final yeni = <String, TekrarKaydi>{..._kayitlar};
    if (onceki.kutu >= tekrarKutuSayisi) {
      yeni.remove(ad);
    } else {
      final kutu = onceki.kutu + 1;
      yeni[ad] = TekrarKaydi(
        kutu: kutu,
        sonraki: _gunSonra(bugun, tekrarAraliklari[kutu - 1]),
        yanlis: onceki.yanlis,
      );
    }
    return TekrarDestesi(yeni);
  }

  /// [bugun] tekrarı gelmiş kelimeler: önce alt kutudakiler, sonra tekrarı en çok gecikenler.
  List<String> tekrariGelenler(DateTime bugun) {
    final gun = gunAnahtari(bugun);
    final gelenler =
        _kayitlar.entries
            .where((g) => g.value.sonraki.compareTo(gun) <= 0)
            .toList()
          ..sort((a, b) {
            if (a.value.kutu != b.value.kutu) {
              return a.value.kutu.compareTo(b.value.kutu);
            }
            final fark = a.value.sonraki.compareTo(b.value.sonraki);
            return fark != 0 ? fark : a.key.compareTo(b.key);
          });
    return [for (final g in gelenler) g.key];
  }

  /// Destedeki bütün kelimeler: önce [bugun] tekrarı gelenler ([tekrariGelenler] sırasıyla),
  /// sonra ötekiler (tekrarı yakın olan önce).
  List<String> hepsi(DateTime bugun) {
    final gelenler = tekrariGelenler(bugun);
    final gelenKumesi = gelenler.toSet();
    final kalanlar =
        _kayitlar.entries.where((g) => !gelenKumesi.contains(g.key)).toList()
          ..sort((a, b) {
            final fark = a.value.sonraki.compareTo(b.value.sonraki);
            return fark != 0 ? fark : a.key.compareTo(b.key);
          });
    return [...gelenler, for (final g in kalanlar) g.key];
  }

  /// En çok bilinemeyen [adet] kelime (Nova'nın tavsiyesi için).
  List<String> enCokYanlis(int adet) {
    final sirali = _kayitlar.entries.toList()
      ..sort((a, b) {
        if (a.value.yanlis != b.value.yanlis) {
          return b.value.yanlis.compareTo(a.value.yanlis);
        }
        return a.key.compareTo(b.key);
      });
    return [for (final g in sirali.take(adet < 0 ? 0 : adet)) g.key];
  }
}
