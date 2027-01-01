import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/destek_bilgisi.dart';
import 'core/globals.dart';
import 'core/icerik_onbellek.dart';
import 'core/temalar.dart';
import 'core/uzak_ayar.dart';
import 'screens/acilis_ekrani.dart';

// ==========================================
// ANA GİRİŞ NOKTASI
// ==========================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Çöken ekran anlaşılır bir mesaj göstersin, yakalanmamış hatalar kaydedilsin.
  hataYakalamayiKur();
  uzakAyarlariBagla();

  await uygulamayiHazirla();

  runApp(const IngilizceUygulamam());
}

/// Remote Config'teki `icerik_adresi` değeri gelince kelime ve video listesinin adresi ona döner.
/// Boş ya da https olmayan değer yok sayılır, varsayılan adres kalır.
void uzakAyarlariBagla() {
  UzakAyar.icerikAdresiDinleyici = icerikTabanAdresiniAyarla;
}

/// Firebase'in başlaması için beklenen en uzun süre; dolarsa uygulama girişsiz açılır.
const Duration _firebaseSuresi = Duration(seconds: 15);

/// Ekranlar yalnızca dikey kullanım için tasarlandı. Tablet ve bölünmüş ekranda Android bu
/// isteği yok sayabilir; o durumda ekran eskisi gibi döner.
Future<void> ekraniDikeyeKilitle() async {
  try {
    await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  } catch (e) {
    debugPrint("Ekran yönü kilitlenemedi: $e");
  }
}

/// runApp'ten önceki hazırlık. Firebase başlatılamazsa uygulama yine açılır; hesap isteyen
/// ekranlar kendi "kullanılamıyor" mesajını gösterir. [firebaseBaslat] testte değiştirilir.
@visibleForTesting
Future<void> uygulamayiHazirla({Future<void> Function()? firebaseBaslat}) async {
  await ekraniDikeyeKilitle();

  try {
    final Future<void> Function() baslat = firebaseBaslat ?? () => Firebase.initializeApp();
    await baslat().timeout(_firebaseSuresi);
    firebaseBaslatmaHatasi = null;
  } catch (e) {
    debugPrint("Firebase Başlatılamadı: $e");
    firebaseBaslatmaHatasi = hataOzeti(e);
  }

  await favorileriYukle();
  await temaYukle();
}

class IngilizceUygulamam extends StatelessWidget {
  const IngilizceUygulamam({super.key});

  @override
  Widget build(BuildContext context) {
    // Tema değişince bütün uygulama yeniden boyanır.
    return ValueListenableBuilder<int>(
      valueListenable: appThemeNotifier,
      builder: (context, themeIndex, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'English Master',
          theme: AppThemes.themes[themeIndex.clamp(0, AppThemes.themes.length - 1)],
          home: const AcilisKapisiEkrani(),
        );
      },
    );
  }
}
