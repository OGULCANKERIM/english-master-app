// ==========================================
// READING LOUNGE: metin, anlama soruları ve okuma doğruluğu (ekrandan bağımsız, saf fonksiyonlar)
// ==========================================

import 'dart:convert';

/// Açıklamaların Türkçe yazıldığı seviyeler: başlangıç seviyesindeki öğrenci İngilizce geri
/// bildirimi anlamayabilir.
bool turkceAciklamaSeviyesiMi(String seviye) =>
    seviye == 'A1' || seviye == 'A2';

/// Seviyeye göre okuma metninin kelime aralığı. Tanınmayan seviye A2 sayılır.
({int enAz, int enCok}) okumaUzunlugu(String seviye) => switch (seviye) {
  'A1' => (enAz: 40, enCok: 60),
  'B1' => (enAz: 90, enCok: 130),
  'B2' => (enAz: 130, enCok: 170),
  'C1' => (enAz: 170, enCok: 220),
  'C2' => (enAz: 200, enCok: 260),
  _ => (enAz: 60, enCok: 90),
};

/// Okuma metni isteğinin yanıt sınırı (max_tokens). Metin seviyeyle uzadığı için sınır da
/// seviyeye göre seçilir; metnin yanında üç anlama sorusu ve modelin düşünme payı da buradan düşer.
int okumaMetniTokenSiniri(String seviye) => switch (seviye) {
  'A1' => 900,
  'B1' => 1300,
  'B2' => 1500,
  'C1' => 1800,
  'C2' => 2000,
  _ => 1000,
};

/// Okuma metni isteğinin sistem metni.
const String okumaMetniSistemi =
    "You write short reading passages with comprehension questions for English learners. "
    "Reply with one JSON object only: no title, no explanations, no markdown.";

/// [seviye] için okuma metni ve üç anlama sorusu isteyen istem.
String okumaMetniIstemi(String seviye) {
  final uzunluk = okumaUzunlugu(seviye);
  return "Write an interesting reading passage in English of ${uzunluk.enAz}-${uzunluk.enCok} words. "
      "The vocabulary and grammar MUST be strictly at the $seviye level. "
      "The passage will be read aloud and checked with speech recognition: write numbers as words "
      "and avoid abbreviations, symbols and unusual names. "
      "Then write 3 multiple-choice comprehension questions about the passage, in English at the "
      "same level, each with 3 short options and exactly one correct option. "
      'Reply only with JSON: {"metin": "the passage", "sorular": [{"soru": "question", '
      '"secenekler": ["option", "option", "option"], "dogru": 0}]} '
      'where "dogru" is the zero-based index of the correct option.';
}

/// Bir anlama sorusu: soru, şıklar ve doğru şıkkın sırası.
class OkumaSorusu {
  const OkumaSorusu({
    required this.soru,
    required this.secenekler,
    required this.dogru,
  });

  final String soru;
  final List<String> secenekler;
  final int dogru;

  /// Yanıttaki bir soruyu güvenli şekilde okur; eksik ya da tutarsızsa null.
  static OkumaSorusu? haritadan(Object? veri) {
    if (veri is! Map) {
      return null;
    }
    final soru = (veri['soru'] ?? '').toString().trim();
    final ham = veri['secenekler'];
    final secenekler = <String>[
      if (ham is List)
        for (final secenek in ham)
          if (secenek != null && secenek.toString().trim().isNotEmpty)
            secenek.toString().trim(),
    ];
    final hamDogru = veri['dogru'];
    final dogru = hamDogru is num
        ? hamDogru.toInt()
        : int.tryParse((hamDogru ?? '').toString().trim());
    if (soru.isEmpty || secenekler.length < 2 || secenekler.length > 4) {
      return null;
    }
    if (secenekler.toSet().length != secenekler.length) {
      return null;
    }
    if (dogru == null || dogru < 0 || dogru >= secenekler.length) {
      return null;
    }
    return OkumaSorusu(soru: soru, secenekler: secenekler, dogru: dogru);
  }
}

/// Okuma metni isteğinin yanıtını çözer: metin ve (varsa) anlama soruları.
///
/// Yanıt beklenen JSON ise metin ve geçerli sorular (en çok üç) alınır; bozuk sorular atılır.
/// Yanıt JSON değilse (model düz metin yazdıysa) tamamı metin sayılır ve soru çıkmaz: öğrenci
/// yine okuma yapabilir. Metin boşsa boş metin döner; çağıran bunu hata sayar.
({String metin, List<OkumaSorusu> sorular}) okumaIceriginiCoz(String yanit) {
  final duz = yanit.trim();
  final bas = duz.indexOf('{');
  final son = duz.lastIndexOf('}');
  if (bas >= 0 && son > bas) {
    try {
      final cozulen = jsonDecode(duz.substring(bas, son + 1));
      if (cozulen is Map && cozulen.containsKey('metin')) {
        final ham = cozulen['sorular'];
        final sorular = <OkumaSorusu>[
          if (ham is List)
            for (final soru in ham.map(OkumaSorusu.haritadan)) ?soru,
        ];
        return (
          metin: (cozulen['metin'] ?? '').toString().trim(),
          sorular: sorular.take(3).toList(),
        );
      }
    } catch (_) {
      // JSON değil: aşağıda düz metin olarak ele alınır.
    }
  }
  // JSON gibi başlayan ama çözülemeyen (ya da `metin` alanı olmayan) yanıt metin sayılmaz: ham
  // JSON öğrenciye okuma parçası diye gösterilmesin. Boş metin döner, çağıran hata gösterir.
  if (duz.startsWith('{') || duz.startsWith('```')) {
    return (metin: '', sorular: const <OkumaSorusu>[]);
  }
  return (metin: duz, sorular: const <OkumaSorusu>[]);
}

final RegExp _kelimeDisi = RegExp(r"[^a-z0-9'\s]");

/// Metni karşılaştırılacak kelimelere ayırır: küçük harf, noktalama yok, kesme işareti tek biçim.
List<String> okumaKelimeleri(String metin) {
  final duz = metin
      .toLowerCase()
      .replaceAll(RegExp("[’‘`]"), "'")
      .replaceAll(RegExp(r'[-–—/]'), ' ')
      .replaceAll(_kelimeDisi, '');
  return [
    for (final parca in duz.split(RegExp(r'\s+')))
      if (parca.replaceAll("'", '').isNotEmpty)
        parca.replaceAll(RegExp(r"^'+|'+$"), ''),
  ];
}

/// Asıl metin ile konuşma tanımanın yazdığını kelime kelime karşılaştırır.
///
/// Puan, asıl metindeki kelimelerden sırasıyla tanınanların oranıdır (0-100); fazladan söylenen
/// kelime puan düşürmez. [okunamayanlar] asıl metinde olup tanınmayan kelimelerdir (metindeki
/// sırayla, her kelime bir kez). Bu bir telaffuz ölçümü değildir: telefonun konuşma tanıması
/// kelimeyi duyduysa okunmuş sayılır.
({int puan, List<String> okunamayanlar}) okumaKarsilastir(
  String hedefMetin,
  String okunan,
) {
  final hedef = okumaKelimeleri(hedefMetin);
  final soylenen = okumaKelimeleri(okunan);
  if (hedef.isEmpty) {
    return (puan: 0, okunamayanlar: const <String>[]);
  }
  // En uzun ortak alt dizi: sıra korunarak eşleşen kelimeler.
  final n = hedef.length;
  final m = soylenen.length;
  final tablo = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      tablo[i][j] = hedef[i] == soylenen[j]
          ? tablo[i + 1][j + 1] + 1
          : (tablo[i + 1][j] >= tablo[i][j + 1]
                ? tablo[i + 1][j]
                : tablo[i][j + 1]);
    }
  }
  final okunamayanlar = <String>[];
  var i = 0;
  var j = 0;
  while (i < n) {
    if (j < m && hedef[i] == soylenen[j]) {
      i++;
      j++;
    } else if (j < m && tablo[i][j + 1] >= tablo[i + 1][j]) {
      j++;
    } else {
      if (!okunamayanlar.contains(hedef[i])) {
        okunamayanlar.add(hedef[i]);
      }
      i++;
    }
  }
  // Tanınmayan kelime varken yuvarlama puanı 100 göstermesin (ör. 200 kelimeden 199).
  final yuvarlak = (tablo[0][0] * 100 / n).round();
  final puan = okunamayanlar.isNotEmpty && yuvarlak > 99 ? 99 : yuvarlak;
  return (puan: puan, okunamayanlar: okunamayanlar);
}

/// Bütün kelimeler tanındığında gösterilen not; yapay zekâya gidilmez.
String tamOkumaNotu(String seviye) => turkceAciklamaSeviyesiMi(seviye)
    ? "Harika! Metindeki bütün kelimeler tanındı."
    : "Great job! Every word in the text was recognized.";

/// Okuma ipucu isteğinin sistem metni.
const String okumaIpucuSistemi =
    "You are an encouraging English reading coach. You see the original text and what a phone's "
    "speech recognition wrote down while the student read it aloud. You cannot hear the student: "
    "never claim to judge pronunciation or accent; talk only about the words that were not recognized.";

/// İpucuna yazılan en çok okunamayan kelime; uzun metinde istek büyümesin.
const int ipucuKelimeSiniri = 12;

/// Okunamayan kelimeler için kısa ipucu isteyen istem. A1-A2 öğrencisine ipucu Türkçe yazılır.
String okumaIpucuIstemi({
  required String seviye,
  required String hedefMetin,
  required String okunan,
  required List<String> okunamayanlar,
}) {
  final dil = turkceAciklamaSeviyesiMi(seviye)
      ? "Write the tip in Turkish because I am a beginner; keep the English words from the text in English."
      : "Write the tip in simple English suitable for the $seviye level.";
  final kelimeler = okunamayanlar.take(ipucuKelimeSiniri).join(', ');
  return """
I am an English student at $seviye level.
The original text: "$hedefMetin"
What I said: "$okunan"
Words that were not recognized: ${kelimeler.isEmpty ? '(none)' : kelimeler}

Give me one short, encouraging tip (1-2 sentences) that helps me read the unrecognized words next time. $dil
Reply only with JSON: {"geribildirim": "..."}
""";
}
