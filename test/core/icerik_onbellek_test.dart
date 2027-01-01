import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yeni_english/core/globals.dart';
import 'package:yeni_english/core/icerik_onbellek.dart';

class BellekDeposu implements IcerikDeposu {
  final Map<String, List<int>> kayit = {};

  @override
  Future<List<int>?> oku(String sayfa) async => kayit[sayfa];

  @override
  Future<void> yaz(String sayfa, List<int> baytlar) async => kayit[sayfa] = baytlar;
}

bool _dolu(dynamic s) => alan(s, 'ing').isNotEmpty;

http.Response _yanit(Object govde, [int kod = 200]) => http.Response.bytes(utf8.encode(govde is String ? govde : json.encode(govde)), kod);

void main() {
  late BellekDeposu depo;
  final eskiDepo = IcerikOnbellek.depo;

  setUp(() {
    depo = BellekDeposu();
    IcerikOnbellek.depo = depo;
    icerikTabanAdresiniAyarla(null);
  });

  tearDown(() {
    IcerikOnbellek.istemci = null;
    IcerikOnbellek.depo = eskiDepo;
    icerikTabanAdresiniAyarla(null);
  });

  group('taban adres', () {
    test('varsayılan bugünkü opensheet adresidir', () {
      expect(icerikTabanAdresi, 'https://opensheet.elk.sh/1hXXqO86XDXyelpIEuRSvyWr6OZafBaTV97_LG3YsjqY');
    });

    test('https adres kabul edilir, sondaki bölü atılır ve istek o adrese gider', () async {
      expect(icerikTabanAdresiniAyarla(' https://ornek.test/tablo/ '), isTrue);
      expect(icerikTabanAdresi, 'https://ornek.test/tablo');
      Uri? istenen;
      IcerikOnbellek.istemci = MockClient((istek) async {
        istenen = istek.url;
        return _yanit([{'ing': 'a'}]);
      });
      await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(istenen.toString(), 'https://ornek.test/tablo/WORD');
    });

    test('boş, http ya da bozuk adres varsayılana döndürür', () {
      icerikTabanAdresiniAyarla('https://ornek.test/tablo');
      expect(icerikTabanAdresiniAyarla('http://ornek.test/tablo'), isFalse);
      expect(icerikTabanAdresi, varsayilanIcerikTabanAdresi);
      expect(icerikTabanAdresiniAyarla(''), isFalse);
      expect(icerikTabanAdresiniAyarla('tablo'), isFalse);
      expect(icerikTabanAdresiniAyarla(null), isFalse);
      expect(icerikTabanAdresi, varsayilanIcerikTabanAdresi);
    });
  });

  group('getir', () {
    test('başarılı yanıt döner ve ham hâliyle saklanır (Türkçe harfler bozulmaz)', () async {
      IcerikOnbellek.istemci = MockClient((_) async => _yanit([{'ing': 'tea', 'tr': 'çay'}]));
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.ag);
      expect(alan(sonuc.satirlar.single, 'tr'), 'çay');
      expect(utf8.decode(depo.kayit['WORD']!), contains('çay'));
    });

    test('ağ hatasında son başarılı liste önbellekten gelir', () async {
      IcerikOnbellek.istemci = MockClient((_) async => _yanit([{'ing': 'tea', 'tr': 'çay'}]));
      await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      IcerikOnbellek.istemci = MockClient((_) async => throw const SocketException('yok'));
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.onbellek);
      expect(alan(sonuc.satirlar.single, 'tr'), 'çay');
    });

    test('sunucu hata kodu verirse önbelleğe düşer, önbelleğin üstüne yazmaz', () async {
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      IcerikOnbellek.istemci = MockClient((_) async => _yanit({'error': 'x'}, 500));
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.onbellek);
      expect(utf8.decode(depo.kayit['WORD']!), '[{"ing":"eski"}]');
    });

    test('boş, bozuk ya da işe yaramaz yanıt önbelleğin üstüne yazılmaz', () async {
      for (final govde in ['[]', '{"error":"x"}', 'bu json degil', '[{"baska":"sutun"}]', '']) {
        depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
        IcerikOnbellek.istemci = MockClient((_) async => _yanit(govde));
        final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
        expect(sonuc.durum, IcerikDurumu.onbellek, reason: govde);
        expect(alan(sonuc.satirlar.single, 'ing'), 'eski', reason: govde);
        expect(utf8.decode(depo.kayit['WORD']!), '[{"ing":"eski"}]', reason: govde);
      }
    });

    test('önbellek notu: ağ yoksa "internete ulaşılamadı", sunucu boş liste verdiyse ayrı not', () async {
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      IcerikOnbellek.istemci = MockClient((_) async => throw const SocketException('yok'));
      final agYok = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(agYok.sunucuYanitVerdi, isFalse);
      expect(agYok.onbellekNotu, icerikOnbellekNotu);

      IcerikOnbellek.istemci = MockClient((_) async => _yanit({'error': 'x'}, 500));
      final hataKodu = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(hataKodu.onbellekNotu, icerikOnbellekNotu);

      for (final govde in ['[]', '[{"baska":"sutun"}]']) {
        IcerikOnbellek.istemci = MockClient((_) async => _yanit(govde));
        final bos = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
        expect(bos.durum, IcerikDurumu.onbellek, reason: govde);
        expect(bos.sunucuYanitVerdi, isTrue, reason: govde);
        expect(bos.onbellekNotu, icerikBosYanitNotu, reason: govde);
      }

      IcerikOnbellek.istemci = MockClient((_) async => _yanit([{'ing': 'yeni'}]));
      final taze = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(taze.onbellekNotu, isNull);
    });

    test('hiç veri yokken: ağ yoksa "ulasilamadi", liste boş geldiyse "bos"', () async {
      IcerikOnbellek.istemci = MockClient((_) async => throw const SocketException('yok'));
      final agYok = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(agYok.durum, IcerikDurumu.ulasilamadi);
      expect(agYok.veriVar, isFalse);

      IcerikOnbellek.istemci = MockClient((_) async => _yanit('[]'));
      final bos = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(bos.durum, IcerikDurumu.bos);
      expect(depo.kayit, isEmpty);
    });

    test('bozuk önbellek çökertmez', () async {
      depo.kayit['WORD'] = [0xff, 0xfe, 0x00];
      IcerikOnbellek.istemci = MockClient((_) async => throw const SocketException('yok'));
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.ulasilamadi);
    });

    test('yanıt gelmezse zaman aşımında önbelleğe düşer', () async {
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      IcerikOnbellek.istemci = MockClient((_) => Completer<http.Response>().future);
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu, zamanAsimi: const Duration(milliseconds: 50));
      expect(sonuc.durum, IcerikDurumu.onbellek);
    });

    test('sayfalar ayrı saklanır', () async {
      IcerikOnbellek.istemci = MockClient((istek) async => _yanit([{'ing': istek.url.pathSegments.last}]));
      await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      await IcerikOnbellek.getir('VIDEO', satirGecerli: _dolu);
      expect(depo.kayit.keys, unorderedEquals(['WORD', 'VIDEO']));
    });
  });

  group('yedek olarak varsayılan adres', () {
    const ozel = 'https://ornek.test/tablo';
    final varsayilanHost = Uri.parse(varsayilanIcerikTabanAdresi).host;

    test('ayarlanan adres hata verirse varsayılan adresten gelen liste gösterilir ama saklanmaz', () async {
      for (final bozuk in [_yanit({'error': 'x'}, 404), _yanit('<html>tablo</html>'), _yanit('[]')]) {
        icerikTabanAdresiniAyarla(ozel);
        depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
        final istenen = <String>[];
        IcerikOnbellek.istemci = MockClient((istek) async {
          istenen.add(istek.url.toString());
          return istek.url.host == varsayilanHost ? _yanit([{'ing': 'yedek'}]) : bozuk;
        });
        final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
        expect(istenen, ['$ozel/WORD', '$varsayilanIcerikTabanAdresi/WORD']);
        expect(sonuc.durum, IcerikDurumu.ag);
        expect(sonuc.onbellekNotu, isNull);
        expect(alan(sonuc.satirlar.single, 'ing'), 'yedek');
        expect(utf8.decode(depo.kayit['WORD']!), '[{"ing":"eski"}]');
      }
    });

    test('ayarlanan adrese bağlanılamazsa da varsayılan denenir', () async {
      icerikTabanAdresiniAyarla(ozel);
      IcerikOnbellek.istemci = MockClient((istek) async {
        if (istek.url.host != varsayilanHost) throw const SocketException('yok');
        return _yanit([{'ing': 'yedek'}]);
      });
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.ag);
      expect(depo.kayit, isEmpty);
    });

    test('ayarlanan adres zaman aşımına uğrarsa varsayılan denenmez, önbelleğe düşülür', () async {
      icerikTabanAdresiniAyarla(ozel);
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      var istek = 0;
      IcerikOnbellek.istemci = MockClient((_) {
        istek++;
        return Completer<http.Response>().future;
      });
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu, zamanAsimi: const Duration(milliseconds: 50));
      expect(istek, 1);
      expect(sonuc.durum, IcerikDurumu.onbellek);
      expect(sonuc.onbellekNotu, icerikOnbellekNotu);
    });

    test('iki denemenin toplam beklemesi zaman aşımını geçmez', () async {
      icerikTabanAdresiniAyarla(ozel);
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      IcerikOnbellek.istemci = MockClient((istek) async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return istek.url.host == varsayilanHost ? _yanit([{'ing': 'yedek'}]) : _yanit('x', 500);
      });
      // Yedeğe tam süre verilseydi 250 ms'de yanıt alınır ve liste oradan gelirdi.
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu, zamanAsimi: const Duration(milliseconds: 400));
      expect(sonuc.durum, IcerikDurumu.onbellek);
    });

    test('varsayılan adres de işe yaramazsa önbelleğe düşülür; not ayarlanan adresin sonucuna göredir', () async {
      icerikTabanAdresiniAyarla(ozel);
      depo.kayit['WORD'] = utf8.encode('[{"ing":"eski"}]');
      IcerikOnbellek.istemci = MockClient(
        (istek) async => istek.url.host == varsayilanHost ? _yanit('[]') : _yanit('x', 500),
      );
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(sonuc.durum, IcerikDurumu.onbellek);
      expect(alan(sonuc.satirlar.single, 'ing'), 'eski');
      expect(sonuc.onbellekNotu, icerikOnbellekNotu);
    });

    test('ayarlanan adres çalışıyorsa tek istek gider ve liste saklanır', () async {
      icerikTabanAdresiniAyarla(ozel);
      var istek = 0;
      IcerikOnbellek.istemci = MockClient((_) async {
        istek++;
        return _yanit([{'ing': 'yeni'}]);
      });
      await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(istek, 1);
      expect(utf8.decode(depo.kayit['WORD']!), contains('yeni'));
    });

    test('adres varsayılanken başarısız istek ikinci kez denenmez', () async {
      var istek = 0;
      IcerikOnbellek.istemci = MockClient((_) async {
        istek++;
        return _yanit('x', 500);
      });
      final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: _dolu);
      expect(istek, 1);
      expect(sonuc.durum, IcerikDurumu.ulasilamadi);
    });
  });

  group('dosya deposu', () {
    late Directory gecici;

    setUp(() => gecici = Directory.systemTemp.createTempSync('icerik_test'));
    tearDown(() => gecici.deleteSync(recursive: true));

    test('yazılan okunur; yeni yazı eskisinin yerini alır; yarım dosya kalmaz', () async {
      final dosyaDeposu = DosyaIcerikDeposu(klasorBul: () async => gecici);
      expect(await dosyaDeposu.oku('WORD'), isNull);
      await dosyaDeposu.yaz('WORD', utf8.encode('bir'));
      await dosyaDeposu.yaz('WORD', utf8.encode('iki'));
      expect(utf8.decode((await dosyaDeposu.oku('WORD'))!), 'iki');
      final adlar = Directory('${gecici.path}/icerik').listSync().map((d) => d.uri.pathSegments.last).toList();
      expect(adlar, ['WORD.json']);
    });

    test('klasör bulunamazsa hata atmaz', () async {
      final dosyaDeposu = DosyaIcerikDeposu(klasorBul: () async => throw const FileSystemException('yok'));
      await dosyaDeposu.yaz('WORD', utf8.encode('bir'));
      expect(await dosyaDeposu.oku('WORD'), isNull);
    });
  });
}
