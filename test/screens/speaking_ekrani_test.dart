import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/dikte.dart';
import 'package:yeni_english/core/konusma_istemi.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/hocama_gonder.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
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
    // Varsayılan karakter (Classic Tutor) simgesi sağ üstte.
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(find.byIcon(Icons.sentiment_very_dissatisfied_rounded), findsNothing);
    // Öğrencilere uygun olmayan konu katalogda yok.
    expect(find.text('Modern Dating'), findsNothing);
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
    SharedPreferences.setMockInitialValues({'aiMode': 'coach', 'aiVoice': 'f_gb_elegant', 'speakingAutoSend': false});
    await ekraniAc(tester);

    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    expect(ttsCagrilari.where((c) => c.method == 'setPitch').last.arguments, 1.05);

    await konuSec(tester, 'Small Talk');
    expect(find.byIcon(Icons.edit_note_rounded), findsOneWidget);
  });

  testWidgets('kayıtlı karakter kaldırılmışsa (toxic, flirt) varsayılan karakterle açılır', (tester) async {
    for (final eski in ['toxic', 'flirt']) {
      SharedPreferences.setMockInitialValues({'aiMode': eski});
      ttsCagrilari.clear();
      await tester.pumpWidget(const SizedBox());
      await ekraniAc(tester);

      expect(find.byIcon(Icons.school_rounded), findsOneWidget, reason: eski);
      await konuSec(tester, 'Small Talk');
      expect(tester.takeException(), isNull, reason: eski);
      // Açılış cümlesi Classic Tutor'ın cümlelerinden biridir.
      final String acilis = okunanlar().single;
      expect(
        ['Hello. Let\'s improve', 'Welcome to today\'s lesson.', 'I am here to help you.'].any(acilis.startsWith),
        isTrue,
        reason: '$eski: $acilis',
      );
    }
  });

  testWidgets('ayar panelinde üç karakter ve beş ses var; karakter seçimi kaydedilir', (tester) async {
    await ekraniAc(tester);

    await tester.tap(find.byIcon(Icons.school_rounded));
    await bekle(tester);

    expect(find.text('AI Personality'), findsOneWidget);
    expect(find.text('AI Voice'), findsOneWidget);
    for (final ad in ['Funny Bestie', 'Classic Tutor', 'Life Coach']) {
      expect(find.text(ad), findsOneWidget);
    }
    // Öğrenciyle flört eden ve onu aşağılayan karakterler kaldırıldı.
    for (final ad in ['Toxic Teacher', 'Charming Partner']) {
      expect(find.text(ad), findsNothing);
    }
    for (final ad in ['Soft (US)', 'Elegant (British)', 'Deep Alpha (US)', 'Charming (British)', 'Tough (Aussie)']) {
      expect(find.text(ad), findsOneWidget);
    }
    expect(find.textContaining('Sexy'), findsNothing);

    await tester.tap(find.text('Life Coach'));
    await bekle(tester);
    expect((await SharedPreferences.getInstance()).getString('aiMode'), 'coach');
    // Konu ekranındayken karakter değiştirmek sohbet başlatmaz.
    expect(okunanlar(), isEmpty);
  });

  group('kayıtlı sohbet yeniden açılınca', () {
    // Claude'a giden isteklerin gövdeleri; yanıt hep aynı kısa cümledir.
    final List<Map<String, dynamic>> istekler = [];
    ClaudeServisi sahteClaude() => ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((istek) async {
            istekler.add(jsonDecode(istek.body) as Map<String, dynamic>);
            return http.Response.bytes(
              utf8.encode(jsonEncode({
                'content': [
                  {'type': 'text', 'text': 'Sounds good.'}
                ]
              })),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );

    String kayit({required String mod, required String sistem}) => jsonEncode([
          {
            'konu': 'Party Stories',
            'mod': mod,
            'seviye': 'B1',
            'sistem': sistem,
            'mesajlar': <Map<String, String>>[],
            'gecmis': [
              {'role': 'user', 'content': "Hi! Let's start our conversation about 'Party Stories'."},
              {'role': 'assistant', 'content': 'Tell me about a party.'},
              {'role': 'user', 'content': 'I went to a birthday party.'},
              {'role': 'assistant', 'content': 'Nice! Who was there?'},
            ],
          }
        ]);

    Future<void> sohbetiAcVeYaz(WidgetTester tester) async {
      istekler.clear();
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: sahteClaude())));
      await bekle(tester);

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.text('Party Stories'));
      await bekle(tester);
      expect(find.text('Nice! Who was there?'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'My friends.');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await bekle(tester);
      expect(find.text('Sounds good.'), findsOneWidget);
    }

    testWidgets('kaldırılan karakterin sohbeti varsayılan karakterin güncel metniyle sürer', (tester) async {
      const String eskiMetin = 'Öğrenciyle sürekli flört et, iltifatlar et ve sohbeti romantik bir havada tut.';
      SharedPreferences.setMockInitialValues({'aiMode': 'coach', 'konusmaKayitlari': kayit(mod: 'flirt', sistem: eskiMetin)});
      await sohbetiAcVeYaz(tester);

      final String sistem = istekler.single['system'] as String;
      expect(sistem, isNot(contains('flört et')));
      expect(sistem, contains('IELTS/TOEFL eğitmenisin'), reason: 'varsayılan karakter Classic Tutor olmalı');
      expect(sistem, contains('B1 seviyesinde'));
      expect(sistem, contains("Konu: 'Party Stories'"));
      expect(sistem, endsWith(konusmaGuvenlikKurali));
      // Geçmiş korunur: eski mesajlar ve yeni mesaj sırayla gider.
      expect((istekler.single['messages'] as List).length, 5);

      // Konu ekranına dönünce karakter simgesi varsayılan karakterinkidir.
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    });

    testWidgets('karakteri duran eski sohbet kendi metniyle sürer, güvenlik kuralı eklenir', (tester) async {
      const String eskiMetin = "Sen komik bir kankasın. Karşındaki kişi B1 seviyesinde. Konu: 'Party Stories'.";
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayit(mod: 'fun', sistem: eskiMetin)});
      await sohbetiAcVeYaz(tester);

      expect(istekler.single['system'], '$eskiMetin $konusmaGuvenlikKurali');
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      expect(find.byIcon(Icons.emoji_emotions_rounded), findsOneWidget);
    });

    testWidgets('yeni sohbetin sistem metni güvenlik kuralıyla biter', (tester) async {
      istekler.clear();
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: sahteClaude())));
      await bekle(tester);
      await konuSec(tester, 'Small Talk');

      await tester.enterText(find.byType(TextField), 'Hello.');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await bekle(tester);

      final String sistem = istekler.single['system'] as String;
      expect(sistem, startsWith('Sen profesyonel, sabırlı, kibar'));
      expect(sistem, endsWith(konusmaGuvenlikKurali));
    });
  });

  group('yapay zekâ hataları', () {
    http.Response metinYaniti(String yazi) => http.Response.bytes(
          utf8.encode(jsonEncode({
            'content': [
              {'type': 'text', 'text': yazi}
            ]
          })),
          200,
          headers: {'content-type': 'application/json'},
        );

    Future<void> sohbetiAc(WidgetTester tester, ClaudeServisi claude) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: claude)));
      await bekle(tester);
      await konuSec(tester, 'Small Talk');
    }

    ClaudeServisi tekYanit(http.Response yanit) =>
        ClaudeServisi(anahtar: 'test-anahtar', model: 'claude-haiku-5-5', istemci: MockClient((_) async => yanit));

    testWidgets('ipucu gelince "You can say:" penceresi açılır', (tester) async {
      await sohbetiAc(tester, tekYanit(metinYaniti('• I am fine.\n• Not bad.\n• Great, thanks.')));

      await tester.tap(find.byIcon(Icons.lightbulb_rounded));
      await bekle(tester);

      expect(find.text('You can say:'), findsOneWidget);
      expect(find.textContaining('• I am fine.'), findsOneWidget);
    });

    testWidgets('ipucu isteği güvenlik cümlesini taşır: romantik, cinsel ya da hakaret içeren öneri istenmez',
        (tester) async {
      final List<Map<String, dynamic>> istekler = [];
      await sohbetiAc(
        tester,
        ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((istek) async {
            istekler.add(jsonDecode(istek.body) as Map<String, dynamic>);
            return metinYaniti('• I am fine.');
          }),
        ),
      );
      istekler.clear();

      await tester.tap(find.byIcon(Icons.lightbulb_rounded));
      await bekle(tester);

      final String sistem = istekler.single['system'] as String;
      expect(sistem, contains(ipucuGuvenlikKurali));
      // Cümlenin kendisi zayıflatılırsa da test kırılsın.
      expect(ipucuGuvenlikKurali, contains('may be a minor'));
      expect(ipucuGuvenlikKurali, contains('never suggest romantic, sexual or insulting sentences'));
      expect(sistem, startsWith('You help an English learner at A2 level'));
    });

    testWidgets('ipucu alınamazsa pencere açılmaz, Türkçe uyarı çıkar', (tester) async {
      await sohbetiAc(
        tester,
        tekYanit(http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529)),
      );

      await tester.tap(find.byIcon(Icons.lightbulb_rounded));
      await bekle(tester);

      expect(find.text('You can say:'), findsNothing);
      expect(find.text('Got it!'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.textContaining('Overloaded'), findsNothing);
      // Düğme yeniden kullanılabilir.
      expect(find.byIcon(Icons.lightbulb_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('beklenmeyen hatada İngilizce metin yerine Türkçe genel mesaj çıkar', (tester) async {
      await sohbetiAc(tester, _BozukClaude());

      // İpucu: pencere yerine uyarı.
      await tester.tap(find.byIcon(Icons.lightbulb_rounded));
      await bekle(tester);
      expect(find.text('You can say:'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.genelHataMesaji), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await bekle(tester);
      expect(find.text(ClaudeServisi.genelHataMesaji), findsNothing);

      // Mesaj: hata balonu Türkçe; seslendirilmez.
      final int okunan = okunanlar().length;
      await tester.enterText(find.byType(TextField), 'Hello.');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await bekle(tester);
      expect(find.text(ClaudeServisi.genelHataMesaji), findsOneWidget);
      expect(find.textContaining('Connection problem'), findsNothing);
      expect(okunanlar().length, okunan);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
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

  // Sohbeti sahte konuşma tanıma kanalıyla açar (mikrofon akışını sınayan testler için).
  Future<void> sohbetiSahteKanallaAc(WidgetTester tester, SahteKonusmaKanali kanal) async {
    kanal.kur();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.themes[1],
      home: KonusmaPratigiEkrani(konusmaTanima: stt.SpeechToText.withMethodChannel()),
    ));
    await bekle(tester);
    await konuSec(tester, 'Small Talk');
  }

  String? dinlemeDili(SahteKonusmaKanali kanal) =>
      (kanal.cagrilar.lastWhere((c) => c.method == 'listen').arguments as Map)['localeId'] as String?;

  testWidgets('mikrofon: telefonda İngilizce yoksa telefonun diliyle değil en_US ile dinler', (tester) async {
    final kanal = SahteKonusmaKanali()..yereller = ['tr_TR:Türkçe'];
    await sohbetiSahteKanallaAc(tester, kanal);

    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);

    expect(kanal.sayi('listen'), 1);
    expect(dinlemeDili(kanal), 'en_US');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('mikrofon: telefonda yüklü İngilizce varsa onunla dinler', (tester) async {
    final kanal = SahteKonusmaKanali();
    await sohbetiSahteKanallaAc(tester, kanal);

    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);

    expect(dinlemeDili(kanal), 'en_GB');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('mikrofon: telefon dil listesini hiç vermezse 2 sn sonra en_US ile tek dinleme açılır', (tester) async {
    final kanal = SahteKonusmaKanali()..yerellerDonmez = true;
    await sohbetiSahteKanallaAc(tester, kanal);

    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);
    expect(kanal.sayi('listen'), 0, reason: 'dil listesi 2 sn beklenir');
    // Sabırsız ikinci dokunuş: dilsiz (telefonun diliyle) ikinci bir dinleme açmamalı.
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);
    expect(kanal.sayi('listen'), 0);

    await tester.pump(const Duration(milliseconds: 500));
    await bekle(tester);
    expect(kanal.sayi('listen'), 1);
    expect(dinlemeDili(kanal), 'en_US');
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  // Telefonda hata, parçanın "sonuçsuz bitti" bildiriminden SONRA gelir. Ekran o bildirimde
  // hemen kapanırsa hata kaybolur ve öğrenci yalnızca "Seni duyamadım" görür.
  for (final String kod in ['error_network', 'error_permission', 'error_language_unavailable']) {
    testWidgets('mikrofon: hiç söz tanınmadan gelen $kod kendi mesajını gösterir, "Seni duyamadım" demez', (tester) async {
      final kanal = SahteKonusmaKanali();
      await sohbetiSahteKanallaAc(tester, kanal);
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);

      await kanal.hata(kod);
      await bekle(tester);

      expect(find.widgetWithText(SnackBar, konusmaHatasiMesaji(kod)!), findsOneWidget);
      expect(find.text(konusmaHatasiMesaji('error_no_match')!), findsNothing);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }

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
      await kanal.soz('i like football');
      await kanal.parcayiBitir('i like football');
      await bekle(tester);
      expect(kanal.sayi('listen'), 2, reason: '$giris. giriş: dinleme sürmedi');
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '$giris. giriş');

      // İkinci parça boş geçer: dinleme kendiliğinden biter ve söylenen gönderilir.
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

  testWidgets('mikrofon: duraklayarak süren uzun konuşma yarıda kesilmez, susunca tek mesaj olarak gider', (tester) async {
    const List<String> cumleler = [
      'the sun is warm today',
      'birds sing in the tall trees',
      'we walk to the small park',
      'my friend brings a red ball',
      'we play until the evening',
      'then we go home happy',
    ];
    final kanal = SahteKonusmaKanali();
    await sohbetiSahteKanallaAc(tester, kanal);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);

    for (final String cumle in cumleler) {
      // Cümle 4 sn sürer; telefon yarım saniyede bir o ana kadar tanıdığını yollar.
      final List<String> kelimeler = cumle.split(' ');
      for (var adim = 1; adim <= 8; adim++) {
        await tester.pump(const Duration(milliseconds: 500));
        expect(kanal.dinliyor, isTrue, reason: 'öğrenci "$cumle" derken mikrofon kapanmamalı');
        await kanal.soz(kelimeler.take((kelimeler.length * adim / 8).ceil()).join(' '));
      }
      // 2,5 sn düşünme arası: telefon 1,5 sn sessizlikte parçayı kendiliğinden bitirir.
      await tester.pump(const Duration(milliseconds: 1500));
      await kanal.parcayiBitir(cumle);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '"$cumle" sonrasında dinleme sürmeli');
    }
    expect(kanal.sayi('stop'), 0, reason: 'konuşma sırasında dinleme hiç durdurulmamalı');
    expect(kanal.sayi('listen'), cumleler.length + 1);

    // Öğrenci sustu: son parçada 3 sn hiçbir şey duyulmayınca söylenen kendiliğinden gönderilir.
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.text('The${cumleler.join(' ').substring(3)}'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('mikrofon: telefon parçayı kendisi bitirmese de 3 sn susunca mesaj kendiliğinden gider', (tester) async {
    final kanal = SahteKonusmaKanali();
    await sohbetiSahteKanallaAc(tester, kanal);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);
    await kanal.soz('i like football');

    // 3 sn yeni söz gelmeyince ekran parçayı kapatır; söz vardı, dinleme yeni parçayla sürer.
    await tester.pump(const Duration(milliseconds: 2900));
    expect(kanal.sayi('stop'), 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(kanal.sayi('stop'), 1);
    await kanal.soz('i like football', son: true);
    await bekle(tester);
    expect(kanal.sayi('listen'), 2);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    // Yeni parçada da 3 sn hiçbir şey duyulmaz: dinleme biter, söylenen gönderilir.
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.text('I like football'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('mikrofon: telefon dinlemeyi başlatmazsa mikrofon açık görünüp kalmaz', (tester) async {
    final kanal = SahteKonusmaKanali()..dinlemeReddedilir = true;
    await sohbetiSahteKanallaAc(tester, kanal);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await bekle(tester);
    expect(find.byIcon(Icons.stop_rounded), findsNothing);
    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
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
  group('ilerleme kaydı', () {
    late IlerlemeServisi ilerleme;
    setUp(() => ilerleme = IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false));

    ClaudeServisi yanitlayanClaude() => ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((_) async => http.Response.bytes(
                utf8.encode(jsonEncode({
                  'content': [
                    {'type': 'text', 'text': 'Sounds good.'}
                  ]
                })),
                200,
                headers: {'content-type': 'application/json'},
              )),
        );

    Future<void> yazVeGonder(WidgetTester tester, String mesaj) async {
      await tester.enterText(find.byType(TextField), mesaj);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await bekle(tester);
    }

    testWidgets('yanıt alınan her mesaj bir tur, sohbetin ilk turu bir sohbet sayılır', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: yanitlayanClaude())),
      );
      await bekle(tester);
      await konuSec(tester, 'Small Talk');
      expect(ilerleme.ozet.value.bosMu, isTrue, reason: 'konu seçmek tek başına etkinlik sayılmaz');

      await yazVeGonder(tester, 'I like football.');
      expect(find.text('Sounds good.'), findsOneWidget);
      expect(ilerleme.ozet.value.konusmaSohbet, 1);
      expect(ilerleme.ozet.value.konusmaMesaj, 1);

      await yazVeGonder(tester, 'And tennis.');
      expect(ilerleme.ozet.value.konusmaSohbet, 1, reason: 'aynı sohbet yeniden sayılmaz');
      expect(ilerleme.ozet.value.konusmaMesaj, 2);
      expect(ilerleme.ozet.value.sonTur, 'konusma');
    });

    testWidgets('yanıt alınamayan mesaj sayılmaz', (tester) async {
      // Anahtar yok: istek gitmez, hata balonu gelir.
      await ekraniAc(tester);
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      expect(find.text(ClaudeServisi.anahtarYokMesaji), findsNWidgets(2));
      expect(ilerleme.ozet.value.bosMu, isTrue);
    });
  });

  group('eğitmenime gönder', () {
    late List<String> giden;
    late int hedefAramasi;
    Future<void> kaydet({required String ogrenciId, required String egitmenId, required String metin}) async {
      giden.add('$ogrenciId|$egitmenId|$metin');
    }

    HocaHedefiBulucu profille(Map<String, dynamic> veri, {String uid = 'o1'}) => () async {
          hedefAramasi++;
          return hocaHedefi(Kullanici.belgeden(uid, veri));
        };
    final ogrenci = <String, dynamic>{'rol': 'ogrenci', 'egitmenId': 'e1'};

    setUp(() {
      giden = [];
      hedefAramasi = 0;
      hocamaGonderBelleginiSifirla();
      IlerlemeServisi.varsayilan = IlerlemeServisi(uidOku: () => null, arkaPlaniIzle: false);
    });

    ClaudeServisi yanitlayanClaude() => ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((_) async => http.Response.bytes(
                utf8.encode(jsonEncode({
                  'content': [
                    {'type': 'text', 'text': 'Sounds good.'}
                  ]
                })),
                200,
                headers: {'content-type': 'application/json'},
              )),
        );

    Future<void> ac(
      WidgetTester tester, {
      HocaHedefiBulucu? hedefBul,
      bool anahtarVar = true,
      Size boyut = const Size(1080, 2400),
    }) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppThemes.themes[1],
        home: KonusmaPratigiEkrani(
          claude: anahtarVar ? yanitlayanClaude() : null,
          hocaHedefiBul: hedefBul,
          hocaGonderici: kaydet,
        ),
      ));
      await bekle(tester);
    }

    // Şerit çizilince ekranda iki gönder simgesi olur; yazı çubuğundaki en alttadır.
    Future<void> yazVeGonder(WidgetTester tester, String mesaj) async {
      await tester.enterText(find.byType(TextField), mesaj);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded).last);
      await bekle(tester);
    }

    final dugme = find.widgetWithText(OutlinedButton, 'Eğitmenime gönder');
    final gonderildi = find.widgetWithText(OutlinedButton, 'Eğitmenine gönderildi');

    testWidgets('giriş yokken (Firebase yok) tur konuşulsa da düğme çizilmez', (tester) async {
      await ac(tester);
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      expect(find.text('Sounds good.'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('eğitmen seçilmemişse ya da hesap eğitmense düğme çizilmez', (tester) async {
      final bulucular = [
        profille({'rol': 'ogrenci'}),
        profille({'rol': 'egitmen', 'egitmenId': 'e2'}, uid: 'e1'),
      ];
      for (final bulucu in bulucular) {
        await ac(tester, hedefBul: bulucu);
        await konuSec(tester, 'Small Talk');
        await yazVeGonder(tester, 'I like football.');
        expect(find.text('Sounds good.'), findsOneWidget);
        expect(find.byType(OutlinedButton), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await bekle(tester);
      }
      expect(hedefAramasi, 2);
      expect(giden, isEmpty);
    });

    testWidgets('tur konuşulmadan düğme çizilmez ve eğitmen aranmaz; yanıtsız mesaj tur sayılmaz', (tester) async {
      // Anahtar yok: istek gitmez, hata balonu gelir.
      await ac(tester, hedefBul: profille(ogrenci), anahtarVar: false);
      await konuSec(tester, 'Small Talk');
      expect(find.byType(OutlinedButton), findsNothing);
      expect(hedefAramasi, 0, reason: 'sohbet açılırken profil okunmaz');

      await yazVeGonder(tester, 'I like football.');
      expect(find.text(ClaudeServisi.anahtarYokMesaji), findsNWidgets(2));
      expect(find.byType(OutlinedButton), findsNothing);
      expect(hedefAramasi, 0);
    });

    testWidgets('onaydan sonra yalnızca konu, tur sayısı ve seviye gider; sohbet içeriği gitmez', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      expect(dugme, findsOneWidget);

      await tester.tap(dugme);
      await bekle(tester);
      const mesaj = "Voice Studio'da konuşma pratiği yaptım. Konu: Small Talk. 1 tur konuştum. Seviye: A2.";
      expect(find.text('Eğitmenine gönderilsin mi?'), findsOneWidget);
      expect(find.text(mesaj), findsOneWidget);
      expect(giden, isEmpty, reason: 'onaydan önce gönderilmez');

      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, ['o1|e1|$mesaj']);
      final String gidenKucuk = giden.single.toLowerCase();
      expect(gidenKucuk, isNot(contains('football')));
      expect(gidenKucuk, isNot(contains('sounds good')));
      expect(gidenKucuk, isNot(contains("let's talk")));

      // Aynı özet ikinci kez gönderilemez.
      expect(gonderildi, findsOneWidget);
      expect(tester.widget<OutlinedButton>(gonderildi).onPressed, isNull);
      await tester.tap(gonderildi, warnIfMissed: false);
      await bekle(tester);
      expect(giden, hasLength(1));
      await tester.pump(const Duration(seconds: 5));

      // Sohbet sürünce yeni tur sayısı yeni bir özettir.
      await yazVeGonder(tester, 'And tennis.');
      expect(gonderildi, findsNothing);
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden.last, "o1|e1|Voice Studio'da konuşma pratiği yaptım. Konu: Small Talk. 2 tur konuştum. Seviye: A2.");
      expect(hedefAramasi, 1, reason: 'eğitmen ekran başına bir kez aranır');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('konu ekranında şerit yoktur; yeni sohbet sıfır turla başlar', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      expect(dugme, findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      expect(find.text('Discovery'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);

      await konuSec(tester, 'Friendship Dynamics');
      expect(find.byType(OutlinedButton), findsNothing, reason: 'yeni sohbette henüz tur yok');
    });

    testWidgets('gönderilen sohbet yan menüden yeniden açılınca aynı özet yeniden gönderilemez', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, hasLength(1));
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await bekle(tester);
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.text('Small Talk')));
      await bekle(tester);

      expect(find.text('Topic:'), findsOneWidget);
      expect(gonderildi, findsOneWidget);
      expect(dugme, findsNothing);
      expect(giden, hasLength(1));
    });

    testWidgets('ekrandan çıkıp yeniden girince de gönderilen özet yeniden gönderilemez; yeni tur gönderilebilir',
        (tester) async {
      await ac(tester, hedefBul: profille(ogrenci));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I like football.');
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, hasLength(1));
      await tester.pump(const Duration(seconds: 5));

      // Ekran kapanır (ana menüye dönüş) ve yeniden açılır: kayıtlı sohbet telefondan yeni bir
      // nesne olarak okunur.
      await tester.pumpWidget(const SizedBox());
      await bekle(tester);
      await ac(tester, hedefBul: profille(ogrenci));
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.text('Small Talk')));
      await bekle(tester);

      expect(find.text('Topic:'), findsOneWidget);
      expect(gonderildi, findsOneWidget);
      expect(dugme, findsNothing);

      // Sohbet sürerse yeni tur sayısı yeni bir sonuçtur.
      await yazVeGonder(tester, 'And tennis.');
      expect(dugme, findsOneWidget);
      expect(gonderildi, findsNothing);
      expect(giden, hasLength(1));
    });

    testWidgets('önceki oturumdan kalan sohbet açılınca tur sayısı geçmişten hesaplanır', (tester) async {
      SharedPreferences.setMockInitialValues({
        'konusmaKayitlari': jsonEncode([
          {
            'konu': 'Party Stories',
            'mod': 'classic',
            'seviye': 'B1',
            'sistem': 'x',
            'mesajlar': <Map<String, String>>[],
            'gecmis': [
              {'role': 'user', 'content': "Hi! Let's start our conversation about 'Party Stories'."},
              {'role': 'assistant', 'content': 'Tell me about a party.'},
              {'role': 'user', 'content': 'I went to a birthday party.'},
              {'role': 'assistant', 'content': 'Nice! Who was there?'},
              {'role': 'user', 'content': 'My cousins.'},
              {'role': 'assistant', 'content': 'Great!'},
            ],
          }
        ]),
      });
      await ac(tester, hedefBul: profille(ogrenci));
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await bekle(tester);
      await tester.tap(find.text('Party Stories'));
      await bekle(tester);

      await tester.tap(dugme);
      await bekle(tester);
      const mesaj = "Voice Studio'da konuşma pratiği yaptım. Konu: Party Stories. 2 tur konuştum. Seviye: B1.";
      expect(find.text(mesaj), findsOneWidget);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, ['o1|e1|$mesaj']);
      expect(giden.single, isNot(contains('birthday')));
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('küçük ekranda (360x640) şerit taşmaz; başlık ve yazı çubuğu yerinde kalır', (tester) async {
      await ac(tester, hedefBul: profille(ogrenci), boyut: const Size(720, 1280));
      // Test yazı tipinde her harf kare olduğu için konu ekranının başlık satırı bu genişlikte
      // 0,8 piksel taşar (şeritten bağımsız); o bildirim burada alınır, sonrası sohbet ekranıdır.
      expect(tester.takeException(), isFlutterError);
      await konuSec(tester, 'Small Talk');
      expect(tester.takeException(), isNull);
      final double oncekiCubuk = tester.getRect(find.byType(TextField)).top;
      await yazVeGonder(tester, 'I like football.');
      expect(tester.takeException(), isNull);

      final kutu = tester.getRect(dugme);
      expect(kutu.left, greaterThanOrEqualTo(0));
      expect(kutu.right, lessThanOrEqualTo(360));
      // Şerit başlığın altında, mesaj listesinin üstündedir.
      expect(kutu.top, greaterThanOrEqualTo(tester.getRect(find.text('Small Talk')).bottom));
      expect(kutu.bottom, lessThanOrEqualTo(tester.getRect(find.byType(ListView)).top));
      // Yazı çubuğu yerinden oynamaz, mesaj listesine yer kalır.
      expect(tester.getRect(find.byType(TextField)).top, oncekiCubuk);
      expect(tester.getRect(find.byType(ListView)).height, greaterThan(250));

      await tester.tap(dugme);
      await bekle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Gönder'));
      await bekle(tester);
      expect(giden, hasLength(1));
      expect(tester.getRect(gonderildi).right, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('konular ve seans özeti', () {
    http.Response metinYaniti(String yazi) => http.Response.bytes(
          utf8.encode(jsonEncode({
            'content': [
              {'type': 'text', 'text': yazi}
            ]
          })),
          200,
          headers: {'content-type': 'application/json'},
        );

    final String ozetYaniti = jsonEncode({
      'hatalar': [
        {'yanlis': 'I goed home', 'dogru': 'I went home.', 'aciklama': '"go" düzensiz fiildir.'},
      ],
      'kelimeler': [
        {'ing': 'weekend', 'tr': 'hafta sonu'},
      ],
      'guclu_yon': 'Soru sordun.',
      'oneri': 'Geçmiş zamanı çalış.',
    });

    // Sohbet isteğine kısa yanıt, seans özeti isteğine [ozet] döner; istekleri toplar.
    ClaudeServisi ozetliClaude(List<Map<String, dynamic>> istekler, {String? ozet, http.Response? ozetHatasi}) => ClaudeServisi(
          anahtar: 'test-anahtar',
          model: 'claude-haiku-5-5',
          istemci: MockClient((istek) async {
            final govde = jsonDecode(istek.body) as Map<String, dynamic>;
            istekler.add(govde);
            if (govde['system'] == seansOzetiSistemi) return ozetHatasi ?? metinYaniti(ozet ?? ozetYaniti);
            return metinYaniti('Sounds good.');
          }),
        );

    Future<void> ac(WidgetTester tester, ClaudeServisi claude, {Size boyut = const Size(1080, 2400)}) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: claude)));
      await bekle(tester);
    }

    Future<void> yazVeGonder(WidgetTester tester, String mesaj) async {
      await tester.enterText(find.byType(TextField), mesaj);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await bekle(tester);
    }

    final ozetDugmesi = find.byKey(const ValueKey('seans-ozeti-dugmesi'));
    List<Map<String, dynamic>> ozetIstekleri(List<Map<String, dynamic>> istekler) =>
        istekler.where((i) => i['system'] == seansOzetiSistemi).toList();

    testWidgets('konu ekranının başında günlük durumlar kategorisi ve serbest konu kutusu vardır', (tester) async {
      await ekraniAc(tester);
      expect(find.text('🌱 Everyday Situations'), findsOneWidget);
      expect(find.text('Meeting Someone New'), findsOneWidget);
      expect(find.text('My Daily Routine'), findsOneWidget);
      expect(find.text('Kendi konunu yaz'), findsOneWidget);
      // Başlangıç kategorisi öteki kategorilerin üstündedir.
      expect(
        tester.getTopLeft(find.text('🌱 Everyday Situations')).dy,
        lessThan(tester.getTopLeft(find.text('🗣️ Social & Daily')).dy),
      );
    });

    testWidgets('günlük durum konusu seçilince sohbet o konuyla açılır', (tester) async {
      await ekraniAc(tester);
      await konuSec(tester, 'Meeting Someone New');
      expect(find.text('Topic:'), findsOneWidget);
      expect(find.textContaining("Let's talk about 'Meeting Someone New'."), findsOneWidget);
    });

    testWidgets('serbest konu: yazılan konu temizlenir ve sohbetin konusu olur', (tester) async {
      final istekler = <Map<String, dynamic>>[];
      await ac(tester, ozetliClaude(istekler));
      await tester.enterText(find.byKey(const ValueKey('serbest-konu')), '  My "favourite"   food  ');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('serbest-konu-basla')));
      await bekle(tester);

      expect(find.text('Discovery'), findsNothing);
      expect(find.text('My favourite food'), findsOneWidget);
      expect(find.textContaining("Let's talk about 'My favourite food'."), findsOneWidget);

      await yazVeGonder(tester, 'I like soup.');
      final String sistem = istekler.single['system'] as String;
      expect(sistem, contains("Konu: 'My favourite food'."));
      expect(sistem, endsWith(konusmaGuvenlikKurali), reason: 'serbest konuda da güvenlik kuralı geçerlidir');
      expect(sistem, contains(konusmaDuzeltmeKurali));
    });

    testWidgets('serbest konu: klavyedeki git tuşu da sohbeti başlatır', (tester) async {
      await ekraniAc(tester);
      await tester.enterText(find.byKey(const ValueKey('serbest-konu')), 'My pets');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await bekle(tester);
      expect(find.textContaining("Let's talk about 'My pets'."), findsOneWidget);
    });

    testWidgets('serbest konu: boş kutuyla sohbet başlamaz, ne yazılacağı söylenir', (tester) async {
      await ekraniAc(tester);
      await tester.enterText(find.byKey(const ValueKey('serbest-konu')), '  "" ');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('serbest-konu-basla')));
      await bekle(tester);
      expect(find.text('Discovery'), findsOneWidget);
      expect(find.textContaining('Önce konuşmak istediğin konuyu yaz'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('seans özeti düğmesi tur konuşulmadan görünmez', (tester) async {
      await ac(tester, ozetliClaude([]));
      await konuSec(tester, 'Small Talk');
      expect(ozetDugmesi, findsNothing);
      await yazVeGonder(tester, 'I goed home.');
      expect(ozetDugmesi, findsOneWidget);
    });

    testWidgets('seans özeti: düzeltme, kelime, güçlü yön ve öneri gösterilir; A2 için başlıklar Türkçedir', (tester) async {
      final istekler = <Map<String, dynamic>>[];
      await ac(tester, ozetliClaude(istekler));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed home.');
      final int okunan = okunanlar().length;

      await tester.tap(ozetDugmesi);
      await bekle(tester);

      expect(find.text('Seans özeti'), findsOneWidget);
      expect(find.text('Düzeltmeler'), findsOneWidget);
      expect(find.text('✗ I goed home'), findsOneWidget);
      expect(find.text('✓ I went home.'), findsOneWidget);
      expect(find.text('"go" düzensiz fiildir.'), findsOneWidget);
      expect(find.text('weekend = hafta sonu'), findsOneWidget);
      expect(find.text('Soru sordun.'), findsOneWidget);
      expect(find.text('Geçmiş zamanı çalış.'), findsOneWidget);
      expect(okunanlar().length, okunan, reason: 'özet seslendirilmez');

      final ozetIstegi = ozetIstekleri(istekler).single;
      expect(ozetIstegi['max_tokens'], ClaudeServisi.seansOzetiTokenSiniri);
      final String istem = (ozetIstegi['messages'] as List).single['content'].toString();
      expect(istem, contains('Student: I goed home.'));
      expect(istem, contains('Teacher: Sounds good.'));
      expect(istem, contains('in Turkish'));
      expect(istem, contains("about 'Small Talk'"));
      // Özet ilerlemeye tur olarak yazılmaz ve sohbete mesaj eklemez.
      expect(find.text('Sounds good.'), findsOneWidget);
    });

    testWidgets('sohbet ilerlemediyse özet yeniden istenmez; yeni turdan sonra yeniden istenir', (tester) async {
      final istekler = <Map<String, dynamic>>[];
      await ac(tester, ozetliClaude(istekler));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed home.');

      await tester.tap(ozetDugmesi);
      await bekle(tester);
      await tester.tap(find.text('Tamam'));
      await bekle(tester);
      await tester.tap(ozetDugmesi);
      await bekle(tester);
      expect(find.text('Seans özeti'), findsOneWidget);
      expect(ozetIstekleri(istekler), hasLength(1), reason: 'aynı sohbet için ikinci ücretli istek gitmez');
      await tester.tap(find.text('Tamam'));
      await bekle(tester);

      await yazVeGonder(tester, 'Then I sleeped.');
      await tester.tap(ozetDugmesi);
      await bekle(tester);
      expect(ozetIstekleri(istekler), hasLength(2));
    });

    testWidgets('hata bulunmayan özet bunu söyler; B1 için başlıklar İngilizcedir', (tester) async {
      SharedPreferences.setMockInitialValues({'userLevel': 'B1'});
      final istekler = <Map<String, dynamic>>[];
      await ac(
        tester,
        ozetliClaude(istekler, ozet: jsonEncode({'hatalar': [], 'kelimeler': [], 'guclu_yon': 'Clear sentences.', 'oneri': ''})),
      );
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I went home.');
      await tester.tap(ozetDugmesi);
      await bekle(tester);

      expect(find.text('Session feedback'), findsOneWidget);
      expect(find.text('No important mistakes in this conversation.'), findsOneWidget);
      expect(find.text('Clear sentences.'), findsOneWidget);
      expect(find.text('Useful words'), findsNothing);
      expect(find.text('Next step'), findsNothing);
      final String istem = (ozetIstekleri(istekler).single['messages'] as List).single['content'].toString();
      expect(istem, isNot(contains('in Turkish')));
    });

    testWidgets('özet alınamazsa sayfa açılmaz, Türkçe uyarı çıkar ve düğme yeniden kullanılabilir', (tester) async {
      final istekler = <Map<String, dynamic>>[];
      await ac(
        tester,
        ozetliClaude(
          istekler,
          ozetHatasi: http.Response('{"error": {"type": "overloaded_error", "message": "Overloaded"}}', 529),
        ),
      );
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed home.');
      await tester.tap(ozetDugmesi);
      await bekle(tester);

      expect(find.text('Seans özeti'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.servisYogunMesaji), findsOneWidget);
      expect(find.textContaining('Overloaded'), findsNothing);
      expect(ozetDugmesi, findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('beklenen alanları taşımayan yanıt özet gibi gösterilmez', (tester) async {
      await ac(tester, ozetliClaude([], ozet: '{"baska": 1}'));
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed home.');
      await tester.tap(ozetDugmesi);
      await bekle(tester);
      expect(find.text('Seans özeti'), findsNothing);
      expect(find.widgetWithText(SnackBar, ClaudeServisi.beklenmedikYanitMesaji), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('küçük ekranda (360x640) başlıktaki özet düğmesi ve özet sayfası taşmaz', (tester) async {
      await ac(tester, ozetliClaude([]), boyut: const Size(720, 1280));
      // Konu ekranının başlık satırı test yazı tipiyle bu genişlikte 0,8 piksel taşar (eskiden beri,
      // bu değişiklikten bağımsız); o bildirim burada alınır, sonrası sohbet ekranıdır.
      expect(tester.takeException(), isFlutterError);
      await konuSec(tester, 'Small Talk');
      await yazVeGonder(tester, 'I goed home.');
      expect(tester.takeException(), isNull);
      expect(tester.getRect(ozetDugmesi).right, lessThanOrEqualTo(360));
      await tester.tap(ozetDugmesi);
      await bekle(tester);
      expect(find.text('Seans özeti'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Claude servisinin kendi hatası ([ClaudeHatasi]) dışında bir şey fırlatan servis.
class _BozukClaude extends ClaudeServisi {
  _BozukClaude() : super(anahtar: 'test-anahtar', model: 'claude-haiku-5-5');

  @override
  Future<ClaudeYaniti> gonder({
    required String sistem,
    required List<Map<String, dynamic>> mesajlar,
    int maxTokens = 4096,
  }) async {
    throw StateError('beklenmeyen');
  }
}
