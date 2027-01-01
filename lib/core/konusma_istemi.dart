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

/// Claude'a bir istekte gönderilen en fazla mesaj sayısı (öğrenci + öğretmen mesajları).
///
/// Sohbet uzadıkça geçmişin tamamı her istekte yeniden gider; istek büyür, yavaşlar ve
/// pahalılaşır. Öğretmen yanıtları 2-3 kısa cümle olduğu için 20 mesaj (yaklaşık 10 karşılıklı
/// konuşma) sohbetin akışını korumaya yeter; konu, seviye ve karakter zaten sistem metnindedir.
const int gonderilenGecmisSiniri = 20;

/// Claude'a gönderilecek geçmiş: [gecmis] uzunsa yalnızca son [enFazla] mesaj.
///
/// Messages API ilk mesajın "user" olmasını ister; pencere "assistant" ile başlıyorsa o mesaj da
/// atılır (bu yüzden sonuç [enFazla]'dan bir eksik olabilir). Roller sırayla gittiği için
/// kırpılan pencere de sırayla gider. Kaynak liste değişmez; ekranda ve kayıtta tamamı kalır.
List<Map<String, dynamic>> gonderilecekGecmis(List<Map<String, dynamic>> gecmis, {int enFazla = gonderilenGecmisSiniri}) {
  if (enFazla < 1 || gecmis.length <= enFazla) return List.of(gecmis);
  final pencere = gecmis.sublist(gecmis.length - enFazla);
  while (pencere.isNotEmpty && pencere.first['role'] != 'user') {
    pencere.removeAt(0);
  }
  // Pencerede hiç "user" mesajı yoksa (bozuk geçmiş) istek kırpılmadan gider.
  return pencere.isEmpty ? List.of(gecmis) : pencere;
}

/// Cümle sonu: nokta, ünlem, soru işareti ya da üç nokta; ardından kapanan tırnak ya da parantez
/// gelebilir, sonra boşluk ya da metnin sonu. "3.5" içindeki nokta cümle sonu sayılmaz.
final RegExp _cumleSonu = RegExp(r'''[.!?…]+["'”’)\]]*(?=\s|$)''');

/// Yarıda kesilen bir yanıtın ([metin]) son tam cümlesine kadar olan kısmı; yarım kalan son cümle
/// atılır. Hiç tam cümle yoksa boş metin döner.
///
/// Token sınırına takılan öğretmen yanıtı ("Nice try! You should say I went to the") yarım
/// cümlesiyle seslendirilmesin ve saklanmasın diye kullanılır. Kesilmemiş yanıta uygulanmaz.
String tamCumleyeKirp(String metin) {
  final String duz = metin.trim();
  final RegExpMatch? son = _cumleSonu.allMatches(duz).lastOrNull;
  return son == null ? '' : duz.substring(0, son.end);
}

/// Sohbet geçmişinin ipucu isteğine konan dökümü. İlk mesaj (sohbeti başlatan gizli
/// "user" mesajı) atlanır; asistan "Teacher", kullanıcı "Student" diye yazılır.
/// Uzun sohbette yalnızca son [enFazla] mesaj yazılır.
String konusmaDokumu(List<Map<String, dynamic>> gecmis, {int enFazla = gonderilenGecmisSiniri}) {
  final gorunen = gecmis.skip(1).toList();
  final son = enFazla > 0 && gorunen.length > enFazla ? gorunen.sublist(gorunen.length - enFazla) : gorunen;
  return son.map((m) => "${m['role'] == 'assistant' ? 'Teacher' : 'Student'}: ${m['content']}").join("\n");
}
