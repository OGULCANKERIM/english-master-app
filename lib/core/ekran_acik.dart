import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// ==========================================
// EKRANI AÇIK TUTMA (Android penceresinin FLAG_KEEP_SCREEN_ON bayrağı)
// ==========================================

/// Android tarafıyla konuşulan kanal; karşılığı `MainActivity.kt` içindedir.
const MethodChannel ekranKanali = MethodChannel('yeni_english/ekran');

/// [acik] true ise telefonun ekranı kendiliğinden kapanmaz; false ise telefonun kendi ekran
/// zaman aşımı yeniden geçerli olur.
///
/// Sesli sohbette ekrana uzun süre dokunulmaz; ekran kapanınca uygulama arka plana geçmiş sayılır,
/// öğretmenin sesi ve mikrofon kesilir. Bu yüzden yalnızca sohbet açıkken açılır.
///
/// Hiçbir zaman hata atmaz: kanalın karşılığı yoksa (web, test, eski bir derleme) ya da telefon
/// hata verirse ekran telefonun kendi ayarıyla kapanır, uygulama çalışmayı sürdürür.
Future<void> ekraniAcikTut(bool acik) async {
  try {
    await ekranKanali.invokeMethod<void>('acikTut', acik);
  } on MissingPluginException {
    // Bu ortamda kanalın karşılığı yok; yapılacak bir şey de yok.
  } catch (e) {
    debugPrint("Ekran açık tutma ayarlanamadı: $e");
  }
}
