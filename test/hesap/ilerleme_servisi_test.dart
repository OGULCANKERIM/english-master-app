import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/ilerleme.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';

/// Firestore'daki `users` koleksiyonunun sahtesi. Oturumdaki kullanıcının belgesini okur ve
/// yalnızca `ilerleme` alanını değiştirir (gerçekte `update`); belge yoksa yazma hata verir.
class SahteBelgeler {
  String? uid;
  final Map<String, Map<String, Object?>> belgeler = {};
  int okumaSayisi = 0;

  /// Her yazma: (kimin belgesi, yazılan harita ya da silme için null).
  final List<(String, Map<String, Object?>?)> yazmalar = [];
  Object? okumaHatasi;
  Object? yazmaHatasi;

  Future<IlerlemeBelgesi?> oku() async {
    okumaSayisi++;
    final hata = okumaHatasi;
    if (hata != null) throw hata;
    final veri = belgeler[uid];
    if (veri == null) return null;
    return (
      rol: veri['rol'] == rolEgitmen ? rolEgitmen : rolOgrenci,
      ilerleme: Ilerleme.haritadan(veri['ilerleme']),
      alanVar: veri.containsKey('ilerleme'),
    );
  }

  Future<void> yaz(Map<String, Object?>? ilerleme) async {
    final kim = uid;
    if (kim == null) throw StateError('giriş yok');
    yazmalar.add((kim, ilerleme));
    final hata = yazmaHatasi;
    if (hata != null) throw hata;
    final veri = belgeler[kim];
    if (veri == null) throw StateError('belge yok');
    if (ilerleme == null) {
      veri.remove('ilerleme');
    } else {
      // Firestore'dan geri okunan değer gibi: JSON üzerinden kopyalanır.
      veri['ilerleme'] = jsonDecode(jsonEncode(ilerleme));
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SahteBelgeler sahte;
  late DateTime simdi;
  final acilanlar = <IlerlemeServisi>[];

  IlerlemeServisi servisKur({Duration bekleme = const Duration(hours: 1)}) {
    final servis = IlerlemeServisi(
      uidOku: () => sahte.uid,
      belgeOku: sahte.oku,
      belgeYaz: sahte.yaz,
      saat: () => simdi,
      yazmaBeklemesi: bekleme,
      arkaPlaniIzle: false,
    );
    acilanlar.add(servis);
    return servis;
  }

  Map<String, Object?> ogrenciBelgesi([Map<String, Object?>? ilerleme]) => {
        'ad': 'Deniz',
        'rol': 'ogrenci',
        'seviye': 'B1',
        'egitmenId': 'e1',
        'ilerleme': ?ilerleme,
      };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sahte = SahteBelgeler();
    simdi = DateTime(2027, 1, 20, 15);
  });

  tearDown(() {
    for (final servis in acilanlar) {
      servis.kapat();
    }
    acilanlar.clear();
  });

  group('girişsiz kullanım', () {
    test('olaylar telefona yazılır; belge okunmaz, yazılmaz, yazma planlanmaz', () async {
      final servis = servisKur();
      servis.testBitti(puan: 8, toplam: 10, seviye: 'B1');
      servis.eslestirmeTamamlandi();
      servis.okumaDegerlendirildi(72);
      servis.konusmaTuru(yeniSohbet: true);
      await servis.bosalt();

      expect(servis.ozet.value.testSayisi, 1);
      expect(servis.ozet.value.testSonPuan, 8);
      expect(servis.ozet.value.eslestirmeSayisi, 1);
      expect(servis.ozet.value.okumaSonPuan, 72);
      expect(servis.ozet.value.konusmaSohbet, 1);
      expect(servis.ozet.value.gunler, ['2027-01-20']);
      expect(servis.yazmaBekliyor, isFalse);

      await servis.simdiYaz();
      expect(sahte.okumaSayisi, 0);
      expect(sahte.yazmalar, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('ilerleme_ozet_misafir'), jsonEncode(servis.ozet.value.haritaya()));
    });

    test('uygulama yeniden açılınca telefondaki kayıt geri gelir', () async {
      final ilk = servisKur();
      ilk.okumaDegerlendirildi(60);
      ilk.okumaDegerlendirildi(80);
      await ilk.bosalt();

      final sonraki = servisKur();
      expect(sonraki.ozet.value.bosMu, isTrue, reason: 'yüklenmeden önce boş');
      final ozet = await sonraki.yukle();
      expect(ozet.okumaSayisi, 2);
      expect(ozet.okumaOrtalamasi, 70);
      expect(sonraki.ozet.value.okumaSayisi, 2);
    });

    test('telefondaki kayıt bozuksa boş özetle sürer', () async {
      SharedPreferences.setMockInitialValues({'ilerleme_ozet_misafir': '{bozuk'});
      final servis = servisKur();
      expect((await servis.yukle()).bosMu, isTrue);
      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      expect(servis.ozet.value.eslestirmeSayisi, 1);
    });
  });

  group('Word Vault kelimeleri', () {
    test('aynı kelime bir kez sayılır (büyük-küçük harf ve boşluk fark etmez); boş kelime sayılmaz', () async {
      final servis = servisKur();
      servis.kelimeOgrenildi('Apple');
      servis.kelimeOgrenildi(' apple ');
      servis.kelimeOgrenildi('APPLE');
      servis.kelimeOgrenildi('pear');
      servis.kelimeOgrenildi('   ');
      await servis.bosalt();
      expect(servis.ozet.value.kelimeSayisi, 2);
    });

    test('uygulama yeniden açılınca da aynı kelime yeniden sayılmaz; gün yine aktif sayılır', () async {
      final ilk = servisKur();
      ilk.kelimeOgrenildi('apple');
      await ilk.bosalt();

      simdi = DateTime(2027, 1, 22, 9);
      final sonraki = servisKur();
      sonraki.kelimeOgrenildi('apple');
      sonraki.kelimeOgrenildi('plum');
      await sonraki.bosalt();
      expect(sonraki.ozet.value.kelimeSayisi, 2);
      expect(sonraki.ozet.value.gunler, ['2027-01-20', '2027-01-22']);
    });

    test('belgeye kelimenin kendisi gitmez, yalnızca sayı gider', () async {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi();
      final servis = servisKur();
      servis.kelimeOgrenildi('serendipity');
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(jsonEncode(sahte.yazmalar.single.$2), isNot(contains('serendipity')));
      expect(sahte.yazmalar.single.$2?['kelimeSayisi'], 1);
    });
  });

  group('öğrencinin belgesi', () {
    setUp(() {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi();
    });

    test('özet yalnızca ilerleme alanına yazılır; rol ve öteki alanlar değişmez', () async {
      final servis = servisKur();
      servis.testBitti(puan: 9, toplam: 10, seviye: 'B1');
      await servis.simdiYaz();

      expect(sahte.okumaSayisi, 1);
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$1, 'o1');
      expect(sahte.yazmalar.single.$2, servis.ozet.value.haritaya());
      expect(sahte.yazmalar.single.$2?.containsKey('rol'), isFalse);
      final belge = sahte.belgeler['o1']!;
      expect(belge['rol'], 'ogrenci');
      expect(belge['ad'], 'Deniz');
      expect(belge['egitmenId'], 'e1');
      expect(Kullanici.belgeden('o1', Map<String, dynamic>.from(belge)).ilerleme.testSonPuan, 9);
    });

    test('art arda gelen olaylar bekleme süresi dolunca tek yazmada toplanır', () async {
      final servis = servisKur(bekleme: const Duration(milliseconds: 60));
      servis.testBitti(puan: 5, toplam: 10, seviye: 'A2');
      servis.eslestirmeTamamlandi();
      servis.okumaDegerlendirildi(90);
      await servis.bosalt();
      expect(servis.yazmaBekliyor, isTrue);
      expect(sahte.yazmalar, isEmpty, reason: 'süre dolmadan yazılmaz');

      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$2?['testSayisi'], 1);
      expect(sahte.yazmalar.single.$2?['eslestirmeSayisi'], 1);
      expect(sahte.yazmalar.single.$2?['okumaSayisi'], 1);
      expect(servis.yazmaBekliyor, isFalse);
    });

    test('değişmeyen özet yeniden yazılmaz; belge oturumda bir kez okunur', () async {
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      await servis.simdiYaz();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.okumaSayisi, 1);

      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(2));
      expect(sahte.okumaSayisi, 1);
    });

    test('uygulama yeniden açılınca belgedekiyle aynı özet yeniden yazılmaz', () async {
      final ilk = servisKur();
      ilk.eslestirmeTamamlandi();
      await ilk.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));

      final sonraki = servisKur();
      await sonraki.yukle();
      await sonraki.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(sonraki.ozet.value.eslestirmeSayisi, 1);
    });

    test('belgeye yazınca telefonda yalnızca özet kaydı tutulur; yazılan özetin kopyası saklanmaz', () async {
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'ilerleme_ozet_o1', 'ilerleme_hesap_kullanildi'});
    });

    test('boş özet belgeye yazılmaz', () async {
      final servis = servisKur();
      await servis.yukle();
      await servis.simdiYaz();
      expect(sahte.yazmalar, isEmpty);
    });

    test('profil belgesi henüz yoksa yazılmaz; belge oluşunca yazılır', () async {
      sahte.belgeler.clear();
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, isEmpty);
      expect(servis.ozet.value.eslestirmeSayisi, 1, reason: 'telefondaki kayıt durur');

      sahte.belgeler['o1'] = ogrenciBelgesi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
    });
  });

  group('eğitmen', () {
    test('eğitmenin özeti telefonda tutulur, belgesine yazılmaz', () async {
      sahte
        ..uid = 'e1'
        ..belgeler['e1'] = {'ad': 'Ayşe', 'rol': 'egitmen'};
      final servis = servisKur();
      servis.testBitti(puan: 10, toplam: 10, seviye: 'C1');
      await servis.simdiYaz();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();

      expect(sahte.yazmalar, isEmpty);
      expect(sahte.belgeler['e1']!.containsKey('ilerleme'), isFalse);
      expect(servis.ozet.value.testSayisi, 1);
      expect(servis.yazmaBekliyor, isFalse);
      expect(sahte.okumaSayisi, 1, reason: 'rol bir kez öğrenilir');
    });

    test('öğrenciyken yazılmış özet, rol eğitmen olunca belgeden silinir', () async {
      sahte
        ..uid = 'e1'
        ..belgeler['e1'] = {
          'ad': 'Ayşe',
          'rol': 'egitmen',
          'ilerleme': const Ilerleme(kelimeSayisi: 30).haritaya(),
        };
      final servis = servisKur();
      await servis.yukle();
      await servis.simdiYaz();

      expect(sahte.yazmalar, [('e1', null)]);
      expect(sahte.belgeler['e1']!.containsKey('ilerleme'), isFalse);
      expect(sahte.belgeler['e1']!['rol'], 'egitmen');
      expect(servis.ozet.value.kelimeSayisi, 0, reason: 'herkese açık belgedeki eski özet telefona alınmaz');
    });
  });

  group('oturum içinde rol bildirimi', () {
    setUp(() {
      sahte
        ..uid = 'h1'
        ..belgeler['h1'] = ogrenciBelgesi();
    });

    test('rol eğitmene dönerse yazılmış özet bir kez silinir ve sonraki olay belgeye yazılmaz', () async {
      final servis = servisKur();
      servis.testBitti(puan: 9, toplam: 10, seviye: 'B1');
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));

      // Geliştirici konsoldan rolü değiştirir; profil dinleyicisi bunu bildirir.
      sahte.belgeler['h1']!['rol'] = 'egitmen';
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      expect(sahte.yazmalar, hasLength(2));
      expect(sahte.yazmalar.last, ('h1', null));
      expect(sahte.belgeler['h1']!.containsKey('ilerleme'), isFalse);

      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      expect(servis.yazmaBekliyor, isFalse);
      await servis.simdiYaz();
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      await servis.simdiYaz();

      expect(sahte.yazmalar, hasLength(2), reason: 'ne yeni özet ne ikinci silme');
      expect(sahte.okumaSayisi, 1, reason: 'bildirim belge okutmaz');
      expect(servis.ozet.value.eslestirmeSayisi, 1, reason: 'telefondaki kayıt sürer');
    });

    test('bekleyen yazma iptal edilir', () async {
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      expect(servis.yazmaBekliyor, isTrue);

      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      await servis.simdiYaz();

      expect(servis.yazmaBekliyor, isFalse);
      expect(sahte.yazmalar, isEmpty, reason: 'belgede alan yok: silme de gönderilmez');
      expect(sahte.belgeler['h1']!.containsKey('ilerleme'), isFalse);
    });

    test('ilk eşitlemeden önce bildirilirse belgedeki rol eski olsa da yazılmaz; eski alan silinir', () async {
      // Belge (ör. önbellekten) hâlâ "ogrenci" diyor ve eski özeti taşıyor.
      sahte.belgeler['h1'] = ogrenciBelgesi(const Ilerleme(kelimeSayisi: 30).haritaya());
      final servis = servisKur();
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      await servis.simdiYaz();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();

      expect(sahte.okumaSayisi, 1);
      expect(sahte.yazmalar, [('h1', null)]);
      expect(servis.ozet.value.kelimeSayisi, 0, reason: 'herkese açık belgedeki eski özet telefona alınmaz');
    });

    test('belge okunduktan sonra, yazmadan hemen önce gelen bildirim yazmayı durdurur', () async {
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      // Eşitleme belgeyi okurken bildirim gelir.
      final esitleme = servis.simdiYaz();
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await esitleme;
      await servis.bosalt();
      await servis.simdiYaz();

      expect(sahte.yazmalar, isEmpty);
      expect(servis.yazmaBekliyor, isFalse);
    });

    test('öğrenci bildirimi ve başka hesabın bildirimi bir şey değiştirmez', () async {
      final servis = servisKur();
      servis.rolBildir(uid: 'h1', rol: rolOgrenci);
      servis.rolBildir(uid: 'baskasi', rol: rolEgitmen);
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();

      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$2?['eslestirmeSayisi'], 1);
    });

    test('bildirim yalnızca o hesabı bağlar; sonra giriş yapan öğrencinin özeti yazılır', () async {
      sahte.belgeler['o2'] = ogrenciBelgesi();
      final servis = servisKur();
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      await servis.simdiYaz();

      sahte.uid = 'o2';
      servis.okumaDegerlendirildi(70);
      await servis.simdiYaz();

      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$1, 'o2');
    });

    test('silme reddedilirse hata fırlamaz ve özet yine yazılmaz', () async {
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      sahte.yazmaHatasi = StateError('izin yok');
      servis.rolBildir(uid: 'h1', rol: rolEgitmen);
      await servis.bosalt();
      sahte.yazmaHatasi = null;
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();

      expect(sahte.yazmalar, hasLength(2));
      expect(sahte.yazmalar.last, ('h1', null));
    });
  });

  group('hesap değişimi', () {
    test('bir hesabın sayıları başka hesaba yazılmaz; her hesabın kaydı ayrı durur', () async {
      sahte
        ..uid = 'a'
        ..belgeler['a'] = ogrenciBelgesi()
        ..belgeler['b'] = ogrenciBelgesi();
      final servis = servisKur();
      for (var i = 0; i < 5; i++) {
        servis.eslestirmeTamamlandi();
      }
      await servis.simdiYaz();
      expect(sahte.yazmalar.single.$1, 'a');

      sahte.uid = 'b';
      expect((await servis.yukle()).bosMu, isTrue, reason: 'B hesabı A\'nın sayılarını görmez');
      servis.okumaDegerlendirildi(50);
      await servis.simdiYaz();

      final bYazmasi = sahte.yazmalar.last;
      expect(bYazmasi.$1, 'b');
      expect(bYazmasi.$2?['eslestirmeSayisi'], 0);
      expect(bYazmasi.$2?['okumaSayisi'], 1);
      expect(Ilerleme.haritadan(sahte.belgeler['a']!['ilerleme']).eslestirmeSayisi, 5);

      sahte.uid = 'a';
      final aOzeti = await servis.yukle();
      expect(aOzeti.eslestirmeSayisi, 5);
      expect(aOzeti.okumaSayisi, 0);
    });

    test('bekleyen yazma hesap değişince öteki hesaba gitmez; eski hesap dönünce yazılır', () async {
      sahte
        ..uid = 'a'
        ..belgeler['a'] = ogrenciBelgesi()
        ..belgeler['b'] = ogrenciBelgesi();
      final servis = servisKur(bekleme: const Duration(milliseconds: 60));
      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      expect(servis.yazmaBekliyor, isTrue);

      // A'nın yazması gitmeden B giriş yapar.
      sahte.uid = 'b';
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(sahte.yazmalar, isEmpty);
      expect(sahte.belgeler['b']!.containsKey('ilerleme'), isFalse);

      sahte.uid = 'a';
      await servis.yukle();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$1, 'a');
      expect(sahte.yazmalar.single.$2?['eslestirmeSayisi'], 1);
    });

    test('öğrenciden sonra aynı telefonda eğitmen giriş yaparsa eğitmenin belgesine yazılmaz', () async {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi()
        ..belgeler['e1'] = {'ad': 'Ayşe', 'rol': 'egitmen'};
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));

      sahte.uid = 'e1';
      servis.okumaDegerlendirildi(70);
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1), reason: 'rol her hesap için yeniden okunur');
      expect(sahte.belgeler['e1']!.containsKey('ilerleme'), isFalse);
      expect(servis.yazmaBekliyor, isFalse);
    });

    test('eğitmenden sonra aynı telefonda öğrenci giriş yaparsa öğrencinin özeti yazılır', () async {
      sahte
        ..uid = 'e1'
        ..belgeler['e1'] = {'ad': 'Ayşe', 'rol': 'egitmen'}
        ..belgeler['o1'] = ogrenciBelgesi();
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, isEmpty);

      sahte.uid = 'o1';
      servis.okumaDegerlendirildi(70);
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$1, 'o1');
      expect(sahte.yazmalar.single.$2?['okumaSayisi'], 1);
      expect(sahte.yazmalar.single.$2?['eslestirmeSayisi'], 0, reason: 'eğitmenin sayıları öğrenciye geçmez');
    });

    test('çıkış yapınca girişsiz kayıt ayrı başlar; hesabın sayıları misafire görünmez', () async {
      sahte
        ..uid = 'a'
        ..belgeler['a'] = ogrenciBelgesi();
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();

      sahte.uid = null;
      expect((await servis.yukle()).bosMu, isTrue);
    });
  });

  group('girişsizken biriken kayıt', () {
    test('telefonda hiç hesap kullanılmamışsa ilk giriş yapan hesaba devredilir', () async {
      final servis = servisKur();
      servis.kelimeOgrenildi('apple');
      servis.testBitti(puan: 6, toplam: 10, seviye: 'A2');
      await servis.bosalt();

      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi();
      final ozet = await servis.yukle();
      expect(ozet.kelimeSayisi, 1);
      expect(ozet.testSonPuan, 6);
      await servis.simdiYaz();
      expect(sahte.yazmalar.last.$2?['kelimeSayisi'], 1);

      // Devredilen kelime yeniden sayılmaz.
      servis.kelimeOgrenildi('apple');
      await servis.bosalt();
      expect(servis.ozet.value.kelimeSayisi, 1);

      // Misafir kaydı boşalmıştır.
      sahte.uid = null;
      expect((await servis.yukle()).bosMu, isTrue);
    });

    test('telefonda bir kez hesap kullanıldıysa sonradan biriken misafir kaydı hiçbir hesaba geçmez', () async {
      sahte
        ..uid = 'a'
        ..belgeler['a'] = ogrenciBelgesi()
        ..belgeler['b'] = ogrenciBelgesi();
      final servis = servisKur();
      await servis.yukle();

      // A çıkış yapar; telefonu başka biri girişsiz kullanır.
      sahte.uid = null;
      for (var i = 0; i < 3; i++) {
        servis.eslestirmeTamamlandi();
      }
      await servis.bosalt();
      expect(servis.ozet.value.eslestirmeSayisi, 3);

      // B giriş yapar: misafirin sayıları B'ye yazılmaz.
      sahte.uid = 'b';
      expect((await servis.yukle()).bosMu, isTrue);
      await servis.simdiYaz();
      expect(sahte.yazmalar, isEmpty);

      // A geri gelir: ona da yazılmaz.
      sahte.uid = 'a';
      expect((await servis.yukle()).bosMu, isTrue);

      // Misafir kaydı yerinde durur.
      sahte.uid = null;
      expect((await servis.yukle()).eslestirmeSayisi, 3);
    });
  });

  group('yeni telefon ve çakışma', () {
    test('telefon boşsa belgedeki özet telefona geri yüklenir ve yeniden yazılmaz', () async {
      final belgedeki = Ilerleme.bos
          .testBitti(puan: 7, toplam: 10, seviye: 'B2', simdi: DateTime(2027, 1, 18, 10))
          .okumaDegerlendirildi(64, DateTime(2027, 1, 19, 10));
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi(belgedeki.haritaya());
      final servis = servisKur();
      await servis.yukle();
      await servis.simdiYaz();

      expect(servis.ozet.value.haritaya(), belgedeki.haritaya());
      expect(sahte.yazmalar, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('ilerleme_ozet_o1'), jsonEncode(belgedeki.haritaya()));
    });

    test('yukle belgeyle eşitlemeyi kendisi başlatır (ana menüdeki özet için)', () async {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi(const Ilerleme(kelimeSayisi: 42, sonZaman: 1000, sonTur: 'kelime').haritaya());
      final servis = servisKur();
      final degerler = <int>[];
      servis.ozet.addListener(() => degerler.add(servis.ozet.value.kelimeSayisi));
      expect((await servis.yukle()).kelimeSayisi, 0, reason: 'önce telefondaki kayıt döner, ağ beklenmez');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(servis.ozet.value.kelimeSayisi, 42);
      expect(degerler.last, 42, reason: 'dinleyen widget yenilenir');
    });

    test('iki taraf çakışırsa sayılarda büyük olan alınır ve birleşik özet yazılır', () async {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi(
          const Ilerleme(kelimeSayisi: 40, eslestirmeSayisi: 1, sonZaman: 1000, sonTur: 'kelime').haritaya(),
        );
      final servis = servisKur();
      for (var i = 0; i < 3; i++) {
        servis.eslestirmeTamamlandi();
      }
      await servis.simdiYaz();

      expect(servis.ozet.value.kelimeSayisi, 40, reason: 'belgedeki büyük');
      expect(servis.ozet.value.eslestirmeSayisi, 3, reason: 'telefondaki büyük; 1 + 3 toplanmaz');
      expect(servis.ozet.value.sonTur, 'eslestirme', reason: 'son etkinlik yeni olan');
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.yazmalar.single.$2, servis.ozet.value.haritaya());
    });
  });

  group('hata dayanıklılığı', () {
    setUp(() {
      sahte
        ..uid = 'o1'
        ..belgeler['o1'] = ogrenciBelgesi();
    });

    test('belge okunamazsa hata fırlamaz, telefondaki kayıt sürer; sonra yeniden denenir', () async {
      sahte.okumaHatasi = StateError('ağ yok');
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(servis.ozet.value.eslestirmeSayisi, 1);
      expect(sahte.yazmalar, isEmpty);

      sahte.okumaHatasi = null;
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
    });

    test('yazma reddedilirse hata fırlamaz ve sonraki denemede yeniden gönderilir', () async {
      sahte.yazmaHatasi = StateError('permission-denied');
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));
      expect(sahte.belgeler['o1']!.containsKey('ilerleme'), isFalse);

      sahte.yazmaHatasi = null;
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(2));
      expect(Ilerleme.haritadan(sahte.belgeler['o1']!['ilerleme']).eslestirmeSayisi, 1);
    });

    test('yazma zaman aşımına uğrarsa (çevrimdışı kuyruk) aynı özet bu oturumda yeniden gönderilmez', () async {
      sahte.yazmaHatasi = TimeoutException('çevrimdışı');
      final servis = servisKur();
      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(1));

      servis.eslestirmeTamamlandi();
      await servis.simdiYaz();
      expect(sahte.yazmalar, hasLength(2), reason: 'değişen özet yine gönderilir');
    });

    test('oturum okunamazsa girişsiz gibi davranır', () async {
      final servis = IlerlemeServisi(
        uidOku: () => throw StateError('Firebase yok'),
        belgeOku: sahte.oku,
        belgeYaz: sahte.yaz,
        saat: () => simdi,
        arkaPlaniIzle: false,
      );
      servis.eslestirmeTamamlandi();
      await servis.bosalt();
      await servis.simdiYaz();
      expect(servis.ozet.value.eslestirmeSayisi, 1);
      expect(sahte.okumaSayisi, 0);
      expect(sahte.yazmalar, isEmpty);
    });
  });

  test('varsayılan servis Firebase yokken girişsiz çalışır ve zamanlayıcı kurmaz', () async {
    IlerlemeServisi.varsayilan.eslestirmeTamamlandi();
    await IlerlemeServisi.varsayilan.bosalt();
    expect(IlerlemeServisi.varsayilan.ozet.value.eslestirmeSayisi, greaterThanOrEqualTo(1));
    expect(IlerlemeServisi.varsayilan.yazmaBekliyor, isFalse);
  });
}
