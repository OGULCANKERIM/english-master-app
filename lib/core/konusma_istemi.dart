// ==========================================
// VOICE STUDIO: Claude'a giden metinler (ekrandan bağımsız, saf fonksiyonlar)
// ==========================================

import 'okuma.dart' show turkceAciklamaSeviyesiMi;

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

// ---------------------------------------------------------------- Serbest konu

/// Öğrencinin kendi yazdığı konunun en çok karakter sayısı.
const int serbestKonuSiniri = 60;

/// Öğrencinin yazdığı konuyu sistem metnine konabilecek hâle getirir: satır sonları ve yinelenen
/// boşluklar tek boşluğa iner, tırnaklar ve denetim karakterleri atılır (konu sistem metninde
/// tırnak içinde durur), metin [serbestKonuSiniri] karakterde kesilir. Geriye bir şey kalmazsa
/// boş metin döner. İçerik denetimi burada yapılmaz: konu ne olursa olsun [konusmaGuvenlikKurali]
/// her sohbetin sistem metnindedir.
String serbestKonuyuTemizle(String ham) {
  final String duz = ham
      .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
      .replaceAll(RegExp('["\'`´‘’“”«»<>{}\\[\\]\\\\]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // Kod noktasına göre kesilir: emoji gibi iki birimlik karakter ortasından bölünmez.
  final List<int> noktalar = duz.runes.toList();
  if (noktalar.length <= serbestKonuSiniri) return duz;
  return String.fromCharCodes(noktalar.take(serbestKonuSiniri)).trim();
}

// ---------------------------------------------------------------- Seans özeti

/// Seans özetinde gösterilen en çok düzeltme ve kelime sayısı.
const int seansDuzeltmeSiniri = 4;
const int seansKelimeSiniri = 4;

/// Seans özeti isteğinin sistem metni. Öğretmen yanıtlarındaki Türkçe güvenlik kuralının kısa
/// İngilizce karşılığını taşır.
const String seansOzetiSistemi =
    "You are a kind English teacher reviewing a short practice conversation between a Teacher and a Student. "
    "The student may be a minor: keep everything friendly, never include romantic, sexual or insulting content. "
    "Reply with one JSON object only, no markdown.";

/// Seans sonu geri bildirimi isteyen istem. [dokum] sohbetin "Teacher: / Student:" dökümüdür
/// ([konusmaDokumu]). Açıklamalar A1-A2 öğrencisine Türkçe, üst seviyelere sade İngilizce yazılır.
String seansOzetiIstemi({required String seviye, required String konu, required String dokum}) {
  final String dil = turkceAciklamaSeviyesiMi(seviye)
      ? "Write every explanation, the strong point and the next step in Turkish (the student is a beginner); keep English examples in English."
      : "Write every explanation, the strong point and the next step in simple English suitable for the $seviye level.";
  return """
Here is a practice conversation about '$konu' with a student at $seviye level:

$dokum

Review ONLY the Student's lines.
1. "hatalar": up to $seansDuzeltmeSiniri of the Student's most important language mistakes. For each: "yanlis" (what the student wrote), "dogru" (the corrected sentence), "aciklama" (one short sentence why). If there are no mistakes, use an empty list. Ignore missing capital letters and punctuation: the lines come from speech recognition.
2. "kelimeler": up to $seansKelimeSiniri useful English words or phrases for this topic at this level that the student could use next time, each with "ing" and its Turkish meaning "tr".
3. "guclu_yon": one sentence about what the student did well.
4. "oneri": one concrete thing to practise next time.
$dil
Reply only with JSON: {"hatalar": [{"yanlis": "...", "dogru": "...", "aciklama": "..."}], "kelimeler": [{"ing": "...", "tr": "..."}], "guclu_yon": "...", "oneri": "..."}
""";
}

/// Seans özetindeki bir düzeltme.
typedef SeansDuzeltmesi = ({String yanlis, String dogru, String aciklama});

/// Seans özetindeki bir kelime ya da kalıp ve Türkçesi.
typedef SeansKelimesi = ({String ing, String tr});

/// Voice Studio seans sonu geri bildirimi.
class SeansOzeti {
  const SeansOzeti({
    this.duzeltmeler = const [],
    this.kelimeler = const [],
    this.gucluYon = '',
    this.oneri = '',
  });

  final List<SeansDuzeltmesi> duzeltmeler;
  final List<SeansKelimesi> kelimeler;
  final String gucluYon;
  final String oneri;

  /// Gösterilecek hiçbir şey yok mu (yanıt beklenen alanları taşımıyor).
  bool get bosMu => duzeltmeler.isEmpty && kelimeler.isEmpty && gucluYon.isEmpty && oneri.isEmpty;
}

String _duzMetin(Object? deger) => deger == null ? '' : deger.toString().replaceAll(RegExp(r'\s+'), ' ').trim();

/// Claude'un seans özeti yanıtını güvenli şekilde okur: eksik ya da beklenmeyen türde alanlar
/// çökme yapmaz, yarım girişler atılır, listeler sınırlanır.
SeansOzeti seansOzetiniCoz(Map<String, dynamic> veri) {
  final Object? hamHatalar = veri['hatalar'];
  final Object? hamKelimeler = veri['kelimeler'];
  final List<SeansDuzeltmesi> duzeltmeler = [
    if (hamHatalar is List)
      for (final Object? giris in hamHatalar)
        if (giris is Map && _duzMetin(giris['yanlis']).isNotEmpty && _duzMetin(giris['dogru']).isNotEmpty)
          (yanlis: _duzMetin(giris['yanlis']), dogru: _duzMetin(giris['dogru']), aciklama: _duzMetin(giris['aciklama'])),
  ];
  final List<SeansKelimesi> kelimeler = [
    if (hamKelimeler is List)
      for (final Object? giris in hamKelimeler)
        if (giris is Map && _duzMetin(giris['ing']).isNotEmpty) (ing: _duzMetin(giris['ing']), tr: _duzMetin(giris['tr'])),
  ];
  return SeansOzeti(
    duzeltmeler: duzeltmeler.take(seansDuzeltmeSiniri).toList(),
    kelimeler: kelimeler.take(seansKelimeSiniri).toList(),
    gucluYon: _duzMetin(veri['guclu_yon']),
    oneri: _duzMetin(veri['oneri']),
  );
}
