import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/core/ilerleme.dart';
import 'package:yeni_english/hesap/egitmen/ogrenci_listesi.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/ogrenci_detay_ekrani.dart';
import 'package:yeni_english/hesap/sohbet_ekrani.dart';
import 'package:yeni_english/hesap/toplu_mesaj.dart';

import '../sohbet/sahte_sohbet_kaynagi.dart';

Kullanici ogrenci(
  String uid,
  String ad, {
  String seviye = 'A2',
  Ilerleme ilerleme = Ilerleme.bos,
}) => Kullanici(
  uid: uid,
  ad: ad,
  rol: rolOgrenci,
  seviye: seviye,
  hedef: '',
  egitmenId: 'e1',
  tanitim: '',
  uzmanliklar: const [],
  diller: '',
  musaitGunler: const [],
  ilerleme: ilerleme,
);

Sohbet sohbet(
  String ogrenciId, {
  String egitmenId = 'e1',
  String sonMesaj = 'Merhaba',
  String? sonGonderen,
  DateTime? sonZaman,
  int okunmamis = 0,
}) => Sohbet(
  ogrenciId: ogrenciId,
  egitmenId: egitmenId,
  sonMesaj: sonMesaj,
  okunmamisOgrenci: 0,
  okunmamisEgitmen: okunmamis,
  sonGonderen: sonGonderen ?? ogrenciId,
  sonZaman: sonZaman,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final simdi = DateTime(2027, 1, 20, 12);
  Ilerleme calisti(Duration once) => Ilerleme.bos.testBitti(
    puan: 8,
    toplam: 10,
    seviye: 'B1',
    simdi: simdi.subtract(once),
  );

  group('turkceKarsilastir', () {
    List<String> sirala(List<String> adlar) =>
        [...adlar]..sort(turkceKarsilastir);

    test('Türkçe harfler alfabedeki yerinde sıralanır', () {
      expect(
        sirala([
          'Zeynep',
          'Şule',
          'Selin',
          'Ümit',
          'Ufuk',
          'Özge',
          'Okan',
          'İpek',
          'Işıl',
          'Hakan',
          'Gül',
          'Ğ',
          'Çağla',
          'Cem',
          'Ayşe',
        ]),
        [
          'Ayşe',
          'Cem',
          'Çağla',
          'Gül',
          'Ğ',
          'Hakan',
          'Işıl',
          'İpek',
          'Okan',
          'Özge',
          'Selin',
          'Şule',
          'Ufuk',
          'Ümit',
          'Zeynep',
        ],
      );
    });

    test('ç, ğ, ö, ş, ü bir sonraki Latin harfinden önce gelir', () {
      expect(turkceKarsilastir('Çağla', 'Deniz'), isNegative);
      expect(turkceKarsilastir('Ğ', 'Hakan'), isNegative);
      expect(turkceKarsilastir('Özge', 'Pelin'), isNegative);
      expect(turkceKarsilastir('Şule', 'Tuna'), isNegative);
      expect(turkceKarsilastir('Ümit', 'Veli'), isNegative);
    });

    test('I ile ı, İ ile i aynı harftir; ı, i\'den önce gelir', () {
      expect(turkceKarsilastir('ILGIN', 'ılgın'), isNot(0));
      expect(sirala(['ılgaz', 'ILGIN', 'ılık']), ['ılgaz', 'ILGIN', 'ılık']);
      expect(sirala(['ipek', 'İREM', 'ismail']), ['ipek', 'İREM', 'ismail']);
      expect(turkceKarsilastir('Irmak', 'İbrahim'), isNegative);
      expect(turkceKarsilastir('ırmak', 'ibrahim'), isNegative);
      // Saf kod sırasında "I" (73) "h"den (104) önce gelirdi.
      expect(turkceKarsilastir('Işık', 'hakan'), isPositive);
    });

    test('büyük-küçük harf sırayı değiştirmez', () {
      expect(sirala(['zeynep', 'Ayşe', 'çağla', 'Burak']), [
        'Ayşe',
        'Burak',
        'çağla',
        'zeynep',
      ]);
    });

    test('kısa ad uzun adın önündedir, boş ad en sondadır', () {
      expect(turkceKarsilastir('Ali', 'Alican'), isNegative);
      expect(sirala(['', 'Zeynep', '  ', 'Ali']).take(2), ['Ali', 'Zeynep']);
      expect(turkceKarsilastir('', ''), 0);
    });

    test('şapkalı harf şapkasızın yerinde, emoji ve rakam bozmadan', () {
      expect(turkceKarsilastir('Kâmil', 'Kaya'), isNegative);
      expect(sirala(['🌸Ayşe', 'Ali', '2. Ali']), ['2. Ali', 'Ali', '🌸Ayşe']);
    });
  });

  group('ogrenciSatirlari', () {
    test('okunmamışı olan önce, sonra yeni hareket, sonra ad', () {
      final satirlar = ogrenciSatirlari(
        [
          ogrenci('o1', 'Zeynep'),
          ogrenci('o2', 'Çağla'),
          ogrenci('o3', 'Cem'),
          ogrenci('o4', 'Burak', ilerleme: calisti(const Duration(hours: 1))),
          ogrenci('o5', 'Ali'),
          ogrenci('o6', 'Veli'),
          ogrenci('o7', 'Deniz'),
        ],
        [
          sohbet('o1', okunmamis: 2, sonZaman: DateTime(2027, 1, 10)),
          sohbet('o6', okunmamis: 1, sonZaman: DateTime(2027, 1, 19)),
          sohbet('o5', sonZaman: DateTime(2027, 1, 18)),
        ],
        egitmenId: 'e1',
      );
      expect(
        [for (final satir in satirlar) satir.ogrenci.ad],
        // Saf kod sırası "Deniz"i "Çağla"nın önüne koyardı.
        ['Veli', 'Zeynep', 'Burak', 'Ali', 'Cem', 'Çağla', 'Deniz'],
      );
      expect(satirlar.first.okunmamis, 1);
    });

    test('son çalışma son mesajdan yeniyse sıralamada o sayılır', () {
      final satirlar = ogrenciSatirlari(
        [
          ogrenci('o1', 'Ali', ilerleme: calisti(const Duration(minutes: 5))),
          ogrenci('o2', 'Veli'),
        ],
        [
          sohbet('o1', sonZaman: simdi.subtract(const Duration(days: 9))),
          sohbet('o2', sonZaman: simdi.subtract(const Duration(hours: 2))),
        ],
        egitmenId: 'e1',
      );
      expect([for (final satir in satirlar) satir.ogrenci.ad], ['Ali', 'Veli']);
    });

    test('başka eğitmenin ve listede olmayan öğrencinin sohbeti eşleşmez', () {
      final satirlar = ogrenciSatirlari(
        [ogrenci('o1', 'Ali')],
        [
          sohbet('o1', egitmenId: 'e2', okunmamis: 4),
          sohbet('o9', okunmamis: 3),
        ],
        egitmenId: 'e1',
      );
      expect(satirlar, hasLength(1));
      expect(satirlar.single.sohbet, isNull);
      expect(satirlar.single.okunmamis, 0);
    });

    test('aynı adlı iki öğrencinin sırası uid ile sabittir', () {
      final bir = ogrenciSatirlari(
        [ogrenci('o2', 'Ali'), ogrenci('o1', 'Ali')],
        const [],
        egitmenId: 'e1',
      );
      expect([for (final satir in bir) satir.ogrenci.uid], ['o1', 'o2']);
    });
  });

  group('kart metinleri', () {
    test('son mesaj tek satıra iner, eğitmenin mesajı "Sen: " ile başlar', () {
      expect(sonMesajSatiri(null, egitmenId: 'e1'), 'Henüz mesaj yok');
      expect(
        sonMesajSatiri(sohbet('o1', sonMesaj: ''), egitmenId: 'e1'),
        'Henüz mesaj yok',
      );
      expect(
        sonMesajSatiri(
          sohbet('o1', sonMesaj: 'Ödevi\n\nbitirdim  hocam'),
          egitmenId: 'e1',
        ),
        'Ödevi bitirdim hocam',
      );
      expect(
        sonMesajSatiri(
          sohbet('o1', sonMesaj: 'Yarın görüşelim', sonGonderen: 'e1'),
          egitmenId: 'e1',
        ),
        'Sen: Yarın görüşelim',
      );
    });

    test('son çalışma satırı', () {
      expect(
        sonCalismaSatiri(Ilerleme.bos, simdi),
        'Son çalışma: Henüz etkinlik yok',
      );
      expect(
        sonCalismaSatiri(calisti(const Duration(hours: 2)), simdi),
        'Son çalışma: 2 saat önce · Kelime testi',
      );
    });
  });

  group('OgrenciListesiBolumu', () {
    late StreamController<List<Kullanici>> ogrenciler;
    late StreamController<List<Sohbet>> sohbetler;
    late int sohbetDinleme;

    setUp(() {
      ogrenciler = StreamController<List<Kullanici>>();
      sohbetler = StreamController<List<Sohbet>>();
      sohbetDinleme = 0;
      TopluMesaj.sifirla();
    });

    // Hiç dinlenmemiş akışın close() Future'ı tamamlanmaz; beklenmez.
    tearDown(() {
      unawaited(ogrenciler.close());
      unawaited(sohbetler.close());
    });

    Future<void> ac(
      WidgetTester tester, {
      Size boyut = const Size(400, 1600),
      double yaziOlcegi = 1,
      SohbetEkraniKurucu? sohbetEkrani,
    }) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(yaziOlcegi)),
            child: child!,
          ),
          home: Scaffold(
            backgroundColor: const Color(0xFF0f0c29),
            body: SingleChildScrollView(
              child: OgrenciListesiBolumu(
                egitmenId: 'e1',
                ogrenciAkisi: () => ogrenciler.stream,
                sohbetAkisi: () {
                  sohbetDinleme++;
                  return sohbetler.stream;
                },
                saat: () => simdi,
                sohbetEkrani: sohbetEkrani,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> yayinla(
      WidgetTester tester,
      List<Kullanici> liste, [
      List<Sohbet>? sohbetListesi,
    ]) async {
      ogrenciler.add(liste);
      await tester.pump();
      if (sohbetListesi != null) {
        sohbetler.add(sohbetListesi);
        await tester.pump();
      }
    }

    List<String> adSirasi(WidgetTester tester) => [
      for (final kart in tester.widgetList<OgrenciKarti>(
        find.byType(OgrenciKarti),
      ))
        kart.satir.ogrenci.ad,
    ];

    TextButton herkeseDugmesi(WidgetTester tester) => tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Herkese mesaj'),
        matching: find.byWidgetPredicate((w) => w is TextButton),
      ),
    );

    testWidgets('öğrenci yokken açıklama görünür, düğme pasiftir', (
      tester,
    ) async {
      await ac(tester);
      expect(find.text('Öğrencilerim'), findsOneWidget);
      expect(herkeseDugmesi(tester).onPressed, isNull);

      await yayinla(tester, const []);
      expect(find.text('Öğrencilerim (0)'), findsOneWidget);
      expect(find.text(ogrenciYokAciklamasi), findsOneWidget);
      expect(ogrenciYokAciklamasi, contains('Profilim'));
      expect(ogrenciYokAciklamasi, contains('seni eğitmen olarak seçsin'));
      expect(herkeseDugmesi(tester).onPressed, isNull);
      expect(find.byType(OgrenciKarti), findsNothing);
      // Öğrenci yokken sohbet sorgusu hiç açılmaz.
      expect(sohbetDinleme, 0);
    });

    testWidgets('kart ad, seviye, son mesaj, zaman, rozet ve son çalışmayı '
        'gösterir; okunmamışı olan üstte', (tester) async {
      await ac(tester);
      await yayinla(
        tester,
        [
          ogrenci('o1', 'Ali', seviye: 'A1'),
          ogrenci(
            'o2',
            '🌸Çağla',
            seviye: 'B1',
            ilerleme: calisti(const Duration(days: 3)),
          ),
        ],
        [
          sohbet(
            'o2',
            sonMesaj: 'Ödevi bitirdim',
            okunmamis: 3,
            sonZaman: simdi.subtract(const Duration(hours: 2)),
          ),
        ],
      );

      expect(find.text('Öğrencilerim (2)'), findsOneWidget);
      expect(adSirasi(tester), ['🌸Çağla', 'Ali']);
      // Emoji bölünmeden avatar harfi olur.
      expect(find.text('🌸'), findsOneWidget);
      expect(find.text('Seviye: B1'), findsOneWidget);
      expect(find.text('Ödevi bitirdim'), findsOneWidget);
      expect(find.text('Son mesaj: 2 saat önce'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(
        find.text('Son çalışma: 3 gün önce · Kelime testi'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('🌸Çağla ile mesajlaş, 3 okunmamış mesaj'),
        findsOneWidget,
      );

      expect(find.text('Seviye: A1'), findsOneWidget);
      expect(find.text('Henüz mesaj yok'), findsOneWidget);
      expect(find.text('Son çalışma: Henüz etkinlik yok'), findsOneWidget);
      expect(find.byTooltip('Ali ile mesajlaş'), findsOneWidget);
      expect(sohbetDinleme, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('yeni mesaj gelince kart üste çıkar; sohbet sorgusu bir kez '
        'açılır', (tester) async {
      await ac(tester);
      final liste = [ogrenci('o1', 'Ali'), ogrenci('o2', 'Veli')];
      await yayinla(tester, liste, const []);
      expect(adSirasi(tester), ['Ali', 'Veli']);

      sohbetler.add([sohbet('o2', okunmamis: 1, sonZaman: simdi)]);
      await tester.pump();
      expect(adSirasi(tester), ['Veli', 'Ali']);

      await yayinla(tester, liste);
      expect(sohbetDinleme, 1);
    });

    testWidgets('sohbetler okunamazsa liste yine görünür', (tester) async {
      await ac(tester);
      await yayinla(tester, [ogrenci('o1', 'Ali')]);
      sohbetler.addError(StateError('izin yok'));
      await tester.pump();
      expect(adSirasi(tester), ['Ali']);
      expect(find.text('Henüz mesaj yok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('öğrenciler okunamazsa hata ve "Tekrar dene" görünür', (
      tester,
    ) async {
      await ac(tester);
      ogrenciler.addError(StateError('bağlantı yok'));
      await tester.pump();
      expect(find.text('Tekrar dene'), findsOneWidget);
      expect(find.byType(OgrenciKarti), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('karta dokununca öğrenci detayı, oradaki "Mesaj yaz" ile '
        'seviyeli sohbet açılır', (tester) async {
      final kaynak = SahteSohbetKaynagi(ben: 'e1');
      addTearDown(kaynak.kapat);
      Kullanici? acilan;
      await ac(
        tester,
        sohbetEkrani: (kisi) {
          acilan = kisi;
          return SohbetEkrani(
            ogrenciId: kisi.uid,
            egitmenId: 'e1',
            karsiAd: kisi.gorunenAd,
            karsiSeviye: kisi.seviye,
            kaynak: kaynak,
          );
        },
      );
      await yayinla(tester, [ogrenci('o1', 'Ali', seviye: 'B2')], const []);

      await tester.tap(find.text('Ali'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(OgrenciDetayEkrani), findsOneWidget);
      expect(find.text('Mesaj yaz'), findsOneWidget);

      await tester.tap(find.text('Mesaj yaz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SohbetEkrani), findsOneWidget);
      expect(acilan?.uid, 'o1');
      expect(
        tester.widget<SohbetEkrani>(find.byType(SohbetEkrani)).karsiSeviye,
        'B2',
      );
    });

    testWidgets('karttaki mesaj düğmesi sohbeti doğrudan açar', (tester) async {
      final kaynak = SahteSohbetKaynagi(ben: 'e1');
      addTearDown(kaynak.kapat);
      await ac(
        tester,
        sohbetEkrani: (kisi) => SohbetEkrani(
          ogrenciId: kisi.uid,
          egitmenId: 'e1',
          karsiAd: kisi.gorunenAd,
          karsiSeviye: kisi.seviye,
          kaynak: kaynak,
        ),
      );
      await yayinla(tester, [ogrenci('o1', 'Ali')], const []);

      await tester.tap(find.byTooltip('Ali ile mesajlaş'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SohbetEkrani), findsOneWidget);
      expect(find.byType(OgrenciDetayEkrani), findsNothing);
    });

    testWidgets(
      'varsayılan sohbet ekranı öğrencinin adını ve seviyesini alır',
      (tester) async {
        await ac(tester);
        await yayinla(tester, [ogrenci('o1', 'Ali', seviye: 'C1')], const []);
        await tester.tap(find.byTooltip('Ali ile mesajlaş'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final ekran = tester.widget<SohbetEkrani>(find.byType(SohbetEkrani));
        expect(ekran.ogrenciId, 'o1');
        expect(ekran.egitmenId, 'e1');
        expect(ekran.karsiAd, 'Ali');
        expect(ekran.karsiSeviye, 'C1');
        expect(ekran.kaynak, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('"Herkese mesaj" toplu mesaj sayfasını bütün öğrencilerle '
        'açar', (tester) async {
      await ac(tester);
      await yayinla(tester, [
        ogrenci('o1', 'Ali'),
        ogrenci('o2', 'Veli'),
      ], const []);
      expect(herkeseDugmesi(tester).onPressed, isNotNull);

      await tester.tap(find.text('Herkese mesaj'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final sayfa = tester.widget<TopluMesajSayfasi>(
        find.byType(TopluMesajSayfasi),
      );
      expect(sayfa.egitmenId, 'e1');
      expect([for (final kisi in sayfa.ogrenciler) kisi.uid], ['o1', 'o2']);
    });

    testWidgets('dar ekranda ve büyük yazıda taşmaz', (tester) async {
      await ac(tester, boyut: const Size(320, 2400), yaziOlcegi: 2);
      await yayinla(
        tester,
        [
          ogrenci(
            'o1',
            'Abdurrahman Gazi Çelikkanatoğulları',
            ilerleme: calisti(const Duration(days: 3)),
          ),
        ],
        [
          sohbet(
            'o1',
            sonMesaj: 'Hocam bu hafta ödevi yetiştiremeyeceğim galiba',
            okunmamis: 120,
            sonZaman: simdi.subtract(const Duration(days: 12)),
          ),
        ],
      );
      expect(find.text('99+'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ekrandan çıkınca iki dinleme de bırakılır', (tester) async {
      await ac(tester);
      await yayinla(tester, [ogrenci('o1', 'Ali')], const []);
      expect(ogrenciler.hasListener, isTrue);
      expect(sohbetler.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(ogrenciler.hasListener, isFalse);
      expect(sohbetler.hasListener, isFalse);
    });
  });
}
