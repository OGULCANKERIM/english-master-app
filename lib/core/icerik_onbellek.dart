import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'globals.dart';

// ==========================================
// İÇERİK (kelime ve video listesi): indirme, telefonda saklama, "tekrar dene" görünümü
// ==========================================

/// Kelime (WORD) ve video (VIDEO) sayfalarının okunduğu varsayılan taban adres.
const String varsayilanIcerikTabanAdresi =
    'https://opensheet.elk.sh/1hXXqO86XDXyelpIEuRSvyWr6OZafBaTV97_LG3YsjqY';

String _icerikTabanAdresi = varsayilanIcerikTabanAdresi;

/// İçeriğin şu an okunduğu taban adres (sonunda "/" yoktur).
String get icerikTabanAdresi => _icerikTabanAdresi;

/// Taban adresi dışarıdan değiştirir (ör. uzaktan ayarla). Yalnızca https adres kabul edilir;
/// boş, null ya da bozuk değer varsayılana döndürür. Verilen adres kullanıldıysa true döner.
bool icerikTabanAdresiniAyarla(String? adres) {
  String temiz = (adres ?? '').trim();
  while (temiz.endsWith('/')) {
    temiz = temiz.substring(0, temiz.length - 1);
  }
  final Uri? cozulen = Uri.tryParse(temiz);
  if (temiz.isEmpty ||
      cozulen == null ||
      cozulen.scheme != 'https' ||
      cozulen.host.isEmpty) {
    _icerikTabanAdresi = varsayilanIcerikTabanAdresi;
    return false;
  }
  _icerikTabanAdresi = temiz;
  return true;
}

/// Listenin nereden geldiği.
enum IcerikDurumu {
  /// Şimdi indirildi.
  ag,

  /// İndirilemedi (ya da boş/bozuk geldi); telefondaki son başarılı liste gösteriliyor.
  onbellek,

  /// Sunucu yanıt verdi ama listede kullanılabilir satır yok; telefonda da kayıt yok.
  bos,

  /// Sunucuya ulaşılamadı ve telefonda kayıt yok.
  ulasilamadi,
}

class IcerikSonucu {
  const IcerikSonucu(this.satirlar, this.durum, {this.sunucuYanitVerdi = false});

  final List<dynamic> satirlar;
  final IcerikDurumu durum;

  /// Sunucu 200 ile çözülebilir bir yanıt verdi mi (liste boş ya da işe yaramaz olsa bile).
  final bool sunucuYanitVerdi;

  /// Liste önbellekten gösteriliyorsa ekranda çıkacak not; değilse null.
  String? get onbellekNotu {
    if (durum != IcerikDurumu.onbellek) return null;
    return sunucuYanitVerdi ? icerikBosYanitNotu : icerikOnbellekNotu;
  }

  bool get veriVar => satirlar.isNotEmpty;
}

/// Son başarılı ham yanıtın saklandığı yer. Testler bellekte tutan bir depo verir.
abstract class IcerikDeposu {
  Future<List<int>?> oku(String sayfa);
  Future<void> yaz(String sayfa, List<int> baytlar);
}

/// Yanıtı uygulamanın kalıcı klasöründe dosya olarak saklar (kelime listesi yaklaşık 200 KB;
/// SharedPreferences için büyük). Klasör açılamazsa sessizce saklamadan devam eder.
class DosyaIcerikDeposu implements IcerikDeposu {
  DosyaIcerikDeposu({Future<Directory> Function()? klasorBul})
    : _klasorBul = klasorBul ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _klasorBul;

  Future<File?> _dosya(String sayfa) async {
    if (kIsWeb) return null;
    try {
      final klasor = Directory('${(await _klasorBul()).path}/icerik');
      await klasor.create(recursive: true);
      final String ad = sayfa.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      return File('${klasor.path}/$ad.json');
    } catch (e) {
      debugPrint("İçerik önbelleği açılamadı: $e");
      return null;
    }
  }

  @override
  Future<List<int>?> oku(String sayfa) async {
    try {
      final dosya = await _dosya(sayfa);
      if (dosya == null || !await dosya.exists()) return null;
      return await dosya.readAsBytes();
    } catch (e) {
      debugPrint("İçerik önbelleği okunamadı: $e");
      return null;
    }
  }

  @override
  Future<void> yaz(String sayfa, List<int> baytlar) async {
    try {
      final dosya = await _dosya(sayfa);
      if (dosya == null) return;
      // Yarım yazılmış dosya eskisinin yerini almasın: önce yanına yaz, sonra adını değiştir.
      final gecici = File('${dosya.path}.part');
      await gecici.writeAsBytes(baytlar, flush: true);
      await gecici.rename(dosya.path);
    } catch (e) {
      debugPrint("İçerik önbelleğe yazılamadı: $e");
    }
  }
}

/// Kelime ve video listesini indirir; son başarılı yanıtı telefonda saklar.
///
/// Önce ağ denenir, olmazsa önbelleğe düşülür. Böylece internet varken hocanın tabloya
/// eklediği içerik bugünkü gibi hemen görünür; internet ya da köprü yokken de ekran boş kalmaz.
class IcerikOnbellek {
  IcerikOnbellek._();

  /// Köprü yanıt vermezse bu süre sonunda önbelleğe düşülür.
  static const Duration zamanAsimi = Duration(seconds: 12);

  /// Yalnızca testler değiştirir.
  @visibleForTesting
  static http.Client? istemci;

  /// Yalnızca testler değiştirir.
  @visibleForTesting
  static IcerikDeposu depo = DosyaIcerikDeposu();

  /// [sayfa] tablodaki sayfa adıdır ("WORD", "VIDEO"). [satirGecerli] en az bir satır için
  /// doğruysa yanıt başarılı sayılır ve saklanır; boş ya da bozuk yanıt önbelleğin üstüne yazılmaz.
  ///
  /// Taban adres dışarıdan değiştirilmişse ve o adres işe yarar liste vermezse (hata kodu,
  /// çözülemeyen ya da boş yanıt, bağlantı hatası) önbellekten önce aynı sayfa
  /// [varsayilanIcerikTabanAdresi] ile bir kez denenir. Oradan gelen liste gösterilir ama
  /// saklanmaz: önbellek, ayarlanan adresin son başarılı listesi olarak kalır. İlk deneme zaman
  /// aşımına uğradıysa yedek denenmez; iki denemenin toplam beklemesi [zamanAsimi]'nı geçmez.
  static Future<IcerikSonucu> getir(
    String sayfa, {
    required bool Function(dynamic satir) satirGecerli,
    Duration zamanAsimi = IcerikOnbellek.zamanAsimi,
  }) async {
    final String taban = icerikTabanAdresi;
    final Stopwatch gecen = Stopwatch()..start();
    final _AgDenemesi ilk = await _agdanDene(
      taban,
      sayfa,
      satirGecerli,
      zamanAsimi,
    );
    final List<dynamic>? ilkSatirlar = ilk.satirlar;
    if (ilkSatirlar != null) {
      try {
        await depo.yaz(sayfa, ilk.baytlar);
      } catch (e) {
        debugPrint("İçerik önbelleğe yazılamadı ($sayfa): $e");
      }
      return IcerikSonucu(ilkSatirlar, IcerikDurumu.ag, sunucuYanitVerdi: true);
    }
    final bool sunucuYanitVerdi = ilk.yanitVerdi;

    final Duration kalan = zamanAsimi - gecen.elapsed;
    if (taban != varsayilanIcerikTabanAdresi &&
        !ilk.zamanAsti &&
        kalan > Duration.zero) {
      final _AgDenemesi yedek = await _agdanDene(
        varsayilanIcerikTabanAdresi,
        sayfa,
        satirGecerli,
        kalan,
      );
      final List<dynamic>? yedekSatirlar = yedek.satirlar;
      if (yedekSatirlar != null) {
        return IcerikSonucu(
          yedekSatirlar,
          IcerikDurumu.ag,
          sunucuYanitVerdi: true,
        );
      }
    }

    try {
      final List<int>? baytlar = await depo.oku(sayfa);
      if (baytlar != null) {
        final List<dynamic> satirlar = jsonListeCoz(
          http.Response.bytes(baytlar, 200),
        );
        if (satirlar.any(satirGecerli)) {
          return IcerikSonucu(
            satirlar,
            IcerikDurumu.onbellek,
            sunucuYanitVerdi: sunucuYanitVerdi,
          );
        }
      }
    } catch (e) {
      debugPrint("İçerik önbelleği çözülemedi ($sayfa): $e");
    }
    return IcerikSonucu(
      const [],
      sunucuYanitVerdi ? IcerikDurumu.bos : IcerikDurumu.ulasilamadi,
      sunucuYanitVerdi: sunucuYanitVerdi,
    );
  }

  /// [taban] adresinden [sayfa]'yı bir kez ister. Hata atmaz.
  static Future<_AgDenemesi> _agdanDene(
    String taban,
    String sayfa,
    bool Function(dynamic satir) satirGecerli,
    Duration zamanAsimi,
  ) async {
    bool yanitVerdi = false;
    try {
      final Uri adres = Uri.parse('$taban/$sayfa');
      final http.Response yanit = await (istemci?.get(adres) ?? http.get(adres))
          .timeout(zamanAsimi);
      if (yanit.statusCode == 200) {
        final List<dynamic> satirlar = jsonListeCoz(yanit);
        yanitVerdi = true;
        if (satirlar.any(satirGecerli)) {
          return _AgDenemesi(
            satirlar: satirlar,
            baytlar: yanit.bodyBytes,
            yanitVerdi: true,
          );
        }
      }
    } on TimeoutException catch (e) {
      debugPrint("İçerik indirilemedi ($sayfa): $e");
      return const _AgDenemesi(zamanAsti: true);
    } catch (e) {
      debugPrint("İçerik indirilemedi ($sayfa): $e");
    }
    return _AgDenemesi(yanitVerdi: yanitVerdi);
  }
}

/// Tek bir ağ denemesinin sonucu.
class _AgDenemesi {
  const _AgDenemesi({
    this.satirlar,
    this.baytlar = const [],
    this.yanitVerdi = false,
    this.zamanAsti = false,
  });

  /// En az bir geçerli satırı olan liste; yoksa null.
  final List<dynamic>? satirlar;

  /// [satirlar] doluysa yanıtın ham hâli.
  final List<int> baytlar;

  /// Sunucu 200 ile çözülebilir bir liste verdi mi.
  final bool yanitVerdi;

  /// Deneme zaman aşımıyla mı bitti.
  final bool zamanAsti;
}

/// Sunucuya ulaşılamadığı için liste önbellekten gösterilirken çıkan kısa not.
const String icerikOnbellekNotu =
    "İnternete ulaşılamadı. Son indirilen liste gösteriliyor.";

/// Sunucu yanıt verdi ama liste boş ya da kullanılamaz geldiği için önbellek gösterilirken çıkan not.
const String icerikBosYanitNotu =
    "Sunucudan kullanılabilir liste gelmedi. Son indirilen liste gösteriliyor.";

/// Hiç veri yokken gösterilecek açıklama. [bosMetin] sunucu yanıt verip liste boş geldiğinde kullanılır.
String icerikHataMetni(IcerikDurumu durum, {required String bosMetin}) {
  return durum == IcerikDurumu.bos
      ? bosMetin
      : "İçerik indirilemedi. İnternet bağlantını kontrol edip tekrar dene.";
}

/// Liste gösterilemediğinde çıkan görünüm: simge, Türkçe açıklama ve "Tekrar dene" düğmesi.
class IcerikYokGorunumu extends StatelessWidget {
  const IcerikYokGorunumu({
    super.key,
    required this.mesaj,
    required this.onTekrarDene,
    this.yaziRengi,
    this.vurguRengi,
    this.simge = Icons.wifi_off_rounded,
  });

  final String mesaj;
  final VoidCallback onTekrarDene;
  final Color? yaziRengi;
  final Color? vurguRengi;
  final IconData simge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color vurgu = vurguRengi ?? theme.primaryColor;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(simge, size: 60, color: vurgu),
            const SizedBox(height: 15),
            Text(
              mesaj,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: yaziRengi ?? theme.textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onTekrarDene,
              icon: const Icon(Icons.refresh),
              label: const Text("Tekrar dene"),
              style: ElevatedButton.styleFrom(
                backgroundColor: vurgu,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
