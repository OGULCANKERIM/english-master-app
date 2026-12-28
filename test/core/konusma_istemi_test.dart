import 'package:flutter_test/flutter_test.dart';
import 'package:yeni_english/core/konusma_istemi.dart';

void main() {
  group('konusmaSistemMetni', () {
    test('karakteri, seviyeyi ve konuyu içerir; yalnızca İngilizce ve kısa yanıt ister', () {
      final metin = konusmaSistemMetni(karakterIstemi: 'Sen sabırlı bir öğretmensin.', seviye: 'B1', konu: 'Small Talk');
      expect(metin, startsWith('Sen sabırlı bir öğretmensin. '));
      expect(metin, contains('B1 seviyesinde'));
      expect(metin, contains("Konu: 'Small Talk'"));
      expect(metin, contains('Sadece İngilizce konuş'));
      expect(metin, contains('en fazla 2-3 kısa cümle'));
    });

    test('bölünmeden önceki metinle harfi harfine aynıdır', () {
      expect(
        konusmaSistemMetni(karakterIstemi: 'P.', seviye: 'A2', konu: 'K'),
        "P. Karşındaki kişi A2 seviyesinde. Konu: 'K'. Sadece İngilizce konuş. "
        "Yanıtların sesli okunacak: emoji, markdown, madde işareti veya sahne açıklaması kullanma; en fazla 2-3 kısa cümle yaz.",
      );
    });
  });

  group('konusmaDokumu', () {
    test('ilk (gizli) mesajı atlar, rolleri Teacher ve Student diye yazar', () {
      final dokum = konusmaDokumu([
        {'role': 'user', 'content': "Hi! Let's start."},
        {'role': 'assistant', 'content': 'Hello there.'},
        {'role': 'user', 'content': 'I like football.'},
        {'role': 'assistant', 'content': 'Which team?'},
      ]);
      expect(dokum, 'Teacher: Hello there.\nStudent: I like football.\nTeacher: Which team?');
    });

    test('boş ya da tek mesajlı geçmişte boş metin döner', () {
      expect(konusmaDokumu(const []), '');
      expect(konusmaDokumu([
        {'role': 'user', 'content': 'x'}
      ]), '');
    });
  });
}
