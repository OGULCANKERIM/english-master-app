import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/sohbet/mesaj_balonu.dart';
import 'package:yeni_english/hesap/sohbet_ekrani.dart';

import 'sohbet/sahte_sohbet_kaynagi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final bugun = DateTime.now();
  DateTime gun(int fark, [int saat = 12, int dakika = 0]) =>
      DateTime(bugun.year, bugun.month, bugun.day + fark, saat, dakika);

  late SahteSohbetKaynagi kaynak;
  final acilan = <Uri>[];
  var baglantiAcilir = true;

  setUp(() {
    kaynak = SahteSohbetKaynagi();
    acilan.clear();
    baglantiAcilir = true;
  });

  tearDown(() => kaynak.kapat());

  Future<void> onePlanaAl(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  }

  Future<void> ac(WidgetTester tester, {String? karsiSeviye}) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(MaterialApp(
      home: SohbetEkrani(
        ogrenciId: 'o1',
        egitmenId: 'e1',
        karsiAd: 'Ayşe Hoca',
        karsiSeviye: karsiSeviye,
        kaynak: kaynak,
        baglantiAc: (adres) async {
          acilan.add(adres);
          return baglantiAcilir;
        },
      ),
    ));
    await tester.pump();
  }

  Future<void> mesajYayinla(WidgetTester tester, List<Mesaj> liste) async {
    kaynak.mesajlar.add(liste);
    await tester.pump();
    await tester.pump();
  }

  Future<void> sohbetYayinla(WidgetTester tester, Sohbet? sohbet) async {
    kaynak.sohbet.add(sohbet);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('yüklenirken bekleme, mesaj yokken boş durum gösterir', (tester) async {
    await ac(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await mesajYayinla(tester, const []);
    expect(find.text('Henüz mesaj yok.\nİlk mesajı sen yaz.'), findsOneWidget);
  });

  testWidgets('akış hata verirse Türkçe hata ve "Tekrar dene" çıkar; yeniden dinler', (tester) async {
    await ac(tester);
    kaynak.mesajlar.addError(const HesapHatasi('Önce giriş yapmalısın.'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Mesajlar yüklenemedi.\nÖnce giriş yapmalısın.'), findsOneWidget);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    await mesajYayinla(tester, [mesaj('1', 'e1', 'Merhaba', gun(0, 9, 5))]);
    expect(find.text('Merhaba', findRichText: true), findsOneWidget);
    expect(find.text('09:05'), findsOneWidget);
  });

  group('gün ayırıcıları', () {
    testWidgets('günler arasına "Bugün", "Dün" ve tarih yazılır', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [
        mesaj('4', 'o1', 'gidiyor', null, bekliyor: true),
        mesaj('3', 'e1', 'bugünkü', gun(0, 0, 1)),
        mesaj('2', 'o1', 'dünkü', gun(-1)),
        mesaj('1', 'e1', 'eski', DateTime(2020, 3, 3, 12)),
      ]);

      expect(find.text('Bugün'), findsOneWidget);
      expect(find.text('Dün'), findsOneWidget);
      expect(find.text('3 Mart 2020'), findsOneWidget);
      // Ayırıcı gününün ilk mesajının üstünde durur.
      expect(tester.getTopLeft(find.text('Dün')).dy, lessThan(tester.getTopLeft(find.text('dünkü', findRichText: true)).dy));
      expect(tester.getTopLeft(find.text('Bugün')).dy, lessThan(tester.getTopLeft(find.text('bugünkü', findRichText: true)).dy));
      expect(tester.getTopLeft(find.text('Bugün')).dy, greaterThan(tester.getTopLeft(find.text('dünkü', findRichText: true)).dy));
    });
  });

  group('bağlantılar', () {
    const adres = 'https://meet.google.com/abc-defg-hij';

    testWidgets('mesajdaki bağlantıya dokununca dışarıda açılır', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [mesaj('1', 'e1', 'Ders: $adres.', gun(0))]);

      await tester.tapOnText(find.textRange.ofSubstring(adres));
      await tester.pump();

      expect(acilan, [Uri.parse(adres)]);
      expect(find.text('Bağlantı açılamadı. Kopyalamak için mesaja uzun bas.'), findsNothing);
    });

    testWidgets('düz yazıya dokunmak bağlantı açmaz', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [mesaj('1', 'e1', 'Ders: $adres.', gun(0))]);

      await tester.tapOnText(find.textRange.ofSubstring('Ders'));
      await tester.pump();
      expect(acilan, isEmpty);
    });

    testWidgets('bağlantı açılamazsa Türkçe uyarı çıkar', (tester) async {
      baglantiAcilir = false;
      await ac(tester);
      await mesajYayinla(tester, [mesaj('1', 'e1', adres, gun(0))]);

      await tester.tapOnText(find.textRange.ofSubstring(adres));
      await tester.pump();
      await tester.pump();

      expect(find.text('Bağlantı açılamadı. Kopyalamak için mesaja uzun bas.'), findsOneWidget);
    });
  });

  testWidgets('mesaja uzun basınca metin panoya kopyalanır', (tester) async {
    String? panodaki;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (cagri) async {
      if (cagri.method == 'Clipboard.setData') {
        panodaki = (cagri.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await ac(tester);
    await mesajYayinla(tester, [mesaj('1', 'e1', 'Ödev: sayfa 12 https://example.com/odev', gun(0))]);

    await tester.longPress(find.byType(MesajBalonu));
    await tester.pump();
    await tester.pump();

    expect(panodaki, 'Ödev: sayfa 12 https://example.com/odev');
    expect(find.text('Mesaj kopyalandı.'), findsOneWidget);
    expect(acilan, isEmpty);
  });

  group('gönderme', () {
    testWidgets('mesaj kırpılıp gönderilir ve kutu boşalır', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, const []);

      await tester.enterText(find.byType(TextField), '  Merhaba hocam  ');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pump();

      expect(kaynak.gonderilen, ['Merhaba hocam']);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });

    testWidgets('gönderilemeyen mesajın metni yazı kutusuna geri döner', (tester) async {
      kaynak.gonderHatasi = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
      await ac(tester);
      await mesajYayinla(tester, const []);

      await tester.enterText(find.byType(TextField), 'Uzun uzun yazdığım mesaj');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Mesaj gönderilemedi: bu sohbet artık kapalı.'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Uzun uzun yazdığım mesaj');
    });

    testWidgets('gönderim çağrı anında hata atarsa kutudaki metin ikiye katlanmaz', (tester) async {
      kaynak.gonderEszamanliHata = const HesapHatasi('Önce giriş yapmalısın.');
      await ac(tester);
      await mesajYayinla(tester, const []);

      await tester.enterText(find.byType(TextField), 'merhaba');
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Gönder'));
        await tester.pump();
        await tester.pump();
      }

      expect(find.textContaining('Mesaj gönderilemedi.'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'merhaba');
      expect(kaynak.gonderilen, isEmpty);
    });

    testWidgets('boş mesaj gönderilmez', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, const []);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pump();
      expect(kaynak.gonderilen, isEmpty);
    });
  });

  group('daha eski mesajlar', () {
    List<Mesaj> canliYuz() => [
          for (var i = 0; i < canliMesajSiniri; i++) mesaj('c$i', 'e1', 'canlı $i', gun(0, 10).subtract(Duration(minutes: i))),
        ];

    testWidgets('100 mesajdan az varsa düğme çıkmaz', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [mesaj('1', 'e1', 'tek', gun(0))]);
      expect(find.text('Daha eski mesajlar'), findsNothing);
    });

    testWidgets('düğme en eski mesajdan öncesini bir kez okur ve listeye ekler', (tester) async {
      await ac(tester);
      final canli = canliYuz();
      await mesajYayinla(tester, canli);
      kaynak.eskiSayfa = [mesaj('e1', 'o1', 'çok eski mesaj', gun(-3))];

      await tester.scrollUntilVisible(find.text('Daha eski mesajlar'), 600, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Daha eski mesajlar'));
      await tester.pump();
      await tester.pump();

      expect(kaynak.eskiIstekleri, [canli.last.zaman]);
      await tester.scrollUntilVisible(
        find.text('çok eski mesaj', findRichText: true),
        600,
        scrollable: find.byType(Scrollable).first,
      );
      // Sayfa dolu gelmedi: daha eskisi yok, düğme kalkar.
      expect(find.text('Daha eski mesajlar'), findsNothing);

      // Yeni mesaj gelip canlı pencere kaysa da yüklenen eski mesaj listede kalır.
      await mesajYayinla(tester, [mesaj('yeni', 'e1', 'yeni gelen', gun(0, 11)), ...canli.take(canliMesajSiniri - 1)]);
      expect(find.text('çok eski mesaj', findRichText: true), findsOneWidget);
      expect(find.text('Daha eski mesajlar'), findsNothing);
      expect(kaynak.eskiIstekleri, hasLength(1));
    });

    testWidgets('eski sayfa okunamazsa (çevrimdışı) uyarı çıkar, düğme kalır ve yeniden denenebilir', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, canliYuz());
      kaynak.eskiHatasi = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

      await tester.scrollUntilVisible(find.text('Daha eski mesajlar'), 600, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Daha eski mesajlar'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Eski mesajlar yüklenemedi.'), findsOneWidget);
      expect(find.text('Daha eski mesajlar'), findsOneWidget);

      kaynak
        ..eskiHatasi = null
        ..eskiSayfa = [mesaj('e1', 'o1', 'çok eski mesaj', gun(-3))];
      await tester.tap(find.text('Daha eski mesajlar'));
      await tester.pump();
      await tester.pump();

      expect(kaynak.eskiIstekleri, hasLength(2));
      expect(find.text('Daha eski mesajlar'), findsNothing);
    });

    testWidgets('dolu sayfa gelirse düğme kalır ve bir sonraki istek yeni en eskiden sürer', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, canliYuz());
      final sayfa = [
        for (var i = 0; i < eskiMesajSayfasi; i++) mesaj('s$i', 'o1', 'sayfa $i', gun(-2, 10).subtract(Duration(minutes: i))),
      ];
      kaynak.eskiSayfa = sayfa;

      await tester.scrollUntilVisible(find.text('Daha eski mesajlar'), 600, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Daha eski mesajlar'));
      await tester.pump();
      await tester.pump();

      kaynak.eskiSayfa = const [];
      await tester.scrollUntilVisible(find.text('Daha eski mesajlar'), 600, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Daha eski mesajlar'));
      await tester.pump();
      await tester.pump();

      expect(kaynak.eskiIstekleri.last, sayfa.last.zaman);
      expect(find.text('Daha eski mesajlar'), findsNothing);
    });
  });

  group('seviye', () {
    testWidgets('eğitmen başlığın altında öğrencinin seviyesini görür', (tester) async {
      await ac(tester, karsiSeviye: 'B1');
      expect(find.text('Ayşe Hoca'), findsOneWidget);
      expect(find.text('Seviye: B1'), findsOneWidget);
    });

    testWidgets('seviye verilmezse satır çıkmaz', (tester) async {
      await ac(tester);
      expect(find.textContaining('Seviye'), findsNothing);
    });
  });

  group('okundu işaretleme', () {
    testWidgets('ekran öndeyken gelen mesaj okundu işaretlenir', (tester) async {
      await ac(tester);
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 2));
      expect(kaynak.okunduSayisi, 1);

      await sohbetYayinla(tester, sohbetBelgesi());
      expect(kaynak.okunduSayisi, 1, reason: 'okunmamış yokken yazılmaz');
    });

    testWidgets('bağlantı yokken (önbellek görüntüsü) okundu yazılmaz; sunucu görüntüsü gelince yazılır', (tester) async {
      await ac(tester);
      final bayat = sohbetBelgesi(okunmamisOgrenci: 1);
      await sohbetYayinla(
        tester,
        Sohbet(
          ogrenciId: bayat.ogrenciId,
          egitmenId: bayat.egitmenId,
          sonMesaj: bayat.sonMesaj,
          okunmamisOgrenci: bayat.okunmamisOgrenci,
          okunmamisEgitmen: bayat.okunmamisEgitmen,
          sonGonderen: bayat.sonGonderen,
          sonZaman: bayat.sonZaman,
          onbellekten: true,
        ),
      );
      expect(kaynak.okunduSayisi, 0);

      await sohbetYayinla(tester, bayat);
      expect(kaynak.okunduSayisi, 1);
    });

    testWidgets('karşı tarafın sayacı için yazma yapılmaz', (tester) async {
      await ac(tester);
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisEgitmen: 3));
      expect(kaynak.okunduSayisi, 0);
    });

    testWidgets('uygulama arka plandayken gelen mesaj okundu sayılmaz; öne gelince sayılır', (tester) async {
      await ac(tester);
      for (final durum in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(durum);
      }
      await tester.pump();

      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      expect(kaynak.okunduSayisi, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(kaynak.okunduSayisi, 0, reason: 'inactive: ekran henüz kullanıcının önünde değil');

      await onePlanaAl(tester);
      await tester.pump();
      expect(kaynak.okunduSayisi, 1);
    });

    testWidgets('üste başka sayfa açıkken gelen mesaj okundu sayılmaz; geri dönünce sayılır', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, const []);
      final gezgin = tester.state<NavigatorState>(find.byType(Navigator));
      gezgin.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('üstteki sayfa'))));
      await tester.pumpAndSettle();

      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      expect(kaynak.okunduSayisi, 0);

      gezgin.pop();
      await tester.pumpAndSettle();
      expect(kaynak.okunduSayisi, 1);
    });

    testWidgets('yazma reddedilirse (sohbet kapalı) durmadan yeniden denenmez', (tester) async {
      kaynak.okunduHatasi = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
      await ac(tester);
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      expect(kaynak.okunduSayisi, 1);

      // Reddedilen yazma geri alınınca belge aynı sayaçla yeniden yayınlanır.
      await sohbetYayinla(tester, sohbetBelgesi());
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 2));
      await onePlanaAl(tester);
      expect(kaynak.okunduSayisi, 1);
    });

    testWidgets('geçici hatada aynı sayaç için yeniden denenmez; yeni mesajda ya da öne gelince denenir', (tester) async {
      kaynak.okunduHatasi = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
      await ac(tester);
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 1));
      expect(kaynak.okunduSayisi, 1);

      await sohbetYayinla(tester, sohbetBelgesi(okunmamisOgrenci: 2));
      expect(kaynak.okunduSayisi, 2);

      kaynak.okunduHatasi = null;
      await onePlanaAl(tester);
      await tester.pump();
      expect(kaynak.okunduSayisi, 3);
    });
  });

  group('"Görüldü"', () {
    final liste = [
      mesaj('3', 'o1', 'son mesajım', gun(0, 10)),
      mesaj('2', 'o1', 'önceki mesajım', gun(0, 9)),
      mesaj('1', 'e1', 'hocanın mesajı', gun(0, 8)),
    ];

    testWidgets('karşı taraf okuduysa yalnızca kendi son mesajımın altında yazar', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, liste);
      expect(find.text('Görüldü'), findsNothing, reason: 'sohbet belgesi henüz gelmedi');

      await sohbetYayinla(tester, sohbetBelgesi(okunmamisEgitmen: 1));
      expect(find.text('Görüldü'), findsNothing);

      await sohbetYayinla(tester, sohbetBelgesi());
      expect(find.text('Görüldü'), findsOneWidget);
      final goruldu = tester.getTopLeft(find.text('Görüldü')).dy;
      expect(goruldu, greaterThan(tester.getTopLeft(find.text('son mesajım', findRichText: true)).dy));
    });

    testWidgets('son mesaj karşı tarafınsa da kendi son mesajımın altında kalır', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [mesaj('4', 'e1', 'hocanın yanıtı', gun(0, 11)), ...liste]);
      await sohbetYayinla(tester, sohbetBelgesi());

      expect(find.text('Görüldü'), findsOneWidget);
      final goruldu = tester.getTopLeft(find.text('Görüldü')).dy;
      expect(goruldu, greaterThan(tester.getTopLeft(find.text('son mesajım', findRichText: true)).dy));
      expect(goruldu, lessThan(tester.getTopLeft(find.text('hocanın yanıtı', findRichText: true)).dy));
    });

    testWidgets('gönderilmekte olan mesajın altında yazmaz', (tester) async {
      await ac(tester);
      await mesajYayinla(tester, [mesaj('4', 'o1', 'gidiyor', null, bekliyor: true), ...liste]);
      await sohbetYayinla(tester, sohbetBelgesi());
      expect(find.text('Görüldü'), findsNothing);
    });
  });
}
