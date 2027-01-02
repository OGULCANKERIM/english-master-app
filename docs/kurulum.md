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
4. **Remote Config:** [Uzaktan yönetim](#uzaktan-yönetim-remote-config) bölümündeki parametreleri
   ekle; `current_version` değeri sınıfa dağıtılan sürüm numarası olsun (ör. `1.1.1`).
5. **App Distribution:** App Distribution → Testers & Groups → `testerlar` ve `sinif` adında iki
   grup aç ([tester eklemek](#tester-eklemek), [sınıfı eklemek](#sınıfı-eklemek)).

`firestore.rules` dosyası her değiştiğinde 3. adım tekrarlanır; dosyanın depoya girmesi kuralları
yayımlamaz.

## Uzaktan yönetim (Remote Config)

Uygulama sahibi aşağıdaki değerleri Firebase konsolundan değiştirir; yeni APK gerekmez. Konsol →
Remote Config → parametreyi ekle ya da düzenle → **Publish changes**. Yayımlanmayan değişiklik
telefona gitmez.

**Remote Config'e anahtar, parola ya da başka bir gizli bilgi yazılmaz (Claude anahtarı dahil).
Oradaki her değeri uygulamayı kuran herkes okuyabilir.**

| Parametre | Tür | Varsayılan | Ne işe yarar |
|---|---|---|---|
| `current_version` | String | boş | Sınıfa dağıtılan son sürüm numarası. Telefondaki sürümden yeniyse ana menüde güncelleme penceresi çıkar; boşsa çıkmaz |
| `ai_acik` | Boolean | `true` | `false` yapılırsa uygulama yapay zekâya hiç istek atmaz; Reading, Voice Studio ve Nova "geçici olarak kapalı" der. Boş ya da tanınmayan değer açık sayılır |
| `claude_model` | String | boş | Doluysa yapay zekâ istekleri bu modelle gider; boşsa APK'ya derlenen model kullanılır |
| `duyuru` | String | boş | Doluysa ana menüde başlığın altında şerit olarak görünür; boşsa şerit çıkmaz |
| `icerik_adresi` | String | boş | Doluysa kelime ve video listesi bu adresten okunur; boşsa koddaki varsayılan adres kullanılır. Yalnızca `https://` ile başlayan adres kabul edilir. Adres yanlışsa ya da liste vermiyorsa uygulama koddaki varsayılan adresi dener; alan boşaltılınca telefonlar uygulama kapatılmadan varsayılana döner |

Parametre hiç eklenmemişse ya da telefon Remote Config'e ulaşamıyorsa tablodaki varsayılan (telefon
daha önce değer indirdiyse son indirdiği değer) geçerlidir; uygulama bu yüzden açılmamazlık etmez.

**Değişiklik anında etkili olmaz.** Telefon değerleri en sık 15 dakikada bir; uygulama açılırken,
arka plandan öne gelince, ana menüye dönülünce ya da bir yapay zekâ isteği atılırken indirir.
Yayımlanan değişiklik çoğunlukla 15 dakika içinde, en kötü durumda yaklaşık 30 dakika içinde
telefona iner; uygulamayı kapatmak gerekmez. Uygulamayı o süre içinde hiç açmayan telefon bir
sonraki açılışında öğrenir ([nasıl çalışır](mimari.md#uzaktan-yönetim)). Telefonun o an hangi
değerleri gördüğü Ayarlar → Destek bilgisi'ndeki "Uzak ayar" satırında yazar.

### Ne zaman ne yapılır

| Durum | Yapılacak |
|---|---|
| Claude anahtarı sızdı ya da harcama beklenmedik biçimde arttı | `ai_acik` = `false` yap ve yayımla. Bu yalnızca ilk adımdır, telefonlara yayılması 30 dakikayı bulabilir ve eski APK'daki anahtarı geçersiz kılmaz: anahtarı iptal et ([bir anahtar sızarsa](../SECURITY.md#bir-anahtar-sızarsa)). Sorun çözülünce `true` yap |
| Öğrenciler "Yapay zekâ şu an kullanılamıyor. Uygulamanın yeni sürümünü kur" mesajını görüyor ve anahtar geçerli (APK'ya derlenen model kullanımdan kalkmış olabilir) | `claude_model` alanına geçerli bir model adı yaz. Yanlış yazılan ad yapay zekâyı durdurmaz (sunucu modeli bulamazsa istek APK'daki modelle yinelenir) ama her isteği bir kez boşa gönderir; adı düzelt ya da alanı boşalt. Sunucu adı tanıyıp isteği başka bir nedenle reddederse herkes hata görür; o durumda alanı boşalt |
| Sınıfa kısa bir haber verilecek | `duyuru` alanına tek cümle yaz. Metin şeritte en çok iki satır yer tutar, 200 karakterden uzunu kırpılır; öğrenci şeride dokununca (kırpılmış) metnin tamamını bir pencerede okur. Yine de önemli bilgiyi başa yaz. Öğrenci şeridi kapatırsa aynı metni bir daha görmez; yeni duyuru için metni değiştir, kaldırmak için alanı boşalt |
| Kelime ve video listesini veren köprü (`opensheet.elk.sh`) kapandı ya da tablo taşındı | `icerik_adresi` alanına, sonuna `/WORD` ve `/VIDEO` eklendiğinde bugünkü biçimde liste döndüren yeni taban adresi yaz (`https://`, sonunda sayfa adı olmadan). Telefonlar yeni adresi bir sonraki tazelemede uygulama kapatılmadan alır; o zamana kadar eski adresi dener, o yanıt vermezse son indirdikleri listeyi gösterir. Yeni adres çalışmazsa koddaki varsayılan adres denenir |
| Sınıfa yeni sürüm dağıtıldı | `current_version` değerini o sürüm numarası yap ([sürüm süreci](surum-sureci.md)). Güncelleme penceresi yalnızca ana menü ekrandayken açılır; öğrenci bir alıştırmanın içindeyse menüye dönünce çıkar. "SONRA" diyen öğrenciye uygulamayı kapatıp açana kadar yeniden sorulmaz |

Tablodaki bir sayfayı boşaltmak telefonlardaki listeyi silmez: telefon boş yanıtı saklamaz, son
indirdiği listeyi göstermeye devam eder. Değişikliklerin telefonda nasıl deneneceği
[test planının 11. bölümündedir](test-plani.md#11-uzaktan-yönetim).

## Birini eğitmen yapmak

Herkes öğrenci olarak kayıt olur. Eğitmen rolünü uygulama sahibi verir:

1. Kişi uygulamadan kayıt olur.
2. Firebase konsolu → Firestore Database → Data → `users` → o kişinin belgesi.
3. `rol` alanını `ogrenci` yerine `egitmen` yap → Update.

Hangi belgenin kime ait olduğu `ad` alanından anlaşılır. Belge kimliği, Authentication → Users
listesindeki "User UID" ile aynıdır.

Rol değişince bilinmesi gerekenler:

- Eğitmen belgesini giriş yapan herkes okuyabilir. Kişi daha önce öğrenci olarak çalıştıysa
  belgesinde `ilerleme` alanı vardır; bu alanı kişinin kendi telefonu siler: uygulama açık ve
  internete bağlıysa rol değişikliği telefona ulaşınca, değilse o hesapla bir sonraki açılışta.
  Kişi uygulamayı bir süre açmayacaksa ya da eski bir sürümü kullanıyorsa `ilerleme` alanını aynı
  ekranda elle sil. Eğitmen hesabının çalışması belgeye yazılmaz
  ([mimari](mimari.md#telefon-ve-belge)).
- Yeni eğitmenin ana menüsünde "My Tutor" kartı "My Students" olur ve "Eğitmen hesabın hazır"
  kartı çıkar. Uygulama açıksa bu kendiliğinden olur; olmadıysa uygulamayı kapatıp açmasını iste.
- Bir eğitmeni yeniden `ogrenci` yaparsan ilerleme özeti, o kişi uygulamayı kapatıp açtıktan sonra
  belgeye yazılmaya başlar. Onu seçmiş öğrenciler "My Tutor"da "Seçtiğin eğitmen şu anda
  görüntülenemiyor." yazısını görür ve oradan başka bir eğitmen seçer.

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
