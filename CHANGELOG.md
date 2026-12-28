# Değişiklik günlüğü

Bu dosya uygulamanın kullanıcıya görünen değişikliklerini ve projenin kayda değer öteki
değişikliklerini sürüm sürüm tutar. Biçim
[Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) düzenini, sürüm numaraları
[Anlamsal Sürümleme](https://semver.org/lang/tr/) kuralını izler.

Yeni bir değişiklik önce "Yayımlanmamış" başlığına yazılır; sürüm çıkarken o başlık sürüm
numarasına ve tarihe çevrilir ([sürüm süreci](docs/surum-sureci.md)).

## Yayımlanmamış

### Eklendi

- Ayarlar ekranında "Nova's Language": Nova'nın tavsiyeleri Türkçe ya da İngilizce yazılır;
  varsayılan Türkçedir ve seçim telefonda saklanır.

### Değişti

- CI: pull request'lerde yalnızca `flutter analyze` ve `flutter test` koşar (APK derlenmez,
  dağıtılmaz, secret kullanılmaz). Yalnızca doküman değişen `main` push'larında APK derlenmez ve
  testerlara boş sürüm gitmez.
- Testler: `lib/hesap` mantığı için birim testleri, Ayarlar ekranı ve hesap ekranlarının ortak
  parçaları için ilk widget testleri eklendi.
- Kök `.gitignore` artık `.env`, `*.jks`, `*.keystore` ve `key.properties` dosyalarını yok sayar.

### Düzeltildi

- Nova artık tek dilde cevap verir; İngilizce cümlelerin arasına Türkçe ünlemler karıştırmaz.
  Bağlantı sorunu mesajları da seçili dildedir.

## 1.1.2 – 2026-12-28

### Eklendi

- Proje dokümanları: katkı rehberi, mimari, kurulum, sürüm süreci, test planı, karar kayıtları ve
  yol haritası.
- Ayarlar ekranının altında kurulu sürüm numarası görünür.

### Düzeltildi

- Voice Studio'da sohbet açıkken telefonun geri tuşu ana menüye değil, konu ekranına döner.
- Voice Studio'da hata ve uyarı balonlarında "Translate" düğmesi çıkmaz; turuncu çerçeveyle
  ayrılır.
- Claude anahtarı geçersizse hata mesajı, uygulamanın yeni anahtarla yeniden derlenmesi gerektiğini
  söyler.

## 1.1.1 – 2026-11-20

`main` dalına 1.1.2 ile birlikte, 2026-12-28'de alındı.

### Eklendi

- Voice Studio'da yeni ses girişi: konuşma yazı kutusuna düşer, cümle arasındaki kısa duraklamada
  kesilmez, susunca mesaj kendiliğinden gönderilir. Otomatik gönderme kapatılabilir.
- Voice Studio'da klavyeyle mesaj yazma.
- Eğitmen Paneli'nde speaking randevuları: eğitmen kendi öğrencilerini ekler, her birine haftalık
  gün ve saat verir.
- Favori reels listesinde küçük önizleme ve yeniden adlandırma.
- Derleme sırasında Claude anahtarının gerçek isteklerle denenmesi.

### Değişti

- Reels videoları önceden indirilip telefonda saklanır; geçişler daha akıcıdır. Açılmayan videoda
  "tekrar dene" düğmesi çıkar.
- Reel adları kaynaktaki başlıktan alınır; başlık yoksa "Reel 17" gibi bir ad verilir.

## 1.1.0 – 2026-11-19

`main` dalına 1.1.2 ile birlikte, 2026-12-28'de alındı.

### Eklendi

- Reading Lounge: seviyeye göre üretilen metni sesli okuma ve telaffuz puanı.
- Word Match: İngilizce–Türkçe kelime eşleştirme oyunu.
- Nova: ana menüde ve öğrenme modüllerinde duruma göre tavsiye veren yapay zekâ koçu.
- Voice Studio'da 5 karakter, konu kütüphanesi, mesaj çevirisi, ipuçları ve kayıtlı sohbetler.
- Kelime kartlarında resim (Pixabay anahtarı verilirse).
- Açılış ekranı, yeni ana menü, 5 tema ve ayarlar ekranı.

### Değişti

- `lib/main.dart` içindeki kod `lib/core`, `lib/screens` ve `lib/services` klasörlerine bölündü
  (`lib/hesap` 1.0.0'da zaten ayrıydı).
- Bütün yapay zekâ özellikleri Claude kullanır.
- Reels ve favoriler yeni arayüze geçti; kayıtlı favoriler korundu.

## 1.0.0 – 2026-11-19

`main` dalındaki sürüm.

### Eklendi

- E-posta ve şifreyle hesap, öğrenci ve eğitmen profilleri, eğitmen seçme.
- Öğrenci ile seçtiği eğitmen arasında birebir mesajlaşma.
- Kelime kartları, quiz, reels ve favoriler.
- Claude ile konuşma pratiği.
- Uygulama içi güncelleme penceresi (Remote Config).
- GitHub Actions ile otomatik APK derleme ve Firebase App Distribution'a dağıtım.

### Güvenlik

- API anahtarları koddan çıkarıldı; anahtarlar derleme sırasında verilir.
