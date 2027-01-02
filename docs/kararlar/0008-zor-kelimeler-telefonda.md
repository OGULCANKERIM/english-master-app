# 0008 – Zor kelimeler destesi telefonda; günlük hedef ve seri ilerleme haritasında

Tarih: 2027-01-02 · Durum: Geçerli

## Durum ve sorun

Teslim planının 4. aşaması iki yeni veri getirdi:

- Öğrencinin bilemediği kelimelerin destesi ve her kelimenin tekrar günü (aralıklı tekrar).
- Günlük hedefin sayıları (bugün çalışılan kelime, okuma, konuşma) ve kesintisiz gün serisi.

[Karar 0007](0007-ilerleme-ozeti-users-belgesinde.md) ile aynı kısıtlar geçerlidir: Firestore
kuralları bu ortamdan yayınlanamıyor; öğrencinin `users/{uid}` belgesindeki `ilerleme` haritasına
yalnızca sayı, puan ve tarih yazılır, içerik yazılmaz; Spark kotasında yazma seyrek olmalıdır.

## Seçenekler

- **Desteyi `ilerleme` haritasına ya da `users` belgesine yazmak:** telefon değişince deste geri
  gelir ve eğitmen görebilir; ama kelime listesi içeriktir (0007'nin "içerik yazılmaz" kuralını
  bozar), belgeyi yüzlerce girişle büyütür ve her kaydırmada değiştiği için yazma sıklığını artırır.
- **Desteyi alt koleksiyonda tutmak:** doğru yer burasıdır; ama yeni kural ve konsoldan yayın ister.
- **Desteyi yalnızca telefonda tutmak (seçildi):** kural ve yazma gerektirmez.
- **Günlük sayaçları ve seriyi ayrı bir yerde tutmak:** gerek yok; bunlar sayıdır ve özetle aynı
  anda değişir.

## Karar

- Zor kelimeler destesi yalnızca telefonda durur (`zor_kelimeler_<uid>`, SharedPreferences): kelime
  başına kutu, tekrar günü ve yanlış sayısı. Firestore'a hiçbir parçası yazılmaz.
- Günlük sayaçlar (`gunKelime`, `gunOkuma`, `gunKonusma`), seri (`seri`) ve anlama sorularının
  toplamı (`anlamaDogru`, `anlamaToplam`) var olan `ilerleme` haritasına eklenir. Hepsi sayıdır;
  ayrı bir yazma yapılmaz, var olan seyrek yazmayla gider.
- Günlük hedef uygulamada sabittir (10 kelime ve bir okuma ya da konuşma turu); belgede ya da
  Remote Config'te hedef alanı yoktur.

`firestore.rules` değişmedi.

## Sonuçları

- Deste telefon değişince ya da uygulama kaldırılınca sıfırlanır; eğitmen öğrencinin hangi
  kelimelerde zorlandığını göremez. Öğrenci isterse kelime testi sonucunu (yalnızca sayılar)
  "Eğitmenime gönder" ile yollar.
- Seri ve günlük sayılar telefonla birlikte taşınır ve eğitmene görünür. Eski sürümün yazdığı
  haritada bu alanlar yoktur; okunurken 0 sayılır ve seri aktif günlerden hesaplanır. Eski sürüm
  yeni alanları tanımaz: aynı hesap eski ve yeni sürümde birlikte kullanılırsa eski sürümün yazması
  bu alanları belgeden düşürür, yeni sürüm sonraki açılışta telefondaki değerle yeniden yazar.
- Hedefi değiştirmek yeni APK ister. Hedef eğitmene göre ayarlanacaksa ödevlerle birlikte (yol
  haritası 3.8) yeni bir yapı gerekir.
- Desteyi hesaba taşımak istenirse alt koleksiyon ve kural yayını gerekir; telefondaki kayıt o gün
  ilk yüklemede belgeye aktarılabilir.
