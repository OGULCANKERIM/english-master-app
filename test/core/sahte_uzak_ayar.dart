import 'dart:async';

import 'package:yeni_english/core/uzak_ayar.dart';

/// Firebase'in yerine geçen Remote Config okuyucusu.
class SahteUzakAyarOkuyucu implements UzakAyarOkuyucu {
  SahteUzakAyarOkuyucu({this.sakli, this.guncel, this.hazir = true, this.cekimHatasi = false});

  /// Telefonda saklı son değerler (ağa gitmeden okunur).
  Map<String, String>? sakli;

  /// Sunucudaki değerler.
  Map<String, String>? guncel;

  /// false ise Firebase başlatılmamış gibi davranır.
  bool hazir;

  /// true ise çekim hata atar (internet yok).
  bool cekimHatasi;

  /// Verilirse çekim bu tamamlanana kadar bekler (yavaş bağlantı).
  Completer<void>? cekimBekletici;

  int cekimSayisi = 0;

  @override
  Future<Map<String, String>?> sakliDegerler() async => hazir ? (sakli ?? const {}) : null;

  @override
  Future<Map<String, String>?> cek() async {
    if (!hazir) return null;
    cekimSayisi++;
    await cekimBekletici?.future;
    if (cekimHatasi) throw Exception('internet yok');
    return guncel ?? const {};
  }
}
