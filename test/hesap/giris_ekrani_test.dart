import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';

import 'cizim_olcumu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  const aciklama = "Emin değilsen A2 seç, sonra Profilim'den değiştirebilirsin.";

  ChoiceChip cip(WidgetTester tester, String etiket) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, etiket));

  // [tema] verilirse uygulamanın tema listesindeki o sıradaki tema kullanılır.
  Future<void> kayitFormunuAc(WidgetTester tester, {int? tema}) async {
    await tester.pumpWidget(MaterialApp(theme: tema == null ? null : AppThemes.themes[tema], home: const GirisEkrani()));
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pump();
  }

  group('HesapSeviyeSecici', () {
    testWidgets('bütün seviyeleri gösterir, seçileni işaretler ve dokunulanı bildirir', (tester) async {
      String? secilen;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: HesapSeviyeSecici(secili: 'B1', onDegisti: (seviye) => secilen = seviye)),
      ));

      expect(find.text('Seviye'), findsOneWidget);
      for (final seviye in seviyeler) {
        expect(cip(tester, seviye).selected, seviye == 'B1', reason: seviye);
      }
      await tester.tap(find.widgetWithText(ChoiceChip, 'C2'));
      expect(secilen, 'C2');
    });

    testWidgets('açıklama verilmişse gösterilir', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: HesapSeviyeSecici(secili: 'A2', onDegisti: (_) {}, aciklama: 'not')),
      ));
      expect(find.text('not'), findsOneWidget);
    });
  });

  group('kayıt formu', () {
    testWidgets('giriş ve şifre sıfırlama formunda seviye sorulmaz', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: GirisEkrani()));
      expect(find.byType(ChoiceChip), findsNothing);

      await tester.tap(find.text('Şifremi unuttum'));
      await tester.pump();
      expect(find.byType(ChoiceChip), findsNothing);
    });

    testWidgets('seviye sorulur; A2 seçili gelir ve açıklama görünür', (tester) async {
      await kayitFormunuAc(tester);

      expect(find.byType(ChoiceChip), findsNWidgets(seviyeler.length));
      expect(find.text('C2'), findsOneWidget);
      expect(find.text(aciklama), findsOneWidget);
      for (final seviye in seviyeler) {
        expect(cip(tester, seviye).selected, seviye == varsayilanSeviye, reason: seviye);
      }
    });

    // Varsayılan tema açıktır; çipin kendi Material'i tema zeminini boyarsa beyaz yazı okunmaz.
    for (var tema = 0; tema < temaAdlari.length; tema++) {
      testWidgets('${temaAdlari[tema]} temasında seviye çiplerinin yazısı çizilen zeminde okunur', (tester) async {
        await kayitFormunuAc(tester, tema: tema);

        cipleriDenetle(tester, beklenenSayi: seviyeler.length, ortam: temaAdlari[tema]);
      });
    }

    testWidgets('dokunulan seviye seçilir, öteki seçimler kalkar', (tester) async {
      await kayitFormunuAc(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'B2'));
      await tester.pump();
      for (final seviye in seviyeler) {
        expect(cip(tester, seviye).selected, seviye == 'B2', reason: seviye);
      }
    });

    testWidgets('seçim, girişe dönüp yeniden kayıt formu açılınca korunur', (tester) async {
      await kayitFormunuAc(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'C1'));
      await tester.pump();

      await tester.tap(find.text('Zaten hesabın var mı? Giriş yap'));
      await tester.pump();
      await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
      await tester.pump();
      expect(cip(tester, 'C1').selected, isTrue);
    });

    testWidgets('ad alanında klavyenin "ileri" tuşu seviye çiplerini atlayıp e-postaya geçer', (tester) async {
      await kayitFormunuAc(tester);

      await tester.tap(find.widgetWithText(TextFormField, 'Adın'));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextFormField, 'Adın'), 'Deniz');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      final eposta = tester.widget<EditableText>(
        find.descendant(of: find.widgetWithText(TextFormField, 'E-posta'), matching: find.byType(EditableText)),
      );
      expect(eposta.focusNode.hasPrimaryFocus, isTrue);
    });

    testWidgets('küçük ekranda (320x568) altı seviye çipi kartın içinde, en çok iki satırda durur', (tester) async {
      const ekran = Size(320, 568);
      tester.view.physicalSize = ekran;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await kayitFormunuAc(tester);
      expect(tester.takeException(), isNull);

      // Çipler satır kırar, form da kaydırılır; taşma hatası hiç çıkmaz. Bu yüzden yerleşim ölçülür.
      final Rect alan = tester.getRect(find.byType(HesapSeviyeSecici));
      expect(alan.left, greaterThanOrEqualTo(0));
      expect(alan.right, lessThanOrEqualTo(ekran.width));
      final cipler = [for (final seviye in seviyeler) tester.getRect(find.widgetWithText(ChoiceChip, seviye))];
      for (var i = 0; i < cipler.length; i++) {
        expect(cipler[i].left, greaterThanOrEqualTo(alan.left), reason: seviyeler[i]);
        expect(cipler[i].right, lessThanOrEqualTo(alan.right), reason: seviyeler[i]);
        for (var j = i + 1; j < cipler.length; j++) {
          expect(cipler[i].overlaps(cipler[j]), isFalse, reason: '${seviyeler[i]} ile ${seviyeler[j]} üst üste');
        }
      }
      expect({for (final cip in cipler) cip.top}, hasLength(lessThanOrEqualTo(2)), reason: 'satır sayısı');
      // Seviye alanı e-posta alanını ilk ekranın dışına itmez.
      expect(tester.getRect(find.widgetWithText(TextFormField, 'E-posta')).bottom, lessThanOrEqualTo(ekran.height));
    });

    // Kayıt işlevinin sahtesi verilir; formun ona ne gönderdiği görülür.
    Future<List<Map<String, String>>> sahteKayitlaGonder(WidgetTester tester, {String? dokunulanSeviye}) async {
      final cagrilar = <Map<String, String>>[];
      await tester.pumpWidget(MaterialApp(
        home: GirisEkrani(
          kayitOl: ({required ad, required eposta, required sifre, required seviye}) async {
            cagrilar.add({'ad': ad, 'eposta': eposta, 'sifre': sifre, 'seviye': seviye});
          },
        ),
      ));
      await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
      await tester.pump();
      await tester.enterText(find.widgetWithText(TextFormField, 'Adın'), 'Deniz');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-posta'), 'deniz@ornek.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '123456');
      if (dokunulanSeviye != null) {
        await tester.tap(find.widgetWithText(ChoiceChip, dokunulanSeviye));
        await tester.pump();
      }
      await tester.ensureVisible(find.text('Hesap oluştur'));
      await tester.tap(find.text('Hesap oluştur'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      return cagrilar;
    }

    testWidgets('seçilen seviye, ad, e-posta ve şifreyle birlikte kayıt işlevine gider', (tester) async {
      final cagrilar = await sahteKayitlaGonder(tester, dokunulanSeviye: 'B2');

      expect(cagrilar, [
        {'ad': 'Deniz', 'eposta': 'deniz@ornek.com', 'sifre': '123456', 'seviye': 'B2'},
      ]);
      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsNothing);
    });

    testWidgets('seviyeye dokunulmazsa kayıt işlevine A2 gider', (tester) async {
      final cagrilar = await sahteKayitlaGonder(tester);

      expect(cagrilar.single['seviye'], varsayilanSeviye);
    });

    testWidgets('form eksikse kayıt işlevi çağrılmaz', (tester) async {
      var cagri = 0;
      await tester.pumpWidget(MaterialApp(
        home: GirisEkrani(
          kayitOl: ({required ad, required eposta, required sifre, required seviye}) async => cagri++,
        ),
      ));
      await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
      await tester.pump();
      await tester.ensureVisible(find.text('Hesap oluştur'));
      await tester.tap(find.text('Hesap oluştur'));
      await tester.pump();

      expect(cagri, 0);
      expect(find.text('Adını yaz.'), findsOneWidget);
    });

    testWidgets('Firebase yokken gönderince çökmeden hata mesajı gösterir', (tester) async {
      await kayitFormunuAc(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Adın'), 'Deniz');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-posta'), 'deniz@ornek.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), '123456');
      await tester.tap(find.widgetWithText(ChoiceChip, 'B1'));
      await tester.pump();

      await tester.ensureVisible(find.text('Hesap oluştur'));
      await tester.tap(find.text('Hesap oluştur'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Hesap özellikleri bu platformda kullanılamıyor.'), findsOneWidget);
      expect(cip(tester, 'B1').selected, isTrue);
    });
  });

  group('eğitmeni bırakma ve değiştirme onayı', () {
    test('bırakırken sohbete artık yazılamayacağını ve eğitmenin ilerlemeyi göremeyeceğini söyler', () {
      final metin = egitmenDegisimMetni(eskiAd: 'Ayşe Hoca');

      expect(metin.baslik, 'Eğitmeni bırak');
      expect(metin.onay, 'Bırak');
      expect(metin.aciklama, contains('Ayşe Hoca ile sohbetin kapanır: ikiniz de artık bu sohbete yazamazsınız.'));
      expect(metin.aciklama, contains('Ayşe Hoca ilerleme özetini de artık göremez.'));
      // Kurallar eski mesajları silmez ve aynı eğitmen yeniden seçilince sohbet yeniden açılır.
      expect(metin.aciklama, contains('Eski mesajlar silinmez'));
      expect(metin.aciklama, contains('yeniden seçersen sohbet kaldığı yerden açılır'));
    });

    test('değiştirirken yeni eğitmenin ilerlemeyi göreceğini, eskisinin göremeyeceğini söyler', () {
      final metin = egitmenDegisimMetni(eskiAd: 'Ayşe Hoca', yeniAd: 'Mehmet Hoca');

      expect(metin.baslik, 'Eğitmeni değiştir');
      expect(metin.onay, 'Değiştir');
      expect(metin.aciklama, contains('Ayşe Hoca ile sohbetin kapanır: ikiniz de artık bu sohbete yazamazsınız.'));
      expect(metin.aciklama, contains('Mehmet Hoca ilerleme özetini görür; Ayşe Hoca artık göremez.'));
      expect(metin.aciklama, contains('Eski mesajlar silinmez'));
    });

    test('adlar bilinmiyorsa genel sözlerle yazar', () {
      expect(egitmenDegisimMetni().aciklama, startsWith('Şu anki eğitmenin ile sohbetin kapanır'));
      expect(
        egitmenDegisimMetni(eskiAd: ' ', yeniAd: '').aciklama,
        contains('Yeni eğitmenin ilerleme özetini görür; Şu anki eğitmenin artık göremez.'),
      );
    });

    Future<List<bool>> pencereyiAc(WidgetTester tester, {String? yeniAd}) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sonuclar = <bool>[];
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  sonuclar.add(await egitmenDegisimOnayiIste(context, eskiAd: 'Ayşe Hoca', yeniAd: yeniAd)),
              child: const Text('aç'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      return sonuclar;
    }

    testWidgets('yalnızca onay düğmesi true döndürür; küçük ekranda taşmaz', (tester) async {
      var sonuclar = await pencereyiAc(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Eğitmeni bırak'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Bırak'));
      await tester.pumpAndSettle();
      expect(sonuclar, [true]);

      sonuclar = await pencereyiAc(tester, yeniAd: 'Mehmet Hoca');
      expect(tester.takeException(), isNull);
      expect(find.text('Eğitmeni değiştir'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Vazgeç'));
      await tester.pumpAndSettle();
      expect(sonuclar, [false]);

      sonuclar = await pencereyiAc(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(sonuclar, [false]);
    });
  });
}
