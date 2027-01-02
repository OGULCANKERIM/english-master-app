import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/seviye.dart';
import 'package:yeni_english/hesap/hesap_servisi.dart';

/// Metinde eşi olmayan bir vekil birim (bozuk UTF-16) varsa true döner; Flutter böyle
/// bir metni çizerken hata verir.
bool yarimVekilVar(String metin) {
  for (var i = 0; i < metin.length; i++) {
    final int birim = metin.codeUnitAt(i);
    final bool yuksek = birim >= 0xD800 && birim <= 0xDBFF;
    final bool dusuk = birim >= 0xDC00 && birim <= 0xDFFF;
    if (dusuk) return true;
    if (!yuksek) continue;
    if (i + 1 >= metin.length) return true;
    final int sonraki = metin.codeUnitAt(i + 1);
    if (sonraki < 0xDC00 || sonraki > 0xDFFF) return true;
    i++;
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('yarimVekilVar bozuk metni tanır', () {
    expect(yarimVekilVar('🌸'.substring(0, 1)), isTrue);
    expect(yarimVekilVar('🌸'.substring(1)), isTrue);
    expect(yarimVekilVar('a🌸b'), isFalse);
    expect(yarimVekilVar(''), isFalse);
  });

  group('Kullanici.belgeden', () {
    test('tam bir öğrenci belgesini çevirir', () {
      final k = Kullanici.belgeden('u1', {
        'ad': '  Deniz Yılmaz ',
        'rol': 'ogrenci',
        'seviye': 'B2',
        'hedef': ' IELTS 7 ',
        'egitmenId': 'e9',
      });
      expect(k.uid, 'u1');
      expect(k.ad, 'Deniz Yılmaz');
      expect(k.rol, rolOgrenci);
      expect(k.egitmenMi, isFalse);
      expect(k.seviye, 'B2');
      expect(k.hedef, 'IELTS 7');
      expect(k.egitmenId, 'e9');
      expect(k.uzmanliklar, isEmpty);
      expect(k.musaitGunler, isEmpty);
    });

    test('tam bir eğitmen belgesini çevirir', () {
      final k = Kullanici.belgeden('e9', {
        'ad': 'Ayşe',
        'rol': 'egitmen',
        'tanitim': ' 10 yıllık öğretmen ',
        'uzmanliklar': ['Speaking', ' IELTS ', '', 7, null],
        'diller': 'Türkçe, İngilizce',
        'musaitGunler': ['Salı', 'Cuma'],
      });
      expect(k.egitmenMi, isTrue);
      expect(k.tanitim, '10 yıllık öğretmen');
      expect(k.uzmanliklar, ['Speaking', 'IELTS']);
      expect(k.diller, 'Türkçe, İngilizce');
      expect(k.musaitGunler, ['Salı', 'Cuma']);
    });

    test('boş belge güvenli varsayılanlarla dolar', () {
      final k = Kullanici.belgeden('u2', const {});
      expect(k.ad, '');
      expect(k.rol, rolOgrenci);
      expect(k.seviye, 'A1');
      expect(k.hedef, '');
      expect(k.egitmenId, isNull);
      expect(k.tanitim, '');
      expect(k.diller, '');
    });

    test('tanınmayan rol öğrenci sayılır; rol yalnızca tam "egitmen" ise eğitmendir', () {
      expect(Kullanici.belgeden('u', {'rol': 'admin'}).rol, rolOgrenci);
      expect(Kullanici.belgeden('u', {'rol': 'Egitmen'}).rol, rolOgrenci);
      expect(Kullanici.belgeden('u', {'rol': 1}).rol, rolOgrenci);
      expect(Kullanici.belgeden('u', {'rol': 'egitmen'}).rol, rolEgitmen);
    });

    test('geçersiz seviye ilk seviyeye düşer', () {
      expect(Kullanici.belgeden('u', {'seviye': 'C3'}).seviye, 'A1');
      expect(Kullanici.belgeden('u', {'seviye': 3}).seviye, 'A1');
      expect(Kullanici.belgeden('u', {'seviye': 'b1'}).seviye, 'A1');
      for (final seviye in seviyeler) {
        expect(Kullanici.belgeden('u', {'seviye': seviye}).seviye, seviye);
      }
    });

    test('C2 geçerli bir seviyedir', () {
      expect(Kullanici.belgeden('u', {'seviye': 'C2'}).seviye, 'C2');
    });

    test('yanlış türdeki alanlar çökme yapmaz', () {
      final k = Kullanici.belgeden('u', {
        'ad': 42,
        'hedef': ['a'],
        'egitmenId': 5,
        'uzmanliklar': 'Speaking',
        'musaitGunler': {'Salı': true},
        'diller': null,
      });
      expect(k.ad, '');
      expect(k.hedef, '');
      expect(k.egitmenId, isNull);
      expect(k.uzmanliklar, isEmpty);
      expect(k.musaitGunler, isEmpty);
      expect(k.diller, '');
    });

    test('boş ya da yalnızca boşluk olan egitmenId null olur', () {
      expect(Kullanici.belgeden('u', {'egitmenId': ''}).egitmenId, isNull);
      expect(Kullanici.belgeden('u', {'egitmenId': '   '}).egitmenId, isNull);
    });
  });

  group('Kullanici.ilerleme', () {
    test('belgedeki ilerleme haritası özete çevrilir', () {
      final k = Kullanici.belgeden('u1', {
        'rol': 'ogrenci',
        'ilerleme': {'kelimeSayisi': 42, 'testSayisi': 3, 'testSonPuan': 8, 'testSonToplam': 10, 'sonTur': 'test'},
      });
      expect(k.ilerleme.kelimeSayisi, 42);
      expect(k.ilerleme.testSayisi, 3);
      expect(k.ilerleme.testSonPuan, 8);
      expect(k.ilerleme.sonTur, 'test');
    });

    test('alan yoksa ya da bozuksa boş özet gelir, öteki alanlar etkilenmez', () {
      expect(Kullanici.belgeden('u1', {'ad': 'Deniz'}).ilerleme.bosMu, isTrue);
      final bozuk = Kullanici.belgeden('u1', {'ad': 'Deniz', 'ilerleme': 'metin'});
      expect(bozuk.ilerleme.bosMu, isTrue);
      expect(bozuk.ad, 'Deniz');
    });

    test('yeni profil verisinde ilerleme alanı yoktur (ilk yazmayı IlerlemeServisi yapar)', () {
      expect(yeniProfilVerisi(ad: 'Deniz', seviye: 'B1').containsKey(ilerlemeAlani), isFalse);
      expect(ilerlemeAlani, 'ilerleme');
    });
  });

  group('Kullanici görünen ad ve baş harf', () {
    Kullanici adli(String ad) => Kullanici.belgeden('u', {'ad': ad});

    test('ad varsa kendisi ve büyük baş harfi', () {
      expect(adli('deniz').gorunenAd, 'deniz');
      expect(adli('deniz').basHarf, 'D');
      expect(adli('Ömer').basHarf, 'Ö');
    });

    test('ad boşsa yedek metin ve soru işareti', () {
      expect(adli('').gorunenAd, 'İsimsiz');
      expect(adli('').basHarf, '?');
      expect(adli('   ').gorunenAd, 'İsimsiz');
      expect(adli('   ').basHarf, '?');
    });

    test('emojiyle başlayan adın baş harfi emojinin tamamıdır', () {
      expect(adli('🌸Ayşe').basHarf, '🌸');
      expect(adli('🌸').basHarf, '🌸');
      // Bayrak ve aile emojisi birden çok kod noktasıdır; yine tek karakter sayılır.
      expect(adli('🇹🇷 Deniz').basHarf, '🇹🇷');
      expect(adli('👨‍👩‍👧 Aile').basHarf, '👨‍👩‍👧');
    });

    test('baş harf yarım vekil çift (bozuk UTF-16) içermez', () {
      for (final ad in ['🌸Ayşe', '🌸', '🇹🇷', '👍🏽 Can', 'deniz', '']) {
        expect(yarimVekilVar(adli(ad).basHarf), isFalse, reason: ad);
      }
    });
  });

  group('musaitGunleriSirala', () {
    test('günleri hafta sırasına dizer', () {
      expect(musaitGunleriSirala(['Cuma', 'Pazartesi', 'Çarşamba']), ['Pazartesi', 'Çarşamba', 'Cuma']);
    });

    test('tanınmayan ve yinelenen günleri atar', () {
      expect(musaitGunleriSirala(['Salı', 'Salı', 'Monday', '']), ['Salı']);
      expect(musaitGunleriSirala(const []), isEmpty);
    });

    test('yedi günün hepsi tanımlı ve Pazartesi ile başlar', () {
      expect(haftaGunleri.length, 7);
      expect(haftaGunleri.first, 'Pazartesi');
      expect(haftaGunleri.last, 'Pazar');
      expect(musaitGunleriSirala(haftaGunleri.reversed.toList()), haftaGunleri);
    });
  });

  group('HesapServisi.hataMesaji', () {
    FirebaseAuthException auth(String kod) => FirebaseAuthException(code: kod);

    test('HesapHatasi kendi mesajını verir', () {
      expect(HesapServisi.hataMesaji(const HesapHatasi('Önce giriş yapmalısın.')), 'Önce giriş yapmalısın.');
      expect(const HesapHatasi('abc').toString(), 'abc');
    });

    test('zaman aşımı internet uyarısına çevrilir', () {
      expect(HesapServisi.hataMesaji(TimeoutException('x')), contains('Sunucuya ulaşılamadı'));
    });

    test('yanlış giriş bilgisi kodlarının hepsi aynı mesajı verir', () {
      for (final kod in ['user-not-found', 'wrong-password', 'invalid-credential', 'invalid-login-credentials']) {
        expect(HesapServisi.hataMesaji(auth(kod)), 'E-posta veya şifre hatalı.', reason: kod);
      }
    });

    test('bağlantı kodlarının hepsi aynı mesajı verir', () {
      for (final kod in ['network-request-failed', 'unavailable', 'deadline-exceeded']) {
        expect(HesapServisi.hataMesaji(auth(kod)), contains('İnternet bağlantısı yok'), reason: kod);
      }
    });

    test('bilinen her kodun kendine özgü Türkçe mesajı var', () {
      const kodlar = {
        'invalid-email': 'geçerli değil',
        'user-disabled': 'devre dışı',
        'email-already-in-use': 'zaten bir hesap var',
        'weak-password': 'çok zayıf',
        'operation-not-allowed': 'henüz açılmamış',
        'too-many-requests': 'Çok fazla deneme',
        'requires-recent-login': 'yeniden giriş',
        'permission-denied': 'iznin yok',
        'not-found': 'Kayıt bulunamadı',
      };
      kodlar.forEach((kod, parca) {
        expect(HesapServisi.hataMesaji(auth(kod)), contains(parca), reason: kod);
      });
    });

    test('Firestore hataları da (FirebaseException) çevrilir', () {
      expect(
        HesapServisi.hataMesaji(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
        'Bu işlem için iznin yok.',
      );
    });

    test('bilinmeyen kod ve başka hata türleri genel mesajı verir', () {
      const genel = 'Bir şeyler ters gitti. Lütfen tekrar dene.';
      expect(HesapServisi.hataMesaji(auth('bilinmeyen-kod')), genel);
      expect(HesapServisi.hataMesaji(StateError('x')), genel);
      expect(HesapServisi.hataMesaji('düz metin'), genel);
    });
  });

  group('yeni profil verisi', () {
    test('kayıt seviyesi listedeyse kendisi, değilse A2', () {
      for (final seviye in seviyeler) {
        expect(kayitSeviyesi(seviye), seviye);
      }
      expect(kayitSeviyesi('Z9'), 'A2');
      expect(kayitSeviyesi(''), 'A2');
    });

    test('belgeye verilen ad ve seviye yazılır, rol öğrencidir, öteki alanlar boştur', () {
      expect(yeniProfilVerisi(ad: 'Deniz', seviye: 'B2'), <String, Object?>{
        'ad': 'Deniz',
        'rol': 'ogrenci',
        'seviye': 'B2',
        'hedef': '',
        'tanitim': '',
        'uzmanliklar': <String>[],
        'diller': '',
        'musaitGunler': <String>[],
      });
    });

    test('her seviye belgeye yazılıp geri okununca aynı kalır', () {
      for (final seviye in seviyeler) {
        final okunan = Kullanici.belgeden('u1', {...yeniProfilVerisi(ad: 'Deniz', seviye: seviye)});
        expect(okunan.seviye, seviye);
        expect(okunan.egitmenMi, isFalse);
      }
    });
  });

  group('kayıt adımları (Firebase adımları sahte)', () {
    // Statik bekleyen ad ve seviye testler arasında taşınmasın: hesap açılamayınca temizlenir.
    Future<void> bekleyeniTemizle() async {
      await expectLater(
        HesapServisi.kayitAdimlari(
          ad: '',
          seviye: 'A1',
          hesapAc: () async => throw StateError('temizlik'),
          gorunenAdiYaz: (_) async {},
          profilYaz: () async {},
        ),
        throwsStateError,
      );
    }

    setUp(bekleyeniTemizle);

    test('seçilen seviye önce telefona yazılır, sonra profil belgesine gider', () async {
      SharedPreferences.setMockInitialValues({});
      final adimlar = <String>[];
      Map<String, Object?>? yazilan;
      String? profilYazilirkenYerel;

      await HesapServisi.kayitAdimlari(
        ad: '  Deniz ',
        seviye: 'B2',
        hesapAc: () async => adimlar.add('hesap'),
        gorunenAdiYaz: (ad) async => adimlar.add('ad:$ad'),
        profilYaz: () async {
          adimlar.add('profil');
          profilYazilirkenYerel = await yerelSeviye();
          yazilan = await HesapServisi.olusturulacakProfil(gorunenAd: 'Başka Ad');
        },
      );

      expect(adimlar, ['hesap', 'ad:Deniz', 'profil']);
      expect(profilYazilirkenYerel, 'B2');
      expect(yazilan?['seviye'], 'B2');
      expect(yazilan?['ad'], 'Deniz');
      expect(await yerelSeviye(), 'B2');
    });

    test('telefonda başka seviye kayıtlıyken de kayıtta seçilen geçerlidir', () async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      Map<String, Object?>? yazilan;

      await HesapServisi.kayitAdimlari(
        ad: 'Deniz',
        seviye: 'A1',
        hesapAc: () async {},
        gorunenAdiYaz: (_) async {},
        profilYaz: () async => yazilan = await HesapServisi.olusturulacakProfil(),
      );

      expect(yazilan?['seviye'], 'A1');
      expect(await yerelSeviye(), 'A1');
    });

    test('geçersiz seviye A2 olarak yazılır', () async {
      SharedPreferences.setMockInitialValues({});
      Map<String, Object?>? yazilan;

      await HesapServisi.kayitAdimlari(
        ad: 'Deniz',
        seviye: 'Z9',
        hesapAc: () async {},
        gorunenAdiYaz: (_) async {},
        profilYaz: () async => yazilan = await HesapServisi.olusturulacakProfil(),
      );

      expect(yazilan?['seviye'], 'A2');
      expect(await yerelSeviye(), 'A2');
    });

    test('hesap açılamazsa hata iletilir, telefondaki seviye değişmez, sonraki adımlar çalışmaz', () async {
      SharedPreferences.setMockInitialValues({'userLevel': 'C1'});
      final adimlar = <String>[];

      await expectLater(
        HesapServisi.kayitAdimlari(
          ad: 'Deniz',
          seviye: 'B2',
          hesapAc: () async => throw FirebaseAuthException(code: 'email-already-in-use'),
          gorunenAdiYaz: (_) async => adimlar.add('ad'),
          profilYaz: () async => adimlar.add('profil'),
        ),
        throwsA(isA<FirebaseAuthException>()),
      );

      expect(adimlar, isEmpty);
      expect(await yerelSeviye(), 'C1');
      // Bekleyen ad ve seviye temizlenmiştir: sonradan oluşan profil onları kullanmaz.
      final sonraki = await HesapServisi.olusturulacakProfil(gorunenAd: 'Ece');
      expect(sonraki['ad'], 'Ece');
      expect(sonraki['seviye'], 'C1');
    });

    test('görünen ad ya da profil yazılamasa da kayıt tamamlanır ve seviye telefonda kalır', () async {
      SharedPreferences.setMockInitialValues({});

      await HesapServisi.kayitAdimlari(
        ad: 'Deniz',
        seviye: 'C2',
        hesapAc: () async {},
        gorunenAdiYaz: (_) async => throw StateError('ad yazılamadı'),
        profilYaz: () async => throw TimeoutException('veritabanı yok'),
      );

      expect(await yerelSeviye(), 'C2');
      // Profil sonra oluşturulunca da kayıtta seçilen seviye yazılır.
      expect((await HesapServisi.olusturulacakProfil())['seviye'], 'C2');
    });

    test('kayıt dışında oluşan profil görünen adı ve telefondaki seviyeyi, o da yoksa A2 kullanır', () async {
      SharedPreferences.setMockInitialValues({'userLevel': 'B1'});
      final kayitli = await HesapServisi.olusturulacakProfil(gorunenAd: ' Ece ');
      expect(kayitli['ad'], 'Ece');
      expect(kayitli['seviye'], 'B1');

      SharedPreferences.setMockInitialValues({});
      final kayitsiz = await HesapServisi.olusturulacakProfil();
      expect(kayitsiz['ad'], '');
      expect(kayitsiz['seviye'], 'A2');
    });
  });

  group('Firebase başlatılmamışken HesapServisi', () {
    test('hazır değildir, uid ve e-posta yoktur', () {
      expect(HesapServisi.hazir, isFalse);
      expect(HesapServisi.uid, isNull);
      expect(HesapServisi.eposta, isNull);
    });

    test('oturum akışı tek bir null yayınlar', () async {
      expect(await HesapServisi.oturumuIzle().toList(), [null]);
    });

    test('hesap işlemleri çökmek yerine anlaşılır HesapHatasi atar', () async {
      const mesaj = 'Hesap özellikleri bu platformda kullanılamıyor.';
      final beklenen = throwsA(isA<HesapHatasi>().having((h) => h.mesaj, 'mesaj', mesaj));
      await expectLater(HesapServisi.girisYap(eposta: 'a@b.c', sifre: '123456'), beklenen);
      await expectLater(HesapServisi.kayitOl(ad: 'A', eposta: 'a@b.c', sifre: '123456', seviye: 'B1'), beklenen);
      await expectLater(HesapServisi.sifreSifirla('a@b.c'), beklenen);
      await expectLater(HesapServisi.sifreDegistir(eskiSifre: 'x', yeniSifre: '123456'), beklenen);
      await expectLater(HesapServisi.cikisYap(), beklenen);
      expect(HesapServisi.profiliGarantile, beklenen);
      expect(HesapServisi.profilimiIzle, beklenen);
      expect(HesapServisi.egitmenleriIzle, beklenen);
      expect(HesapServisi.ogrencilerimiIzle, beklenen);
      expect(() => HesapServisi.kullaniciyiIzle('u'), beklenen);
      await expectLater(HesapServisi.egitmenSec('e'), beklenen);
      await expectLater(HesapServisi.ilerlemeBelgesiniOku(), beklenen);
      await expectLater(HesapServisi.ilerlemeyiYaz(const {'kelimeSayisi': 1}), beklenen);
      await expectLater(HesapServisi.ilerlemeyiYaz(null), beklenen);
    });
  });
}
