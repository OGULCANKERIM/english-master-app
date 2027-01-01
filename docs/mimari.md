# Mimari

Uygulamanın parçalarını, verinin nerede durduğunu ve hangi dış servislere bağlı olduğunu anlatır.

## Genel bakış

English Master tek bir Flutter uygulamasıdır; kendi sunucusu yoktur. Telefon doğrudan dış
servislerle konuşur.

```mermaid
flowchart LR
  T[Telefon: Flutter uygulaması]
  T -->|metin üretme, puanlama, sohbet| C[Claude Messages API]
  T -->|giriş| A[Firebase Authentication]
  T -->|profil, mesajlar| F[Cloud Firestore]
  T -->|güncel sürüm, uzaktan yönetim değerleri| R[Firebase Remote Config]
  T -->|kelime ve video listesi| S[Google Sheets, opensheet.elk.sh üzerinden]
  T -->|kelime resmi, isteğe bağlı| P[Pixabay]
  T -->|video dosyaları| V[Listedeki video adresleri]
  T -->|konuşmayı yazıya çevirme| K[Telefonun konuşma tanıma servisi]
  G[GitHub Actions] -->|APK| D[Firebase App Distribution]
  D -->|kurulum| T
```

## Kod düzeni

| Klasör | İçerik | Kural |
|---|---|---|
| `lib/main.dart` | Hata yakalamayı kurar, ekranı dikeye kilitler, Firebase'i başlatır, temayı ve favorileri yükler, açılış ekranını açar ([açılış sırası](#açılış-sırası)) | Mantık içermez |
| `lib/core/` | Ekranlardan bağımsız mantık ve ortak servisler | Ekran içermez (tema tanımı, sayfa geçişi ve güncelleme penceresi buradadır); birim testi burada yoğunlaşır |
| `lib/screens/` | Açılış, ana menü, ayarlar ve öğrenme modülleri | Her modül kendi dosyasında; büyük modülün parçaları kendi alt klasöründe (`speaking/`, `kelime/`) |
| `lib/services/` | Nova yapay zekâ koçu | |
| `lib/hesap/` | Giriş, profil, eğitmenler, mesajlaşma, randevular | Firestore'a yalnızca buradaki `hesap_servisi.dart` ve `mesaj_servisi.dart` yazar |
| `test/` | `core`, `screens`, `services` ve `hesap` için birim testleri; Ayarlar, ana menü, giriş, profil ve randevu formu, mesaj rozeti, Word Vault quiz'i, Reading ve Voice Studio için widget testleri | Testler Firebase'e ve ağa bağlanmaz (sahte servis ve akışlarla çalışır); eğitmen paneli, sohbet, Word Vault kartları, Word Match ve Cinematic Mode için widget testi yok |

Firebase'i `lib/hesap` dışında dört dosya daha kullanır: `lib/main.dart` (başlatma),
`lib/core/uzak_ayar.dart` (Remote Config), `lib/core/destek_bilgisi.dart` (Firebase'in başlayıp
başlamadığı) ve `lib/services/ai_coach_system.dart` (girişli kullanıcının adı).

### `lib/core` dosyaları

| Dosya | Görev |
|---|---|
| `ayarlar.dart` | Derlemede verilen değerler (anahtarlar, model adı) ve `uygulamaSurumu` |
| `claude_servisi.dart` | Claude'a giden tek kapı: `gonder`, `sor`, `jsonIste`; yanıt sınırları, yeniden deneme, uzaktan kapatma, model seçimi ve kullanıcıya dönen son hatanın bellekteki kaydı |
| `konusma_istemi.dart` | Voice Studio'nun Claude'a verdiği sistem metni (her karaktere eklenen sabit güvenlik kuralı ve ortak düzeltme kuralı dahil), Claude'a giden geçmişin sınırı, yarıda kesilen yanıtı son tam cümlesinde kesme ve ipucu için sohbet dökümü |
| `konusma_tanima.dart` | Konuşma tanıma dinleyicilerini ekrana bağlama ve bırakma, dinleme dilini seçme (zaman aşımı, yedek `en_US`), sessizlik ve hata bekleme süreleri; Reading ve Voice Studio ortak kullanır |
| `dikte.dart` | Parça parça gelen konuşma metnini birleştirme, konuşma tanıma hata mesajları |
| `ekran_acik.dart` | Android penceresinin ekranı açık tutma bayrağını açıp kapatan ince kanal sarmalayıcısı (`yeni_english/ekran`); Voice Studio sohbeti kullanır |
| `konusma_kaydi.dart` | Kayıtlı Voice Studio sohbetleri |
| `randevu.dart` | Eğitmenin öğrencileri ve haftalık speaking randevuları |
| `video_onbellek.dart` | Reels videolarını indirip telefonda saklama (300 MB sınırı) |
| `icerik_onbellek.dart` | Kelime ve video listesini indirme, son başarılı yanıtı telefonda saklama, taban adres ve liste yokken çıkan "Tekrar dene" görünümü |
| `uzak_ayar.dart` | Remote Config'in tek okuma noktası: değerleri indirme, doğrulama ve dinleyenlere duyurma |
| `destek_bilgisi.dart` | Yakalanmamış hataları kısa özetle telefona yazma, yayın derlemesinde çöken ekranın yerine çıkan kutu, Ayarlar'daki "Destek bilgisi" metni (son yapay zekâ hatası ve uzak ayar özeti dahil) |
| `nova_dili.dart` | Nova'nın yanıt dili (Türkçe ya da İngilizce) ve saklanması |
| `seviye.dart` | Kullanıcının seviyesi: önce profil, sonra telefondaki kayıt, ikisi de yoksa A2 |
| `temalar.dart` | 5 tema ve seçili temanın saklanması |
| `globals.dart` | Favoriler, sesli okuma ayarları, liste verisini çözen yardımcılar, sayfa geçişleri |
| `guncelleme.dart` | `uzak_ayar.dart` üzerinden gelen `current_version` ile karşılaştırıp, ana menü en üstteyken güncelleme penceresi gösterme; düğme App Distribution sayfasını açar |

### Ekranlar

| Ana menüdeki kart | Sınıf | Dosya |
|---|---|---|
| Cinematic Mode | `FilmKesitleriEkrani` | `lib/screens/reels_modulu.dart` |
| Favorite Reels | `FavorilerEkrani` | `lib/screens/reels_modulu.dart` |
| Voice Studio | `KonusmaPratigiEkrani` | `lib/screens/speaking_modulu.dart`, `lib/screens/speaking/` |
| Word Vault | `SeviyeliKelimeEkrani`, `TestEkrani` | `lib/screens/kelime_modulu.dart`, `lib/screens/kelime/` |
| Reading Lounge | `OkumaPratigiEkrani` | `lib/screens/reading_modulu.dart` |
| Word Match | `EslestirmeModulu` | `lib/screens/eslestirme_modulu.dart` |
| My Tutor | `EgitmenimEkrani`, `EgitmenPaneliEkrani`, `SohbetEkrani` | `lib/hesap/` |
| My Profile | `ProfilEkrani`, `GirisEkrani` | `lib/hesap/` |

### Bölünmüş modüller

Voice Studio ve Word Vault ekranlarının durumu ve mantığı modül dosyasında, çizimi ve yardımcıları
alt klasördeki dosyalardadır. `part` ile bağlanan dosyalar aynı kütüphanedir: State sınıfının özel
(`_` ile başlayan) alanlarına erişir ve ekranı `setState` yerine State'teki `_yenile` ile yeniler.

| Dosya | İçerik |
|---|---|
| `lib/screens/speaking_modulu.dart` | `KonusmaPratigiEkrani`: durum, sohbet başlatma/yükleme/saklama, Claude'a gönderme, çeviri, ipucu, `build` |
| `lib/screens/speaking/konusma_verisi.dart` (part) | Karakterler, ses profilleri, konu kataloğu |
| `lib/screens/speaking/konusma_sesi.dart` (part) | Cihaz seslerini bulma, ses profilini uygulama, sesli okuma |
| `lib/screens/speaking/konusma_dinleme.dart` (part) | Mikrofonla dinleme: parça parça dikte, bitirme, iptal |
| `lib/screens/speaking/konusma_panelleri.dart` (part) | İpucu penceresi, karakter ve ses ayar paneli, kayıtlı sohbetler menüsü |
| `lib/screens/speaking/konusma_vitrini.dart` (part) | Konu seçim ekranı |
| `lib/screens/speaking/sohbet_gorunumu.dart` (part) | Mesaj balonları, yazı ve ses çubuğu, ses dalgası |
| `lib/screens/kelime_modulu.dart` | `SeviyeliKelimeEkrani`: durum, kelimeleri getirme, deste, sesli okuma, `build`; alttaki üç bağımsız dosyayı dışa aktarır |
| `lib/screens/kelime/kelime_verisi.dart` | Satırları düzenleme, filtreleme, türe göre dizme, Pixabay resmi (ekrandan bağımsız) |
| `lib/screens/kelime/test_ekrani.dart` | `TestEkrani` (quiz) |
| `lib/screens/kelime/kelime_basligi.dart` | `KelimeBasligi`: kartta ve quizde uzun kelimeyi harf ortasından bölmeden sığdıran başlık |
| `lib/screens/kelime/kelime_kartlari.dart` (part) | Kartın ön ve arka yüzü, çevirme, arka plan kartları |
| `lib/screens/kelime/kelime_panelleri.dart` (part) | İlerleme, kaydırma hedefleri, alt düğmeler, yan menü, filtre penceresi, istatistikler |

## Yapay zekâ

Bütün çağrılar `ClaudeServisi` üzerinden Claude Messages API'ye gider. Ekranlar HTTP isteğini
kendisi kurmaz; böylece model, zaman aşımı ve hata mesajları tek yerden değişir.

| Kullanan | Ne ister | Yöntem |
|---|---|---|
| Voice Studio | Karakter olarak sohbet yanıtı, mesaj çevirisi, ipucu | `gonder`, `sor` |
| Reading Lounge | Seviyeye uygun metin, okuma sonrası puan ve geri bildirim | `sor`, `jsonIste` |
| Nova | Bulunulan ekrana göre, Ayarlar'da seçilen tek dilde kısa tavsiye (kullanıcının adı, seviyesi ve ekran bilgisi gider) | `sor` |

- Varsayılan model `claude-haiku-5-5`; derlemede `CLAUDE_MODEL` ile değiştirilir. CI bu değeri
  vermez, yani dağıtılan APK'ya her zaman varsayılan model derlenir. Remote Config'teki
  `claude_model` doluysa istekler o modelle gider ([uzaktan yönetim](#uzaktan-yönetim)); sunucu o
  modeli bulamazsa (404) istek bir kez derlemedeki modelle yinelenir.
- Varsayılan dışındaki modellerde, model güvenlik nedeniyle yanıt vermezse istek sunucuda yedek modelle yeniden
  denenir; `--dart-define=CLAUDE_YEDEK_KAPALI=true` bunu kapatır.
- Anahtar derlemede verilmemişse servis istek atmaz, ekranda "Yapay zekâ bu sürümde bağlı değil"
  mesajı çıkar. Remote Config'te `ai_acik` kapalıysa da istek atılmaz; ekranda "Yapay zekâ şu an
  geçici olarak kapalı. Daha sonra tekrar dene." çıkar.
- İstek zaman aşımı 60 saniyedir.

### Yanıt sınırları

Her yanıt ücretlidir; yanıtın en çok kaç token olacağı (`max_tokens`) çağrıya göre seçilir.

| Çağrı | Sınır |
|---|---|
| Voice Studio sohbet yanıtı (`gonder` ve `sor` varsayılanı) | 800 |
| Voice Studio mesaj çevirisi | 800 |
| Voice Studio ipucu | 400 |
| Reading metni | 600 |
| Reading değerlendirmesi (`jsonIste` varsayılanı) | 600 |
| Nova tavsiyesi | 400 |

Yanıt sınıra takılıp yarıda kesilirse (`stop_reason: max_tokens`) `ClaudeYaniti.kesildi` true olur.
Reading metninde ve `jsonIste` çağrılarında bu, "Yapay zekânın yanıtı yarıda kesildi. Tekrar dene."
hatasına çevrilir. Voice Studio sohbetinde yanıt son tam cümlesinde kesilir (`konusma_istemi.dart`,
`tamCumleyeKirp`); yarım kalan son cümle gösterilmez, okunmaz, saklanmaz ve sonraki isteklere
gitmez. Hiç tam cümle yoksa aynı hataya çevrilir. Çeviri ve ipucu istekleri `kesilirseHata: true`
ile gider; yarıda kesilirlerse aynı hata çıkar.

Voice Studio her istekte sohbetin yalnızca son 20 mesajını gönderir (`konusma_istemi.dart`,
`gonderilenGecmisSiniri`); pencere öğretmen mesajıyla başlıyorsa o mesaj da atılır, böylece ilk
mesaj hep öğrencinindir. İpucu isteğinin dökümü de aynı sınırı kullanır. Ekranda ve kayıtta
sohbetin tamamı kalır.

### Yeniden deneme

Uygulamanın kullandığı servis (`ClaudeServisi.varsayilan`) geçici hatalarda isteği kendiliğinden
yeniden dener; kurucunun varsayılanı 0'dır (testler beklemesin diye).

| Hata | Davranış |
|---|---|
| 429, 500 ve üstü (529 dahil), bağlantı kurulamadı | 1 saniye, sonra 3 saniye bekleyip en çok 2 kez yeniden dener |
| 60 saniyelik zaman aşımı | 1 saniye bekleyip yalnızca 1 kez yeniden dener |
| 400, 401, 403, 404 | Yeniden denemez |

Sunucu `retry-after` başlığıyla daha uzun bir süre isterse ona uyulur; 10 saniyeden uzun isterse
beklenmez, hata hemen gösterilir. Yeniden deneme, hatanın ekrana çıkmasını geciktirir: internet
hiç yokken bağlantı mesajı yaklaşık 4 saniye sonra, yanıt hiç gelmiyorsa zaman aşımı mesajı
yaklaşık 2 dakika sonra çıkar.

## Kelime ve video listesi önbelleği

Kelime (`WORD`) ve video (`VIDEO`) listesi yalnızca `lib/core/icerik_onbellek.dart` içindeki
`IcerikOnbellek.getir` üzerinden indirilir; Word Vault, Word Match ve Cinematic Mode HTTP isteğini
kendisi kurmaz.

- **Önce ağ, olmazsa önbellek.** İnternet varken hocanın tabloya eklediği içerik ilk açılışta
  görünür. İstek 12 saniyede yanıtlanmazsa ya da başarısız olursa telefondaki son başarılı liste
  gösterilir.
- **Neyin başarı sayıldığı.** Yanıt 200 ise ve en az bir kullanılabilir satır taşıyorsa ham yanıt
  telefona yazılır. Boş liste, çözülemeyen gövde, hata kodu ya da tek geçerli satırı olmayan yanıt
  önbelleğin üstüne yazılmaz.
- **Ekrandaki not.** Liste önbellekten geldiyse kısa bir uyarı çıkar: sunucuya ulaşılamadıysa
  "İnternete ulaşılamadı. Son indirilen liste gösteriliyor.", sunucu yanıt verip liste boş ya da
  kullanılamaz geldiyse "Sunucudan kullanılabilir liste gelmedi. Son indirilen liste gösteriliyor."
- **Hiç veri yoksa** üç ekranda da ortak `IcerikYokGorunumu` çıkar: Türkçe açıklama ve "Tekrar
  dene" düğmesi.
- **Taban adres** `varsayilanIcerikTabanAdresi` sabitidir. Remote Config'teki `icerik_adresi`
  doluysa `icerikTabanAdresiniAyarla` ile değişir; yalnızca `https` adres kabul edilir, geçersiz
  değer varsayılana döndürür. Önbellek adrese göre değil sayfa adına göre tutulur.
- **Ayarlanan adres çalışmazsa.** Taban adres varsayılandan farklıysa ve işe yarar liste vermezse
  (hata kodu, çözülemeyen ya da boş yanıt, bağlantı hatası) önbellekten önce aynı sayfa varsayılan
  adresle bir kez denenir. Oradan gelen liste notsuz gösterilir ama önbelleğe yazılmaz: önbellek,
  ayarlanan adresin son başarılı listesi olarak kalır. İlk deneme zaman aşımına uğradıysa
  varsayılan denenmez; iki denemenin toplam beklemesi 12 saniyeyi geçmez. Varsayılan adres de
  liste vermezse telefondaki son liste gösterilir; nottaki neden ayarlanan adresin sonucuna göre
  seçilir.

Önbellekten gelen video listesindeki videoların kendisi yine internet ister; yalnızca daha önce
inmiş videolar (`video_onbellek.dart`) oynar.

## Uzaktan yönetim

Remote Config yalnızca `lib/core/uzak_ayar.dart` içinde okunur (`UzakAyar`). Parametrelerin konsolda
nasıl açılacağı ve sahibin hangisini ne zaman değiştireceği
[kurulum](kurulum.md#uzaktan-yönetim-remote-config) dosyasındadır; Remote Config'te gizli bilgi
durmaz ([karar 0006](kararlar/0006-uzaktan-yonetim-remote-config.md)).

| Değer | Kullanan | Doğrulama |
|---|---|---|
| `current_version` | `guncelleme.dart` | Telefondaki sürümden yeni değilse ya da boşsa pencere çıkmaz |
| `ai_acik` | `ClaudeServisi`, Nova | Yalnızca açıkça kapalı yazılırsa (`false`, `0`, `hayır`, `kapalı`, `off`) kapanır; boş ya da tanınmayan değer açık sayılır |
| `claude_model` | `ClaudeServisi.gecerliModel` | Model adına benzemeyen değer (boşluk, tırnak, cümle) yok sayılır |
| `duyuru` | Ana menüdeki `DuyuruSeridi` | Tek satıra indirilir, 200 karakterde kırpılır |
| `icerik_adresi` | `main.dart` içindeki `uzakAyarlariBagla` → `icerikTabanAdresiniAyarla` | Yalnızca `https` ve alan adı olan adres |

- **Ne zaman indirilir.** Ana menü yüklemeyi güncelleme denetimiyle birlikte (`guncellemeKontrolEt`)
  üç yerde başlatır: açılırken, uygulama arka plandan öne gelince (`AppLifecycleListener`) ve
  başka bir ekrandan ana menüye dönülünce. Ayrıca her yapay zekâ isteği arka planda tazeleme
  başlatır, isteği bekletmez. Önce telefonda saklı son değerler, sonra sunucudaki değerler okunur;
  aynı anda gelen çağrılar tek isteği paylaşır.
- **Geçerlilik süresi.** Sunucuya en sık 15 dakikada bir gidilir (`uzakAyarTazelemeAraligi`,
  Remote Config'in `minimumFetchInterval` değeri). Konsoldaki değişiklik çoğunlukla bu süre
  dolduktan sonraki ilk tazelemede (öne geliş, ana menüye dönüş, yapay zekâ isteği ya da açılış)
  telefona iner; en kötü durumda yaklaşık 30 dakika sürer, çünkü Remote Config'in sayacı telefonda
  kalıcıdır ama koddaki sayaç uygulama her açıldığında yeniden başlar.
- **Güncelleme penceresi** yalnızca ana menü en üstteyken açılır. Üstte başka bir ekran ya da
  pencere varsa (alıştırmanın ortası) açılmaz; ana menüye dönülünce yeniden bakılır. Aynı sürüm
  için pencere oturumda bir kez açılır: "SONRA" denirse uygulama kapatılıp açılana ya da
  `current_version` yeniden yükseltilene kadar tekrar sorulmaz.
- **İndirilemezse** telefonda saklı son değerler, o da yoksa koddaki varsayılanlar
  (`uzakAyarVarsayilanlari`) geçerlidir. `UzakAyar` hiçbir durumda hata atmaz; Firebase
  başlatılamamışsa varsayılanlarla sürer.
- **`icerik_adresi`** telefonda saklı değer okunur okunmaz, sonra da her çekimde değiştiyse
  uygulanır. Dolu bir adresten sonra alan boşaltılırsa varsayılan adrese dönülür. Uygulamayı
  yeniden başlatmak gerekmez; yeni adres bir sonraki liste isteğinde kullanılır.
- **Duyuru** kapatılınca metni telefonda saklanır; aynı metin yeniden gösterilmez.

## Açılış sırası

`lib/main.dart` şu sırayla çalışır:

1. `hataYakalamayiKur()`: yakalanmamış hatalar (`FlutterError.onError`,
   `PlatformDispatcher.onError`) kısa bir özetle telefona yazılır, sonra önceki dinleyiciye
   iletilir. Yalnızca yayın derlemesinde çöken ekranın yerine "Bu bölüm açılamadı" kutusu
   (`CokenEkranKutusu`) çizilir; hata ayıklama derlemesinde Flutter'ın kırmızı ekranı kalır.
2. `uzakAyarlariBagla()`: `icerik_adresi` kancası bağlanır.
3. `uygulamayiHazirla()`: ekran dikeye kilitlenir (`SystemChrome`; `AndroidManifest.xml` içinde yön
   kilidi yoktur), `Firebase.initializeApp` en çok 15 saniye beklenir, favoriler ve tema yüklenir.
   Firebase başlatılamazsa uygulama girişsiz açılır ve neden Destek bilgisi'nde görünür.
4. `runApp`.

Hata özeti hatanın türünü, ilk satırının en çok 100 karakterini ve uygulama kodundaki ilk
dosya:satır konumunu taşır; içindeki adres, e-posta, uzun diziler ve derlemedeki anahtarlar
örtülür. Yalnızca son hata saklanır. Hiçbir şey dışarı gönderilmez
([güvenlik](../SECURITY.md#destek-bilgisi)).

Yapay zekâ hataları için ayrı bir kayıt vardır: `claude_servisi.dart` kullanıcıya dönen son hatayı
bellekte tutar (`sonClaudeHatasi`: zaman
ve teknik ayrıntı); telefona yazılmaz, uygulama kapanınca silinir. Geçici bir hata (internet yok,
zaman aşımı, 429, 5xx) kalıcı bir arızanın (anahtar, bakiye, model) kaydını ezmez.
`destek_bilgisi.dart` bu kaydı ve `UzakAyar.deger` özetini okuyup Destek bilgisi'ne iki satır
olarak ekler; bağımlılık tek yönlüdür (`destek_bilgisi` → `claude_servisi`, `uzak_ayar`). Satırlarda
neyin yazılıp neyin örtüldüğü [güvenlik](../SECURITY.md#destek-bilgisi) dosyasındadır.

## Voice Studio: saklama ve yaşam döngüsü

- **Saklama.** Açık sohbet her öğretmen yanıtından sonra, uygulama arka plana geçerken, başka
  sohbete geçerken ve ekrandan çıkarken `konusmaKayitlari` anahtarına yazılır; en yeni 30 sohbet
  tutulur. Açık sohbetin kaydı yerinde güncellenir, yeni yanıt yoksa yeniden yazılmaz. Açılan
  kayıtlı sohbet listeden silinmez, listenin sonuna taşınır. Yanıtı alınamayan mesaj ve hata
  balonları kayda girmez.
- **Yaşam döngüsü.** Ekran `WidgetsBindingObserver` ile uygulamanın durumunu izler. `hidden`,
  `paused` ve `detached` durumlarında (başka uygulama, ana ekran, ekran kilidi) dinleme iptal
  edilir, sesli okuma durur ve konuşma saklanır. Söylenen yazı kutusunda kalır ama gönderilmez;
  geri gelince dinleme kendiliğinden başlamaz. `inactive` (bildirim perdesi, izin penceresi, ses
  paneli gibi kısa odak kaybı) hiçbir şeyi kesmez.
- **Seslendirme.** Uygulama arka plandayken ya da kullanıcı konu ekranına döndükten sonra gelen
  yanıt sohbete yazılır ve saklanır ama okunmaz. `inactive` arka plan sayılmaz; o sırada gelen
  yanıt okunur.
- **Ekran.** Sohbet açıkken (yeni konu seçilince ya da kayıtlı sohbet açılınca) ekran açık tutulur:
  `lib/core/ekran_acik.dart` içindeki `ekraniAcikTut`, `yeni_english/ekran` kanalının `acikTut`
  yöntemiyle `MainActivity.kt` içinde pencereye `FLAG_KEEP_SCREEN_ON` ekler; konu ekranına dönünce
  ve ekrandan çıkınca kaldırır. Kanalın karşılığı yoksa (web, test) çağrı sessizce yok sayılır.
  Bu kanal projedeki elle yazılmış tek Android kodudur; pull request kontrolü APK derlemediği için
  Kotlin tarafı ancak `main` derlemesinde ve telefonda doğrulanır.
- **Kaydırma.** Liste yeni mesajda, yazma göstergesi çıkınca ve klavye açılınca en alta kayar.
  Kullanıcı listeyi elle yukarı kaydırdıysa gelen yanıt listeyi çekmez; kendi mesajını gönderince
  ya da elle en alta dönünce izleme yeniden başlar.

## Veri modeli

### Firestore

Erişim kuralları `firestore.rules` dosyasındadır. Kurallar `sohbetler` ve `mesajlar` alanlarını tek
tek denetler; `users` belgesinde yalnızca `rol` alanını kilitler, öteki alan adları
`lib/hesap/hesap_servisi.dart` içinden gelir.

**`users/{uid}`** – her hesap için bir belge.

| Alan | Tür | Not |
|---|---|---|
| `ad` | metin | |
| `rol` | `ogrenci` ya da `egitmen` | Yalnızca Firebase konsolundan değişir |
| `seviye` | A1–C2 | Kayıtta seçilir; eğitmen hesabında kullanılmaz (eğitmenin seviyesi telefonda saklanır) |
| `hedef` | metin | Öğrencinin öğrenme hedefi |
| `egitmenId` | uid | Öğrencinin seçtiği eğitmen; bırakınca silinir |
| `tanitim`, `uzmanliklar`, `diller`, `musaitGunler` | metin / liste | Eğitmen profili |
| `olusturma` | zaman | |

**`sohbetler/{ogrenciId}_{egitmenId}`** – her öğrenci–eğitmen çifti için bir belge.

| Alan | Not |
|---|---|
| `ogrenciId`, `egitmenId` | Belge kimliğiyle aynı olmak zorunda |
| `sonMesaj`, `sonGonderen`, `sonZaman` | Liste görünümü için |
| `okunmamisOgrenci`, `okunmamisEgitmen` | Okunmamış sayaçları |

**`sohbetler/{id}/mesajlar/{mesajId}`** – `gonderen`, `metin` (1–1000 karakter), `zaman`. Mesaj
değiştirilemez ve silinemez. Öğrenci eğitmeni bırakırsa sohbete yazılamaz.

### Telefonda saklananlar (SharedPreferences)

| Anahtar | İçerik |
|---|---|
| `favori_sahneler` | Beğenilen reels ve verilen adlar |
| `konusmaKayitlari` | Kayıtlı Voice Studio sohbetleri |
| `egitmen_ogrencileri_<uid>` | Eğitmenin öğrencileri ve randevuları |
| `userLevel` | Seviye |
| `app_theme_index` | Seçili tema |
| `tts_perde`, `tts_hiz` | Sesli okuma ayarları |
| `nova_dili` | Nova'nın yanıt dili: `tr` (varsayılan) ya da `en` |
| `aiVoice`, `aiMode`, `speakingAutoSend` | Voice Studio tercihleri |
| `kapatilan_duyuru` | Kapatılan son duyurunun metni |
| `son_hata_ozeti`, `son_hata_zamani` | Yakalanan son hatanın özeti ve zamanı (Destek bilgisi'nde görünür) |

`egitmen_ogrencileri_<uid>` dışındaki anahtarlar hesaba bağlı değildir; hiçbiri çıkış yapınca
silinmez. Veriler uygulama silinince ya da telefon değişince kaybolur.

SharedPreferences dışında telefonda duranlar:

| Ne | Nerede |
|---|---|
| Son başarılı kelime ve video listesi (ham sunucu yanıtı) | Uygulamanın kalıcı klasöründe `icerik/WORD.json` ve `icerik/VIDEO.json` ([içerik önbelleği](#kelime-ve-video-listesi-önbelleği)) |
| İndirilen videolar | Uygulamanın önbellek klasörü |
| Remote Config'ten son indirilen değerler | Firebase'in kendi deposu |

### Firebase Authentication

E-posta, şifre ve görünen ad burada durur.

## Derleme ve dağıtım

```mermaid
flowchart LR
  P[push: main, doküman dışı değişiklik] --> K[Claude anahtarını dene]
  K --> A[flutter analyze + flutter test]
  A --> B[APK derle]
  B -->|main| D[App Distribution: testerlar grubu]
  E["push: v* sürüm etiketi"] --> V[etiketi denetle: sürüm numarası, main]
  V --> K
  B -->|etiket| S["App Distribution: testerlar + sinif grupları"]
  PR[pull request] --> T[flutter analyze + flutter test]
```

Adımlar `.github/workflows/flutter_build.yml` dosyasındadır. `main` push'unun APK'sı yalnızca
`testerlar` grubuna, `v*` sürüm etiketinin APK'sı `testerlar` ve `sinif` (hoca ve öğrenciler)
gruplarına, `CHANGELOG.md`'deki sürüm bölümünü taşıyan notla gider
([sürüm süreci](surum-sureci.md)). Yalnızca doküman (`**.md`, `docs/**`)
değişen push'ta bu iş akışı çalışmaz; sürüm etiketi ise her zaman derlenir. Etiketin adı
`pubspec.yaml` sürümüyle aynı değilse ya da etiketlenen commit `main`'de değilse etiket derlemesi
başlamadan durur. Pull request'lerde ayrı bir iş akışı
(`.github/workflows/pr_kontrol.yml`) yalnızca `flutter analyze` ve `flutter test` koşar; APK
derlemez, anahtarı denemez, dağıtım yapmaz ve hiçbir secret kullanmaz. İki dosyadaki Flutter sürümü
aynı tutulur. Derleme iş akışı GitHub →
Actions sayfasından elle de başlatılabilir; elle başka bir daldan başlatılırsa APK derlenir ama
dağıtılmaz ve hiçbir yerden indirilemez: APK Actions artifact'ı olarak yüklenmez
([karar 0005](kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md)). GitHub iş akışını seçilen dal ya
da etiketteki dosyadan çalıştırır: bu değişiklikten önce ayrılmış bir dal ya da eski bir etiket
seçilirse oradaki eski adımlar çalışır ve APK yeniden artifact olarak yüklenir
([bir kerelik geçiş işi](kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md#bir-kerelik-geçiş-işi)).
Aynı dal ya da etiket için
derlemeler sırayla çalışır. Analiz ya da test başarısız olursa
APK derlenmez. Claude anahtarı tanımlı ama çalışmıyorsa derleme durur; hiç tanımlı değilse `main`
derlemesi uyarı verip devam eder, sürüm etiketi derlemesi durur. Elle başlatırken
`anahtar_denemesini_atla` seçilirse anahtar denenmeden derlenir; o APK'da yapay zekâ çalışmayabilir.
Sürüm etiketinde bu seçenek geçersizdir: anahtar her zaman denenir.

APK, GitHub Secrets'taki kalıcı anahtarla imzalanır ve imza derlemeden sonra denetlenir
([kurulum](kurulum.md#kalıcı-imza-anahtarı)). İmza secret'larından biri eksikse `main` derlemesi
uyarı verip debug imzayla sürer; sürüm etiketi derlemesi durur. APK beklenen anahtarla
imzalanmamışsa ya da imzası doğrulanmıyorsa her derleme durur. Denetim yapılamıyorsa (denetim aracı
yok ya da çıktısı tanınmıyor) `main` derlemesi uyarı verip sürer, sürüm etiketi derlemesi durur.

## Bilinen sınırlar

- **Kendi sunucusu yok.** Claude anahtarı APK'nın içindedir ([güvenlik](../SECURITY.md)).
- **Yalnızca Android.** iOS ve web için Firebase ayarı yapılmadı; web derlemesinde hesap ve mesajlaşma
  çalışmaz.
- **Kelime ve video listesi üçüncü taraf bir köprüden gelir** (`opensheet.elk.sh`). O servis
  kapanırsa listeyi daha önce indirmiş telefonlar son listeyle çalışır; adres Remote Config'teki
  `icerik_adresi` ile değiştirilebilir. Uygulamaya gömülü bir liste yoktur: listeyi hiç indirmemiş
  telefonda (ilk açılışta internet ya da köprü yoksa) Word Vault, Word Match ve Cinematic Mode
  "Tekrar dene" ekranında kalır.
- **Uzaktan yönetim anında etkili değildir**; değişikliğin telefona inmesi 30 dakikayı bulabilir
  ([uzaktan yönetim](#uzaktan-yönetim)).
- **Hata kaydı yalnızca telefonda durur.** Uzaktan çökme bildirimi yoktur; kullanıcı Destek
  bilgisi'ni kopyalayıp göndermezse sahibi hatayı görmez. Yalnızca son hata saklanır. Son yapay
  zekâ hatası telefona da yazılmaz; uygulama kapanınca silinir.
- **Yalnızca dikey kullanım.** Yön kilidi Dart tarafındadır; tablette ve bölünmüş ekranda Android
  bunu yok sayabilir, telefon yan tutulurken açılışta ekran kısa süre yatay görünebilir.
- **Voice Studio sohbet yanıtı 800 token'da kesilirse** son tam cümlesinde biter; yanıt kısalır.
- **Voice Studio sohbeti açık bırakılırsa ekran kapanmaz** ve telefon pil tüketir; ekran ancak
  konu ekranına dönünce ya da Voice Studio'dan çıkınca telefonun kendi süresiyle kapanır.
- **Videolar listedeki adreslerden doğrudan indirilir.** Adresler kodda değil tablodadır; o
  sunucu kapanırsa ya da adres değişirse video açılmaz.
- **Konuşma tanıma telefonun kendi servisidir** (`speech_to_text`); telefonun ayarına göre ses
  Google'a gidebilir ve internetsiz çalışmayabilir.
- **Yazı tipleri `google_fonts` paketiyle gelir**; uygulamaya gömülü değildir, ilk kullanımda
  internetten inebilir.
- **Randevular, favoriler ve kayıtlı Voice Studio sohbetleri telefonda durur**; hesapla eşitlenmez,
  başka telefona taşınmaz. Sohbetler hesaba bağlı değildir: aynı telefonda başka hesapla girilince
  de görünür.
- **Telefona bildirim gelmez.** Mesajlar yalnızca uygulama açıkken görünür.

Bunların ne zaman ele alınacağı [yol haritasında](yol-haritasi.md) yazılıdır.
