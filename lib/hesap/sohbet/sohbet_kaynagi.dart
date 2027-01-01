import '../hesap_servisi.dart';
import '../mesaj_servisi.dart';

/// Sohbet ekranının veri kaynağı. Ekran Firebase'e doğrudan değil buradan ulaşır;
/// testte sahte bir kaynak verilir.
abstract class SohbetKaynagi {
  /// Giriş yapan kullanıcının uid'si; giriş yoksa null.
  String? get ben;

  /// Sohbet belgesi; henüz mesaj yazılmadıysa null yayınlar.
  Stream<Sohbet?> sohbetiIzle();

  /// Son [canliMesajSiniri] mesaj, en yenisi başta.
  Stream<List<Mesaj>> mesajlariIzle();

  /// [onceki] anından eski en çok [adet] mesajı bir kez okur, en yenisi başta.
  Future<List<Mesaj>> eskiMesajlariGetir(DateTime onceki, int adet);

  /// Mesajı gönderir; dönen Future sunucu onaylayınca tamamlanır.
  Future<void> gonder(String metin);

  /// Giriş yapan tarafın okunmamış sayacını sıfırlar.
  Future<void> okunduIsaretle();
}

/// [MesajServisi] üzerinden Firestore'a giden gerçek kaynak.
class FirestoreSohbetKaynagi implements SohbetKaynagi {
  const FirestoreSohbetKaynagi({required this.ogrenciId, required this.egitmenId});

  final String ogrenciId;
  final String egitmenId;

  @override
  String? get ben => HesapServisi.uid;

  @override
  Stream<Sohbet?> sohbetiIzle() => MesajServisi.sohbetiIzle(ogrenciId, egitmenId);

  @override
  Stream<List<Mesaj>> mesajlariIzle() => MesajServisi.mesajlariIzle(ogrenciId, egitmenId);

  @override
  Future<List<Mesaj>> eskiMesajlariGetir(DateTime onceki, int adet) =>
      MesajServisi.eskiMesajlariGetir(ogrenciId, egitmenId, onceki: onceki, adet: adet);

  @override
  Future<void> gonder(String metin) =>
      MesajServisi.gonder(ogrenciId: ogrenciId, egitmenId: egitmenId, metin: metin);

  @override
  Future<void> okunduIsaretle() => MesajServisi.okunduIsaretle(ogrenciId, egitmenId);
}
