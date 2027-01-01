import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/toplu_mesaj.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  Kullanici ogrenci(String uid, String ad) => Kullanici.belgeden(uid, {'ad': ad, 'egitmenId': 'e1'});
  final ali = ogrenci('o1', 'Ali');
  final bora = ogrenci('o2', 'Bora');
  final cem = ogrenci('o3', 'Cem');

  /// Gönderilen her mesajı "ogrenci|egitmen|metin" olarak kaydeder; [hata] içindeki
  /// öğrencilerde hata atar, [asili] içindekilerde hiç bitmez.
  late List<String> giden;
  MesajGonderici gonderici({Set<String> hata = const {}, Set<String> asili = const {}}) {
    return ({required ogrenciId, required egitmenId, required metin}) {
      giden.add('$ogrenciId|$egitmenId|$metin');
      if (hata.contains(ogrenciId)) {
        return Future<void>.error(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
      }
      if (asili.contains(ogrenciId)) return Completer<void>().future;
      return Future<void>.value();
    };
  }

  setUp(() {
    giden = [];
    TopluMesaj.sifirla();
  });

  List<String> adlar(List<Kullanici> liste) => [for (final k in liste) k.ad];

  group('TopluMesaj.gonder', () {
    test('her öğrenciye kendi sohbetinde ayrı mesaj gönderir', () async {
      final sonuc = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, bora, cem],
        metin: '  Yarın ders 19.00\'da  ',
        gonderici: gonderici(),
      );

      expect(giden, unorderedEquals(["o1|e1|Yarın ders 19.00'da", "o2|e1|Yarın ders 19.00'da", "o3|e1|Yarın ders 19.00'da"]));
      expect(adlar(sonuc.gonderilen), ['Ali', 'Bora', 'Cem']);
      expect(sonuc.hepsiGitti, isTrue);
      expect(sonuc.ozet, 'Mesaj 3 öğrencinin hepsine gönderildi.');
    });

    test('kısmi başarıyı raporlar: bir öğrencideki hata ötekileri durdurmaz', () async {
      final sonuc = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, bora, cem],
        metin: 'Duyuru',
        gonderici: gonderici(hata: {'o2'}),
      );

      expect(giden, hasLength(3));
      expect(adlar(sonuc.gonderilen), ['Ali', 'Cem']);
      expect(adlar(sonuc.gonderilemeyen), ['Bora']);
      expect(sonuc.hepsiGitti, isFalse);
      expect(sonuc.ozet, '3 öğrenciden 2 öğrenciye gönderildi.\nGönderilemeyenler: Bora.');
    });

    test('süresi dolan gönderim "sırada" sayılır, gönderilemeyen sayılmaz', () async {
      final sonuc = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, bora],
        metin: 'Duyuru',
        gonderici: gonderici(asili: {'o1'}),
        sure: const Duration(milliseconds: 20),
      );

      expect(adlar(sonuc.sirada), ['Ali']);
      expect(adlar(sonuc.gonderilen), ['Bora']);
      expect(sonuc.gonderilemeyen, isEmpty);
      expect(sonuc.hepsiGitti, isFalse);
      expect(
        sonuc.ozet,
        '2 öğrenciden 1 öğrenciye gönderildi.\n'
        'Sırada bekleyenler (bağlantı gelince kendiliğinden gider, yeniden gönderme): Ali.',
      );
    });

    test('boş ve çok uzun metni hiç göndermeden reddeder', () async {
      await expectLater(
        TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [ali], metin: ' \n ', gonderici: gonderici()),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj boş olamaz.')),
      );
      await expectLater(
        TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [ali], metin: 'a' * 1001, gonderici: gonderici()),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj en fazla 1000 karakter olabilir.')),
      );
      expect(giden, isEmpty);
    });

    test('öğrenci yoksa reddeder; yinelenen öğrenciye ve eğitmenin kendisine göndermez', () async {
      await expectLater(
        TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: const [], metin: 'Duyuru', gonderici: gonderici()),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Mesaj gönderilecek öğrenci yok.')),
      );

      final sonuc = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, ali, ogrenci('e1', 'Kendim'), bora],
        metin: 'Duyuru',
        gonderici: gonderici(),
      );
      expect(giden, unorderedEquals(['o1|e1|Duyuru', 'o2|e1|Duyuru']));
      expect(sonuc.toplam, 2);
    });

    test('gönderim sürerken ikinci çağrı reddedilir', () async {
      final bekleyen = Completer<void>();
      final ilk = TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali],
        metin: 'Duyuru',
        gonderici: ({required ogrenciId, required egitmenId, required metin}) {
          giden.add(ogrenciId);
          return bekleyen.future;
        },
      );
      await expectLater(
        TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [bora], metin: 'Başka duyuru', gonderici: gonderici()),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Önceki gönderim sürüyor. Bitmesini bekle.')),
      );
      bekleyen.complete();
      expect(adlar((await ilk).gonderilen), ['Ali']);
      expect(giden, ['o1']);
    });

    test('aynı metin az önce gittiyse ikinci kez gönderilmez', () async {
      await TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [ali, bora], metin: 'Duyuru', gonderici: gonderici());
      await expectLater(
        TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [ali, bora], metin: ' Duyuru ', gonderici: gonderici()),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', startsWith('Bu mesaj az önce gönderildi.'))),
      );
      expect(giden, hasLength(2));

      // Farklı metin gider.
      await TopluMesaj.gonder(egitmenId: 'e1', ogrenciler: [ali, bora], metin: 'Başka duyuru', gonderici: gonderici());
      expect(giden, hasLength(4));
    });

    test('yeniden denemede yalnızca gönderilemeyenlere gider; sıradakine yeniden gönderilmez', () async {
      final ilk = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, bora, cem],
        metin: 'Duyuru',
        gonderici: gonderici(hata: {'o2'}, asili: {'o3'}),
        sure: const Duration(milliseconds: 20),
      );
      expect(adlar(ilk.gonderilemeyen), ['Bora']);
      giden.clear();

      final ikinci = await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali, bora, cem],
        metin: 'Duyuru',
        gonderici: gonderici(),
      );
      expect(giden, ['o2|e1|Duyuru']);
      expect(adlar(ikinci.gonderilen), ['Bora']);
      expect(adlar(ikinci.atlanan), ['Ali', 'Cem']);
      expect(ikinci.ozet, 'Mesaj 3 öğrencinin hepsine gönderildi.');
    });

    test('tekrar süresi geçince aynı metin yeniden gönderilebilir', () async {
      final baslangic = DateTime(2027, 1, 1, 10);
      await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali],
        metin: 'Ders başladı',
        gonderici: gonderici(),
        simdi: () => baslangic,
      );
      await TopluMesaj.gonder(
        egitmenId: 'e1',
        ogrenciler: [ali],
        metin: 'Ders başladı',
        gonderici: gonderici(),
        simdi: () => baslangic.add(topluMesajTekrarSuresi),
      );
      expect(giden, hasLength(2));
    });
  });

  test('yenidenDenemeyle önceki sonucu korur, gönderilemeyenleri yeniden dağıtır', () {
    final onceki = TopluMesajSonucu(gonderilen: [ali], sirada: const [], gonderilemeyen: [bora, cem], atlanan: const []);
    final yeni = TopluMesajSonucu(gonderilen: [bora], sirada: const [], gonderilemeyen: [cem], atlanan: const []);
    final sonuc = onceki.yenidenDenemeyle(yeni);
    expect(adlar(sonuc.gonderilen), ['Ali', 'Bora']);
    expect(adlar(sonuc.gonderilemeyen), ['Cem']);
    expect(sonuc.toplam, 3);
    expect(sonuc.ozet, '3 öğrenciden 2 öğrenciye gönderildi.\nGönderilemeyenler: Cem.');
  });

  test('tek öğrencide özet tekil yazılır; adı boş öğrenci "İsimsiz" görünür', () {
    expect(
      TopluMesajSonucu(gonderilen: [ali], sirada: const [], gonderilemeyen: const [], atlanan: const []).ozet,
      'Mesaj öğrencine gönderildi.',
    );
    expect(
      TopluMesajSonucu(gonderilen: const [], sirada: const [], gonderilemeyen: [ogrenci('o9', '')], atlanan: const []).ozet,
      '1 öğrenciden 0 öğrenciye gönderildi.\nGönderilemeyenler: İsimsiz.',
    );
  });

  group('TopluMesajSayfasi', () {
    Future<void> ac(WidgetTester tester, List<Kullanici> ogrenciler, MesajGonderici gonderen) async {
      await tester.pumpWidget(MaterialApp(
        home: TopluMesajSayfasi(egitmenId: 'e1', ogrenciler: ogrenciler, gonderici: gonderen),
      ));
      await tester.pump();
    }

    testWidgets('öğrenci yoksa açıklama gösterir, yazı kutusu çıkmaz', (tester) async {
      await ac(tester, const [], gonderici());
      expect(find.textContaining('Henüz öğrencin yok.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('boş mesajda onay açılmaz, uyarı çıkar', (tester) async {
      await ac(tester, [ali, bora], gonderici());
      await tester.tap(find.text('Herkese gönder'));
      await tester.pump();
      expect(find.text('Önce mesajını yaz.'), findsOneWidget);
      expect(find.text('2 öğrenciye gönderilecek'), findsNothing);
      expect(giden, isEmpty);
    });

    testWidgets('onayda öğrenci sayısını ve metni gösterir; vazgeçilirse göndermez', (tester) async {
      await ac(tester, [ali, bora, cem], gonderici());
      expect(find.text('Mesaj 3 öğrencinin her birine, kendi sohbetinde ayrı ayrı gönderilir.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Yarın ders yok');
      await tester.tap(find.text('Herkese gönder'));
      await tester.pumpAndSettle();
      expect(find.text('3 öğrenciye gönderilecek'), findsOneWidget);
      expect(find.text('Yarın ders yok'), findsNWidgets(2), reason: 'yazı kutusunda ve onay penceresinde');

      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(giden, isEmpty);
      expect(find.text('Herkese gönder'), findsOneWidget);
    });

    testWidgets('onaylanınca gönderir, sonucu gösterir; yeniden deneme yalnız gönderilemeyene gider', (tester) async {
      var boraHata = true;
      await ac(tester, [ali, bora, cem], ({required ogrenciId, required egitmenId, required metin}) {
        giden.add(ogrenciId);
        if (ogrenciId == 'o2' && boraHata) return Future<void>.error(StateError('ağ yok'));
        return Future<void>.value();
      });

      await tester.enterText(find.byType(TextField), 'Yarın ders yok');
      await tester.tap(find.text('Herkese gönder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();

      expect(giden, unorderedEquals(['o1', 'o2', 'o3']));
      expect(find.text('3 öğrenciden 2 öğrenciye gönderildi.\nGönderilemeyenler: Bora.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      boraHata = false;
      giden.clear();
      await tester.tap(find.text('Gönderilemeyenlere yeniden dene'));
      await tester.pumpAndSettle();

      expect(giden, ['o2']);
      expect(find.text('Mesaj 3 öğrencinin hepsine gönderildi.'), findsOneWidget);
      expect(find.text('Gönderilemeyenlere yeniden dene'), findsNothing);
    });
  });
}
