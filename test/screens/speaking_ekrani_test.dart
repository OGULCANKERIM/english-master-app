import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/speaking_modulu.dart';

import 'sahte_konusma_tanima.dart';

/// Voice Studio ekranı için koruyucu testler: ekran parçalara bölünürken davranışın
/// değişmediğini gösterir. Sesli okuma ve konuşma tanıma eklentilerinin yerine sahte
/// kanallar geçer; Claude anahtarı testte yoktur, bu yüzden ağ isteği yapılmaz.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final List<MethodCall> ttsCagrilari = [];
  final List<MethodCall> sttCagrilari = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');
  const MethodChannel sttKanali = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    ttsCagrilari.clear();
    sttCagrilari.clear();
    SharedPreferences.setMockInitialValues({});
    mesajci.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return cagri.method == 'getVoices' ? <dynamic>[] : 1;
    });
    mesajci.setMockMethodCallHandler(sttKanali, (cagri) async {
      sttCagrilari.add(cagri);
      return null;
    });
  });

  tearDown(() {
    mesajci.setMockMethodCallHandler(ttsKanali, null);
    mesajci.setMockMethodCallHandler(sttKanali, null);
  });

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz;
  // bekleyen işler ve geçiş animasyonları için sabit bir süre ilerletilir.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, {int tema = 1}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[tema], home: const KonusmaPratigiEkrani()));
    await bekle(tester);
  }

  Future<void> konuSec(WidgetTester tester, String konu) async {
    await tester.tap(find.text(konu));
    await bekle(tester);
  }

  Iterable<String> okunanlar() =>
      ttsCagrilari.where((c) => c.method == 'speak').map((c) => c.arguments.toString());

  testWidgets('konu ekranı: başlık, kategoriler, konular ve Nova düğmesi', (tester) async {
    await ekraniAc(tester);

    expect(find.text('Discovery'), findsOneWidget);
    expect(find.text('🗣️ Social & Daily'), findsOneWidget);
    expect(find.text('🎭 Fun & Entertainment'), findsOneWidget);
    expect(find.text('Small Talk'), findsOneWidget);
    expect(find.text('Friendship Dynamics'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    // Varsayılan karakter (Toxic Teacher) simgesi sağ üstte.
    expect(find.byIcon(Icons.sentiment_very_dissatisfied_rounded), findsOneWidget);
  });

  testWidgets('varsayılan ses profili (Deep Alpha) açılışta uygulanır', (tester) async {
    await ekraniAc(tester);
    expect(ttsCagrilari.where((c) => c.method == 'setPitch').last.arguments, 0.65);
    expect(ttsCagrilari.where((c) => c.method == 'setSpeechRate').last.arguments, 0.40);
    // Cihazda ses bulunamadıysa dil en-US'e ayarlanır.
    expect(ttsCagrilari.where((c) => c.method == 'setLanguage').last.arguments, 'en-US');
  });

  testWidgets('konu seçilince sohbet açılır: konu, seviye, açılış cümlesi ve yazı çubuğu', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');

    expect(find.text('Discovery'), findsNothing);
    expect(find.text('Topic:'), findsOneWidget);
    expect(find.text('Small Talk'), findsOneWidget);
    expect(find.text('A2'), findsOneWidget);
    // Açılış cümlesi karakterin cümlelerinden biridir ve konuyu anar.
    final acilis = find.textContaining("Let's talk about 'Small Talk'.");
    expect(acilis, findsOneWidget);
    expect(okunanlar().single, tester.widget<Text>(acilis).data);
    expect(find.text('Translate'), findsOneWidget);
    expect(find.text('Tap the mic and speak, or type here'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    // Sohbet açıkken Nova düğmesi gizlenir.
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('anahtar yokken uyarı balonu çıkar; çevrilmez ve seslendirilmez', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');

    expect(find.text(ClaudeServisi.anahtarYokMesaji), findsOneWidget);
    // Yalnızca öğretmenin cümlesinde Translate düğmesi var, uyarı balonunda yok.
    expect(find.text('Translate'), findsOneWidget);
    expect(okunanlar().length, 1);
  });

  testWidgets('yazılan mesaj gönderilir, kutu boşalır; anahtar yoksa hata balonu gelir', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');
    expect(find.byIcon(Icons.send_rounded), findsNothing);

    await tester.enterText(find.byType(TextField), '  I like football.  ');
    await tester.pump();
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.send_rounded));
    await bekle(tester);

    expect(find.text('I like football.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text(ClaudeServisi.anahtarYokMesaji), findsNWidgets(2));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('geri oku konu ekranına döner ve öğretmeni susturur', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');
    ttsCagrilari.clear();

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await bekle(tester);

    expect(find.text('Discovery'), findsOneWidget);
    expect(ttsCagrilari.map((c) => c.method), contains('stop'));
  });

  testWidgets('telefonun geri tuşu sohbetten çıkmaz, konu ekranına döner', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');

    await tester.binding.handlePopRoute();
    await bekle(tester);

    expect(find.text('Discovery'), findsOneWidget);
    expect(find.byType(KonusmaPratigiEkrani), findsOneWidget);
  });

  testWidgets('seviye menüsünden seçim yeni sohbet başlatır', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');

    await tester.tap(find.text('A2'));
    await bekle(tester);
    expect(find.text('Level C1'), findsOneWidget);
    await tester.tap(find.text('Level C1'));
    await bekle(tester);

    expect(find.text('C1'), findsOneWidget);
    expect(find.textContaining("Let's talk about 'Small Talk'."), findsOneWidget);
    expect(okunanlar().length, 2);
  });

  testWidgets('otomatik gönder düğmesi ayarı değiştirir ve kaydeder', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');
    expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bolt_rounded));
    await tester.pump();

    expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
    expect(find.textContaining('Otomatik gönder kapalı'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect((await SharedPreferences.getInstance()).getBool('speakingAutoSend'), isFalse);
  });

  testWidgets('kayıtlı tercihler açılışta yüklenir (karakter, otomatik gönder)', (tester) async {
    SharedPreferences.setMockInitialValues({'aiMode': 'classic', 'aiVoice': 'f_gb_elegant', 'speakingAutoSend': false});
    await ekraniAc(tester);

    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(ttsCagrilari.where((c) => c.method == 'setPitch').last.arguments, 1.05);

    await konuSec(tester, 'Small Talk');
    expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
  });

  testWidgets('ayar panelinde beş karakter ve beş ses var; karakter seçimi kaydedilir', (tester) async {
    await ekraniAc(tester);

    await tester.tap(find.byIcon(Icons.sentiment_very_dissatisfied_rounded));
    await bekle(tester);

    expect(find.text('AI Personality'), findsOneWidget);
    expect(find.text('AI Voice'), findsOneWidget);
    for (final ad in ['Toxic Teacher', 'Charming Partner', 'Funny Bestie', 'Classic Tutor', 'Life Coach']) {
      expect(find.text(ad), findsOneWidget);
    }
    for (final ad in ['Soft & Sexy (US)', 'Elegant (British)', 'Deep Alpha (US)', 'Charming (British)', 'Tough (Aussie)']) {
      expect(find.text(ad), findsOneWidget);
    }

    await tester.tap(find.text('Classic Tutor'));
    await bekle(tester);
    expect((await SharedPreferences.getInstance()).getString('aiMode'), 'classic');
    // Konu ekranındayken karakter değiştirmek sohbet başlatmaz.
    expect(okunanlar(), isEmpty);
  });

  testWidgets('yan menü: kayıtlı sohbet yokken boş durum ve Topic Library', (tester) async {
    await ekraniAc(tester);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await bekle(tester);

    expect(find.text('Topic Library'), findsOneWidget);
    expect(find.text('No past conversations'), findsOneWidget);
  });

  testWidgets('mikrofon: konuşma tanıma kurulamazsa uyarı verir, dinlemeye geçmez', (tester) async {
    await ekraniAc(tester);
    await konuSec(tester, 'Small Talk');

    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(sttCagrilari.map((c) => c.method), contains('initialize'));
    expect(find.textContaining('Mikrofon'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('ekrana ikinci girişte de sessizlik dinlemeyi bitirir ve söylenen gönderilir', (tester) async {
    // Uygulamada konuşma tanıma tek nesnedir; iki giriş de aynı nesneyi kullanır.
    final tanima = stt.SpeechToText.withMethodChannel();
    final kanal = SahteKonusmaKanali()..kur();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (var giris = 1; giris <= 2; giris++) {
      kanal.cagrilar.clear();
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[1],
        home: KonusmaPratigiEkrani(key: ValueKey(giris), konusmaTanima: tanima),
      ));
      await bekle(tester);
      await konuSec(tester, 'Small Talk');

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);
      expect(kanal.sayi('listen'), 1, reason: '$giris. giriş');
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '$giris. giriş');

      // Öğrenci konuşur, telefon kısa sessizlikte parçayı bitirir: dinleme yeni parçayla sürer.
      await kanal.durum('listening');
      await kanal.soz('i like football');
      await kanal.parcayiBitir('i like football');
      await bekle(tester);
      expect(kanal.sayi('listen'), 2, reason: '$giris. giriş: dinleme sürmedi');
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '$giris. giriş');

      // İkinci parça boş geçer: dinleme kendiliğinden biter ve söylenen gönderilir.
      await kanal.durum('listening');
      await kanal.hata('error_speech_timeout');
      await bekle(tester);
      expect(kanal.sayi('stop'), 1, reason: '$giris. giriş: dinleme bitmedi');
      expect(find.byIcon(Icons.stop_rounded), findsNothing, reason: '$giris. giriş');
      expect(find.text('I like football'), findsOneWidget, reason: '$giris. giriş');

      // Eklentinin "son sonuç" zamanlayıcısı (2 sn) ve uyarılar bitsin, sonra ekran kapansın.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
      expect(tanima.statusListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
      expect(tanima.errorListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
    }
  });

  testWidgets('beş temada da konu ve sohbet ekranı taşma olmadan çizilir', (tester) async {
    for (var tema = 0; tema < AppThemes.themes.length; tema++) {
      await ekraniAc(tester, tema: tema);
      await konuSec(tester, 'Small Talk');
      expect(find.text('Topic:'), findsOneWidget, reason: temaAdlari[tema]);
      expect(tester.takeException(), isNull, reason: temaAdlari[tema]);
      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
    }
  });
}
