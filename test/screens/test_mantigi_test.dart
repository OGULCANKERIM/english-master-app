import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';

void main() {
  Map<String, String> kelime(
    String ing, {
    String lvl = 'A1',
    String type = 'n',
    String? tr,
  }) => {
    'ing': ing,
    'tr': tr ?? '$ing-tr',
    'type': type,
    'lvl': lvl,
    'sentence': '',
  };

  group('testKelimeleriniSec', () {
    final liste = [
      for (var i = 0; i < 30; i++) kelime('a$i'),
      for (var i = 0; i < 30; i++) kelime('b$i', lvl: 'B1'),
    ];

    test('yalnızca seçili seviyeden, en çok on farklı kelime gelir', () {
      final secilen = testKelimeleriniSec(
        liste,
        seviye: 'A1',
        rastgele: Random(1),
      );
      expect(secilen, hasLength(testSoruSayisi));
      expect(secilen.every((k) => k['lvl'] == 'A1'), isTrue);
      expect(secilen.map((k) => k['ing']).toSet(), hasLength(testSoruSayisi));
    });

    test('seviyede az kelime varsa hepsi gelir; kelime yoksa boş döner', () {
      final az = [kelime('x'), kelime('y'), kelime('z', lvl: 'B1')];
      expect(testKelimeleriniSec(az, seviye: 'A1'), hasLength(2));
      expect(testKelimeleriniSec(az, seviye: 'C2'), isEmpty);
    });

    test('zorlanılan kelimelerden en çok beşi teste girer', () {
      final zorlar = ['a3', 'a7', 'a11', 'a12', 'a13', 'a20', 'a21', 'b2'];
      for (var tohum = 0; tohum < 5; tohum++) {
        final secilen = testKelimeleriniSec(
          liste,
          seviye: 'A1',
          oncelikli: zorlar,
          rastgele: Random(tohum),
        );
        final zorSayisi = secilen
            .where((k) => zorlar.contains(k['ing']))
            .length;
        expect(secilen, hasLength(testSoruSayisi));
        expect(
          zorSayisi,
          greaterThanOrEqualTo(testZorKelimePayi),
          reason: 'beş zor kelime kesin girer',
        );
        expect(
          secilen.any((k) => k['ing'] == 'b2'),
          isFalse,
          reason: 'başka seviyenin zor kelimesi girmez',
        );
      }
    });

    test('az sayıda zor kelime varsa hepsi teste girer', () {
      final secilen = testKelimeleriniSec(
        liste,
        seviye: 'A1',
        oncelikli: ['a5', 'A9'.toLowerCase()],
        rastgele: Random(3),
      );
      expect(secilen.map((k) => k['ing']), containsAll(['a5', 'a9']));
    });

    test(
      'aynı yazılış iki satırdaysa bir kez sorulur; eksik satır sorulmaz',
      () {
        final tekrarli = [
          kelime('cat'),
          kelime('Cat', tr: 'kedi (2)'),
          kelime('dog'),
          {'ing': '', 'tr': 'boş', 'type': 'n', 'lvl': 'A1', 'sentence': ''},
          {'ing': 'bird', 'tr': '', 'type': 'n', 'lvl': 'A1', 'sentence': ''},
        ];
        final secilen = testKelimeleriniSec(tekrarli, seviye: 'A1');
        expect(secilen, hasLength(2));
      },
    );
  });

  group('celdiricileriSec', () {
    test('önce aynı seviye ve aynı türden üç şık gelir', () {
      final liste = [
        kelime('run', type: 'v'),
        kelime('eat', type: 'v'),
        kelime('go', type: 'v'),
        kelime('see', type: 'v'),
        kelime('table'),
        kelime('chair'),
        kelime('fly', type: 'v', lvl: 'B1'),
      ];
      final siklar = celdiricileriSec(liste.first, liste, rastgele: Random(2));
      expect(siklar, unorderedEquals(['eat-tr', 'go-tr', 'see-tr']));
    });

    test(
      'aynı türden yetmezse aynı seviyeden, o da yetmezse bütün listeden tamamlanır',
      () {
        final liste = [
          kelime('run', type: 'v'),
          kelime('eat', type: 'v'),
          kelime('table'),
          kelime('fly', type: 'v', lvl: 'B1'),
          kelime('cloud', lvl: 'C1'),
        ];
        final siklar = celdiricileriSec(
          liste.first,
          liste,
          rastgele: Random(2),
        );
        expect(siklar, hasLength(3));
        expect(siklar.take(2), [
          'eat-tr',
          'table-tr',
        ], reason: 'önce aynı tür, sonra aynı seviye');
        expect(['fly-tr', 'cloud-tr'], contains(siklar.last));
      },
    );

    test('doğru anlam ve yinelenen anlamlar şık olmaz', () {
      final liste = [
        kelime('big', tr: 'büyük'),
        kelime('large', tr: 'büyük'),
        kelime('small', tr: 'küçük'),
        kelime('tiny', tr: 'küçük'),
        kelime('tall', tr: 'uzun'),
        kelime('short', tr: 'kısa'),
      ];
      final siklar = celdiricileriSec(liste.first, liste, rastgele: Random(5));
      expect(siklar, unorderedEquals(['küçük', 'uzun', 'kısa']));
    });

    test('listede yeterli farklı anlam yoksa üçten az şık döner', () {
      final liste = [kelime('a'), kelime('b')];
      expect(celdiricileriSec(liste.first, liste), ['b-tr']);
    });
  });

  group('deste yardımcıları', () {
    final liste = [
      kelime('Apple'),
      kelime('pear'),
      kelime('plum'),
      kelime('apple', tr: 'ikinci'),
    ];

    test(
      'kelimeleriBul: verilen sırayla, listede olanlar; ilk satır alınır',
      () {
        final bulunan = kelimeleriBul(liste, ['plum', 'yok', 'apple']);
        expect(bulunan.map((k) => k['ing']), ['plum', 'Apple']);
      },
    );

    test(
      'tekrarlariOneAl: gelenler başa alınır, destede ikinci kez yer almaz',
      () {
        final deste = [liste[1], liste[2], liste[0]];
        final sonuc = tekrarlariOneAl(deste, [liste[2]]);
        expect(sonuc.map((k) => k['ing']), ['plum', 'pear', 'Apple']);
        expect(identical(tekrarlariOneAl(deste, const []), deste), isTrue);
      },
    );

    test('tekrarlariOneAl: başka seviyeden gelen kelime de başa eklenir', () {
      final baska = kelime('cloud', lvl: 'C1');
      final sonuc = tekrarlariOneAl([liste[1]], [baska]);
      expect(sonuc.map((k) => k['ing']), ['cloud', 'pear']);
    });
  });
}
