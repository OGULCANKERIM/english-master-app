import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../hesap/hesap_servisi.dart';

// ==========================================
// İLK ADIMLAR (ana menüdeki yönlendirme kartı)
// ==========================================

/// Ana menünün yeni kullanıcıya gösterdiği sıradaki adım.
enum IlkAdim {
  /// Giriş yapılmamış: giriş yapmayı önerir (giriş zorunlu değildir).
  girisYap,

  /// Giriş yapmış öğrencinin eğitmeni yok: eğitmen seçmeye götürür.
  egitmenSec,

  /// Eğitmen hesabı: öğrencilerin onu nasıl seçeceğini anlatır.
  egitmenBilgisi,
}

/// Duruma göre gösterilecek adım; gösterilecek bir şey yoksa null.
///
/// [rol] null ise profil henüz gelmemiştir: giriş yapılmışsa kart gösterilmez (rol bilinmeden
/// öğrenciye eğitmen kartı, eğitmene öğrenci kartı çıkmasın). Eğitmeni olan öğrenciye kart yoktur.
/// [kapatilanlar] bu kimliğin kapattığı adımlardır; kapatılan adım geri gelmez.
IlkAdim? ilkAdim({
  required bool girisli,
  required String? rol,
  required String? egitmenId,
  Set<IlkAdim> kapatilanlar = const <IlkAdim>{},
}) {
  final IlkAdim? adim;
  if (!girisli) {
    adim = IlkAdim.girisYap;
  } else if (rol == null) {
    adim = null;
  } else if (rol == rolEgitmen) {
    adim = IlkAdim.egitmenBilgisi;
  } else {
    adim = (egitmenId == null || egitmenId.trim().isEmpty) ? IlkAdim.egitmenSec : null;
  }
  return kapatilanlar.contains(adim) ? null : adim;
}

/// Kapatılan adımların telefonda tutulduğu liste (SharedPreferences).
const String kapatilanIlkAdimlarAnahtari = 'kapatilan_ilk_adimlar';

/// Bir adımın kapatıldığını gösteren kayıt. Giriş önerisi telefona, öteki ikisi hesaba bağlıdır:
/// aynı telefonda başka bir hesap kendi kartını görür.
String ilkAdimKaydi(IlkAdim adim, String? uid) => adim == IlkAdim.girisYap ? adim.name : '${adim.name}:${uid ?? ''}';

/// [kayitlar] içinden [uid] kimliğinin kapattığı adımlar.
Set<IlkAdim> kapatilanIlkAdimlar(Iterable<String> kayitlar, String? uid) {
  final kume = kayitlar.toSet();
  return {
    for (final adim in IlkAdim.values)
      if (kume.contains(ilkAdimKaydi(adim, uid))) adim,
  };
}

/// Kartın yazıları. [tekEgitmenAdi] yalnızca [IlkAdim.egitmenSec] içindir: sistemde tek eğitmen
/// varsa onun adı verilir ve kart doğrudan onu önerir.
({String baslik, String aciklama, String dugme}) ilkAdimMetni(IlkAdim adim, {String? tekEgitmenAdi}) {
  switch (adim) {
    case IlkAdim.girisYap:
      return (
        baslik: 'Giriş yap',
        aciklama: 'Eğitmeninle mesajlaşmak ve ilerlemeni göstermek için giriş yap. '
            'Giriş yapmadan da çalışabilirsin.',
        dugme: 'Giriş yap ya da kayıt ol',
      );
    case IlkAdim.egitmenSec:
      final ad = tekEgitmenAdi?.trim() ?? '';
      if (ad.isEmpty) {
        return (
          baslik: 'Eğitmenini seç',
          aciklama: 'Bir eğitmen seçince ona mesaj yazabilirsin; o da ilerleme özetini görür.',
          dugme: 'Eğitmenleri gör',
        );
      }
      return (
        baslik: 'Eğitmenini seç',
        aciklama: 'Eğitmen: $ad. Seçince ona mesaj yazabilirsin; o da ilerleme özetini görür.',
        dugme: '$ad adlı eğitmeni seç',
      );
    case IlkAdim.egitmenBilgisi:
      return (
        baslik: 'Eğitmen hesabın hazır',
        aciklama: 'Öğrencilerin ana menüdeki My Tutor kartından seni eğitmen olarak seçecek. '
            'Seçenler My Students kartında görünür.',
        dugme: 'Tanıtımını yaz',
      );
  }
}

/// [akis]'ın ilk değerini döndürür ve aboneliği kapatır; [sure] içinde değer gelmezse de kapatıp
/// [TimeoutException] atar. Firestore dinleyicisi tek okumadan sonra açık kalmasın diye kullanılır.
Future<T> ilkDeger<T>(Stream<T> akis, {Duration sure = const Duration(seconds: 10)}) {
  final tamam = Completer<T>();
  final abonelik = akis.listen(
    (deger) {
      if (!tamam.isCompleted) tamam.complete(deger);
    },
    onError: (Object hata, StackTrace iz) {
      if (!tamam.isCompleted) tamam.completeError(hata, iz);
    },
    onDone: () {
      if (!tamam.isCompleted) tamam.completeError(StateError('Akış değer vermeden kapandı.'));
    },
  );
  return tamam.future.timeout(sure).whenComplete(() => unawaited(abonelik.cancel()));
}

/// Ana menüdeki, duruma göre tek adım gösteren kapatılabilir küçük kart. Gösterilecek adım yoksa
/// yer kaplamaz. Kapatılan adım telefona yazılır ve geri gelmez.
///
/// Firestore'a yalnızca bir durumda gider: eğitmeni olmayan öğrenciye kart görünürken eğitmen
/// listesi hesap başına BİR KEZ okunur (tek eğitmen varsa doğrudan o önerilsin diye); dinleyici
/// açık bırakılmaz.
class IlkAdimlarKarti extends StatefulWidget {
  const IlkAdimlarKarti({
    super.key,
    required this.hazir,
    required this.uid,
    required this.profil,
    required this.onAc,
    this.egitmenleriOku,
  });

  /// Oturum durumu biliniyor ve hesap özellikleri bu platformda var mı. False iken kart çizilmez
  /// (açılışta oturum gelmeden "giriş yap" kartı bir an görünüp kaybolmasın).
  final bool hazir;

  /// Oturumdaki hesap; giriş yoksa null.
  final String? uid;

  /// Oturumdaki hesabın profili; henüz gelmediyse null.
  final Kullanici? profil;

  /// Karttaki düğmeye basıldı. [tekEgitmen] yalnızca [IlkAdim.egitmenSec] adımında ve sistemde
  /// tek eğitmen bulunduysa doludur.
  final void Function(IlkAdim adim, Kullanici? tekEgitmen) onAc;

  /// Eğitmen listesini bir kez okur. Testte Firebase'in yerine geçer; verilmezse
  /// [HesapServisi.egitmenleriIzle] akışının ilk değeri alınır.
  final Future<List<Kullanici>> Function()? egitmenleriOku;

  @override
  State<IlkAdimlarKarti> createState() => _IlkAdimlarKartiState();
}

class _IlkAdimlarKartiState extends State<IlkAdimlarKarti> {
  // Kapatılanlar okunana kadar kart çizilmez (kapatılmış kart bir an görünüp kaybolmasın).
  Set<String>? _kayitlar;

  // Eğitmen listesi hangi hesap için okundu; aynı hesap için yeniden okunmaz.
  String? _egitmenOkunanUid;
  Kullanici? _tekEgitmen;

  @override
  void initState() {
    super.initState();
    unawaited(_kayitlariOku());
  }

  @override
  void didUpdateWidget(IlkAdimlarKarti eski) {
    super.didUpdateWidget(eski);
    _tekEgitmeniAra();
  }

  IlkAdim? get _adim {
    final kayitlar = _kayitlar;
    if (!widget.hazir || kayitlar == null) return null;
    return ilkAdim(
      girisli: widget.uid != null,
      rol: widget.profil?.rol,
      egitmenId: widget.profil?.egitmenId,
      kapatilanlar: kapatilanIlkAdimlar(kayitlar, widget.uid),
    );
  }

  Future<void> _kayitlariOku() async {
    var kayitlar = <String>{};
    try {
      kayitlar = {...?(await SharedPreferences.getInstance()).getStringList(kapatilanIlkAdimlarAnahtari)};
    } catch (e) {
      if (kDebugMode) debugPrint('Kapatılan ilk adımlar okunamadı: $e');
    }
    if (!mounted) return;
    setState(() => _kayitlar = {...kayitlar, ...?_kayitlar});
    _tekEgitmeniAra();
  }

  Future<void> _kapat(IlkAdim adim) async {
    final yeni = {...?_kayitlar, ilkAdimKaydi(adim, widget.uid)};
    setState(() => _kayitlar = yeni);
    try {
      await (await SharedPreferences.getInstance()).setStringList(kapatilanIlkAdimlarAnahtari, yeni.toList());
    } catch (e) {
      if (kDebugMode) debugPrint('Kapatılan ilk adım kaydedilemedi: $e');
    }
  }

  /// "Eğitmenini seç" kartı görünüyorsa eğitmen listesini bu hesap için bir kez okur.
  void _tekEgitmeniAra() {
    final uid = widget.uid;
    if (uid == null || _egitmenOkunanUid == uid || _adim != IlkAdim.egitmenSec) return;
    _egitmenOkunanUid = uid;
    _tekEgitmen = null;
    unawaited(_egitmenleriOku(uid));
  }

  Future<void> _egitmenleriOku(String uid) async {
    try {
      final oku = widget.egitmenleriOku ?? () => ilkDeger(HesapServisi.egitmenleriIzle());
      final egitmenler = await oku();
      if (!mounted || widget.uid != uid || egitmenler.length != 1) return;
      setState(() => _tekEgitmen = egitmenler.single);
    } catch (e) {
      // Okunamazsa kart genel metniyle kalır ve eğitmen listesine götürür.
      if (kDebugMode) debugPrint('Eğitmen listesi okunamadı: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final adim = _adim;
    if (adim == null) return const SizedBox.shrink();
    final tekEgitmen = adim == IlkAdim.egitmenSec && _egitmenOkunanUid == widget.uid ? _tekEgitmen : null;
    final metin = ilkAdimMetni(adim, tekEgitmenAdi: tekEgitmen?.ad);

    final theme = Theme.of(context);
    final koyu = theme.brightness == Brightness.dark;
    final Color yazi = theme.textTheme.bodyLarge?.color ?? theme.colorScheme.onSurface;
    final IconData ikon = switch (adim) {
      IlkAdim.girisYap => Icons.login_rounded,
      IlkAdim.egitmenSec => Icons.how_to_reg_rounded,
      IlkAdim.egitmenBilgisi => Icons.school_rounded,
    };
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.fromLTRB(16, 12, 0, 4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.primaryColor.withValues(alpha: koyu ? 0.5 : 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(ikon, color: theme.primaryColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  metin.baslik,
                  style: GoogleFonts.poppins(color: yazi, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  metin.aciklama,
                  style: GoogleFonts.poppins(color: yazi, fontSize: 13, height: 1.3),
                ),
                TextButton(
                  onPressed: () => widget.onAc(adim, tekEgitmen),
                  style: TextButton.styleFrom(
                    foregroundColor: yazi,
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size(0, 44),
                  ),
                  child: Text(
                    metin.dugme,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Kartı kapat',
            icon: Icon(Icons.close_rounded, color: yazi.withValues(alpha: 0.6), size: 20),
            onPressed: () => unawaited(_kapat(adim)),
          ),
        ],
      ),
    );
  }
}
