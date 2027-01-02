import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/tekrar.dart';
import 'hesap_servisi.dart';

/// "Zor kelimelerim" destesini telefonda saklar ve kelime ekranlarının "bildi / bilemedi"
/// bildirimlerini desteye işler.
///
/// Kurallar:
/// - **Yalnızca telefon.** Deste SharedPreferences'ta durur; Firestore'a hiçbir şey yazılmaz
///   (kelime listesi içeriktir, `ilerleme` haritasına yalnızca sayı yazılır). Telefon değişince
///   ya da uygulama kaldırılınca deste sıfırlanır.
/// - **Kayıt kimliğe bağlıdır.** Her hesabın ayrı destesi vardır (`zor_kelimeler_<uid>`),
///   girişsiz kullanımın destesi ayrıdır (`zor_kelimeler_misafir`). Girişsizken biriken deste
///   hesaba devredilmez.
/// - **Hata fırlatmaz.** Telefona yazılamazsa sessizce geçilir; ekran beklemez.
class TekrarServisi {
  TekrarServisi({String? Function()? uidOku, DateTime Function()? saat})
    : _uidOku = uidOku ?? (() => HesapServisi.uid),
      _saat = saat ?? DateTime.now;

  /// Uygulamanın kullandığı tekil servis. Ekran testleri burayı girişsiz bir servisle değiştirir.
  static TekrarServisi varsayilan = TekrarServisi();

  static const String _misafir = 'misafir';
  static const String _anahtar = 'zor_kelimeler_';

  final String? Function() _uidOku;
  final DateTime Function() _saat;

  final ValueNotifier<TekrarDestesi> _deste = ValueNotifier<TekrarDestesi>(
    TekrarDestesi.bos,
  );

  /// Şu anki kimliğin destesi. İlk [yukle] ya da ilk olaydan önce boştur.
  ValueListenable<TekrarDestesi> get deste => _deste;

  /// Servisin "bugün"ü; ekranlar tekrarı gelenleri bununla sorar.
  DateTime get bugun => _saat();

  Future<void>? _kuyruk;
  String? _kimlik;

  /// Kelime bilinemedi: desteye girer ya da 1. kutuya döner.
  void bilemedi(String kelime) =>
      _isle((deste, bugun) => deste.bilemedi(kelime, bugun));

  /// Kelime bilindi: destedeyse ve tekrarı geldiyse bir üst kutuya çıkar.
  void bildi(String kelime) =>
      _isle((deste, bugun) => deste.bildi(kelime, bugun));

  /// Şu anki kimliğin destesini yükler ve döndürür. Hata fırlatmaz.
  Future<TekrarDestesi> yukle() async {
    try {
      await _sirala(_hazirla);
    } catch (e) {
      debugPrint('Zor kelimeler yüklenemedi: $e');
    }
    return _deste.value;
  }

  /// Sıradaki telefon işlemlerinin bitmesini bekler.
  @visibleForTesting
  Future<void> bosalt() => _kuyruk ?? Future<void>.value();

  String _guvenliKimlik() {
    try {
      return _uidOku() ?? _misafir;
    } catch (e) {
      debugPrint('Oturum okunamadı: $e');
      return _misafir;
    }
  }

  Future<T> _sirala<T>(Future<T> Function() isi) {
    final onceki = _kuyruk;
    final Future<T> sonuc = onceki == null
        ? Future<T>.sync(isi)
        : onceki.then((_) => isi());
    late final Future<void> kuyruk;
    kuyruk = sonuc.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_kuyruk, kuyruk)) _kuyruk = null;
    });
    _kuyruk = kuyruk;
    return sonuc;
  }

  void _isle(TekrarDestesi Function(TekrarDestesi deste, DateTime bugun) olay) {
    unawaited(
      _sirala(() async {
        await _hazirla();
        final yeni = olay(_deste.value, _saat());
        if (identical(yeni, _deste.value)) return;
        _deste.value = yeni;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            '$_anahtar$_kimlik',
            jsonEncode(yeni.haritaya()),
          );
        } catch (e) {
          debugPrint('Zor kelimeler telefona yazılamadı: $e');
        }
      }).catchError((Object e) => debugPrint('Zor kelime kaydedilemedi: $e')),
    );
  }

  /// Oturumdaki kimlik değiştiyse (giriş, çıkış, başka hesap) o kimliğin destesini yükler.
  Future<void> _hazirla() async {
    final kimlik = _guvenliKimlik();
    if (kimlik == _kimlik) return;
    var deste = TekrarDestesi.bos;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ham = prefs.getString('$_anahtar$kimlik');
      if (ham != null) deste = TekrarDestesi.haritadan(jsonDecode(ham));
    } catch (e) {
      debugPrint('Zor kelimeler okunamadı: $e');
    }
    _kimlik = kimlik;
    _deste.value = deste;
  }
}
