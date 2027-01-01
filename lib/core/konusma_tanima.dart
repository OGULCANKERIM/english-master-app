/// Konuşma tanıma (speech_to_text) için ekranların paylaştığı yardımcı.
///
/// `SpeechToText()` uygulama boyunca tek nesnedir. `initialize`, ilk başarılı kurulumdan
/// sonra kendisine verilen `onStatus` / `onError` kapanışlarını kaydetmeden döner; yani
/// ikinci kez açılan ekranın (ya da öteki ekranın) dinleyicileri hiç bağlanmaz ve bildirimler
/// kapanmış eski ekrana gider. Bu yüzden her ekran dinleyicilerini [KonusmaDinleyicileri]
/// ile kendisi bağlar ve kapanırken bırakır.
library;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'dikte.dart';

/// Telefonda İngilizce konuşma tanıma dili bulunamazsa ya da dil listesi okunamazsa istenen dil.
/// Dil verilmezse telefon kendi diliyle (Türkçe) dinler; İngilizce pratik Türkçe yazılır.
const String varsayilanDinlemeDili = 'en_US';

/// Dil listesinin en çok ne kadar bekleneceği. Bazı Android 13+ telefonlarda eklenti bu
/// soruya hiç yanıt vermez; süre dolunca [varsayilanDinlemeDili] ile devam edilir.
const Duration dilListesiSuresi = Duration(seconds: 2);

/// Bir dinleme parçasında bu kadar süre hiçbir sonuç gelmezse parça kapatılır; kapanan parça
/// boşsa kullanıcı susmuş sayılır.
///
/// Süreyi ekranlar kendi sayaçlarıyla izler; speech_to_text paketinin `listen` çağrısına
/// `pauseFor` / `listenFor` VERİLMEZ. Paket (7.3.0) bu zamanlayıcıları, telefon parçayı
/// kendiliğinden bitirdiğinde iptal etmiyor; parça parça dinlemede birikip kullanıcı konuşurken
/// dinlemeyi durduruyorlar. İkisi de verilmezse paket hiç zamanlayıcı kurmaz.
const Duration sessizlikSuresi = Duration(seconds: 3);

/// Sonuçsuz biten bir dinleme parçasından sonra, dinlemeyi kapatmadan önce hata bildiriminin
/// beklendiği süre.
///
/// Android eklentisi bir parçayı bitiren hatayı (mikrofon izni, internet, dil paketi) "parça
/// bitti" bildiriminden SONRA yollar. Ekran "bitti"yi görür görmez `stop()` çağırırsa eklenti
/// arkadan gelen hatayı atar ve öğrenci gerçek neden yerine "Seni duyamadım" görür.
const Duration bosParcaHataBeklemesi = Duration(milliseconds: 300);

// Konuşma tanıma uygulamada tek nesne olduğundan sonuç uygulama boyunca bir kez hesaplanır;
// bekleme (zaman aşımı dahil) en çok bir kez yaşanır.
final Expando<Future<String>> _dinlemeDilleri = Expando<Future<String>>();

/// Mikrofonun dinleyeceği İngilizce dilin kimliği: telefonda yüklü İngilizce, yoksa
/// [varsayilanDinlemeDili]. Hata fırlatmaz. Konuşma tanıma kurulduktan sonra çağrılır;
/// Reading ve Voice Studio aynı sonucu paylaşır.
Future<String> ingilizceDinlemeDili(SpeechToText tanima) => _dinlemeDilleri[tanima] ??= _dinlemeDiliniSec(tanima);

Future<String> _dinlemeDiliniSec(SpeechToText tanima) async {
  try {
    final yereller = await tanima.locales().timeout(dilListesiSuresi);
    return ingilizceYerelSec(yereller.map((yerel) => yerel.localeId)) ?? varsayilanDinlemeDili;
  } catch (e) {
    debugPrint('Konuşma dilleri okunamadı: $e');
    return varsayilanDinlemeDili;
  }
}

/// Bir ekranın durum ve hata dinleyicileri.
///
/// Kapanışlar bu nesnede tutulur; böylece "şu an bağlı olan benim dinleyicim mi" sorusu
/// nesne kimliğiyle yanıtlanır.
class KonusmaDinleyicileri {
  const KonusmaDinleyicileri({required this.durum, required this.hata});

  final SpeechStatusListener durum;
  final SpeechErrorListener hata;

  /// Dinleyicileri [tanima] nesnesine bağlar; o sırada bağlı olan başka ekranın
  /// dinleyicilerinin yerine geçer. Kurulumun sonucundan bağımsız olarak, mikrofon her
  /// açılmadan önce çağrılır.
  void bagla(SpeechToText tanima) {
    tanima.statusListener = durum;
    tanima.errorListener = hata;
  }

  /// [tanima] nesnesinde şu an bu ekranın dinleyicileri mi bağlı?
  bool bagliMi(SpeechToText tanima) =>
      identical(tanima.statusListener, durum) && identical(tanima.errorListener, hata);

  /// Ekran kapanırken çağrılır. Yalnızca hâlâ bu ekranın olan dinleyicileri söker: kapanan
  /// ekran bellekte tutulmaz, bu arada açılmış başka ekranın dinleyicileri de silinmez.
  void birak(SpeechToText tanima) {
    if (identical(tanima.statusListener, durum)) tanima.statusListener = null;
    if (identical(tanima.errorListener, hata)) tanima.errorListener = null;
  }
}
