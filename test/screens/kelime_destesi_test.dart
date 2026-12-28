import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';

Map<String, String> k(String ing, String type, {String lvl = 'A1'}) =>
    {'ing': ing, 'tr': '$ing-tr', 'type': type, 'lvl': lvl, 'sentence': ''};

List<String> adlar(List<dynamic> liste) => [for (final oge in liste) (oge as Map)['ing'] as String];

void main() {
  group('kelimeleriFiltrele', () {
    final kelimeler = [
      k('apple', 'n'),
      k('run', 'v'),
      k('angry', 'adj'),
      k('abroad', 'adv', lvl: 'B1'),
      k('ask', 'v', lvl: 'A2'),
    ];

    List<String> sonuc({String seviye = 'A1', String tur = 'All', String harf = 'All'}) =>
        adlar(kelimeleriFiltrele(kelimeler, seciliSeviye: seviye, seciliTur: tur, seciliHarf: harf));

    test('yalnızca seçili seviyedeki kelimeler gelir, sıra korunur', () {
      expect(sonuc(), ['apple', 'run', 'angry']);
      expect(sonuc(seviye: 'B1'), ['abroad']);
      expect(sonuc(seviye: 'C2'), isEmpty);
    });

    test('tür filtresi', () {
      expect(sonuc(tur: 'v'), ['run']);
      expect(sonuc(tur: 'adj'), ['angry']);
    });

    test('tür, seçilenle başlıyorsa da uyar ("v" seçiliyken "v phrasal")', () {
      final liste = [k('give up', 'v phrasal'), k('table', 'n')];
      expect(adlar(kelimeleriFiltrele(liste, seciliSeviye: 'A1', seciliTur: 'v', seciliHarf: 'All')), ['give up']);
    });

    test('harf filtresi büyük-küçük harfe bakmaz', () {
      expect(sonuc(harf: 'A'), ['apple', 'angry']);
      expect(sonuc(harf: 'R'), ['run']);
      expect(sonuc(harf: 'Z'), isEmpty);
    });

    test('filtreler birlikte uygulanır', () {
      expect(sonuc(tur: 'adj', harf: 'A'), ['angry']);
      expect(sonuc(tur: 'v', harf: 'A'), isEmpty);
    });
  });

  group('tureGoreDiz', () {
    test('türler sabit sırayla gelir: isim, fiil, sıfat, zarf, ...', () {
      final dizili = tureGoreDiz([k('quickly', 'adv'), k('big', 'adj'), k('go', 'v'), k('dog', 'n'), k('wow', 'excl')]);
      expect(adlar(dizili), ['dog', 'go', 'big', 'quickly', 'wow']);
    });

    test('hiçbir kelime kaybolmaz ya da çoğalmaz', () {
      final liste = [for (var i = 0; i < 30; i++) k('w$i', ['n', 'v', 'adj'][i % 3])];
      final dizili = tureGoreDiz(liste, rastgele: Random(1));
      expect(adlar(dizili).toSet(), adlar(liste).toSet());
      expect(dizili.length, liste.length);
    });

    test('her tür kendi içinde karışır ama türler birbirine girmez', () {
      final liste = [for (var i = 0; i < 20; i++) k('w$i', i.isEven ? 'n' : 'v')];
      final dizili = tureGoreDiz(liste, rastgele: Random(7));
      final turler = [for (final oge in dizili) (oge as Map)['type']];
      expect(turler.sublist(0, 10), everyElement('n'));
      expect(turler.sublist(10), everyElement('v'));
      expect(adlar(dizili), isNot(adlar(tureGoreDiz(liste, rastgele: Random(8)))));
    });

    test('aynı tohumla aynı sıra çıkar', () {
      final liste = [for (var i = 0; i < 10; i++) k('w$i', 'n')];
      expect(adlar(tureGoreDiz(liste, rastgele: Random(3))), adlar(tureGoreDiz(liste, rastgele: Random(3))));
    });

    test('ilk kelimesi bilinen bir tür olan bileşik tür o gruba girer', () {
      expect(adlar(tureGoreDiz([k('big', 'adj'), k('give up', 'v phrasal')])), ['give up', 'big']);
    });

    test('boş ya da tanınmayan tür isimlerin arasına girer', () {
      final dizili = tureGoreDiz([k('go', 'v'), k('gizem', ''), k('tuhaf', 'xyz')]);
      expect(adlar(dizili).sublist(0, 2).toSet(), {'gizem', 'tuhaf'});
      expect(adlar(dizili).last, 'go');
    });

    test('boş liste boş döner', () {
      expect(tureGoreDiz(const []), isEmpty);
    });
  });
}
