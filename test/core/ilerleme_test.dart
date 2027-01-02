import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/ilerleme.dart';

void main() {
  group('gunAnahtari ve gunuCoz', () {
    test('gün, verilen zamanın kendi alanlarından okunur ve sıfırla doldurulur', () {
      expect(gunAnahtari(DateTime(2027, 1, 5, 23, 59)), '2027-01-05');
      expect(gunAnahtari(DateTime(2027, 11, 30, 0, 0, 1)), '2027-11-30');
    });

    test('gece yarısını geçen çalışma yeni güne yazılır', () {
      expect(gunAnahtari(DateTime(2027, 3, 1, 0, 30)), '2027-03-01');
      expect(gunAnahtari(DateTime(2027, 2, 28, 23, 30)), '2027-02-28');
    });

    test('yerel saat ile UTC saati farklı günlere düşebilir; anahtar verilen saatin günüdür', () {
      final utc = DateTime.utc(2027, 1, 1, 22, 30);
      // Türkiye (UTC+3) için aynı an ertesi gündür.
      final turkiye = utc.add(const Duration(hours: 3));
      expect(gunAnahtari(utc), '2027-01-01');
      expect(gunAnahtari(turkiye), '2027-01-02');
    });

    test('geçerli anahtar çözülür, geçersiz biçim ve tarih null döner', () {
      expect(gunuCoz('2027-02-28'), DateTime.utc(2027, 2, 28));
      expect(gunuCoz('2027-02-30'), isNull);
      expect(gunuCoz('2027-13-01'), isNull);
      expect(gunuCoz('2027-1-5'), isNull);
      expect(gunuCoz('dün'), isNull);
      expect(gunuCoz(20270105), isNull);
      expect(gunuCoz(null), isNull);
    });
  });

  group('gunFarki', () {
    test('saatler değil takvim günleri karşılaştırılır', () {
      expect(gunFarki(DateTime(2027, 1, 5, 23, 50), DateTime(2027, 1, 6, 0, 10)), 1);
      expect(gunFarki(DateTime(2027, 1, 5, 0, 1), DateTime(2027, 1, 5, 23, 59)), 0);
      expect(gunFarki(DateTime(2027, 1, 6), DateTime(2027, 1, 5)), -1);
    });

    test('ay ve yıl sınırını, artık yılı doğru sayar', () {
      expect(gunFarki(DateTime(2026, 12, 31), DateTime(2027, 1, 1)), 1);
      expect(gunFarki(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2);
      expect(gunFarki(DateTime(2027, 2, 28), DateTime(2027, 3, 1)), 1);
    });

    test('yaz saati geçişinde (23 ya da 25 saatlik gün) fark yine 1 gündür', () {
      // Yerel saat dilimi ne olursa olsun alanlar UTC'ye taşınıp ölçülür.
      expect(gunFarki(DateTime(2027, 3, 27, 12), DateTime(2027, 3, 28, 12)), 1);
      expect(gunFarki(DateTime(2027, 10, 30, 23, 30), DateTime(2027, 10, 31, 0, 30)), 1);
    });
  });

  group('aktif günler', () {
    final bugun = DateTime(2027, 1, 20, 15);

    test('bugün eklenir; aynı gün iki kez eklenmez', () {
      final bir = aktifGunleriGuncelle(const [], bugun);
      expect(bir, ['2027-01-20']);
      expect(aktifGunleriGuncelle(bir, bugun.add(const Duration(hours: 3))), ['2027-01-20']);
    });

    test('14 günden eski günler düşer: 13 gün öncesi kalır, 14 gün öncesi gider', () {
      final sonuc = aktifGunleriGuncelle(const ['2027-01-06', '2027-01-07', '2027-01-19'], bugun);
      expect(sonuc, ['2027-01-07', '2027-01-19', '2027-01-20']);
    });

    test('gelecekteki, geçersiz ve yinelenen günler atılır; sonuç sıralıdır', () {
      final sonuc = gunleriAyikla(
        const ['2027-01-19', '2027-01-25', 'bozuk', 7, null, '2027-01-10', '2027-01-19'],
        bugun,
      );
      expect(sonuc, ['2027-01-10', '2027-01-19']);
    });

    test('şerit 14 ögedir: ilk öge 13 gün öncesi, son öge bugün', () {
      final serit = etkinlikSeridi(const ['2027-01-07', '2027-01-19', '2027-01-20', '2027-01-06'], bugun);
      expect(serit, hasLength(ilerlemeGunSayisi));
      expect(serit.first, isTrue, reason: '7 Ocak = 13 gün önce');
      expect(serit.last, isTrue, reason: 'bugün');
      expect(serit[12], isTrue, reason: 'dün');
      expect(serit.where((a) => a).length, 3, reason: '6 Ocak şeridin dışında');
    });

    test('şerit ay sınırını doğru geçer', () {
      final serit = etkinlikSeridi(const ['2027-02-27', '2027-03-01'], DateTime(2027, 3, 2, 9));
      expect(serit[ilerlemeGunSayisi - 2], isTrue, reason: '1 Mart = dün');
      expect(serit[ilerlemeGunSayisi - 4], isTrue, reason: '27 Şubat = 3 gün önce (Şubat 28 gün)');
      expect(serit.where((a) => a).length, 2);
    });

    test('aktifGunSayisi bugüne göre sayar; eski günler sayılmaz', () {
      const ozet = Ilerleme(gunler: ['2027-01-01', '2027-01-18', '2027-01-20']);
      expect(ozet.aktifGunSayisi(bugun), 2);
      expect(ozet.aktifGunSayisi(DateTime(2027, 3, 1)), 0);
    });
  });

  group('goreliZaman', () {
    final simdi = DateTime(2027, 1, 20, 15, 0);

    test('dakika ve saat', () {
      expect(goreliZaman(simdi.subtract(const Duration(seconds: 20)), simdi), 'Az önce');
      expect(goreliZaman(simdi.subtract(const Duration(minutes: 12)), simdi), '12 dk önce');
      expect(goreliZaman(simdi.subtract(const Duration(hours: 3)), simdi), '3 saat önce');
    });

    test('gelecekteki zaman (saat farkı) "Az önce" sayılır', () {
      expect(goreliZaman(simdi.add(const Duration(hours: 2)), simdi), 'Az önce');
    });

    test('takvim günü değiştiyse saat sayısına bakılmaz: dün', () {
      expect(goreliZaman(DateTime(2027, 1, 19, 23, 0), DateTime(2027, 1, 20, 1, 0)), 'Dün');
      expect(goreliZaman(DateTime(2027, 1, 19, 0, 5), simdi), 'Dün');
    });

    test('gün, hafta ve tarih', () {
      expect(goreliZaman(DateTime(2027, 1, 17, 22), simdi), '3 gün önce');
      expect(goreliZaman(DateTime(2027, 1, 14, 9), simdi), '6 gün önce');
      expect(goreliZaman(DateTime(2027, 1, 13, 9), simdi), '1 hafta önce');
      expect(goreliZaman(DateTime(2027, 1, 5, 9), simdi), '2 hafta önce');
      expect(goreliZaman(DateTime(2026, 12, 5, 9), simdi), '05.12.2026');
    });
  });

  group('olaylar', () {
    final simdi = DateTime(2027, 1, 20, 15);

    test('boş özet boştur ve haritası yalnızca sayı, metin ve gün listesi taşır', () {
      expect(Ilerleme.bos.bosMu, isTrue);
      expect(Ilerleme.bos.sonEtkinlik, isNull);
      expect(Ilerleme.bos.okumaOrtalamasi, isNull);
      final harita = Ilerleme.bos.haritaya();
      expect(harita.values.every((d) => d is int || d is String || d is List), isTrue);
    });

    test('test bitince sayı artar, son puan ve seviye yazılır, en iyi yüzde korunur', () {
      var ozet = Ilerleme.bos.testBitti(puan: 8, toplam: 10, seviye: 'B1', simdi: simdi);
      expect(ozet.testSayisi, 1);
      expect(ozet.testSonPuan, 8);
      expect(ozet.testSonToplam, 10);
      expect(ozet.testEnIyi, 80);
      expect(ozet.testSeviye, 'B1');
      expect(ozet.sonEtkinlikTuru, EtkinlikTuru.test);
      expect(ozet.sonEtkinlik, simdi);
      expect(ozet.gunler, ['2027-01-20']);

      ozet = ozet.testBitti(puan: 3, toplam: 6, seviye: 'A2', simdi: simdi.add(const Duration(days: 1)));
      expect(ozet.testSayisi, 2);
      expect(ozet.testSonPuan, 3);
      expect(ozet.testSonToplam, 6);
      expect(ozet.testEnIyi, 80, reason: 'düşük sonuç en iyiyi ezmez');
      expect(ozet.testSeviye, 'A2');
      expect(ozet.gunler, ['2027-01-20', '2027-01-21']);
    });

    test('sorusuz test kaydedilmez; puan soru sayısını aşamaz', () {
      expect(Ilerleme.bos.testBitti(puan: 0, toplam: 0, seviye: 'A1', simdi: simdi).bosMu, isTrue);
      final ozet = Ilerleme.bos.testBitti(puan: 15, toplam: 10, seviye: 'A1', simdi: simdi);
      expect(ozet.testSonPuan, 10);
      expect(ozet.testEnIyi, 100);
    });

    test('kelime, eşleştirme, okuma ve konuşma sayaçları', () {
      var ozet = Ilerleme.bos.kelimeOgrenildi(simdi).kelimeOgrenildi(simdi).kelimeCalisildi(simdi);
      expect(ozet.kelimeSayisi, 2, reason: 'yeniden çalışılan kelime sayıyı artırmaz');
      expect(ozet.sonEtkinlikTuru, EtkinlikTuru.kelime);

      ozet = ozet.eslestirmeTamamlandi(simdi);
      expect(ozet.eslestirmeSayisi, 1);

      ozet = ozet.okumaDegerlendirildi(70, simdi).okumaDegerlendirildi(95, simdi).okumaDegerlendirildi(140, simdi);
      expect(ozet.okumaSayisi, 3);
      expect(ozet.okumaSonPuan, 100, reason: 'puan 0-100 arasına çekilir');
      expect(ozet.okumaOrtalamasi, 88, reason: '(70 + 95 + 100) / 3 = 88,3');

      ozet = ozet
          .konusmaTuru(yeniSohbet: true, simdi: simdi)
          .konusmaTuru(yeniSohbet: false, simdi: simdi)
          .konusmaTuru(yeniSohbet: false, simdi: simdi);
      expect(ozet.konusmaSohbet, 1);
      expect(ozet.konusmaMesaj, 3);
      expect(ozet.sonEtkinlikTuru, EtkinlikTuru.konusma);
      expect(ozet.gunler, ['2027-01-20']);
    });
  });

  group('günlük hedef ve seri', () {
    final pazartesi = DateTime(2027, 1, 18, 20);
    final sali = DateTime(2027, 1, 19, 8);
    final carsamba = DateTime(2027, 1, 20, 8);

    test('günlük sayaçlar: yukarı kaydırılan kelime, testteki doğrular, okuma ve konuşma turu', () {
      final ozet = Ilerleme.bos
          .kelimeOgrenildi(pazartesi)
          .kelimeCalisildi(pazartesi)
          .testBitti(puan: 7, toplam: 10, seviye: 'A2', simdi: pazartesi)
          .okumaDegerlendirildi(80, pazartesi)
          .konusmaTuru(yeniSohbet: true, simdi: pazartesi)
          .konusmaTuru(yeniSohbet: false, simdi: pazartesi)
          .eslestirmeTamamlandi(pazartesi);
      expect(ozet.bugunku(pazartesi), (kelime: 9, okuma: 1, konusma: 2));
      expect(ozet.kelimeSayisi, 1, reason: 'toplam sayı yalnızca yeni kelimeyle artar');
    });

    test('yeni günün ilk etkinliğinde sayaçlar sıfırlanır; etkinlik yokken bugünün sayaçları sıfırdır', () {
      final dun = Ilerleme.bos.kelimeOgrenildi(pazartesi).okumaDegerlendirildi(70, pazartesi);
      expect(dun.bugunku(sali), (kelime: 0, okuma: 0, konusma: 0), reason: 'dünün sayıları bugüne taşınmaz');
      final bugun = dun.kelimeOgrenildi(sali);
      expect(bugun.bugunku(sali), (kelime: 1, okuma: 0, konusma: 0));
    });

    test('hedef: 10 kelime ve en az bir okuma ya da bir konuşma turu', () {
      var ozet = Ilerleme.bos.testBitti(puan: 10, toplam: 10, seviye: 'A1', simdi: pazartesi);
      expect(ozet.hedefTamam(pazartesi), isFalse, reason: 'okuma ya da konuşma yok');
      ozet = ozet.konusmaTuru(yeniSohbet: true, simdi: pazartesi);
      expect(ozet.hedefTamam(pazartesi), isTrue);
      expect(ozet.hedefTamam(sali), isFalse, reason: 'hedef her gün yeniden başlar');

      final okuyan = Ilerleme.bos
          .okumaDegerlendirildi(90, pazartesi)
          .testBitti(puan: 9, toplam: 10, seviye: 'A1', simdi: pazartesi);
      expect(okuyan.hedefTamam(pazartesi), isFalse, reason: '9 kelime yetmez');
      expect(okuyan.kelimeCalisildi(pazartesi).hedefTamam(pazartesi), isTrue);
    });

    test('anlama soruları okuma sayılır ve toplanır; sorusuz metin kaydedilmez', () {
      final ozet = Ilerleme.bos
          .anlamaSorulariYanitlandi(dogru: 2, toplam: 3, simdi: pazartesi)
          .anlamaSorulariYanitlandi(dogru: 5, toplam: 3, simdi: pazartesi);
      expect(ozet.anlamaDogru, 5, reason: 'doğru sayısı soru sayısını aşamaz');
      expect(ozet.anlamaToplam, 6);
      expect(ozet.bugunku(pazartesi).okuma, 2);
      expect(ozet.sonEtkinlikTuru, EtkinlikTuru.okuma);
      expect(Ilerleme.bos.anlamaSorulariYanitlandi(dogru: 0, toplam: 0, simdi: pazartesi).bosMu, isTrue);
    });

    test('seri art arda günlerde artar, aynı gün artmaz, gün atlanınca 1 olur', () {
      var ozet = Ilerleme.bos.kelimeOgrenildi(pazartesi);
      expect(ozet.seri, 1);
      ozet = ozet.kelimeOgrenildi(pazartesi.add(const Duration(hours: 2)));
      expect(ozet.seri, 1);
      ozet = ozet.kelimeOgrenildi(sali).kelimeOgrenildi(carsamba);
      expect(ozet.seri, 3);
      ozet = ozet.kelimeOgrenildi(DateTime(2027, 1, 22, 9));
      expect(ozet.seri, 1, reason: 'perşembe atlandı');
    });

    test('güncel seri: son çalışma bugün ya da dünse sürer, bir gün atlandıysa sıfırdır', () {
      final ozet = Ilerleme.bos.kelimeOgrenildi(pazartesi).kelimeOgrenildi(sali);
      expect(ozet.guncelSeri(sali), 2);
      expect(ozet.guncelSeri(carsamba), 2, reason: 'bugün henüz çalışılmadı ama seri bozulmadı');
      expect(ozet.guncelSeri(DateTime(2027, 1, 21, 9)), 0);
      expect(ozet.guncelSeri(pazartesi), 0, reason: 'saat geri alınmış: gelecekteki güne seri yazılmaz');
      expect(Ilerleme.bos.guncelSeri(sali), 0);
    });

    test('seri alanı olmayan eski kayıtta seri aktif günlerden çıkarılır', () {
      const eski = Ilerleme(gunler: ['2027-01-10', '2027-01-17', '2027-01-18', '2027-01-19'], sonZaman: 1);
      expect(ardisikGunSayisi(eski.gunler), 3);
      expect(eski.guncelSeri(sali), 3);
      expect(eski.kelimeOgrenildi(carsamba).seri, 4, reason: 'eski günler yeni seriye sayılır');
      expect(ardisikGunSayisi(const []), 0);
    });

    test('birleştirmede günlük sayaçlar ve seri son günü yeni olan taraftan gelir', () {
      const telefon = Ilerleme(gunler: ['2027-01-19'], gunKelime: 4, gunOkuma: 1, seri: 6, sonZaman: 5);
      const belge = Ilerleme(gunler: ['2027-01-18'], gunKelime: 30, gunKonusma: 9, seri: 2, sonZaman: 9);
      for (final sonuc in [birlestir(telefon, belge), birlestir(belge, telefon)]) {
        expect(sonuc.gunKelime, 4);
        expect(sonuc.gunOkuma, 1);
        expect(sonuc.gunKonusma, 0);
        expect(sonuc.seri, 6);
      }
    });

    test('birleştirmede kesintisiz süren seri kısalmaz: yeni telefonda ilk gün çalışılınca seri bire düşmez', () {
      // Belgede dün biten 5 günlük seri var; yeni telefonda bugün çalışıldı, sonra eşitlendi.
      const belge = Ilerleme(gunler: ['2027-01-15', '2027-01-16', '2027-01-17', '2027-01-18', '2027-01-19'], seri: 5);
      const telefon = Ilerleme(gunler: ['2027-01-20'], gunKelime: 3, seri: 1);
      for (final sonuc in [birlestir(telefon, belge), birlestir(belge, telefon)]) {
        expect(sonuc.seri, 6);
        expect(sonuc.gunKelime, 3);
      }
      // 14 günden uzun seri de taşınır: belgedeki 30 günlük seri dün bitti.
      const uzun = Ilerleme(gunler: ['2027-01-18', '2027-01-19'], seri: 30);
      expect(birlestir(telefon, uzun).seri, 31);
      // Arada boş gün varsa eski seri taşınmaz.
      const kopuk = Ilerleme(gunler: ['2027-01-17', '2027-01-18'], seri: 9);
      expect(birlestir(telefon, kopuk).seri, 1);
      // Seri alanı olmayan eski kayıtla birleşince seri günlerden okunur.
      const eski = Ilerleme(gunler: ['2027-01-18', '2027-01-19']);
      expect(birlestir(telefon, eski).seri, 3);
    });

    test('birleştirmede son gün aynıysa sayaçlarda büyük olan alınır; anlama soruları çok olan taraftan', () {
      const a = Ilerleme(gunler: ['2027-01-19'], gunKelime: 4, gunKonusma: 2, seri: 3, anlamaDogru: 5, anlamaToplam: 6);
      const b = Ilerleme(gunler: ['2027-01-19'], gunKelime: 7, gunOkuma: 1, seri: 1, anlamaDogru: 9, anlamaToplam: 12);
      for (final sonuc in [birlestir(a, b), birlestir(b, a)]) {
        expect(sonuc.gunKelime, 7);
        expect(sonuc.gunOkuma, 1);
        expect(sonuc.gunKonusma, 2);
        expect(sonuc.seri, 3);
        expect(sonuc.anlamaDogru, 9);
        expect(sonuc.anlamaToplam, 12);
      }
    });
  });

  group('saklama', () {
    final simdi = DateTime(2027, 1, 20, 15);
    final dolu = Ilerleme.bos
        .testBitti(puan: 7, toplam: 10, seviye: 'B2', simdi: simdi)
        .kelimeOgrenildi(simdi)
        .okumaDegerlendirildi(64, simdi)
        .konusmaTuru(yeniSohbet: true, simdi: simdi);

    test('harita JSON üzerinden gidip aynı özetle döner', () {
      final donen = Ilerleme.haritadan(jsonDecode(jsonEncode(dolu.haritaya())));
      expect(donen.haritaya(), dolu.haritaya());
      expect(jsonEncode(donen.haritaya()), jsonEncode(dolu.haritaya()), reason: 'alan sırası sabit');
    });

    test('özette içerik alanı yoktur: yalnızca bilinen sayı ve tarih alanları', () {
      expect(dolu.haritaya().keys, [
        'testSayisi',
        'testSonPuan',
        'testSonToplam',
        'testEnIyi',
        'testSeviye',
        'kelimeSayisi',
        'eslestirmeSayisi',
        'okumaSayisi',
        'okumaSonPuan',
        'okumaPuanToplami',
        'konusmaSohbet',
        'konusmaMesaj',
        'sonZaman',
        'sonTur',
        'gunler',
        'gunKelime',
        'gunOkuma',
        'gunKonusma',
        'seri',
        'anlamaDogru',
        'anlamaToplam',
      ]);
      expect(jsonEncode(dolu.haritaya()).length, lessThan(600), reason: 'belgedeki alan küçük kalmalı');
    });

    test('bozuk ve eksik alanlar çökme yapmaz', () {
      final ozet = Ilerleme.haritadan({
        'testSayisi': -4,
        'testSonPuan': 'sekiz',
        'testEnIyi': 250,
        'testSeviye': 42,
        'kelimeSayisi': 12.6,
        'okumaSonPuan': double.nan,
        'sonZaman': null,
        'sonTur': 'bilinmeyen',
        'gunler': ['2027-01-19', 5, 'x', '2027-01-19', '2027-01-03'],
        'fazladan': {'a': 1},
      });
      expect(ozet.testSayisi, 0);
      expect(ozet.testSonPuan, 0);
      expect(ozet.testEnIyi, 100);
      expect(ozet.testSeviye, '');
      expect(ozet.kelimeSayisi, 13);
      expect(ozet.okumaSonPuan, 0);
      expect(ozet.sonZaman, 0);
      expect(ozet.sonTur, '');
      expect(ozet.gunler, ['2027-01-03', '2027-01-19']);
      expect(ozet.haritaya().containsKey('fazladan'), isFalse);
    });

    test('harita olmayan değer boş özet verir', () {
      expect(Ilerleme.haritadan(null).bosMu, isTrue);
      expect(Ilerleme.haritadan('metin').bosMu, isTrue);
      expect(Ilerleme.haritadan(const <Object>[]).bosMu, isTrue);
    });

    test('14 günden uzun gün listesinin en yeni 14 günü alınır', () {
      final gunler = [for (var g = 1; g <= 20; g++) '2027-01-${g.toString().padLeft(2, '0')}'];
      final ozet = Ilerleme.haritadan({'gunler': gunler});
      expect(ozet.gunler, hasLength(14));
      expect(ozet.gunler.first, '2027-01-07');
      expect(ozet.gunler.last, '2027-01-20');
    });
  });

  group('birlestir', () {
    final eskiZaman = DateTime(2027, 1, 10, 12);
    final yeniZaman = DateTime(2027, 1, 20, 12);

    test('sayaçlarda büyük olan alınır; iki taraf toplanmaz', () {
      const a = Ilerleme(kelimeSayisi: 40, eslestirmeSayisi: 2, konusmaSohbet: 5, konusmaMesaj: 9, testEnIyi: 60);
      const b = Ilerleme(kelimeSayisi: 12, eslestirmeSayisi: 7, konusmaSohbet: 1, konusmaMesaj: 30, testEnIyi: 90);
      for (final sonuc in [birlestir(a, b), birlestir(b, a)]) {
        expect(sonuc.kelimeSayisi, 40);
        expect(sonuc.eslestirmeSayisi, 7);
        expect(sonuc.konusmaSohbet, 5);
        expect(sonuc.konusmaMesaj, 30);
        expect(sonuc.testEnIyi, 90);
      }
    });

    test('modülün son değerleri sayısı büyük olan taraftan gelir (ortalama tutarlı kalır)', () {
      final telefon = Ilerleme(
        testSayisi: 5,
        testSonPuan: 9,
        testSonToplam: 10,
        testSeviye: 'B1',
        okumaSayisi: 1,
        okumaSonPuan: 40,
        okumaPuanToplami: 40,
        sonZaman: yeniZaman.millisecondsSinceEpoch,
        sonTur: 'test',
      );
      final belge = Ilerleme(
        testSayisi: 2,
        testSonPuan: 4,
        testSonToplam: 10,
        testSeviye: 'A2',
        okumaSayisi: 4,
        okumaSonPuan: 90,
        okumaPuanToplami: 320,
        sonZaman: eskiZaman.millisecondsSinceEpoch,
        sonTur: 'okuma',
      );
      for (final sonuc in [birlestir(telefon, belge), birlestir(belge, telefon)]) {
        expect(sonuc.testSayisi, 5);
        expect(sonuc.testSonPuan, 9);
        expect(sonuc.testSeviye, 'B1');
        expect(sonuc.okumaSayisi, 4);
        expect(sonuc.okumaSonPuan, 90);
        expect(sonuc.okumaOrtalamasi, 80);
        expect(sonuc.sonZaman, yeniZaman.millisecondsSinceEpoch);
        expect(sonuc.sonTur, 'test');
      }
    });

    test('sayılar eşitse son değerler son etkinliği yeni olan taraftan gelir', () {
      final eski = Ilerleme(testSayisi: 3, testSonPuan: 2, testSonToplam: 10, sonZaman: eskiZaman.millisecondsSinceEpoch);
      final yeni = Ilerleme(testSayisi: 3, testSonPuan: 8, testSonToplam: 10, sonZaman: yeniZaman.millisecondsSinceEpoch);
      expect(birlestir(eski, yeni).testSonPuan, 8);
      expect(birlestir(yeni, eski).testSonPuan, 8);
    });

    test('aktif günler birleşir ve en yeni güne göre 14 güne iner', () {
      const a = Ilerleme(gunler: ['2027-01-01', '2027-01-10']);
      const b = Ilerleme(gunler: ['2027-01-10', '2027-01-20']);
      expect(birlestir(a, b).gunler, ['2027-01-10', '2027-01-20']);
      expect(birlestir(b, a).gunler, ['2027-01-10', '2027-01-20']);
    });

    test('boş özetle birleştirmek özeti değiştirmez', () {
      final dolu = Ilerleme.bos
          .testBitti(puan: 7, toplam: 10, seviye: 'B2', simdi: yeniZaman)
          .okumaDegerlendirildi(64, yeniZaman);
      expect(birlestir(dolu, Ilerleme.bos).haritaya(), dolu.haritaya());
      expect(birlestir(Ilerleme.bos, dolu).haritaya(), dolu.haritaya());
      expect(birlestir(Ilerleme.bos, Ilerleme.bos).bosMu, isTrue);
    });
  });
}
