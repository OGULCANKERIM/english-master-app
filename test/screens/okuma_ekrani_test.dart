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
import 'package:yeni_english/screens/reading_modulu.dart';

import 'sahte_konusma_tanima.dart';

/// Reading ekranının mikrofon akışı: sesli okuma ve konuşma tanıma eklentilerinin yerine
/// sahte kanallar, Claude'un yerine sahte bir HTTP istemcisi geçer.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const String metin = 'Hello there. How are you today?';
  final List<MethodCall> ttsCagrilari = [];
  final List<String> degerlendirilenler = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final kanal = SahteKonusmaKanali();

  http.Response yanit(String yazi) => http.Response.bytes(
        utf8.encode(jsonEncode({
          'content': [
            {'type': 'text', 'text': yazi}
          ]
        })),
        200,
        headers: {'content-type': 'application/json'},
      );

  // Metin isteğine okuma parçasını, değerlendirme isteğine puanı döndürür.
  ClaudeServisi sahteClaude() => ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          final String istem = (jsonDecode(istek.body)['messages'] as List).last['content'].toString();
          final okunan = RegExp(r'What I said: "(.*)"').firstMatch(istem);
          if (okunan == null) return yanit(metin);
          degerlendirilenler.add(okunan.group(1)!);
          return yanit('{"skor": 90, "geribildirim": "Great reading."}');
        }),
      );

  setUp(() {
    ttsCagrilari.clear();
    degerlendirilenler.clear();
    SharedPreferences.setMockInitialValues({});
    mesajci.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return cagri.method == 'getVoices' ? <dynamic>[] : 1;
    });
    kanal
      ..kurulumSonucu = true
      ..kur();
  });

  tearDown(() {
    mesajci.setMockMethodCallHandler(ttsKanali, null);
    kanal.kaldir();
  });

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, stt.SpeechToText tanima, {Object? anahtar}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: OkumaPratigiEkrani(key: ValueKey(anahtar), konusmaTanima: tanima, claude: sahteClaude()),
    ));
    await bekle(tester);
  }

  Future<void> ekraniKapat(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // Eklentinin "son sonuç" zamanlayıcısı (2 sn) bitsin.
    await tester.pump(const Duration(seconds: 3));
  }

  // Kartlar: tam metin (0), sonra cümleler (1, 2, ...).
  Finder mikrofon(int kart) => find.byIcon(Icons.mic_rounded).at(kart);

  testWidgets('metin gelince tam metin ve cümle kartları çizilir', (tester) async {
    await ekraniAc(tester, stt.SpeechToText.withMethodChannel());

    expect(find.text('FULL PASSAGE'), findsOneWidget);
    expect(find.text(metin), findsOneWidget);
    expect(find.text('Hello there.'), findsOneWidget);
    expect(find.text('How are you today?'), findsOneWidget);
    expect(find.byIcon(Icons.mic_rounded), findsNWidgets(3));
    await ekraniKapat(tester);
  });

  testWidgets('ekrana ikinci girişte de okuma puanlanır', (tester) async {
    // Uygulamada konuşma tanıma tek nesnedir; iki giriş de aynı nesneyi kullanır.
    final tanima = stt.SpeechToText.withMethodChannel();

    for (var giris = 1; giris <= 2; giris++) {
      degerlendirilenler.clear();
      await ekraniAc(tester, tanima, anahtar: giris);

      await tester.tap(mikrofon(1));
      await bekle(tester);
      expect(find.byIcon(Icons.stop_rounded), findsOneWidget, reason: '$giris. giriş');

      await kanal.durum('listening');
      await kanal.soz('hello there');
      await kanal.parcayiBitir('hello there');
      await bekle(tester);

      expect(degerlendirilenler, ['hello there'], reason: '$giris. giriş: okuma değerlendirilmedi');
      expect(find.text('90%'), findsOneWidget, reason: '$giris. giriş');
      expect(find.text('Great reading.'), findsOneWidget, reason: '$giris. giriş');

      await ekraniKapat(tester);
      expect(tanima.statusListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
      expect(tanima.errorListener, isNull, reason: 'kapanan ekran dinleyicisini bırakmalı');
    }
  });
}
