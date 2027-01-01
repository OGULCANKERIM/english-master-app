import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeni_english/core/claude_servisi.dart';
import 'package:yeni_english/core/nova_dili.dart';
import 'package:yeni_english/core/uzak_ayar.dart';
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
