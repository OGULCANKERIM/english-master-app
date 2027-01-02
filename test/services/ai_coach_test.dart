import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/ilerleme.dart';
import 'package:yeni_english/core/nova_dili.dart';
import 'package:yeni_english/core/uzak_ayar.dart';
import 'package:yeni_english/hesap/ilerleme_servisi.dart';
import 'package:yeni_english/hesap/tekrar_servisi.dart';
import 'package:yeni_english/services/ai_coach_system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('novaIstemi', () {
    test('adı, seviyeyi ve kelime sayısını içerir', () {
      final istem = AiCoachSystem.novaIstemi(
        ekran: 'KelimeModulu',
        ad: 'Deniz',
        seviye: 'B1',
        veri: {'currentType': 'Verb', 'learnedCount': 7},
      );
      expect(istem, contains('Deniz'));
      expect(istem, contains('B1'));
      expect(istem, contains('7'));
      expect(istem, contains('Verb'));
    });

    test('bilinmeyen ekran ve veri olmadan çökmez', () {
      expect(AiCoachSystem.novaIstemi(ekran: 'YokBöyleEkran', ad: 'A', seviye: 'A2'), contains('A2'));
      expect(AiCoachSystem.novaIstemi(ekran: 'KelimeModulu', ad: 'A', seviye: 'A2', veri: const {}), isNotEmpty);
    });

    test('her bilinen ekranın kendi bağlamı var', () {
      final ekranlar = ['AnaMenu', 'KelimeModulu', 'TestEkrani', 'SpeakingView', 'ProfileScreen', 'Eşleştirme', 'ReadingView'];
      final istemler = ekranlar.map((e) => AiCoachSystem.novaIstemi(ekran: e, ad: 'A', seviye: 'A2')).toSet();
      expect(istemler.length, ekranlar.length);
    });
  });

  group('Nova gerçek veriye dayanır', () {
    final bugun = DateTime(2027, 1, 20, 15);
    final dun = DateTime(2027, 1, 19, 10);

    test('çalışma özeti seri, bugünün sayıları, son puanlar, zor kelimeler ve hedefi taşır', () {
      final ozet = Ilerleme.bos
          .testBitti(puan: 6, toplam: 10, seviye: 'B1', simdi: dun)
          .okumaDegerlendirildi(72, dun)
          .anlamaSorulariYanitlandi(dogru: 2, toplam: 3, simdi: dun)
          .konusmaTuru(yeniSohbet: true, simdi: dun)
          .kelimeOgrenildi(bugun)
          .kelimeOgrenildi(bugun);
      final metin = AiCoachSystem.novaCalismaOzeti(
        ozet: ozet,
        bugun: bugun,
        zorKelimeler: const ['although', 'borrow', 'lend', 'rarely', 'through', 'altinci'],
        hedef: '  IELTS 7\nalmak ',
      );
      expect(metin, contains('Seri: 2 gün (bugün çalıştı)'));
      expect(metin, contains('Son 14 günde 2 gün çalıştı.'));
      expect(metin, contains('Bugün: 2/10 kelime, 0 okuma, 0 konuşma turu'));
      expect(metin, contains('henüz tamamlanmadı'));
      expect(metin, contains('Son kelime testi: 6/10 (B1); en iyi sonucu %60.'));
      expect(metin, contains('Okuma doğruluğu: son 72, ortalama 72'));
      expect(metin, contains('Okuma anlama soruları: 3 sorudan 2 doğru.'));
      expect(metin, contains('Voice Studio: 1 sohbet, 1 tur.'));
      expect(metin, contains('En çok zorlandığı kelimeler: although, borrow, lend, rarely, through'));
      expect(metin, isNot(contains('altinci')), reason: 'en çok beş kelime gider');
      expect(metin, contains('Öğrencinin kendi yazdığı hedef: IELTS 7 almak'));
    });

    test('bugün çalışılmadıysa serinin bozulabileceği, gün atlandıysa serinin olmadığı yazılır', () {
      final dunCalisan = Ilerleme.bos.kelimeOgrenildi(dun);
      expect(
        AiCoachSystem.novaCalismaOzeti(ozet: dunCalisan, bugun: bugun),
        contains('Seri: 1 gün (bugün henüz çalışmadı; çalışmazsa seri bozulur)'),
      );
      final eski = Ilerleme.bos.kelimeOgrenildi(DateTime(2027, 1, 10, 10));
      final metin = AiCoachSystem.novaCalismaOzeti(ozet: eski, bugun: bugun);
      expect(metin, contains('Seri yok'));
      expect(metin, contains('Hiç kelime testi çözmedi.'));
      expect(metin, contains('Hiç sesli okuma yapmadı.'));
      expect(metin, contains("Voice Studio'da hiç konuşmadı."));
    });

    test('hedef tamamlandıysa bunu söyler; kayıt yoksa uydurma sayı yazmaz', () {
      final tamam = Ilerleme.bos.testBitti(puan: 10, toplam: 10, seviye: 'A2', simdi: bugun).okumaDegerlendirildi(90, bugun);
      expect(AiCoachSystem.novaCalismaOzeti(ozet: tamam, bugun: bugun), contains('TAMAMLANDI'));

      final bos = AiCoachSystem.novaCalismaOzeti(ozet: Ilerleme.bos, bugun: bugun);
      expect(bos, '- Henüz kayıtlı çalışması yok (uygulamaya yeni başlıyor).');
      expect(bos, isNot(contains('/10')));
    });

    test('uzun hedef 120 karakterde kesilir', () {
      final metin = AiCoachSystem.novaCalismaOzeti(ozet: Ilerleme.bos, bugun: bugun, hedef: 'x' * 500);
      expect(metin.split('\n').last.length, lessThan(160));
    });

    test('istem özeti taşır ve tek somut adım ister; uydurmayı yasaklar', () {
      final istem = AiCoachSystem.novaIstemi(
        ekran: 'AnaMenu',
        ad: 'Deniz',
        seviye: 'B1',
        calisma: '- Seri: 3 gün (bugün çalıştı)\n- Bugün: 6/10 kelime, 0 okuma, 0 konuşma turu',
      );
      expect(istem, contains('ÖĞRENCİNİN GERÇEK ÇALIŞMA VERİSİ'));
      expect(istem, contains('- Seri: 3 gün (bugün çalıştı)'));
      expect(istem, contains('- Bugün: 6/10 kelime'));
      expect(istem, contains('TEK somut adımı'));
      expect(istem, contains('veride olmayan sayı, puan ya da başarı uydurma'));
      expect(istem, isNot(contains('aşırı motive edici')));
      expect(istem, isNot(contains('ismini bol kullan')));
    });

    test('özet verilmezse istem bunu söyler, boş başlık bırakmaz', () {
      final istem = AiCoachSystem.novaIstemi(ekran: 'AnaMenu', ad: 'Deniz', seviye: 'B1');
      expect(istem, contains('- Çalışma kaydı okunamadı.'));
    });
  });

  group('Nova tek dilde yanıt verir', () {
    String istem(NovaDili dil) =>
        AiCoachSystem.novaIstemi(ekran: 'AnaMenu', ad: 'Deniz', seviye: 'B1', dil: dil);

    test('varsayılan dil Türkçedir', () {
      expect(varsayilanNovaDili, NovaDili.turkce);
      expect(AiCoachSystem.novaIstemi(ekran: 'AnaMenu', ad: 'Deniz', seviye: 'B1'), istem(NovaDili.turkce));
    });

    test('Türkçe seçiliyken istem yalnızca Türkçe ister', () {
      final metin = istem(NovaDili.turkce);
      expect(metin, contains('Türkçe mesaj ver'));
      expect(metin, contains('TAMAMI doğal ve akıcı bir TÜRKÇE'));
      expect(metin, isNot(contains('İngilizce mesaj ver')));
    });

    test('İngilizce seçiliyken istem yalnızca İngilizce ister', () {
      final metin = istem(NovaDili.ingilizce);
      expect(metin, contains('İngilizce mesaj ver'));
      expect(metin, contains('TAMAMI doğal ve akıcı bir İNGİLİZCE'));
      expect(metin, isNot(contains('Türkçe mesaj ver')));
    });

    test('iki dilde de dilleri karıştırmayı yasaklar, eski karışık kuralı içermez', () {
      for (final dil in NovaDili.values) {
        final metin = istem(dil);
        expect(metin, contains('iki dili karıştırma'));
        expect(metin, isNot(contains('İki dili birleştir')));
        expect(metin, isNot(contains('Aslan parçası')));
      }
    });

    test('yedek cümleler seçili dildedir ve iki dili karıştırmaz', () {
      expect(AiCoachSystem.novaYedekCumlesi(NovaDili.turkce, ad: 'Deniz'), contains('Deniz'));
      expect(AiCoachSystem.novaYedekCumlesi(NovaDili.turkce, ad: 'Deniz'), isNot(contains('cloud')));
      expect(AiCoachSystem.novaYedekCumlesi(NovaDili.turkce), isNot(contains('cloud')));
      for (final cumle in [
        AiCoachSystem.novaYedekCumlesi(NovaDili.ingilizce, ad: 'Deniz'),
        AiCoachSystem.novaYedekCumlesi(NovaDili.ingilizce),
      ]) {
        expect(cumle, isNot(contains('Harikasın')));
        expect(cumle, isNot(contains('Aynen')));
      }
    });
  });

  group('novaKapaliCumlesi', () {
    test('Türkçede servisin mesajını aynen kullanır', () {
      expect(AiCoachSystem.novaKapaliCumlesi(NovaDili.turkce, ClaudeServisi.modelYokMesaji), ClaudeServisi.modelYokMesaji);
    });

    test('İngilizcede Türkçe mesajı karıştırmaz, ne yapılacağını söyler ve ham hata içermez', () {
      final cumle = AiCoachSystem.novaKapaliCumlesi(NovaDili.ingilizce, ClaudeServisi.anahtarGecersizMesaji);
      expect(cumle, isNot(contains('Yapay')));
      expect(cumle, isNot(contains('eğitmen')));
      expect(cumle, contains('new version'));
      expect(cumle, contains('teacher'));
      expect(RegExp(r'error|api|key|http', caseSensitive: false).hasMatch(cumle), isFalse);
    });
  });

  group('Nova dili ayarı', () {
    test('saklanan kod dile çevrilir; bilinmeyen değer Türkçe sayılır', () {
      expect(novaDiliCoz('tr'), NovaDili.turkce);
      expect(novaDiliCoz('en'), NovaDili.ingilizce);
      expect(novaDiliCoz(null), NovaDili.turkce);
      expect(novaDiliCoz('de'), NovaDili.turkce);
    });

    test('kayıt yokken Türkçe okunur, kaydedilen seçim geri okunur', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await novaDiliniOku(), NovaDili.turkce);
      await novaDiliniKaydet(NovaDili.ingilizce);
      expect(await novaDiliniOku(), NovaDili.ingilizce);
      expect((await SharedPreferences.getInstance()).getString('nova_dili'), 'en');
    });
  });

  group('getLiveAdviceForScreen', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Map<String, dynamic> gonderilen(http.Request istek) => jsonDecode(utf8.decode(istek.bodyBytes)) as Map<String, dynamic>;
    final String ingilizceKapali = AiCoachSystem.novaKapaliCumlesi(NovaDili.ingilizce, 'Türkçe mesaj');

    test('seçili dil Claude isteğine yansır', () async {
      final List<Map<String, dynamic>> istekler = [];
      final servis = ClaudeServisi(
        anahtar: 'k',
        istemci: MockClient((istek) async {
          istekler.add(gonderilen(istek));
          return http.Response.bytes(
              utf8.encode(jsonEncode({
                'content': [
                  {'type': 'text', 'text': 'ok'}
                ]
              })),
              200);
        }),
      );
      await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis);
      await novaDiliniKaydet(NovaDili.ingilizce);
      await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis);

      expect(istekler[0]['system'], contains('Türkçe mesaj ver'));
      expect(istekler[0]['messages'][0]['content'], 'Şu an için canlı tavsiyeni ver.');
      expect(istekler[1]['system'], contains('İngilizce mesaj ver'));
      expect(istekler[1]['messages'][0]['content'], 'Give me your live advice for this moment.');
    });

    test('telefondaki ilerleme kaydı ve zor kelimeler isteğin sistem metnine girer', () async {
      final simdi = DateTime(2027, 1, 20, 15);
      final ilerleme = IlerlemeServisi(uidOku: () => null, saat: () => simdi, arkaPlaniIzle: false);
      final tekrar = TekrarServisi(uidOku: () => null, saat: () => simdi);
      ilerleme.testBitti(puan: 7, toplam: 10, seviye: 'A2');
      tekrar.bilemedi('borrow');
      tekrar.bilemedi('borrow');
      tekrar.bilemedi('lend');
      await ilerleme.bosalt();
      await tekrar.bosalt();

      final List<Map<String, dynamic>> istekler = [];
      final servis = ClaudeServisi(
        anahtar: 'k',
        istemci: MockClient((istek) async {
          istekler.add(gonderilen(istek));
          return http.Response.bytes(
              utf8.encode(jsonEncode({
                'content': [
                  {'type': 'text', 'text': 'ok'}
                ]
              })),
              200);
        }),
      );
      await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis, ilerleme: ilerleme, tekrar: tekrar, saat: () => simdi);

      final String sistem = istekler.single['system'] as String;
      expect(sistem, contains('Bugün: 7/10 kelime, 0 okuma, 0 konuşma turu'));
      expect(sistem, contains('Son kelime testi: 7/10 (A2)'));
      expect(sistem, contains('En çok zorlandığı kelimeler: borrow, lend'));
      expect(sistem, contains('Seri: 1 gün (bugün çalıştı)'));
      expect(istekler.single['max_tokens'], ClaudeServisi.tavsiyeTokenSiniri);
      ilerleme.kapat();
    });

    test('Claude yanıtını döndürür', () async {
      final servis = ClaudeServisi(
        anahtar: 'k',
        istemci: MockClient((_) async => http.Response.bytes(
            utf8.encode(jsonEncode({
              'content': [
                {'type': 'text', 'text': 'Go! Harikasın!'}
              ]
            })),
            200)),
      );
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), 'Go! Harikasın!');
    });

    test('hata olursa hata atmaz, yedek cümle döner', () async {
      final servis = ClaudeServisi(anahtar: 'k', istemci: MockClient((_) async => http.Response('{}', 500)));
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), contains('sen devam et'));
      await novaDiliniKaydet(NovaDili.ingilizce);
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), contains('keep pushing forward'));
    });

    test('geçersiz anahtar gibi kalıcı hatada ne yapılacağını seçili dilde söyler', () async {
      final servis = ClaudeServisi(anahtar: 'k', istemci: MockClient((_) async => http.Response('{}', 401)));
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ClaudeServisi.anahtarGecersizMesaji);
      await novaDiliniKaydet(NovaDili.ingilizce);
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ingilizceKapali);
    });

    test('tanınmayan hatada sunucunun ham metnini göstermez', () async {
      const govde = '{"type":"error","error":{"type":"invalid_request_error","message":"Your credit balance is too low."}}';
      final servis = ClaudeServisi(anahtar: 'k', istemci: MockClient((_) async => http.Response(govde, 400)));
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ClaudeServisi.genelHataMesaji);
      await novaDiliniKaydet(NovaDili.ingilizce);
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ingilizceKapali);
    });

    test('yapay zekâ uzaktan kapatıldıysa istek atmaz, bunu seçili dilde söyler', () async {
      var istekSayisi = 0;
      final servis = ClaudeServisi(
        anahtar: 'k',
        uzakAyar: () => const UzakAyarlar(aiAcik: false),
        istemci: MockClient((_) async {
          istekSayisi++;
          return http.Response('{}', 200);
        }),
      );
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ClaudeServisi.aiKapaliMesaji);
      await novaDiliniKaydet(NovaDili.ingilizce);
      final ingilizce = await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis);
      expect(ingilizce, AiCoachSystem.novaAiKapaliCumlesi(NovaDili.ingilizce));
      expect(ingilizce, contains('temporarily turned off'));
      // Genel "yeni sürümü kur" cümlesi değil: güncelleme bu durumu düzeltmez.
      expect(ingilizce, isNot(ingilizceKapali));
      expect(istekSayisi, 0);
    });

    test('anahtar yoksa istek atmaz, bunu seçili dilde söyler', () async {
      var istekSayisi = 0;
      final servis = ClaudeServisi(
        anahtar: '',
        istemci: MockClient((_) async {
          istekSayisi++;
          return http.Response('{}', 200);
        }),
      );
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ClaudeServisi.anahtarYokMesaji);
      await novaDiliniKaydet(NovaDili.ingilizce);
      expect(await AiCoachSystem.getLiveAdviceForScreen('AnaMenu', servis: servis), ingilizceKapali);
      expect(istekSayisi, 0);
    });
  });
}
