# Kurulum

Projeyi sıfırdan ayağa kaldırmak için bir kez yapılan işler. Günlük çalıştırma komutları
[README](../README.md#çalıştırma) dosyasındadır.

## Geliştirme bilgisayarı

| Gerekli | Sürüm |
|---|---|
| Flutter | 3.47.7 (CI ile aynı) |
| Dart | Flutter 3.47.7 ile gelen sürüm (ayrıca kurulmaz) |
| JDK | 17 (yalnızca yerelde APK derlemek için) |

```bash
git clone https://github.com/OGULCANKERIM/english-master-app.git
cd english-master-app
flutter pub get
flutter test
```

Yerelde APK derlemek zorunlu değildir; APK'yı GitHub Actions derler.

## GitHub Secrets

Depo → Settings → Secrets and variables → Actions:

| Ad | Zorunlu | Nereden alınır |
|---|---|---|
| `ANTHROPIC_API_KEY` | Yapay zekâ ve sınıfa dağıtım için evet | Anthropic Console → API Keys |
| `FIREBASE_APP_ID` | Evet | Firebase konsolu → Project settings → Android uygulaması → App ID |
| `FIREBASE_TOKEN` | Evet | `firebase login:ci` komutunun çıktısı |
| `PIXABAY_API_KEY` | Hayır | pixabay.com/api/docs |
| `ANDROID_KEYSTORE_BASE64` | Sınıfa dağıtım için evet | [Kalıcı imza anahtarı](#kalıcı-imza-anahtarı), 2. adım |
| `ANDROID_KEYSTORE_PASSWORD` | Sınıfa dağıtım için evet | [Kalıcı imza anahtarı](#kalıcı-imza-anahtarı), 1. adım |
| `ANDROID_KEY_ALIAS` | Sınıfa dağıtım için evet | [Kalıcı imza anahtarı](#kalıcı-imza-anahtarı), 1. adım |
| `ANDROID_KEY_PASSWORD` | Sınıfa dağıtım için evet | [Kalıcı imza anahtarı](#kalıcı-imza-anahtarı), 1. adım |

`ANTHROPIC_API_KEY` eksikse `main` derlemesi uyarı verip devam eder ve yapay zekâ özellikleri
telefonda "Yapay zekâ bu sürümde bağlı değil" mesajı gösterir; sürüm etiketi (`v*`) derlemesi ise
durur ve sınıfa APK gitmez. `FIREBASE_APP_ID` ya da `FIREBASE_TOKEN`
eksikse APK derlenir ama dağıtılamaz. Dört `ANDROID_` secret'ı eksikken ne olduğu
[Kalıcı imza anahtarı](#kalıcı-imza-anahtarı) bölümündedir.

`FIREBASE_TOKEN` almak ve kuralları komut satırından yayımlamak için Firebase CLI gerekir:

```bash
npm install -g firebase-tools
firebase login:ci
```

## Kalıcı imza anahtarı

Android bir güncellemeyi ancak önceki sürümle aynı anahtarla imzalanmışsa mevcut kurulumun üzerine
kurar. Bu yüzden anahtar bir kez üretilir, GitHub Secrets'a konur ve bir daha değişmez. Anahtarı
uygulama sahibi kendi bilgisayarında üretir; depoda ya da CI'da üretilmez.

1. **Anahtarı üret.** Depo klasörünün dışında bir klasörde bir kez çalıştır (`keytool` JDK ile
   gelir):

   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias english-master
   ```

   Komut bir parola ile ad ve kurum bilgisi sorar. Parolada yalnızca İngilizce harf ve rakam
   kullan; boşluk, ters bölü ya da Türkçe harf varsa derleme durur.
2. **Dosyayı base64 metnine çevir.**

   Windows PowerShell (çıktıyı doğrudan panoya kopyalar):

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\upload-keystore.jks")) | Set-Clipboard
   ```

   bash (Linux, macOS, Git Bash):

   ```bash
   base64 < upload-keystore.jks | tr -d '\n'
   ```

3. **Dört secret'ı gir.** Depo → Settings → Secrets and variables → Actions → New repository secret:

   | Ad | Değer |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | 2. adımın çıktısı |
   | `ANDROID_KEYSTORE_PASSWORD` | 1. adımda verdiğin parola |
   | `ANDROID_KEY_ALIAS` | `english-master` |
   | `ANDROID_KEY_PASSWORD` | Aynı parola (bu komutla üretilen PKCS12 dosyasında anahtarın ayrı parolası olmaz; farklı girilirse derleme "Imza parolalari farkli" uyarısı verir ve imzalama görevinde durur) |

   Parolayı ve base64 metnini sohbete, issue'ya ya da depoya yazma; doğrudan Secrets ekranına gir.
4. **Yedekle.** `upload-keystore.jks` dosyasını ve parolayı depo dışında en az iki ayrı yerde sakla
   (ör. parola yöneticisi ve harici disk). GitHub bir secret'ı geri göstermez. Dosya ya da parola
   kaybolursa aynı anahtarla bir daha imzalanamaz: yeni anahtarla çıkan sürüm eskisinin üzerine
   kurulmaz, herkes uygulamayı kaldırıp yeniden kurar ve telefondaki verisini (favoriler, kayıtlı
   sohbetler, randevular) kaybeder.
5. **Denetle.** Sonraki derlemede GitHub → Actions → çalışmanın özetinde "APK kalici anahtarla
   imzalanacak. Sertifika SHA-256: …" notu çıkar. Bu değer her derlemede aynı olmalıdır.

Dört secret'tan biri eksikse derleme uyarı verip APK'yı eskisi gibi o derlemeye özel bir debug
anahtarıyla imzalar; sürüm etiketi (`v*`) derlemesi ise durur. Yerelde `android/key.properties`
dosyası olmadığı için yerel derleme de debug anahtarıyla imzalanır; bir şey yapmak gerekmez.

Kalıcı anahtarla imzalanan ilk sürüm, debug anahtarıyla imzalanmış eski kurulumların üzerine
kurulmaz: o sürümde herkes son bir kez uygulamayı kaldırıp yeniden kurar ve telefondaki veri
silinir. Sonraki sürümler üzerine kurulur. Bu yüzden secret'lar, hocaya ve öğrencilere ilk APK
gitmeden ve hoca gerçek randevu girmeden önce girilmelidir.

## Firebase

[Firebase konsolu](https://console.firebase.google.com) → `english-master-devops` projesi:

1. **Girişi aç:** Build → Authentication → Sign-in method → Email/Password → Enable → Save.
2. **Veritabanını oluştur:** Build → Firestore Database → Create database → konum seç →
   "Start in production mode" → Create.
3. **Kuralları yükle:** Firestore Database → Rules sekmesi → kutudaki her şeyi sil,
   `firestore.rules` dosyasının içeriğini yapıştır → Publish.
   Komut satırından: `firebase deploy --only firestore:rules --project english-master-devops`
4. **Remote Config:** Remote Config → `current_version` adında bir parametre ekle, değeri
   yayımdaki sürüm numarası olsun (ör. `1.1.1`).
5. **App Distribution:** App Distribution → Testers & Groups → `testerlar` ve `sinif` adında iki
   grup aç ([tester eklemek](#tester-eklemek), [sınıfı eklemek](#sınıfı-eklemek)).

`firestore.rules` dosyası her değiştiğinde 3. adım tekrarlanır; dosyanın depoya girmesi kuralları
yayımlamaz.

## Birini eğitmen yapmak

Herkes öğrenci olarak kayıt olur. Eğitmen rolünü uygulama sahibi verir:

1. Kişi uygulamadan kayıt olur.
2. Firebase konsolu → Firestore Database → Data → `users` → o kişinin belgesi.
3. `rol` alanını `ogrenci` yerine `egitmen` yap → Update.

Hangi belgenin kime ait olduğu `ad` alanından anlaşılır. Belge kimliği, Authentication → Users
listesindeki "User UID" ile aynıdır.

## Tester eklemek

`testerlar` grubu, `main` dalına gelen her kod push'unun APK'sını alır; sürümü sınıftan önce deneyen
kişiler içindir. Firebase konsolu → App Distribution → Testers & Groups → `testerlar` grubuna
kişinin e-postasını ekle. Kişi davet e-postasındaki bağlantıdan App Tester uygulamasını kurar;
sonraki her sürüm ona bildirim olarak gelir.

## Sınıfı eklemek

`sinif` grubu hoca ve öğrenciler içindir; yalnızca sürüm etiketiyle (`v*`) çıkan sürümleri alır
([sürüm süreci](surum-sureci.md)). Grubu uygulama sahibi konsoldan bir kez açar:

1. **Grubu aç.** Firebase konsolu → App Distribution → Testers & Groups → Add group → grup adı
   `sinif` (küçük harf, `i` ile). Konsol grubun altında bir takma ad (alias) gösterir; CI grubu bu
   takma adla arar, `sinif` olduğunu denetle. Grubu ilk sürüm etiketinden önce aç: grup yoksa
   etiket derlemesinin dağıtım adımı hata verir.
2. **Hocayı ekle.** Hocanın e-postasını `sinif` grubuna ekle.
3. **Davet bağlantısı üret.** App Distribution → Invite links → New invite link → grup olarak
   `sinif` seç → bağlantıyı kopyala ve hocaya ver. Hoca bağlantıyı öğrencilerle paylaşır; böylece
   öğrencilerin e-postalarını tek tek konsola girmek gerekmez.
4. **Öğrenci ne yapar.** Bağlantıyı Android telefonunda açar, Google hesabının e-postasını yazar,
   gelen e-postadaki daveti kabul eder ve App Tester uygulamasını kurar. Sonraki her etiketli sürüm
   ona bildirim olarak gelir.

App Tester'a Google hesabıyla girilir; uygulamanın içindeki kayıt (e-posta ve şifre) bundan
ayrıdır ve aynı e-posta olması gerekmez. Bağlantıyı bilen herkes gruba katılabilir: bağlantıyı
yalnızca sınıfla paylaş, dönem bitince konsoldan sil. Gruptan çıkarılan kişi yeni sürüm alamaz ama
telefonundaki kurulu sürüm çalışmaya devam eder.
