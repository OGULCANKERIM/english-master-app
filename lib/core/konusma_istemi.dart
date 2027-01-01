// ==========================================
// VOICE STUDIO: Claude'a giden metinler (ekrandan bağımsız, saf fonksiyonlar)
// ==========================================

/// Her sohbetin sistem metnine eklenen, karakterden bağımsız sabit güvenlik kuralı.
/// Uygulamayı bir eğitmenin öğrencileri kullanır; öğrenci reşit olmayabilir.
const String konusmaGuvenlikKurali =
    "Güvenlik kuralları karakterinden önce gelir: Karşındaki öğrenci reşit olmayabilir. "
    "Romantik ya da cinsel içerik ve flört yok; aşağılama, alay ve hakaret yok. "
    "Adres, telefon numarası, okul adı gibi kişisel bilgileri isteme. "
    "Öğrenci konuyu bunlara ya da İngilizce pratiğinin dışına çekerse nazikçe İngilizce pratiğine dön.";

/// Her karakterin uyduğu ortak öğretme kuralı: karakter ne olursa olsun öğrencinin dil hatası
/// düzeltilir ve dil öğrencinin seviyesine göre seçilir.
const String konusmaDuzeltmeKurali =
    "Öğrencinin dil hatası varsa yanıtının ilk cümlesinde doğru biçimi kısaca ve kırmadan söyle, sonra sohbete devam et. "
    "Kelimelerini ve cümle yapını öğrencinin seviyesine göre seç.";

/// Seçili karakter, seviye ve konuya göre Claude'a verilen sistem metni.
/// [karakterIstemi] karakterin kişiliğini anlatan cümlelerdir. Metin her zaman
/// [konusmaGuvenlikKurali] ile biter.
String konusmaSistemMetni({required Object? karakterIstemi, required String seviye, required String konu}) {
  return guvenlikKuraliniEkle(
    "$karakterIstemi Karşındaki kişi $seviye seviyesinde. Konu: '$konu'. Sadece İngilizce konuş. "
    "$konusmaDuzeltmeKurali "
    "Yanıtların sesli okunacak: emoji, markdown, madde işareti veya sahne açıklaması kullanma; en fazla 2-3 kısa cümle yaz.",
  );
}

/// [sistem] metninde güvenlik kuralı yoksa sonuna ekler (kural eklenmeden önce kaydedilmiş
/// sohbetler için); varsa metni olduğu gibi döndürür.
String guvenlikKuraliniEkle(String sistem) {
  if (sistem.contains(konusmaGuvenlikKurali)) return sistem;
  final String temiz = sistem.trimRight();
  return temiz.isEmpty ? konusmaGuvenlikKurali : "$temiz $konusmaGuvenlikKurali";
}

/// Kayıtlı bir sohbet yeniden açılırken Claude'a verilecek sistem metni.
///
/// Sohbetin karakteri hâlâ varsa sohbet kendi metniyle ([kayitli]) sürer; yalnızca güvenlik
/// kuralı eksikse eklenir. Karakter kaldırılmışsa ([karakterVar] false) ya da kayıtta metin
/// yoksa eski karakterin metni kullanılmaz, [guncel] (ekrandaki karakterin metni) geçerlidir.
String eskiSohbetSistemi({required String kayitli, required bool karakterVar, required String guncel}) {
  if (!karakterVar || kayitli.trim().isEmpty) return guncel;
  return guvenlikKuraliniEkle(kayitli);
}

/// Sohbet geçmişinin ipucu isteğine konan dökümü. İlk mesaj (sohbeti başlatan gizli
/// "user" mesajı) atlanır; asistan "Teacher", kullanıcı "Student" diye yazılır.
String konusmaDokumu(List<Map<String, dynamic>> gecmis) {
  return gecmis.skip(1).map((m) => "${m['role'] == 'assistant' ? 'Teacher' : 'Student'}: ${m['content']}").join("\n");
}
