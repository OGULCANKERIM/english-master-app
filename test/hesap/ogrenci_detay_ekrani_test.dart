import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/core/ilerleme.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/ilerleme_ozeti.dart';
import 'package:yeni_english/hesap/ogrenci_detay_ekrani.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final simdi = DateTime(2027, 1, 20, 15);

  final Ilerleme doluOzet = Ilerleme.bos
      .testBitti(puan: 6, toplam: 10, seviye: 'A2', simdi: DateTime(2027, 1, 10, 9))
      .testBitti(puan: 9, toplam: 10, seviye: 'B1', simdi: DateTime(2027, 1, 15, 9))
      .kelimeOgrenildi(DateTime(2027, 1, 15, 10))
      .kelimeOgrenildi(DateTime(2027, 1, 15, 10))
      .eslestirmeTamamlandi(DateTime(2027, 1, 16, 10))
      .okumaDegerlendirildi(60, DateTime(2027, 1, 16, 11))
      .okumaDegerlendirildi(80, DateTime(2027, 1, 17, 11))
      .konusmaTuru(yeniSohbet: true, simdi: DateTime(2027, 1, 17, 12))
      .konusmaTuru(yeniSohbet: false, simdi: DateTime(2027, 1, 17, 22));

  Kullanici ogrenci({Ilerleme? ilerleme, String ad = 'Deniz Yılmaz'}) => Kullanici.belgeden('o1', {
        'ad': ad,
        'rol': 'ogrenci',
        'seviye': 'B1',
        'hedef': 'IELTS 7',
        'egitmenId': 'e1',
        'ilerleme': ?ilerleme?.haritaya(),
      });

  Future<void> ac(
    WidgetTester tester,
    Kullanici kullanici, {
    Stream<Kullanici?>? akis,
    Size boyut = const Size(400, 1600),
    double yaziOlcegi = 1,
    List<Widget> eylemler = const [],
  }) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(yaziOlcegi)),
        child: child!,
      ),
      home: OgrenciDetayEkrani(
        ogrenci: kullanici,
        akis: akis ?? const Stream<Kullanici?>.empty(),
        saat: () => simdi,
        eylemler: eylemler,
      ),
    ));
    await tester.pump();
  }

  group('sonEtkinlikMetni', () {
    test('etkinlik yoksa "Henüz etkinlik yok"', () {
      expect(sonEtkinlikMetni(Ilerleme.bos, simdi), 'Henüz etkinlik yok');
    });

    test('göreli zaman ve modül adı', () {
      expect(sonEtkinlikMetni(doluOzet, simdi), '3 gün önce · Voice Studio');
      final bugunku = Ilerleme.bos.testBitti(puan: 1, toplam: 4, seviye: 'A1', simdi: simdi.subtract(const Duration(hours: 2)));
      expect(sonEtkinlikMetni(bugunku, simdi), '2 saat önce · Kelime testi');
    });

    test('modül bilinmiyorsa yalnızca zaman yazılır', () {
      final ozet = Ilerleme(sonZaman: DateTime(2027, 1, 19, 10).millisecondsSinceEpoch);
      expect(sonEtkinlikMetni(ozet, simdi), 'Dün');
    });
  });

  group('OgrenciDetayEkrani', () {
    testWidgets('öğrencinin adı, seviyesi, hedefi ve özeti okunur biçimde görünür', (tester) async {
      await ac(tester, ogrenci(ilerleme: doluOzet));

      expect(find.text('Deniz Yılmaz'), findsNWidgets(2), reason: 'başlık ve kimlik kartı');
      expect(find.text('Seviye: B1'), findsOneWidget);
      expect(find.text('Hedef: IELTS 7'), findsOneWidget);
      expect(find.text('3 gün önce · Voice Studio'), findsOneWidget);
      expect(find.text('Son 14 günde 4 gün çalıştı'), findsOneWidget);

      expect(find.text('Kelime testi'), findsOneWidget);
      expect(find.text('2 test çözdü'), findsOneWidget);
      expect(find.text('Son test: 9 / 10 (B1)'), findsOneWidget);
      expect(find.text('En iyi sonuç: %90'), findsOneWidget);
      expect(find.text('Word Vault'), findsOneWidget);
      expect(find.text('2 kelime öğrendi'), findsOneWidget);
      expect(find.text('Word Match'), findsOneWidget);
      expect(find.text('1 tur tamamladı'), findsOneWidget);
      expect(find.text('Reading Lounge'), findsOneWidget);
      expect(find.text('2 okuma değerlendirildi'), findsOneWidget);
      expect(find.text('Son puan: 80 · Ortalama: 70'), findsOneWidget);
      expect(find.text('Voice Studio'), findsOneWidget);
      expect(find.text('1 sohbet · 2 mesaj'), findsOneWidget);
      expect(find.textContaining('içeriği kaydedilmez'), findsOneWidget);
    });

    testWidgets('14 günlük şerit aktif günleri doğru yere koyar', (tester) async {
      await ac(tester, ogrenci(ilerleme: doluOzet));
      final serit = tester.widget<EtkinlikSeridi>(find.byType(EtkinlikSeridi)).gunler;
      expect(serit, hasLength(14));
      // 20 Ocak bugün (13. sıra); 10, 15, 16 ve 17 Ocak aktif.
      expect([for (var i = 0; i < serit.length; i++) if (serit[i]) i], [3, 8, 9, 10]);
      expect(find.text('13 gün önce'), findsOneWidget);
      expect(find.text('bugün'), findsOneWidget);
    });

    testWidgets('veri yoksa "Henüz etkinlik yok" ve güncelleme notu çıkar; modül kartları çıkmaz', (tester) async {
      await ac(tester, ogrenci());
      expect(find.text('Henüz etkinlik yok'), findsOneWidget);
      expect(find.textContaining('uygulamayı güncellemesi gerekebilir'), findsOneWidget);
      expect(find.text('Son 14 günde 0 gün çalıştı'), findsOneWidget);
      expect(find.text('Kelime testi'), findsNothing);
      expect(find.text('Voice Studio'), findsNothing);
    });

    testWidgets('yapılmamış modül "henüz" diye yazılır', (tester) async {
      final yalnizTest = Ilerleme.bos.testBitti(puan: 3, toplam: 10, seviye: 'A1', simdi: simdi);
      await ac(tester, ogrenci(ilerleme: yalnizTest));
      expect(find.text('1 test çözdü'), findsOneWidget);
      expect(find.text('Henüz kelime işaretlemedi'), findsOneWidget);
      expect(find.text('Henüz oynamadı'), findsOneWidget);
      expect(find.text('Henüz okuma yapmadı'), findsOneWidget);
      expect(find.text('Henüz konuşma yapmadı'), findsOneWidget);
    });

    testWidgets('belge değişince ekran kendiliğinden güncellenir', (tester) async {
      final akis = StreamController<Kullanici?>();
      addTearDown(akis.close);
      await ac(tester, ogrenci(), akis: akis.stream);
      expect(find.text('Henüz etkinlik yok'), findsOneWidget);

      akis.add(ogrenci(ilerleme: doluOzet));
      await tester.pump();
      await tester.pump();
      expect(find.text('Henüz etkinlik yok'), findsNothing);
      expect(find.text('2 test çözdü'), findsOneWidget);

      // Belge silinmiş gibi null gelirse listeden gelen son hâl kalır, ekran çökmez.
      akis.add(null);
      await tester.pump();
      await tester.pump();
      expect(find.text('Seviye: B1'), findsOneWidget);
    });

    testWidgets('dinleme reddedilirse son bilinen özet bir notla kalır', (tester) async {
      final akis = StreamController<Kullanici?>();
      addTearDown(akis.close);
      await ac(tester, ogrenci(ilerleme: doluOzet), akis: akis.stream);
      akis.addError(StateError('permission-denied'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Güncel bilgi alınamadı'), findsOneWidget);
      expect(find.text('2 test çözdü'), findsOneWidget);
    });

    testWidgets('verilen eylem düğmeleri özetin altında görünür', (tester) async {
      await ac(tester, ogrenci(ilerleme: doluOzet), eylemler: const [Text('Mesaj yaz')]);
      expect(find.text('Mesaj yaz'), findsOneWidget);
    });

    testWidgets('küçük ekranda ve büyük yazıda taşmaz, kaydırılır', (tester) async {
      await ac(
        tester,
        ogrenci(ilerleme: doluOzet, ad: 'Çok Uzun Adı Olan Bir Öğrenci Abdurrahmangazi'),
        boyut: const Size(320, 480),
        yaziOlcegi: 1.6,
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('içeriği kaydedilmez'), findsOneWidget);
    });
  });

  group('günlük hedef, seri ve anlama soruları', () {
    testWidgets('eğitmen öğrencinin bugünkü sayılarını ve serisini görür', (tester) async {
      final ozet = Ilerleme.bos
          .kelimeOgrenildi(DateTime(2027, 1, 19, 9))
          .testBitti(puan: 4, toplam: 10, seviye: 'A2', simdi: DateTime(2027, 1, 20, 9));
      await ac(tester, ogrenci(ilerleme: ozet));
      expect(find.text('Bugün: 4/10 kelime · 1 okuma ya da konuşma bekliyor · 2 günlük seri'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hedefi tamamlayan öğrencide satır bunu söyler', (tester) async {
      final ozet = Ilerleme.bos
          .testBitti(puan: 10, toplam: 10, seviye: 'A2', simdi: DateTime(2027, 1, 20, 9))
          .okumaDegerlendirildi(80, DateTime(2027, 1, 20, 10));
      await ac(tester, ogrenci(ilerleme: ozet));
      expect(find.text('Bugünkü hedefi tamam: 10 kelime · 1 okuma · 1 günlük seri'), findsOneWidget);
    });

    testWidgets('hiç etkinliği olmayan öğrencide hedef satırı çizilmez', (tester) async {
      await ac(tester, ogrenci());
      expect(find.textContaining('Bugün:'), findsNothing);
    });

    testWidgets('anlama soruları okuma kartında görünür; yalnızca soru yanıtlayan öğrenci "okuma yapmadı" görünmez', (tester) async {
      final ozet = Ilerleme.bos.anlamaSorulariYanitlandi(dogru: 2, toplam: 3, simdi: DateTime(2027, 1, 20, 9));
      await ac(tester, ogrenci(ilerleme: ozet));
      expect(find.text('Anlama soruları: 3 sorudan 2 doğru'), findsOneWidget);
      expect(find.text('Henüz okuma yapmadı'), findsNothing);

      await ac(tester, ogrenci(ilerleme: doluOzet));
      expect(find.text('2 okuma değerlendirildi'), findsOneWidget);
      expect(find.textContaining('Anlama soruları'), findsNothing);
    });
  });
}
