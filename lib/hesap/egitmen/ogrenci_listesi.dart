import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ilerleme.dart';
import '../giris_ekrani.dart';
import '../hesap_servisi.dart';
import '../mesaj_rozeti.dart';
import '../mesaj_servisi.dart';
import '../ogrenci_detay_ekrani.dart';
import '../sohbet_ekrani.dart';
import '../toplu_mesaj.dart';

// ==========================================
// EĞİTMEN PANELİ: TEK ÖĞRENCİ LİSTESİ
// ==========================================

// ---------------------------------------------------------------- Saf mantık

/// Türk alfabesinin sırası; q, w ve x Latin alfabesindeki yerlerinde durur.
const String _turkAlfabesi = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Harfi karşılaştırma için küçültür: "I" -> "ı", "İ" -> "i"; şapkalı harfler şapkasız sayılır.
String _turkceKucuk(String harf) {
  switch (harf) {
    case 'I':
      return 'ı';
    case 'İ':
      return 'i';
    case 'â' || 'Â':
      return 'a';
    case 'î' || 'Î':
      return 'i';
    case 'û' || 'Û':
      return 'u';
  }
  return harf.toLowerCase();
}

/// Harfin sıra değeri. Alfabedeki harfler alfabe sırasıyla, 'a' ile 'z'nin durduğu yerde;
/// öbür karakterler (rakam, boşluk, emoji) kendi kod değerleriyle sıralanır.
int _harfSirasi(int kod) {
  final sira = _turkAlfabesi.indexOf(_turkceKucuk(String.fromCharCode(kod)));
  return sira >= 0 ? 0x61 * 64 + sira : kod * 64;
}

/// İki adı Türk alfabesine göre karşılaştırır: ç c'den, ğ g'den, ı h'den, ö o'dan, ş s'den,
/// ü u'dan sonra gelir; "I" ile "ı", "İ" ile "i" aynı harftir. Büyük-küçük harf farkı yalnızca
/// adlar başka her yönden eşitse belirleyicidir. Boş ad en sona gider.
int turkceKarsilastir(String a, String b) {
  final sol = a.trim(), sag = b.trim();
  if (sol.isEmpty != sag.isEmpty) return sol.isEmpty ? 1 : -1;
  // "İ".toLowerCase() bazı ortamlarda "i" + birleşen nokta üretir; nokta karşılaştırmaya girmez.
  final solKodlar = sol.runes.where((kod) => kod != 0x307).toList();
  final sagKodlar = sag.runes.where((kod) => kod != 0x307).toList();
  for (var i = 0; i < solKodlar.length && i < sagKodlar.length; i++) {
    final fark = _harfSirasi(solKodlar[i]) - _harfSirasi(sagKodlar[i]);
    if (fark != 0) return fark;
  }
  final uzunluk = solKodlar.length - sagKodlar.length;
  return uzunluk != 0 ? uzunluk : sol.compareTo(sag);
}

/// Listedeki bir satır: öğrenci ve (varsa) eğitmenle sohbetinin özeti.
class OgrenciSatiri {
  const OgrenciSatiri({required this.ogrenci, this.sohbet});

  final Kullanici ogrenci;

  /// Öğrenciyle sohbet belgesi; hiç mesajlaşılmadıysa ya da sohbetler okunamadıysa null.
  final Sohbet? sohbet;

  /// Eğitmenin bu öğrenciden okunmamış mesaj sayısı.
  int get okunmamis => sohbet?.okunmamisEgitmen ?? 0;

  /// Son mesajın ya da son çalışmanın zamanı (hangisi yeniyse), milisaniye; ikisi de yoksa 0.
  int get sonHareket {
    final mesaj = sohbet?.sonZaman?.millisecondsSinceEpoch ?? 0;
    final calisma = ogrenci.ilerleme.sonZaman;
    return mesaj > calisma ? mesaj : calisma;
  }
}

/// Sıralama: okunmamış mesajı olan önce, sonra son mesajı ya da son çalışması yeni olan,
/// sonra Türk alfabesine göre ad; hepsi eşitse uid (sıra her çizimde aynı kalsın).
int ogrenciSatiriKarsilastir(OgrenciSatiri a, OgrenciSatiri b) {
  final aYeni = a.okunmamis > 0, bYeni = b.okunmamis > 0;
  if (aYeni != bYeni) return aYeni ? -1 : 1;
  final hareket = b.sonHareket.compareTo(a.sonHareket);
  if (hareket != 0) return hareket;
  final ad = turkceKarsilastir(a.ogrenci.ad, b.ogrenci.ad);
  return ad != 0 ? ad : a.ogrenci.uid.compareTo(b.ogrenci.uid);
}

/// Öğrencileri sohbetleriyle eşleştirip [ogrenciSatiriKarsilastir] ile sıralar. Yalnızca
/// [egitmenId] ile olan sohbetler eşleşir; listede olmayan (eğitmeni bırakmış) öğrencinin
/// sohbeti yok sayılır.
List<OgrenciSatiri> ogrenciSatirlari(
  List<Kullanici> ogrenciler,
  List<Sohbet> sohbetler, {
  required String egitmenId,
}) {
  final sohbetHaritasi = <String, Sohbet>{
    for (final sohbet in sohbetler)
      if (sohbet.egitmenId == egitmenId) sohbet.ogrenciId: sohbet,
  };
  return [
    for (final ogrenci in ogrenciler)
      OgrenciSatiri(ogrenci: ogrenci, sohbet: sohbetHaritasi[ogrenci.uid]),
  ]..sort(ogrenciSatiriKarsilastir);
}

/// Karttaki son mesaj satırı: tek satıra indirilmiş özet; eğitmenin kendi mesajı "Sen: " ile
/// başlar. Hiç mesaj yoksa "Henüz mesaj yok".
String sonMesajSatiri(Sohbet? sohbet, {required String egitmenId}) {
  final ozet = (sohbet?.sonMesaj ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (sohbet == null || ozet.isEmpty) return 'Henüz mesaj yok';
  return sohbet.sonGonderen == egitmenId ? 'Sen: $ozet' : ozet;
}

/// Karttaki "Son çalışma" satırı ("Son çalışma: 3 gün önce · Kelime testi").
String sonCalismaSatiri(Ilerleme ozet, DateTime simdi) =>
    'Son çalışma: ${sonEtkinlikMetni(ozet, simdi)}';

/// Hiç öğrenci yokken eğitmene ne yapacağını söyleyen açıklama.
const String ogrenciYokAciklamasi =
    'Henüz seni seçen öğrenci yok.\n'
    'Öğrencilerin uygulamada hesap açıp giriş yapsın, sonra Profilim ya da ana menüdeki '
    '"My Tutor" kartından seni eğitmen olarak seçsin. Seçen öğrenci burada görünür; ona mesaj '
    'yazabilir, çalışmasını izleyebilirsin.';

// ---------------------------------------------------------------- Bölüm

/// Sohbet ekranını kuran işlev; testte sahte veri kaynaklı bir ekran verilir.
typedef SohbetEkraniKurucu = Widget Function(Kullanici ogrenci);

/// Eğitmen Paneli'nin "Öğrencilerim" bölümü: eğitmeni seçmiş öğrencilerin tek listesi, başlıkta
/// "Herkese mesaj" düğmesi. Karta dokununca öğrencinin ilerleme özeti, karttaki mesaj düğmesine
/// dokununca sohbet açılır.
///
/// İki canlı sorgu dinler ve ikisini de ekrandan çıkınca bırakır: öğrenci listesi ve eğitmenin
/// sohbetleri. Sohbetler yalnızca en az bir öğrenci varken dinlenir. İlerleme özeti öğrenci
/// belgesinin içinde geldiği için kart başına ek okuma yapılmaz.
class OgrenciListesiBolumu extends StatefulWidget {
  const OgrenciListesiBolumu({
    super.key,
    required this.egitmenId,
    this.ogrenciAkisi,
    this.sohbetAkisi,
    this.saat,
    this.sohbetEkrani,
  });

  /// Giriş yapan eğitmenin uid'si.
  final String egitmenId;

  /// Testte sahte akış vermek içindir; verilmezse [HesapServisi.ogrencilerimiIzle] dinlenir.
  final Stream<List<Kullanici>> Function()? ogrenciAkisi;

  /// Testte sahte akış vermek içindir; verilmezse [MesajServisi.egitmenSohbetleriniIzle] dinlenir.
  final Stream<List<Sohbet>> Function()? sohbetAkisi;

  /// Testte "şimdi"yi sabitlemek içindir.
  final DateTime Function()? saat;

  /// Testte sohbet ekranını sahte kaynakla kurmak içindir.
  final SohbetEkraniKurucu? sohbetEkrani;

  @override
  State<OgrenciListesiBolumu> createState() => _OgrenciListesiBolumuState();
}

class _OgrenciListesiBolumuState extends State<OgrenciListesiBolumu> {
  StreamSubscription<List<Kullanici>>? _ogrenciAboneligi;
  StreamSubscription<List<Sohbet>>? _sohbetAboneligi;

  /// Son gelen öğrenci listesi; henüz gelmediyse null.
  List<Kullanici>? _ogrenciler;

  /// Son gelen sohbetler; gelmediyse ya da okunamadıysa boş (liste yine görünür).
  List<Sohbet> _sohbetler = const [];
  Object? _hata;

  @override
  void initState() {
    super.initState();
    _ogrencileriDinle();
  }

  @override
  void dispose() {
    unawaited(_ogrenciAboneligi?.cancel());
    unawaited(_sohbetAboneligi?.cancel());
    super.dispose();
  }

  void _ogrencileriDinle() {
    unawaited(_ogrenciAboneligi?.cancel());
    _ogrenciAboneligi = null;
    try {
      _ogrenciAboneligi =
          (widget.ogrenciAkisi ?? HesapServisi.ogrencilerimiIzle)().listen(
            (liste) {
              if (!mounted) return;
              setState(() {
                _ogrenciler = liste;
                _hata = null;
              });
              if (liste.isNotEmpty) _sohbetleriDinle();
            },
            onError: (Object hata) {
              if (mounted) setState(() => _hata = hata);
            },
          );
    } catch (hata) {
      _hata = hata;
    }
  }

  /// Sohbetleri ilk öğrenci göründüğünde bir kez dinlemeye başlar. Okunamazlarsa liste yine
  /// görünür; yalnızca son mesaj ve okunmamış sayısı eksik kalır.
  void _sohbetleriDinle() {
    if (_sohbetAboneligi != null) return;
    try {
      _sohbetAboneligi =
          (widget.sohbetAkisi ?? MesajServisi.egitmenSohbetleriniIzle)().listen(
            (liste) {
              if (mounted) setState(() => _sohbetler = liste);
            },
            onError: (Object hata) => debugPrint('Sohbetler okunamadı: $hata'),
          );
    } catch (hata) {
      debugPrint('Sohbetler okunamadı: $hata');
    }
  }

  void _tekrarDene() {
    setState(() => _hata = null);
    _ogrencileriDinle();
  }

  Widget _sohbetEkrani(Kullanici ogrenci) {
    final kurucu = widget.sohbetEkrani;
    if (kurucu != null) return kurucu(ogrenci);
    return SohbetEkrani(
      ogrenciId: ogrenci.uid,
      egitmenId: widget.egitmenId,
      karsiAd: ogrenci.gorunenAd,
      karsiSeviye: ogrenci.seviye,
    );
  }

  void _sohbetiAc(BuildContext baglam, Kullanici ogrenci) {
    unawaited(
      Navigator.of(baglam).push<void>(
        MaterialPageRoute<void>(builder: (_) => _sohbetEkrani(ogrenci)),
      ),
    );
  }

  void _detayiAc(Kullanici ogrenci) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => OgrenciDetayEkrani(
            ogrenci: ogrenci,
            saat: widget.saat,
            eylemler: [
              Builder(
                builder: (detay) => HesapDugmesi(
                  etiket: 'Mesaj yaz',
                  ikon: Icons.chat_rounded,
                  onPressed: () => _sohbetiAc(detay, ogrenci),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ogrenciler = _ogrenciler;
    final simdi = (widget.saat ?? DateTime.now)();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Dar ekranda ya da büyük yazıda düğme başlığın altına iner.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                'Öğrencilerim${ogrenciler == null ? '' : ' (${ogrenciler.length})'}',
                style: hesapYazi(boyut: 17, kalinlik: FontWeight.w600),
              ),
              TextButton.icon(
                // Öğrenci yokken pasiftir; ne yapılacağını alttaki açıklama söyler.
                onPressed: ogrenciler == null || ogrenciler.isEmpty
                    ? null
                    : () => unawaited(
                        topluMesajAc(
                          context,
                          egitmenId: widget.egitmenId,
                          ogrenciler: ogrenciler,
                        ),
                      ),
                icon: const Icon(Icons.campaign_rounded, size: 20),
                label: const Text('Herkese mesaj'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.amberAccent,
                  disabledForegroundColor: Colors.white38,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (_hata != null && ogrenciler == null)
          HesapBilgi(
            ikon: Icons.error_outline_rounded,
            mesaj: HesapServisi.hataMesaji(_hata!),
            dugmeler: [
              HesapDugmesi(
                etiket: 'Tekrar dene',
                ikon: Icons.refresh_rounded,
                onPressed: _tekrarDene,
              ),
            ],
          )
        else if (ogrenciler == null)
          const Padding(padding: EdgeInsets.all(20), child: HesapYukleniyor())
        else if (ogrenciler.isEmpty)
          const HesapBilgi(
            ikon: Icons.groups_rounded,
            mesaj: ogrenciYokAciklamasi,
          )
        else
          for (final satir in ogrenciSatirlari(
            ogrenciler,
            _sohbetler,
            egitmenId: widget.egitmenId,
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OgrenciKarti(
                key: ValueKey(satir.ogrenci.uid),
                satir: satir,
                egitmenId: widget.egitmenId,
                simdi: simdi,
                onTap: () => _detayiAc(satir.ogrenci),
                onMesaj: () => _sohbetiAc(context, satir.ogrenci),
              ),
            ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Kart

/// Listedeki öğrenci kartı: ad, seviye, son mesajın özeti ve zamanı, okunmamış rozeti ve
/// "Son çalışma" satırı. Karta dokununca [onTap], mesaj düğmesine dokununca [onMesaj] çalışır.
class OgrenciKarti extends StatelessWidget {
  const OgrenciKarti({
    super.key,
    required this.satir,
    required this.egitmenId,
    required this.simdi,
    required this.onTap,
    required this.onMesaj,
  });

  final OgrenciSatiri satir;
  final String egitmenId;
  final DateTime simdi;
  final VoidCallback onTap;
  final VoidCallback onMesaj;

  @override
  Widget build(BuildContext context) {
    final ogrenci = satir.ogrenci;
    final yeni = satir.okunmamis;
    final zaman = satir.sohbet?.sonZaman;
    final mesajEtiketi = yeni > 0
        ? '${ogrenci.gorunenAd} ile mesajlaş, ${mesajRozetiEtiketi(yeni)}'
        : '${ogrenci.gorunenAd} ile mesajlaş';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(15, 12, 6, 12),
          decoration: hesapKartDekoru(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HesapAvatari(harf: ogrenci.basHarf, boyut: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ogrenci.gorunenAd,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: hesapYazi(boyut: 16, kalinlik: FontWeight.w600),
                    ),
                    Text(
                      'Seviye: ${ogrenci.seviye}',
                      style: hesapYazi(boyut: 13, renk: Colors.lightBlueAccent),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sonMesajSatiri(satir.sohbet, egitmenId: egitmenId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hesapYazi(
                        boyut: 13,
                        renk: yeni > 0 ? Colors.white : Colors.white70,
                        kalinlik: yeni > 0 ? FontWeight.w600 : null,
                      ),
                    ),
                    if (zaman != null)
                      Text(
                        'Son mesaj: ${goreliZaman(zaman, simdi)}',
                        style: hesapYazi(boyut: 12, renk: Colors.white60),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      sonCalismaSatiri(ogrenci.ilerleme, simdi),
                      style: hesapYazi(boyut: 13, renk: Colors.white70),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: mesajEtiketi,
                onPressed: onMesaj,
                icon: Badge(
                  isLabelVisible: yeni > 0,
                  backgroundColor: Colors.redAccent,
                  textColor: Colors.white,
                  label: Text(okunmamisRozetMetni(yeni)),
                  child: Icon(
                    yeni > 0
                        ? Icons.mark_chat_unread_rounded
                        : Icons.chat_rounded,
                    color: yeni > 0 ? Colors.redAccent : Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
