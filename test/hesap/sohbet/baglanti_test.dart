import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/hesap/sohbet/baglanti.dart';

void main() {
  List<String> adresler(String metin) => [
        for (final parca in baglantilariAyikla(metin))
          if (parca.baglantiMi) parca.adres.toString(),
      ];

  String birlestir(String metin) => baglantilariAyikla(metin).map((parca) => parca.metin).join();

  group('baglantilariAyikla', () {
    test('bağlantısız metin tek düz parçadır', () {
      expect(baglantilariAyikla('Yarın görüşürüz hocam'), [const MetinParcasi('Yarın görüşürüz hocam')]);
      expect(baglantilariAyikla(''), isEmpty);
    });

    test('Meet adresini cümlenin içinden ayıklar', () {
      final parcalar = baglantilariAyikla('Ders burada: https://meet.google.com/abc-defg-hij saat 19.00');
      expect(parcalar, [
        const MetinParcasi('Ders burada: '),
        MetinParcasi('https://meet.google.com/abc-defg-hij', adres: Uri.parse('https://meet.google.com/abc-defg-hij')),
        const MetinParcasi(' saat 19.00'),
      ]);
    });

    test('sorgu ve parça içeren Zoom adresi bütün kalır', () {
      const adres = 'https://us05web.zoom.us/j/81234567890?pwd=aBc.1#success';
      expect(adresler('Zoom: $adres'), [adres]);
    });

    test('sondaki noktalama adrese katılmaz', () {
      expect(adresler('Şuraya bak: https://example.com/a.'), ['https://example.com/a']);
      expect(adresler('Bu mu https://example.com/a?'), ['https://example.com/a']);
      expect(adresler('https://example.com/a, https://example.org/b; tamam!'), [
        'https://example.com/a',
        'https://example.org/b',
      ]);
      expect(adresler('Gördün mü: https://example.com/a!!!'), ['https://example.com/a']);
      expect(adresler('"https://example.com/a"'), ['https://example.com/a']);
    });

    test('parantez içindeki adresin kapanış parantezi atılır, adresin kendi parantezi kalır', () {
      expect(adresler('Kaynak (https://example.com/a) burada'), ['https://example.com/a']);
      expect(adresler('(bkz. https://example.com/a).'), ['https://example.com/a']);
      expect(adresler('https://tr.wikipedia.org/wiki/Ankara_(il)'), ['https://tr.wikipedia.org/wiki/Ankara_(il)']);
      expect(adresler('[https://example.com/a]'), ['https://example.com/a']);
    });

    test('kesme işaretiyle gelen Türkçe ek adrese katılmaz', () {
      expect(baglantilariAyikla("Derse https://meet.google.com/abc-defg-hij'e gel"), [
        const MetinParcasi('Derse '),
        MetinParcasi('https://meet.google.com/abc-defg-hij', adres: Uri.parse('https://meet.google.com/abc-defg-hij')),
        const MetinParcasi("'e gel"),
      ]);
      expect(baglantilariAyikla("https://zoom.us/j/123?pwd=abc'den gir"), [
        MetinParcasi('https://zoom.us/j/123?pwd=abc', adres: Uri.parse('https://zoom.us/j/123?pwd=abc')),
        const MetinParcasi("'den gir"),
      ]);
      expect(adresler('Toplantı https://zoom.us/j/123’ün içinde'), ['https://zoom.us/j/123']);
      expect(adresler("https://example.com/a'ya."), ['https://example.com/a']);
      expect(adresler("(https://example.com/a)'dan"), ['https://example.com/a']);
    });

    test('kesme işareti adresin kendi parçasıysa kalır', () {
      expect(adresler("https://example.com/wiki/O'Brien sayfası"), ["https://example.com/wiki/O'Brien"]);
      expect(adresler("https://example.com/a'uzunbirkelime"), ["https://example.com/a'uzunbirkelime"]);
      expect(adresler("https://example.com/it's/b"), ["https://example.com/it's/b"]);
    });

    test('virgülden sonra boşluksuz yazılan kelime adresten ayrılamaz', () {
      expect(adresler('https://example.com/b,sonra yaz'), ['https://example.com/b,sonra']);
    });

    test('Türkçe karakterli metinde adresin sınırı doğru bulunur', () {
      final parcalar = baglantilariAyikla('Öğrenciler için ödev şurada: https://example.com/odev çalışın, görüşürüz İyi günler');
      expect(parcalar.map((p) => p.metin).toList(), [
        'Öğrenciler için ödev şurada: ',
        'https://example.com/odev',
        ' çalışın, görüşürüz İyi günler',
      ]);
    });

    test('satır sonu adresi bitirir', () {
      expect(adresler('https://example.com/a\nhttps://example.org/b'), ['https://example.com/a', 'https://example.org/b']);
    });

    test('yalnızca http ve https bağlantıdır', () {
      expect(adresler('http://example.com'), ['http://example.com']);
      // Uri şemayı ve sunucu adını küçük harfe çevirir; yol olduğu gibi kalır.
      expect(adresler('HTTPS://Example.com/Yol'), ['https://example.com/Yol']);
      expect(adresler('www.example.com'), isEmpty);
      expect(adresler('mailto:a@example.com tel:+905550000000 ftp://example.com'), isEmpty);
      expect(adresler('javascript:alert(1) intent://x#Intent;end file:///sdcard/a'), isEmpty);
    });

    test('sunucu adı olmayan ya da kelimeye yapışık "http" bağlantı değildir', () {
      expect(adresler('https://'), isEmpty);
      expect(adresler('https://.'), isEmpty);
      expect(adresler('xhttps://example.com'), isEmpty);
    });

    test('parçalar birleşince metnin kendisini verir', () {
      for (final metin in [
        'Ders: https://meet.google.com/abc-defg-hij.',
        '(https://example.com/a) ve https://example.org/b, sonra https://',
        'şöyle 🌸 https://example.com/ç?ğ=ü 🌸 böyle',
        'xhttps://example.com https://example.com',
        "Derse https://meet.google.com/abc-defg-hij'e gel, https://zoom.us/j/1’den değil.",
      ]) {
        expect(birlestir(metin), metin);
      }
    });
  });
}
