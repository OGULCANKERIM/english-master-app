import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/tekrar.dart';

void main() {
  final bugun = DateTime(2027, 1, 20, 15);
  DateTime gun(int sonra) => bugun.add(Duration(days: sonra));

  group('bilemedi', () {
    test('kelime 1. kutuya girer ve yarın sorulur; bugün tekrarı gelmez', () {
      final deste = TekrarDestesi.bos.bilemedi(' Apple ', bugun);
      expect(deste.sayi, 1);
      expect(deste.icinde('apple'), isTrue);
      expect(
        deste.icinde('APPLE'),
        isTrue,
        reason: 'büyük-küçük harfe bakılmaz',
      );
      expect(deste.kayit('apple')!.kutu, 1);
      expect(deste.kayit('apple')!.sonraki, '2027-01-21');
      expect(deste.kayit('apple')!.yanlis, 1);
      expect(deste.tekrariGelenler(bugun), isEmpty);
      expect(deste.tekrariGelenler(gun(1)), ['apple']);
    });

    test(
      'ileri kutudaki kelime bilinemeyince 1. kutuya döner, yanlış sayısı artar',
      () {
        var deste = TekrarDestesi.bos.bilemedi('apple', bugun);
        deste = deste.bildi('apple', gun(1)).bildi('apple', gun(3));
        expect(deste.kayit('apple')!.kutu, 3);
        deste = deste.bilemedi('apple', gun(7));
        expect(deste.kayit('apple')!.kutu, 1);
        expect(deste.kayit('apple')!.yanlis, 2);
        expect(deste.kayit('apple')!.sonraki, '2027-01-28');
      },
    );

    test('boş kelime desteye girmez', () {
      expect(TekrarDestesi.bos.bilemedi('   ', bugun).bosMu, isTrue);
    });

    test(
      'sınır aşılınca en ileri kutudaki kelime düşer, yeni kelime kalır',
      () {
        var deste = TekrarDestesi.bos.bilemedi('ileri', bugun);
        deste = deste.bildi('ileri', gun(1));
        for (var i = 0; i < tekrarDesteSiniri - 1; i++) {
          deste = deste.bilemedi('w$i', gun(1));
        }
        expect(deste.sayi, tekrarDesteSiniri);
        deste = deste.bilemedi('yeni', gun(1));
        expect(deste.sayi, tekrarDesteSiniri);
        expect(deste.icinde('yeni'), isTrue);
        expect(
          deste.icinde('ileri'),
          isFalse,
          reason: '2. kutudaki kelime düştü',
        );
      },
    );
  });

  group('bildi', () {
    test(
      'kutular 1, 2, 4, 7, 15 gün aralıkla ilerler; son kutudan sonra kelime çıkar',
      () {
        var deste = TekrarDestesi.bos.bilemedi('apple', bugun);
        var simdi = gun(1);
        final beklenen = [2, 4, 7, 15];
        for (var kutu = 2; kutu <= tekrarKutuSayisi; kutu++) {
          deste = deste.bildi('apple', simdi);
          expect(deste.kayit('apple')!.kutu, kutu);
          final sonraki = DateTime.parse(deste.kayit('apple')!.sonraki);
          final fark = DateTime.utc(
            sonraki.year,
            sonraki.month,
            sonraki.day,
          ).difference(DateTime.utc(simdi.year, simdi.month, simdi.day)).inDays;
          expect(fark, beklenen[kutu - 2]);
          simdi = simdi.add(Duration(days: fark));
        }
        deste = deste.bildi('apple', simdi);
        expect(
          deste.icinde('apple'),
          isFalse,
          reason: '5. kutuda bilinen kelime öğrenilmiştir',
        );
      },
    );

    test(
      'tekrarı gelmemiş kelime ilerlemez (aynı gün ikinci deneme sayılmaz)',
      () {
        final deste = TekrarDestesi.bos.bilemedi('apple', bugun);
        final ayni = deste.bildi('apple', bugun);
        expect(identical(ayni, deste), isTrue);
        expect(ayni.kayit('apple')!.kutu, 1);
      },
    );

    test('destede olmayan kelime desteye girmez', () {
      final deste = TekrarDestesi.bos.bildi('apple', bugun);
      expect(deste.bosMu, isTrue);
    });

    test('ay sonunda tarih doğru ilerler', () {
      final deste = TekrarDestesi.bos.bilemedi(
        'apple',
        DateTime(2027, 1, 31, 23, 30),
      );
      expect(deste.kayit('apple')!.sonraki, '2027-02-01');
    });
  });

  group('sıralama', () {
    final deste = TekrarDestesi.bos
        .bilemedi('cat', gun(-5))
        .bildi('cat', gun(-4))
        .bilemedi('dog', gun(-3))
        .bilemedi('bird', gun(-2))
        .bilemedi('bird', gun(-1))
        .bilemedi('bird', gun(-1))
        .bilemedi('fish', bugun);

    test('tekrarı gelenler: önce alt kutu, sonra en çok geciken', () {
      // cat 2. kutuda (tekrarı 2 gün önce geldi); dog ve bird 1. kutuda; fish yarın.
      expect(deste.tekrariGelenler(bugun), ['dog', 'bird', 'cat']);
    });

    test('hepsi: tekrarı gelenler önde, kalanlar tekrar gününe göre', () {
      expect(deste.hepsi(bugun), ['dog', 'bird', 'cat', 'fish']);
    });

    test('en çok yanlış yapılanlar', () {
      expect(deste.enCokYanlis(2), ['bird', 'cat']);
      expect(deste.enCokYanlis(0), isEmpty);
      expect(deste.enCokYanlis(10), hasLength(4));
      expect(TekrarDestesi.bos.enCokYanlis(5), isEmpty);
    });
  });

  group('saklama', () {
    test('harita JSON üzerinden gidip aynı desteyle döner', () {
      final deste = TekrarDestesi.bos
          .bilemedi('apple', bugun)
          .bilemedi('pear', gun(1))
          .bildi('apple', gun(1));
      final donen = TekrarDestesi.haritadan(
        jsonDecode(jsonEncode(deste.haritaya())),
      );
      expect(donen.haritaya(), deste.haritaya());
    });

    test('bozuk kayıtlar atılır, çökme olmaz', () {
      final deste = TekrarDestesi.haritadan({
        'apple': {'k': 2, 's': '2027-01-21', 'y': 3},
        'kutusuz': {'s': '2027-01-21'},
        'kotuKutu': {'k': 9, 's': '2027-01-21'},
        'kotuGun': {'k': 1, 's': 'yarın'},
        'Buyuk': {'k': 1, 's': '2027-01-21'},
        '': {'k': 1, 's': '2027-01-21'},
        'yanlissiz': {'k': 1, 's': '2027-01-21', 'y': -4},
        'duz': 'metin',
      });
      expect(deste.sayi, 2);
      expect(deste.kayit('apple')!.yanlis, 3);
      expect(deste.kayit('yanlissiz')!.yanlis, 1);
      expect(TekrarDestesi.haritadan('bozuk').bosMu, isTrue);
      expect(TekrarDestesi.haritadan(null).bosMu, isTrue);
    });
  });
}
