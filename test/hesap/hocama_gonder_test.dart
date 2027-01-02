import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/hocama_gonder.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const hedef = HocaHedefi(ogrenciId: 'o1', egitmenId: 'e1');
  late List<String> giden;
  Future<void> kaydet({required String ogrenciId, required String egitmenId, required String metin}) async {
    giden.add('$ogrenciId|$egitmenId|$metin');
  }

  setUp(() {
    giden = [];
    hocamaGonderBelleginiSifirla();
  });

  group('mesaj metinleri', () {
    test('kelime testi sonucu doğru sayısını ve yüzdeyi yazar', () {
      expect(kelimeTestiMesaji(dogru: 8, toplam: 10), 'Kelime testi sonucum: 10 sorudan 8 doğru (%80).');
      expect(kelimeTestiMesaji(dogru: 2, toplam: 3, seviye: 'B1'), 'Kelime testi sonucum: 3 sorudan 2 doğru (%67). Seviye: B1.');
      expect(kelimeTestiMesaji(dogru: 0, toplam: 10), 'Kelime testi sonucum: 10 sorudan 0 doğru (%0).');
    });

    test('kelime testi tutarsız sayıları sınırlar', () {
      expect(kelimeTestiMesaji(dogru: 15, toplam: 10), 'Kelime testi sonucum: 10 sorudan 10 doğru (%100).');
      expect(kelimeTestiMesaji(dogru: -3, toplam: 10), 'Kelime testi sonucum: 10 sorudan 0 doğru (%0).');
      expect(kelimeTestiMesaji(dogru: 3, toplam: 0), 'Kelime testi yaptım.');
      expect(kelimeTestiMesaji(dogru: 3, toplam: -1, seviye: ' A2 '), 'Kelime testi yaptım. Seviye: A2.');
    });

    test('okuma puanı 0-100 arasında yazılır; başlık isteğe bağlıdır', () {
      expect(okumaPuaniMesaji(puan: 85), 'Okuma puanım: 85/100.');
      expect(okumaPuaniMesaji(puan: 85, baslik: ' The Lost\nKey ', seviye: 'B1'), 'Okuma puanım: 85/100. Metin: The Lost Key. Seviye: B1.');
      expect(okumaPuaniMesaji(puan: 140), 'Okuma puanım: 100/100.');
      expect(okumaPuaniMesaji(puan: -5, baslik: '  '), 'Okuma puanım: 0/100.');
    });

    test('Voice Studio özeti yalnızca konu ve tur sayısını taşır', () {
      expect(
        voiceStudioMesaji(konu: 'At the airport', turSayisi: 6),
        "Voice Studio'da konuşma pratiği yaptım. Konu: At the airport. 6 tur konuştum.",
      );
      expect(voiceStudioMesaji(konu: '', turSayisi: 0), "Voice Studio'da konuşma pratiği yaptım.");
      expect(
        voiceStudioMesaji(konu: 'Job interview', turSayisi: -2, seviye: 'C1'),
        "Voice Studio'da konuşma pratiği yaptım. Konu: Job interview. Seviye: C1.",
      );
    });

    test('uzun başlık ve konu kesilir; mesaj sınırı aşılmaz, emoji bölünmez', () {
      final uzun = voiceStudioMesaji(konu: '🌸' * 500, turSayisi: 3, seviye: 'B2');
      expect(uzun, contains('Konu: ${'🌸' * 79}…. 3 tur konuştum.'));
      expect(uzun.length, lessThanOrEqualTo(mesajUzunlukSiniri));
      expect(okumaPuaniMesaji(puan: 50, baslik: 'a' * 5000).length, lessThanOrEqualTo(mesajUzunlukSiniri));
      expect(mesajMetniniHazirla(uzun), uzun);
    });
  });

  group('hocaHedefi', () {
    test('eğitmen seçmiş öğrenci için sohbeti verir', () {
      final h = hocaHedefi(Kullanici.belgeden('o1', {'rol': 'ogrenci', 'egitmenId': 'e1'}));
      expect(h?.ogrenciId, 'o1');
      expect(h?.egitmenId, 'e1');
    });

    test('profil yoksa, eğitmen seçilmemişse ya da hesap eğitmense null döner', () {
      expect(hocaHedefi(null), isNull);
      expect(hocaHedefi(Kullanici.belgeden('o1', {'rol': 'ogrenci'})), isNull);
      expect(hocaHedefi(Kullanici.belgeden('o1', {'rol': 'ogrenci', 'egitmenId': '  '})), isNull);
      expect(hocaHedefi(Kullanici.belgeden('e1', {'rol': 'egitmen', 'egitmenId': 'e2'})), isNull);
      expect(hocaHedefi(Kullanici.belgeden('o1', {'rol': 'ogrenci', 'egitmenId': 'o1'})), isNull);
    });

    test('Firebase yokken hedef aranırken hata vermez, null döner', () async {
      expect(await hocaHedefiniBul(), isNull);
    });
  });

  group('hocamaGonder', () {
    test('metni öğrencinin eğitmeniyle sohbetine gönderir', () async {
      final durum = await hocamaGonder(hedef: hedef, metin: ' Okuma puanım: 85/100. ', gonderici: kaydet);
      expect(durum, GonderimDurumu.gonderildi);
      expect(giden, ['o1|e1|Okuma puanım: 85/100.']);
    });

    test('aynı sonuç ikinci kez gönderilmez', () async {
      await hocamaGonder(hedef: hedef, metin: 'Sonuç', sonucKimligi: 'test-1', gonderici: kaydet);
      expect(hocamaGonderildiMi(hedef, 'test-1'), isTrue);
      await expectLater(
        hocamaGonder(hedef: hedef, metin: 'Sonuç (başka yazım)', sonucKimligi: 'test-1', gonderici: kaydet),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Bu sonucu eğitmenine zaten gönderdin.')),
      );
      expect(giden, hasLength(1));

      // Başka sonuç ve başka eğitmen ayrı sayılır.
      await hocamaGonder(hedef: hedef, metin: 'Sonuç', sonucKimligi: 'test-2', gonderici: kaydet);
      const baska = HocaHedefi(ogrenciId: 'o1', egitmenId: 'e2');
      await hocamaGonder(hedef: baska, metin: 'Sonuç', sonucKimligi: 'test-1', gonderici: kaydet);
      expect(giden, hasLength(3));
    });

    test('kimlik verilmezse metnin kendisi kimliktir', () async {
      await hocamaGonder(hedef: hedef, metin: 'Sonuç', gonderici: kaydet);
      await expectLater(hocamaGonder(hedef: hedef, metin: ' Sonuç ', gonderici: kaydet), throwsA(isA<HesapHatasi>()));
      expect(giden, hasLength(1));
    });

    test('gönderim sürerken gelen ikinci çağrı da reddedilir', () async {
      final bekleyen = Completer<void>();
      final ilk = hocamaGonder(
        hedef: hedef,
        metin: 'Sonuç',
        gonderici: ({required ogrenciId, required egitmenId, required metin}) {
          giden.add(metin);
          return bekleyen.future;
        },
      );
      await expectLater(hocamaGonder(hedef: hedef, metin: 'Sonuç', gonderici: kaydet), throwsA(isA<HesapHatasi>()));
      bekleyen.complete();
      expect(await ilk, GonderimDurumu.gonderildi);
      expect(giden, ['Sonuç']);
    });

    test('gönderim hata verirse sonuç gönderilmiş sayılmaz; yeniden gönderilebilir', () async {
      await expectLater(
        hocamaGonder(
          hedef: hedef,
          metin: 'Sonuç',
          sonucKimligi: 'test-1',
          gonderici: ({required ogrenciId, required egitmenId, required metin}) async => throw StateError('ağ yok'),
        ),
        throwsStateError,
      );
      expect(hocamaGonderildiMi(hedef, 'test-1'), isFalse);
      await hocamaGonder(hedef: hedef, metin: 'Sonuç', sonucKimligi: 'test-1', gonderici: kaydet);
      expect(giden, hasLength(1));
    });

    test('süresi dolan gönderim sırada sayılır ve yeniden gönderilmez', () async {
      final durum = await hocamaGonder(
        hedef: hedef,
        metin: 'Sonuç',
        sonucKimligi: 'test-1',
        sure: const Duration(milliseconds: 10),
        gonderici: ({required ogrenciId, required egitmenId, required metin}) => Completer<void>().future,
      );
      expect(durum, GonderimDurumu.sirada);
      expect(hocamaGonderildiMi(hedef, 'test-1'), isTrue);
    });

    test('boş ve çok uzun metin reddedilir', () async {
      await expectLater(
        hocamaGonder(hedef: hedef, metin: '  ', gonderici: kaydet),
        throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', 'Gönderilecek bir sonuç yok.')),
      );
      await expectLater(hocamaGonder(hedef: hedef, metin: 'a' * 1001, gonderici: kaydet), throwsA(isA<HesapHatasi>()));
      expect(giden, isEmpty);
    });
  });

  test('hocamaGonderHatasi Türkçe mesaj üretir', () {
    expect(
      hocamaGonderHatasi(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
      'Gönderilemedi: eğitmenin değişmiş olabilir. Ana menüdeki "My Tutor" kartından kontrol et.',
    );
    expect(hocamaGonderHatasi(const HesapHatasi('Bu sonucu eğitmenine zaten gönderdin.')), 'Bu sonucu eğitmenine zaten gönderdin.');
    expect(
      hocamaGonderHatasi(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
      'Gönderilemedi. İnternet bağlantısı yok gibi görünüyor. Bağlantını kontrol edip tekrar dene.',
    );
  });

  group('HocamaGonderDugmesi', () {
    Future<void> goster(
      WidgetTester tester, {
      HocaHedefiBulucu? hedefBul,
      MesajGonderici? gonderici,
      String? sonucKimligi,
      String Function()? metinUret,
    }) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: HocamaGonderDugmesi(
              metinUret: metinUret ?? () => kelimeTestiMesaji(dogru: 8, toplam: 10),
              sonucKimligi: sonucKimligi,
              hedefBul: hedefBul ?? () async => hedef,
              gonderici: gonderici ?? kaydet,
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('giriş yoksa ya da eğitmen seçilmemişse düğme görünmez', (tester) async {
      await goster(tester, hedefBul: () async => null);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.text('Eğitmenime gönder'), findsNothing);
    });

    testWidgets('hedef aranırken hata olursa çökmez, düğme görünmez', (tester) async {
      await goster(tester, hedefBul: () async => throw TimeoutException('yavaş'));
      expect(tester.takeException(), isNull);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('önce metni gösterip onay ister; vazgeçilirse göndermez', (tester) async {
      await goster(tester);
      expect(find.text('Eğitmenime gönder'), findsOneWidget);

      await tester.tap(find.text('Eğitmenime gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Eğitmenine gönderilsin mi?'), findsOneWidget);
      expect(find.text('Kelime testi sonucum: 10 sorudan 8 doğru (%80).'), findsOneWidget);

      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(giden, isEmpty);
      expect(find.text('Eğitmenime gönder'), findsOneWidget);
    });

    testWidgets('onaylanınca gönderir, bildirir ve düğme pasifleşir', (tester) async {
      await goster(tester, sonucKimligi: 'test-1');
      await tester.tap(find.text('Eğitmenime gönder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();

      expect(giden, ['o1|e1|Kelime testi sonucum: 10 sorudan 8 doğru (%80).']);
      expect(find.text('Eğitmenine gönderildi.'), findsOneWidget);
      expect(find.text('Eğitmenine gönderildi'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);

      // Ekran yeniden kurulsa da aynı sonuç için düğme pasif gelir.
      await tester.pumpWidget(const SizedBox.shrink());
      await goster(tester, sonucKimligi: 'test-1');
      expect(find.text('Eğitmenine gönderildi'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
    });

    testWidgets('hata olursa Türkçe mesaj gösterir ve yeniden denenebilir', (tester) async {
      var hata = true;
      await goster(tester, gonderici: ({required ogrenciId, required egitmenId, required metin}) async {
        if (hata) throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
        giden.add(metin);
      });
      await tester.tap(find.text('Eğitmenime gönder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();

      expect(
        find.text('Gönderilemedi: eğitmenin değişmiş olabilir. Ana menüdeki "My Tutor" kartından kontrol et.'),
        findsOneWidget,
      );
      expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);

      hata = false;
      await tester.tap(find.text('Eğitmenime gönder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();
      expect(giden, hasLength(1));
    });

    testWidgets('boş sonuç için onay açılmaz', (tester) async {
      await goster(tester, metinUret: () => '   ');
      await tester.tap(find.text('Eğitmenime gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Eğitmenine gönderilsin mi?'), findsNothing);
      expect(find.text('Gönderilecek bir sonuç yok.'), findsOneWidget);
      expect(giden, isEmpty);
    });
  });

  testWidgets('onay penceresi açıkken sonuç değişirse gönderilen eski sonuç işaretlenir, yenisi gönderilebilir', (
    tester,
  ) async {
    final tur = ValueNotifier<int>(3);
    addTearDown(tur.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: tur,
            builder: (_, t, _) => HocamaGonderDugmesi(
              sonucKimligi: 's-$t',
              metinUret: () => voiceStudioMesaji(konu: 'K', turSayisi: tur.value),
              hedefBul: () async => hedef,
              gonderici: kaydet,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eğitmenime gönder'));
    await tester.pumpAndSettle();
    tur.value = 4;
    await tester.pump();
    await tester.tap(find.text('Gönder'));
    await tester.pumpAndSettle();

    expect(giden.single, contains('3 tur'));
    expect(hocamaGonderildiMi(hedef, 's-3'), isTrue);
    expect(hocamaGonderildiMi(hedef, 's-4'), isFalse);
    expect(find.text('Eğitmenime gönder'), findsOneWidget);
    expect(find.text('Eğitmenine gönderildi'), findsNothing);
  });
}
