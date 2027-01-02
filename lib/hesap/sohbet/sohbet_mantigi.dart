import 'dart:ui' show AppLifecycleState;

import '../mesaj_servisi.dart';

const List<String> _aylar = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

/// İki an yerel saate göre aynı takvim gününde mi.
bool ayniGun(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// Gün ayırıcısında yazan metin: "Bugün", "Dün", "3 Mart" ya da başka yıldaysa "3 Mart 2026".
String gunEtiketi(DateTime gun, DateTime simdi) {
  final g = gun.toLocal();
  final s = simdi.toLocal();
  if (ayniGun(g, s)) return 'Bugün';
  // Takvim günü çıkarılır; saat farkı (yaz saati dahil) sonucu kaydırmasın.
  final dun = DateTime(s.year, s.month, s.day - 1);
  if (g.year == dun.year && g.month == dun.month && g.day == dun.day) return 'Dün';
  final tarih = '${g.day} ${_aylar[g.month - 1]}';
  return g.year == s.year ? tarih : '$tarih ${g.year}';
}

/// Balonun altındaki saat ("09:05"). Zaman henüz yoksa (gönderiliyor) boş.
String mesajSaati(DateTime? zaman) {
  if (zaman == null) return '';
  final yerel = zaman.toLocal();
  String iki(int sayi) => sayi.toString().padLeft(2, '0');
  return '${iki(yerel.hour)}:${iki(yerel.minute)}';
}

/// [mesajlar] en yenisi başta sıralıyken [sira]'daki mesajın üstüne gün ayırıcısı gelir mi:
/// gününün ilk (en eski) mesajıysa evet. Sunucu zamanı henüz gelmemiş mesaj [simdi] sayılır.
bool gunAyiricisiGerekir(List<Mesaj> mesajlar, int sira, DateTime simdi) {
  if (sira >= mesajlar.length - 1) return true;
  return !ayniGun(mesajlar[sira].zaman ?? simdi, mesajlar[sira + 1].zaman ?? simdi);
}

/// Canlı dinlenen son mesajlarla daha önce ekranda olanları birleştirir (en yenisi başta).
///
/// [canli] olduğu gibi başa gelir. [onceki] içinden yalnızca canlı pencerenin en eski
/// mesajından daha eski olanlar eklenir: bunlar ya "Daha eski mesajlar" ile okunmuş ya da
/// yeni mesaj gelince pencereden çıkmıştır. Pencerenin içinde kalması gerekirken canlıda
/// olmayan mesaj (sunucunun reddettiği, geri alınan yazma) atılır.
List<Mesaj> mesajlariBirlestir({required List<Mesaj> canli, required List<Mesaj> onceki}) {
  DateTime? enEski;
  for (final mesaj in canli) {
    final zaman = mesaj.zaman;
    if (zaman != null && (enEski == null || zaman.isBefore(enEski))) enEski = zaman;
  }
  if (enEski == null) return List<Mesaj>.of(canli);
  final kimlikler = {for (final mesaj in canli) mesaj.id};
  final sinir = enEski;
  final eskiler = [
    for (final mesaj in onceki)
      if (!kimlikler.contains(mesaj.id) && mesaj.zaman != null && mesaj.zaman!.isBefore(sinir)) mesaj,
  ]..sort((a, b) => b.zaman!.compareTo(a.zaman!));
  return [...canli, ...eskiler];
}

/// Listedeki, sunucu zamanı bilinen en eski mesajın zamanı; "Daha eski mesajlar" buradan sürer.
DateTime? enEskiZaman(List<Mesaj> mesajlar) {
  DateTime? enEski;
  for (final mesaj in mesajlar) {
    final zaman = mesaj.zaman;
    if (zaman != null && (enEski == null || zaman.isBefore(enEski))) enEski = zaman;
  }
  return enEski;
}

/// [ben]'in yazdığı en yeni mesajın kimliği ([mesajlar] en yenisi başta); yoksa null.
String? sonMesajimKimligi(List<Mesaj> mesajlar, String? ben) {
  if (ben == null) return null;
  for (final mesaj in mesajlar) {
    if (mesaj.gonderen == ben) return mesaj.id;
  }
  return null;
}

/// Kendi son mesajımın altına "Görüldü" yazılır mı.
///
/// Yeni alan kullanılmaz: karşı tarafın okunmamış sayacı 0 ise benim bütün mesajlarımı
/// okumuştur (sayaç ben yazdıkça artar, o sohbeti açınca sıfırlanır). Mesaj henüz sunucuya
/// ulaşmadıysa ya da sohbet belgesi yoksa "Görüldü" yazılmaz.
bool gorulduMu({required Sohbet? sohbet, required String? ben, required Mesaj sonMesajim}) {
  if (sohbet == null || ben == null) return false;
  if (sonMesajim.gonderen != ben || sonMesajim.bekliyor || sonMesajim.zaman == null) return false;
  return sohbet.karsiOkunmamis(ben) == 0;
}

/// Gelen mesajlar şu an okundu sayılabilir mi: uygulama önde ve sohbet sayfası en üstte olmalı.
/// Yaşam döngüsü henüz bildirilmediyse (null) uygulama önde kabul edilir.
bool okunduSayilirMi({required AppLifecycleState? yasamDongusu, required bool rotaUstte}) {
  return rotaUstte && (yasamDongusu == null || yasamDongusu == AppLifecycleState.resumed);
}

/// Gönderilemeyen mesajın metnini yazı kutusuna geri koyar. Kutu boşsa metin olduğu gibi
/// döner; kullanıcı bu arada yeni bir şey yazdıysa eski metin başa eklenir. İkisi birlikte
/// [mesajUzunlukSiniri]'nı aşıyorsa kutuya dokunulmaz (null). Metin zaten kutudaysa
/// (gönderim kutu boşaltılmadan hata verdi) yine dokunulmaz; yoksa metin ikiye katlanırdı.
String? geriKonacakMetin({required String gonderilemeyen, required String kutudaki}) {
  if (kutudaki.trim().isEmpty) return gonderilemeyen;
  if (kutudaki.trim() == gonderilemeyen.trim()) return null;
  final birlesik = '$gonderilemeyen\n$kutudaki';
  return birlesik.length <= mesajUzunlukSiniri ? birlesik : null;
}
