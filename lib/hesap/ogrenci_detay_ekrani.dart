import 'package:flutter/material.dart';

import '../core/ilerleme.dart';
import 'giris_ekrani.dart';
import 'hesap_servisi.dart';
import 'ilerleme_ozeti.dart';

// ==========================================
// ÖĞRENCİ DETAYI (eğitmenin bir öğrencisine baktığı ekran)
// ==========================================

/// Son etkinlik satırı: "3 gün önce · Kelime testi"; hiç etkinlik yoksa "Henüz etkinlik yok".
String sonEtkinlikMetni(Ilerleme ozet, DateTime simdi) {
  final zaman = ozet.sonEtkinlik;
  if (zaman == null) return 'Henüz etkinlik yok';
  final tur = ozet.sonEtkinlikTuru;
  final goreli = goreliZaman(zaman, simdi);
  return tur == null ? goreli : '$goreli · ${tur.ad}';
}

/// Eğitmenin, kendisini seçmiş bir öğrencinin ilerleme özetine baktığı ekran.
///
/// Özet öğrencinin `users/{uid}` belgesindeki `ilerleme` alanından okunur; kurallar bu belgeyi
/// yalnızca öğrencinin kendisine ve seçtiği eğitmene açar. Ekran belgeyi canlı dinler: öğrenci
/// eğitmeni bırakırsa dinleme reddedilir ve son bilinen özet bir notla birlikte kalır.
class OgrenciDetayEkrani extends StatefulWidget {
  const OgrenciDetayEkrani({
    super.key,
    required this.ogrenci,
    this.akis,
    this.saat,
    this.eylemler = const [],
  });

  /// Listeden gelen son bilinen öğrenci; canlı veri gelene kadar ve gelmezse bu gösterilir.
  final Kullanici ogrenci;

  /// Testte sahte akış vermek içindir; verilmezse [HesapServisi.kullaniciyiIzle] dinlenir.
  final Stream<Kullanici?>? akis;

  /// Testte "şimdi"yi sabitlemek içindir.
  final DateTime Function()? saat;

  /// Özetin altında gösterilecek düğmeler (ör. "Mesaj yaz"); ekranı açan yer verir.
  final List<Widget> eylemler;

  @override
  State<OgrenciDetayEkrani> createState() => _OgrenciDetayEkraniState();
}

class _OgrenciDetayEkraniState extends State<OgrenciDetayEkrani> {
  late Stream<Kullanici?> _akis = _akisiKur();

  Stream<Kullanici?> _akisiKur() {
    final verilen = widget.akis;
    if (verilen != null) return verilen;
    try {
      return HesapServisi.kullaniciyiIzle(widget.ogrenci.uid);
    } catch (_) {
      // Firebase ya da giriş yok: listeden gelen son bilinen hâl gösterilir.
      return const Stream<Kullanici?>.empty();
    }
  }

  @override
  void didUpdateWidget(OgrenciDetayEkrani eski) {
    super.didUpdateWidget(eski);
    if (widget.akis != eski.akis || widget.ogrenci.uid != eski.ogrenci.uid) _akis = _akisiKur();
  }

  @override
  Widget build(BuildContext context) {
    return HesapSayfasi(
      baslik: widget.ogrenci.gorunenAd,
      child: StreamBuilder<Kullanici?>(
        stream: _akis,
        builder: (context, anlik) {
          final ogrenci = anlik.data ?? widget.ogrenci;
          final ozet = ogrenci.ilerleme;
          final simdi = (widget.saat ?? DateTime.now)();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            children: [
              _Kimlik(ogrenci: ogrenci),
              if (anlik.hasError) ...[
                const SizedBox(height: 12),
                const _Not(
                  ikon: Icons.cloud_off_rounded,
                  metin: 'Güncel bilgi alınamadı; son bilinen özet gösteriliyor. İnternet bağlantın olmayabilir '
                      'ya da öğrenci seni eğitmeni olarak bırakmış olabilir.',
                ),
              ],
              const SizedBox(height: 12),
              _SonEtkinlik(ozet: ozet, simdi: simdi),
              const SizedBox(height: 12),
              if (ozet.bosMu)
                const _Not(
                  ikon: Icons.info_outline_rounded,
                  metin: 'Öğrencinin çalışması burada görünmüyorsa uygulamayı güncellemesi gerekebilir. '
                      'Özet yalnızca öğrenci hesabına giriş yapmışken çalıştığında kaydedilir.',
                )
              else ...[
                for (final kart in _modulKartlari(ozet)) ...[kart, const SizedBox(height: 12)],
                Text(
                  'Özet, öğrenci çalıştıkça birkaç dakikada bir güncellenir. Yalnızca sayılar ve puanlar '
                  'görünür; konuşmaların ve okumaların içeriği kaydedilmez.',
                  style: hesapYazi(boyut: 12, renk: Colors.white60),
                ),
              ],
              for (final eylem in widget.eylemler) ...[const SizedBox(height: 14), eylem],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _modulKartlari(Ilerleme ozet) {
    final ortalama = ozet.okumaOrtalamasi;
    return [
      _ModulKarti(
        ikon: Icons.school_rounded,
        baslik: EtkinlikTuru.test.ad,
        satirlar: ozet.testSayisi == 0
            ? const ['Henüz test çözmedi']
            : [
                '${ozet.testSayisi} test çözdü',
                'Son test: ${ozet.testSonPuan} / ${ozet.testSonToplam}'
                    '${ozet.testSeviye.isEmpty ? '' : ' (${ozet.testSeviye})'}',
                'En iyi sonuç: %${ozet.testEnIyi}',
              ],
      ),
      _ModulKarti(
        ikon: Icons.style_rounded,
        baslik: EtkinlikTuru.kelime.ad,
        satirlar: [ozet.kelimeSayisi == 0 ? 'Henüz kelime işaretlemedi' : '${ozet.kelimeSayisi} kelime öğrendi'],
      ),
      _ModulKarti(
        ikon: Icons.extension_rounded,
        baslik: EtkinlikTuru.eslestirme.ad,
        satirlar: [ozet.eslestirmeSayisi == 0 ? 'Henüz oynamadı' : '${ozet.eslestirmeSayisi} tur tamamladı'],
      ),
      _ModulKarti(
        ikon: Icons.menu_book_rounded,
        baslik: EtkinlikTuru.okuma.ad,
        satirlar: [
          if (ortalama == null && ozet.anlamaToplam == 0) 'Henüz okuma yapmadı',
          if (ortalama != null) ...[
            '${ozet.okumaSayisi} okuma değerlendirildi',
            'Son puan: ${ozet.okumaSonPuan} · Ortalama: $ortalama',
          ],
          if (ozet.anlamaToplam > 0) 'Anlama soruları: ${ozet.anlamaToplam} sorudan ${ozet.anlamaDogru} doğru',
        ],
      ),
      _ModulKarti(
        ikon: Icons.record_voice_over_rounded,
        baslik: EtkinlikTuru.konusma.ad,
        satirlar: ozet.konusmaMesaj == 0 && ozet.konusmaSohbet == 0
            ? const ['Henüz konuşma yapmadı']
            : ['${ozet.konusmaSohbet} sohbet · ${ozet.konusmaMesaj} mesaj'],
      ),
    ];
  }
}

class _Kimlik extends StatelessWidget {
  const _Kimlik({required this.ogrenci});

  final Kullanici ogrenci;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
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
                Text(ogrenci.gorunenAd, style: hesapYazi(boyut: 16, kalinlik: FontWeight.w600)),
                Text('Seviye: ${ogrenci.seviye}', style: hesapYazi(boyut: 13, renk: Colors.lightBlueAccent)),
                if (ogrenci.hedef.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Hedef: ${ogrenci.hedef}', style: hesapYazi(boyut: 13, renk: Colors.white70)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SonEtkinlik extends StatelessWidget {
  const _SonEtkinlik({required this.ozet, required this.simdi});

  final Ilerleme ozet;
  final DateTime simdi;

  @override
  Widget build(BuildContext context) {
    final aktifGun = aktifGunMetni(ozet.aktifGunSayisi(simdi), ikinciKisi: false);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: hesapKartDekoru(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Son etkinlik', style: hesapYazi(boyut: 13, renk: Colors.white70)),
          Text(sonEtkinlikMetni(ozet, simdi), style: hesapYazi(boyut: 16, kalinlik: FontWeight.w600)),
          const SizedBox(height: 14),
          EtkinlikSeridi(
            gunler: etkinlikSeridi(ozet.gunler, simdi),
            aktifRenk: Colors.lightBlueAccent,
            pasifRenk: Colors.white.withValues(alpha: 0.14),
            yukseklik: 12,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Text('13 gün önce', style: hesapYazi(boyut: 11, renk: Colors.white60))),
              Text('bugün', style: hesapYazi(boyut: 11, renk: Colors.white60)),
            ],
          ),
          const SizedBox(height: 8),
          Text(aktifGun, style: hesapYazi(boyut: 13, renk: Colors.white70)),
          // Günlük hedef ve seri: öğrencinin ana menüde gördüğü satırın eğitmen biçimi.
          if (!ozet.bosMu) ...[
            const SizedBox(height: 4),
            Text(gunlukHedefSatiri(ozet, simdi, ikinciKisi: false), style: hesapYazi(boyut: 13, renk: Colors.white70)),
          ],
        ],
      ),
    );
  }
}

class _ModulKarti extends StatelessWidget {
  const _ModulKarti({required this.ikon, required this.baslik, required this.satirlar});

  final IconData ikon;
  final String baslik;
  final List<String> satirlar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: hesapKartDekoru(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(ikon, color: Colors.lightBlueAccent, size: 26)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: hesapYazi(boyut: 15, kalinlik: FontWeight.w600)),
                for (final satir in satirlar) Text(satir, style: hesapYazi(boyut: 13, renk: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Not extends StatelessWidget {
  const _Not({required this.ikon, required this.metin});

  final IconData ikon;
  final String metin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: hesapKartDekoru(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(ikon, color: Colors.white70, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Text(metin, style: hesapYazi(boyut: 13, renk: Colors.white70))),
        ],
      ),
    );
  }
}
