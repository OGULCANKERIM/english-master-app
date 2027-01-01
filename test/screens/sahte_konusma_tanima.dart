import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Telefonun konuşma tanıma eklentisinin yerine geçen sahte kanal.
///
/// Uygulamadan eklentiye giden çağrıları kaydeder ve eklentinin uygulamaya yolladığı
/// bildirimleri (durum, tanınan söz, hata) testten göndermeyi sağlar.
///
/// Bildirim sırası Android eklentisinden (speech_to_text 7.3.0, SpeechToTextPlugin.kt)
/// alınmıştır; testler telefonda olmayan bir sırayı doğrulamasın diye elle durum yollamak
/// yerine [soz], [parcayiBitir] ve [hata] kullanılır:
/// - Dinleme başlarken "listening" gelir.
/// - Dinleme her kapanışta (durdurma, iptal, telefonun parçayı bitirmesi, hata) önce
///   "notListening", sonra o parçada söz yollandıysa "done", yollanmadıysa "doneNoResult" gelir.
/// - Parçanın son sonucu bu bildirimlerden SONRA gelir.
/// - Hata da bu bildirimlerden SONRA gelir.
/// - Dinlemiyorken gelen durdurma ya da iptal bildirim üretmez.
class SahteKonusmaKanali {
  static const MethodChannel kanal = MethodChannel('plugin.csdcorp.com/speech_to_text');

  final List<MethodCall> cagrilar = [];

  /// `initialize` çağrısının yanıtı: false, mikrofon izni verilmemiş demektir.
  bool kurulumSonucu = true;

  /// Telefonda yüklü konuşma tanıma dilleri ("kimlik:ad").
  List<String> yereller = ['tr_TR:Türkçe', 'en_GB:English (UK)'];

  /// true ise `locales` çağrısı hiç yanıt dönmez. Android 13+ eklentisi, cihaz içi konuşma
  /// tanıma yoksa ya da destek sorgusu hata verirse bu çağrıyı yanıtsız bırakır.
  bool yerellerDonmez = false;

  /// true ise `listen` çağrısı reddedilir: eklenti false döner ve hiçbir bildirim yollamaz
  /// (kurulum tamamlanmamışsa ya da eklenti kendini hâlâ dinliyor sanıyorsa böyle olur).
  bool dinlemeReddedilir = false;

  // Eklentinin iki bayrağı: mikrofon açık mı, bu parçada uygulamaya söz yollandı mı.
  bool _dinliyor = false;
  bool _sozYollandi = false;

  /// Telefon şu an dinliyor mu (mikrofon kapalıyken söylenen söz kaybolur).
  bool get dinliyor => _dinliyor;

  TestDefaultBinaryMessenger get _mesajci => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void kur() {
    cagrilar.clear();
    _dinliyor = false;
    _sozYollandi = false;
    _mesajci.setMockMethodCallHandler(kanal, (cagri) async {
      cagrilar.add(cagri);
      switch (cagri.method) {
        case 'initialize':
          return kurulumSonucu;
        case 'listen':
          // Zaten dinliyorken gelen ikinci istek reddedilir.
          if (_dinliyor || dinlemeReddedilir) return false;
          _sozYollandi = false;
          await _dinlemeyiBildir(true);
          return true;
        case 'stop':
        case 'cancel':
          if (!_dinliyor) return false;
          await _dinlemeyiBildir(false);
          return true;
        case 'locales':
          return yerellerDonmez ? Completer<Object?>().future : yereller;
        default:
          return null;
      }
    });
  }

  void kaldir() => _mesajci.setMockMethodCallHandler(kanal, null);

  /// Uygulamanın eklentiye yaptığı [yontem] çağrılarının sayısı.
  int sayi(String yontem) => cagrilar.where((c) => c.method == yontem).length;

  Future<void> _bildir(String yontem, Object deger) async {
    await _mesajci.handlePlatformMessage(
      kanal.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(yontem, deger)),
      (_) {},
    );
  }

  // Eklentideki notifyListening: durum değişmediyse bildirim yollanmaz.
  Future<void> _dinlemeyiBildir(bool dinliyor) async {
    if (_dinliyor == dinliyor) return;
    _dinliyor = dinliyor;
    await _bildir('notifyStatus', dinliyor ? 'listening' : 'notListening');
    if (!dinliyor) await _bildir('notifyStatus', _sozYollandi ? 'done' : 'doneNoResult');
  }

  /// Tanınan söz; [son] true ise parçanın son (kesin) sonucudur. Durdurulan parçanın son
  /// sonucu da telefondan böyle, durdurmadan biraz sonra gelir.
  Future<void> soz(String metin, {bool son = false}) {
    _sozYollandi = true;
    return _bildir(
      'textRecognition',
      jsonEncode({
        'alternates': [
          {'recognizedWords': metin, 'confidence': 0.9}
        ],
        'finalResult': son,
      }),
    );
  }

  /// Telefon kısa bir sessizlikte parçayı kendiliğinden bitirir: dinleme kapanır, ardından
  /// parçanın son sonucu gelir.
  Future<void> parcayiBitir(String metin) async {
    await _dinlemeyiBildir(false);
    await soz(metin, son: true);
  }

  /// Telefonun hata bildirimi (ör. 'error_speech_timeout', 'error_network'): dinleme kapanır,
  /// hata en son gelir. Hiçbir şey duyulmayan parça da böyle ('error_speech_timeout') biter.
  Future<void> hata(String kod) async {
    await _dinlemeyiBildir(false);
    await _bildir('notifyError', jsonEncode({'errorMsg': kod, 'permanent': true}));
  }
}
