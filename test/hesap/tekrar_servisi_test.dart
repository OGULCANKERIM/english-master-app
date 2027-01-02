import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/hesap/tekrar_servisi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DateTime simdi = DateTime(2027, 1, 20, 15);
  String? uid;

  TekrarServisi servisKur() =>
      TekrarServisi(uidOku: () => uid, saat: () => simdi);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    simdi = DateTime(2027, 1, 20, 15);
    uid = null;
  });

  test(
    'bilinemeyen kelime telefona yazılır ve yeni serviste geri gelir',
    () async {
      final servis = servisKur();
      servis.bilemedi('Apple');
      servis.bilemedi('pear');
      await servis.bosalt();
      expect(servis.deste.value.sayi, 2);

      final prefs = await SharedPreferences.getInstance();
      final kayit =
          jsonDecode(prefs.getString('zor_kelimeler_misafir')!) as Map;
      expect(kayit.keys, unorderedEquals(['apple', 'pear']));

      final yeni = servisKur();
      final deste = await yeni.yukle();
      expect(deste.icinde('apple'), isTrue);
      expect(deste.icinde('pear'), isTrue);
    },
  );

  test(
    'bilinen kelime ertesi gün bir üst kutuya çıkar; aynı gün çıkmaz',
    () async {
      final servis = servisKur();
      servis.bilemedi('apple');
      servis.bildi('apple');
      await servis.bosalt();
      expect(servis.deste.value.kayit('apple')!.kutu, 1);

      simdi = simdi.add(const Duration(days: 1));
      expect(servis.deste.value.tekrariGelenler(servis.bugun), ['apple']);
      servis.bildi('apple');
      await servis.bosalt();
      expect(servis.deste.value.kayit('apple')!.kutu, 2);
    },
  );

  test('destede olmayan kelime bilinince telefona yazılmaz', () async {
    final servis = servisKur();
    servis.bildi('apple');
    await servis.bosalt();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zor_kelimeler_misafir'), isNull);
  });

  test(
    'her hesabın destesi ayrıdır; çıkışta misafir destesine dönülür',
    () async {
      final servis = servisKur();
      servis.bilemedi('misafirin');
      await servis.bosalt();

      uid = 'o1';
      expect(
        (await servis.yukle()).bosMu,
        isTrue,
        reason: 'misafir destesi hesaba geçmez',
      );
      servis.bilemedi('ogrencinin');
      await servis.bosalt();

      uid = 'o2';
      expect((await servis.yukle()).bosMu, isTrue);

      uid = 'o1';
      expect((await servis.yukle()).icinde('ogrencinin'), isTrue);

      uid = null;
      final misafir = await servis.yukle();
      expect(misafir.icinde('misafirin'), isTrue);
      expect(misafir.icinde('ogrencinin'), isFalse);
    },
  );

  test(
    'bozuk kayıt boş deste sayılır; oturum okunamazsa misafir destesi kullanılır',
    () async {
      SharedPreferences.setMockInitialValues({
        'zor_kelimeler_misafir': '{bozuk',
      });
      final servis = TekrarServisi(
        uidOku: () => throw StateError('Firebase yok'),
        saat: () => simdi,
      );
      expect((await servis.yukle()).bosMu, isTrue);
      servis.bilemedi('apple');
      await servis.bosalt();
      expect(servis.deste.value.icinde('apple'), isTrue);
    },
  );
}
