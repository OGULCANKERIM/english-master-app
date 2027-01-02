import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/screens/ana_menu/ilk_adimlar.dart';

import '../hesap/cizim_olcumu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Kullanici kullanici({String uid = 'o1', String rol = rolOgrenci, String? egitmenId, String ad = 'Deniz'}) =>
      Kullanici.belgeden(uid, {'ad': ad, 'rol': rol, 'egitmenId': ?egitmenId});

  group('ilkAdim', () {
    test('giriş yoksa giriş önerilir (rol ve eğitmen ne olursa olsun)', () {
      expect(ilkAdim(girisli: false, rol: null, egitmenId: null), IlkAdim.girisYap);
      expect(ilkAdim(girisli: false, rol: rolEgitmen, egitmenId: 'e1'), IlkAdim.girisYap);
    });

    test('giriş var ama profil henüz gelmediyse kart yok', () {
      expect(ilkAdim(girisli: true, rol: null, egitmenId: null), isNull);
    });

    test('eğitmeni olmayan öğrenciye eğitmen seçimi önerilir', () {
      expect(ilkAdim(girisli: true, rol: rolOgrenci, egitmenId: null), IlkAdim.egitmenSec);
      expect(ilkAdim(girisli: true, rol: rolOgrenci, egitmenId: '  '), IlkAdim.egitmenSec);
    });

    test('eğitmeni olan öğrenciye kart yok', () {
      expect(ilkAdim(girisli: true, rol: rolOgrenci, egitmenId: 'e1'), isNull);
    });

    test('eğitmen hesabına bilgi kartı çıkar', () {
      expect(ilkAdim(girisli: true, rol: rolEgitmen, egitmenId: null), IlkAdim.egitmenBilgisi);
    });

    test('kapatılan adım geri gelmez; başka adımın kapatılmış olması etkilemez', () {
      for (final (girisli, rol, adim) in [
        (false, null, IlkAdim.girisYap),
        (true, rolOgrenci, IlkAdim.egitmenSec),
        (true, rolEgitmen, IlkAdim.egitmenBilgisi),
      ]) {
        expect(ilkAdim(girisli: girisli, rol: rol, egitmenId: null, kapatilanlar: {adim}), isNull);
        final otekiler = IlkAdim.values.toSet()..remove(adim);
        expect(ilkAdim(girisli: girisli, rol: rol, egitmenId: null, kapatilanlar: otekiler), adim);
      }
    });
  });

  group('kapatılan adım kaydı', () {
    test('giriş önerisi telefona, öteki adımlar hesaba bağlıdır', () {
      expect(ilkAdimKaydi(IlkAdim.girisYap, null), 'girisYap');
      expect(ilkAdimKaydi(IlkAdim.girisYap, 'o1'), 'girisYap');
      expect(ilkAdimKaydi(IlkAdim.egitmenSec, 'o1'), 'egitmenSec:o1');
      expect(ilkAdimKaydi(IlkAdim.egitmenBilgisi, 'e1'), 'egitmenBilgisi:e1');
    });

    test('bir hesabın kapattığı kart başka hesapta kapalı sayılmaz', () {
      const kayitlar = ['girisYap', 'egitmenSec:o1'];
      expect(kapatilanIlkAdimlar(kayitlar, 'o1'), {IlkAdim.girisYap, IlkAdim.egitmenSec});
      expect(kapatilanIlkAdimlar(kayitlar, 'o2'), {IlkAdim.girisYap});
      expect(kapatilanIlkAdimlar(const [], 'o1'), isEmpty);
    });
  });

  group('ilkAdimMetni', () {
    test('giriş kartı girişin zorunlu olmadığını söyler', () {
      final metin = ilkAdimMetni(IlkAdim.girisYap);
      expect(metin.aciklama, contains('Eğitmeninle mesajlaşmak ve ilerlemeni göstermek için giriş yap'));
      expect(metin.aciklama, contains('Giriş yapmadan da'));
    });

    test('tek eğitmen varsa adıyla önerilir; yoksa ya da adı boşsa liste önerilir', () {
      expect(ilkAdimMetni(IlkAdim.egitmenSec, tekEgitmenAdi: 'Ayşe Hoca').dugme, 'Ayşe Hoca adlı eğitmeni seç');
      expect(ilkAdimMetni(IlkAdim.egitmenSec, tekEgitmenAdi: 'Ayşe Hoca').aciklama, contains('Eğitmen: Ayşe Hoca.'));
      expect(ilkAdimMetni(IlkAdim.egitmenSec).dugme, 'Eğitmenleri gör');
      expect(ilkAdimMetni(IlkAdim.egitmenSec, tekEgitmenAdi: '  ').dugme, 'Eğitmenleri gör');
    });

    test('eğitmen seçimi, eğitmenin ilerleme özetini göreceğini söyler', () {
      expect(ilkAdimMetni(IlkAdim.egitmenSec).aciklama, contains('ilerleme özetini görür'));
      expect(ilkAdimMetni(IlkAdim.egitmenSec, tekEgitmenAdi: 'Ayşe').aciklama, contains('ilerleme özetini görür'));
    });

    test('eğitmen kartı seçimin nereden yapıldığını söyler', () {
      final metin = ilkAdimMetni(IlkAdim.egitmenBilgisi);
      expect(metin.aciklama, contains('My Tutor kartından seni eğitmen olarak seçecek'));
      expect(metin.aciklama, contains('My Students'));
    });
  });

  group('ilkDeger', () {
    test('ilk değeri döndürür ve aboneliği kapatır', () async {
      var kapandi = false;
      final akis = StreamController<int>(onCancel: () => kapandi = true);
      final sonuc = ilkDeger(akis.stream);
      akis
        ..add(7)
        ..add(8);
      expect(await sonuc, 7);
      await Future<void>.delayed(Duration.zero);
      expect(kapandi, isTrue);
    });

    test('süre dolarsa hata verir ve aboneliği yine kapatır', () async {
      var kapandi = false;
      final akis = StreamController<int>(onCancel: () => kapandi = true);
      await expectLater(
        ilkDeger(akis.stream, sure: const Duration(milliseconds: 20)),
        throwsA(isA<TimeoutException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(kapandi, isTrue);
    });

    test('akışın hatasını iletir', () async {
      await expectLater(ilkDeger(Stream<int>.error(StateError('yok'))), throwsStateError);
    });
  });

  group('IlkAdimlarKarti', () {
    Future<List<(IlkAdim, Kullanici?)>> goster(
      WidgetTester tester, {
      bool hazir = true,
      String? uid,
      Kullanici? profil,
      Future<List<Kullanici>> Function()? egitmenleriOku,
      int tema = 0,
      double genislik = 320,
      double yaziOlcegi = 1,
    }) async {
      final acilanlar = <(IlkAdim, Kullanici?)>[];
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[tema],
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(yaziOlcegi)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: genislik,
                  child: IlkAdimlarKarti(
                    hazir: hazir,
                    uid: uid,
                    profil: profil,
                    onAc: (adim, egitmen) => acilanlar.add((adim, egitmen)),
                    egitmenleriOku: egitmenleriOku ?? () async => fail('eğitmen listesi okunmamalı'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump();
      return acilanlar;
    }

    final egitmen = kullanici(uid: 'e1', rol: rolEgitmen, ad: 'Ayşe Hoca');

    testWidgets('girişsiz: giriş önerir, düğme giriş adımını bildirir', (tester) async {
      final acilanlar = await goster(tester);

      expect(find.text('Giriş yap'), findsOneWidget);
      await tester.tap(find.text('Giriş yap ya da kayıt ol'));
      expect(acilanlar, [(IlkAdim.girisYap, null)]);
    });

    testWidgets('oturum durumu bilinmeden kart çizilmez', (tester) async {
      await goster(tester, hazir: false);

      expect(find.text('Giriş yap'), findsNothing);
      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
    });

    testWidgets('giriş var, profil gelmedi: kart yok ve eğitmen listesi okunmaz', (tester) async {
      await goster(tester, uid: 'o1');

      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
    });

    testWidgets('eğitmeni olan öğrenci: kart yok ve eğitmen listesi okunmaz', (tester) async {
      await goster(tester, uid: 'o1', profil: kullanici(egitmenId: 'e1'));

      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
    });

    testWidgets('eğitmensiz öğrenci, tek eğitmen: adıyla önerir ve o eğitmeni bildirir', (tester) async {
      final acilanlar = await goster(tester, uid: 'o1', profil: kullanici(), egitmenleriOku: () async => [egitmen]);

      expect(find.text('Eğitmenini seç'), findsOneWidget);
      await tester.tap(find.text('Ayşe Hoca adlı eğitmeni seç'));
      expect(acilanlar, [(IlkAdim.egitmenSec, egitmen)]);
    });

    testWidgets('eğitmensiz öğrenci, birden çok eğitmen ya da hiç yok: listeye götürür', (tester) async {
      final ikinci = kullanici(uid: 'e2', rol: rolEgitmen, ad: 'Mehmet Hoca');
      for (final liste in [
        [egitmen, ikinci],
        <Kullanici>[],
      ]) {
        await tester.pumpWidget(const SizedBox());
        final acilanlar = await goster(tester, uid: 'o1', profil: kullanici(), egitmenleriOku: () async => liste);

        await tester.tap(find.text('Eğitmenleri gör'));
        expect(acilanlar, [(IlkAdim.egitmenSec, null)]);
      }
    });

    testWidgets('eğitmen listesi okunamazsa kart genel metniyle kalır', (tester) async {
      final acilanlar = await goster(
        tester,
        uid: 'o1',
        profil: kullanici(),
        egitmenleriOku: () async => throw StateError('ağ yok'),
      );

      await tester.tap(find.text('Eğitmenleri gör'));
      expect(acilanlar, [(IlkAdim.egitmenSec, null)]);
    });

    testWidgets('eğitmen listesi hesap başına bir kez okunur; kart yeniden çizilince yeniden okunmaz', (tester) async {
      var okuma = 0;
      Future<List<Kullanici>> oku() async {
        okuma++;
        return [egitmen];
      }

      await goster(tester, uid: 'o1', profil: kullanici(), egitmenleriOku: oku);
      expect(okuma, 1);

      // Profil olayı yinelenir, tema değişir: kart yeniden kurulur ama liste yeniden okunmaz.
      await goster(tester, uid: 'o1', profil: kullanici(ad: 'Deniz Y.'), egitmenleriOku: oku, tema: 1);
      await goster(tester, uid: 'o1', profil: kullanici(), egitmenleriOku: oku, tema: 2);
      expect(okuma, 1);
      expect(find.text('Ayşe Hoca adlı eğitmeni seç'), findsOneWidget);

      // Başka hesap girince o hesap için bir kez daha okunur.
      await goster(tester, uid: 'o2', profil: kullanici(uid: 'o2'), egitmenleriOku: oku);
      expect(okuma, 2);
    });

    testWidgets('öğrenci eğitmen seçince kart kendiliğinden kalkar', (tester) async {
      await goster(tester, uid: 'o1', profil: kullanici(), egitmenleriOku: () async => [egitmen]);
      expect(find.text('Eğitmenini seç'), findsOneWidget);

      await goster(tester, uid: 'o1', profil: kullanici(egitmenId: 'e1'), egitmenleriOku: () async => [egitmen]);
      expect(find.text('Eğitmenini seç'), findsNothing);
      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
    });

    testWidgets('eğitmen hesabı: bilgi kartı çıkar, eğitmen listesi okunmaz, düğme profili bildirir', (tester) async {
      final acilanlar = await goster(tester, uid: 'e1', profil: egitmen);

      expect(find.text('Eğitmen hesabın hazır'), findsOneWidget);
      await tester.tap(find.text('Tanıtımını yaz'));
      expect(acilanlar, [(IlkAdim.egitmenBilgisi, null)]);
    });

    testWidgets('kapatılan kart kalkar, telefona yazılır ve yeniden açılışta gelmez', (tester) async {
      await goster(tester);
      await tester.tap(find.byTooltip('Kartı kapat'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Giriş yap'), findsNothing);
      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
      expect((await SharedPreferences.getInstance()).getStringList(kapatilanIlkAdimlarAnahtari), ['girisYap']);

      // Uygulama yeniden açılır.
      await tester.pumpWidget(const SizedBox());
      await goster(tester);
      expect(find.text('Giriş yap'), findsNothing);
    });

    testWidgets('bir hesabın kapattığı kart öteki hesapta ve öteki adımda yine görünür', (tester) async {
      SharedPreferences.setMockInitialValues({
        kapatilanIlkAdimlarAnahtari: ['egitmenSec:o1'],
      });
      await goster(tester, uid: 'o1', profil: kullanici());
      expect(find.text('Eğitmenini seç'), findsNothing);

      await goster(tester, uid: 'o2', profil: kullanici(uid: 'o2'), egitmenleriOku: () async => []);
      expect(find.text('Eğitmenini seç'), findsOneWidget);

      await goster(tester);
      expect(find.text('Giriş yap'), findsOneWidget);
    });

    testWidgets('kapatma, önceden kapatılmış başka kartların kaydını silmez', (tester) async {
      SharedPreferences.setMockInitialValues({
        kapatilanIlkAdimlarAnahtari: ['egitmenSec:o1'],
      });
      await goster(tester);
      await tester.tap(find.byTooltip('Kartı kapat'));
      await tester.pump();

      expect(
        (await SharedPreferences.getInstance()).getStringList(kapatilanIlkAdimlarAnahtari),
        unorderedEquals(['egitmenSec:o1', 'girisYap']),
      );
    });

    // Üç kartın en uzun metinleri, beş temada, dar ekranda ve büyük yazıda taşmadan çizilir;
    // yazılar kartın zemininde okunur.
    final durumlar = <String, ({String? uid, Kullanici? profil, List<Kullanici> egitmenler})>{
      'giriş': (uid: null, profil: null, egitmenler: const []),
      'eğitmen seç': (
        uid: 'o1',
        profil: kullanici(),
        egitmenler: [kullanici(uid: 'e1', rol: rolEgitmen, ad: 'Abdurrahman Gazi Yılmazoğulları Hocaefendi')],
      ),
      'eğitmen bilgisi': (uid: 'e1', profil: egitmen, egitmenler: const []),
    };
    for (var tema = 0; tema < temaAdlari.length; tema++) {
      for (final durum in durumlar.entries) {
        testWidgets('${temaAdlari[tema]}, ${durum.key}: 320 genişlikte ve 1,5 kat yazıda taşmaz, okunur', (tester) async {
          final d = durum.value;
          await goster(
            tester,
            uid: d.uid,
            profil: d.profil,
            egitmenleriOku: () async => d.egitmenler,
            tema: tema,
            yaziOlcegi: 1.5,
          );

          expect(tester.takeException(), isNull);
          final kart = find.byType(IlkAdimlarKarti);
          expect(tester.getSize(kart).height, greaterThan(0));
          final zemin = AppThemes.themes[tema].cardColor;
          final yazilar = tester.widgetList<RichText>(find.descendant(of: kart, matching: find.byType(RichText)));
          expect(yazilar, isNotEmpty);
          for (final yazi in yazilar) {
            final renk = yazi.text.style?.color;
            if (renk == null) continue;
            // Simge yazı değildir: 3 yeter (WCAG 1.4.11); yazı için 4,5 aranır.
            final simge = yazi.text.style?.fontFamily == 'MaterialIcons';
            expect(
              karsitlik(renk, zemin),
              greaterThanOrEqualTo(simge ? 3 : 4.5),
              reason: '"${yazi.text.toPlainText()}" ${temaAdlari[tema]} temasında okunmuyor',
            );
          }
          // Düğme en az 44 piksel yüksekliğinde dokunma alanı verir.
          expect(tester.getSize(find.descendant(of: kart, matching: find.byType(TextButton))).height, greaterThanOrEqualTo(44));
        });
      }
    }
  });
}
