import 'dart:async';

import 'package:flutter/material.dart';

import '../core/ilerleme.dart';
import 'hesap_servisi.dart';
import 'ilerleme_servisi.dart';

// ==========================================
// İLERLEME ÖZETİ (öğrencinin kendi özeti; ana menü için)
// ==========================================

/// Özetin tek satırlık dökümü: yalnızca yapılmış olanlar, " · " ile ayrılır
/// ("42 kelime · Test 8/10 · 3 okuma"). Hiç etkinlik yoksa boş metin.
String ilerlemeSatiri(Ilerleme ozet) => [
      if (ozet.kelimeSayisi > 0) '${ozet.kelimeSayisi} kelime',
      if (ozet.testSayisi > 0) 'Test ${ozet.testSonPuan}/${ozet.testSonToplam}',
      if (ozet.okumaSayisi > 0) '${ozet.okumaSayisi} okuma',
      if (ozet.konusmaSohbet > 0)
        '${ozet.konusmaSohbet} sohbet'
      else if (ozet.konusmaMesaj > 0)
        '${ozet.konusmaMesaj} konuşma mesajı',
      if (ozet.eslestirmeSayisi > 0) '${ozet.eslestirmeSayisi} eşleştirme',
    ].join(' · ');

/// Şeridin yanında duran yazı: "Son 14 günde 5 gün çalıştın" / "... çalıştı".
String aktifGunMetni(int aktifGun, {bool ikinciKisi = true}) =>
    'Son $ilerlemeGunSayisi günde $aktifGun gün ${ikinciKisi ? 'çalıştın' : 'çalıştı'}';

/// Son 14 günün şeridi: her gün bir çubuk, soldan sağa eskiden bugüne. Çubuklar genişliği
/// paylaşır; dar ekranda taşmaz. Ekran okuyucuya gizlidir: aynı bilgi yanındaki [aktifGunMetni]
/// yazısında okunur.
class EtkinlikSeridi extends StatelessWidget {
  const EtkinlikSeridi({
    super.key,
    required this.gunler,
    required this.aktifRenk,
    required this.pasifRenk,
    this.yukseklik = 10,
  });

  /// [etkinlikSeridi]'nin döndürdüğü liste: ilk öge en eski gün, son öge bugün.
  final List<bool> gunler;
  final Color aktifRenk;
  final Color pasifRenk;
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < gunler.length; i++)
            Expanded(
              child: Container(
                height: yukseklik,
                margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                decoration: BoxDecoration(
                  color: gunler[i] ? aktifRenk : pasifRenk,
                  borderRadius: BorderRadius.circular(yukseklik / 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kullanıcının kendi ilerleme özeti: son 14 günün şeridi ve tek satırlık döküm. Küçük bir karttır;
/// seçili temanın renklerini kullanır ve dar ekranda taşmaz. Giriş yapılmamışsa telefondaki
/// (misafir) kayıtla çalışır; giriş yapılmışsa [IlerlemeServisi] belgeyle eşitlemeyi kendisi yapar.
///
/// Oturumu kendisi dinler: giriş, çıkış ya da hesap değişiminde o kimliğin özetini yeniden
/// yükler. Ekranda kalan kart önceki hesabın sayılarını göstermeyi sürdürmez; kartı kuran ekranın
/// kimliğe göre anahtar vermesi gerekmez.
class IlerlemeOzeti extends StatefulWidget {
  const IlerlemeOzeti({super.key, this.servis, this.saat, this.onTap, this.oturum});

  /// Testte sahte servis vermek içindir; verilmezse [IlerlemeServisi.varsayilan] kullanılır.
  final IlerlemeServisi? servis;

  /// Testte "bugün"ü sabitlemek içindir.
  final DateTime Function()? saat;

  /// Karta dokununca çalışır (isteğe bağlı).
  final VoidCallback? onTap;

  /// Oturumdaki kullanıcının kimliğini (giriş yoksa null) duyuran akış. Testte sahte akış vermek
  /// içindir; verilmezse [HesapServisi.oturumuIzle] kullanılır.
  final Stream<String?>? oturum;

  @override
  State<IlerlemeOzeti> createState() => _IlerlemeOzetiState();
}

class _IlerlemeOzetiState extends State<IlerlemeOzeti> {
  IlerlemeServisi get _servis => widget.servis ?? IlerlemeServisi.varsayilan;

  StreamSubscription<String?>? _oturumAboneligi;

  @override
  void initState() {
    super.initState();
    unawaited(_servis.yukle());
    _oturumuDinle();
  }

  @override
  void didUpdateWidget(IlerlemeOzeti eski) {
    super.didUpdateWidget(eski);
    if (widget.servis != eski.servis) unawaited(_servis.yukle());
    if (widget.oturum != eski.oturum) _oturumuDinle();
  }

  @override
  void dispose() {
    unawaited(_oturumAboneligi?.cancel());
    super.dispose();
  }

  /// Her oturum değişiminde (giriş, çıkış, başka hesap) o kimliğin özetini yükletir. Firebase
  /// yoksa ya da akış hata verirse sessizce geçilir; kart telefondaki kayıtla çalışmayı sürdürür.
  void _oturumuDinle() {
    unawaited(_oturumAboneligi?.cancel());
    _oturumAboneligi = null;
    try {
      _oturumAboneligi = (widget.oturum ?? HesapServisi.oturumuIzle()).listen(
        (_) => unawaited(_servis.yukle()),
        onError: (Object e) => debugPrint('Oturum izlenemedi: $e'),
      );
    } catch (e) {
      debugPrint('Oturum izlenemedi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final koyu = theme.brightness == Brightness.dark;
    final Color yazi = theme.textTheme.bodyLarge?.color ?? theme.colorScheme.onSurface;
    return ValueListenableBuilder<Ilerleme>(
      valueListenable: _servis.ozet,
      builder: (context, ozet, _) {
        final bugun = (widget.saat ?? DateTime.now)();
        final satir = ilerlemeSatiri(ozet);
        final kart = Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.primaryColor.withValues(alpha: koyu ? 0.3 : 0.12)),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withValues(alpha: koyu ? 0.3 : 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.insights_rounded, color: theme.primaryColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ozet.bosMu ? 'İlerlemen' : aktifGunMetni(ozet.aktifGunSayisi(bugun)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: yazi, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              EtkinlikSeridi(
                gunler: etkinlikSeridi(ozet.gunler, bugun),
                aktifRenk: theme.primaryColor,
                pasifRenk: yazi.withValues(alpha: 0.16),
              ),
              const SizedBox(height: 10),
              Text(
                ozet.bosMu
                    ? 'Henüz etkinlik yok. Bir modülde çalışınca ilerlemen burada görünür.'
                    : (satir.isEmpty ? 'Çalışmaya devam et.' : satir),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: yazi, fontSize: 13, height: 1.3),
              ),
            ],
          ),
        );
        final onTap = widget.onTap;
        if (onTap == null) return kart;
        return Semantics(
          button: true,
          child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: kart),
        );
      },
    );
  }
}
