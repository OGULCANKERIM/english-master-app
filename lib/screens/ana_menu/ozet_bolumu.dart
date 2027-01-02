import 'package:flutter/material.dart';

import '../../core/ilerleme.dart';
import '../../hesap/hesap_servisi.dart';
import '../../hesap/ilerleme_ozeti.dart';
import '../../hesap/ilerleme_servisi.dart';

// ==========================================
// ANA MENÜDEKİ İLERLEME ÖZETİ
// ==========================================

/// Ana menüde kullanıcının kendi ilerleme özeti gösterilsin mi.
///
/// - Oturum durumu bilinmeden gösterilmez (açılışta bir an başka kimliğin kaydı görünmesin).
/// - Giriş yoksa gösterilir: telefondaki (misafir) kayıt.
/// - Giriş varsa rol bilinene kadar beklenir; eğitmen hesabında gösterilmez (özet öğrencinin
///   çalışmasını anlatır, eğitmen menüsünde yer kaplamaz).
bool ozetGosterilsinMi({required bool oturumBilindi, required String? uid, required Kullanici? profil}) {
  if (!oturumBilindi) return false;
  if (uid == null) return true;
  return profil != null && !profil.egitmenMi;
}

/// [IlerlemeOzeti] kartını, hiç etkinlik yokken yer kaplamayacak biçimde gösterir. Kart o zaman
/// da ağaçta kalır (özeti yüklemeyi ve oturumu izlemeyi o yapar), yalnızca çizilmez; ilk etkinlik
/// kaydedilince kendiliğinden görünür.
class OzetBolumu extends StatelessWidget {
  const OzetBolumu({super.key, this.servis, this.saat, this.oturum});

  /// Testte sahte servis vermek içindir; verilmezse [IlerlemeServisi.varsayilan] kullanılır.
  final IlerlemeServisi? servis;

  /// Testte "bugün"ü sabitlemek içindir.
  final DateTime Function()? saat;

  /// Testte sahte oturum akışı vermek içindir ([IlerlemeOzeti.oturum]).
  final Stream<String?>? oturum;

  @override
  Widget build(BuildContext context) {
    final servis = this.servis ?? IlerlemeServisi.varsayilan;
    return ValueListenableBuilder<Ilerleme>(
      valueListenable: servis.ozet,
      builder: (context, ozet, kart) => Offstage(offstage: ozet.bosMu, child: kart),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 15),
        child: IlerlemeOzeti(servis: servis, saat: saat, oturum: oturum),
      ),
    );
  }
}
