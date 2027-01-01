import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yeni_english/hesap/giris_ekrani.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/profil_ekrani.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Testte internet yok; yazı tipi indirmeye çalışılmasın.
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> goster(WidgetTester tester, Widget govde) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: govde)));

  group('HesapDugmesi', () {
    testWidgets('etiketi gösterir ve basınca çağrılır', (tester) async {
      var basildi = 0;
      await goster(tester, HesapDugmesi(etiket: 'Giriş Yap', ikon: Icons.login, onPressed: () => basildi++));

      expect(find.text('Giriş Yap'), findsOneWidget);
      expect(find.byIcon(Icons.login), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
      await tester.tap(find.text('Giriş Yap'));
      expect(basildi, 1);
    });

    testWidgets('meşgulken etiket yerine gösterge çıkar ve basılamaz', (tester) async {
      var basildi = 0;
      await goster(tester, HesapDugmesi(etiket: 'Kaydet', mesgul: true, onPressed: () => basildi++));

      expect(find.text('Kaydet'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
      expect(basildi, 0);
      expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);
    });

    testWidgets('ikincil düğme çerçeveli çizilir', (tester) async {
      await goster(tester, HesapDugmesi(etiket: 'Vazgeç', ikincil: true, onPressed: () {}));
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
    });
  });

  testWidgets('HesapAvatari verilen harfi gösterir', (tester) async {
    await goster(tester, const HesapAvatari(harf: 'D', boyut: 80));
    expect(find.text('D'), findsOneWidget);
    expect(tester.getSize(find.byType(Container).first), const Size(80, 80));
  });

  testWidgets('HesapAvatari emojiyle başlayan adın baş harfini hatasız çizer', (tester) async {
    // Yarım emoji (bozuk UTF-16) metin çiziminde "string is not well-formed UTF-16" hatası verir.
    for (final ad in ['🌸Ayşe', '🌸', '🇹🇷 Deniz']) {
      final harf = Kullanici.belgeden('u', {'ad': ad}).basHarf;
      await goster(tester, HesapAvatari(key: ValueKey(ad), harf: harf));
      expect(tester.takeException(), isNull, reason: ad);
      expect(find.text(harf), findsOneWidget);
    }
  });

  testWidgets('HesapBilgi mesajı, simgeyi ve düğmeleri gösterir', (tester) async {
    await goster(
      tester,
      HesapBilgi(
        ikon: Icons.cloud_off_rounded,
        mesaj: 'Bağlantı yok',
        dugmeler: [HesapDugmesi(etiket: 'Tekrar dene', onPressed: () {})],
      ),
    );
    expect(find.text('Bağlantı yok'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  group('HesapSayfasi', () {
    testWidgets('başlığı ve içeriği gösterir; geri dönülecek sayfa yoksa geri düğmesi yoktur', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HesapSayfasi(baslik: 'Profilim', child: Text('içerik'))));
      expect(find.text('Profilim'), findsOneWidget);
      expect(find.text('içerik'), findsOneWidget);
      expect(find.byTooltip('Geri'), findsNothing);
    });

    testWidgets('başka sayfadan açıldıysa geri düğmesi önceki sayfaya döner', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HesapSayfasi(baslik: 'Eğitmenim', child: SizedBox())),
            ),
            child: const Text('aç'),
          ),
        ),
      ));
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      expect(find.text('Eğitmenim'), findsOneWidget);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('Eğitmenim'), findsNothing);
      expect(find.text('aç'), findsOneWidget);
    });
  });

  group('Firebase başlatılmamışken (ör. web önizlemesi)', () {
    const uyari = 'Hesap özellikleri bu platformda kullanılamıyor.\nAndroid uygulamasında deneyebilirsin.';

    testWidgets('HesapKapisi içeriği kurmaz, bilgi mesajı gösterir', (tester) async {
      var kuruldu = false;
      await tester.pumpWidget(MaterialApp(
        home: HesapKapisi(
          baslik: 'Eğitmenim',
          icerik: (context, kullanici) {
            kuruldu = true;
            return const SizedBox();
          },
        ),
      ));
      await tester.pump();

      expect(find.text('Eğitmenim'), findsOneWidget);
      expect(find.text(uyari), findsOneWidget);
      expect(kuruldu, isFalse);
    });

    testWidgets('Profil ekranı çökmeden aynı mesajı gösterir', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ProfilEkrani()));
      await tester.pump();

      expect(find.text('Profilim'), findsOneWidget);
      expect(find.text(uyari), findsOneWidget);
    });
  });
}
