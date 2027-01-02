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
- Anthropic Console'da aylık harcama sınırı tanımlı olmalıdır. Harcamanın asıl güvencesi budur:
  uygulamadaki yanıt sınırları ve yeniden deneme kuralları ([mimari](docs/mimari.md#yapay-zekâ))
  harcamayı azaltır ama üst sınır koymaz; kullanıcı ya da gün başına sayaç yoktur.
- **Remote Config'te gizli bilgi durmaz.** Oradaki değerleri uygulamayı kuran herkes okuyabilir;
  anahtar, parola ya da kişisel bilgi yazılmaz. Yalnızca açma/kapama, model adı, duyuru ve içerik
  adresi gibi gizli olmayan değerler durur
  ([karar 0006](docs/kararlar/0006-uzaktan-yonetim-remote-config.md)).
- APK, GitHub Actions artifact'ı olarak yüklenmez: depo herkese açıktır ve artifact'ı GitHub'a giriş
  yapan herkes indirebilir. APK yalnızca App Distribution'daki davetli gruplara gider. Bu
  değişiklikten önce yüklenmiş artifact'lar silinene ve Claude anahtarı yenilenene kadar açık sürer:
  [bir kerelik geçiş işi](docs/kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md#bir-kerelik-geçiş-işi).
- `android/app/google-services.json` depodadır. İçindeki Firebase anahtarı gizli değildir; erişimi
  `firestore.rules` ve Firebase Authentication sınırlar.

## Bir anahtar sızarsa

1. Sızan Claude anahtarıysa ve hemen iptal edemiyorsan ilk adım olarak Remote Config'te `ai_acik`
   değerini `false` yap ([uzaktan yönetim](docs/kurulum.md#uzaktan-yönetim-remote-config)).
   Bu yalnızca uygulamanın kendi isteklerini durdurur ve telefonlara yayılması 30 dakikayı
   bulabilir; anahtarı ele geçiren kişiyi durdurmaz. Asıl önlem 2. adımdır.
2. Anahtarı sağlayıcının sitesinden hemen iptal et (Anthropic Console, Pixabay, Firebase/Google
   Cloud, GitHub).
3. Yenisini oluştur ve GitHub Secrets'ta değiştir.
4. Yeni bir derleme başlat; eski APK'lardaki anahtar artık çalışmaz. Yeni APK dağıtıldıktan sonra
   `ai_acik` değerini yeniden `true` yap.
5. Sağlayıcının kullanım kayıtlarında yetkisiz kullanım var mı bak.
6. Anahtar depoya girdiyse geçmişten silmek yetmez; iptal etmek şarttır.

## Kullanıcı verisi

- Firebase Authentication'da tutulan: e-posta, şifre (Firebase saklar, uygulama görmez) ve
  görünen ad.
- Firestore'da tutulan: ad, hesap kimliği, rol, seviye, hedef, eğitmen profili, öğrencinin ilerleme
  özeti, birebir mesajlar ([veri modeli](docs/mimari.md#veri-modeli)).
- Claude'a gönderilen: kullanıcının konuşma ve okuma pratiğinde yazdığı ya da söylediği metin ve
  seviyesi. Voice Studio'da öğrencinin kendi yazdığı konu ve, öğrenci "Seans özeti"ni isterse,
  sohbetin son mesajları da gider. Nova ayrıca kullanıcının görünen adını, bulunduğu ekranı, o
  oturumda çalıştığı kelime türü ile sayısını, ilerleme özetindeki sayıları (seri, bugünün
  sayıları, son test ve okuma puanı), en çok zorlandığı en fazla beş kelimeyi ve öğrencinin
  profiline yazdığı hedefi gönderir. Uygulama Claude'a ses kaydı göndermez; konuşmayı yazıya telefonun kendi konuşma tanıma
  servisi çevirir (bu servis telefonun ayarına göre sesi Google'a gönderebilir).
- Yalnızca telefonda tutulan: favoriler, kayıtlı sohbetler, tema, ses ayarları, Voice
  Studio tercihleri, eğitmenin randevu listesi, indirilen videolar, son indirilen kelime ve video
  listesi, kapatılan son duyuru, yakalanan son hatanın özeti, ilerleme özetinin telefondaki kopyası
  (girişsiz kullanımınki dahil), Word Vault'ta sayılmış kelimelerin listesi, "Zorlandıklarım"
  destesi (zorlanılan kelimeler ve tekrar günleri), kapatılan ilk adım kartları. Profil kaydedilince seviyenin bir kopyası da telefona yazılır. Kayıtlı sohbetler hesaba
  bağlı değildir ve çıkış yapınca silinmez: aynı telefonu kullanan başka biri görebilir.

### Öğrenci ilerleme özeti

Uygulama öğrencinin çalışmasını küçük bir özette tutar
([nasıl çalışır](docs/mimari.md#öğrenci-ilerleme-özeti)).

- **İçerir:** biten kelime testi sayısı, son testin doğru ve soru sayısı ile seviyesi, en iyi test
  sonucu; Word Vault'ta öğrenildi diye işaretlenen kelime sayısı; Word Match tur sayısı;
  değerlendirilen okuma sayısı, son puan ve puan toplamı; yanıtlanan anlama sorularının toplamı ve
  doğru sayısı; Voice Studio sohbet ve mesaj turu sayısı; son etkinliğin zamanı ve türü; son 14
  günde çalışılan günlerin tarihleri; son çalışılan günün kelime, okuma ve konuşma sayıları ile
  kesintisiz gün serisi.
- **İçermez:** kelimelerin kendisi, okunan metin, öğrencinin söylediği ya da yazdığı cümleler,
  yapay zekânın geri bildirimi, konuşmaların içeriği, ses. Word Vault'ta sayılmış kelimelerin
  listesi ve "Zorlandıklarım" destesi yalnızca telefonda durur.
- **Kim görür:** öğrencinin kendisi ve o anda seçili olan eğitmeni. Özet, öğrencinin kendi
  `users` belgesinde durur; başka öğrenciler ve seçilmemiş eğitmenler okuyamaz. Girişsiz
  kullanımın ve eğitmen hesabının özeti yalnızca telefonda kalır, Firestore'a yazılmaz.
- **Eğitmen değişince:** öğrenci eğitmeni bırakır ya da değiştirirse eski eğitmen özeti artık
  okuyamaz; yeni eğitmen özetin tamamını (önceki eğitmen dönemindeki çalışma dahil) görür. Özet
  eğitmene göre ayrılmaz ve sıfırlanmaz. Uygulama bırakma ve değiştirme onayında eğitmenin özeti
  artık göremeyeceğini söyler.
- **Kapatılamaz ve silinemez.** Uygulamada özeti silme ya da paylaşımı kapatma ayarı yoktur;
  eğitmeni olan öğrencinin özeti o eğitmene görünür. Öğrenci eğitmenlik rolüne alınırsa alan
  belgeden silinir ([kurulum](docs/kurulum.md#birini-eğitmen-yapmak)); o ana kadar, eğitmen belgesi
  giriş yapan herkese açık olduğu için alan da okunabilir.
- **"Eğitmenime gönder"** özeti değil, öğrencinin onayladığı tek bir sonucu eğitmenine mesaj olarak
  yollar: sayı, puan, seviye, okunan bölümün ya da konunun adı. Mesaj öteki mesajlar gibi saklanır
  ve geri alınamaz.

### Destek bilgisi

Ayarlar'daki "Destek bilgisi" bölümü, bir şey bozulduğunda kullanıcının sahibine iletebileceği kısa
bir metin üretir.

- **İçerir:** sürüm, derleme türü, hesap durumu (e-posta `o***@g***.com` biçiminde maskeli, rol),
  Claude anahtarının derlemede olup olmadığı (yalnızca "var" ya da "yok"), Firebase'in başlayıp
  başlamadığı, telefonun dili, platform, yakalanan son hatanın özeti, son yapay zekâ hatası (zaman
  ve kısa teknik ayrıntı) ve telefonun o an gördüğü uzak ayarların özeti (yapay zekâ açık ya da
  kapalı, uzaktan yazılan model adı ya da "derlemedeki", içerik adresi "varsayılan" ya da "özel",
  duyuru "var" ya da "yok").
- **İçermez:** anahtarın kendisi, şifre, açık e-posta, ad, mesajlar, sohbet içeriği, duyurunun
  metni, içerik adresinin kendisi.
- **Dışarı gönderilmez.** Uygulama bu bilgiyi hiçbir sunucuya yollamaz; uzaktan çökme bildirimi
  yoktur. Metin yalnızca kullanıcı "Kopyala"ya basıp kendisi gönderirse paylaşılır ve göndermeden
  önce ekranda görünür.
- Son hata özeti hatanın türünü ve ilk satırının en çok 100 karakterini taşır; adresler,
  e-postalar, 24 karakter ve üstü diziler ve derlemedeki anahtarlar örtülür. Bu tam bir kişisel
  veri süzgeci değildir: hata mesajı kullanıcının yazdığı kısa bir metni içeriyorsa o parça özete
  girebilir.
- Son yapay zekâ hatası satırı sunucunun ya da bağlantının teknik ayrıntısını (ör. "HTTP 400 -
  ...") en çok 160 karakterle taşır; aynı örtme kuralları uygulanır. Tek istisna derlemedeki ve
  uzak ayardaki model adıdır: yalnızca tek başına bir sözcük olarak geçtiğinde açık yazılır, çünkü
  "model bulunamadı" hatasında gereken bilgi odur. Sunucunun hata metni kullanıcının yazdığından
  kısa bir alıntı taşırsa o parça satıra girebilir. Bu kayıt telefona yazılmaz, yalnızca uygulama
  açıkken bellekte durur: hata olunca uygulama kapatılmadan Ayarlar açılıp "Kopyala"ya basılmalıdır.
- "Uzak ayar" satırı telefonun o an gördüğü değerdir; konsoldaki değer telefona gecikmeyle iner
  ([uzaktan yönetim](docs/mimari.md#uzaktan-yönetim)).

Kim neyi okuyabilir: giriş yapmış her kullanıcı kendi belgesini ve bütün eğitmen profillerini
okur. Eğitmen, kendisini seçen öğrencilerin belgesini (ad, seviye, hedef, ilerleme özeti) okur.
Mesajları yalnızca sohbetin iki tarafı görür. Kayıt herkese açık olduğu için eğitmen profiline yazılan her şey hesap
açan herkese görünür.

Erişim kuralları `firestore.rules` dosyasındadır. Bu dosya değiştiğinde kurallar Firebase
konsolundan ayrıca yayımlanmalıdır ([kurulum](docs/kurulum.md)); depoya girmesi yetmez.
