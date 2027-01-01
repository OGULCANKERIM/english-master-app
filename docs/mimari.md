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
  T -->|güncel sürüm numarası| R[Firebase Remote Config]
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
| `lib/main.dart` | Firebase'i başlatır, temayı ve favorileri yükler, açılış ekranını açar | Mantık içermez |
| `lib/core/` | Ekranlardan bağımsız mantık ve ortak servisler | Ekran içermez (tema tanımı, sayfa geçişi ve güncelleme penceresi buradadır); birim testi burada yoğunlaşır |
| `lib/screens/` | Açılış, ana menü, ayarlar ve öğrenme modülleri | Her modül kendi dosyasında; büyük modülün parçaları kendi alt klasöründe (`speaking/`, `kelime/`) |
| `lib/services/` | Nova yapay zekâ koçu | |
| `lib/hesap/` | Giriş, profil, eğitmenler, mesajlaşma, randevular | Firestore'a yalnızca buradaki `hesap_servisi.dart` ve `mesaj_servisi.dart` yazar |
| `test/` | `core`, `screens`, `services` ve `hesap` için birim testleri; Ayarlar, ana menü, giriş, profil ve randevu formu, mesaj rozeti, Word Vault quiz'i, Reading ve Voice Studio için widget testleri | Testler Firebase'e ve ağa bağlanmaz (sahte servis ve akışlarla çalışır); eğitmen paneli, sohbet, Word Vault kartları, Word Match ve Cinematic Mode için widget testi yok |

Firebase'i `lib/hesap` dışında üç dosya daha kullanır: `lib/main.dart` (başlatma),
`lib/core/guncelleme.dart` (Remote Config) ve `lib/services/ai_coach_system.dart` (girişli
kullanıcının adı).

### `lib/core` dosyaları

| Dosya | Görev |
|---|---|
| `ayarlar.dart` | Derlemede verilen değerler (anahtarlar, model adı) ve `uygulamaSurumu` |
| `claude_servisi.dart` | Claude'a giden tek kapı: `gonder`, `sor`, `jsonIste` |
| `konusma_istemi.dart` | Voice Studio'nun Claude'a verdiği sistem metni (her karaktere eklenen sabit güvenlik kuralı ve ortak düzeltme kuralı dahil) ve ipucu için sohbet dökümü |
| `konusma_tanima.dart` | Konuşma tanıma dinleyicilerini ekrana bağlama ve bırakma, dinleme dilini seçme (zaman aşımı, yedek `en_US`), sessizlik ve hata bekleme süreleri; Reading ve Voice Studio ortak kullanır |
| `dikte.dart` | Parça parça gelen konuşma metnini birleştirme, konuşma tanıma hata mesajları |
| `konusma_kaydi.dart` | Kayıtlı Voice Studio sohbetleri |
| `randevu.dart` | Eğitmenin öğrencileri ve haftalık speaking randevuları |
| `video_onbellek.dart` | Reels videolarını indirip telefonda saklama (300 MB sınırı) |
| `nova_dili.dart` | Nova'nın yanıt dili (Türkçe ya da İngilizce) ve saklanması |
| `seviye.dart` | Kullanıcının seviyesi: önce profil, sonra telefondaki kayıt, ikisi de yoksa A2 |
| `temalar.dart` | 5 tema ve seçili temanın saklanması |
| `globals.dart` | Favoriler, sesli okuma ayarları, liste verisini çözen yardımcılar, sayfa geçişleri |
| `guncelleme.dart` | Remote Config'teki `current_version` ile karşılaştırıp güncelleme penceresi gösterme; düğme App Distribution sayfasını açar |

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
| `lib/screens/kelime_modulu.dart` | `SeviyeliKelimeEkrani`: durum, kelimeleri getirme, deste, sesli okuma, `build`; alttaki iki bağımsız dosyayı dışa aktarır |
| `lib/screens/kelime/kelime_verisi.dart` | Satırları düzenleme, filtreleme, türe göre dizme, Pixabay resmi (ekrandan bağımsız) |
| `lib/screens/kelime/test_ekrani.dart` | `TestEkrani` (quiz) |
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
  vermez, yani dağıtılan APK her zaman varsayılan modeli kullanır.
- Varsayılan dışındaki modellerde, model güvenlik nedeniyle yanıt vermezse istek sunucuda yedek modelle yeniden
  denenir; `--dart-define=CLAUDE_YEDEK_KAPALI=true` bunu kapatır.
- Anahtar derlemede verilmemişse servis istek atmaz, ekranda "Yapay zekâ bu sürümde bağlı değil"
  mesajı çıkar.
- İstek zaman aşımı 60 saniyedir.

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

Bu veriler uygulama silinince ya da telefon değişince kaybolur. İndirilen videolar uygulamanın
önbellek klasöründe durur.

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
  kapanırsa Word Vault, Word Match ve Cinematic Mode boş kalır.
- **Videolar listedeki adreslerden doğrudan indirilir.** Adresler kodda değil tablodadır; o
  sunucu kapanırsa ya da adres değişirse video açılmaz.
- **Konuşma tanıma telefonun kendi servisidir** (`speech_to_text`); telefonun ayarına göre ses
  Google'a gidebilir ve internetsiz çalışmayabilir.
- **Yazı tipleri `google_fonts` paketiyle gelir**; uygulamaya gömülü değildir, ilk kullanımda
  internetten inebilir.
- **Randevular ve favoriler telefonda durur**; hesapla eşitlenmez, başka telefona taşınmaz.
- **Telefona bildirim gelmez.** Mesajlar yalnızca uygulama açıkken görünür.

Bunların ne zaman ele alınacağı [yol haritasında](yol-haritasi.md) yazılıdır.
