import 'dart:ui' show AppLifecycleState;

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/sohbet/sohbet_mantigi.dart';

import 'sahte_sohbet_kaynagi.dart';

void main() {
  final simdi = DateTime(2027, 1, 1, 10, 30);

  group('gunEtiketi', () {
    test('bugün ve dün adıyla yazılır', () {
      expect(gunEtiketi(DateTime(2027, 1, 1, 0, 1), simdi), 'Bugün');
      expect(gunEtiketi(DateTime(2027, 1, 1, 23, 59), simdi), 'Bugün');
      expect(gunEtiketi(DateTime(2026, 12, 31, 23, 59), simdi), 'Dün');
      expect(gunEtiketi(DateTime(2026, 12, 31, 0, 0), simdi), 'Dün');
    });

    test('dün, saat farkına değil takvim gününe bakar', () {
      // 25 saat önce ama takvimde dün.
      expect(gunEtiketi(DateTime(2027, 3, 9, 22), DateTime(2027, 3, 10, 23)), 'Dün');
      // 10 dakika önce ama takvimde dün.
      expect(gunEtiketi(DateTime(2027, 3, 9, 23, 55), DateTime(2027, 3, 10, 0, 5)), 'Dün');
    });

    test('daha eski gün tarihle, başka yıl yılıyla yazılır', () {
      expect(gunEtiketi(DateTime(2027, 3, 3), DateTime(2027, 3, 10)), '3 Mart');
      expect(gunEtiketi(DateTime(2027, 2, 14), DateTime(2027, 8, 19)), '14 Şubat');
      expect(gunEtiketi(DateTime(2026, 12, 30), simdi), '30 Aralık 2026');
      expect(gunEtiketi(DateTime(2025, 8, 5), simdi), '5 Ağustos 2025');
    });
  });

  test('mesajSaati iki haneli saat ve dakika yazar; zaman yoksa boştur', () {
    expect(mesajSaati(DateTime(2027, 1, 1, 9, 5)), '09:05');
    expect(mesajSaati(DateTime(2027, 1, 1, 23, 40)), '23:40');
    expect(mesajSaati(null), '');
  });

  group('gunAyiricisiGerekir', () {
    final liste = [
      mesaj('5', 'o1', 'gönderiliyor', null, bekliyor: true),
      mesaj('4', 'o1', 'bugün 2', DateTime(2027, 1, 1, 9)),
      mesaj('3', 'e1', 'bugün 1', DateTime(2027, 1, 1, 8)),
      mesaj('2', 'e1', 'dün', DateTime(2026, 12, 31, 20)),
      mesaj('1', 'o1', 'eski', DateTime(2026, 12, 20, 20)),
    ];

    test('her günün en eski mesajının üstüne ayırıcı gelir', () {
      expect(
        [for (var i = 0; i < liste.length; i++) gunAyiricisiGerekir(liste, i, simdi)],
        [false, false, true, true, true],
      );
    });

    test('zamanı henüz gelmemiş mesaj bugünün sayılır', () {
      final yalnizDun = [liste[0], liste[3]];
      expect(gunAyiricisiGerekir(yalnizDun, 0, simdi), isTrue);
    });
  });

  group('mesajlariBirlestir', () {
    Mesaj m(String id, int dakika) => mesaj(id, 'o1', id, DateTime(2027, 1, 1, 10, dakika));
    List<String> kimlikler(List<Mesaj> liste) => [for (final x in liste) x.id];

    test('canlı liste olduğu gibi başta kalır', () {
      final canli = [mesaj('yeni', 'o1', 'x', null, bekliyor: true), m('b', 5), m('a', 1)];
      expect(kimlikler(mesajlariBirlestir(canli: canli, onceki: const [])), ['yeni', 'b', 'a']);
    });

    test('önceden yüklenen eski mesajlar canlının arkasına, yeniden eskiye eklenir', () {
      final canli = [m('d', 40), m('c', 30)];
      final onceki = [m('d', 40), m('c', 30), m('a', 10), m('b', 20)];
      expect(kimlikler(mesajlariBirlestir(canli: canli, onceki: onceki)), ['d', 'c', 'b', 'a']);
    });

    test('canlı pencereden kayan mesaj listede kalır', () {
      final onceki = [m('c', 30), m('b', 20), m('a', 10)];
      final canli = [m('d', 40), m('c', 30), m('b', 20)];
      expect(kimlikler(mesajlariBirlestir(canli: canli, onceki: onceki)), ['d', 'c', 'b', 'a']);
    });

    test('sunucunun reddettiği (canlıdan silinen) mesaj atılır', () {
      final onceki = [mesaj('red', 'o1', 'x', null, bekliyor: true), m('b', 20), m('a', 10)];
      final canli = [m('b', 20), m('a', 10)];
      expect(kimlikler(mesajlariBirlestir(canli: canli, onceki: onceki)), ['b', 'a']);
      // Zamanı canlı pencerenin içinde kalan ama canlıda olmayan mesaj da atılır.
      expect(kimlikler(mesajlariBirlestir(canli: [m('c', 30), m('a', 10)], onceki: [m('b', 20)])), ['c', 'a']);
    });

    test('canlı liste boşsa sonuç boştur', () {
      expect(mesajlariBirlestir(canli: const [], onceki: [m('a', 10)]), isEmpty);
    });

    test('aynı mesaj iki kez yer almaz; canlıdaki hâli geçerlidir', () {
      final onceki = [mesaj('a', 'o1', 'a', null, bekliyor: true)];
      final sonuc = mesajlariBirlestir(canli: [m('a', 10)], onceki: onceki);
      expect(sonuc, hasLength(1));
      expect(sonuc.single.bekliyor, isFalse);
    });
  });

  test('enEskiZaman zamanı bilinen en eski mesajı bulur', () {
    expect(enEskiZaman(const []), isNull);
    expect(enEskiZaman([mesaj('x', 'o1', 'x', null, bekliyor: true)]), isNull);
    expect(
      enEskiZaman([
        mesaj('x', 'o1', 'x', null, bekliyor: true),
        mesaj('b', 'o1', 'b', DateTime(2027, 1, 1, 9)),
        mesaj('a', 'o1', 'a', DateTime(2027, 1, 1, 8)),
      ]),
      DateTime(2027, 1, 1, 8),
    );
  });

  group('gorulduMu', () {
    final benim = mesaj('1', 'o1', 'selam', DateTime(2027, 1, 1, 9));

    test('karşı tarafın okunmamışı sıfırsa görülmüştür', () {
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: 'o1', sonMesajim: benim), isTrue);
      final egitmeninki = mesaj('2', 'e1', 'merhaba', DateTime(2027, 1, 1, 9));
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: 'e1', sonMesajim: egitmeninki), isTrue);
    });

    test('karşı tarafın okunmamışı varsa görülmemiştir; kendi sayacım sonucu etkilemez', () {
      expect(gorulduMu(sohbet: sohbetBelgesi(okunmamisEgitmen: 1), ben: 'o1', sonMesajim: benim), isFalse);
      expect(gorulduMu(sohbet: sohbetBelgesi(okunmamisOgrenci: 4), ben: 'o1', sonMesajim: benim), isTrue);
    });

    test('gönderilmekte olan mesaj, başkasının mesajı ya da eksik bilgi görülmüş sayılmaz', () {
      final bekleyen = mesaj('3', 'o1', 'selam', null, bekliyor: true);
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: 'o1', sonMesajim: bekleyen), isFalse);
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: 'e1', sonMesajim: benim), isFalse);
      expect(gorulduMu(sohbet: null, ben: 'o1', sonMesajim: benim), isFalse);
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: null, sonMesajim: benim), isFalse);
      expect(gorulduMu(sohbet: sohbetBelgesi(), ben: 'yabanci', sonMesajim: mesaj('4', 'yabanci', 'x', DateTime(2027))), isFalse);
    });
  });

  test('sonMesajimKimligi en yeni kendi mesajımı bulur', () {
    final liste = [
      mesaj('3', 'e1', 'c', DateTime(2027, 1, 1, 9)),
      mesaj('2', 'o1', 'b', DateTime(2027, 1, 1, 8)),
      mesaj('1', 'o1', 'a', DateTime(2027, 1, 1, 7)),
    ];
    expect(sonMesajimKimligi(liste, 'o1'), '2');
    expect(sonMesajimKimligi(liste, 'e1'), '3');
    expect(sonMesajimKimligi(liste, 'baska'), isNull);
    expect(sonMesajimKimligi(liste, null), isNull);
  });

  test('okunduSayilirMi yalnızca uygulama öndeyken ve sayfa en üstteyken doğrudur', () {
    expect(okunduSayilirMi(yasamDongusu: AppLifecycleState.resumed, rotaUstte: true), isTrue);
    expect(okunduSayilirMi(yasamDongusu: null, rotaUstte: true), isTrue);
    expect(okunduSayilirMi(yasamDongusu: AppLifecycleState.resumed, rotaUstte: false), isFalse);
    for (final durum in AppLifecycleState.values) {
      if (durum == AppLifecycleState.resumed) continue;
      expect(okunduSayilirMi(yasamDongusu: durum, rotaUstte: true), isFalse, reason: '$durum');
    }
  });

  group('geriKonacakMetin', () {
    test('kutu boşsa gönderilemeyen metin geri gelir', () {
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: ''), 'selam');
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: '  '), 'selam');
    });

    test('kutuda yeni yazı varsa eski metin başına eklenir', () {
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: 'yeni'), 'selam\nyeni');
    });

    test('kutuda aynı metin varsa dokunulmaz', () {
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: 'selam'), isNull);
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: '  selam \n'), isNull);
      expect(geriKonacakMetin(gonderilemeyen: 'selam', kutudaki: 'selam!'), 'selam\nselam!');
    });

    test('ikisi sınırı aşıyorsa kutuya dokunulmaz', () {
      expect(geriKonacakMetin(gonderilemeyen: 'a' * 600, kutudaki: 'b' * 400), isNull);
      expect(geriKonacakMetin(gonderilemeyen: 'a' * 599, kutudaki: 'b' * 400), hasLength(mesajUzunlukSiniri));
    });
  });
}
