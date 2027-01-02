import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Sohbet.belgeden', () {
    test('tam belgeyi çevirir', () {
      final s = Sohbet.belgeden({
        'ogrenciId': 'o1',
        'egitmenId': 'e1',
        'sonMesaj': 'Merhaba',
        'okunmamisOgrenci': 2,
        'okunmamisEgitmen': 5,
      });
      expect(s.ogrenciId, 'o1');
      expect(s.egitmenId, 'e1');
      expect(s.sonMesaj, 'Merhaba');
      expect(s.okunmamisOgrenci, 2);
      expect(s.okunmamisEgitmen, 5);
    });

    test('eksik ya da yanlış türdeki alanlar boş ve sıfır olur', () {
      final s = Sohbet.belgeden({'ogrenciId': 7, 'sonMesaj': null, 'okunmamisOgrenci': '3'});
      expect(s.ogrenciId, '');
      expect(s.egitmenId, '');
      expect(s.sonMesaj, '');
      expect(s.okunmamisOgrenci, 0);
      expect(s.okunmamisEgitmen, 0);
    });

    test('negatif sayaç sıfır sayılır, ondalık sayaç tam sayıya iner', () {
      final s = Sohbet.belgeden({'okunmamisOgrenci': -4, 'okunmamisEgitmen': 2.9});
      expect(s.okunmamisOgrenci, 0);
      expect(s.okunmamisEgitmen, 2);
    });
  });

  group('Sohbet son mesaj bilgisi', () {
    test('sonGonderen okunur; eksikse boş, sonZaman yoksa null olur', () {
      expect(Sohbet.belgeden({'sonGonderen': 'o1'}).sonGonderen, 'o1');
      final bos = Sohbet.belgeden({'sonGonderen': 5, 'sonZaman': 'dün'});
      expect(bos.sonGonderen, '');
      expect(bos.sonZaman, isNull);
    });
  });

  group('Sohbet.karsiOkunmamis', () {
    final sohbet = Sohbet.belgeden({
      'ogrenciId': 'o1',
      'egitmenId': 'e1',
      'okunmamisOgrenci': 2,
      'okunmamisEgitmen': 5,
    });

    test('her taraf karşısındakinin sayacını görür', () {
      expect(sohbet.karsiOkunmamis('o1'), 5);
      expect(sohbet.karsiOkunmamis('e1'), 2);
    });

    test('taraf olmayan için null döner (0 "okundu" anlamına gelirdi)', () {
      expect(sohbet.karsiOkunmamis('baskasi'), isNull);
      expect(sohbet.karsiOkunmamis(null), isNull);
    });
  });

  group('MesajServisi.sureliGonder', () {
    test('gönderici tamamlanınca "gonderildi" döner ve metni olduğu gibi iletir', () async {
      final cagrilar = <String>[];
      final sonuc = await MesajServisi.sureliGonder(
        ogrenciId: 'o1',
        egitmenId: 'e1',
        metin: ' Merhaba ',
        gonderici: ({required ogrenciId, required egitmenId, required metin}) async {
          cagrilar.add('$ogrenciId|$egitmenId|$metin');
        },
      );
      expect(sonuc, GonderimDurumu.gonderildi);
      expect(cagrilar, ['o1|e1| Merhaba ']);
    });

    test('süre dolarsa "sirada" döner; sonradan gelen hata yakalanmamış hata olmaz', () async {
      final bekleyen = Completer<void>();
      final sonuc = await MesajServisi.sureliGonder(
        ogrenciId: 'o1',
        egitmenId: 'e1',
        metin: 'Merhaba',
        sure: const Duration(milliseconds: 10),
        gonderici: ({required ogrenciId, required egitmenId, required metin}) => bekleyen.future,
      );
      expect(sonuc, GonderimDurumu.sirada);
      bekleyen.completeError(StateError('sonradan reddedildi'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });

    test('göndericinin hatası çağırana ulaşır', () {
      expect(
        MesajServisi.sureliGonder(
          ogrenciId: 'o1',
          egitmenId: 'e1',
          metin: 'Merhaba',
          gonderici: ({required ogrenciId, required egitmenId, required metin}) async =>
              throw const HesapHatasi('Bu işlem için iznin yok.'),
        ),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Bu işlem için iznin yok.')),
      );
    });

    test('boş ve çok uzun metin göndericiye hiç gitmeden reddedilir', () async {
      var cagri = 0;
      Future<void> say({required String ogrenciId, required String egitmenId, required String metin}) async => cagri++;
      await expectLater(
        MesajServisi.sureliGonder(ogrenciId: 'o1', egitmenId: 'e1', metin: '  \n ', gonderici: say),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj boş olamaz.')),
      );
      await expectLater(
        MesajServisi.sureliGonder(ogrenciId: 'o1', egitmenId: 'e1', metin: 'a' * 1001, gonderici: say),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj en fazla 1000 karakter olabilir.')),
      );
      expect(cagri, 0);
    });
  });

  group('Sohbet.okunmamis', () {
    final sohbet = Sohbet.belgeden({
      'ogrenciId': 'o1',
      'egitmenId': 'e1',
      'okunmamisOgrenci': 2,
      'okunmamisEgitmen': 5,
    });

    test('her taraf kendi sayacını görür', () {
      expect(sohbet.okunmamis('o1'), 2);
      expect(sohbet.okunmamis('e1'), 5);
    });

    test('sohbetin tarafı olmayan ya da girişsiz kullanıcı için sıfırdır', () {
      expect(sohbet.okunmamis('baskasi'), 0);
      expect(sohbet.okunmamis(null), 0);
    });
  });

  group('MesajServisi.egitmenOkunmamisi', () {
    Kullanici ogrenci(String uid) => Kullanici.belgeden(uid, const {});
    Sohbet sohbet(String ogrenciId, int okunmamis) =>
        Sohbet.belgeden({'ogrenciId': ogrenciId, 'egitmenId': 'e1', 'okunmamisEgitmen': okunmamis});

    test('yalnızca hâlâ öğrencisi olanların okunmamışlarını sayar', () {
      final sonuc = MesajServisi.egitmenOkunmamisi(
        [ogrenci('o1'), ogrenci('o2')],
        [sohbet('o1', 3), sohbet('o2', 1), sohbet('birakan', 9)],
      );
      expect(sonuc, {'o1': 3, 'o2': 1});
    });

    test('okunmamışı olmayan öğrenci listede yer almaz', () {
      expect(MesajServisi.egitmenOkunmamisi([ogrenci('o1')], [sohbet('o1', 0)]), isEmpty);
    });

    test('öğrenci ya da sohbet yoksa boştur', () {
      expect(MesajServisi.egitmenOkunmamisi(const [], [sohbet('o1', 3)]), isEmpty);
      expect(MesajServisi.egitmenOkunmamisi([ogrenci('o1')], const []), isEmpty);
    });
  });

  group('mesajMetniniHazirla', () {
    test('baştaki ve sondaki boşlukları kırpar', () {
      expect(mesajMetniniHazirla('  Merhaba hocam \n'), 'Merhaba hocam');
    });

    test('boş ya da yalnızca boşluk olan mesaj gönderilmez (null)', () {
      expect(mesajMetniniHazirla(''), isNull);
      expect(mesajMetniniHazirla('  \n\t '), isNull);
    });

    test('tam sınırdaki mesaj geçer, bir fazlası hata verir', () {
      expect(mesajMetniniHazirla('a' * mesajUzunlukSiniri), hasLength(mesajUzunlukSiniri));
      expect(
        () => mesajMetniniHazirla('a' * (mesajUzunlukSiniri + 1)),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj en fazla 1000 karakter olabilir.')),
      );
    });

    test('sınır kırpılmış metne göre ölçülür', () {
      expect(mesajMetniniHazirla('  ${'a' * mesajUzunlukSiniri}  '), hasLength(mesajUzunlukSiniri));
    });

    test('sınır Firestore kuralındaki sınırla aynıdır (1–1000)', () {
      expect(mesajUzunlukSiniri, 1000);
    });
  });

  group('sonMesajOzeti', () {
    test('kısa mesaj olduğu gibi kalır', () {
      expect(sonMesajOzeti('Yarın görüşürüz'), 'Yarın görüşürüz');
      expect(sonMesajOzeti('a' * 100), hasLength(100));
    });

    test('uzun mesajın ilk 100 karakteri alınır', () {
      final ozet = sonMesajOzeti('${'a' * 100}bcd');
      expect(ozet, 'a' * 100);
    });

    test('100. karakter emojiyse emoji ortasından kesilmez', () {
      final ozet = sonMesajOzeti('${'a' * 99}🌸bcd');
      expect(ozet, '${'a' * 99}🌸');
      // Eski kesim 100. UTF-16 biriminde durup emojinin yalnızca ilk yarısını bırakıyordu.
      expect(ozet.codeUnitAt(ozet.length - 1), inInclusiveRange(0xDC00, 0xDFFF));
      expect(ozet.runes.length, 100);
    });

    test('özet ekranda görünen karakterleri sayar', () {
      expect(sonMesajOzeti('🌸' * 150), '🌸' * 100);
      expect(sonMesajOzeti('🇹🇷' * 101), '🇹🇷' * 100);
      expect(sonMesajOzeti('👍🏽 tamam'), '👍🏽 tamam');
      expect(sonMesajOzeti(''), '');
    });
  });

  test('sohbetKimligi öğrenci ve eğitmen kimliğini alt çizgiyle birleştirir', () {
    expect(sohbetKimligi('o1', 'e1'), 'o1_e1');
  });

  group('Firebase başlatılmamışken MesajServisi', () {
    test('okunmamış sayısı tek bir 0 yayınlar', () async {
      expect(await MesajServisi.okunmamisSayisiniIzle().toList(), [0]);
    });

    test('girişsiz gönderme ve izleme "Önce giriş yapmalısın" hatası atar', () {
      final beklenen = throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Önce giriş yapmalısın.'));
      expect(() => MesajServisi.gonder(ogrenciId: 'o', egitmenId: 'e', metin: 'selam'), beklenen);
      expect(() => MesajServisi.sohbetiIzle('o', 'e'), beklenen);
      expect(() => MesajServisi.mesajlariIzle('o', 'e'), beklenen);
      expect(MesajServisi.egitmenSohbetleriniIzle, beklenen);
      expect(() => MesajServisi.okunduIsaretle('o', 'e'), beklenen);
      expect(MesajServisi.eskiMesajlariGetir('o', 'e', onceki: DateTime(2027)), beklenen);
    });
  });
}
