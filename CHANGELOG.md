# Değişiklik günlüğü

Bu dosya uygulamanın kullanıcıya görünen değişikliklerini ve projenin kayda değer öteki
değişikliklerini sürüm sürüm tutar. Biçim
[Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) düzenini, sürüm numaraları
[Anlamsal Sürümleme](https://semver.org/lang/tr/) kuralını izler.

Yeni bir değişiklik önce "Yayımlanmamış" başlığına yazılır; sürüm çıkarken o başlık sürüm
numarasına ve tarihe çevrilir ([sürüm süreci](docs/surum-sureci.md)).

## Yayımlanmamış

Bu bölüm 1.2.0 sürümünde çıkacak; sürüm numarası 1.2.0 olarak ayarlandı, başlık sınıfa dağıtım
sırasında kapatılır ([sürüm süreci](docs/surum-sureci.md)).

### Eklendi

- Kayıt formu seviyeyi sorar (A2 seçili gelir); seçilen seviye profile yazılır ve sonradan
  Profilim'den değiştirilebilir. Kayıt, profil ve randevu formlarında C2 de seçilebilir.
- Ana menünün başlığına mesaj düğmesi eklendi; okunmamış mesaj varsa üstünde sayısı yazar ve
  dokununca "My Tutor" kartının açtığı ekran açılır.
- Voice Studio'daki bütün karakterler sabit bir güvenlik kuralına uyar: romantik ya da cinsel
  içerik, aşağılama ve hakaret yok; kişisel bilgi istenmez; konu dışına çıkılırsa İngilizce
  pratiğine dönülür.
- Voice Studio'da öğretmen, hangi karakter seçilirse seçilsin, dil hatasını yanıtının ilk
  cümlesinde kısaca düzeltir ve dilini öğrencinin seviyesine göre seçer (yeni başlayan sohbetlerde).
- Eğitmen Profilim'de kendi seviyesini seçebilir. Seçim yalnızca o telefonda saklanır; Reading,
  Voice Studio ve Nova eğitmen için bu seviyeyle açılır.
- Ayarlar ekranında "Nova's Language": Nova'nın tavsiyeleri Türkçe ya da İngilizce yazılır;
  varsayılan Türkçedir ve seçim telefonda saklanır.

### Değişti

- Reading'de okuma parça parça dinlenir: nefes almak için durmak okumayı yarıda kesmez;
  değerlendirme aynı mikrofona ikinci kez dokununca ya da bir süre susunca yapılır. Mikrofon izni
  ekran açılırken değil ilk mikrofon dokunuşunda istenir; izin yoksa ne yapılacağını söyleyen
  açıklama ekranda kalır.
- Voice Studio "Classic Tutor" ile açılır; "Toxic Teacher" ve "Charming Partner" karakterleri ile
  "Modern Dating" konusu kaldırıldı, "Soft & Sexy (US)" sesinin adı "Soft (US)" oldu.
- "My Tutor" kartı ana menüde en üste ve tam genişliğe taşındı; eğitmen hesabında "My Students"
  yazar. Başlıktaki "ENGLISH MASTER" yazısı düğmelerin yanına sığsın diye iki satırdır.
- Eğitmen hesabında konuşma, okuma ve Nova profil belgesindeki seviye yerine telefonda kayıtlı
  seviyeyi, o da yoksa A2'yi kullanır.
- Voice Studio'da ipucu önerileri romantik, cinsel ya da hakaret içeren cümle önermeyecek şekilde
  sınırlandı.
- Uygulama kalıcı bir anahtarla imzalanır: yeni sürüm eskisinin üzerine kurulur; telefondaki
  favoriler, kayıtlı sohbetler ve randevular silinmez (kalıcı imzaya geçilen ilk sürümde herkes
  son bir kez kaldırıp yeniden kurar).
- Dağıtım: sürümler eğitmene ve öğrencilere yalnızca `v*` sürüm etiketi atılınca, App
  Distribution'daki `sinif` grubuna sürüm notuyla gider; `main` push'ları yalnızca `testerlar`
  grubuna dağıtılır. Derleme elle başlatılırken Claude anahtarı denemesi atlanabilir. Dağıtım
  eylemi doğrulanmış bir sürüme sabitlendi.
- Sürüm etiketi derlemesi sınıfa dağıtmadan önce şu durumlarda durur: etiketin adı `pubspec.yaml`
  sürümüyle aynı değilse, etiketlenen commit `main`'de değilse, imza secret'ları ya da
  `ANTHROPIC_API_KEY` tanımlı değilse, APK'nın imzası denetlenemiyorsa. `main` derlemesi bu
  durumlarda uyarı verip sürer; imza doğrulaması başarısızsa her derleme durur.
- CI: pull request'lerde yalnızca `flutter analyze` ve `flutter test` koşar (APK derlenmez,
  dağıtılmaz, secret kullanılmaz). Yalnızca doküman değişen `main` push'larında APK derlenmez ve
  testerlara boş sürüm gitmez.
- Yapay zekâ hatalarının teknik ayrıntısı yayın sürümünde telefon günlüğüne yazılmaz.
- Testler: hesap mantığı, ana menü, giriş ve randevu formları, Reading ve Voice Studio'nun dinleme
  akışı için birim ve widget testleri eklendi.
- Kök `.gitignore` artık `.env`, `*.jks`, `*.keystore` ve `key.properties` dosyalarını yok sayar.

### Düzeltildi

- Reading ve Voice Studio'ya ikinci kez girildiğinde (ya da birinden ötekine geçildiğinde) okuma
  puanlaması, sessizlikte otomatik bitirme ve mikrofon hata uyarıları artık çalışır.
- Reading'de mikrofon hataları (internet yok, ses duyulmadı, izin yok) Türkçe uyarıyla gösterilir.
  Reading ve Voice Studio dinleme dilini telefonda yüklü İngilizceden seçer; telefon dil listesini
  vermezse mikrofon en çok 2 saniye bekleyip İngilizce (US) ile dinler, telefonun dili Türkçe olsa
  da Türkçe dinlemez.
- Reading ve Voice Studio'da uzun, duraklamalı okuma ya da konuşma yarıda kesilmez. Reading'de
  cümleyi okur okumaz durdurmak okumayı kaybettirmez; değerlendirme sürerken aynı mikrofona basmak
  okumayı silmez.
- Yapay zekâ yanıt veremediğinde Reading, Voice Studio ve Nova İngilizce teknik metin ya da
  sunucunun ham mesajı yerine ne yapılacağını söyleyen kısa bir Türkçe mesaj gösterir. Voice
  Studio'da ipucu alınamadığında hata, ipucu penceresinde değil kısa bir uyarı olarak çıkar.
- Yeni hesaplar sorulmadan A1 olmaz; eğitmen öğrencisinin kayıtta seçtiği seviyeyi görür.
- Eğitmen Paneli'ndeki randevu listesi "Elif Kaya" ve "Can Demir" adlı örnek öğrencilerle dolmaz;
  eski sürümden kalan, dokunulmamış örnek kayıtlar da listeden kalkar.
- Adı emojiyle başlayan kullanıcının avatarı hata vermeden çizilir; bir öğrencinin adı eğitmenin
  listesini bozamaz.
- Kayıt, profil ve randevu formlarındaki seviye ve gün seçenekleri açık temalarda da okunur.
- Eğitmen hesabında ana menü kartı "Chat with your tutor" yerine "Message your students" yazar.
- Nova tek dilde cevap verir; İngilizce cümlelerin arasına Türkçe ünlemler karıştırmaz. Bağlantı
  sorunu mesajları da seçili dildedir.

### Kaldırıldı

- APK artık GitHub Actions artifact'ı olarak yüklenmez (depo herkese açık ve APK'nın içinde Claude
  anahtarı var); kurulum yalnızca App Distribution'dan yapılır.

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
