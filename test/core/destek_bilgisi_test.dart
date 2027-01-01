import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/ayarlar.dart';
import 'package:yeni_english/core/destek_bilgisi.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sonHatayiUnut();
    firebaseBaslatmaHatasi = null;
  });

  group('gizliyiOrt', () {
    test('adresi, e-postayı ve anahtara benzeyen uzun diziyi örter', () {
      final sonuc = gizliyiOrt(
        'ClientException: https://api.example.com/v1?key=abc ogrenci.adi@gmail.com sk-ant-api03-AbCdEfGhIjKlMnOpQrStUvWx',
      );
      expect(sonuc, 'ClientException: <adres> <e-posta> <gizli>');
    });

    test('sıradan hata metnine dokunmaz', () {
      expect(gizliyiOrt('Null check operator used on a null value'), 'Null check operator used on a null value');
    });
  });

  group('hataOzeti', () {
    test('türü, mesajın ilk satırını ve uygulama kodundaki ilk konumu verir', () {
      final yigin = StackTrace.fromString(
        '#0      State.setState (package:flutter/src/widgets/framework.dart:1219:9)\n'
        '#1      _OkumaState._bitir (package:yeni_english/screens/reading_modulu.dart:212:7)\n'
        '#2      main (package:yeni_english/main.dart:14:3)\n',
      );
      expect(
        hataOzeti(StateError('liste boş\nikinci satır'), yigin),
        'StateError: Bad state: liste boş (screens/reading_modulu.dart:212)',
      );
    });

    test('uzun mesajı keser, e-postayı örter', () {
      final ozet = hataOzeti(Exception('kullanici@okul.edu.tr ${'çok uzun ' * 40}'));
      expect(ozet, isNot(contains('kullanici@okul.edu.tr')));
      expect(ozet, contains('<e-posta>'));
      expect(ozet.length, lessThan(130));
      expect(ozet, endsWith('…'));
    });
  });

  group('son hata kaydı', () {
    test('kayıt yokken null döner', () async {
      expect(await sonHatayiOku(), isNull);
    });

    test('kaydedilen hata telefona yazılır ve uygulama yeniden açılınca okunur', () async {
      hatayiKaydet(StateError('bozuldu'), null, DateTime(2027, 1, 5, 9, 7));
      await Future<void>.delayed(Duration.zero);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('son_hata_ozeti'), 'StateError: Bad state: bozuldu');
      expect(prefs.getString('son_hata_zamani'), '2027-01-05 09:07');

      // Yeni açılış: bellek boş, kayıt telefondan gelir.
      sonHatayiUnut();
      final okunan = await sonHatayiOku();
      expect(okunan?.ozet, 'StateError: Bad state: bozuldu');
      expect(okunan.toString(), '2027-01-05 09:07 — StateError: Bad state: bozuldu');
    });

    test('art arda gelen aynı hata ilk zamanıyla kalır', () async {
      hatayiKaydet(StateError('aynı'), null, DateTime(2027, 1, 5, 9, 7));
      hatayiKaydet(StateError('aynı'), null, DateTime(2027, 1, 5, 9, 8));
      expect((await sonHatayiOku())?.zaman, '2027-01-05 09:07');
    });
  });

  group('hesap satırı', () {
    test('e-postanın yalnızca ilk harfleri ve uzantısı kalır', () {
      expect(epostaMaskele('ogrenci.adi@gmail.com'), 'o***@g***.com');
      expect(epostaMaskele(' Ayse@okul.edu.tr '), 'A***@o***.tr');
      expect(epostaMaskele('bozuk'), '***');
      expect(epostaMaskele('@x.com'), '***');
    });

    test('giriş yoksa "giriş yok", varsa maskeli e-posta ve rol yazar', () {
      expect(hesapDurumu(eposta: null, rol: null, girisVar: false), 'giriş yok');
      expect(hesapDurumu(eposta: 'deniz@gmail.com', rol: rolOgrenci, girisVar: true), 'd***@g***.com (öğrenci)');
      expect(hesapDurumu(eposta: 'ayse@gmail.com', rol: rolEgitmen, girisVar: true), 'a***@g***.com (eğitmen)');
      expect(hesapDurumu(eposta: 'ayse@gmail.com', rol: null, girisVar: true), 'a***@g***.com (rol okunamadı)');
    });
  });

  group('DestekBilgisi', () {
    test('Firebase yokken ve girişsiz toplanır; anahtarın yalnızca var/yok bilgisi yazılır', () async {
      firebaseBaslatmaHatasi = 'PlatformException: channel-error';
      hatayiKaydet(StateError('bozuldu'), null, DateTime(2027, 1, 5, 9, 7));

      final bilgi = await DestekBilgisi.topla();

      expect(bilgi.surum, uygulamaSurumu);
      expect(bilgi.derlemeTuru, 'hata ayıklama');
      expect(bilgi.hesap, 'giriş yok');
      expect(bilgi.yapayZekaAnahtari, claudeApiKey.isEmpty ? 'yok' : 'var');
      expect(bilgi.firebase, 'başlatılamadı (PlatformException: channel-error)');
      expect(bilgi.telefonDili, isNotEmpty);
      expect(bilgi.platform, isNotEmpty);
      expect(bilgi.sonHata, '2027-01-05 09:07 — StateError: Bad state: bozuldu');
    });

    test('düz metin başlıkla başlar ve her satırı "etiket: değer" biçiminde taşır', () {
      const bilgi = DestekBilgisi(
        surum: '1.2.0',
        derlemeTuru: 'yayın',
        hesap: 'd***@g***.com (öğrenci)',
        yapayZekaAnahtari: 'var',
        firebase: 'başlatıldı',
        telefonDili: 'tr_TR',
        platform: 'android 14',
        sonHata: 'yok',
      );
      expect(
        bilgi.duzMetin,
        'English Master destek bilgisi\n'
        'Sürüm: 1.2.0\n'
        'Derleme: yayın\n'
        'Hesap: d***@g***.com (öğrenci)\n'
        'Yapay zekâ anahtarı: var\n'
        'Firebase: başlatıldı\n'
        'Telefon dili: tr_TR\n'
        'Platform: android 14\n'
        'Son hata: yok',
      );
    });
  });

  group('çöken ekran', () {
    testWidgets('kutu tema ve yön bilgisi olmadan, geri dön ve destek yönlendirmesiyle çizilir', (tester) async {
      await tester.pumpWidget(const CokenEkranKutusu());

      expect(tester.takeException(), isNull);
      expect(find.text(cokenEkranMesaji), findsOneWidget);
      expect(cokenEkranMesaji, contains('Geri dönüp tekrar dene'));
      expect(cokenEkranMesaji, contains('Destek bilgisi'));
      expect(cokenEkranMesaji, contains('eğitmenine'));
    });

    test('yayın derlemesinde çöken ekranın yerine kutu konur, hata kaydedilir ve eski dinleyici çağrılır', () async {
      final eskiCizim = FlutterError.onError;
      final eskiPlatform = PlatformDispatcher.instance.onError;
      final eskiKutu = ErrorWidget.builder;
      final iletilen = <FlutterErrorDetails>[];
      final platformaIletilen = <Object>[];
      try {
        FlutterError.onError = iletilen.add;
        PlatformDispatcher.instance.onError = (hata, yigin) {
          platformaIletilen.add(hata);
          return true;
        };

        hataYakalamayiKur(yayin: true);

        final ayrinti = FlutterErrorDetails(exception: StateError('ekran çöktü'));
        expect(ErrorWidget.builder(ayrinti), isA<CokenEkranKutusu>());

        FlutterError.onError!(ayrinti);
        expect(iletilen, [ayrinti]);
        expect((await sonHatayiOku())?.ozet, 'StateError: Bad state: ekran çöktü');

        final islendi = PlatformDispatcher.instance.onError!(ArgumentError('zaman uyumsuz'), StackTrace.empty);
        expect(islendi, isTrue);
        expect(platformaIletilen, hasLength(1));
        expect((await sonHatayiOku())?.ozet, contains('zaman uyumsuz'));
      } finally {
        FlutterError.onError = eskiCizim;
        PlatformDispatcher.instance.onError = eskiPlatform;
        ErrorWidget.builder = eskiKutu;
      }
    });

    test('hata ayıklama derlemesinde Flutter\'ın ayrıntılı hata ekranı kalır', () {
      final eskiCizim = FlutterError.onError;
      final eskiPlatform = PlatformDispatcher.instance.onError;
      final eskiKutu = ErrorWidget.builder;
      try {
        hataYakalamayiKur(yayin: false);
        expect(ErrorWidget.builder, same(eskiKutu));
      } finally {
        FlutterError.onError = eskiCizim;
        PlatformDispatcher.instance.onError = eskiPlatform;
        ErrorWidget.builder = eskiKutu;
      }
    });
  });
}
