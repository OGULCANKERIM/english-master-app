import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/hesap/mesaj_rozeti.dart';
import 'package:yeni_english/hesap/sohbet_ekrani.dart';

void main() {
  // Değer önce akıştan widget'a ulaşır, sonraki karede çizilir.
  Future<void> yayinla(WidgetTester tester, StreamController<int> akis, int deger) async {
    akis.add(deger);
    await tester.pump();
    await tester.pump();
  }

  group('okunmamisRozetMetni', () {
    test('okunmamış yoksa boş döner', () {
      expect(okunmamisRozetMetni(0), '');
      expect(okunmamisRozetMetni(-3), '');
    });

    test('1 ile 99 arasında sayının kendisini yazar', () {
      expect(okunmamisRozetMetni(1), '1');
      expect(okunmamisRozetMetni(42), '42');
      expect(okunmamisRozetMetni(99), '99');
    });

    test('99 üstünde "99+" yazar', () {
      expect(okunmamisRozetMetni(100), '99+');
      expect(okunmamisRozetMetni(2500), '99+');
    });
  });

  group('mesajRozetiEtiketi', () {
    test('okunmamış yoksa yalnızca "Mesajlar" der', () {
      expect(mesajRozetiEtiketi(0), 'Mesajlar');
      expect(mesajRozetiEtiketi(-1), 'Mesajlar');
    });

    test('okunmamış varsa gerçek sayıyı söyler (99 üstünde de)', () {
      expect(mesajRozetiEtiketi(1), '1 okunmamış mesaj');
      expect(mesajRozetiEtiketi(3), '3 okunmamış mesaj');
      expect(mesajRozetiEtiketi(120), '120 okunmamış mesaj');
    });
  });

  group('MesajRozeti', () {
    Future<void> goster(WidgetTester tester, Stream<int> sayi, {VoidCallback? onTap}) => tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Center(child: MesajRozeti(sayi: sayi, onTap: onTap ?? () {}))),
          ),
        );

    // Düğmenin içindeki tek yazı rozetteki sayıdır.
    bool rozetGorunuyor(WidgetTester tester) =>
        find.descendant(of: find.byType(MesajRozeti), matching: find.byType(Text)).evaluate().isNotEmpty;

    testWidgets('sayı 0 iken sade ikon görünür, etiket "Mesajlar" olur', (tester) async {
      final tutamac = tester.ensureSemantics();
      await goster(tester, Stream<int>.value(0));
      await tester.pump();

      expect(find.byIcon(Icons.forum_rounded), findsOneWidget);
      expect(rozetGorunuyor(tester), isFalse);
      expect(find.byTooltip('Mesajlar'), findsOneWidget);
      expect(find.bySemanticsLabel('Mesajlar'), findsOneWidget);
      tutamac.dispose();
    });

    testWidgets('akış henüz değer vermediyse de sade ikon görünür', (tester) async {
      final akis = StreamController<int>();
      addTearDown(akis.close);
      await goster(tester, akis.stream);

      expect(find.byIcon(Icons.forum_rounded), findsOneWidget);
      expect(rozetGorunuyor(tester), isFalse);
      expect(find.byTooltip('Mesajlar'), findsOneWidget);
    });

    testWidgets('okunmamış sayısını yazar ve sayı değişince güncellenir', (tester) async {
      final tutamac = tester.ensureSemantics();
      final akis = StreamController<int>();
      addTearDown(akis.close);
      await goster(tester, akis.stream);

      await yayinla(tester, akis, 3);
      expect(rozetGorunuyor(tester), isTrue);
      expect(find.text('3'), findsOneWidget);
      expect(find.byTooltip('3 okunmamış mesaj'), findsOneWidget);
      expect(find.bySemanticsLabel('3 okunmamış mesaj'), findsOneWidget);

      // Rozet düğmenin sağ üst köşesinde durur; uzayınca sola büyür, sağa taşmaz.
      final dugme = tester.getRect(find.byType(MesajRozeti));
      final tekHane = tester.getRect(find.text('3'));
      expect(tekHane.center.dx, greaterThan(dugme.center.dx));
      expect(tekHane.center.dy, lessThan(dugme.center.dy));

      await yayinla(tester, akis, 120);
      expect(find.text('99+'), findsOneWidget);
      expect(find.text('3'), findsNothing);
      expect(find.byTooltip('120 okunmamış mesaj'), findsOneWidget);
      expect(tester.getRect(find.text('99+')).right, lessThanOrEqualTo(dugme.right + 4));

      await yayinla(tester, akis, 0);
      expect(rozetGorunuyor(tester), isFalse);
      expect(find.byTooltip('Mesajlar'), findsOneWidget);
      tutamac.dispose();
    });

    testWidgets('akış hata verirse çökmez, sade ikon kalır', (tester) async {
      await goster(tester, Stream<int>.error(StateError('bağlantı yok')));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.forum_rounded), findsOneWidget);
      expect(rozetGorunuyor(tester), isFalse);
    });

    testWidgets('dokununca onTap çağrılır', (tester) async {
      var basildi = 0;
      await goster(tester, Stream<int>.value(5), onTap: () => basildi++);
      await tester.pump();

      await tester.tap(find.byType(MesajRozeti));
      expect(basildi, 1);
    });
  });

  group('OkunmamisNoktasi', () {
    Future<void> goster(WidgetTester tester, Stream<int> sayi) =>
        tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: OkunmamisNoktasi(sayi: sayi)))));

    testWidgets('okunmamış varsa nokta çizer, yoksa hiçbir şey çizmez', (tester) async {
      final tutamac = tester.ensureSemantics();
      final akis = StreamController<int>();
      addTearDown(akis.close);
      await goster(tester, akis.stream);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsNothing);

      await yayinla(tester, akis, 2);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsOneWidget);

      await yayinla(tester, akis, 0);
      expect(find.bySemanticsLabel('Okunmamış mesaj var'), findsNothing);
      tutamac.dispose();
    });
  });
}
