import 'dart:async';

import 'package:yeni_english/hesap/mesaj_servisi.dart';
import 'package:yeni_english/hesap/sohbet/sohbet_kaynagi.dart';

/// Firebase'in yerine geçen sohbet kaynağı: akışları test yönetir, çağrılar sayılır.
class SahteSohbetKaynagi implements SohbetKaynagi {
  SahteSohbetKaynagi({this.ben = 'o1'});

  @override
  final String? ben;

  final StreamController<Sohbet?> sohbet = StreamController<Sohbet?>.broadcast();
  final StreamController<List<Mesaj>> mesajlar = StreamController<List<Mesaj>>.broadcast();

  final List<String> gonderilen = [];
  final List<DateTime> eskiIstekleri = [];
  int okunduSayisi = 0;

  /// Verilirse [gonder] bu hatayla biter.
  Object? gonderHatasi;

  /// Verilirse [gonder] Future döndürmeden, çağrı anında bu hatayı atar
  /// (gerçek serviste oturum düşmüşken olan budur).
  Object? gonderEszamanliHata;

  /// Verilirse [eskiMesajlariGetir] bu hatayla biter (ör. çevrimdışı).
  Object? eskiHatasi;

  /// Verilirse [okunduIsaretle] bu hatayla biter.
  Object? okunduHatasi;

  /// [eskiMesajlariGetir]'in döndüreceği sayfa.
  List<Mesaj> eskiSayfa = const [];

  @override
  Stream<Sohbet?> sohbetiIzle() => sohbet.stream;

  @override
  Stream<List<Mesaj>> mesajlariIzle() => mesajlar.stream;

  @override
  Future<List<Mesaj>> eskiMesajlariGetir(DateTime onceki, int adet) async {
    eskiIstekleri.add(onceki);
    final hata = eskiHatasi;
    if (hata != null) throw hata;
    return eskiSayfa;
  }

  @override
  Future<void> gonder(String metin) {
    final eszamanli = gonderEszamanliHata;
    if (eszamanli != null) throw eszamanli;
    gonderilen.add(metin);
    final hata = gonderHatasi;
    return hata == null ? Future<void>.value() : Future<void>.error(hata);
  }

  @override
  Future<void> okunduIsaretle() async {
    okunduSayisi++;
    final hata = okunduHatasi;
    if (hata != null) throw hata;
  }

  Future<void> kapat() async {
    await sohbet.close();
    await mesajlar.close();
  }
}

Mesaj mesaj(String id, String gonderen, String metin, DateTime? zaman, {bool bekliyor = false}) =>
    Mesaj(id: id, gonderen: gonderen, metin: metin, zaman: zaman, bekliyor: bekliyor);

Sohbet sohbetBelgesi({int okunmamisOgrenci = 0, int okunmamisEgitmen = 0}) => Sohbet(
      ogrenciId: 'o1',
      egitmenId: 'e1',
      sonMesaj: '',
      okunmamisOgrenci: okunmamisOgrenci,
      okunmamisEgitmen: okunmamisEgitmen,
    );
