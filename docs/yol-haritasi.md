# Yol haritası

Sırada ne olduğunu ve bilinen eksikleri tutar. Tek tek işler GitHub issue'larında izlenir; bu
dosya büyük resmi ve sırayı gösterir. Buradaki bir madde işe dönüşünce issue açılır.

## Şimdi

Uygulama bir eğitmene ve öğrencilerine teslim edilecek; mağazada yayımlanmayacak. Teslimden önce
kapanması gerekenler:

- 1.2.0 sürümünün telefonda baştan sona denenmesi ([test planı](test-plani.md)). Bu sürümdeki
  değişikliklerin hiçbiri telefonda denenmedi: Reading'in yeni dinleme akışı, kayıtta seviye,
  okunmamış mesaj rozeti, Voice Studio karakterleri. Hesap, eğitmen ve mesaj akışı iki telefonla
  uçtan uca hiç denenmedi (7. ve 8. bölüm).
- Dayanıklılık değişikliklerinin telefonda denenmesi; hiçbiri telefonda denenmedi. Önce şunlar:
  Voice Studio'da arka plana geçiş, ses düğmesi, bildirim perdesi ve ilk mikrofon izni
  (3.24–3.27), sohbet açıkken ekranın açık kalması (3.34–3.36), her yanıttan sonra saklama (3.22,
  3.23), internetsiz açılışta kelime ve video listesi (4.4, 4.5, 6.4, 6.5), yanıtların yarıda
  kesilmemesi (1.16, 3.33), ekran yönü ve Destek bilgisi (9.5–9.11), uzaktan yönetim (11. bölüm).
- Ekranı açık tutan Android kodunun (`MainActivity.kt`) derlenip telefonda denenmesi. Projedeki
  elle yazılmış ilk Kotlin kodu; geliştirme bilgisayarında derlenemedi ve pull request kontrolü
  APK derlemez. İlk doğrulama `main`'e alındıktan sonraki Actions derlemesidir (10.8); derleme
  kırılırsa testerlara APK gitmez.
- Remote Config'e `ai_acik`, `claude_model`, `duyuru` ve `icerik_adresi` parametrelerinin eklenmesi
  ([kurulum](kurulum.md#uzaktan-yönetim-remote-config)). Eklenmeseler de uygulama varsayılanlarla
  çalışır; ama acil durumda kapatma düğmesinin hazır ve denenmiş olması gerekir (11.4, 11.5).
- Kalıcı imza anahtarının üretilip dört `ANDROID_` secret'ının girilmesi
  ([kurulum](kurulum.md#kalıcı-imza-anahtarı)). Eğitmene ilk APK gitmeden önce yapılmalı: kalıcı
  imzaya geçilen ilk sürümde herkes uygulamayı bir kez kaldırıp kurar ve telefondaki veri silinir.
- App Distribution'da `sinif` grubunun açılması ([kurulum](kurulum.md#sınıfı-eklemek)). Grup ilk
  sürüm etiketinden önce açılmış olmalı.
- Claude anahtarının yenilenmesi: süresi 27 Ocak 2027'de doluyor ve eski derlemelerin herkese açık
  Actions artifact'larında duruyor. Anahtar dolarsa öğrenci "Uygulamanın yeni sürümünü kur"
  mesajını görür ve yapay zekâ yeni anahtarlı APK kurulana kadar çalışmaz; derlemedeki anahtar
  denemesi de o günden sonra derlemeyi durdurur. Pixabay anahtarı da aynı APK'larda.
- Eski Actions çalışmalarındaki APK artifact'larının ve eski iş akışını taşıyan iki birleşmiş dalın
  silinmesi ([bir kerelik geçiş işi](kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md#bir-kerelik-geçiş-işi)).
  Yeni anahtarla ilk derleme bu sürüm `main`'e alındıktan sonra alınmalı.
- Eski projeden kalan anahtarların iptali (GitHub token, Gemini).
- Konsoldaki Firestore kurallarının depodaki `firestore.rules` ile karşılaştırılması.
- Teslimden önce açılmış hesapların seviyesi A1 kaldı; her öğrenci Profilim'den seviyesini bir kez
  seçmeli.
- `CHANGELOG.md` içindeki "Yayımlanmamış" başlığının, sürüm etiketi atılmadan önce
  `## 1.2.0 – YYYY-AA-GG` yapılması ve üstüne boş bir "Yayımlanmamış" başlığı açılması
  ([sürüm süreci](surum-sureci.md), 2. adım). Etiketlenen commit'te başlık sürüm numarasıyla
  başlamazsa sınıfın gördüğü sürüm notu yalnızca etiketin adını taşır.
- Remote Config'te `current_version` değerinin, sınıfa dağıtılan sürüm numarası yapılması.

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
| Play uygulama imzalaması yok | APK, sahibinin GitHub Secrets'taki kalıcı anahtarıyla imzalanıyor ([karar 0005](kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md)); mağaza için Play uygulama imzalamasına kayıt ve `com.example` kimliğinin değişmesi gerekir |
| Claude anahtarı APK'nın içinde | APK'yı indiren herkes anahtarı çıkarıp harcama yapabilir; çağrılar bir sunucudan geçmeli |
| Gizlilik politikası ve kullanım koşulları yok | Hesap açılıyor, mesaj saklanıyor, metin yapay zekâya gidiyor; mağaza ve KVKK ister |
| Hesap ve veri silme yolu yok | Mağaza kuralı; Firestore kuralları silmeye hiç izin vermiyor |
| Kelime ve video listesi `opensheet.elk.sh` üzerinden geliyor | Denetimimizde olmayan ücretsiz bir servis. Kapanırsa telefonlar son indirdikleri listeyle çalışır ve adres Remote Config'ten değiştirilebilir; ama listeyi hiç indirmemiş telefonda üç modül açılmaz |
| Video ve kelime içeriğinin kullanım hakkı belgelenmemiş | Ticari yayında telif sorunu çıkarabilir |
| Lisans dosyası yok | Kodun kimin olduğu ve nasıl kullanılabileceği belirsiz |
| Uzaktan çökme ve kullanım kaydı yok | Son hata yalnızca telefonda durur; kullanıcı Destek bilgisi'ni kopyalayıp göndermezse ne bozulduğunu göremiyoruz |

## Teknik borç

- Ekran (widget) testleri Ayarlar, ana menü, giriş, profil ve randevu formu, mesaj rozeti, Word
  Vault'un quiz ekranı, Reading ve Voice Studio için var; Word Vault'un kart ekranı, Word Match,
  Cinematic Mode ve Firebase'e bağlı ekranların (eğitmen paneli, sohbet) widget testi yok. Ana
  menünün gerçek oturum ve profil yolu da testsiz.
- Reading ve Voice Studio'nun dinleme mantığı iki ekranda benzer kodla duruyor; ekrandan bağımsız
  ortak bir yardımcıya çıkarılmalı.
- Seviye listesi dört öğrenme ekranında hâlâ kopya; `lib/core/seviye.dart` içindeki ortak listeye
  bağlanmalı.
- Konuşma tanımada hata, ekranın sessizlik sayacı parçayı kapattıktan sonra gelirse gösterilemiyor
  ("Seni duyamadım" çıkar); kullanılan eklenti durdurulduktan sonra gelen hatayı atıyor.
- Telefon konuşma tanıma dil listesini vermiyorsa uygulama her açılışta ilk mikrofon dokunuşunda
  2 saniye göstergesiz bekler.
- Yapay zekâ hata mesajları role bakmıyor; eğitmene de "eğitmenine haber ver" deniyor.
- Ana menüde "My Profile" kartı küçük ekranlarda içeriğini alttan birkaç piksel taşırıyor.
- Randevular Firestore'a taşınmalı; öğrenci randevusunu görebilmeli.
- Reel adları içerikten üretilmiyor; kaynakta başlık yoksa "Reel 17" görünüyor.
- Sürüm etiketi artık sınıfa dağıtım tetikleyicisi ([sürüm süreci](surum-sureci.md)); eski sürümler
  (`v1.0.0`, `v1.1.0`) için geriye dönük etiket atılmaz.
- Actions'taki `actions/checkout` ve `actions/setup-java` eski ana sürümde; dağıtım `FIREBASE_TOKEN`
  ile yapılıyor, servis hesabına geçilmeli.
- iOS ve web için Firebase ayarı yok.
- Telefona bildirim yok (Blaze planı gerektirir).
- Uygulamaya gömülü kelime ve video listesi yok: listeyi hiç indirmemiş telefonda (ilk açılışta
  internet ya da köprü yoksa) Word Vault, Word Match ve Cinematic Mode "Tekrar dene" ekranında
  kalır ([mimari](mimari.md#kelime-ve-video-listesi-önbelleği)).
- Tablodaki bir sayfayı boşaltmak telefonlardaki listeyi silmez; içerik adresi değişince eski
  adresten inen önbellek de silinmez. Ayarlanan adres çalışmayınca varsayılan adresten gelen liste
  önbelleğe yazılmaz ve ekranda bunu söyleyen bir not çıkmaz; sahibi adresin çalışmadığını
  telefondan anlayamaz.
- Uzaktan yönetim anında etkili değil: değişikliğin telefona inmesi 30 dakikayı bulabilir
  ([mimari](mimari.md#uzaktan-yönetim)). Remote Config'in son çekim zamanı okunursa en kötü durum
  15 dakikaya iner.
- `claude_model` alanına sunucunun tanıdığı ama isteği başka nedenle reddettiği bir model yazılırsa
  derlemedeki modele dönülmez (dönüş yalnızca model bulunamadığında çalışır); sahibi alanı
  boşaltana kadar herkes hata görür.
- Voice Studio sohbet yanıt sınırının (800 token) telefonda yeterli olduğu denenmedi; sınıra
  takılan yanıt son tam cümlesinde kesildiği için kısa kalır (test planı 3.33). Kesme, "Mr." ya da
  "e.g." gibi bir kısaltmanın noktasını cümle sonu sayabilir.
- Yapay zekâ isteği zaman aşımına uğrayınca bir kez yeniden denendiği için hata mesajı yaklaşık
  2 dakika sonra çıkabilir; ilk istek sunucuda işlendiyse iki kez ücretlendirilebilir.
- Kullanıcı ya da gün başına yapay zekâ isteği sayacı ve Voice Studio yazı kutusunda karakter
  sınırı yok; harcamanın tek üst sınırı Anthropic Console'daki aylık sınır.
- Voice Studio kısa odak kaybında (bildirim perdesi, izin penceresi, ses paneli) artık sesi ve
  mikrofonu kesmiyor; ama o sırada telefonun konuşma tanımayı kendiliğinden durdurup durdurmadığı
  bilinmiyor (test planı 3.26).
- Voice Studio sohbeti açık bırakılıp telefon elden bırakılırsa ekran kapanmaz ve pil tüketir;
  belli bir süre hareketsizlikten sonra ekranı serbest bırakan bir sayaç yok.
- Son yapay zekâ hatası yalnızca bellekte tutuluyor; uygulama kapatılınca silinir. Öğrenci Destek
  bilgisi'ni hatadan hemen sonra kopyalamazsa kayıt kaybolur; telefona kalıcı yazılmalı.
- Destek bilgisi'ndeki "Uzak ayar" satırı değerlerin en son ne zaman çekildiğini göstermiyor; hiç
  çekim yapamamış telefon varsayılanları gösterir ve "henüz çekilmedi"den ayırt edilemez.
- Duyuru şeridinde iki satıra kaç karakter sığdığı telefonda ölçülmedi (test planı 11.3); dokunma
  alanı kapatma düğmesinin hemen yanında.
- Kayıtlı Voice Studio sohbetleri hesaba bağlı değil ve çıkışta telefondaki veriler (sohbetler,
  favoriler, seviye) temizlenmiyor; aynı telefonda başka hesapla girenler de görür.
- Hata kaydı yalnızca telefonda ve yalnızca son hata saklanıyor; asıl çökme, ardından gelen
  önemsiz bir hatayla ezilebilir.
- `AndroidManifest.xml` içinde yön kilidi yok (kilit Dart tarafında): telefon yan tutulurken
  açılışta ekran kısa süre yatay görünebilir; tablette ve bölünmüş ekranda kilit yok sayılabilir.
- Destek bilgisi telefon modelini ve derlemedeki yapay zekâ modelinin adını göstermiyor (uzaktan
  yazılan model adı "Uzak ayar" satırında görünür); Platform satırından Android sürümünün
  anlaşılıp anlaşılmadığı denenmedi (test planı 9.7).
