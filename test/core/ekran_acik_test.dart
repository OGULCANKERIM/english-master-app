import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/ekran_acik.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mesajci = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => mesajci.setMockMethodCallHandler(ekranKanali, null));

  test('kanal adı Android tarafındakiyle aynıdır', () {
    // MainActivity.kt aynı adı dinler; biri değişirse öteki de değişmelidir.
    expect(ekranKanali.name, 'yeni_english/ekran');
  });

  test('acikTut yöntemini istenen değerle çağırır', () async {
    final List<MethodCall> cagrilar = [];
    mesajci.setMockMethodCallHandler(ekranKanali, (cagri) async {
      cagrilar.add(cagri);
      return null;
    });

    await ekraniAcikTut(true);
    await ekraniAcikTut(false);

    expect(cagrilar.map((c) => c.method), ['acikTut', 'acikTut']);
    expect(cagrilar.map((c) => c.arguments), [true, false]);
  });

  test('kanalın karşılığı yoksa (web, test) hata atmaz', () async {
    await expectLater(ekraniAcikTut(true), completes);
  });

  test('telefon hata verirse hata atmaz', () async {
    mesajci.setMockMethodCallHandler(ekranKanali, (cagri) async {
      throw PlatformException(code: 'hata', message: 'pencere yok');
    });

    await expectLater(ekraniAcikTut(true), completes);
  });
}
