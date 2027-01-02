import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/okuma.dart';

void main() {
  group('seviyeye göre uzunluk ve sınır', () {
    test('metin seviyeyle uzar; aralıklar tutarlıdır', () {
      var oncekiEnCok = 0;
      var oncekiSinir = 0;
      for (final seviye in ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']) {
        final uzunluk = okumaUzunlugu(seviye);
        expect(uzunluk.enAz, lessThan(uzunluk.enCok), reason: seviye);
        expect(uzunluk.enCok, greaterThan(oncekiEnCok), reason: seviye);
        expect(
          okumaMetniTokenSiniri(seviye),
          greaterThan(oncekiSinir),
          reason: seviye,
        );
        // Kelime başına kabaca 1,4 token; sorular ve düşünme payı için en az iki katı ayrılır.
        expect(
          okumaMetniTokenSiniri(seviye),
          greaterThan(uzunluk.enCok * 3),
          reason: seviye,
        );
        expect(
          okumaMetniTokenSiniri(seviye),
          lessThanOrEqualTo(2000),
          reason: seviye,
        );
        oncekiEnCok = uzunluk.enCok;
        oncekiSinir = okumaMetniTokenSiniri(seviye);
      }
      expect(okumaUzunlugu('A1'), (enAz: 40, enCok: 60));
      expect(okumaUzunlugu('C2').enCok, 260);
    });

    test('tanınmayan seviye A2 sayılır', () {
      expect(okumaUzunlugu('??'), okumaUzunlugu('A2'));
      expect(okumaMetniTokenSiniri(''), okumaMetniTokenSiniri('A2'));
    });

    test('istem seviyeyi, kelime aralığını ve JSON biçimini taşır', () {
      final istem = okumaMetniIstemi('B1');
      expect(istem, contains('90-130 words'));
      expect(istem, contains('B1 level'));
      expect(istem, contains('"sorular"'));
      expect(istem, contains('numbers as words'));
    });

    test('Türkçe açıklama yalnızca A1 ve A2 içindir', () {
      expect(turkceAciklamaSeviyesiMi('A1'), isTrue);
      expect(turkceAciklamaSeviyesiMi('A2'), isTrue);
      for (final seviye in ['B1', 'B2', 'C1', 'C2', '']) {
        expect(turkceAciklamaSeviyesiMi(seviye), isFalse, reason: seviye);
      }
    });
  });

  group('okumaIceriginiCoz', () {
    String yanit(
      Object? sorular, {
      String metin = 'Tom has a dog. It is brown.',
    }) => jsonEncode({'metin': metin, 'sorular': sorular});

    test('metin ve üç soru çözülür', () {
      final icerik = okumaIceriginiCoz(
        yanit([
          for (var i = 0; i < 3; i++)
            {
              'soru': 'Question $i?',
              'secenekler': ['a$i', 'b$i', 'c$i'],
              'dogru': i,
            },
        ]),
      );
      expect(icerik.metin, 'Tom has a dog. It is brown.');
      expect(icerik.sorular, hasLength(3));
      expect(icerik.sorular[1].soru, 'Question 1?');
      expect(icerik.sorular[1].secenekler, ['a1', 'b1', 'c1']);
      expect(icerik.sorular[2].dogru, 2);
    });

    test('```json bloğu içindeki yanıt da çözülür', () {
      final icerik = okumaIceriginiCoz('```json\n${yanit(const [])}\n```');
      expect(icerik.metin, 'Tom has a dog. It is brown.');
      expect(icerik.sorular, isEmpty);
    });

    test(
      'bozuk sorular atılır, geçerli olanlar kalır; üçten fazlası alınmaz',
      () {
        final gecerli = {
          'soru': 'Q?',
          'secenekler': ['a', 'b', 'c'],
          'dogru': '1',
        };
        final icerik = okumaIceriginiCoz(
          yanit([
            {
              'soru': '',
              'secenekler': ['a', 'b'],
              'dogru': 0,
            },
            {
              'soru': 'Tek şık?',
              'secenekler': ['a'],
              'dogru': 0,
            },
            {
              'soru': 'Sıra dışı?',
              'secenekler': ['a', 'b'],
              'dogru': 2,
            },
            {
              'soru': 'Eksi?',
              'secenekler': ['a', 'b'],
              'dogru': -1,
            },
            {
              'soru': 'Aynı şık?',
              'secenekler': ['a', 'a', 'b'],
              'dogru': 0,
            },
            {
              'soru': 'Doğrusuz?',
              'secenekler': ['a', 'b'],
            },
            {
              'soru': 'Beş şık?',
              'secenekler': ['a', 'b', 'c', 'd', 'e'],
              'dogru': 0,
            },
            'metin',
            gecerli,
            gecerli,
            gecerli,
            gecerli,
          ]),
        );
        expect(icerik.sorular, hasLength(3));
        expect(
          icerik.sorular.first.dogru,
          1,
          reason: 'metin olarak gelen sıra da okunur',
        );
      },
    );

    test('sorular alanı yoksa ya da liste değilse metin yine gelir', () {
      expect(okumaIceriginiCoz('{"metin": "Hi there."}').metin, 'Hi there.');
      expect(
        okumaIceriginiCoz('{"metin": "Hi there.", "sorular": "yok"}').sorular,
        isEmpty,
      );
    });

    test('JSON olmayan yanıtın tamamı metin sayılır, soru çıkmaz', () {
      final icerik = okumaIceriginiCoz('  Hello there. How are you?  ');
      expect(icerik.metin, 'Hello there. How are you?');
      expect(icerik.sorular, isEmpty);
    });

    test('süslü parantez içeren düz metin de metin sayılır', () {
      final icerik = okumaIceriginiCoz('He said {hello} to me.');
      expect(icerik.metin, 'He said {hello} to me.');
      expect(icerik.sorular, isEmpty);
    });

    test('JSON gibi başlayan ama çözülemeyen ya da metin alanı olmayan yanıt metin sayılmaz', () {
      expect(okumaIceriginiCoz('{"metin": "Tom said "hi" to me.", "sorular": []}').metin, isEmpty);
      expect(okumaIceriginiCoz('{"passage": "Tom has a dog."}').metin, isEmpty);
      expect(okumaIceriginiCoz('```json\n{"metin": "Tom has a dog.",}\n```').metin, isEmpty);
    });

    test('metni boş JSON boş metin döner; çağıran hata sayar', () {
      expect(
        okumaIceriginiCoz('{"metin": "  ", "sorular": []}').metin,
        isEmpty,
      );
      expect(okumaIceriginiCoz('{"metin": null}').metin, isEmpty);
    });
  });

  group('okumaKarsilastir', () {
    test('tam okuma: büyük harf ve noktalama fark sayılmaz', () {
      final sonuc = okumaKarsilastir(
        "Hello, there! How are you today?",
        'hello there how are you today',
      );
      expect(sonuc.puan, 100);
      expect(sonuc.okunamayanlar, isEmpty);
    });

    test(
      'atlanan kelimeler metindeki sırayla listelenir; puan tanınan kelime oranıdır',
      () {
        final sonuc = okumaKarsilastir(
          'The quick brown fox jumps over the lazy dog.',
          'the brown fox over the dog',
        );
        expect(sonuc.okunamayanlar, ['quick', 'jumps', 'lazy']);
        expect(sonuc.puan, 67, reason: '9 kelimeden 6');
      },
    );

    test(
      'yanlış tanınan kelime okunamamış sayılır; fazladan söylenen puan düşürmez',
      () {
        final sonuc = okumaKarsilastir(
          'I think it is three.',
          'um I sink it is three okay',
        );
        expect(sonuc.okunamayanlar, ['think']);
        expect(sonuc.puan, 80);
      },
    );

    test('sıra önemlidir: ters sırayla söylenen kelimeler eşleşmez', () {
      final sonuc = okumaKarsilastir('one two three', 'three two one');
      expect(sonuc.puan, 33);
      expect(sonuc.okunamayanlar, hasLength(2));
    });

    test('kesme işareti ve tire biçimleri eşitlenir', () {
      final sonuc = okumaKarsilastir(
        "It’s a well-known book; don't lose it.",
        "it's a well known book don't lose it",
      );
      expect(sonuc.puan, 100);
    });

    test('aynı kelime iki kez atlanırsa listede bir kez yer alır', () {
      final sonuc = okumaKarsilastir('the cat and the dog', 'cat and dog');
      expect(sonuc.okunamayanlar, ['the']);
      expect(sonuc.puan, 60);
    });

    test('tanınmayan kelime varken puan yuvarlanıp 100 olmaz', () {
      final kelimeler = [for (var i = 0; i < 300; i++) 'word$i'];
      final sonuc = okumaKarsilastir(kelimeler.join(' '), kelimeler.skip(1).join(' '));
      expect(sonuc.okunamayanlar, ['word0']);
      expect(sonuc.puan, 99);
    });

    test('hiçbir şey tanınmadıysa puan sıfırdır; boş hedef çökmez', () {
      expect(okumaKarsilastir('Hello there.', '').puan, 0);
      expect(okumaKarsilastir('Hello there.', '').okunamayanlar, [
        'hello',
        'there',
      ]);
      expect(okumaKarsilastir('', 'hello'), (
        puan: 0,
        okunamayanlar: const <String>[],
      ));
      expect(okumaKarsilastir('...', 'hello').puan, 0);
    });

    test('uzun metinde de çalışır (260 kelime)', () {
      final kelimeler = [for (var i = 0; i < 260; i++) 'word$i'];
      final okunan = [
        for (var i = 0; i < 260; i++)
          if (i % 10 != 0) 'word$i',
      ];
      final sonuc = okumaKarsilastir(kelimeler.join(' '), okunan.join(' '));
      expect(sonuc.puan, 90);
      expect(sonuc.okunamayanlar, hasLength(26));
    });
  });

  group('ipucu', () {
    test('A1-A2 öğrencisine Türkçe, B1 ve üstüne İngilizce ipucu istenir', () {
      String istem(String seviye) => okumaIpucuIstemi(
        seviye: seviye,
        hedefMetin: 'The quick brown fox.',
        okunan: 'the brown fox',
        okunamayanlar: const ['quick'],
      );
      expect(istem('A1'), contains('in Turkish'));
      expect(istem('A2'), contains('in Turkish'));
      expect(istem('B1'), isNot(contains('in Turkish')));
      expect(istem('B1'), contains('simple English'));
      for (final seviye in ['A1', 'B2']) {
        expect(
          istem(seviye),
          contains('The original text: "The quick brown fox."'),
        );
        expect(istem(seviye), contains('What I said: "the brown fox"'));
        expect(istem(seviye), contains('not recognized: quick'));
        expect(istem(seviye), contains('"geribildirim"'));
      }
    });

    test('uzun listede yalnızca ilk on iki kelime gider', () {
      final istem = okumaIpucuIstemi(
        seviye: 'B1',
        hedefMetin: 'x',
        okunan: 'y',
        okunamayanlar: [for (var i = 0; i < 30; i++) 'w$i'],
      );
      expect(istem, contains('w11'));
      expect(istem, isNot(contains('w12')));
    });

    test(
      'sistem metni telaffuz yargısını yasaklar; tam okuma notu seviyeye göre dildedir',
      () {
        expect(
          okumaIpucuSistemi,
          contains('never claim to judge pronunciation'),
        );
        expect(tamOkumaNotu('A1'), contains('Harika'));
        expect(tamOkumaNotu('B2'), contains('Great job'));
      },
    );
  });
}
