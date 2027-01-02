import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/hocama_gonder.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/hesap/tekrar_servisi.dart';
import 'package:yeni_english/screens/kelime_modulu.dart';

/// Word Vault içindeki quiz ekranı (TestEkrani) için koruyucu testler. Ekran ağ
/// kullanmaz; kelime listesi dışarıdan verilir.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  List<Map<String, String>> kelimeler(int adet, {String lvl = 'A1'}) => [
        for (var i = 0; i < adet; i++) {'ing': 'word$i', 'tr': 'anlam$i', 'type': 'n', 'lvl': lvl, 'sentence': ''},
      ];

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester, [int ms = 600]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, List<dynamic> liste, {Size boyut = const Size(1080, 2400)}) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[0], home: TestEkrani(tumKelimeler: liste)));
    await bekle(tester);
  }

  /// Ekrandaki sorunun doğru cevabını döndürür ("word3" -> "anlam3").
  String dogruCevap(WidgetTester tester) {
    final soru = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').firstWhere((m) => m.startsWith('word'));
    return soru.replaceFirst('word', 'anlam');
  }

  testWidgets('giriş ekranı: seviye seçimi ve başlat düğmesi', (tester) async {
    await ekraniAc(tester, kelimeler(12));
    expect(find.text('Vocabulary Test'), findsOneWidget);
    expect(find.text('Select Level for Quiz'), findsOneWidget);
    expect(find.text('Level A1'), findsOneWidget);
    expect(find.text('START TEST'), findsOneWidget);
  });

  testWidgets('seçili seviyede dörtten az kelime varsa test başlamaz', (tester) async {
    await ekraniAc(tester, kelimeler(3));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    expect(find.text('Yeterli kelime yok!'), findsOneWidget);
    expect(find.text('Select Level for Quiz'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('başka seviyedeki kelimeler sayılmaz', (tester) async {
    await ekraniAc(tester, kelimeler(12, lvl: 'B2'));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);
    expect(find.text('Yeterli kelime yok!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('soru ekranı: bir kelime, biri doğru dört seçenek, puan sıfır', (tester) async {
    await ekraniAc(tester, kelimeler(12));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    expect(find.text('Question: 1 / 10'), findsOneWidget);
    expect(find.text('Score: 0'), findsOneWidget);
    expect(find.text('What does this mean?'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^anlam\d+$')), findsNWidgets(4));
    expect(find.text(dogruCevap(tester)), findsOneWidget);
  });

  testWidgets('doğru cevap puanı artırır, 1,5 saniye sonra sıradaki soruya geçilir', (tester) async {
    await ekraniAc(tester, kelimeler(12));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    await tester.tap(find.text(dogruCevap(tester)));
    await tester.pump();
    expect(find.text('Score: 1'), findsOneWidget);
    expect(find.text('Question: 1 / 10'), findsOneWidget);

    await bekle(tester, 1600);
    expect(find.text('Question: 2 / 10'), findsOneWidget);
    expect(find.text('Score: 1'), findsOneWidget);
  });

  testWidgets('yanlış cevap puan vermez; cevap verildikten sonra ikinci dokunuş sayılmaz', (tester) async {
    await ekraniAc(tester, kelimeler(12));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    final dogru = dogruCevap(tester);
    final yanlis = tester
        .widgetList<Text>(find.textContaining(RegExp(r'^anlam\d+$')))
        .map((t) => t.data!)
        .firstWhere((m) => m != dogru);
    await tester.tap(find.text(yanlis));
    await tester.pump();
    expect(find.text('Score: 0'), findsOneWidget);

    await tester.tap(find.text(dogru));
    await tester.pump();
    expect(find.text('Score: 0'), findsOneWidget);
    await bekle(tester, 1600);
    expect(find.text('Question: 2 / 10'), findsOneWidget);
  });

  testWidgets('on sorudan sonra sonuç penceresi çıkar, kapatınca giriş ekranına dönülür', (tester) async {
    await ekraniAc(tester, kelimeler(15));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text(dogruCevap(tester)));
      await bekle(tester, 1700);
    }

    expect(find.text('Test Finished! 🎉'), findsOneWidget);
    expect(find.text('Your Score: 10 / 10'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await bekle(tester);
    expect(find.text('Select Level for Quiz'), findsOneWidget);
  });

  testWidgets('sonuç penceresi geri tuşuyla kapanınca da giriş ekranına dönülür', (tester) async {
    await ekraniAc(tester, kelimeler(5));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text(dogruCevap(tester)));
      await bekle(tester, 1700);
    }
    expect(find.text('Your Score: 5 / 5'), findsOneWidget);
    // Pencerenin arkasında olmayan bir soru numarası görünmez.
    expect(find.text('Question: 6 / 5'), findsNothing);

    // Telefonun geri tuşu.
    await tester.binding.handlePopRoute();
    await bekle(tester);
    expect(find.text('Test Finished! 🎉'), findsNothing);
    expect(find.text('Select Level for Quiz'), findsOneWidget);
    expect(find.textContaining('Question:'), findsNothing);
  });

  testWidgets('ondan az kelime varsa test kelime sayısı kadar sürer', (tester) async {
    await ekraniAc(tester, kelimeler(5));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);
    expect(find.text('Question: 1 / 5'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text(dogruCevap(tester)));
      await bekle(tester, 1700);
    }
    expect(find.text('Your Score: 5 / 5'), findsOneWidget);
  });

  testWidgets('kısa ekranda dört şık da ekranda görünür ve dördüncüye dokunulabilir', (tester) async {
    // 360x560 dp: küçük bir telefonun durum ve gezinme çubukları düşülmüş alanı.
    await ekraniAc(tester, kelimeler(12), boyut: const Size(720, 1120));
    await tester.tap(find.text('START TEST'));
    await bekle(tester);

    final secenekler = find.textContaining(RegExp(r'^anlam\d+$'));
    expect(secenekler, findsNWidgets(4));
    final dugmeler = find.byType(ElevatedButton);
    expect(dugmeler, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      final kutu = tester.getRect(dugmeler.at(i));
      expect(kutu.bottom, lessThanOrEqualTo(560), reason: '${i + 1}. şık ekrandan taşıyor');
      expect(kutu.height, greaterThanOrEqualTo(40), reason: '${i + 1}. şık dokunulamayacak kadar kısa');
    }
    // Nova düğmesi soru sürerken şıkların üstüne binmez.
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.tap(dugmeler.at(3));
    await bekle(tester, 1700);
    expect(find.text('Question: 2 / 10'), findsOneWidget);
  });

  testWidgets('uzun ekranda şıklar eski boyunda kalır, giriş ekranında Nova düğmesi durur', (tester) async {
    await ekraniAc(tester, kelimeler(12));
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.tap(find.text('START TEST'));
    await bekle(tester);
    expect(tester.getSize(find.byType(ElevatedButton).first).height, 65);
  });

  group('ilerleme kaydı', () {
    late IlerlemeServisi ilerleme;
    setUp(() {
      // Bu dosyadaki öteki testler telefon kaydına dokunmaz; ilerleme kaydı sahte depoya yazar.
      SharedPreferences.setMockInitialValues({});
      ilerleme = IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
    });

    testWidgets('test bitince puan, soru sayısı ve seviye ilerlemeye yazılır', (tester) async {
      await ekraniAc(tester, kelimeler(15));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      expect(ilerleme.ozet.value.testSayisi, 0, reason: 'test bitmeden kayıt yok');

      for (var i = 0; i < 10; i++) {
        // İlk üç soru doğru, kalanı yanlış cevaplanır.
        final dogru = dogruCevap(tester);
        final secilen = i < 3
            ? dogru
            : tester
                .widgetList<Text>(find.textContaining(RegExp(r'^anlam\d+$')))
                .map((t) => t.data!)
                .firstWhere((m) => m != dogru);
        await tester.tap(find.text(secilen));
        await bekle(tester, 1700);
      }
      expect(find.text('Your Score: 3 / 10'), findsOneWidget);

      final ozet = ilerleme.ozet.value;
      expect(ozet.testSayisi, 1);
      expect(ozet.testSonPuan, 3);
      expect(ozet.testSonToplam, 10);
      expect(ozet.testEnIyi, 30);
      expect(ozet.testSeviye, 'A1');
      expect(ozet.sonTur, 'test');
    });

    testWidgets('ondan az kelimeyle çözülen testte soru sayısı kelime sayısıdır', (tester) async {
      await ekraniAc(tester, kelimeler(5));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text(dogruCevap(tester)));
        await bekle(tester, 1700);
      }
      expect(ilerleme.ozet.value.testSonPuan, 5);
      expect(ilerleme.ozet.value.testSonToplam, 5);
      expect(ilerleme.ozet.value.testEnIyi, 100);
    });
  });

  group('eğitmenime gönder', () {
    const hedef = HocaHedefi(ogrenciId: 'o1', egitmenId: 'e1');
    late List<String> giden;
    Future<void> kaydet({required String ogrenciId, required String egitmenId, required String metin}) async {
      giden.add('$ogrenciId|$egitmenId|$metin');
    }

    setUp(() {
      giden = [];
      hocamaGonderBelleginiSifirla();
      SharedPreferences.setMockInitialValues({});
      IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
    });

    Future<void> ac(WidgetTester tester, {HocaHedefiBulucu? hedefBul, Size boyut = const Size(1080, 2400)}) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[0],
        home: TestEkrani(tumKelimeler: kelimeler(5), hocaHedefiBul: hedefBul, hocaGonderici: kaydet),
      ));
      await bekle(tester);
    }

    /// Beş soruluk testi çözer; ilk [dogruSayisi] soru doğru, kalanı yanlış cevaplanır.
    Future<void> testiCoz(WidgetTester tester, {int dogruSayisi = 5}) async {
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      for (var i = 0; i < 5; i++) {
        final dogru = dogruCevap(tester);
        final secilen = i < dogruSayisi
            ? dogru
            : tester
                .widgetList<Text>(find.textContaining(RegExp(r'^anlam\d+$')))
                .map((t) => t.data!)
                .firstWhere((m) => m != dogru);
        await tester.tap(find.text(secilen));
        await bekle(tester, 1700);
      }
    }

    final dugme = find.widgetWithText(OutlinedButton, 'Eğitmenime gönder');
    final gonderildi = find.widgetWithText(OutlinedButton, 'Eğitmenine gönderildi');

    testWidgets('giriş yokken (Firebase yok) sonuç penceresinde düğme çizilmez', (tester) async {
      await ac(tester);
      await testiCoz(tester);
      expect(find.text('Your Score: 5 / 5'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('eğitmen seçilmemişse ya da hesap eğitmense düğme çizilmez', (tester) async {
      // Parçanın kendi kuralı: eğitmeni olmayan öğrenci ve eğitmen hesabı için hedef yoktur.
      final profiller = [
        Kullanici.belgeden('o1', {'rol': 'ogrenci'}),
        Kullanici.belgeden('e1', {'rol': 'egitmen', 'egitmenId': 'e2'}),
      ];
      for (final profil in profiller) {
        await ac(tester, hedefBul: () async => hocaHedefi(profil));
        await testiCoz(tester);
        expect(find.text('Your Score: 5 / 5'), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNothing, reason: profil.rol);
        await tester.tap(find.text('Close'));
        await bekle(tester);
        await tester.pumpWidget(const SizedBox());
      }
      expect(giden, isEmpty);
    });

    testWidgets('hedef aranırken hata çıkarsa düğme çizilmez, pencere bozulmaz', (tester) async {
      await ac(tester, hedefBul: () async => throw StateError('ağ yok'));
      await testiCoz(tester);
      expect(find.text('Your Score: 5 / 5'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('onaydan sonra doğru sayısı, soru sayısı ve seviye eğitmene gider; ikinci kez gitmez', (tester) async {
      await ac(tester, hedefBul: () async => hocaHedefi(Kullanici.belgeden('o1', {'rol': 'ogrenci', 'egitmenId': 'e1'})));
      await testiCoz(tester, dogruSayisi: 3);
      expect(find.text('Your Score: 3 / 5'), findsOneWidget);
      expect(dugme, findsOneWidget);

      await tester.tap(dugme);
      await bekle(tester);
      const mesaj = 'Kelime testi sonucum: 5 sorudan 3 doğru (%60). Seviye: A1.';
      expect(find.text('Eğitmenine gönderilsin mi?'), findsOneWidget);
      expect(find.text(mesaj), findsOneWidget);
      expect(giden, isEmpty, reason: 'onaydan önce gönderilmez');

      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, ['o1|e1|$mesaj']);
      // Gönderilen metinde sorulan kelimeler yoktur.
      expect(giden.single, isNot(contains('word')));
      expect(giden.single, isNot(contains('anlam')));
      expect(gonderildi, findsOneWidget);
      expect(tester.widget<OutlinedButton>(gonderildi).onPressed, isNull);
      // Sonuç penceresi açık kalır.
      expect(find.text('Your Score: 3 / 5'), findsOneWidget);

      await tester.tap(gonderildi, warnIfMissed: false);
      await bekle(tester);
      expect(giden, hasLength(1));
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('gönderim bildirimi sonuç penceresinin üstünde çıkar, arkasında kalmaz', (tester) async {
      final pencereAlani = find.byKey(const ValueKey('test-sonucu-bildirim-alani'));
      var hataVer = true;
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[0],
        home: TestEkrani(
          tumKelimeler: kelimeler(5),
          hocaHedefiBul: () async => hedef,
          hocaGonderici: ({required String ogrenciId, required String egitmenId, required String metin}) async {
            if (hataVer) throw const HesapHatasi('Eğitmenin değişmiş.');
            giden.add(metin);
          },
        ),
      ));
      await bekle(tester);
      await testiCoz(tester);

      // Hata: açıklama pencerenin kendi alanında görünür, düğme yeniden kullanılabilir.
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(find.descendant(of: pencereAlani, matching: find.text('Eğitmenin değişmiş.')), findsOneWidget);
      expect(dugme, findsOneWidget);
      expect(find.text('Your Score: 5 / 5'), findsOneWidget);

      // Başarı bildirimi de aynı yerde çıkar.
      hataVer = false;
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(find.descendant(of: pencereAlani, matching: find.text('Eğitmenine gönderildi.')), findsOneWidget);
      expect(giden, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));

      // Pencere yine "Close" ile kapanır ve giriş ekranına dönülür.
      await tester.tap(find.text('Close'));
      await bekle(tester);
      expect(find.text('Select Level for Quiz'), findsOneWidget);
    });

    testWidgets('onay verilmezse gönderilmez, düğme yeniden kullanılabilir', (tester) async {
      await ac(tester, hedefBul: () async => hedef);
      await testiCoz(tester);
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Vazgeç'));
      await bekle(tester);
      expect(giden, isEmpty);
      expect(dugme, findsOneWidget);
      expect(tester.widget<OutlinedButton>(dugme).onPressed, isNotNull);
    });

    testWidgets('yeni çözülen test ayrı sonuçtur: o da bir kez gönderilebilir', (tester) async {
      await ac(tester, hedefBul: () async => hedef);
      for (var tur = 1; tur <= 2; tur++) {
        await testiCoz(tester);
        await tester.tap(dugme);
        await bekle(tester);
        await tester.tap(find.text('Gönder'));
        await bekle(tester);
        expect(giden, hasLength(tur), reason: '$tur. test');
        await tester.tap(find.text('Close'));
        await bekle(tester);
        await tester.pump(const Duration(seconds: 5));
      }
    });

    testWidgets('küçük ekranda (360x640) sonuç penceresi taşmaz, iki düğme de ekranda kalır', (tester) async {
      await ac(tester, hedefBul: () async => hedef, boyut: const Size(720, 1280));
      await testiCoz(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Your Score: 5 / 5'), findsOneWidget);
      for (final Finder f in [dugme, find.text('Close')]) {
        final kutu = tester.getRect(f);
        expect(kutu.left, greaterThanOrEqualTo(0));
        expect(kutu.right, lessThanOrEqualTo(360));
        expect(kutu.bottom, lessThanOrEqualTo(640));
      }
      // Onay penceresi de taşmaz.
      await tester.tap(dugme);
      await bekle(tester);
      expect(find.text('Eğitmenine gönderilsin mi?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Vazgeç'));
      await bekle(tester);
      // Pencere kapanınca giriş ekranına dönülür (1. aşamadaki davranış korunur).
      await tester.tap(find.text('Close'));
      await bekle(tester);
      expect(find.text('Select Level for Quiz'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('yanlışların tekrarı', () {
    late IlerlemeServisi ilerleme;
    late TekrarServisi tekrar;
    DateTime simdi = DateTime(2027, 1, 20, 15);

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      simdi = DateTime(2027, 1, 20, 15);
      ilerleme = IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
      tekrar = TekrarServisi.varsayilan = TekrarServisi(uidOku: () => null, saat: () => simdi);
    });

    /// Ekrandaki soruyu yanlış yanıtlar; sorulan kelimeyi ("word3") döndürür.
    Future<String> yanlisYanitla(WidgetTester tester) async {
      final dogru = dogruCevap(tester);
      final yanlis = tester
          .widgetList<Text>(find.textContaining(RegExp(r'^anlam\d+$')))
          .map((t) => t.data!)
          .firstWhere((m) => m != dogru);
      await tester.tap(find.text(yanlis));
      await bekle(tester, 1700);
      return dogru.replaceFirst('anlam', 'word');
    }

    testWidgets('hepsi doğruysa yanlış listesi ve tekrar düğmesi çıkmaz', (tester) async {
      await ekraniAc(tester, kelimeler(5));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text(dogruCevap(tester)));
        await bekle(tester, 1700);
      }
      expect(find.text('Your Score: 5 / 5'), findsOneWidget);
      expect(find.text('Yanlışların'), findsNothing);
      expect(find.text('Yanlışlarımı tekrar sor'), findsNothing);
      expect(tekrar.deste.value.bosMu, isTrue);
    });

    testWidgets('yanlışlar doğrusuyla listelenir ve zor kelimeler destesine girer', (tester) async {
      await ekraniAc(tester, kelimeler(5));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      final yanlislar = <String>[];
      for (var i = 0; i < 5; i++) {
        if (i < 2) {
          yanlislar.add(await yanlisYanitla(tester));
        } else {
          await tester.tap(find.text(dogruCevap(tester)));
          await bekle(tester, 1700);
        }
      }
      expect(find.text('Your Score: 3 / 5'), findsOneWidget);
      expect(find.text('Yanlışların'), findsOneWidget);
      for (final kelime in yanlislar) {
        expect(find.byKey(ValueKey('test-yanlisi-$kelime')), findsOneWidget);
        expect(tekrar.deste.value.icinde(kelime), isTrue);
      }
      final satir = tester.widget<Text>(
        find.descendant(of: find.byKey(ValueKey('test-yanlisi-${yanlislar.first}')), matching: find.byType(Text)),
      );
      final metin = satir.textSpan!.toPlainText();
      expect(metin, contains('${yanlislar.first} = ${yanlislar.first.replaceFirst('word', 'anlam')}'));
      expect(metin, contains('Senin yanıtın: anlam'));
      expect(tekrar.deste.value.sayi, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"Yanlışlarımı tekrar sor" yalnızca yanlışları sorar; tur ilerlemeye test olarak yazılmaz', (tester) async {
      await ekraniAc(tester, kelimeler(6));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      final yanlislar = <String>[];
      for (var i = 0; i < 6; i++) {
        if (i < 2) {
          yanlislar.add(await yanlisYanitla(tester));
        } else {
          await tester.tap(find.text(dogruCevap(tester)));
          await bekle(tester, 1700);
        }
      }
      expect(ilerleme.ozet.value.testSayisi, 1);
      expect(ilerleme.ozet.value.testSonPuan, 4);

      await tester.tap(find.text('Yanlışlarımı tekrar sor'));
      await bekle(tester);
      expect(find.text('Question: 1 / 2'), findsOneWidget);
      final sorulanlar = <String>[];
      for (var i = 0; i < 2; i++) {
        final dogru = dogruCevap(tester);
        sorulanlar.add(dogru.replaceFirst('anlam', 'word'));
        await tester.tap(find.text(dogru));
        await bekle(tester, 1700);
      }
      expect(sorulanlar, unorderedEquals(yanlislar));
      expect(find.text('Tekrar bitti'), findsOneWidget);
      expect(find.text('Your Score: 2 / 2'), findsOneWidget);
      expect(find.text('Yanlışlarımı tekrar sor'), findsNothing);

      expect(ilerleme.ozet.value.testSayisi, 1, reason: 'tekrar turu ayrı test sayılmaz');
      expect(ilerleme.ozet.value.testSonPuan, 4, reason: 'son test puanı ezilmez');
      // Aynı gün bilinen kelime desteden çıkmaz ve ilerlemez: yarın yeniden sorulacak.
      for (final kelime in yanlislar) {
        expect(tekrar.deste.value.kayit(kelime)!.kutu, 1);
      }

      await tester.tap(find.text('Close'));
      await bekle(tester);
      expect(find.text('Select Level for Quiz'), findsOneWidget);
    });

    testWidgets('tekrar turunda yine yanlış yapılan kelime yeniden sorulabilir', (tester) async {
      await ekraniAc(tester, kelimeler(5));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      final ilk = await yanlisYanitla(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text(dogruCevap(tester)));
        await bekle(tester, 1700);
      }
      await tester.tap(find.text('Yanlışlarımı tekrar sor'));
      await bekle(tester);
      expect(await yanlisYanitla(tester), ilk);
      expect(find.text('Your Score: 0 / 1'), findsOneWidget);
      expect(find.text('Yanlışlarımı tekrar sor'), findsOneWidget);
      expect(tekrar.deste.value.kayit(ilk)!.yanlis, 2);
    });

    testWidgets('zorlanılan kelimeler teste öncelikle girer; tekrarı gelen doğru bilinince kutusu ilerler', (tester) async {
      tekrar.bilemedi('word20');
      tekrar.bilemedi('word21');
      await tekrar.bosalt();
      simdi = simdi.add(const Duration(days: 1));

      await ekraniAc(tester, kelimeler(40));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      final sorulanlar = <String>[];
      for (var i = 0; i < 10; i++) {
        final dogru = dogruCevap(tester);
        sorulanlar.add(dogru.replaceFirst('anlam', 'word'));
        await tester.tap(find.text(dogru));
        await bekle(tester, 1700);
      }
      expect(sorulanlar, containsAll(['word20', 'word21']));
      await tekrar.bosalt();
      expect(tekrar.deste.value.kayit('word20')!.kutu, 2);
      expect(tekrar.deste.value.kayit('word21')!.kutu, 2);
    });

    testWidgets('küçük ekranda (360x640) on yanlışlı sonuç penceresi taşmaz, düğmeler ekranda kalır', (tester) async {
      await ekraniAc(tester, kelimeler(15), boyut: const Size(720, 1280));
      await tester.tap(find.text('START TEST'));
      await bekle(tester);
      for (var i = 0; i < 10; i++) {
        await yanlisYanitla(tester);
      }
      expect(find.text('Your Score: 0 / 10'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final ekran = tester.getRect(find.byType(MaterialApp));
      expect(ekran.contains(tester.getCenter(find.text('Close'))), isTrue);
      expect(ekran.contains(tester.getCenter(find.text('Yanlışlarımı tekrar sor'))), isTrue);
    });
  });
}
