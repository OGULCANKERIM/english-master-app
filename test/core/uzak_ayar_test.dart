import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/uzak_ayar.dart';

import 'sahte_uzak_ayar.dart';

void main() {
  setUp(UzakAyar.sifirla);
  tearDown(UzakAyar.sifirla);

  group('UzakAyarlar.hamdan', () {
    test('boş değerler varsayılanı verir: yapay zekâ açık, model, duyuru ve adres boş', () {
      final ayar = UzakAyarlar.hamdan(const {});
      expect(ayar, const UzakAyarlar());
      expect(ayar.aiAcik, isTrue);
      expect(ayar.claudeModel, isEmpty);
      expect(ayar.duyuru, isEmpty);
      expect(ayar.icerikAdresi, isEmpty);
      expect(ayar.guncelSurum, isEmpty);
    });

    test('ai_acik yalnızca açıkça kapalı yazılırsa kapanır', () {
      for (final deger in ['false', ' FALSE ', '0', 'kapalı', 'off']) {
        expect(UzakAyarlar.hamdan({uzakAlanAiAcik: deger}).aiAcik, isFalse, reason: deger);
      }
      for (final deger in ['true', '', '1', 'evet', 'bozuk']) {
        expect(UzakAyarlar.hamdan({uzakAlanAiAcik: deger}).aiAcik, isTrue, reason: deger);
      }
    });

    test('model adı kırpılır; model adına benzemeyen değer yok sayılır', () {
      expect(UzakAyarlar.hamdan({uzakAlanClaudeModel: '  yeni-model-1.5  '}).claudeModel, 'yeni-model-1.5');
      expect(UzakAyarlar.hamdan({uzakAlanClaudeModel: 'iki kelime'}).claudeModel, isEmpty);
      expect(UzakAyarlar.hamdan({uzakAlanClaudeModel: '"tirnakli"'}).claudeModel, isEmpty);
    });

    test('içerik adresi yalnızca https ise kabul edilir', () {
      expect(UzakAyarlar.hamdan({uzakAlanIcerikAdresi: ' https://ornek.test/icerik.json '}).icerikAdresi,
          'https://ornek.test/icerik.json');
      expect(UzakAyarlar.hamdan({uzakAlanIcerikAdresi: 'http://ornek.test/a'}).icerikAdresi, isEmpty);
      expect(UzakAyarlar.hamdan({uzakAlanIcerikAdresi: 'adres degil'}).icerikAdresi, isEmpty);
    });

    test('duyuru tek satıra iner, çok uzunsa kırpılır', () {
      expect(duyuruyuKirp('  Cuma  günü\n\nders yok.  '), 'Cuma günü ders yok.');
      final uzun = duyuruyuKirp('a' * 500);
      expect(uzun.runes.length, duyuruEnCokKarakter);
      expect(uzun.endsWith('…'), isTrue);
      expect(duyuruyuKirp('a' * duyuruEnCokKarakter).endsWith('…'), isFalse);
      expect(UzakAyarlar.hamdan({uzakAlanDuyuru: 'b' * 500}).duyuru.runes.length, duyuruEnCokKarakter);
    });
  });

  group('UzakAyar.yukle', () {
    test('değerleri tek çekimle yükler; aynı anda gelen çağrılar isteği paylaşır', () async {
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {
        uzakAlanGuncelSurum: '9.9.9',
        uzakAlanClaudeModel: 'yeni-model',
        uzakAlanAiAcik: 'false',
        uzakAlanDuyuru: 'Merhaba',
      });
      UzakAyar.okuyucu = okuyucu;
      final sonuclar = await Future.wait([UzakAyar.yukle(), UzakAyar.yukle(), UzakAyar.yukle()]);
      expect(sonuclar, [true, true, true]);
      expect(okuyucu.cekimSayisi, 1);
      expect(UzakAyar.deger.guncelSurum, '9.9.9');
      expect(UzakAyar.deger.claudeModel, 'yeni-model');
      expect(UzakAyar.deger.aiAcik, isFalse);
      expect(UzakAyar.deger.duyuru, 'Merhaba');
    });

    test('Firebase hazır değilse varsayılanlarla sürer, false döner, hata atmaz', () async {
      final okuyucu = SahteUzakAyarOkuyucu(hazir: false, guncel: {uzakAlanAiAcik: 'false'});
      UzakAyar.okuyucu = okuyucu;
      expect(await UzakAyar.yukle(), isFalse);
      expect(UzakAyar.deger, const UzakAyarlar());
      expect(okuyucu.cekimSayisi, 0);
    });

    test('varsayılan okuyucu Firebase başlatılmamışken çökmez', () async {
      expect(await UzakAyar.yukle(), isFalse);
      expect(UzakAyar.deger, const UzakAyarlar());
    });

    test('çekim başarısızsa telefonda saklı son değerler geçerli olur; sonraki çağrı yeniden dener', () async {
      final okuyucu = SahteUzakAyarOkuyucu(
        sakli: {uzakAlanAiAcik: 'false', uzakAlanDuyuru: 'Eski duyuru'},
        guncel: {uzakAlanAiAcik: 'true', uzakAlanDuyuru: 'Yeni duyuru'},
        cekimHatasi: true,
      );
      UzakAyar.okuyucu = okuyucu;
      expect(await UzakAyar.yukle(), isFalse);
      expect(UzakAyar.deger.aiAcik, isFalse);
      expect(UzakAyar.deger.duyuru, 'Eski duyuru');

      okuyucu.cekimHatasi = false;
      expect(await UzakAyar.yukle(), isTrue);
      expect(okuyucu.cekimSayisi, 2);
      expect(UzakAyar.deger.aiAcik, isTrue);
      expect(UzakAyar.deger.duyuru, 'Yeni duyuru');
    });

    test('başarılı çekimden sonra tazeleme aralığı dolmadan ağa gitmez, dolunca yeniden çeker', () async {
      var simdi = DateTime(2027, 1, 1, 10);
      UzakAyar.saat = () => simdi;
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Bir'});
      UzakAyar.okuyucu = okuyucu;
      expect(await UzakAyar.yukle(), isTrue);

      okuyucu.guncel = {uzakAlanDuyuru: 'İki'};
      simdi = simdi.add(uzakAyarTazelemeAraligi - const Duration(seconds: 1));
      expect(await UzakAyar.yukle(), isTrue);
      expect(okuyucu.cekimSayisi, 1);
      expect(UzakAyar.deger.duyuru, 'Bir');

      simdi = simdi.add(const Duration(seconds: 2));
      expect(await UzakAyar.yukle(), isTrue);
      expect(okuyucu.cekimSayisi, 2);
      expect(UzakAyar.deger.duyuru, 'İki');
    });

    test('değer değişince dinleyenlere haber verilir', () async {
      final gorulen = <String>[];
      void dinle() => gorulen.add(UzakAyar.deger.duyuru);
      UzakAyar.degisim.addListener(dinle);
      addTearDown(() => UzakAyar.degisim.removeListener(dinle));
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Duyuru'});
      await UzakAyar.yukle();
      expect(gorulen, ['Duyuru']);
    });
  });

  group('içerik adresi kancası', () {
    // Eski beklenti "oturumda bir kez" idi; yanlış yazılan adresin düzeltmesi oturum içinde
    // inmediği için "değişmedikçe bir kez" oldu.
    test('adres değişmedikçe bir kez verilir', () async {
      var simdi = DateTime(2027, 1, 1, 10);
      UzakAyar.saat = () => simdi;
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      final okuyucu = SahteUzakAyarOkuyucu(
        sakli: {uzakAlanIcerikAdresi: 'https://ornek.test/p.json'},
        guncel: {uzakAlanIcerikAdresi: 'https://ornek.test/p.json'},
      );
      UzakAyar.okuyucu = okuyucu;
      await UzakAyar.yukle();
      expect(verilen, ['https://ornek.test/p.json']);

      simdi = simdi.add(const Duration(hours: 1));
      await UzakAyar.yukle();
      expect(okuyucu.cekimSayisi, 2);
      expect(verilen, hasLength(1));
    });

    test('sonraki tazelemede değişen adres oturum içinde yeniden verilir', () async {
      var simdi = DateTime(2027, 1, 1, 10);
      UzakAyar.saat = () => simdi;
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanIcerikAdresi: 'https://ornek.test/yanlis'});
      UzakAyar.okuyucu = okuyucu;
      await UzakAyar.yukle();

      okuyucu.guncel = {uzakAlanIcerikAdresi: 'https://ornek.test/dogru'};
      simdi = simdi.add(uzakAyarTazelemeAraligi + const Duration(seconds: 1));
      await UzakAyar.yukle();
      expect(verilen, ['https://ornek.test/yanlis', 'https://ornek.test/dogru']);
    });

    test('dolu adres verildikten sonra boşaltılan değer de verilir (varsayılana dönüş)', () async {
      var simdi = DateTime(2027, 1, 1, 10);
      UzakAyar.saat = () => simdi;
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanIcerikAdresi: 'https://ornek.test/yanlis'});
      UzakAyar.okuyucu = okuyucu;
      await UzakAyar.yukle();

      okuyucu.guncel = {uzakAlanIcerikAdresi: ''};
      simdi = simdi.add(uzakAyarTazelemeAraligi + const Duration(seconds: 1));
      await UzakAyar.yukle();
      expect(verilen, ['https://ornek.test/yanlis', '']);

      simdi = simdi.add(uzakAyarTazelemeAraligi + const Duration(seconds: 1));
      await UzakAyar.yukle();
      expect(verilen, hasLength(2));
    });

    test('saklı adres çekim bitmeden verilir; çekimle değişen adres yeniden verilir', () async {
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      final bekletici = Completer<void>();
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(
        sakli: {uzakAlanIcerikAdresi: 'https://ornek.test/sakli'},
        guncel: {uzakAlanIcerikAdresi: 'https://ornek.test/guncel'},
      )..cekimBekletici = bekletici;
      final yukleme = UzakAyar.yukle();
      await pumpEventQueue();
      expect(verilen, ['https://ornek.test/sakli']);

      bekletici.complete();
      expect(await yukleme, isTrue);
      expect(verilen, ['https://ornek.test/sakli', 'https://ornek.test/guncel']);
    });

    test('saklı adres verildikten sonra çekim boş dönerse varsayılana dönüş için boş verilir', () async {
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(
        sakli: {uzakAlanIcerikAdresi: 'https://ornek.test/sakli'},
        guncel: {uzakAlanIcerikAdresi: ''},
      );
      await UzakAyar.yukle();
      expect(verilen, ['https://ornek.test/sakli', '']);
    });

    test('adres boşsa kanca çağrılmaz', () async {
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanIcerikAdresi: ''});
      await UzakAyar.yukle();
      expect(verilen, isEmpty);
    });

    test('kanca yüklemeden sonra atanırsa adres o anda verilir', () async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanIcerikAdresi: 'https://ornek.test/p.json'});
      await UzakAyar.yukle();
      final verilen = <String>[];
      UzakAyar.icerikAdresiDinleyici = verilen.add;
      expect(verilen, ['https://ornek.test/p.json']);
    });

    test('çekim başarısızsa saklı adres verilir; kancanın hatası yüklemeyi düşürmez', () async {
      var cagri = 0;
      UzakAyar.icerikAdresiDinleyici = (_) {
        cagri++;
        throw StateError('kanca bozuk');
      };
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(
        sakli: {uzakAlanIcerikAdresi: 'https://ornek.test/eski.json'},
        cekimHatasi: true,
      );
      expect(await UzakAyar.yukle(), isFalse);
      expect(cagri, 1);
    });
  });
}
