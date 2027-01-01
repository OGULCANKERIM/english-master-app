import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/konusma_istemi.dart';
import 'package:yeni_english/core/temalar.dart';
import 'package:yeni_english/screens/speaking_modulu.dart';

/// Voice Studio dayanıklılık testleri: uzun sohbet, yarıda kapanan uygulama, arka plana geçiş.
/// Sesli okuma ve konuşma tanıma sahte kanallardır; Claude yerine sahte bir istemci yanıt verir.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final List<MethodCall> ttsCagrilari = [];
  const MethodChannel ttsKanali = MethodChannel('flutter_tts');
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // Claude'a giden isteklerin gövdeleri.
  final List<Map<String, dynamic>> istekler = [];

  setUp(() {
    ttsCagrilari.clear();
    istekler.clear();
    SharedPreferences.setMockInitialValues({});
    mesajci.setMockMethodCallHandler(ttsKanali, (cagri) async {
      ttsCagrilari.add(cagri);
      return cagri.method == 'getVoices' ? <dynamic>[] : 1;
    });
  });

  tearDown(() {
    mesajci.setMockMethodCallHandler(ttsKanali, null);
  });

  http.Response metinYaniti(String yazi) => http.Response.bytes(
        utf8.encode(jsonEncode({
          'content': [
            {'type': 'text', 'text': yazi}
          ]
        })),
        200,
        headers: {'content-type': 'application/json'},
      );

  /// Her isteğe [yanit] ile karşılık veren Claude; [yanit] isteğin sırasını (1, 2, ...) alır.
  ClaudeServisi sahteClaude([FutureOr<http.Response> Function(int sira)? yanit]) => ClaudeServisi(
        anahtar: 'test-anahtar',
        model: 'claude-haiku-5-5',
        istemci: MockClient((istek) async {
          istekler.add(jsonDecode(istek.body) as Map<String, dynamic>);
          return yanit == null ? metinYaniti('Reply ${istekler.length}.') : await yanit(istekler.length);
        }),
      );

  // Nova düğmesinin animasyonu hiç durmadığı için pumpAndSettle kullanılamaz.
  Future<void> bekle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> ekraniAc(WidgetTester tester, ClaudeServisi claude, {Size boyut = const Size(1080, 2400)}) async {
    tester.view.physicalSize = boyut;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppThemes.themes[1], home: KonusmaPratigiEkrani(claude: claude)));
    await bekle(tester);
  }

  Future<void> konuSec(WidgetTester tester, String konu) async {
    await tester.tap(find.text(konu));
    await bekle(tester);
  }

  Future<void> yazVeGonder(WidgetTester tester, String metin) async {
    await tester.enterText(find.byType(TextField), metin);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await bekle(tester);
  }

  /// [uzunluk] girişli (gizli başlatma mesajı dahil) kayıtlı bir sohbet.
  String kayitliSohbet(int uzunluk, {String konu = 'Party Stories'}) => jsonEncode([
        {
          'konu': konu,
          'mod': 'classic',
          'seviye': 'B1',
          'sistem': 'sistem',
          'mesajlar': <Map<String, String>>[],
          'gecmis': [
            for (var i = 0; i < uzunluk; i++) {'role': i.isEven ? 'user' : 'assistant', 'content': 'eski mesaj $i'},
          ],
        }
      ]);

  Future<void> kayitliSohbetiAc(WidgetTester tester, String konu) async {
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await bekle(tester);
    await tester.tap(find.text(konu));
    await bekle(tester);
  }

  group('Claude\'a giden geçmiş', () {
    testWidgets('uzun sohbette yalnızca son mesajlar gider; ilk mesaj user, roller sırayla', (tester) async {
      SharedPreferences.setMockInitialValues({'konusmaKayitlari': kayitliSohbet(60)});
      await ekraniAc(tester, sahteClaude());
      await kayitliSohbetiAc(tester, 'Party Stories');

      await yazVeGonder(tester, 'My new sentence.');

      final List<dynamic> giden = istekler.single['messages'] as List<dynamic>;
      expect(giden.length, lessThanOrEqualTo(gonderilenGecmisSiniri));
      expect(giden.first['role'], 'user');
      expect(giden.last, {'role': 'user', 'content': 'My new sentence.'});
      for (var i = 1; i < giden.length; i++) {
        expect(giden[i]['role'], isNot(giden[i - 1]['role']), reason: '$i. mesajın rolü öncekiyle aynı');
      }
      // Sohbetin en eski mesajları istekte yoktur.
      expect(giden.map((m) => m['content']), isNot(contains('eski mesaj 1')));
    });

    testWidgets('öğretmen yanıtı beklenirken ikinci mesaj gönderilemez', (tester) async {
      final Completer<http.Response> bekleyen = Completer<http.Response>();
      await ekraniAc(tester, sahteClaude((_) => bekleyen.future));
      await konuSec(tester, 'Small Talk');

      await yazVeGonder(tester, 'First message.');
      expect(istekler.length, 1);

      // Yanıt beklenirken kutuya yazılsa da gönder düğmesi çıkmaz, mikrofon dinlemeye geçmez.
      await tester.enterText(find.byType(TextField), 'Second message.');
      await tester.pump();
      expect(find.byIcon(Icons.send_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.mic_rounded));
      await bekle(tester);
      expect(find.byIcon(Icons.stop_rounded), findsNothing);
      expect(istekler.length, 1);

      bekleyen.complete(metinYaniti('Here I am.'));
      await bekle(tester);
      expect(find.text('Here I am.'), findsOneWidget);
      // Yanıt gelince yazılan mesaj gönderilebilir.
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });
  });
}
