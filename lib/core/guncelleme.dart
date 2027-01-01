import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ayarlar.dart';
import 'uzak_ayar.dart';

/// [uzak] sürümü [yerel] sürümden yeniyse true döner ("1.10.0" > "1.9.2").
/// Boş ya da sayı olmayan sürümlerde false döner; böylece yanlış yazılmış bir
/// Remote Config değeri herkese güncelleme penceresi açmaz.
bool surumYeniMi(String uzak, String yerel) {
  List<int>? parcala(String surum) {
    final temiz = surum.trim().split('+').first;
    if (temiz.isEmpty) return null;
    final parcalar = <int>[];
    for (final parca in temiz.split('.')) {
      final sayi = int.tryParse(parca.trim());
      if (sayi == null || sayi < 0) return null;
      parcalar.add(sayi);
    }
    return parcalar;
  }

  final u = parcala(uzak);
  final y = parcala(yerel);
  if (u == null || y == null) return false;
  final uzunluk = u.length > y.length ? u.length : y.length;
  for (var i = 0; i < uzunluk; i++) {
    final a = i < u.length ? u[i] : 0;
    final b = i < y.length ? y[i] : 0;
    if (a != b) return a > b;
  }
  return false;
}

// Bu oturumda penceresi gösterilen sürüm; aynı sürüm için pencere yeniden açılmaz.
String? _gosterilenSurum;
bool _kontrolSuruyor = false;

/// Remote Config'teki `current_version` uygulamadan yeniyse güncelleme penceresi gösterir.
/// Değerleri [UzakAyar] yükler (tek istek; öteki uzak ayarlar da aynı istekle gelir; en sık
/// [uzakAyarTazelemeAraligi]'nda bir ağa gider). Açılışta, uygulama öne gelince ve ana menüye
/// dönülünce çağrılır. Hata olursa sessizce geçer.
///
/// Pencere yalnızca [context]'in ekranı en üstteyken açılır; üstte başka bir ekran ya da pencere
/// varsa (alıştırmanın ortası) açılmaz ve bir sonraki çağrıda yeniden denenir. Aynı sürüm için
/// pencere oturumda bir kez açılır.
Future<void> guncellemeKontrolEt(BuildContext context) async {
  if (_kontrolSuruyor) return;
  _kontrolSuruyor = true;
  try {
    // İnternet yokken yapılan kontrol sayılmaz, bir sonraki çağrıda yeniden denenir.
    final bool yuklendi = await UzakAyar.yukle();
    if (!yuklendi || !context.mounted) return;
    final String uzak = UzakAyar.deger.guncelSurum;
    if (uzak == _gosterilenSurum || !surumYeniMi(uzak, uygulamaSurumu)) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _gosterilenSurum = uzak;
    _guncellemePenceresi(context);
  } catch (e) {
    debugPrint("Güncelleme Hatası: $e");
  } finally {
    _kontrolSuruyor = false;
  }
}

/// Testler arasında "bu oturumda gösterildi" işaretini sıfırlar.
@visibleForTesting
void guncellemeDurumunuSifirla() {
  _gosterilenSurum = null;
  _kontrolSuruyor = false;
}

void _guncellemePenceresi(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("🚀 Yeni Sürüm Hazır!"),
      content: const Text("English Master'ı en iyi deneyimle kullanmak için lütfen güncelleyin."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("SONRA")),
        ElevatedButton(
          onPressed: () async {
            try {
              await launchUrl(Uri.parse('https://appdistribution.firebase.google.com/'), mode: LaunchMode.externalApplication);
            } catch (e) {
              debugPrint("Güncelleme sayfası açılamadı: $e");
            }
          },
          child: const Text("GÜNCELLE"),
        ),
      ],
    ),
  );
}
