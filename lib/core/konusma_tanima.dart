/// Konuşma tanıma (speech_to_text) için ekranların paylaştığı yardımcı.
///
/// `SpeechToText()` uygulama boyunca tek nesnedir. `initialize`, ilk başarılı kurulumdan
/// sonra kendisine verilen `onStatus` / `onError` kapanışlarını kaydetmeden döner; yani
/// ikinci kez açılan ekranın (ya da öteki ekranın) dinleyicileri hiç bağlanmaz ve bildirimler
/// kapanmış eski ekrana gider. Bu yüzden her ekran dinleyicilerini [KonusmaDinleyicileri]
/// ile kendisi bağlar ve kapanırken bırakır.
library;

import 'package:speech_to_text/speech_to_text.dart';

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
