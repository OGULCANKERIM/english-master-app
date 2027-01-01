import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/ayarlar.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/destek_bilgisi.dart';
import 'package:yeni_english/core/uzak_ayar.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sonHatayiUnut();
    sonClaudeHatasiniUnut();
    UzakAyar.sifirla();
    firebaseBaslatmaHatasi = null;
  });
  tearDown(UzakAyar.sifirla);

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
      expect(bilgi.sonYapayZekaHatasi, 'yok');
      expect(bilgi.uzakAyar, 'yapay zekâ açık | model: derlemedeki | içerik adresi: varsayılan | duyuru: yok');
    });

    test('telefonun gördüğü uzak ayarları özetler; duyuru metni ve içerik adresi yazılmaz', () async {
      UzakAyar.degisim.value = const UzakAyarlar(
        aiAcik: false,
        claudeModel: 'claude-deneme-1',
        duyuru: 'Cuma günü ders yok.',
        icerikAdresi: 'https://ornek.example/tablo',
      );
      final bilgi = await DestekBilgisi.topla();
      expect(bilgi.uzakAyar, 'yapay zekâ kapalı | model: claude-deneme-1 | içerik adresi: özel | duyuru: var');
      expect(bilgi.duzMetin, contains('Uzak ayar: yapay zekâ kapalı'));
      expect(bilgi.duzMetin, isNot(contains('Cuma')));
      expect(bilgi.duzMetin, isNot(contains('ornek.example')));
    });

    test('son yapay zekâ hatası zamanıyla, örtülmüş ve kısaltılmış yazılır', () async {
      expect(yapayZekaHatasiSatiri(null), 'yok');
      final satir = yapayZekaHatasiSatiri((
        zaman: DateTime(2027, 1, 5, 9, 10),
        ayrinti: 'HTTP 400 - invalid_request_error - ogrenci.adi@gmail.com https://api.example.com/v1 ${'x' * 300}',
        gecici: false,
      ));
      expect(satir, startsWith('2027-01-05 09:10 — HTTP 400 - invalid_request_error - <e-posta> <adres> <gizli>'));
      expect(satir.length, lessThan(200));
    });

    test('yapay zekâ hatasındaki bilinen model adı uzun olsa da örtülmez', () async {
      const uzunModel = 'claude-deneme-9-5-20270101';
      const anahtarGibi = 'abcdefghijklmnopqrstuvwxyz012345';
      expect(uzunModel.length, greaterThanOrEqualTo(24));
      final zaman = DateTime(2027, 1, 5, 9, 10);

      // Model bilinmiyorsa eskisi gibi örtülür.
      expect(
        yapayZekaHatasiSatiri((zaman: zaman, ayrinti: 'HTTP 404 - not_found_error - model: $uzunModel', gecici: false)),
        endsWith('model: <gizli>'),
      );

      // Uzak ayardaki model.
      UzakAyar.degisim.value = const UzakAyarlar(claudeModel: uzunModel);
      expect(
        yapayZekaHatasiSatiri((
          zaman: zaman,
          ayrinti: 'HTTP 404 - not_found_error - model: $uzunModel. $anahtarGibi',
          gecici: false,
        )),
        endsWith('HTTP 404 - not_found_error - model: $uzunModel. <gizli>'),
      );

      // Model adı bir adresin, e-postanın ya da daha uzun bir dizinin parçasıysa korunmaz.
      final parca = yapayZekaHatasiSatiri(
        (
          zaman: zaman,
          ayrinti: 'a https://x.example/$uzunModel b ali@$uzunModel.com c $uzunModel@x.com d gizli$uzunModel${'k' * 30}',
          gecici: false,
        ),
      );
      expect(parca, isNot(contains(uzunModel)));
      expect(parca, endsWith('a <adres> b <e-posta> c <e-posta> d <gizli>'));

      // Kısa bir "model adı" uzun bir diziyi parçalayıp açığa çıkaramaz.
      final kisa = yapayZekaHatasiSatiri(
        (zaman: zaman, ayrinti: 'kod a-$anahtarGibi-a a', gecici: false),
        bilinenModeller: const ['a', 'bozuk ad', ''],
      );
      expect(kisa, endsWith('kod <gizli> a'));

      // Anahtara benzeyen bir "model adı" korunmaz.
      const anahtarBenzeri = 'sk-ornek-abcdefghijklmnopqrstuvwxyz';
      final anahtarli = yapayZekaHatasiSatiri(
        (zaman: zaman, ayrinti: 'model: $anahtarBenzeri', gecici: false),
        bilinenModeller: const [anahtarBenzeri],
      );
      expect(anahtarli, endsWith('model: <gizli>'));
    });

    test('yapay zekâ isteği kalıcı hatayla dönerse destek bilgisinde görünür', () async {
      final servis = ClaudeServisi(
        istemci: MockClient((_) async => http.Response(
              '{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low"}}',
              400,
            )),
        anahtar: 'test-anahtar',
        uzakAyar: () => const UzakAyarlar(),
      );
      await expectLater(
        servis.sor(sistem: 's', istem: 'ogrencinin yazdigi gizli cumle'),
        throwsA(isA<ClaudeHatasi>()),
      );
      final bilgi = await DestekBilgisi.topla();
      expect(bilgi.sonYapayZekaHatasi, endsWith('— HTTP 400 - invalid_request_error - Your credit balance is too low'));
      expect(bilgi.duzMetin, isNot(contains('gizli cumle')));
      expect(bilgi.duzMetin, isNot(contains('test-anahtar')));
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
        sonYapayZekaHatasi: '2027-01-05 09:10 — HTTP 400 - invalid_request_error',
        uzakAyar: 'yapay zekâ kapalı | model: claude-x | içerik adresi: özel | duyuru: var',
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
        'Son hata: yok\n'
        'Son yapay zekâ hatası: 2027-01-05 09:10 — HTTP 400 - invalid_request_error\n'
        'Uzak ayar: yapay zekâ kapalı | model: claude-x | içerik adresi: özel | duyuru: var',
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
