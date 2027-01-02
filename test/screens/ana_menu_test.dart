import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/guncelleme.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/core/uzak_ayar.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/ilerleme_ozeti.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/hesap/mesaj_rozeti.dart';
import 'package:yeni_english/hesap/sohbet_ekrani.dart';
import 'package:yeni_english/screens/ana_menu.dart';
import 'package:yeni_english/screens/ana_menu/ilk_adimlar.dart';
import 'package:yeni_english/screens/ana_menu/ozet_bolumu.dart';

import '../core/sahte_uzak_ayar.dart';

/// Ana menünün ilerleme servisine yaptığı çağrıları sayar; telefona ve belgeye dokunmaz.
class _SayanIlerlemeServisi extends IlerlemeServisi {
  _SayanIlerlemeServisi() : super(uidOku: () => null, arkaPlaniIzle: false);

  int simdiYazSayisi = 0;
  final List<({String uid, String rol})> roller = [];

  @override
  Future<void> simdiYaz() async => simdiYazSayisi++;

  @override
  void rolBildir({required String uid, required String rol}) => roller.add((uid: uid, rol: rol));
}

/// Girişsiz, boş ilerleme servisi: belgeye hiç dokunmaz.
IlerlemeServisi _misafirServisi() => IlerlemeServisi(
      uidOku: () => null,
      belgeOku: () async => fail('girişsizken belge okunmamalı'),
      belgeYaz: (_) async => fail('girişsizken belge yazılmamalı'),
      arkaPlaniIzle: false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  final IlerlemeServisi asilServis = IlerlemeServisi.varsayilan;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UzakAyar.sifirla();
    guncellemeDurumunuSifirla();
    // Menü uygulamanın tekil ilerleme servisini kullanır; her test boş bir servisle başlar.
    IlerlemeServisi.varsayilan = _misafirServisi();
  });
  tearDown(() {
    IlerlemeServisi.varsayilan.kapat();
    IlerlemeServisi.varsayilan = asilServis;
    UzakAyar.sifirla();
    guncellemeDurumunuSifirla();
  });

  /// Menüyü verilen ekran boyutunda açar; çizim sırasında bildirilen hataları döndürür.
  /// Nova düğmesi sürekli döndüğü için pumpAndSettle yerine sabit pump kullanılır.
  Future<List<FlutterErrorDetails>> menuyuAc(
    WidgetTester tester,
    Size boyut, {
    Stream<int>? okunmamis,
    Stream<Kullanici?>? profil,
  }) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final hatalar = <FlutterErrorDetails>[];
    final eski = FlutterError.onError;
    FlutterError.onError = hatalar.add;
    await tester.pumpWidget(
      MaterialApp(home: AnaMenuEkrani(okunmamis: okunmamis ?? Stream<int>.value(0), profil: profil)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    FlutterError.onError = eski;
    return hatalar;
  }

  Kullanici kullanici({required String rol, String ad = 'Ayşe Yılmaz'}) => Kullanici(
        uid: 'u1',
        ad: ad,
        rol: rol,
        seviye: 'A2',
        hedef: '',
        egitmenId: null,
        tanitim: '',
        uzmanliklar: const [],
        diller: '',
        musaitGunler: const [],
      );

  /// Başlığı [baslik] olan kartın ekrandaki yeri.
  Rect kart(WidgetTester tester, String baslik) =>
      tester.getRect(find.ancestor(of: find.text(baslik), matching: find.byType(ClipRRect)).first);

  /// Kartın yazıları 22 piksellik iç boşluğun dışına taşmıyor mu?
  void kartaSigiyor(WidgetTester tester, String baslik, String altMetin) {
    final ic = kart(tester, baslik).deflate(22);
    for (final yazi in [baslik, altMetin]) {
      final yer = tester.getRect(find.text(yazi));
      expect(yer.bottom, lessThanOrEqualTo(ic.bottom + 0.01), reason: '"$yazi" kartın altından taşıyor');
      expect(yer.right, lessThanOrEqualTo(ic.right + 0.01), reason: '"$yazi" kartın sağından taşıyor');
    }
  }

  bool yatayTasma(FlutterErrorDetails hata) {
    final metin = hata.exceptionAsString();
    return metin.contains('overflowed') && (metin.contains('on the right') || metin.contains('on the left'));
  }

  /// [baslik] kartının içinden bildirilen taşma hataları (ekranda sarı-siyah şerit).
  /// Hata, taşan çizim nesnesini ayrıntılarında taşır; kartın içinde mi diye ona bakılır.
  List<FlutterErrorDetails> karttakiTasmalar(WidgetTester tester, List<FlutterErrorDetails> hatalar, String baslik) {
    final kartNesnesi = tester.renderObject(find.ancestor(of: find.text(baslik), matching: find.byType(ClipRRect)).first);
    bool karttan(FlutterErrorDetails hata) {
      if (!hata.exceptionAsString().contains('overflowed')) return false;
      for (final bilgi in hata.informationCollector?.call() ?? const <DiagnosticsNode>[]) {
        for (Object? nesne = bilgi.value; nesne is RenderObject; nesne = nesne.parent) {
          if (identical(nesne, kartNesnesi)) return true;
        }
      }
      return false;
    }

    return hatalar.where(karttan).toList();
  }

  testWidgets('taşma denetimi gerçek bir taşmayı yakalar ve doğru karta yazar', (tester) async {
    final hatalar = <FlutterErrorDetails>[];
    final eski = FlutterError.onError;
    FlutterError.onError = hatalar.add;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(height: 40, child: ClipRRect(child: Column(children: [Text('Dar'), SizedBox(height: 100)]))),
              SizedBox(height: 40, child: ClipRRect(child: Column(children: [Text('Geniş')]))),
            ],
          ),
        ),
      ),
    );
    FlutterError.onError = eski;

    expect(karttakiTasmalar(tester, hatalar, 'Dar'), hasLength(1));
    expect(karttakiTasmalar(tester, hatalar, 'Geniş'), isEmpty);
  });

  for (final boyut in const [Size(360, 640), Size(412, 915)]) {
    final ad = '${boyut.width.toInt()}x${boyut.height.toInt()}';

    testWidgets('$ad: My Tutor kartı en üstte, kaydırmadan görünür ve yazısı taşmaz', (tester) async {
      final hatalar = await menuyuAc(tester, boyut);

      final egitmen = kart(tester, 'My\nTutor');
      expect(egitmen.top, lessThan(kart(tester, 'Cinematic\nMode').top));
      expect(egitmen.top, lessThan(kart(tester, 'Voice\nStudio').top));
      expect(egitmen.bottom, lessThanOrEqualTo(boyut.height), reason: 'kart ilk ekrana sığmıyor');
      kartaSigiyor(tester, 'My\nTutor', 'Chat with your tutor');
      expect(karttakiTasmalar(tester, hatalar, 'My\nTutor'), isEmpty);
      // Yerinden çıkan kartın eski komşusu artık tam genişlikte; o da taşmamalı.
      kartaSigiyor(tester, 'Favorite\nReels', 'Your saved scenes');
      expect(karttakiTasmalar(tester, hatalar, 'Favorite\nReels'), isEmpty);
      // Başlık satırı ve kartlar yatayda hiçbir yerde taşmaz.
      expect(hatalar.where(yatayTasma), isEmpty);
    });

    testWidgets('$ad: okunmamış mesaj başlıktaki rozette ve karttaki noktada görünür', (tester) async {
      final tutamac = tester.ensureSemantics();
      var dinleyen = 0;
      final akis = StreamController<int>(onListen: () => dinleyen++);
      addTearDown(akis.close);
      final hatalar = await menuyuAc(tester, boyut, okunmamis: akis.stream);

      // Henüz sayı yok: sade ikon, nokta yok.
      expect(find.byTooltip('Mesajlar'), findsOneWidget);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsNothing);

      akis.add(120);
      await tester.pump();
      await tester.pump();

      // Rozet ve nokta tek aboneliği paylaşır.
      expect(dinleyen, 1);
      expect(find.descendant(of: find.byType(MesajRozeti), matching: find.text('99+')), findsOneWidget);
      expect(find.byTooltip('120 okunmamış mesaj'), findsOneWidget);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsOneWidget);

      // Rozet başlıkta, ekranın içinde; nokta ilk ekranda ve Nova düğmesinin altında değil.
      final rozet = tester.getRect(find.byType(MesajRozeti));
      expect(rozet.left, greaterThanOrEqualTo(0));
      expect(rozet.bottom, lessThan(kart(tester, 'My\nTutor').top));
      final nokta = tester.getRect(find.byType(OkunmamisNoktasi));
      expect(nokta.size, const Size(14, 14));
      expect(nokta.bottom, lessThan(boyut.height));
      expect(nokta.overlaps(tester.getRect(find.byType(FloatingActionButton))), isFalse);

      // Dört düğme başlığı yatayda taşırmaz.
      expect(hatalar.where(yatayTasma), isEmpty);
      expect(tester.getRect(find.text('ENGLISH\nMASTER')).right, lessThanOrEqualTo(rozet.left));
      tutamac.dispose();
    });
  }

  testWidgets('rozete dokununca My Tutor kartının açtığı ekran açılır', (tester) async {
    await menuyuAc(tester, const Size(412, 915), okunmamis: Stream<int>.value(2));

    await tester.tap(find.byType(MesajRozeti));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Testte Firebase yok: Eğitmenim ekranı çökmeden "bu platformda yok" mesajını gösterir.
    expect(find.text('Eğitmenim'), findsOneWidget);
  });

  group('egitmenKartiMetni', () {
    test('eğitmen öğrencilerini görür', () {
      final metin = egitmenKartiMetni(rolEgitmen);
      expect(metin.baslik, 'My\nStudents');
      expect(metin.altMetin, 'Message your students');
    });

    test('öğrenci, bilinmeyen rol ve rol yokken eğitmenini görür', () {
      for (final rol in [rolOgrenci, 'baska', '', null]) {
        final metin = egitmenKartiMetni(rol);
        expect(metin.baslik, 'My\nTutor', reason: 'rol: $rol');
        expect(metin.altMetin, 'Chat with your tutor', reason: 'rol: $rol');
      }
    });
  });

  group('karsilamaAdi', () {
    test('giriş yoksa "Guest"', () {
      expect(karsilamaAdi(uid: null, profil: null), 'Guest');
    });

    test('giriş var ama profil ya da ad yoksa "Friend"', () {
      expect(karsilamaAdi(uid: 'u1', profil: null), 'Friend');
      expect(karsilamaAdi(uid: 'u1', profil: kullanici(rol: rolOgrenci, ad: '')), 'Friend');
      expect(karsilamaAdi(uid: 'u1', profil: kullanici(rol: rolOgrenci, ad: '   ')), 'Friend');
    });

    test('ad varsa ilk kelimesi', () {
      expect(karsilamaAdi(uid: 'u1', profil: kullanici(rol: rolOgrenci)), 'Ayşe');
      expect(karsilamaAdi(uid: 'u1', profil: kullanici(rol: rolEgitmen, ad: ' Mehmet ')), 'Mehmet');
    });
  });

  for (final boyut in const [Size(360, 640), Size(412, 915)]) {
    final ad = '${boyut.width.toInt()}x${boyut.height.toInt()}';

    testWidgets('$ad: eğitmende kart "My Students" yazar, yerinde durur ve taşmaz', (tester) async {
      final hatalar = await menuyuAc(tester, boyut, profil: Stream.value(kullanici(rol: rolEgitmen)));

      expect(find.text('My\nStudents'), findsOneWidget);
      expect(find.text('Message your students'), findsOneWidget);
      expect(find.text('My\nTutor'), findsNothing);
      expect(find.text('Chat with your tutor'), findsNothing);
      expect(find.text('Welcome, Ayşe'), findsOneWidget);

      final ogrenciler = kart(tester, 'My\nStudents');
      expect(ogrenciler.top, lessThan(kart(tester, 'Cinematic\nMode').top));
      expect(ogrenciler.top, lessThan(kart(tester, 'Voice\nStudio').top));
      expect(ogrenciler.bottom, lessThanOrEqualTo(boyut.height), reason: 'kart ilk ekrana sığmıyor');
      kartaSigiyor(tester, 'My\nStudents', 'Message your students');
      expect(karttakiTasmalar(tester, hatalar, 'My\nStudents'), isEmpty);
      expect(hatalar.where(yatayTasma), isEmpty);
    });
  }

  testWidgets('öğrencide ve girişsiz kullanımda kart "My Tutor" kalır', (tester) async {
    await menuyuAc(tester, const Size(412, 915), profil: Stream.value(kullanici(rol: rolOgrenci)));
    expect(find.text('My\nTutor'), findsOneWidget);
    expect(find.text('Chat with your tutor'), findsOneWidget);
    expect(find.text('My\nStudents'), findsNothing);
    expect(find.text('Welcome, Ayşe'), findsOneWidget);

    // Profil verilmezse Firebase'siz gerçek yol dinlenir: giriş yok.
    await tester.pumpWidget(const SizedBox());
    await menuyuAc(tester, const Size(412, 915));
    expect(find.text('My\nTutor'), findsOneWidget);
    expect(find.text('My\nStudents'), findsNothing);
    expect(find.text('Welcome, Guest'), findsOneWidget);
  });

  testWidgets('rol sonradan gelince kart değişir; nokta ve açtığı ekran aynı kalır', (tester) async {
    final tutamac = tester.ensureSemantics();
    final okunmamis = StreamController<int>();
    final profil = StreamController<Kullanici?>();
    addTearDown(okunmamis.close);
    addTearDown(profil.close);
    await menuyuAc(tester, const Size(412, 915), okunmamis: okunmamis.stream, profil: profil.stream);

    // Profil gelene kadar giriş yok sayılır.
    expect(find.text('Welcome, Guest'), findsOneWidget);
    expect(find.text('My\nTutor'), findsOneWidget);

    okunmamis.add(2);
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsOneWidget);

    profil.add(kullanici(rol: rolEgitmen, ad: 'Mehmet Hoca'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Welcome, Mehmet'), findsOneWidget);
    expect(find.text('My\nStudents'), findsOneWidget);
    expect(find.text('My\nTutor'), findsNothing);
    // Kartın yazısı değişirken nokta ve rozet sayıyı kaybetmez.
    expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsOneWidget);
    expect(find.byTooltip('2 okunmamış mesaj'), findsOneWidget);
    final nokta = tester.getRect(find.byType(OkunmamisNoktasi));
    expect(kart(tester, 'My\nStudents').contains(nokta.center), isTrue);

    // Çıkış yapılınca kart öğrenci metnine döner.
    profil.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.text('Welcome, Guest'), findsOneWidget);
    expect(find.text('My\nTutor'), findsOneWidget);

    profil.add(kullanici(rol: rolEgitmen));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('My\nStudents'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Eğitmenim'), findsOneWidget);
    tutamac.dispose();
  });

  group('duyuru şeridi (Remote Config)', () {
    const boyut = Size(412, 915);

    testWidgets('duyuru yokken şerit çizilmez', (tester) async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: ''});
      await menuyuAc(tester, boyut);
      expect(find.byTooltip('Duyuruyu kapat'), findsNothing);
      expect(find.byIcon(Icons.campaign_rounded), findsNothing);
    });

    testWidgets('duyuru başlığın altında, karşılamanın üstünde çıkar ve taşmaz', (tester) async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Cuma günü ders yok.'});
      final hatalar = await menuyuAc(tester, boyut);
      expect(find.text('Cuma günü ders yok.'), findsOneWidget);
      final serit = tester.getRect(find.text('Cuma günü ders yok.'));
      expect(serit.top, greaterThan(tester.getRect(find.text('ENGLISH\nMASTER')).bottom));
      expect(serit.bottom, lessThan(tester.getRect(find.text('Welcome, Guest')).top));
      expect(hatalar.where(yatayTasma), isEmpty);
    });

    testWidgets('çok uzun duyuru kırpılır, en çok iki satır yer tutar, dar ekranda taşmaz', (tester) async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Uzun duyuru ' * 100});
      final hatalar = await menuyuAc(tester, const Size(360, 640));
      final yazi = tester.widget<Text>(find.textContaining('Uzun duyuru'));
      expect(yazi.data!.runes.length, duyuruEnCokKarakter);
      expect(yazi.maxLines, 2);
      expect(tester.getSize(find.textContaining('Uzun duyuru')).height, lessThan(50));
      expect(hatalar.where(yatayTasma), isEmpty);
    });

    testWidgets('kapatılan duyuru yeniden gösterilmez; metin değişince yeniden çıkar', (tester) async {
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Birinci duyuru'});
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);
      await tester.tap(find.byTooltip('Duyuruyu kapat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Birinci duyuru'), findsNothing);
      expect((await SharedPreferences.getInstance()).getString(kapatilanDuyuruAnahtari), 'Birinci duyuru');

      // Uygulama yeniden açılır: aynı duyuru gelir, gösterilmez.
      await tester.pumpWidget(const SizedBox());
      UzakAyar.sifirla();
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);
      expect(UzakAyar.deger.duyuru, 'Birinci duyuru');
      expect(find.text('Birinci duyuru'), findsNothing);

      // Sahibi metni değiştirir: yeni duyuru gösterilir.
      await tester.pumpWidget(const SizedBox());
      UzakAyar.sifirla();
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'İkinci duyuru'});
      await menuyuAc(tester, boyut);
      expect(find.text('İkinci duyuru'), findsOneWidget);
    });

    testWidgets('şeride dokununca duyurunun tamamı pencerede açılır; kapatma düğmesi yalnızca şeridi kapatır', (tester) async {
      final String uzun = 'Cumartesi dersi ertelendi, yeni saat pazar. ' * 3 + 'Gelemeyen yazsın.';
      expect(uzun.length, greaterThan(140));
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: uzun});
      await menuyuAc(tester, const Size(360, 640));
      expect(find.text(uzun), findsOneWidget);
      expect(find.text('Duyuru'), findsNothing);

      await tester.tap(find.text(uzun));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Duyuru'), findsOneWidget);
      // Biri şeritte (iki satır), biri pencerede (tamamı).
      expect(find.text(uzun), findsNWidgets(2));
      final pencere = tester.widget<Text>(find.descendant(of: find.byType(AlertDialog), matching: find.text(uzun)));
      expect(pencere.maxLines, isNull);

      await tester.tap(find.text('TAMAM'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Duyuru'), findsNothing);
      expect(find.text(uzun), findsOneWidget);

      // Kapatma düğmesi pencere açmaz, şeridi kapatır.
      await tester.tap(find.byTooltip('Duyuruyu kapat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Duyuru'), findsNothing);
      expect(find.text(uzun), findsNothing);
    });

    testWidgets('Remote Config okunamazsa menü duyurusuz açılır', (tester) async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(cekimHatasi: true);
      await menuyuAc(tester, boyut);
      expect(find.byTooltip('Duyuruyu kapat'), findsNothing);
      expect(find.text('Welcome, Guest'), findsOneWidget);
      expect(find.text('My\nTutor'), findsOneWidget);
    });
  });

  group('güncelleme penceresi (Remote Config current_version)', () {
    const boyut = Size(412, 915);

    testWidgets('uzak sürüm yeniyse pencere açılır', (tester) async {
      UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanGuncelSurum: '99.0.0'});
      await menuyuAc(tester, boyut);
      expect(find.text('GÜNCELLE'), findsOneWidget);
      expect(find.text('SONRA'), findsOneWidget);
    });

    testWidgets('uzak sürüm aynı, eski ya da boşsa pencere açılmaz', (tester) async {
      for (final surum in ['', '0.0.1', 'bozuk']) {
        UzakAyar.sifirla();
        guncellemeDurumunuSifirla();
        UzakAyar.okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanGuncelSurum: surum});
        await menuyuAc(tester, boyut);
        expect(find.text('GÜNCELLE'), findsNothing, reason: surum);
        await tester.pumpWidget(const SizedBox());
      }
    });

    /// Uygulamayı arka plana alıp yeniden öne getirir.
    Future<void> arkaPlanaAlipDon(WidgetTester tester) async {
      for (final durum in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(durum);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('açılışta çekilemezse uygulama öne gelince yeniden denenir ve pencere açılır', (tester) async {
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanGuncelSurum: '99.0.0'}, cekimHatasi: true);
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);
      expect(find.text('GÜNCELLE'), findsNothing);

      okuyucu.cekimHatasi = false;
      await arkaPlanaAlipDon(tester);
      expect(okuyucu.cekimSayisi, 2);
      expect(find.text('GÜNCELLE'), findsOneWidget);

      // "SONRA" denince aynı sürüm için pencere bu oturumda yeniden açılmaz.
      await tester.tap(find.text('SONRA'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await arkaPlanaAlipDon(tester);
      expect(find.text('GÜNCELLE'), findsNothing);
    });

    testWidgets('uygulama açıkken değişen duyuru ve sürüm, öne gelince telefona iner', (tester) async {
      DateTime an = DateTime(2026, 5, 1, 10);
      UzakAyar.saat = () => an;
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanDuyuru: 'Eski duyuru'});
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);
      expect(find.text('Eski duyuru'), findsOneWidget);
      expect(find.text('GÜNCELLE'), findsNothing);

      okuyucu.guncel = {uzakAlanDuyuru: 'Yeni duyuru', uzakAlanGuncelSurum: '99.0.0'};
      // Tazeleme aralığı dolmadan ağa gidilmez.
      await arkaPlanaAlipDon(tester);
      expect(okuyucu.cekimSayisi, 1);
      expect(find.text('Eski duyuru'), findsOneWidget);

      an = an.add(uzakAyarTazelemeAraligi + const Duration(minutes: 1));
      await arkaPlanaAlipDon(tester);
      expect(okuyucu.cekimSayisi, 2);
      expect(find.text('Yeni duyuru'), findsOneWidget);
      expect(find.text('GÜNCELLE'), findsOneWidget);
    });

    testWidgets('üstte başka ekran varken pencere açılmaz; ana menüye dönülünce açılır', (tester) async {
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanGuncelSurum: '99.0.0'}, cekimHatasi: true);
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);

      final NavigatorState gezgin = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(gezgin.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Alıştırma')))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Alıştırma'), findsOneWidget);

      okuyucu.cekimHatasi = false;
      await arkaPlanaAlipDon(tester);
      expect(okuyucu.cekimSayisi, 2);
      expect(UzakAyar.deger.guncelSurum, '99.0.0');
      expect(find.text('GÜNCELLE'), findsNothing);

      gezgin.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Alıştırma'), findsNothing);
      expect(find.text('GÜNCELLE'), findsOneWidget);
    });

    testWidgets('çekim başarısızsa pencere açılmaz; sonraki açılışta yeniden denenir', (tester) async {
      final okuyucu = SahteUzakAyarOkuyucu(guncel: {uzakAlanGuncelSurum: '99.0.0'}, cekimHatasi: true);
      UzakAyar.okuyucu = okuyucu;
      await menuyuAc(tester, boyut);
      expect(find.text('GÜNCELLE'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      okuyucu.cekimHatasi = false;
      await menuyuAc(tester, boyut);
      expect(find.text('GÜNCELLE'), findsOneWidget);
      expect(okuyucu.cekimSayisi, 2);
    });
  });

  group('ozetGosterilsinMi', () {
    test('oturum durumu bilinmeden gösterilmez', () {
      expect(ozetGosterilsinMi(oturumBilindi: false, uid: null, profil: null), isFalse);
      expect(ozetGosterilsinMi(oturumBilindi: false, uid: 'u1', profil: kullanici(rol: rolOgrenci)), isFalse);
    });

    test('girişsiz kullanımda telefondaki kayıt gösterilir', () {
      expect(ozetGosterilsinMi(oturumBilindi: true, uid: null, profil: null), isTrue);
    });

    test('giriş varsa rol bilinene kadar beklenir; öğrencide gösterilir, eğitmende gösterilmez', () {
      expect(ozetGosterilsinMi(oturumBilindi: true, uid: 'u1', profil: null), isFalse);
      expect(ozetGosterilsinMi(oturumBilindi: true, uid: 'u1', profil: kullanici(rol: rolOgrenci)), isTrue);
      expect(ozetGosterilsinMi(oturumBilindi: true, uid: 'u1', profil: kullanici(rol: rolEgitmen)), isFalse);
    });
  });

  group('ilk adımlar kartı ve ilerleme özeti', () {
    const kucuk = Size(360, 640);

    Kullanici ogrenci({String? egitmenId}) =>
        Kullanici.belgeden('u1', {'ad': 'Deniz', 'rol': rolOgrenci, 'egitmenId': ?egitmenId});
    final hoca = Kullanici.belgeden('e1', {'ad': 'Ayşe Hoca', 'rol': rolEgitmen});

    /// Tekil servise (girişsiz) birkaç etkinlik kaydeder; SharedPreferences sahte saatle ilerlemez.
    Future<void> etkinlikKaydet(WidgetTester tester) async {
      await tester.runAsync(() async {
        IlerlemeServisi.varsayilan
          ..testBitti(puan: 8, toplam: 10, seviye: 'A2')
          ..okumaDegerlendirildi(80)
          ..eslestirmeTamamlandi();
        await IlerlemeServisi.varsayilan.bosalt();
      });
    }

    Future<List<FlutterErrorDetails>> ac(
      WidgetTester tester, {
      required Stream<Kullanici?> profil,
      Size boyut = kucuk,
      int tema = 0,
      Future<List<Kullanici>> Function()? egitmenleriOku,
    }) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final hatalar = <FlutterErrorDetails>[];
      final eski = FlutterError.onError;
      FlutterError.onError = hatalar.add;
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[tema],
        home: AnaMenuEkrani(
          okunmamis: Stream<int>.value(0),
          profil: profil,
          egitmenleriOku: egitmenleriOku ?? () async => fail('eğitmen listesi okunmamalı'),
        ),
      ));
      await tester.pump();
      // Telefondaki ilerleme kaydı ve kapatılan kartlar gerçek zaman uyumsuz ortamda okunur.
      await tester.runAsync(() => IlerlemeServisi.varsayilan.bosalt());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      FlutterError.onError = eski;
      return hatalar;
    }

    /// [bulucu]'nun gösterdiği parçanın içinden bildirilen taşmalar. Menünün büyük modül
    /// kartları test yazı tipiyle ayrıca taşabilir; burada yalnızca yeni parçalara bakılır.
    List<FlutterErrorDetails> icindenTasmalar(WidgetTester tester, List<FlutterErrorDetails> hatalar, Finder bulucu) {
      final govde = tester.renderObject(bulucu);
      bool icinden(FlutterErrorDetails hata) {
        if (!hata.exceptionAsString().contains('overflowed')) return false;
        for (final bilgi in hata.informationCollector?.call() ?? const <DiagnosticsNode>[]) {
          for (Object? nesne = bilgi.value; nesne is RenderObject; nesne = nesne.parent) {
            if (identical(nesne, govde)) return true;
          }
        }
        return false;
      }

      return hatalar.where(icinden).toList();
    }

    testWidgets('hesap özellikleri yokken (Firebase yok) giriş kartı çıkmaz', (tester) async {
      await menuyuAc(tester, kucuk);

      expect(find.text('Giriş yap ya da kayıt ol'), findsNothing);
    });

    testWidgets('oturum durumu gelmeden ne kart ne özet çizilir', (tester) async {
      await etkinlikKaydet(tester);
      final profil = StreamController<Kullanici?>();
      addTearDown(profil.close);
      await ac(tester, profil: profil.stream);

      expect(find.text('Giriş yap ya da kayıt ol'), findsNothing);
      expect(find.byType(IlerlemeOzeti), findsNothing);
    });

    testWidgets('girişsiz, hiç etkinlik yok: giriş kartı modüllerin üstünde; boş özet yer kaplamaz', (tester) async {
      final hatalar = await ac(tester, profil: Stream<Kullanici?>.value(null));

      expect(hatalar.where(yatayTasma), isEmpty);
      expect(icindenTasmalar(tester, hatalar, find.byType(IlkAdimlarKarti)), isEmpty);
      final kartYeri = tester.getRect(find.byType(IlkAdimlarKarti));
      expect(find.text('Giriş yap ya da kayıt ol'), findsOneWidget);
      expect(kartYeri.top, greaterThan(tester.getRect(find.text('Welcome, Guest')).bottom));
      expect(kartYeri.bottom, lessThanOrEqualTo(tester.getRect(find.text('Your Learning Modules')).top));
      // Boş özet çizilmez ve yer tutmaz: kartın hemen altında modül başlığı gelir.
      expect(find.text('İlerlemen'), findsNothing);
      expect(find.text('Your Learning Modules').hitTestable(), findsOneWidget);
      expect(tester.getRect(find.text('Your Learning Modules')).top - kartYeri.bottom, lessThan(1));
      // My Tutor kartı küçük ekranda kartla birlikte yine ilk ekrana sığar.
      expect(kart(tester, 'My\nTutor').bottom, lessThanOrEqualTo(kucuk.height));
    });

    testWidgets('giriş kartı kapatılınca kalkar ve menü yeniden açılınca gelmez', (tester) async {
      await ac(tester, profil: Stream<Kullanici?>.value(null));
      await tester.tap(find.byTooltip('Kartı kapat'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Giriş yap ya da kayıt ol'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await ac(tester, profil: Stream<Kullanici?>.value(null));
      expect(find.text('Giriş yap ya da kayıt ol'), findsNothing);
    });

    testWidgets('giriş kartının düğmesi My Tutor ekranını (giriş kapısını) açar', (tester) async {
      await ac(tester, profil: Stream<Kullanici?>.value(null));
      await tester.tap(find.text('Giriş yap ya da kayıt ol'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Eğitmenim'), findsOneWidget);
    });

    for (var tema = 0; tema < temaAdlari.length; tema++) {
      testWidgets('${temaAdlari[tema]}: girişsiz ve etkinlik varken kart ile özet 360x640 ekranda taşmaz', (tester) async {
        await etkinlikKaydet(tester);
        final hatalar = await ac(tester, profil: Stream<Kullanici?>.value(null), tema: tema);

        expect(hatalar.where(yatayTasma), isEmpty);
        expect(icindenTasmalar(tester, hatalar, find.byType(IlkAdimlarKarti)), isEmpty);
        expect(icindenTasmalar(tester, hatalar, find.byType(OzetBolumu)), isEmpty);
        expect(find.text('Giriş yap ya da kayıt ol'), findsOneWidget);
        expect(find.text('Test 8/10 · 1 okuma · 1 eşleştirme'), findsOneWidget);
        final ozet = tester.getRect(find.byType(IlerlemeOzeti));
        expect(ozet.top, greaterThanOrEqualTo(tester.getRect(find.byType(IlkAdimlarKarti)).bottom));
        expect(ozet.bottom, lessThan(tester.getRect(find.text('Your Learning Modules')).top));
        expect(ozet.left, greaterThanOrEqualTo(0));
        expect(ozet.right, lessThanOrEqualTo(kucuk.width));
      });
    }

    testWidgets('eğitmeni olan öğrenci: kart yok, özet var', (tester) async {
      await etkinlikKaydet(tester);
      final hatalar = await ac(tester, profil: Stream<Kullanici?>.value(ogrenci(egitmenId: 'e1')));

      expect(hatalar.where(yatayTasma), isEmpty);
      expect(icindenTasmalar(tester, hatalar, find.byType(OzetBolumu)), isEmpty);
      expect(tester.getSize(find.byType(IlkAdimlarKarti)).height, 0);
      expect(find.text('Test 8/10 · 1 okuma · 1 eşleştirme'), findsOneWidget);
    });

    testWidgets('eğitmensiz öğrenci, tek eğitmen: kart onu önerir ve profilini açar', (tester) async {
      var okuma = 0;
      await ac(
        tester,
        profil: Stream<Kullanici?>.value(ogrenci()),
        egitmenleriOku: () async {
          okuma++;
          return [hoca];
        },
      );

      expect(okuma, 1);
      await tester.tap(find.text('Ayşe Hoca adlı eğitmeni seç'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Eğitmen Profili'), findsOneWidget);
      expect(find.text('Bu eğitmeni seç'), findsOneWidget);
    });

    testWidgets('eğitmensiz öğrenci, birden çok eğitmen: kart My Tutor ekranını açar', (tester) async {
      final ikinci = Kullanici.belgeden('e2', {'ad': 'Mehmet Hoca', 'rol': rolEgitmen});
      await ac(tester, profil: Stream<Kullanici?>.value(ogrenci()), egitmenleriOku: () async => [hoca, ikinci]);

      await tester.tap(find.text('Eğitmenleri gör'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Eğitmenim'), findsOneWidget);
    });

    testWidgets('eğitmen hesabı: bilgi kartı çıkar, öğrenci özeti gösterilmez, 360x640 ekranda taşmaz', (tester) async {
      await etkinlikKaydet(tester);
      final hatalar = await ac(tester, profil: Stream<Kullanici?>.value(hoca));

      expect(hatalar.where(yatayTasma), isEmpty);
      expect(icindenTasmalar(tester, hatalar, find.byType(IlkAdimlarKarti)), isEmpty);
      expect(find.text('Eğitmen hesabın hazır'), findsOneWidget);
      expect(find.byType(IlerlemeOzeti), findsNothing);
      expect(find.text('Test 8/10 · 1 okuma · 1 eşleştirme'), findsNothing);

      await tester.tap(find.text('Tanıtımını yaz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Profilim'), findsOneWidget);
    });

    testWidgets('her profil olayında rol ilerleme servisine bildirilir; profil yokken bildirilmez', (tester) async {
      final servis = _SayanIlerlemeServisi();
      IlerlemeServisi.varsayilan = servis;
      final profil = StreamController<Kullanici?>();
      addTearDown(profil.close);
      await ac(tester, profil: profil.stream, egitmenleriOku: () async => []);
      expect(servis.roller, isEmpty);

      profil.add(ogrenci());
      await tester.pump();
      expect(servis.roller, [(uid: 'u1', rol: rolOgrenci)]);

      // Uygulama açıkken hesap konsoldan eğitmen yapılır: aynı akıştan gelen olay bildirilir.
      profil.add(Kullanici.belgeden('u1', {'ad': 'Deniz', 'rol': rolEgitmen}));
      await tester.pump();
      profil.add(Kullanici.belgeden('u1', {'ad': 'Deniz Y.', 'rol': rolEgitmen}));
      await tester.pump();
      expect(servis.roller, [
        (uid: 'u1', rol: rolOgrenci),
        (uid: 'u1', rol: rolEgitmen),
        (uid: 'u1', rol: rolEgitmen),
      ]);

      // Çıkış (profil yok) bildirilmez.
      profil.add(null);
      await tester.pump();
      expect(servis.roller, hasLength(3));
    });

    testWidgets('modülden ana menüye dönünce bekleyen ilerleme hemen gönderilir; açılışta gönderilmez', (tester) async {
      final servis = _SayanIlerlemeServisi();
      IlerlemeServisi.varsayilan = servis;
      await ac(tester, profil: Stream<Kullanici?>.value(ogrenci(egitmenId: 'e1')));
      expect(servis.simdiYazSayisi, 0);

      final NavigatorState gezgin = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(gezgin.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Alıştırma')))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(servis.simdiYazSayisi, 0, reason: 'modül açılırken gönderilmez');

      gezgin.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(servis.simdiYazSayisi, 1);
    });
  });
}
