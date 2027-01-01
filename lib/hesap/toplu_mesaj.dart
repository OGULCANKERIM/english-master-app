import 'dart:async';

import 'package:flutter/material.dart';

import 'giris_ekrani.dart';
import 'hesap_servisi.dart';
import 'mesaj_servisi.dart';

// ==========================================
// HERKESE MESAJ (eğitmen -> bütün öğrencileri)
// ==========================================

/// Aynı metin aynı öğrenciye bu süre içinde ikinci kez gönderilmez.
const Duration topluMesajTekrarSuresi = Duration(minutes: 2);

/// Toplu gönderimin sonucu. Her öğrenci tam olarak bir listede yer alır.
class TopluMesajSonucu {
  const TopluMesajSonucu({
    required this.gonderilen,
    required this.sirada,
    required this.gonderilemeyen,
    required this.atlanan,
  });

  /// Sunucunun kabul ettiği mesajların alıcıları.
  final List<Kullanici> gonderilen;

  /// Süre doldu; mesaj telefonda sırada, bağlantı gelince kendiliğinden gider.
  final List<Kullanici> sirada;

  /// Sunucu reddetti ya da hata oluştu.
  final List<Kullanici> gonderilemeyen;

  /// Aynı metin az önce gönderildiği (ya da sıraya girdiği) için yeniden gönderilmeyenler.
  final List<Kullanici> atlanan;

  int get toplam => gonderilen.length + sirada.length + gonderilemeyen.length + atlanan.length;

  bool get hepsiGitti => gonderilemeyen.isEmpty && sirada.isEmpty;

  /// Gönderilemeyenlere yapılan yeniden denemenin sonucunu ([yeni]) bu sonuca işler:
  /// daha önce ulaşanlar ve sıradakiler korunur, gönderilemeyenler [yeni]'ye göre dağılır.
  TopluMesajSonucu yenidenDenemeyle(TopluMesajSonucu yeni) => TopluMesajSonucu(
        gonderilen: [...gonderilen, ...yeni.gonderilen, ...yeni.atlanan],
        sirada: [...sirada, ...yeni.sirada],
        gonderilemeyen: yeni.gonderilemeyen,
        atlanan: atlanan,
      );

  static String _adlar(List<Kullanici> liste) => liste.map((ogrenci) => ogrenci.gorunenAd).join(', ');

  /// Kullanıcıya gösterilen özet, ör.
  /// "12 öğrenciden 11 öğrenciye gönderildi. Gönderilemeyenler: Ali."
  String get ozet {
    final ulasan = gonderilen.length + atlanan.length;
    final satirlar = <String>[
      if (ulasan == toplam)
        toplam == 1 ? 'Mesaj öğrencine gönderildi.' : 'Mesaj $toplam öğrencinin hepsine gönderildi.'
      else
        '$toplam öğrenciden $ulasan öğrenciye gönderildi.',
      if (sirada.isNotEmpty)
        'Sırada bekleyenler (bağlantı gelince kendiliğinden gider, yeniden gönderme): ${_adlar(sirada)}.',
      if (gonderilemeyen.isNotEmpty) 'Gönderilemeyenler: ${_adlar(gonderilemeyen)}.',
    ];
    return satirlar.join('\n');
  }
}

/// Eğitmenin tek yazıyla bütün öğrencilerine mesaj göndermesi.
///
/// Ortak bir duyuru belgesi yoktur: her öğrenciye kendi birebir sohbetinde ayrı mesaj
/// yazılır ([MesajServisi.gonder]). Böylece mesaj özel kalır, öğrencinin okunmamış sayacı
/// çalışır ve öğrenci aynı sohbetten yanıt verebilir.
class TopluMesaj {
  TopluMesaj._();

  static bool _suruyor = false;

  /// "egitmenId|ogrenciId" -> son gönderilen (ya da sıraya giren) metin ve zamanı.
  static final Map<String, ({String metin, DateTime zaman})> _sonGonderim = {};

  /// Testler arasında belleği temizler.
  @visibleForTesting
  static void sifirla() {
    _suruyor = false;
    _sonGonderim.clear();
  }

  /// [metin]'i [ogrenciler]'in her birine ayrı mesaj olarak gönderir ve kime ulaştığını
  /// raporlar. Bir öğrencideki hata ötekileri durdurmaz.
  ///
  /// Boş ya da [mesajUzunlukSiniri]'ndan uzun metin, boş öğrenci listesi ve süren bir
  /// gönderim varken yapılan ikinci çağrı [HesapHatasi] ile reddedilir. Aynı metin
  /// [topluMesajTekrarSuresi] içinde aynı öğrenciye yeniden gönderilmez; bu sayede
  /// "gönderilemeyenlere yeniden dene" aynı listeyle güvenle çağrılabilir.
  static Future<TopluMesajSonucu> gonder({
    required String egitmenId,
    required List<Kullanici> ogrenciler,
    required String metin,
    MesajGonderici? gonderici,
    Duration sure = gonderimBeklemeSuresi,
    DateTime Function() simdi = DateTime.now,
  }) async {
    final temiz = mesajMetniniHazirla(metin);
    if (temiz == null) throw const HesapHatasi('Mesaj boş olamaz.');
    final gorulen = <String>{};
    final alicilar = [
      for (final ogrenci in ogrenciler)
        if (ogrenci.uid.isNotEmpty && ogrenci.uid != egitmenId && gorulen.add(ogrenci.uid)) ogrenci,
    ];
    if (alicilar.isEmpty) throw const HesapHatasi('Mesaj gönderilecek öğrenci yok.');
    if (_suruyor) throw const HesapHatasi('Önceki gönderim sürüyor. Bitmesini bekle.');

    final an = simdi();
    bool azOnceGitti(Kullanici ogrenci) {
      final son = _sonGonderim['$egitmenId|${ogrenci.uid}'];
      return son != null && son.metin == temiz && an.difference(son.zaman).abs() < topluMesajTekrarSuresi;
    }

    final atlanan = alicilar.where(azOnceGitti).toList();
    final gidecek = alicilar.where((ogrenci) => !azOnceGitti(ogrenci)).toList();
    if (gidecek.isEmpty) throw const HesapHatasi('Bu mesaj az önce gönderildi. Aynı mesaj ikinci kez gönderilmedi.');

    _suruyor = true;
    try {
      final gonderilen = <Kullanici>[];
      final sirada = <Kullanici>[];
      final gonderilemeyen = <Kullanici>[];
      await Future.wait([
        for (final ogrenci in gidecek)
          () async {
            try {
              final durum = await MesajServisi.sureliGonder(
                ogrenciId: ogrenci.uid,
                egitmenId: egitmenId,
                metin: temiz,
                sure: sure,
                gonderici: gonderici,
              );
              _sonGonderim['$egitmenId|${ogrenci.uid}'] = (metin: temiz, zaman: an);
              (durum == GonderimDurumu.gonderildi ? gonderilen : sirada).add(ogrenci);
            } catch (_) {
              gonderilemeyen.add(ogrenci);
            }
          }(),
      ]);
      // Sonuç listeleri verilen sırayı korur (yanıtlar karışık sırada gelir).
      List<Kullanici> sirali(List<Kullanici> liste) => [
            for (final ogrenci in gidecek)
              if (liste.contains(ogrenci)) ogrenci,
          ];
      return TopluMesajSonucu(
        gonderilen: sirali(gonderilen),
        sirada: sirali(sirada),
        gonderilemeyen: sirali(gonderilemeyen),
        atlanan: atlanan,
      );
    } finally {
      _suruyor = false;
    }
  }
}

/// [TopluMesajSayfasi]'nı açar.
Future<void> topluMesajAc(
  BuildContext context, {
  required String egitmenId,
  required List<Kullanici> ogrenciler,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => TopluMesajSayfasi(egitmenId: egitmenId, ogrenciler: ogrenciler)),
  );
}

/// Eğitmenin bütün öğrencilerine tek mesaj yazdığı sayfa: yaz, "N öğrenciye gönderilecek"
/// onayını ver, sonucu gör.
class TopluMesajSayfasi extends StatefulWidget {
  const TopluMesajSayfasi({
    super.key,
    required this.egitmenId,
    required this.ogrenciler,
    this.gonderici,
    this.sure = gonderimBeklemeSuresi,
  });

  /// Giriş yapan eğitmenin uid'si.
  final String egitmenId;

  /// Mesajın gideceği öğrenciler (eğitmenin öğrenci listesi).
  final List<Kullanici> ogrenciler;

  /// Testte Firebase'in yerine geçer.
  final MesajGonderici? gonderici;

  final Duration sure;

  @override
  State<TopluMesajSayfasi> createState() => _TopluMesajSayfasiState();
}

class _TopluMesajSayfasiState extends State<TopluMesajSayfasi> {
  final _metin = TextEditingController();
  bool _mesgul = false;
  TopluMesajSonucu? _sonuc;

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  Future<bool> _onayIste(String metin, int adet) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (pencere) => AlertDialog(
        backgroundColor: const Color(0xFF302b63),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          adet == 1 ? '1 öğrenciye gönderilecek' : '$adet öğrenciye gönderilecek',
          style: hesapYazi(boyut: 18, kalinlik: FontWeight.w600),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Her öğrenci bu mesajı kendi sohbetinde görür; başkasının yanıtını görmez. '
                'Gönderilen mesaj geri alınamaz.',
                style: hesapYazi(boyut: 13, renk: Colors.white70),
              ),
              const SizedBox(height: 12),
              Text(metin, style: hesapYazi()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pencere).pop(false),
            child: Text('Vazgeç', style: hesapYazi(renk: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.of(pencere).pop(true),
            child: Text('Gönder', style: hesapYazi(kalinlik: FontWeight.w600)),
          ),
        ],
      ),
    );
    return onay ?? false;
  }

  Future<void> _gonder({List<Kullanici>? yalniz}) async {
    if (_mesgul) return;
    final alicilar = yalniz ?? widget.ogrenciler;
    final String? metin;
    try {
      metin = mesajMetniniHazirla(_metin.text);
    } on HesapHatasi catch (hata) {
      hesapMesaji(context, hata.mesaj);
      return;
    }
    if (metin == null) {
      hesapMesaji(context, 'Önce mesajını yaz.');
      return;
    }
    // Yeniden denemede metin ve alıcılar zaten onaylandı.
    if (yalniz == null && !await _onayIste(metin, alicilar.length)) return;
    if (!mounted) return;
    setState(() => _mesgul = true);
    try {
      final sonuc = await TopluMesaj.gonder(
        egitmenId: widget.egitmenId,
        ogrenciler: alicilar,
        metin: metin,
        gonderici: widget.gonderici,
        sure: widget.sure,
      );
      if (mounted) {
        final onceki = _sonuc;
        setState(() => _sonuc = yalniz == null || onceki == null ? sonuc : onceki.yenidenDenemeyle(sonuc));
      }
    } catch (hata) {
      if (mounted) hesapMesaji(context, HesapServisi.hataMesaji(hata));
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  Widget _sonucGorunumu(TopluMesajSonucu sonuc) {
    return HesapBilgi(
      ikon: sonuc.hepsiGitti ? Icons.check_circle_outline_rounded : Icons.info_outline_rounded,
      mesaj: sonuc.ozet,
      dugmeler: [
        if (sonuc.gonderilemeyen.isNotEmpty)
          HesapDugmesi(
            etiket: 'Gönderilemeyenlere yeniden dene',
            ikon: Icons.refresh_rounded,
            mesgul: _mesgul,
            onPressed: () => unawaited(_gonder(yalniz: sonuc.gonderilemeyen)),
          ),
        HesapDugmesi(
          etiket: 'Kapat',
          ikincil: true,
          onPressed: _mesgul ? null : () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final adet = widget.ogrenciler.length;
    final sonuc = _sonuc;
    final Widget govde;
    if (adet == 0) {
      govde = const HesapBilgi(
        ikon: Icons.group_off_rounded,
        mesaj: 'Henüz öğrencin yok.\nSeni eğitmeni olarak seçen öğrencilere buradan toplu mesaj yazabilirsin.',
      );
    } else if (sonuc != null) {
      govde = _sonucGorunumu(sonuc);
    } else {
      govde = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              adet == 1
                  ? 'Mesaj 1 öğrencine, kendi sohbetinde gönderilir.'
                  : 'Mesaj $adet öğrencinin her birine, kendi sohbetinde ayrı ayrı gönderilir.',
              style: hesapYazi(renk: Colors.white70),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _metin,
              enabled: !_mesgul,
              style: hesapYazi(boyut: 15),
              minLines: 4,
              maxLines: 10,
              maxLength: mesajUzunlukSiniri,
              textCapitalization: TextCapitalization.sentences,
              decoration: hesapAlanDekoru('Mesajın', yardim: 'Ders bağlantısı (Meet, Zoom) da yazabilirsin.'),
            ),
            const SizedBox(height: 14),
            HesapDugmesi(
              etiket: 'Herkese gönder',
              ikon: Icons.campaign_rounded,
              mesgul: _mesgul,
              onPressed: () => unawaited(_gonder()),
            ),
          ],
        ),
      );
    }
    return HesapSayfasi(baslik: 'Herkese mesaj', child: govde);
  }
}
