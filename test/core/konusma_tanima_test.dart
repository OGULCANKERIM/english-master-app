import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:yeni_english/core/konusma_tanima.dart';

import '../screens/sahte_konusma_tanima.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KonusmaDinleyicileri', () {
    KonusmaDinleyicileri dinleyici(List<String> kayit, String ad) => KonusmaDinleyicileri(
          durum: (durum) => kayit.add('$ad:$durum'),
          hata: (hata) => kayit.add('$ad:${hata.errorMsg}'),
        );

    test('bagla dinleyicileri takar; sonra bağlanan ekran öncekinin yerine geçer', () {
      final tanima = SpeechToText.withMethodChannel();
      final kayit = <String>[];
      final ilk = dinleyici(kayit, 'ilk');
      final ikinci = dinleyici(kayit, 'ikinci');

      expect(ilk.bagliMi(tanima), isFalse);
      ilk.bagla(tanima);
      expect(ilk.bagliMi(tanima), isTrue);

      ikinci.bagla(tanima);
      expect(ilk.bagliMi(tanima), isFalse);
      expect(ikinci.bagliMi(tanima), isTrue);

      tanima.statusListener!('done');
      tanima.errorListener!(SpeechRecognitionError('error_network', true));
      expect(kayit, ['ikinci:done', 'ikinci:error_network']);
    });

    test('birak yalnızca kendi dinleyicilerini söker', () {
      final tanima = SpeechToText.withMethodChannel();
      final kayit = <String>[];
      final eski = dinleyici(kayit, 'eski');
      final yeni = dinleyici(kayit, 'yeni');

      eski.bagla(tanima);
      yeni.bagla(tanima);
      // Eski ekran geç kapanır: yeni ekranın dinleyicilerine dokunmaz.
      eski.birak(tanima);
      expect(yeni.bagliMi(tanima), isTrue);

      yeni.birak(tanima);
      expect(tanima.statusListener, isNull);
      expect(tanima.errorListener, isNull);
    });

    test('hiç bağlanmamış dinleyiciyi bırakmak bir şey bozmaz', () {
      final tanima = SpeechToText.withMethodChannel();
      final kayit = <String>[];
      final bagli = dinleyici(kayit, 'bagli')..bagla(tanima);
      dinleyici(kayit, 'yabanci').birak(tanima);
      expect(bagli.bagliMi(tanima), isTrue);
    });
  });

  group('kurulmuş konuşma tanımada ikinci ekran', () {
    final kanal = SahteKonusmaKanali();
    setUp(kanal.kur);
    tearDown(kanal.kaldir);

    test('initialize ikinci dinleyiciyi kaydetmese de bagla sonrası bildirimler ona gider', () async {
      final tanima = SpeechToText.withMethodChannel();
      final kayit = <String>[];
      final ilk = KonusmaDinleyicileri(durum: (d) => kayit.add('ilk:$d'), hata: (_) {});
      final ikinci = KonusmaDinleyicileri(durum: (d) => kayit.add('ikinci:$d'), hata: (h) => kayit.add('ikinci:${h.errorMsg}'));

      expect(await tanima.initialize(onStatus: ilk.durum, onError: ilk.hata), isTrue);
      ilk.bagla(tanima);
      // İlk ekran kapanır, ikincisi açılır ve aynı (tekil) nesneyi yeniden kurmaya çalışır.
      ilk.birak(tanima);
      expect(await tanima.initialize(onStatus: ikinci.durum, onError: ikinci.hata), isTrue);
      ikinci.bagla(tanima);

      await tanima.listen();
      await kanal.durum('listening');
      await kanal.hata('error_network');
      await kanal.durum('notListening');
      expect(kayit, ['ikinci:listening', 'ikinci:error_network', 'ikinci:notListening']);
      await tanima.cancel();
    });
  });
}
