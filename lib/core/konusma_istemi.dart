// ==========================================
// VOICE STUDIO: Claude'a giden metinler (ekrandan bağımsız, saf fonksiyonlar)
// ==========================================

/// Seçili karakter, seviye ve konuya göre Claude'a verilen sistem metni.
/// [karakterIstemi] karakterin kişiliğini anlatan cümlelerdir.
String konusmaSistemMetni({required Object? karakterIstemi, required String seviye, required String konu}) {
  return "$karakterIstemi Karşındaki kişi $seviye seviyesinde. Konu: '$konu'. Sadece İngilizce konuş. "
      "Yanıtların sesli okunacak: emoji, markdown, madde işareti veya sahne açıklaması kullanma; en fazla 2-3 kısa cümle yaz.";
}

/// Sohbet geçmişinin ipucu isteğine konan dökümü. İlk mesaj (sohbeti başlatan gizli
/// "user" mesajı) atlanır; asistan "Teacher", kullanıcı "Student" diye yazılır.
String konusmaDokumu(List<Map<String, dynamic>> gecmis) {
  return gecmis.skip(1).map((m) => "${m['role'] == 'assistant' ? 'Teacher' : 'Student'}: ${m['content']}").join("\n");
}
