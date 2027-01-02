import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'hesap_servisi.dart';
import 'mesaj_servisi.dart';

// ==========================================
// "EĞİTMENİME GÖNDER" (öğrenci sonucunu eğitmenine mesaj olarak yollar)
// ==========================================

/// Mesajın gideceği sohbet: giriş yapan öğrenci ve seçtiği eğitmen.
class HocaHedefi {
  const HocaHedefi({required this.ogrenciId, required this.egitmenId});

  final String ogrenciId;
  final String egitmenId;
}

/// Mesajın gideceği sohbeti bulur; gönderilemeyecekse null döner.
typedef HocaHedefiBulucu = Future<HocaHedefi?> Function();

/// Giriş yapan öğrencinin seçili eğitmenini kendi profil belgesinden okur. Firebase yoksa,
/// giriş yapılmamışsa, hesap eğitmen hesabıysa ya da eğitmen seçilmemişse null döner.
Future<HocaHedefi?> hocaHedefiniBul() async {
  if (!HesapServisi.hazir || HesapServisi.uid == null) return null;
  final ben = await HesapServisi.profilimiIzle().first.timeout(const Duration(seconds: 8));
  return hocaHedefi(ben);
}

/// [profil]'den hedef sohbeti çıkarır: yalnızca eğitmen seçmiş öğrenci için dolu döner.
HocaHedefi? hocaHedefi(Kullanici? profil) {
  final egitmenId = profil?.egitmenId;
  if (profil == null || profil.egitmenMi || egitmenId == null || egitmenId == profil.uid) return null;
  return HocaHedefi(ogrenciId: profil.uid, egitmenId: egitmenId);
}

// ------------------------------------------------------------------ Mesaj metinleri
//
// Yalnızca sayı, puan ve konu adı gönderilir; konuşmanın ya da yazışmanın içeriği gönderilmez.

/// Metindeki satır sonlarını ve yinelenen boşlukları tek boşluğa indirir, [sinir]'da keser.
String _tekSatir(String metin, int sinir) {
  final temiz = metin.replaceAll(RegExp(r'\s+'), ' ').trim();
  final karakterler = temiz.characters;
  return karakterler.length <= sinir ? temiz : '${karakterler.take(sinir - 1)}…';
}

String _seviyeEki(String? seviye) {
  final temiz = seviye?.trim() ?? '';
  return temiz.isEmpty ? '' : ' Seviye: $temiz.';
}

/// Kelime testi sonucu, ör. "Kelime testi sonucum: 10 sorudan 8 doğru (%80). Seviye: B1."
String kelimeTestiMesaji({required int dogru, required int toplam, String? seviye}) {
  final soru = toplam < 0 ? 0 : toplam;
  final dogruSayisi = dogru.clamp(0, soru);
  if (soru == 0) return 'Kelime testi yaptım.${_seviyeEki(seviye)}';
  final yuzde = (dogruSayisi * 100 / soru).round();
  return 'Kelime testi sonucum: $soru sorudan $dogruSayisi doğru (%$yuzde).${_seviyeEki(seviye)}';
}

/// Okuma (sesli okuma) puanı, ör. "Okuma puanım: 85/100. Metin: The Lost Key. Seviye: B1."
/// [baslik] okunan metnin başlığıdır; verilmezse yazılmaz.
String okumaPuaniMesaji({required int puan, String? baslik, String? seviye}) {
  final temizPuan = puan.clamp(0, 100);
  final temizBaslik = _tekSatir(baslik ?? '', 80);
  final metin = temizBaslik.isEmpty ? '' : ' Metin: $temizBaslik.';
  return 'Okuma puanım: $temizPuan/100.$metin${_seviyeEki(seviye)}';
}

/// Voice Studio özeti: yalnızca konu ve tur sayısı, ör.
/// "Voice Studio'da konuşma pratiği yaptım. Konu: At the airport. 6 tur konuştum."
/// Konuşmanın içeriği gönderilmez.
String voiceStudioMesaji({required String konu, required int turSayisi, String? seviye}) {
  final temizKonu = _tekSatir(konu, 80);
  final konuEki = temizKonu.isEmpty ? '' : ' Konu: $temizKonu.';
  final tur = turSayisi < 0 ? 0 : turSayisi;
  final turEki = tur == 0 ? '' : ' $tur tur konuştum.';
  return "Voice Studio'da konuşma pratiği yaptım.$konuEki$turEki${_seviyeEki(seviye)}";
}

// ------------------------------------------------------------------ Gönderim

/// Bu oturumda eğitmene gönderilmiş (ya da sıraya girmiş) sonuçlar; aynı sonuç ikinci kez gitmez.
final Set<String> _gonderilenSonuclar = <String>{};

String _sonucAnahtari(HocaHedefi hedef, String kimlik) => '${hedef.ogrenciId}|${hedef.egitmenId}|$kimlik';

/// Testler arasında "zaten gönderildi" belleğini temizler.
@visibleForTesting
void hocamaGonderBelleginiSifirla() => _gonderilenSonuclar.clear();

/// [sonucKimligi] bu oturumda [hedef]'e gönderildi mi.
bool hocamaGonderildiMi(HocaHedefi hedef, String sonucKimligi) =>
    _gonderilenSonuclar.contains(_sonucAnahtari(hedef, sonucKimligi));

/// [metin]'i öğrencinin eğitmeniyle olan sohbetine mesaj olarak gönderir.
///
/// [sonucKimligi] aynı sonucun iki kez gönderilmesini engeller (verilmezse metnin kendisi
/// kullanılır): daha önce gönderildiyse [HesapHatasi] atar. Boş ve çok uzun metin reddedilir.
/// Süre dolarsa [GonderimDurumu.sirada] döner; mesaj bağlantı gelince gider ve sonuç
/// gönderilmiş sayılır (yeniden göndermek çift mesaj olurdu).
Future<GonderimDurumu> hocamaGonder({
  required HocaHedefi hedef,
  required String metin,
  String? sonucKimligi,
  MesajGonderici? gonderici,
  Duration sure = gonderimBeklemeSuresi,
}) async {
  final temiz = mesajMetniniHazirla(metin);
  if (temiz == null) throw const HesapHatasi('Gönderilecek bir sonuç yok.');
  final anahtar = _sonucAnahtari(hedef, sonucKimligi ?? temiz);
  // Gönderim sürerken gelen ikinci çağrı da reddedilsin diye anahtar önce eklenir.
  if (!_gonderilenSonuclar.add(anahtar)) throw const HesapHatasi('Bu sonucu eğitmenine zaten gönderdin.');
  try {
    return await MesajServisi.sureliGonder(
      ogrenciId: hedef.ogrenciId,
      egitmenId: hedef.egitmenId,
      metin: temiz,
      sure: sure,
      gonderici: gonderici,
    );
  } catch (_) {
    _gonderilenSonuclar.remove(anahtar);
    rethrow;
  }
}

/// Gönderim hatasını kullanıcıya gösterilecek Türkçe cümleye çevirir.
String hocamaGonderHatasi(Object hata) {
  if (hata is FirebaseException && hata.code == 'permission-denied') {
    return 'Gönderilemedi: eğitmenin değişmiş olabilir. Ana menüdeki "My Tutor" kartından kontrol et.';
  }
  if (hata is HesapHatasi) return hata.mesaj;
  return 'Gönderilemedi. ${HesapServisi.hataMesaji(hata)}';
}

/// Bir sonucu tek dokunuşla eğitmene mesaj olarak gönderen düğme.
///
/// Giriş yoksa, eğitmen seçilmemişse ya da hesap eğitmen hesabıysa hiçbir şey çizmez.
/// Dokununca gönderilecek metni gösterip onay ister; gönderilince pasifleşir.
/// Uygulamanın temasını kullanır; hesap ekranlarının dışındaki ekranlara konabilir.
class HocamaGonderDugmesi extends StatefulWidget {
  const HocamaGonderDugmesi({
    super.key,
    required this.metinUret,
    this.sonucKimligi,
    this.etiket = 'Eğitmenime gönder',
    this.hedefBul = hocaHedefiniBul,
    this.gonderici,
    this.sure = gonderimBeklemeSuresi,
  });

  /// Gönderilecek mesajı üretir (ör. `() => kelimeTestiMesaji(dogru: 8, toplam: 10)`).
  /// Yalnızca düğmeye dokununca çağrılır.
  final String Function() metinUret;

  /// Sonucu tanıtan değer (ör. `kelime-testi-` ile testin bitiş zamanı). Aynı kimlikle ikinci kez
  /// gönderilmez ve ekran yeniden kurulsa da düğme "gönderildi" görünür. Verilmezse
  /// üretilen metin kimlik sayılır.
  final String? sonucKimligi;

  final String etiket;

  /// Testte Firebase'in yerine geçer.
  final HocaHedefiBulucu hedefBul;

  /// Testte Firebase'in yerine geçer.
  final MesajGonderici? gonderici;

  final Duration sure;

  @override
  State<HocamaGonderDugmesi> createState() => _HocamaGonderDugmesiState();
}

class _HocamaGonderDugmesiState extends State<HocamaGonderDugmesi> {
  HocaHedefi? _hedef;
  bool _mesgul = false;
  bool _gonderildi = false;

  @override
  void initState() {
    super.initState();
    unawaited(_hedefiBul());
  }

  @override
  void didUpdateWidget(HocamaGonderDugmesi eski) {
    super.didUpdateWidget(eski);
    if (eski.sonucKimligi != widget.sonucKimligi) {
      final hedef = _hedef;
      final kimlik = widget.sonucKimligi;
      _gonderildi = hedef != null && kimlik != null && hocamaGonderildiMi(hedef, kimlik);
    }
  }

  Future<void> _hedefiBul() async {
    HocaHedefi? hedef;
    try {
      hedef = await widget.hedefBul();
    } catch (_) {
      hedef = null;
    }
    if (!mounted || hedef == null) return;
    final kimlik = widget.sonucKimligi;
    final bulunan = hedef;
    setState(() {
      _hedef = bulunan;
      _gonderildi = kimlik != null && hocamaGonderildiMi(bulunan, kimlik);
    });
  }

  Future<bool> _onayIste(String metin) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (pencere) => AlertDialog(
        title: const Text('Eğitmenine gönderilsin mi?'),
        content: SingleChildScrollView(child: Text(metin)),
        actions: [
          TextButton(onPressed: () => Navigator.of(pencere).pop(false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.of(pencere).pop(true), child: const Text('Gönder')),
        ],
      ),
    );
    return onay ?? false;
  }

  void _bildir(ScaffoldMessengerState mesajci, String mesaj) {
    // Gönderim sürerken pencere kapandıysa gösterecek yer kalmamıştır.
    if (!mesajci.mounted) return;
    mesajci
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mesaj)));
  }

  Future<void> _gonder() async {
    final hedef = _hedef;
    if (hedef == null || _mesgul || _gonderildi) return;
    final mesajci = ScaffoldMessenger.of(context);
    // Onay penceresi açıkken sonuç değişebilir; gönderilen metnin kimliği baştan sabitlenir.
    final kimlik = widget.sonucKimligi;
    final String metin;
    try {
      metin = widget.metinUret();
      if (mesajMetniniHazirla(metin) == null) throw const HesapHatasi('Gönderilecek bir sonuç yok.');
    } catch (hata) {
      _bildir(mesajci, hocamaGonderHatasi(hata));
      return;
    }
    if (!await _onayIste(metin.trim())) return;
    if (!mounted) return;
    setState(() => _mesgul = true);
    try {
      final durum = await hocamaGonder(
        hedef: hedef,
        metin: metin,
        sonucKimligi: kimlik,
        gonderici: widget.gonderici,
        sure: widget.sure,
      );
      if (mounted) {
        final simdiki = widget.sonucKimligi;
        setState(() => _gonderildi = simdiki == kimlik || (simdiki != null && hocamaGonderildiMi(hedef, simdiki)));
      }
      _bildir(
        mesajci,
        durum == GonderimDurumu.gonderildi
            ? 'Eğitmenine gönderildi.'
            : 'Bağlantı yavaş: mesaj sırada, bağlantı gelince eğitmenine gidecek.',
      );
    } catch (hata) {
      _bildir(mesajci, hocamaGonderHatasi(hata));
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hedef == null) return const SizedBox.shrink();
    final Widget ikon;
    if (_mesgul) {
      ikon = const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2));
    } else {
      ikon = Icon(_gonderildi ? Icons.check_rounded : Icons.send_rounded, size: 18);
    }
    return OutlinedButton.icon(
      onPressed: _mesgul || _gonderildi ? null : () => unawaited(_gonder()),
      icon: ikon,
      label: Text(_gonderildi ? 'Eğitmenine gönderildi' : widget.etiket),
    );
  }
}
