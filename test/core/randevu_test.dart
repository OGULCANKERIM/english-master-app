import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/randevu.dart';

void main() {
  // 2026-11-20 bir Cuma günüdür (weekday == 5).
  final cuma = DateTime(2026, 11, 20, 10, 0);

  OgrenciKaydi kayit({int gun = 2, int saat = 19, int dakika = 0, String ad = 'Elif'}) =>
      OgrenciKaydi(id: 'x-$ad', ad: ad, seviye: 'B1', gun: gun, saat: saat, dakika: dakika);

  group('sonrakiZaman', () {
    test('test tarihi gerçekten Cuma', () => expect(cuma.weekday, DateTime.friday));

    test('haftanın ileriki günü', () {
      expect(kayit(gun: 7).sonrakiZaman(cuma), DateTime(2026, 11, 22, 19, 0));
    });

    test('geçmiş gün gelecek haftaya düşer', () {
      expect(kayit(gun: 2).sonrakiZaman(cuma), DateTime(2026, 11, 24, 19, 0));
    });

    test('bugün ve saati gelmemişse bugün', () {
      expect(kayit(gun: 5, saat: 19).sonrakiZaman(cuma), DateTime(2026, 11, 20, 19, 0));
    });

    test('bugün ama saati geçmişse gelecek hafta', () {
      expect(kayit(gun: 5, saat: 9).sonrakiZaman(cuma), DateTime(2026, 11, 27, 9, 0));
    });

    test('tam o dakikada hâlâ bugün sayılır', () {
      expect(kayit(gun: 5, saat: 10, dakika: 0).sonrakiZaman(DateTime(2026, 11, 20, 10, 0, 45)), DateTime(2026, 11, 20, 10, 0));
    });
  });

  group('basHarf', () {
    test('adın ilk harfi büyük yazılır', () {
      expect(kayit(ad: 'elif').basHarf, 'E');
      expect(kayit(ad: 'Ömer').basHarf, 'Ö');
    });

    test('boş adda soru işareti', () => expect(kayit(ad: '').basHarf, '?'));

    test('emojiyle başlayan ya da yalnızca emoji olan adda emoji bölünmez', () {
      expect(kayit(ad: '🌸Ayşe').basHarf, '🌸');
      expect(kayit(ad: '🌸').basHarf, '🌸');
      expect(kayit(ad: '🇹🇷 Deniz').basHarf, '🇹🇷');
      // Eski kod yalnızca ilk UTF-16 birimini alıyor, yarım karakter bırakıyordu.
      expect(kayit(ad: '🌸Ayşe').basHarf, isNot('🌸'.substring(0, 1)));
    });
  });

  test('neZaman bugün, yarın ve ileriki günü anlatır', () {
    expect(kayit(gun: 5, saat: 19).neZaman(cuma), 'Bugün 19:00');
    expect(kayit(gun: 6, saat: 8, dakika: 5).neZaman(cuma), 'Yarın 08:05');
    expect(kayit(gun: 2).neZaman(cuma), 'Salı 19:00 · 4 gün sonra');
  });

  test('randevuyaGoreSirala en yakın randevuyu başa alır', () {
    final sirali = randevuyaGoreSirala([kayit(gun: 2, ad: 'Sali'), kayit(gun: 6, ad: 'Cumartesi'), kayit(gun: 5, saat: 9, ad: 'Gecen')], cuma);
    expect(sirali.map((o) => o.ad), ['Cumartesi', 'Sali', 'Gecen']);
  });

  group('kayıt', () {
    test('kodlanıp geri çözülür', () {
      const kayitlar = [
        OgrenciKaydi(id: 'o-1', ad: 'Zeynep Ak', seviye: 'B1', gun: 2, saat: 19, dakika: 0, konu: 'Travel'),
        OgrenciKaydi(id: 'o-2', ad: 'Mert Er', seviye: 'A2', gun: 4, saat: 20, dakika: 30),
      ];
      final cozulen = ogrencileriCoz(ogrencileriKodla(kayitlar));
      expect(cozulen.length, 2);
      expect(cozulen.first.ad, 'Zeynep Ak');
      expect(cozulen.first.gunAdi, 'Salı');
      expect(cozulen.first.konu, 'Travel');
      expect(cozulen.last.saatMetni, '20:30');
    });

    test('bozuk kayıtlar atlanır, çökme olmaz', () {
      expect(ogrencileriCoz('bozuk'), isEmpty);
      expect(ogrencileriCoz('{"a":1}'), isEmpty);
      final cozulen = ogrencileriCoz(
          '[{"id":"1","ad":"Ali","seviye":"Z9","gun":3,"saat":18,"dakika":0},{"id":"2","ad":"","gun":3,"saat":18,"dakika":0},{"id":"3","ad":"Veli","gun":9,"saat":18,"dakika":0},7]');
      expect(cozulen.length, 1);
      expect(cozulen.single.seviye, 'A1');
    });

    test('C2 seviyesi korunur', () {
      final cozulen = ogrencileriCoz('[{"id":"1","ad":"Ali","seviye":"C2","gun":3,"saat":18,"dakika":0}]');
      expect(cozulen.single.seviye, 'C2');
    });
  });

  // Eski sürümlerin ilk açılışta telefona yazdığı iki örnek kayıt, yazıldığı biçimde.
  const String eskiElif =
      '{"id":"ornek-1","ad":"Elif Kaya","seviye":"B1","gun":2,"saat":19,"dakika":0,"konu":"Travel & Culture"}';
  const String eskiCan =
      '{"id":"ornek-2","ad":"Can Demir","seviye":"A2","gun":4,"saat":20,"dakika":30,"konu":"Small Talk"}';

  group('eskiOrnekleriAt', () {
    test('dokunulmamış iki örneği atar, gerçek kaydı bırakır', () {
      final kalan = eskiOrnekleriAt(
          ogrencileriCoz('[$eskiElif,{"id":"o-1","ad":"Zeynep","seviye":"B2","gun":1,"saat":18,"dakika":0,"konu":""},$eskiCan]'));
      expect(kalan.map((o) => o.ad), ['Zeynep']);
    });

    test('eğitmenin düzenlediği örnek gerçek kayıttır, kalır', () {
      for (final degisen in [
        eskiElif.replaceFirst('Elif Kaya', 'Elif Kaya Demir'),
        eskiElif.replaceFirst('"seviye":"B1"', '"seviye":"B2"'),
        eskiElif.replaceFirst('"gun":2', '"gun":3'),
        eskiElif.replaceFirst('"saat":19', '"saat":18'),
        eskiElif.replaceFirst('"dakika":0', '"dakika":15'),
        eskiElif.replaceFirst('Travel & Culture', ''),
      ]) {
        expect(eskiOrnekleriAt(ogrencileriCoz('[$degisen]')).length, 1, reason: degisen);
      }
    });

    test('aynı adla eğitmenin kendi eklediği kayıt kalır', () {
      final kalan = eskiOrnekleriAt(ogrencileriCoz('[${eskiElif.replaceFirst('ornek-1', 'o-123')}]'));
      expect(kalan.single.ad, 'Elif Kaya');
    });

    test('boş liste boş kalır', () => expect(eskiOrnekleriAt(const []), isEmpty));
  });

  group('RandevuDeposu', () {
    test('ilk açılışta liste boştur ve telefona örnek yazılmaz', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await RandevuDeposu('egitmen1').yukle(), isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('kaydedileni döndürür; her eğitmenin kaydı ayrıdır', () async {
      SharedPreferences.setMockInitialValues({});
      final depo = RandevuDeposu('egitmen1');
      await depo.kaydet([kayit(ad: 'Tek')]);
      expect((await depo.yukle()).single.ad, 'Tek');
      expect(await RandevuDeposu('egitmen2').yukle(), isEmpty);
      await depo.kaydet([]);
      expect(await depo.yukle(), isEmpty);
    });

    test('eski sürümden kalan dokunulmamış örnekler yüklenmez', () async {
      SharedPreferences.setMockInitialValues({'egitmen_ogrencileri_egitmen1': '[$eskiElif,$eskiCan]'});
      expect(await RandevuDeposu('egitmen1').yukle(), isEmpty);
    });

    test('eski örneklerin yanındaki gerçek kayıt ve düzenlenmiş örnek korunur', () async {
      SharedPreferences.setMockInitialValues({
        'egitmen_ogrencileri_egitmen1':
            '[$eskiElif,${eskiCan.replaceFirst('Small Talk', 'Job Interview')},{"id":"o-9","ad":"Zeynep","seviye":"B2","gun":1,"saat":18,"dakika":0,"konu":""}]',
      });
      final depo = RandevuDeposu('egitmen1');
      final yuklenen = await depo.yukle();
      expect(yuklenen.map((o) => o.ad), ['Can Demir', 'Zeynep']);
      expect(yuklenen.first.konu, 'Job Interview');
      // Ekran her değişiklikte bütün listeyi yazar; örnek telefondan da böyle silinir.
      await depo.kaydet(yuklenen);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('egitmen_ogrencileri_egitmen1'), isNot(contains('Elif Kaya')));
    });
  });
}
