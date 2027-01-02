import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/ilerleme.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/ilerleme_ozeti.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';

import 'cizim_olcumu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final bugun = DateTime(2027, 1, 20, 15);

  // Girişsiz (misafir) servis: belgeye hiç dokunmaz.
  IlerlemeServisi servisKur() => IlerlemeServisi(
        uidOku: () => null,
        belgeOku: () async => fail('girişsizken belge okunmamalı'),
        belgeYaz: (_) async => fail('girişsizken belge yazılmamalı'),
        saat: () => bugun,
        arkaPlaniIzle: false,
      );

  Future<void> goster(
    WidgetTester tester,
    IlerlemeServisi servis, {
    int tema = 0,
    double genislik = 360,
    double yaziOlcegi = 1,
    VoidCallback? onTap,
  }) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.themes[tema],
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(yaziOlcegi)),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: genislik,
              child: IlerlemeOzeti(servis: servis, saat: () => bugun, onTap: onTap),
            ),
          ),
        ),
      ),
    ));
    // Telefondaki kayıt yüklenir, sonra kart yeniden çizilir.
    await tester.runAsync(servis.bosalt);
    await tester.pump();
  }

  /// Olayları gerçek zaman uyumsuz ortamda kaydeder (SharedPreferences sahte saatle ilerlemez).
  Future<void> kaydet(WidgetTester tester, IlerlemeServisi servis, void Function() olaylar) async {
    await tester.runAsync(() async {
      olaylar();
      await servis.bosalt();
    });
    await tester.pump();
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ilerlemeSatiri', () {
    test('hiç etkinlik yoksa boştur', () {
      expect(ilerlemeSatiri(Ilerleme.bos), '');
    });

    test('yalnızca yapılanları sayar', () {
      expect(ilerlemeSatiri(const Ilerleme(kelimeSayisi: 42)), '42 kelime');
      expect(
        ilerlemeSatiri(const Ilerleme(
          kelimeSayisi: 42,
          testSayisi: 3,
          testSonPuan: 8,
          testSonToplam: 10,
          okumaSayisi: 3,
          konusmaSohbet: 2,
          konusmaMesaj: 11,
          eslestirmeSayisi: 5,
        )),
        '42 kelime · Test 8/10 · 3 okuma · 2 sohbet · 5 eşleştirme',
      );
    });

    test('sohbet sayısı yoksa konuşma mesajı sayısını yazar', () {
      expect(ilerlemeSatiri(const Ilerleme(konusmaMesaj: 4)), '4 konuşma mesajı');
    });
  });

  group('gunlukHedefSatiri', () {
    final sabah = DateTime(2027, 1, 20, 9);

    test('hedef sürerken eksik kalanı, tamamken kutlamayı yazar', () {
      var ozet = Ilerleme.bos.kelimeOgrenildi(sabah);
      expect(gunlukHedefSatiri(ozet, bugun), 'Bugün: 1/10 kelime · 1 okuma ya da konuşma bekliyor · 1 günlük seri');

      ozet = ozet.konusmaTuru(yeniSohbet: true, simdi: sabah).konusmaTuru(yeniSohbet: false, simdi: sabah);
      expect(gunlukHedefSatiri(ozet, bugun), 'Bugün: 1/10 kelime · 2 konuşma turu · 1 günlük seri');

      ozet = ozet.testBitti(puan: 9, toplam: 10, seviye: 'A1', simdi: sabah).okumaDegerlendirildi(70, sabah);
      expect(gunlukHedefSatiri(ozet, bugun), 'Bugünkü hedef tamam! 10 kelime · 1 okuma · 2 konuşma turu · 1 günlük seri');
      expect(gunlukHedefSatiri(ozet, bugun, ikinciKisi: false), startsWith('Bugünkü hedefi tamam: 10 kelime'));
    });

    test('bugün çalışılmadıysa sayılar sıfırdır; seri bozulduysa yazılmaz', () {
      final dun = Ilerleme.bos.kelimeOgrenildi(DateTime(2027, 1, 19, 9));
      expect(gunlukHedefSatiri(dun, bugun), 'Bugün: 0/10 kelime · 1 okuma ya da konuşma bekliyor · 1 günlük seri');
      final eski = Ilerleme.bos.kelimeOgrenildi(DateTime(2027, 1, 15, 9));
      expect(gunlukHedefSatiri(eski, bugun), 'Bugün: 0/10 kelime · 1 okuma ya da konuşma bekliyor');
      expect(seriMetni(0), '');
      expect(seriMetni(4), '4 günlük seri');
    });
  });

  test('aktifGunMetni öğrenciye "çalıştın", eğitmene "çalıştı" der', () {
    expect(aktifGunMetni(5), 'Son 14 günde 5 gün çalıştın');
    expect(aktifGunMetni(0, ikinciKisi: false), 'Son 14 günde 0 gün çalıştı');
  });

  group('IlerlemeOzeti', () {
    testWidgets('kayıt yokken boş durumu gösterir', (tester) async {
      await goster(tester, servisKur());
      expect(find.text('İlerlemen'), findsOneWidget);
      expect(find.textContaining('Henüz etkinlik yok'), findsOneWidget);
      expect(find.byType(EtkinlikSeridi), findsOneWidget);
      expect(tester.widget<EtkinlikSeridi>(find.byType(EtkinlikSeridi)).gunler, everyElement(isFalse));
    });

    testWidgets('girişsizken telefondaki kayıtla çalışır', (tester) async {
      SharedPreferences.setMockInitialValues({
        'ilerleme_ozet_misafir':
            '{"kelimeSayisi":12,"testSayisi":1,"testSonPuan":7,"testSonToplam":10,"sonZaman":1,"gunler":["2027-01-19","2027-01-20","2027-01-02"]}',
      });
      await goster(tester, servisKur());
      expect(find.text('Son 14 günde 2 gün çalıştın'), findsOneWidget);
      expect(find.text('12 kelime · Test 7/10'), findsOneWidget);
      final serit = tester.widget<EtkinlikSeridi>(find.byType(EtkinlikSeridi)).gunler;
      expect(serit, hasLength(14));
      expect(serit.last, isTrue);
      expect(serit[12], isTrue);
      expect(serit.where((aktif) => aktif).length, 2, reason: '2 Ocak şeridin dışında');
    });

    testWidgets('yeni etkinlik kaydedilince kendiliğinden yenilenir', (tester) async {
      final servis = servisKur();
      await goster(tester, servis);
      expect(find.textContaining('Henüz etkinlik yok'), findsOneWidget);

      await kaydet(tester, servis, () {
        servis.eslestirmeTamamlandi();
        servis.okumaDegerlendirildi(80);
      });
      expect(find.textContaining('Henüz etkinlik yok'), findsNothing);
      expect(find.text('Son 14 günde 1 gün çalıştın'), findsOneWidget);
      expect(find.text('1 okuma · 1 eşleştirme'), findsOneWidget);
    });

    group('oturum değişimi', () {
      const aKaydi = '{"kelimeSayisi":12,"sonZaman":1,"gunler":["2027-01-20"]}';
      const bKaydi = '{"okumaSayisi":3,"sonZaman":1,"gunler":["2027-01-19","2027-01-20"]}';

      /// Kart ekranda dururken (yeniden kurulmadan) oturum [oturum] akışıyla değişir.
      Future<void> kur(WidgetTester tester, IlerlemeServisi servis, Stream<String?> oturum) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: IlerlemeOzeti(servis: servis, saat: () => bugun, oturum: oturum)),
        ));
        await tester.runAsync(servis.bosalt);
        await tester.pump();
      }

      Future<void> oturumDegisti(WidgetTester tester, IlerlemeServisi servis, void Function() degisim) async {
        degisim();
        // Akışın olayı dinleyiciye ulaşır; sonra servis telefondaki kaydı gerçek zamanda yükler.
        await tester.pump();
        await tester.runAsync(servis.bosalt);
        await tester.pump();
      }

      testWidgets('çıkış yapınca misafir özeti, başka hesap girince o hesabın özeti gösterilir', (tester) async {
        SharedPreferences.setMockInitialValues({
          'ilerleme_ozet_a': aKaydi,
          'ilerleme_ozet_b': bKaydi,
          'ilerleme_hesap_kullanildi': true,
        });
        String? uid = 'a';
        final oturum = StreamController<String?>();
        addTearDown(() => unawaited(oturum.close()));
        // Belge okunamıyor: özet yalnızca telefondaki kayıttan gelir.
        final servis = IlerlemeServisi(
          uidOku: () => uid,
          belgeOku: () async => null,
          belgeYaz: (_) async => fail('belgeye yazılmamalı'),
          saat: () => bugun,
          arkaPlaniIzle: false,
        );
        addTearDown(servis.kapat);

        await kur(tester, servis, oturum.stream);
        expect(find.text('12 kelime'), findsOneWidget);

        await oturumDegisti(tester, servis, () {
          uid = null;
          oturum.add(null);
        });
        expect(find.text('12 kelime'), findsNothing, reason: 'çıkıştan sonra A hesabının sayıları kalmamalı');
        expect(find.text('İlerlemen'), findsOneWidget);
        expect(find.textContaining('Henüz etkinlik yok'), findsOneWidget);

        await oturumDegisti(tester, servis, () {
          uid = 'b';
          oturum.add('b');
        });
        expect(find.text('3 okuma'), findsOneWidget);
        expect(find.text('Son 14 günde 2 gün çalıştın'), findsOneWidget);
      });

      testWidgets('giriş yapınca belgeyle eşitleme başlar (yeni telefonda özet geri gelir)', (tester) async {
        String? uid;
        var okuma = 0;
        final oturum = StreamController<String?>();
        addTearDown(() => unawaited(oturum.close()));
        final servis = IlerlemeServisi(
          uidOku: () => uid,
          belgeOku: () async {
            okuma++;
            return (rol: 'ogrenci', ilerleme: const Ilerleme(eslestirmeSayisi: 4, sonZaman: 1), alanVar: true);
          },
          belgeYaz: (_) async => fail('belgedekiyle aynı özet yeniden yazılmamalı'),
          saat: () => bugun,
          arkaPlaniIzle: false,
        );
        addTearDown(servis.kapat);

        await kur(tester, servis, oturum.stream);
        expect(find.textContaining('Henüz etkinlik yok'), findsOneWidget);
        expect(okuma, 0);

        await oturumDegisti(tester, servis, () {
          uid = 'o1';
          oturum.add('o1');
        });
        // Eşitlemeyi kartın kendi yukle çağrısı başlatır; belge okunur, birleşik özet telefona yazılır.
        for (var i = 0; i < 3; i++) {
          await tester.pump();
          await tester.runAsync(servis.bosalt);
        }
        await tester.pump();
        expect(okuma, 1);
        expect(find.text('4 eşleştirme'), findsOneWidget);
      });

      testWidgets('kart kaldırılınca oturum dinleyicisi kapanır; akış hata verirse kart bozulmaz', (tester) async {
        final oturum = StreamController<String?>();
        addTearDown(() => unawaited(oturum.close()));
        final servis = servisKur();
        await kur(tester, servis, oturum.stream);
        expect(oturum.hasListener, isTrue);

        oturum.addError(StateError('Firebase yok'));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(IlerlemeOzeti), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        expect(oturum.hasListener, isFalse);
      });
    });

    testWidgets('dokunma verilmişse karta basınca çalışır', (tester) async {
      var dokunma = 0;
      await goster(tester, servisKur(), onTap: () => dokunma++);
      await tester.tap(find.byType(IlerlemeOzeti));
      expect(dokunma, 1);
    });

    testWidgets('dar ekranda ve büyük yazıda taşmaz', (tester) async {
      SharedPreferences.setMockInitialValues({
        'ilerleme_ozet_misafir': '{"kelimeSayisi":1234,"testSayisi":99,"testSonPuan":10,"testSonToplam":10,'
            '"okumaSayisi":321,"konusmaSohbet":456,"konusmaMesaj":7890,"eslestirmeSayisi":987,"sonZaman":1,'
            '"gunler":["2027-01-20"]}',
      });
      for (final (genislik, olcek) in [(240.0, 1.0), (280.0, 2.0), (360.0, 1.3)]) {
        await goster(tester, servisKur(), genislik: genislik, yaziOlcegi: olcek);
        expect(tester.takeException(), isNull, reason: 'genişlik $genislik, yazı ölçeği $olcek');
        expect(tester.getSize(find.byType(IlerlemeOzeti)).width, genislik);
      }
    });

    testWidgets('günlük hedef satırı bugünün sayılarını ve seriyi gösterir; hedef tamamlanınca kutlar', (tester) async {
      final servis = servisKur();
      await goster(tester, servis);
      expect(find.byKey(const ValueKey('gunluk-hedef')), findsNothing, reason: 'hiç etkinlik yokken satır çizilmez');

      await kaydet(tester, servis, () => servis.testBitti(puan: 6, toplam: 10, seviye: 'A2'));
      expect(find.text('Bugün: 6/10 kelime · 1 okuma ya da konuşma bekliyor · 1 günlük seri'), findsOneWidget);
      expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
      expect(find.byIcon(Icons.celebration_rounded), findsNothing);

      await kaydet(tester, servis, () {
        servis.testBitti(puan: 5, toplam: 10, seviye: 'A2');
        servis.okumaDegerlendirildi(80);
      });
      expect(find.text('Bugünkü hedef tamam! 11 kelime · 1 okuma · 1 günlük seri'), findsOneWidget);
      expect(find.byIcon(Icons.celebration_rounded), findsOneWidget);
      expect(find.byIcon(Icons.flag_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dün tamamlanan hedef bugün sıfırdan başlar; seri sürer', (tester) async {
      SharedPreferences.setMockInitialValues({
        'ilerleme_ozet_misafir': '{"kelimeSayisi":30,"sonZaman":1,"gunler":["2027-01-18","2027-01-19"],'
            '"gunKelime":14,"gunOkuma":2,"gunKonusma":3,"seri":2}',
      });
      await goster(tester, servisKur());
      expect(find.text('Bugün: 0/10 kelime · 1 okuma ya da konuşma bekliyor · 2 günlük seri'), findsOneWidget);
      expect(find.byIcon(Icons.celebration_rounded), findsNothing);
    });

    for (var tema = 0; tema < temaAdlari.length; tema++) {
      testWidgets('${temaAdlari[tema]} temasında yazı ve şerit okunur', (tester) async {
        final servis = servisKur();
        await goster(tester, servis, tema: tema);
        await kaydet(tester, servis, servis.eslestirmeTamamlandi);

        final theme = AppThemes.themes[tema];
        final Color zemin = theme.cardColor;
        expect(zemin.a, 1.0);
        final yazilar = tester.widgetList<Text>(
          find.descendant(of: find.byType(IlerlemeOzeti), matching: find.byType(Text)),
        );
        // Başlık, döküm ve günlük hedef satırı.
        expect(yazilar, hasLength(3));
        for (final yazi in yazilar) {
          final Color renk = yazi.style!.color!;
          expect(renk.a, 1.0, reason: 'yarı saydam yazı zeminle karışıp soluklaşır');
          expect(karsitlik(renk, zemin), greaterThanOrEqualTo(4.5), reason: '"${yazi.data}" yazısı');
        }
        // Günlük hedef satırının zemini vurgu rengiyle hafifçe boyanır (hedef tamamken daha koyu);
        // yazı iki durumda da okunur kalmalı.
        final Color hedefYazisi = yazilar.last.style!.color!;
        for (final double opaklik in [0.07, 0.16]) {
          final Color hedefZemini = Color.alphaBlend(theme.primaryColor.withValues(alpha: opaklik), zemin);
          expect(karsitlik(hedefYazisi, hedefZemini), greaterThanOrEqualTo(4.5), reason: 'hedef satırı, opaklık $opaklik');
        }
        // Şerit ve ikon yazı değildir; WCAG grafik ögeler için 3:1 ister.
        final serit = tester.widget<EtkinlikSeridi>(find.byType(EtkinlikSeridi));
        expect(karsitlik(serit.aktifRenk, zemin), greaterThanOrEqualTo(3.0));
        final Color pasif = Color.alphaBlend(serit.pasifRenk, zemin);
        expect(karsitlik(serit.aktifRenk, pasif), greaterThanOrEqualTo(2.0), reason: 'aktif ve boş gün ayırt edilmeli');
      });
    }
  });
}
