# Yol haritası

Sırada ne olduğunu ve bilinen eksikleri tutar. Tek tek işler GitHub issue'larında izlenir; bu
dosya büyük resmi ve sırayı gösterir. Buradaki bir madde işe dönüşünce issue açılır.

## Şimdi

- 1.1.2 sürümünde mikrofonun, hesap ve eğitmen ekranlarının telefonda denenmesi
  ([test planı](test-plani.md) 3., 7. ve 8. bölüm). Yapay zekâlı bölümler denendi ve geçti.
- Remote Config'te `current_version` değerinin 1.1.2 yapılması.
- Claude anahtarının süresi 27 Ocak 2027'de doluyor; öncesinde yenilenip secret değiştirilmeli.
- Eski projeden kalan anahtarların iptali (GitHub token, Gemini, Pixabay).

## Sıradaki özellikler

Eğitmen–öğrenci sistemi beş aşama olarak tasarlandı; ilk ikisi bitti.

| Aşama | Konu | Durum |
|---|---|---|
| 1 | Hesaplar ve profiller | Bitti (1.0.0) |
| 2 | Mesajlaşma | Bitti (1.0.0) |
| 3 | Haftalık ödevler ve görevler | Başlanmadı |
| 4 | Sesli görüşme | Başlanmadı; sağlayıcı seçilecek |
| 5 | Rezervasyon, yorum, ders özeti, ödeme | Başlanmadı |

Aşama 5'teki rezervasyonun küçük bir ön hali 1.1.1'de geldi: eğitmenin telefonunda tutulan
speaking randevuları ([karar 0003](kararlar/0003-randevular-telefonda.md)).

## Herkese açık yayından önce kapanması gerekenler

Bunlar bugün testerlarla çalışmayı engellemez, ama uygulama mağazaya ya da tanımadığımız
kullanıcılara açılmadan önce çözülmelidir.

| Eksik | Neden önemli |
|---|---|
| Uygulama kimliği `com.example.yeni_english` | Google Play `com.example` ile başlayan kimliği kabul etmez; sonradan değiştirmek yeni uygulama demektir |
| Yayın imzası yok, APK debug anahtarıyla imzalanıyor | Mağaza kabul etmez. CI her derlemede farklı bir debug anahtarı kullanıyor olabilir; öyleyse yeni sürüm eskisinin üzerine kurulmaz ve tester kaldırıp kurarken telefondaki verisini kaybeder (telefonda doğrulanmadı) |
| Claude anahtarı APK'nın içinde | APK'yı indiren herkes anahtarı çıkarıp harcama yapabilir; çağrılar bir sunucudan geçmeli |
| Gizlilik politikası ve kullanım koşulları yok | Hesap açılıyor, mesaj saklanıyor, metin yapay zekâya gidiyor; mağaza ve KVKK ister |
| Hesap ve veri silme yolu yok | Mağaza kuralı; Firestore kuralları silmeye hiç izin vermiyor |
| Kelime ve video listesi `opensheet.elk.sh` üzerinden geliyor | Denetimimizde olmayan ücretsiz bir servis; kapanırsa üç modül boş kalır |
| Video ve kelime içeriğinin kullanım hakkı belgelenmemiş | Ticari yayında telif sorunu çıkarabilir |
| Lisans dosyası yok | Kodun kimin olduğu ve nasıl kullanılabileceği belirsiz |
| Çökme ve kullanım kaydı yok | Kullanıcıda ne bozulduğunu göremiyoruz |

## Teknik borç

- `lib/screens/speaking_modulu.dart` (yaklaşık 1100 satır) ve `kelime_modulu.dart` (yaklaşık 860
  satır) parçalara bölünmeli.
- Ekran (widget) testi yok; testler yalnızca `lib/core` mantığını ve birkaç yardımcı fonksiyonu
  kapsıyor.
- Randevular Firestore'a taşınmalı; öğrenci randevusunu görebilmeli.
- Reel adları içerikten üretilmiyor; kaynakta başlık yoksa "Reel 17" görünüyor.
- CI yalnızca doküman değişen push'larda da APK derliyor ve dağıtıyor.
- Kök `.gitignore` içinde `.env` yok. İmza dosyaları (`*.jks`, `key.properties`) yalnızca
  `android/` altında yok sayılıyor; kök klasöre konursa depoya girer.
- CI pull request'te çalışmıyor; analiz ve testler birleşmeden önce yalnızca yerelde koşuyor.
- `lib/hesap` için hiç test yok.
- `fix/hata-duzeltmeleri` dalı `main`'e birleşmiş; silinmeli.
- Sürüm etiketi (`v1.0.0`, `v1.1.0`) hiç atılmamış.
- iOS ve web için Firebase ayarı yok.
- Telefona bildirim yok (Blaze planı gerektirir).
