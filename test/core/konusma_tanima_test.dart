import 'dart:async';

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

  group('ingilizceDinlemeDili', () {
    final kanal = SahteKonusmaKanali();
    setUp(() {
      kanal
        ..yereller = ['tr_TR:Türkçe', 'en_GB:English (UK)']
        ..yerellerDonmez = false
        ..kur();
    });
    tearDown(kanal.kaldir);

    testWidgets('telefonda yüklü İngilizceyi seçer', (tester) async {
      final tanima = SpeechToText.withMethodChannel();
      expect(await ingilizceDinlemeDili(tanima), 'en_GB');
    });

    testWidgets('listede İngilizce yoksa telefonun diliyle değil en_US ile dinlenir', (tester) async {
      kanal.yereller = ['tr_TR:Türkçe'];
      final tanima = SpeechToText.withMethodChannel();
      expect(await ingilizceDinlemeDili(tanima), varsayilanDinlemeDili);
      expect(varsayilanDinlemeDili, 'en_US');
    });

    testWidgets('dil listesi hiç gelmezse süre dolunca en_US döner ve bir daha beklenmez', (tester) async {
      kanal.yerellerDonmez = true;
      final tanima = SpeechToText.withMethodChannel();
      String? dil;
      unawaited(ingilizceDinlemeDili(tanima).then((d) => dil = d));

      await tester.pump(dilListesiSuresi - const Duration(milliseconds: 100));
      expect(dil, isNull, reason: 'süre dolmadan vazgeçilmemeli');
      await tester.pump(const Duration(milliseconds: 200));
      expect(dil, 'en_US');

      // Sonuç saklanır: ikinci ekran (ya da ikinci dokunuş) telefona yeniden sormaz, beklemez.
      String? ikinci;
      unawaited(ingilizceDinlemeDili(tanima).then((d) => ikinci = d));
      await tester.pump();
      expect(ikinci, 'en_US');
      expect(kanal.sayi('locales'), 1);
    });

    testWidgets('dil listesi hata verirse en_US döner', (tester) async {
      final tanima = _DilleriOkuyamayanTanima();
      expect(await ingilizceDinlemeDili(tanima), 'en_US');
    });

    testWidgets('sonuç konuşma tanıma nesnesine göre saklanır', (tester) async {
      final tanima = SpeechToText.withMethodChannel();
      expect(await ingilizceDinlemeDili(tanima), 'en_GB');
      kanal.yereller = ['en_US:English (US)'];
      expect(await ingilizceDinlemeDili(tanima), 'en_GB', reason: 'aynı nesne için yeniden sorulmaz');
      expect(kanal.sayi('locales'), 1);
      // Testlerde her ekran kendi nesnesini kurar; uygulamada nesne tektir.
      expect(await ingilizceDinlemeDili(SpeechToText.withMethodChannel()), 'en_US');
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
      // Telefondaki sıra: dinleme kapanır, parça "bitti" denir, hata en son gelir.
      await kanal.hata('error_network');
      expect(kayit, ['ikinci:listening', 'ikinci:notListening', 'ikinci:done', 'ikinci:error_network']);
      await tanima.cancel();
    });
  });
}

/// Dil listesini okurken hata veren konuşma tanıma (eklenti hata döndürmüş gibi).
class _DilleriOkuyamayanTanima extends SpeechToText {
  _DilleriOkuyamayanTanima() : super.withMethodChannel();

  @override
  Future<List<LocaleName>> locales() async => throw StateError('dil listesi okunamadı');
}
