import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yeni_english/core/claude_servisi.dart';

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
    expect(govde['max_tokens'], 4096);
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
