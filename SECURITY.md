# Güvenlik

## Açık bildirme

Bir güvenlik açığı bulduysan herkese açık issue açma. GitHub'da bu deponun **Security → Report a
vulnerability** bağlantısını kullan; bildirim yalnızca depo sahibine gider. Bağlantı görünmüyorsa
depo sahibi Settings → Security bölümünden "Private vulnerability reporting" seçeneğini açmalıdır.

Bildirimde şunlar olsun: hangi sürüm, hangi ekran ya da dosya, nasıl tekrarlanır, ne ele geçer.

## Anahtarlar ve gizli bilgiler

| Gizli bilgi | Nerede durur | Nerede durmaz |
|---|---|---|
| `ANTHROPIC_API_KEY` | GitHub → Settings → Secrets | Kod, `.env`, asset, sohbet, issue |
| `PIXABAY_API_KEY` (isteğe bağlı) | GitHub Secrets | aynı |
| `FIREBASE_TOKEN`, `FIREBASE_APP_ID` | GitHub Secrets | aynı |
| İmza anahtarı: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | GitHub Secrets; dosyanın yedeği sahibinde, depo dışında | aynı |

- `ANTHROPIC_API_KEY` ve `PIXABAY_API_KEY` derlemeye `--dart-define` ile geçer. Bu, anahtarı
  depodan uzak tutar ama APK'nın içine gömer (Firebase değerleri yalnızca dağıtım adımında
  kullanılır, APK'ya girmez): APK'yı eline alan biri anahtarı çıkarabilir. Uygulama yalnızca App
  Distribution'a davet edilen kişilere (testerlar ile sınıf: hoca ve öğrenciler) dağıtıldığı sürece
  kabul edilen bir risktir (karar kayıtları [0001](docs/kararlar/0001-claude-ve-anahtarlar.md) ve
  [0005](docs/kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md)).
  Herkese açık yayından önce çağrılar bir sunucu üzerinden geçirilmelidir
  ([yol haritası](docs/yol-haritasi.md)).
- Anthropic Console'da aylık harcama sınırı tanımlı olmalıdır.
- APK, GitHub Actions artifact'ı olarak yüklenmez: depo herkese açıktır ve artifact'ı GitHub'a giriş
  yapan herkes indirebilir. APK yalnızca App Distribution'daki davetli gruplara gider. Bu
  değişiklikten önce yüklenmiş artifact'lar silinene ve Claude anahtarı yenilenene kadar açık sürer:
  [bir kerelik geçiş işi](docs/kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md#bir-kerelik-geçiş-işi).
- `android/app/google-services.json` depodadır. İçindeki Firebase anahtarı gizli değildir; erişimi
  `firestore.rules` ve Firebase Authentication sınırlar.

## Bir anahtar sızarsa

1. Anahtarı sağlayıcının sitesinden hemen iptal et (Anthropic Console, Pixabay, Firebase/Google
   Cloud, GitHub).
2. Yenisini oluştur ve GitHub Secrets'ta değiştir.
3. Yeni bir derleme başlat; eski APK'lardaki anahtar artık çalışmaz.
4. Sağlayıcının kullanım kayıtlarında yetkisiz kullanım var mı bak.
5. Anahtar depoya girdiyse geçmişten silmek yetmez; iptal etmek şarttır.

## Kullanıcı verisi

- Firebase Authentication'da tutulan: e-posta, şifre (Firebase saklar, uygulama görmez) ve
  görünen ad.
- Firestore'da tutulan: ad, hesap kimliği, rol, seviye, hedef, eğitmen profili, birebir mesajlar
  ([veri modeli](docs/mimari.md#veri-modeli)).
- Claude'a gönderilen: kullanıcının konuşma ve okuma pratiğinde yazdığı ya da söylediği metin ve
  seviyesi. Nova ayrıca kullanıcının görünen adını, bulunduğu ekranı ve o oturumda çalıştığı
  kelime türü ile sayısını gönderir. Uygulama Claude'a ses kaydı göndermez; konuşmayı yazıya telefonun kendi konuşma tanıma
  servisi çevirir (bu servis telefonun ayarına göre sesi Google'a gönderebilir).
- Yalnızca telefonda tutulan: favoriler, kayıtlı sohbetler, tema, ses ayarları, Voice
  Studio tercihleri, eğitmenin randevu listesi, indirilen videolar. Profil kaydedilince
  seviyenin bir kopyası da telefona yazılır.

Kim neyi okuyabilir: giriş yapmış her kullanıcı kendi belgesini ve bütün eğitmen profillerini
okur. Eğitmen, kendisini seçen öğrencilerin belgesini (ad, seviye, hedef) okur. Mesajları yalnızca
sohbetin iki tarafı görür. Kayıt herkese açık olduğu için eğitmen profiline yazılan her şey hesap
açan herkese görünür.

Erişim kuralları `firestore.rules` dosyasındadır. Bu dosya değiştiğinde kurallar Firebase
konsolundan ayrıca yayımlanmalıdır ([kurulum](docs/kurulum.md)); depoya girmesi yetmez.
