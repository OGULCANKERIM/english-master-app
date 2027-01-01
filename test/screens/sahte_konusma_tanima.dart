import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Telefonun konuşma tanıma eklentisinin yerine geçen sahte kanal.
///
/// Uygulamadan eklentiye giden çağrıları kaydeder ve eklentinin uygulamaya yolladığı
/// bildirimleri (durum, tanınan söz, hata) testten göndermeyi sağlar.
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

  TestDefaultBinaryMessenger get _mesajci => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void kur() {
    cagrilar.clear();
    _mesajci.setMockMethodCallHandler(kanal, (cagri) async {
      cagrilar.add(cagri);
      switch (cagri.method) {
        case 'initialize':
          return kurulumSonucu;
        case 'listen':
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

  /// Eklentinin durum bildirimi: 'listening', 'notListening', 'done', 'doneNoResult'.
  Future<void> durum(String durum) => _bildir('notifyStatus', durum);

  /// Tanınan söz; [son] true ise parçanın son (kesin) sonucudur.
  Future<void> soz(String metin, {bool son = false}) => _bildir(
        'textRecognition',
        jsonEncode({
          'alternates': [
            {'recognizedWords': metin, 'confidence': 0.9}
          ],
          'finalResult': son,
        }),
      );

  /// Eklentinin hata bildirimi (ör. 'error_speech_timeout', 'error_network').
  Future<void> hata(String kod) => _bildir('notifyError', jsonEncode({'errorMsg': kod, 'permanent': true}));

  /// Telefonun bir parçayı bitirirken yolladığı sıra: dinleme kapanır, son sonuç gelir, "done".
  Future<void> parcayiBitir(String metin) async {
    await durum('notListening');
    await soz(metin, son: true);
    await durum('done');
  }
}
