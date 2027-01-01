import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/uzak_ayar.dart';

http.Response _yanit(Object govde, [int kod = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(govde)), kod, headers: {'content-type': 'application/json'});

ClaudeServisi _servis(MockClientHandler isleyici, {String anahtar = 'test-anahtar'}) =>
    ClaudeServisi(istemci: MockClient(isleyici), anahtar: anahtar, model: 'claude-haiku-5-5');

const _mesajlar = [
  {'role': 'user', 'content': 'hi'}
];

/// [kod] durum koduyla ve verilen hata gövdesiyle yanıtlanan bir isteğin attığı hata.
Future<ClaudeHatasi> _hataAl(int kod, {String tur = 'api_error', String sunucuMetni = 'raw server text'}) async {
  final servis = _servis((_) async => _yanit({
        'type': 'error',
        'error': {'type': tur, 'message': sunucuMetni}
      }, kod));
  try {
    await servis.gonder(sistem: 's', mesajlar: _mesajlar);
  } on ClaudeHatasi catch (h) {
    return h;
  }
  throw StateError('hata bekleniyordu');
}

void main() {
  test('anahtar yoksa ClaudeHatasi ve istek atılmaz', () async {
    var istekSayisi = 0;
    final servis = _servis((_) async {
      istekSayisi++;
      return _yanit({});
    }, anahtar: '');
    await expectLater(
      servis.gonder(sistem: 's', mesajlar: _mesajlar),
      throwsA(isA<ClaudeHatasi>()
          .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.anahtarYokMesaji)
          .having((h) => h.baglantiSorunu, 'geçici', isFalse)),
    );
    expect(istekSayisi, 0);
    // Geliştirici talimatı öğrenciye gösterilmez.
    expect(ClaudeServisi.anahtarYokMesaji, isNot(contains('ANTHROPIC_API_KEY')));
    expect(ClaudeServisi.anahtarYokMesaji, isNot(contains('GitHub')));
  });

  test('istek biçimi', () async {
    late http.Request yakalanan;
    final servis = _servis((istek) async {
      yakalanan = istek;
      return _yanit({
        'content': [
          {'type': 'text', 'text': 'ok'}
        ]
      });
    });
    await servis.gonder(sistem: 'SİSTEM', mesajlar: _mesajlar);
    expect(yakalanan.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(yakalanan.headers['x-api-key'], 'test-anahtar');
    expect(yakalanan.headers['anthropic-version'], '2026-10-21');
    final govde = jsonDecode(utf8.decode(yakalanan.bodyBytes)) as Map<String, dynamic>;
    expect(govde['model'], 'claude-haiku-5-5');
    expect(govde['system'], 'SİSTEM');
    expect(govde['messages'], _mesajlar);
    expect(govde['output_config'], {'effort': 'low'});
    // Varsayılan sınır sohbet yanıtına göredir; 4096 değildir.
    expect(govde['max_tokens'], ClaudeServisi.sohbetTokenSiniri);
    expect(ClaudeServisi.sohbetTokenSiniri, lessThanOrEqualTo(1024));
  });

  test('metin bloklarını birleştirir, Türkçe karakter bozulmaz', () async {
    final servis = _servis((_) async => _yanit({
          'content': [
            {'type': 'text', 'text': 'Hi'},
            {'type': 'thinking', 'thinking': 'x'},
            {'type': 'text', 'text': 'şöyle'}
          ]
        }));
    final yanit = await servis.gonder(sistem: 's', mesajlar: _mesajlar);
    expect(yanit.metin, 'Hi şöyle');
    expect(yanit.icerik.length, 3);
  });

  group('durum kodları Türkçe mesaja çevrilir', () {
    test('401 ve 403: anahtar geçersiz, yeni sürüme yönlendirir', () async {
      for (final kod in [401, 403]) {
        final hata = await _hataAl(kod, tur: 'authentication_error', sunucuMetni: 'invalid x-api-key');
        expect(hata.kullaniciMesaji, ClaudeServisi.anahtarGecersizMesaji);
      }
      expect(ClaudeServisi.anahtarGecersizMesaji, contains('anahtar'));
      expect(ClaudeServisi.anahtarGecersizMesaji, contains('yeni sürümünü kur'));
      expect(ClaudeServisi.anahtarGecersizMesaji, contains('eğitmenine haber ver'));
    });

    test('404: model yok, model adını göstermez', () async {
      final hata = await _hataAl(404, tur: 'not_found_error', sunucuMetni: 'model: claude-haiku-5-5');
      expect(hata.kullaniciMesaji, ClaudeServisi.modelYokMesaji);
      expect(hata.kullaniciMesaji, contains('yeni sürümünü kur'));
      expect(hata.kullaniciMesaji, isNot(contains('claude-haiku-5-5')));
    });

    test('429: çok fazla istek', () async {
      final hata = await _hataAl(429, tur: 'rate_limit_error');
      expect(hata.kullaniciMesaji, ClaudeServisi.cokIstekMesaji);
      expect(hata.kullaniciMesaji, contains('tekrar dene'));
    });

    test('500, 503 ve 529: servis yoğun', () async {
      for (final kod in [500, 503, 529]) {
        final hata = await _hataAl(kod, tur: 'overloaded_error', sunucuMetni: 'Overloaded');
        expect(hata.kullaniciMesaji, ClaudeServisi.servisYogunMesaji);
      }
      expect(ClaudeServisi.servisYogunMesaji, contains('tekrar dene'));
    });

    test('bilinmeyen 400 (ör. bakiye bitti): genel mesaj, sunucunun metni gösterilmez', () async {
      const sunucuMetni = 'Your credit balance is too low to access the Anthropic API.';
      final hata = await _hataAl(400, tur: 'invalid_request_error', sunucuMetni: sunucuMetni);
      expect(hata.kullaniciMesaji, ClaudeServisi.genelHataMesaji);
      expect(hata.kullaniciMesaji, isNot(contains('credit')));
      expect(hata.kullaniciMesaji, contains('eğitmenine haber ver'));
      expect(hata.baglantiSorunu, isFalse);
    });

    test('tanınmayan öteki kodlar da genel mesajı verir', () async {
      expect((await _hataAl(413)).kullaniciMesaji, ClaudeServisi.genelHataMesaji);
      expect((await _hataAl(418)).kullaniciMesaji, ClaudeServisi.genelHataMesaji);
    });
  });

  test('teknik ayrıntı ayrı alanda durur, kullanıcı mesajına ve toString çıktısına karışmaz', () async {
    final hata = await _hataAl(400, tur: 'invalid_request_error', sunucuMetni: 'raw server text');
    expect(hata.ayrinti, 'HTTP 400 - invalid_request_error - raw server text');
    expect(hata.kullaniciMesaji, isNot(contains('raw server text')));
    expect(hata.kullaniciMesaji, isNot(contains('400')));
    expect(hata.toString(), 'ClaudeHatasi: ${ClaudeServisi.genelHataMesaji}');
  });

  test('kullanıcıya gösterilen bütün mesajlar Türkçe, kısa ve geliştirici dili içermez', () {
    const mesajlar = [
      ClaudeServisi.anahtarYokMesaji,
      ClaudeServisi.anahtarGecersizMesaji,
      ClaudeServisi.modelYokMesaji,
      ClaudeServisi.cokIstekMesaji,
      ClaudeServisi.servisYogunMesaji,
      ClaudeServisi.zamanAsimiMesaji,
      ClaudeServisi.baglantiMesaji,
      ClaudeServisi.genelHataMesaji,
      ClaudeServisi.yanitlanmadiMesaji,
      ClaudeServisi.bosYanitMesaji,
      ClaudeServisi.beklenmedikYanitMesaji,
      ClaudeServisi.yanitKesildiMesaji,
      ClaudeServisi.aiKapaliMesaji,
    ];
    final yasak = RegExp(r'error|api|key|github|secret|rebuil|server|http|model|claude|anthropic', caseSensitive: false);
    for (final mesaj in mesajlar) {
      expect(yasak.hasMatch(mesaj), isFalse, reason: mesaj);
      expect(mesaj.endsWith('.'), isTrue, reason: mesaj);
      expect(mesaj.endsWith('..'), isFalse, reason: mesaj);
      expect(mesaj.length, lessThanOrEqualTo(140), reason: mesaj);
    }
  });

  test('geçici ve kalıcı hatalar ayırt edilir', () async {
    Future<bool> gecici(int kod) async {
      final servis = _servis((_) async => _yanit({}, kod));
      try {
        await servis.gonder(sistem: 's', mesajlar: _mesajlar);
      } on ClaudeHatasi catch (h) {
        return h.baglantiSorunu;
      }
      return false;
    }

    expect(await gecici(429), isTrue);
    expect(await gecici(529), isTrue);
    expect(await gecici(500), isTrue);
    expect(await gecici(401), isFalse);
    expect(await gecici(404), isFalse);
  });

  test('JSON olmayan hata gövdesi çökmez, gövde ayrıntıya da yazılmaz', () async {
    final servis = _servis((_) async => http.Response('<html>bad gateway</html>', 502));
    await expectLater(
      servis.gonder(sistem: 's', mesajlar: _mesajlar),
      throwsA(isA<ClaudeHatasi>()
          .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.servisYogunMesaji)
          .having((h) => h.ayrinti, 'ayrıntı', 'HTTP 502')),
    );
  });

  test('refusal Türkçe mesajla ClaudeHatasi verir', () async {
    final servis = _servis((_) async => _yanit({'stop_reason': 'refusal', 'content': []}));
    await expectLater(
      servis.gonder(sistem: 's', mesajlar: _mesajlar),
      throwsA(isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.yanitlanmadiMesaji)),
    );
  });

  test('boş yanıt Türkçe mesajla ClaudeHatasi verir', () async {
    final servis = _servis((_) async => _yanit({'content': []}));
    await expectLater(
      servis.gonder(sistem: 's', mesajlar: _mesajlar),
      throwsA(isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.bosYanitMesaji)),
    );
  });

  test('ağ hatası: interneti kontrol etmeyi söyler, geçici sayılır', () async {
    final servis = _servis((_) async => throw const SocketException('yok'));
    await expectLater(
      servis.gonder(sistem: 's', mesajlar: _mesajlar),
      throwsA(isA<ClaudeHatasi>()
          .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.baglantiMesaji)
          .having((h) => h.kullaniciMesaji, 'mesaj', contains('İnternet bağlantını kontrol edip tekrar dene'))
          .having((h) => h.baglantiSorunu, 'geçici', isTrue)
          .having((h) => h.ayrinti, 'ayrıntı', contains('SocketException'))),
    );
  });

  // testWidgets sahte saat kullanır; 60 saniyelik zaman aşımı gerçekten beklenmeden sınanır.
  testWidgets('zaman aşımı: 60 saniyede yanıt gelmezse interneti kontrol etmeyi söyler', (tester) async {
    final servis = _servis((_) => Completer<http.Response>().future);
    Object? yakalanan;
    servis.gonder(sistem: 's', mesajlar: _mesajlar).then<void>((_) {}, onError: (Object h) => yakalanan = h);
    await tester.pump(const Duration(seconds: 59));
    expect(yakalanan, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(
      yakalanan,
      isA<ClaudeHatasi>()
          .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.zamanAsimiMesaji)
          .having((h) => h.kullaniciMesaji, 'mesaj', contains('İnternet bağlantını kontrol edip tekrar dene'))
          .having((h) => h.baglantiSorunu, 'geçici', isTrue),
    );
  });

  group('uzak ayarlar', () {
    http.Response tamam() => _yanit({
          'content': [
            {'type': 'text', 'text': 'ok'}
          ]
        });

    test('claude_model doluysa istek o modelle gider; boşsa derlemedeki modelle', () async {
      final modeller = <String>[];
      Future<http.Response> isleyici(http.Request istek) async {
        modeller.add((jsonDecode(istek.body) as Map)['model'] as String);
        return tamam();
      }

      var ayar = const UzakAyarlar(claudeModel: 'uzak-model');
      final servis = ClaudeServisi(
        istemci: MockClient(isleyici),
        anahtar: 'k',
        model: 'claude-haiku-5-5',
        uzakAyar: () => ayar,
      );
      await servis.gonder(sistem: 's', mesajlar: _mesajlar);
      ayar = const UzakAyarlar();
      await servis.gonder(sistem: 's', mesajlar: _mesajlar);
      expect(modeller, ['uzak-model', 'claude-haiku-5-5']);
    });

    test('uzak model bulunamazsa (404) istek derlemedeki modelle yinelenir', () async {
      final modeller = <String>[];
      final servis = ClaudeServisi(
        istemci: MockClient((istek) async {
          final model = (jsonDecode(istek.body) as Map)['model'] as String;
          modeller.add(model);
          return model == 'yanlis-model' ? _yanit({}, 404) : tamam();
        }),
        anahtar: 'k',
        model: 'claude-haiku-5-5',
        uzakAyar: () => const UzakAyarlar(claudeModel: 'yanlis-model'),
      );
      expect((await servis.gonder(sistem: 's', mesajlar: _mesajlar)).metin, 'ok');
      expect(modeller, ['yanlis-model', 'claude-haiku-5-5']);
    });

    test('ai_acik kapalıysa istek atılmaz, Türkçe "geçici olarak kapalı" mesajı döner', () async {
      var istekSayisi = 0;
      final servis = ClaudeServisi(
        istemci: MockClient((_) async {
          istekSayisi++;
          return tamam();
        }),
        anahtar: 'k',
        uzakAyar: () => const UzakAyarlar(aiAcik: false),
      );
      expect(servis.aiAcik, isFalse);
      await expectLater(
        servis.gonder(sistem: 's', mesajlar: _mesajlar),
        throwsA(isA<ClaudeHatasi>()
            .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.aiKapaliMesaji)
            .having((h) => h.baglantiSorunu, 'geçici', isFalse)),
      );
      await expectLater(servis.sor(sistem: 's', istem: 'i'), throwsA(isA<ClaudeHatasi>()));
      await expectLater(servis.jsonIste(sistem: 's', istem: 'i'), throwsA(isA<ClaudeHatasi>()));
      expect(istekSayisi, 0);
      expect(ClaudeServisi.aiKapaliMesaji, contains('geçici olarak kapalı'));
    });
  });

  group('son hata kaydı (destek bilgisi için)', () {
    setUp(sonClaudeHatasiniUnut);
    tearDown(sonClaudeHatasiniUnut);

    test('başarılı istek kayıt bırakmaz', () async {
      final servis = _servis((_) async => _yanit({
            'content': [
              {'type': 'text', 'text': 'ok'}
            ]
          }));
      await servis.gonder(sistem: 's', mesajlar: _mesajlar);
      expect(sonClaudeHatasi, isNull);
    });

    test('kalıcı hata zamanı ve teknik ayrıntısıyla kaydedilir', () async {
      final once = DateTime.now();
      await _hataAl(400, tur: 'invalid_request_error', sunucuMetni: 'credit balance\n is too low');
      final kayit = sonClaudeHatasi!;
      expect(kayit.ayrinti, 'HTTP 400 - invalid_request_error - credit balance is too low');
      expect(kayit.gecici, isFalse);
      expect(kayit.zaman.isBefore(once), isFalse);
    });

    test('ağ kesintisi ve servis yoğunluğu kalıcı arızanın kaydını ezmez', () async {
      await _hataAl(401, tur: 'authentication_error', sunucuMetni: 'invalid x-api-key');
      final servis = _servis((_) async => throw const SocketException('Failed host lookup'));
      await expectLater(servis.gonder(sistem: 's', mesajlar: _mesajlar), throwsA(isA<ClaudeHatasi>()));
      await _hataAl(529, tur: 'overloaded_error');
      expect(sonClaudeHatasi!.ayrinti, 'HTTP 401 - authentication_error - invalid x-api-key');
    });

    test('kalıcı kayıt yokken geçici hata kaydedilir; sonraki kalıcı hata onu ezer', () async {
      await _hataAl(529, tur: 'overloaded_error', sunucuMetni: 'Overloaded');
      expect(sonClaudeHatasi!.ayrinti, 'HTTP 529 - overloaded_error - Overloaded');
      expect(sonClaudeHatasi!.gecici, isTrue);
      await _hataAl(404, tur: 'not_found_error', sunucuMetni: 'model: x');
      expect(sonClaudeHatasi!.ayrinti, 'HTTP 404 - not_found_error - model: x');
    });

    test('yeniden denemeyle düzelen geçici hata kayda geçmez', () async {
      var istek = 0;
      final servis = ClaudeServisi(
        istemci: MockClient((_) async {
          istek++;
          if (istek == 1) return _yanit({'type': 'error', 'error': {'type': 'overloaded_error', 'message': 'x'}}, 529);
          return _yanit({
            'content': [
              {'type': 'text', 'text': 'ok'}
            ]
          });
        }),
        anahtar: 'test-anahtar',
        enCokYenidenDeneme: 2,
        bekle: (_) async {},
        uzakAyar: () => const UzakAyarlar(),
      );
      await servis.gonder(sistem: 's', mesajlar: _mesajlar);
      expect(istek, 2);
      expect(sonClaudeHatasi, isNull);
    });

    test('ayrıntıdaki anahtar biçimli metin örtülür, uzun ayrıntı kesilir', () async {
      await _hataAl(400, sunucuMetni: 'bad key sk-ant-api03-AbCdEf_12-xyz in header ${'y' * 400}');
      final String ayrinti = sonClaudeHatasi!.ayrinti;
      expect(ayrinti, startsWith('HTTP 400 - api_error - bad key <anahtar> in header yyy'));
      expect(ayrinti, isNot(contains('sk-ant-')));
      expect(ayrinti.length, lessThanOrEqualTo(201));
    });

    test('uzaktan kapatma ve anahtarsız derleme de kaydedilir', () async {
      final kapali = ClaudeServisi(
        istemci: MockClient((_) async => _yanit({})),
        anahtar: 'test-anahtar',
        uzakAyar: () => const UzakAyarlar(aiAcik: false),
      );
      await expectLater(kapali.gonder(sistem: 's', mesajlar: _mesajlar), throwsA(isA<ClaudeHatasi>()));
      expect(sonClaudeHatasi!.ayrinti, contains('ai_acik'));
    });
  });

  group('yeniden deneme', () {
    http.Response tamam() => _yanit({
          'content': [
            {'type': 'text', 'text': 'ok'}
          ]
        });

    /// Yanıtları sırayla veren, beklemeleri kaydeden (gerçekten beklemeyen) servis.
    ({ClaudeServisi servis, List<Duration> beklemeler, int Function() istekSayisi}) kur(
      List<FutureOr<http.Response> Function()> yanitlar, {
      int enCok = 2,
    }) {
      final beklemeler = <Duration>[];
      var sira = 0;
      final servis = ClaudeServisi(
        istemci: MockClient((_) async => yanitlar[sira++]()),
        anahtar: 'k',
        model: 'claude-haiku-5-5',
        enCokYenidenDeneme: enCok,
        bekle: (sure) async => beklemeler.add(sure),
      );
      return (servis: servis, beklemeler: beklemeler, istekSayisi: () => sira);
    }

    test('uygulamanın servisi iki kez yeniden dener', () {
      expect(ClaudeServisi.varsayilan.enCokYenidenDeneme, ClaudeServisi.varsayilanYenidenDeneme);
      expect(ClaudeServisi.varsayilanYenidenDeneme, 2);
    });

    test('429 ve 529 kısa beklemeyle yeniden denenir, sonunda yanıt döner', () async {
      final k = kur([() => _yanit({}, 429), () => _yanit({}, 529), tamam]);
      expect((await k.servis.gonder(sistem: 's', mesajlar: _mesajlar)).metin, 'ok');
      expect(k.istekSayisi(), 3);
      expect(k.beklemeler, const [Duration(seconds: 1), Duration(seconds: 3)]);
    });

    test('geçici hata sürerse en çok iki kez yeniden denenir, sonra bugünkü hata döner', () async {
      final k = kur(List.filled(5, () => _yanit({}, 503)));
      await expectLater(
        k.servis.gonder(sistem: 's', mesajlar: _mesajlar),
        throwsA(isA<ClaudeHatasi>()
            .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.servisYogunMesaji)
            .having((h) => h.baglantiSorunu, 'geçici', isTrue)),
      );
      expect(k.istekSayisi(), 3);
      expect(k.beklemeler, hasLength(2));
    });

    test('400, 401, 403 ve 404 yeniden denenmez', () async {
      for (final kod in [400, 401, 403, 404]) {
        final k = kur([() => _yanit({}, kod), tamam]);
        await expectLater(k.servis.gonder(sistem: 's', mesajlar: _mesajlar), throwsA(isA<ClaudeHatasi>()));
        expect(k.istekSayisi(), 1, reason: '$kod');
        expect(k.beklemeler, isEmpty, reason: '$kod');
      }
    });

    test('bağlantı kurulamazsa yeniden denenir', () async {
      final k = kur([() => throw const SocketException('yok'), tamam]);
      expect((await k.servis.gonder(sistem: 's', mesajlar: _mesajlar)).metin, 'ok');
      expect(k.istekSayisi(), 2);
      expect(k.beklemeler, const [Duration(seconds: 1)]);
    });

    test('sunucunun retry-after süresine uyulur; 10 saniyeden uzunsa beklenmez', () async {
      http.Response sinir(String sure) => http.Response('{}', 429, headers: {'retry-after': sure});

      final kisa = kur([() => sinir('5'), tamam]);
      await kisa.servis.gonder(sistem: 's', mesajlar: _mesajlar);
      expect(kisa.beklemeler, const [Duration(seconds: 5)]);

      final uzun = kur([() => sinir('60'), tamam]);
      await expectLater(
        uzun.servis.gonder(sistem: 's', mesajlar: _mesajlar),
        throwsA(isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.cokIstekMesaji)),
      );
      expect(uzun.istekSayisi(), 1);
      expect(uzun.beklemeler, isEmpty);

      expect(ClaudeServisi.yenidenDenemeBeklemesi(0), const Duration(seconds: 1));
      expect(ClaudeServisi.yenidenDenemeBeklemesi(1), const Duration(seconds: 3));
      expect(ClaudeServisi.yenidenDenemeBeklemesi(1, retryAfter: '2'), const Duration(seconds: 3));
      expect(ClaudeServisi.yenidenDenemeBeklemesi(0, retryAfter: 'Wed, 21 Oct 2026 07:28:00 GMT'), const Duration(seconds: 1));
    });

    test('kurucunun varsayılanı yeniden denemez', () async {
      var istekSayisi = 0;
      final servis = _servis((_) async {
        istekSayisi++;
        return _yanit({}, 529);
      });
      await expectLater(servis.gonder(sistem: 's', mesajlar: _mesajlar), throwsA(isA<ClaudeHatasi>()));
      expect(istekSayisi, 1);
    });

    // Gerçek bekleme sahte saatle sınanır: bekleme dolmadan ikinci istek gitmez.
    testWidgets('yeniden denemeden önce gerçekten beklenir', (tester) async {
      var istekSayisi = 0;
      final servis = ClaudeServisi(
        istemci: MockClient((_) async => ++istekSayisi == 1 ? _yanit({}, 529) : tamam()),
        anahtar: 'k',
        enCokYenidenDeneme: 2,
      );
      String? metin;
      servis.gonder(sistem: 's', mesajlar: _mesajlar).then<void>((y) => metin = y.metin);
      await tester.pump(const Duration(milliseconds: 900));
      expect(istekSayisi, 1);
      expect(metin, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(istekSayisi, 2);
      expect(metin, 'ok');
    });

    testWidgets('zaman aşımı yalnızca bir kez yeniden denenir', (tester) async {
      var istekSayisi = 0;
      final servis = ClaudeServisi(
        istemci: MockClient((_) {
          istekSayisi++;
          return Completer<http.Response>().future;
        }),
        anahtar: 'k',
        enCokYenidenDeneme: 2,
      );
      Object? yakalanan;
      servis.gonder(sistem: 's', mesajlar: _mesajlar).then<void>((_) {}, onError: (Object h) => yakalanan = h);
      await tester.pump(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 2));
      expect(istekSayisi, 2);
      expect(yakalanan, isNull);
      await tester.pump(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 5));
      expect(istekSayisi, 2);
      expect(
        yakalanan,
        isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.zamanAsimiMesaji),
      );
    });
  });

  group('token sınırı', () {
    ClaudeServisi kesik(String metin, {void Function(Map<String, dynamic>)? istekte}) => _servis((istek) async {
          istekte?.call(jsonDecode(istek.body) as Map<String, dynamic>);
          return _yanit({
            'stop_reason': 'max_tokens',
            'content': [
              if (metin.isNotEmpty) {'type': 'text', 'text': metin}
            ]
          });
        });

    test('çağrı türlerinin sınırları 4096 değil, ihtiyaca göredir', () {
      for (final sinir in [
        ClaudeServisi.sohbetTokenSiniri,
        ClaudeServisi.jsonTokenSiniri,
        ClaudeServisi.okumaMetniTokenSiniri,
        ClaudeServisi.tavsiyeTokenSiniri,
      ]) {
        expect(sinir, inInclusiveRange(200, 1024));
      }
    });

    test('jsonIste kendi sınırıyla ister; verilen sınır isteğe yansır', () async {
      final sinirlar = <Object?>[];
      final servis = _servis((istek) async {
        sinirlar.add((jsonDecode(istek.body) as Map)['max_tokens']);
        return _yanit({
          'content': [
            {'type': 'text', 'text': '{"a":1}'}
          ]
        });
      });
      await servis.jsonIste(sistem: 's', istem: 'i');
      await servis.jsonIste(sistem: 's', istem: 'i', maxTokens: 250);
      await servis.sor(sistem: 's', istem: 'i');
      expect(sinirlar, [ClaudeServisi.jsonTokenSiniri, 250, ClaudeServisi.sohbetTokenSiniri]);
    });

    test('yarıda kesilen JSON "beklenmedik yanıt" değil, "yarıda kesildi" hatası verir', () async {
      await expectLater(
        kesik('{"skor": 80, "geribildirim": "Good job, but you sk').jsonIste(sistem: 's', istem: 'i'),
        throwsA(isA<ClaudeHatasi>()
            .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.yanitKesildiMesaji)
            .having((h) => h.ayrinti, 'ayrıntı', contains('max_tokens'))),
      );
    });

    test('yarıda kesilen sohbet yanıtı metin olarak döner ve işaretlenir', () async {
      final yanit = await kesik('Hello there, I was').gonder(sistem: 's', mesajlar: _mesajlar);
      expect(yanit.metin, 'Hello there, I was');
      expect(yanit.kesildi, isTrue);
      expect(await kesik('Hello there, I was').sor(sistem: 's', istem: 'i'), 'Hello there, I was');
    });

    test('kesilirseHata istenirse yarım metin dönmez', () async {
      await expectLater(
        kesik('Hello there, I was').sor(sistem: 's', istem: 'i', kesilirseHata: true),
        throwsA(isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.yanitKesildiMesaji)),
      );
    });

    test('sınır dolup hiç metin gelmezse "boş yanıt" değil, "yarıda kesildi" denir', () async {
      await expectLater(
        kesik('').gonder(sistem: 's', mesajlar: _mesajlar),
        throwsA(isA<ClaudeHatasi>().having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.yanitKesildiMesaji)),
      );
    });

    test('tamamlanan yanıt kesildi olarak işaretlenmez', () async {
      final servis = _servis((_) async => _yanit({
            'stop_reason': 'end_turn',
            'content': [
              {'type': 'text', 'text': 'ok'}
            ]
          }));
      expect((await servis.gonder(sistem: 's', mesajlar: _mesajlar)).kesildi, isFalse);
    });
  });

  group('jsonIste', () {
    ClaudeServisi metinle(String metin) => _servis((_) async => _yanit({
          'content': [
            {'type': 'text', 'text': metin}
          ]
        }));

    test('çitli blok', () async {
      expect(await metinle('```json\n{"skor": 80}\n```').jsonIste(sistem: 's', istem: 'i'), {'skor': 80});
    });
    test('metin içinde JSON', () async {
      expect(await metinle('Sure! {"a":1} hope it helps').jsonIste(sistem: 's', istem: 'i'), {'a': 1});
    });
    test('bozuk JSON ClaudeHatasi verir', () async {
      // Yanıtın kendisi ne mesaja ne ayrıntıya yazılır; yalnızca uzunluğu kalır.
      await expectLater(
        metinle('not json').jsonIste(sistem: 's', istem: 'i'),
        throwsA(isA<ClaudeHatasi>()
            .having((h) => h.kullaniciMesaji, 'mesaj', ClaudeServisi.beklenmedikYanitMesaji)
            .having((h) => h.ayrinti, 'ayrıntı', isNot(contains('not json')))
            .having((h) => h.ayrinti, 'ayrıntı', contains('8 karakter'))),
      );
      await expectLater(metinle('{broken').jsonIste(sistem: 's', istem: 'i'), throwsA(isA<ClaudeHatasi>()));
      await expectLater(metinle('[1,2]').jsonIste(sistem: 's', istem: 'i'), throwsA(isA<ClaudeHatasi>()));
    });
  });
}
