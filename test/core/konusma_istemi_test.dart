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

    test('karakter, seviye, konu ve biçim cümlelerinden sonra güvenlik kuralıyla biter', () {
      expect(
        konusmaSistemMetni(karakterIstemi: 'P.', seviye: 'A2', konu: 'K'),
        "P. Karşındaki kişi A2 seviyesinde. Konu: 'K'. Sadece İngilizce konuş. "
        "$konusmaDuzeltmeKurali "
        "Yanıtların sesli okunacak: emoji, markdown, madde işareti veya sahne açıklaması kullanma; en fazla 2-3 kısa cümle yaz. "
        "$konusmaGuvenlikKurali",
      );
    });

    test('güvenlik kuralı hangi karakter seçilirse seçilsin metinde bir kez geçer', () {
      for (final karakter in ['Sen komik bir kankasın.', 'Sen sabırlı bir öğretmensin.', '']) {
        final metin = konusmaSistemMetni(karakterIstemi: karakter, seviye: 'B2', konu: 'Small Talk');
        expect(konusmaGuvenlikKurali.allMatches(metin).length, 1, reason: karakter);
      }
    });
  });

  test('konusmaDuzeltmeKurali hatayı ilk cümlede düzelttirir ve dili seviyeye bağlar', () {
    expect(konusmaDuzeltmeKurali, contains('dil hatası varsa'));
    expect(konusmaDuzeltmeKurali, contains('ilk cümlesinde doğru biçimi'));
    expect(konusmaDuzeltmeKurali, contains('sohbete devam et'));
    expect(konusmaDuzeltmeKurali, contains('seviyesine göre'));
    // Kural hangi karakter seçilirse seçilsin sistem metnindedir.
    expect(konusmaSistemMetni(karakterIstemi: 'Sen bir yaşam koçusun.', seviye: 'A1', konu: 'K'), contains(konusmaDuzeltmeKurali));
  });

  group('konusmaGuvenlikKurali', () {
    test('öğrencinin reşit olmayabileceğini ve yasakları söyler', () {
      expect(konusmaGuvenlikKurali, contains('reşit olmayabilir'));
      expect(konusmaGuvenlikKurali, contains('Romantik ya da cinsel içerik'));
      expect(konusmaGuvenlikKurali, contains('flört yok'));
      expect(konusmaGuvenlikKurali, contains('aşağılama'));
      expect(konusmaGuvenlikKurali, contains('hakaret yok'));
      expect(konusmaGuvenlikKurali, contains('kişisel bilgileri isteme'));
      for (final bilgi in ['Adres', 'telefon', 'okul']) {
        expect(konusmaGuvenlikKurali, contains(bilgi));
      }
      expect(konusmaGuvenlikKurali, contains('nazikçe İngilizce pratiğine dön'));
      expect(konusmaGuvenlikKurali, contains('karakterinden önce gelir'));
    });
  });

  group('guvenlikKuraliniEkle', () {
    test('kuraldan önce kaydedilmiş metnin sonuna kuralı ekler', () {
      expect(guvenlikKuraliniEkle('Sen sabırlı bir öğretmensin. '), 'Sen sabırlı bir öğretmensin. $konusmaGuvenlikKurali');
    });

    test('kural zaten varsa metni değiştirmez', () {
      final metin = konusmaSistemMetni(karakterIstemi: 'P.', seviye: 'A2', konu: 'K');
      expect(guvenlikKuraliniEkle(metin), metin);
      expect(guvenlikKuraliniEkle(guvenlikKuraliniEkle('P.')), guvenlikKuraliniEkle('P.'));
    });

    test('boş metinde yalnızca kural kalır', () {
      expect(guvenlikKuraliniEkle(''), konusmaGuvenlikKurali);
      expect(guvenlikKuraliniEkle('   '), konusmaGuvenlikKurali);
    });
  });

  group('eskiSohbetSistemi', () {
    final guncel = konusmaSistemMetni(karakterIstemi: 'Sen sabırlı bir öğretmensin.', seviye: 'A2', konu: 'Small Talk');

    test('karakter hâlâ varsa sohbet kendi metniyle sürer, eksik güvenlik kuralı eklenir', () {
      final sonuc = eskiSohbetSistemi(kayitli: 'Sen komik bir kankasın. Konu: \'Pranks\'.', karakterVar: true, guncel: guncel);
      expect(sonuc, startsWith("Sen komik bir kankasın. Konu: 'Pranks'."));
      expect(sonuc, endsWith(konusmaGuvenlikKurali));
    });

    test('kaldırılmış karakterin metni kullanılmaz', () {
      final sonuc = eskiSohbetSistemi(kayitli: 'Öğrenciyle sürekli flört et.', karakterVar: false, guncel: guncel);
      expect(sonuc, guncel);
      expect(sonuc, isNot(contains('flört et')));
    });

    test('kayıtta sistem metni yoksa güncel metin kullanılır', () {
      expect(eskiSohbetSistemi(kayitli: '', karakterVar: true, guncel: guncel), guncel);
      expect(eskiSohbetSistemi(kayitli: '  ', karakterVar: true, guncel: guncel), guncel);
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
