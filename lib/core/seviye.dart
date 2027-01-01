import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../hesap/hesap_servisi.dart';

/// Uygulamadaki seviyeler. Kayıt, profil, randevu ve seviyeyi okuyan her yer bu listeyi kullanır.
const List<String> seviyeler = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// Seviye hiç seçilmemişse kullanılan değer.
const String varsayilanSeviye = 'A2';
const String _seviyeAnahtari = 'userLevel';

/// Profildeki seviye modüllerde kullanılacaksa onu, kullanılmayacaksa null döner.
/// Eğitmenin belgesindeki seviye onun seçimi değildir (hesap öğrenci olarak açılırken
/// yazılır, eğitmen formunda seviye alanı yoktur); eğitmen telefondaki kaydı kullanır.
String? kullanilacakProfilSeviyesi(Kullanici? profil) =>
    profil == null || profil.egitmenMi ? null : profil.seviye;

/// Giriş yapılmışsa Firestore profilindeki seviyeyi okur; yapılmamışsa null döner.
Future<String?> _profildenSeviye() async {
  if (HesapServisi.uid == null) return null;
  final profil = await HesapServisi.profilimiIzle().first.timeout(const Duration(seconds: 5));
  return kullanilacakProfilSeviyesi(profil);
}

/// Kullanıcının seviyesi: önce profil (giriş yapmış öğrencide), sonra cihazdaki kayıt, o da yoksa A2.
Future<String> mevcutSeviye({Future<String?> Function()? profilSeviyesi}) async {
  try {
    final profil = await (profilSeviyesi ?? _profildenSeviye)();
    if (profil != null && seviyeler.contains(profil)) return profil;
  } catch (e) {
    debugPrint("Profil seviyesi okunamadı: $e");
  }
  return yerelSeviye();
}

/// Cihazda kayıtlı seviye; kayıt yoksa ya da geçersizse A2.
Future<String> yerelSeviye() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final yerel = prefs.getString(_seviyeAnahtari);
    if (yerel != null && seviyeler.contains(yerel)) return yerel;
  } catch (e) {
    debugPrint("Yerel seviye okunamadı: $e");
  }
  return varsayilanSeviye;
}

/// Seviyeyi cihaza yazar (kayıt olunca ve profil kaydedilince çağrılır; girişsiz kullanımda da geçerli olur).
Future<void> yerelSeviyeyiKaydet(String seviye) async {
  if (!seviyeler.contains(seviye)) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seviyeAnahtari, seviye);
  } catch (e) {
    debugPrint("Seviye kaydedilemedi: $e");
  }
}
