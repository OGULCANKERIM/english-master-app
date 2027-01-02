/// Mesaj metninin bir parçası: düz yazı ya da tıklanabilir bağlantı.
class MetinParcasi {
  const MetinParcasi(this.metin, {this.adres});

  /// Ekranda görünen yazı (bağlantıda adresin kendisi, yazıldığı gibi).
  final String metin;

  /// Bağlantıysa açılacak adres; düz yazıysa null.
  final Uri? adres;

  bool get baglantiMi => adres != null;

  @override
  bool operator ==(Object other) => other is MetinParcasi && other.metin == metin && other.adres == adres;

  @override
  int get hashCode => Object.hash(metin, adres);

  @override
  String toString() => baglantiMi ? 'Baglanti($metin)' : 'Yazi($metin)';
}

final RegExp _adresKalibi = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

/// Adresin sonuna yapışan ama adresin parçası olmayan noktalama.
const String _sondakiNoktalama = '.,;:!?\'"’”»…';

/// Adrese kesme işaretiyle yapışmış Türkçe ek: "…/abc-defg-hij'e gel", "…?pwd=abc'den gir".
/// Yalnızca küçük harfli 1-5 harflik ek kesilir; "O'Brien" gibi adresin kendi parçası kalır.
final RegExp _kesmeliEk = RegExp("['’][a-zçğıöşü]{1,5}\$");

const Map<String, String> _parantezler = {')': '(', ']': '[', '}': '{'};

int _say(String metin, String karakter) => karakter.allMatches(metin).length;

/// Ham eşleşmenin sonundaki noktalamayı ve açılışı olmayan kapanış parantezini atar:
/// "(bkz. https://a.com/b)." içinden "https://a.com/b" kalır, ama
/// "https://tr.wikipedia.org/wiki/Ankara_(il)" olduğu gibi kalır. Kesme işaretiyle gelen
/// Türkçe ek de atılır: "https://meet.google.com/abc-defg-hij'e" -> "…/abc-defg-hij".
///
/// Virgülden sonra boşluksuz yazılan kelime ("https://a.com/b,sonra") ayrılamaz: virgül
/// adreslerde geçerlidir, adresin nerede bittiği bilinemez.
String _adresiKirp(String ham) {
  var adres = ham;
  while (true) {
    adres = _sonuKirp(adres);
    final ek = _kesmeliEk.firstMatch(adres);
    if (ek == null) return adres;
    adres = adres.substring(0, ek.start);
  }
}

String _sonuKirp(String ham) {
  var adres = ham;
  while (adres.isNotEmpty) {
    final son = adres[adres.length - 1];
    final acilis = _parantezler[son];
    final fazlaKapanis = acilis != null && _say(adres, son) > _say(adres, acilis);
    if (!_sondakiNoktalama.contains(son) && !fazlaKapanis) break;
    adres = adres.substring(0, adres.length - 1);
  }
  return adres;
}

/// Yalnızca sunucu adı olan http/https adresleri bağlantı sayılır.
Uri? _gecerliAdres(String adres) {
  final uri = Uri.tryParse(adres);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return uri;
}

/// [metin]'i düz yazı ve bağlantı parçalarına böler; parçalar sırayla birleştirilince
/// [metin]'in kendisini verir. Yalnızca `http://` ve `https://` ile başlayan adresler
/// bağlantıdır (`www.` ile başlayan ya da `mailto:`, `tel:` gibi adresler düz yazı kalır).
List<MetinParcasi> baglantilariAyikla(String metin) {
  final parcalar = <MetinParcasi>[];
  var konum = 0;
  for (final eslesme in _adresKalibi.allMatches(metin)) {
    // Bir kelimenin ortasındaki "http" (ör. "xhttp://") bağlantı değildir.
    if (eslesme.start > 0 && RegExp(r'[A-Za-z0-9]').hasMatch(metin[eslesme.start - 1])) continue;
    final adres = _adresiKirp(eslesme.group(0)!);
    final uri = _gecerliAdres(adres);
    if (uri == null) continue;
    if (eslesme.start > konum) parcalar.add(MetinParcasi(metin.substring(konum, eslesme.start)));
    parcalar.add(MetinParcasi(adres, adres: uri));
    konum = eslesme.start + adres.length;
  }
  if (konum < metin.length) parcalar.add(MetinParcasi(metin.substring(konum)));
  return parcalar;
}
