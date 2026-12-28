import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Nova'nın tavsiyelerini yazdığı dil. Ayarlar ekranından seçilir.
enum NovaDili {
  turkce('tr', 'Türkçe'),
  ingilizce('en', 'English');

  const NovaDili(this.kod, this.etiket);

  /// Telefonda saklanan değer.
  final String kod;

  /// Ayarlar ekranında görünen ad.
  final String etiket;
}

const NovaDili varsayilanNovaDili = NovaDili.turkce;
const String _novaDiliAnahtari = 'nova_dili';

/// Saklanan kodu dile çevirir; boş ya da tanınmayan değerde varsayılan (Türkçe) döner.
NovaDili novaDiliCoz(String? kod) {
  for (final dil in NovaDili.values) {
    if (dil.kod == kod) return dil;
  }
  return varsayilanNovaDili;
}

/// Kayıtlı Nova dili; kayıt yoksa ya da okunamazsa Türkçe.
Future<NovaDili> novaDiliniOku() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return novaDiliCoz(prefs.getString(_novaDiliAnahtari));
  } catch (e) {
    debugPrint("Nova dili okunamadı: $e");
    return varsayilanNovaDili;
  }
}

Future<void> novaDiliniKaydet(NovaDili dil) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_novaDiliAnahtari, dil.kod);
  } catch (e) {
    debugPrint("Nova dili kaydedilemedi: $e");
  }
}
