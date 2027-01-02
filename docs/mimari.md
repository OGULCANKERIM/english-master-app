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
  T -->|profil, ilerleme özeti, mesajlar| F[Cloud Firestore]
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
| `lib/screens/` | Açılış, ana menü, ayarlar ve öğrenme modülleri | Her modül kendi dosyasında; büyük modülün ve ana menünün parçaları kendi alt klasöründe (`speaking/`, `kelime/`, `ana_menu/`) |
| `lib/services/` | Nova yapay zekâ koçu | |
| `lib/hesap/` | Giriş, profil, eğitmenler, Eğitmen Paneli, mesajlaşma, ilerleme özeti, zor kelimeler destesinin saklanması, randevular ([dosyalar](#libhesap-dosyaları)) | Firestore'a yalnızca buradaki `hesap_servisi.dart` ve `mesaj_servisi.dart` yazar; ilerleme, herkese mesaj ve "Eğitmenime gönder" bu ikisi üzerinden gider |
| `test/` | `core`, `screens`, `services` ve `hesap` için birim testleri; Ayarlar, ana menü (ilk adımlar kartı ve özet dahil), giriş, profil ve randevu formu, mesaj rozeti, sohbet, herkese mesaj, "Eğitmenime gönder", Eğitmen Paneli'nin öğrenci listesi, öğrenci detayı, ilerleme kartı, kelime testi, Word Vault, Word Match, Reading ve Voice Studio için widget testleri | Testler Firebase'e ve ağa bağlanmaz (sahte servis, sahte sohbet kaynağı ve akışlarla çalışır); "My Tutor" akışının eğitmen listesi ve seçili eğitmen ekranları ile Cinematic Mode'un video oynatımı için widget testi yok |

Firebase'i `lib/hesap` dışında dört dosya daha kullanır: `lib/main.dart` (başlatma),
`lib/core/uzak_ayar.dart` (Remote Config), `lib/core/destek_bilgisi.dart` (Firebase'in başlayıp
başlamadığı) ve `lib/services/ai_coach_system.dart` (girişli kullanıcının adı). `lib/core/seviye.dart`
profili `HesapServisi` üzerinden okur.

### `lib/core` dosyaları

| Dosya | Görev |
|---|---|
| `ayarlar.dart` | Derlemede verilen değerler (anahtarlar, model adı) ve `uygulamaSurumu` |
| `claude_servisi.dart` | Claude'a giden tek kapı: `gonder`, `sor`, `jsonIste`; yanıt sınırları, yeniden deneme, uzaktan kapatma, model seçimi ve kullanıcıya dönen son hatanın bellekteki kaydı |
| `konusma_istemi.dart` | Voice Studio'nun Claude'a verdiği sistem metni (her karaktere eklenen sabit güvenlik kuralı ve ortak düzeltme kuralı dahil), Claude'a giden geçmişin sınırı, yarıda kesilen yanıtı son tam cümlesinde kesme, ipucu için sohbet dökümü, serbest konuyu temizleme, seans özetinin istemi ve yanıtını çözme |
| `okuma.dart` | Reading'in saf mantığı: seviyeye göre metin uzunluğu ve yanıt sınırı, metin ve ipucu istemleri, metin ile anlama sorularını çözme (`okumaIceriginiCoz`), okuma doğruluğu (`okumaKarsilastir`), açıklamanın Türkçe yazılacağı seviyeler |
| `tekrar.dart` | Zor kelimeler destesinin saf modeli (`TekrarDestesi`): Leitner kutuları, tekrar günleri, tekrarı gelenlerin sırası ([zor kelimeler](#zor-kelimeler-ve-aralıklı-tekrar)) |
| `konusma_tanima.dart` | Konuşma tanıma dinleyicilerini ekrana bağlama ve bırakma, dinleme dilini seçme (zaman aşımı, yedek `en_US`), sessizlik ve hata bekleme süreleri; Reading ve Voice Studio ortak kullanır |
| `dikte.dart` | Parça parça gelen konuşma metnini birleştirme, konuşma tanıma hata mesajları |
| `ekran_acik.dart` | Android penceresinin ekranı açık tutma bayrağını açıp kapatan ince kanal sarmalayıcısı (`yeni_english/ekran`); Voice Studio sohbeti kullanır |
| `konusma_kaydi.dart` | Kayıtlı Voice Studio sohbetleri |
| `ilerleme.dart` | İlerleme özetinin saf modeli (`Ilerleme`): olayları işleme, aktif gün ve 14 günlük şerit hesabı, günlük sayaçlar, seri ve günlük hedef, göreli zaman ("3 gün önce"), telefondaki ve belgedeki kaydı birleştirme kuralı |
| `randevu.dart` | Eğitmenin öğrencileri ve haftalık speaking randevuları |
| `video_onbellek.dart` | Reels videolarını indirip telefonda saklama (300 MB sınırı) |
| `icerik_onbellek.dart` | Kelime ve video listesini indirme, son başarılı yanıtı telefonda saklama, taban adres ve liste yokken çıkan "Tekrar dene" görünümü |
| `uzak_ayar.dart` | Remote Config'in tek okuma noktası: değerleri indirme, doğrulama ve dinleyenlere duyurma |
| `destek_bilgisi.dart` | Yakalanmamış hataları kısa özetle telefona yazma, yayın derlemesinde çöken ekranın yerine çıkan kutu, Ayarlar'daki "Destek bilgisi" metni (son yapay zekâ hatası ve uzak ayar özeti dahil) |
| `nova_dili.dart` | Nova'nın yanıt dili (Türkçe ya da İngilizce) ve saklanması |
| `seviye.dart` | Kullanıcının seviyesi: önce profil, sonra telefondaki kayıt, ikisi de yoksa A2; girişli profili bir kez okuyan `girisliProfil` |
| `temalar.dart` | 5 tema ve seçili temanın saklanması |
| `globals.dart` | Favoriler, sesli okuma ayarları, liste verisini çözen yardımcılar, sayfa geçişleri |
| `guncelleme.dart` | `uzak_ayar.dart` üzerinden gelen `current_version` ile karşılaştırıp, ana menü en üstteyken güncelleme penceresi gösterme; düğme App Distribution sayfasını açar |

### `lib/hesap` dosyaları

| Dosya | Görev |
|---|---|
| `hesap_servisi.dart` | Oturum, `users` belgesini okuma ve yazma (profil, eğitmen seçimi, `ilerleme` alanı), eğitmen ve öğrenci sorguları |
| `mesaj_servisi.dart` | `sohbetler` ve `mesajlar`: canlı dinleme, eski sayfa okuma, gönderme (süreli gönderim dahil), okundu işareti, okunmamış sayaçları |
| `giris_ekrani.dart` | Giriş ve kayıt ekranı, hesap ekranlarının ortak parçaları, çıkış onayı, eğitmeni bırakma ve değiştirme onayının metni ve penceresi |
| `profil_ekrani.dart` | Profilim; çıkıştan önce bekleyen ilerleme özetini gönderme |
| `egitmen_ekranlari.dart` | "My Tutor" akışı (eğitmen listesi, eğitmen profili, seçili eğitmen) ve `EgitmenPaneliEkrani` |
| `egitmen/ogrenci_listesi.dart` | Eğitmen Paneli'nin "Öğrencilerim" bölümü: sıralama, Türk alfabesine göre ad karşılaştırma, öğrenci kartı, "Herkese mesaj" girişi ([Eğitmen Paneli](#eğitmen-paneli)) |
| `ogrenci_detay_ekrani.dart` | Eğitmenin bir öğrencisinin ilerleme özetine baktığı ekran |
| `ilerleme_servisi.dart` | Öğrenme ekranlarının olaylarını toplar, özeti telefonda saklar, öğrencinin belgesine seyrek yazar ([öğrenci ilerleme özeti](#öğrenci-ilerleme-özeti)) |
| `ilerleme_ozeti.dart` | Kullanıcının kendi özet kartı (`IlerlemeOzeti`), 14 günlük şerit (`EtkinlikSeridi`), tek satırlık döküm, günlük hedef ve seri satırı (`gunlukHedefSatiri`) |
| `tekrar_servisi.dart` | Zor kelimeler destesini telefonda saklar (`TekrarServisi`); kelime ekranlarının "bildi / bilemedi" bildirimlerini desteye işler. Firestore'a yazmaz |
| `sohbet_ekrani.dart` | Birebir sohbet ekranı ve okunmamış noktası ([mesajlaşma](#mesajlaşma)) |
| `sohbet/sohbet_kaynagi.dart` | Sohbet ekranının veri kapısı (`SohbetKaynagi`); varsayılanı `MesajServisi`'ne gider, testte sahtesi verilir |
| `sohbet/sohbet_mantigi.dart` | Sohbetin saf mantığı: gün etiketi, canlı pencere ile eski sayfaları birleştirme, "Görüldü" ve okundu koşulları, gönderilemeyen metni geri koyma |
| `sohbet/baglanti.dart` | Mesaj metninden `http`/`https` bağlantılarını ayıklama |
| `sohbet/mesaj_balonu.dart` | Mesaj balonu, tıklanabilir bağlantılı metin, gün ayırıcısı, bağlantıyı dış uygulamada açma |
| `toplu_mesaj.dart` | "Herkese mesaj": gönderim mantığı (`TopluMesaj`) ve sayfası |
| `hocama_gonder.dart` | "Eğitmenime gönder" düğmesi, gönderim ve mesaj metinlerini üreten saf işlevler |
| `mesaj_rozeti.dart` | Ana menü başlığındaki mesaj düğmesi ve rozet metni |
| `randevu_bolumu.dart` | Eğitmen Paneli'ndeki speaking randevuları bölümü |

### Ekranlar

| Ana menüdeki kart | Sınıf | Dosya |
|---|---|---|
| Cinematic Mode | `FilmKesitleriEkrani` | `lib/screens/reels_modulu.dart` |
| Favorite Reels | `FavorilerEkrani` | `lib/screens/reels_modulu.dart` |
| Voice Studio | `KonusmaPratigiEkrani` | `lib/screens/speaking_modulu.dart`, `lib/screens/speaking/` |
| Word Vault | `SeviyeliKelimeEkrani`, `TestEkrani` | `lib/screens/kelime_modulu.dart`, `lib/screens/kelime/` |
| Reading Lounge | `OkumaPratigiEkrani` | `lib/screens/reading_modulu.dart` |
| Word Match | `EslestirmeModulu` | `lib/screens/eslestirme_modulu.dart` |
| My Tutor (eğitmende My Students) | `EgitmenimEkrani`, `EgitmenPaneliEkrani`, `OgrenciDetayEkrani`, `TopluMesajSayfasi`, `SohbetEkrani` | `lib/hesap/` |
| My Profile | `ProfilEkrani`, `GirisEkrani` | `lib/hesap/` |

### Bölünmüş modüller

Voice Studio ve Word Vault ekranlarının durumu ve mantığı modül dosyasında, çizimi ve yardımcıları
alt klasördeki dosyalardadır. `part` ile bağlanan dosyalar aynı kütüphanedir: State sınıfının özel
(`_` ile başlayan) alanlarına erişir ve ekranı `setState` yerine State'teki `_yenile` ile yeniler.

| Dosya | İçerik |
|---|---|
| `lib/screens/speaking_modulu.dart` | `KonusmaPratigiEkrani`: durum, sohbet başlatma/yükleme/saklama, Claude'a gönderme, çeviri, ipucu, seans özeti, serbest konuyla başlatma, `build` |
| `lib/screens/speaking/konusma_verisi.dart` (part) | Karakterler, ses profilleri, konu kataloğu (ilk kategori başlangıç seviyesi içindir) |
| `lib/screens/speaking/konusma_sesi.dart` (part) | Cihaz seslerini bulma, ses profilini uygulama, sesli okuma |
| `lib/screens/speaking/konusma_dinleme.dart` (part) | Mikrofonla dinleme: parça parça dikte, bitirme, iptal |
| `lib/screens/speaking/konusma_panelleri.dart` (part) | İpucu penceresi, seans özeti sayfası, karakter ve ses ayar paneli, kayıtlı sohbetler menüsü |
| `lib/screens/speaking/konusma_vitrini.dart` (part) | Konu seçim ekranı ve "Kendi konunu yaz" kutusu |
| `lib/screens/speaking/sohbet_gorunumu.dart` (part) | Mesaj balonları, yazı ve ses çubuğu, ses dalgası |
| `lib/screens/kelime_modulu.dart` | `SeviyeliKelimeEkrani`: durum, kelimeleri getirme, deste (tekrarı gelen zor kelimeler önde, "Zorlandıklarım" süzgeci), sesli okuma, `build`; alttaki dört bağımsız dosyayı dışa aktarır |
| `lib/screens/kelime/kelime_verisi.dart` | Satırları düzenleme, filtreleme, türe göre dizme, zor kelimeleri listede bulma ve öne alma, Pixabay resmi (ekrandan bağımsız) |
| `lib/screens/kelime/test_ekrani.dart` | `TestEkrani` (quiz): sorular, yanlışların listesi, "Yanlışlarımı tekrar sor" turu |
| `lib/screens/kelime/test_mantigi.dart` | Test kelimelerini ve yanlış şıkları seçen saf işlevler (`testKelimeleriniSec`, `celdiricileriSec`) |
| `lib/screens/kelime/kelime_basligi.dart` | `KelimeBasligi`: kartta ve quizde uzun kelimeyi harf ortasından bölmeden sığdıran başlık |
| `lib/screens/kelime/kelime_kartlari.dart` (part) | Kartın ön ve arka yüzü, çevirme, arka plan kartları |
| `lib/screens/kelime/kelime_panelleri.dart` (part) | İlerleme, "Tekrar zamanı" notu, kaydırma hedefleri, alt düğmeler, yan menü ("Zorlandıklarım" dahil), filtre penceresi, istatistikler |
| `lib/screens/ana_menu/ilk_adimlar.dart` | Ana menüdeki ilk adımlar kartı: gösterilecek adımı hesaplayan saf `ilkAdim`, kart metinleri, kapatılanların telefondaki kaydı ([ilk adımlar kartı](#ana-menü-ilk-adımlar-kartı)) |
| `lib/screens/ana_menu/ozet_bolumu.dart` | Ana menüdeki ilerleme özeti: kartın ne zaman gösterileceği (`ozetGosterilsinMi`) ve etkinlik yokken gizlenmesi |

## Yapay zekâ

Bütün çağrılar `ClaudeServisi` üzerinden Claude Messages API'ye gider. Ekranlar HTTP isteğini
kendisi kurmaz; böylece model, zaman aşımı ve hata mesajları tek yerden değişir.

| Kullanan | Ne ister | Yöntem |
|---|---|---|
| Voice Studio | Karakter olarak sohbet yanıtı, mesaj çevirisi, ipucu, öğrenci isteyince seans özeti | `gonder`, `sor`, `jsonIste` |
| Reading Lounge | Seviyeye uygun metin ve üç anlama sorusu (tek istek); tanınmayan kelime varsa kısa ipucu | `sor`, `jsonIste` |
| Nova | Öğrencinin çalışma özetine dayanan, Ayarlar'da seçilen tek dilde tek somut adım (kullanıcının adı, seviyesi, ekran bilgisi, ilerleme sayıları, en çok zorlandığı beş kelime ve hedefi gider) | `sor` |

Hangi işin yapay zekâya gitmediği de maliyet kararının parçasıdır: Reading'in puanı ve anlama
sorularının denetimi uygulamada yapılır, bütün kelimeleri tanınan okumada ipucu istenmez, seans
özeti yalnızca öğrenci düğmeye basınca alınır ve sohbet ilerlemediyse yeniden istenmez, zor
kelimeler destesi ve günlük hedef hiç istek üretmez.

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
| Voice Studio seans özeti | 1000 |
| Reading metni ve anlama soruları | Seviyeye göre: A1 900, A2 1000, B1 1300, B2 1500, C1 1800, C2 2000 (`okuma.dart`, `okumaMetniTokenSiniri`) |
| Reading ipucu (`jsonIste` varsayılanı) | 600 |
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

## Reading Lounge: metin, sorular ve okuma doğruluğu

Saf mantık `lib/core/okuma.dart` içindedir; ekran (`lib/screens/reading_modulu.dart`) dinlemeyi ve
çizimi yapar.

- **Metin ve sorular tek istekte gelir.** İstem, seviyeye göre kelime aralığı verir (A1 40–60,
  A2 60–90, B1 90–130, B2 130–170, C1 170–220, C2 200–260) ve JSON ister: metin ile üç çoktan
  seçmeli soru (üçer şık, doğru şıkkın sırası). `okumaIceriginiCoz` bozuk soruları atar; yanıt JSON
  değilse tamamını metin sayar (soru kartı çizilmez, okuma yapılabilir); metin boşsa ya da yanıt
  JSON gibi başlayıp çözülemiyorsa hata gösterilir (ham JSON okuma parçası olarak çizilmez).
- **Anlama soruları uygulamada denetlenir.** Şık seçimi değiştirilemez; son soru da yanıtlanınca
  doğru sayısı ilerleme özetine yazılır. Yeni metin yanıtları sıfırlar.
- **Okuma doğruluğu uygulamada hesaplanır** (`okumaKarsilastir`): asıl metin ile konuşma tanımanın
  yazdığı metin küçük harfe çevrilip noktalamasız kelimelere ayrılır, sıra korunarak eşleşen
  kelimeler (en uzun ortak alt dizi) sayılır. Puan, metindeki kelimelerden tanınanların oranıdır;
  fazladan söylenen kelime puan düşürmez. Tanınmayan kelimeler kartta listelenir. Bu bir telaffuz
  ölçümü değildir ve ekranda böyle yazar: telefon kelimeyi duyduysa okunmuş sayılır; sayıyı rakamla
  yazan ya da özel adı tanımayan konuşma tanıma puanı düşürebilir (istem sayıları yazıyla ister).
- **Yapay zekâdan yalnızca ipucu istenir.** Tanınmayan kelime varsa en çok on iki kelime ve iki
  metinle kısa bir ipucu istenir; A1–A2 seviyesinde Türkçe yazdırılır ve seslendirilmez (İngilizce
  ses Türkçe metni okuyamaz). Bütün kelimeler tanındıysa istek gitmez. İpucu alınamazsa puan yine
  görünür, ilerlemeye yazılır ve eğitmene gönderilebilir; kartta ipucunun yerinde hata mesajı durur.

## Voice Studio: konular ve seans özeti

- **Konular.** Katalogun ilk kategorisi ("Everyday Situations") başlangıç seviyesi içindir.
  Öğrenci konu ekranının başındaki kutuya kendi konusunu yazabilir; metin `serbestKonuyuTemizle` ile
  tek satıra indirilir, tırnak ve denetim karakterleri atılır, 60 karakterde kesilir. Konu ne
  olursa olsun sabit güvenlik kuralı sistem metninin sonundadır.
- **Hata düzeltme.** Her karakterin sistem metninde ortak düzeltme kuralı vardır
  (`konusmaDuzeltmeKurali`): dil hatası yanıtın ilk cümlesinde kısaca düzeltilir.
- **Seans özeti.** En az bir tur konuşulduysa başlıktaki düğme `seansOzetiIstemi` ile tek bir JSON
  isteği atar: en çok dört düzeltme (yanlış, doğru, açıklama), dört kelime (İngilizce, Türkçe), bir
  güçlü yön ve bir öneri. İsteğe sohbetin son 20 mesajının dökümü gider. Açıklamalar A1–A2'de Türkçe
  istenir. Özet sohbete mesaj olarak eklenmez, saklanmaz, seslendirilmez ve ilerlemeye yazılmaz;
  sohbet ilerlemediyse son özet yeniden gösterilir, yeni istek atılmaz.

## Zor kelimeler ve aralıklı tekrar

Öğrencinin bilemediği kelimeler "Zorlandıklarım" destesine girer ve Leitner kutularıyla yeniden
sorulur. Model `lib/core/tekrar.dart` (saf), saklama `lib/hesap/tekrar_servisi.dart` içindedir.
Neden telefonda tutulduğu [karar 0008](kararlar/0008-zor-kelimeler-telefonda.md) kaydındadır.

| Olay | Sonuç |
|---|---|
| Word Vault'ta kart aşağı kaydırıldı ya da testte yanlış yanıtlandı | Kelime 1. kutuya girer (ya da döner), yanlış sayısı artar, tekrarı yarına kurulur |
| Destedeki ve tekrarı gelmiş kelime yukarı kaydırıldı ya da testte doğru yanıtlandı | Bir üst kutuya çıkar; tekrarı 2, 4, 7 ya da 15 gün sonraya kurulur. 5. kutudaki kelime desteden çıkar |
| Tekrarı gelmemiş kelime bilindi (ör. aynı gün "Yanlışlarımı tekrar sor" turunda) | Değişmez |

- **Nerede sorulur.** Word Vault açılırken, tür ve harf süzgeci yoksa bugün tekrarı gelen kelimeler
  (hangi seviyeden olursa olsun) destenin başına alınır ve kartın üstünde "Tekrar zamanı" yazar.
  Yan menüdeki "Zorlandıklarım" desteyi yalnızca bu kelimelerden kurar (tekrarı gelenler önde;
  seviye, tür ve harf süzgeci uygulanmaz). Kelime testi seçili seviyedeki zor kelimelerden en çok
  beşini soruya katar; Word Match her masaya en çok iki zor kelime koyar.
- **Saklama.** Deste kelimenin küçük harfli İngilizce yazılışını, kutusunu, tekrar gününü ve yanlış
  sayısını tutar ([anahtarlar](#telefonda-saklananlar-sharedpreferences)); en çok 300 kelime durur,
  sınır aşılınca en ileri kutudaki kelime düşer. Her hesabın ve girişsiz kullanımın destesi ayrıdır.
  Kelime listesinden silinen kelime destede kalır ama gösterilmez.
- **Firestore'a yazılmaz.** Eğitmen desteyi görmez; Nova en çok yanlış yapılan beş kelimeyi
  isteğine koyar.

## Öğrenci ilerleme özeti

Uygulama, öğrencinin ne kadar çalıştığını küçük bir özette tutar: yalnızca sayı, puan, tarih ve
seviye. Kelimeler, okunan metin, geri bildirim ve konuşmaların içeriği özete girmez. Model ve
hesaplar `lib/core/ilerleme.dart` içindedir (saf; Firebase'e, telefona ve saate dokunmaz), saklama
ve gönderme `lib/hesap/ilerleme_servisi.dart` içindeki `IlerlemeServisi`'ndedir. Neden böyle
tutulduğu [karar 0007](kararlar/0007-ilerleme-ozeti-users-belgesinde.md) kaydındadır.

### Ne zaman kaydedilir

Öğrenme ekranları tek satırlık, beklenmeyen çağrılarla `IlerlemeServisi.varsayilan`'a haber verir;
servis hiçbir durumda hata fırlatmaz ve ekranı bekletmez.

| Olay | Nerede | Kaydedilen |
|---|---|---|
| Kelime testi bitti | `kelime/test_ekrani.dart`, sonuç penceresi açılırken ("Yanlışlarımı tekrar sor" turu kaydedilmez) | Test sayısı, son testin doğru ve soru sayısı, seviyesi, en iyi sonuç (yüzde); günlük kelime sayacı doğru sayısı kadar artar |
| Word Vault'ta kart yukarı kaydırıldı | `kelime_modulu.dart` | Öğrenilen kelime sayısı; aynı kelime bir telefonda bir kez sayılır (yeniden kaydırılırsa toplam artmaz). Günlük kelime sayacı her yukarı kaydırmada artar |
| Word Match'te masa tamamlandı | `eslestirme_modulu.dart` | Tur sayısı |
| Reading'de okuma puanlandı | `reading_modulu.dart`, puan uygulamada hesaplanınca (ipucu alınamasa da) | Okuma sayısı, son puan, puanların toplamı (ortalama buradan hesaplanır); günlük okuma sayacı |
| Reading'de anlama soruları bitti | `reading_modulu.dart`, son soru yanıtlanınca | Toplam soru ve doğru sayısı; günlük okuma sayacı |
| Voice Studio'da öğrencinin mesajına yanıt alındı | `speaking_modulu.dart` | Mesaj turu sayısı; sohbetin ilk turuysa sohbet sayısı da artar; günlük konuşma sayacı |

Her olay ayrıca son etkinliğin zamanını ve türünü yazar ve o günü aktif günlere ekler. Aktif gün,
telefonun yerel takvim günüdür; liste son 14 günle sınırlıdır, saat ileri alınmışsa oluşan gelecek
günler atılır.

### Günlük hedef ve seri

Günlük sayaçlar (`gunKelime`, `gunOkuma`, `gunKonusma`) son aktif günün sayılarıdır; yeni bir günün
ilk olayında sıfırlanır. Hedef sabittir (`gunlukKelimeHedefi`): günde 10 kelime ve en az bir okuma
ya da bir konuşma turu. Seri (`seri`) kesintisiz çalışılan gün sayısıdır: önceki aktif gün dünse bir
artar, arada gün atlandıysa ya da saat geri alındıysa 1'den başlar. Ekranda gösterilen seri
(`guncelSeri`), son çalışma bugün ya da dünse sürer, bir gün atlandıysa 0'dır. Seri alanı yazılmadan
önce kaydedilmiş özetlerde seri aktif günlerden hesaplanır (en çok 14). Hedef ve seri için ayrı bir
yazma yapılmaz; sayılar aynı `ilerleme` haritasında, aynı seyrek yazmayla gider.

### Telefon ve belge

- **Önce telefon.** Her olay hemen SharedPreferences'a yazılır; giriş gerekmez.
- **Kayıt kimliğe bağlıdır.** Her hesabın telefonda ayrı kaydı vardır, girişsiz kullanımın kaydı
  ayrıdır ([anahtarlar](#telefonda-saklananlar-sharedpreferences)). Hesap değişince öteki hesabın
  sayıları yeni hesaba geçmez; eski hesabın gönderilmemiş özeti telefonda kalır ve o hesap yeniden
  giriş yapınca yazılır.
- **Girişsizken biriken kayıt** yalnızca o telefonda hiç hesap kullanılmamışken giriş yapan ilk
  hesaba devredilir. Telefonda bir kez hesap kullanıldıktan sonra girişsiz biriken kayıt hiçbir
  hesaba geçmez; yalnızca girişsizken görünür.
- **Belgeye yalnızca öğrenci yazar.** Giriş yapmış öğrencinin özeti kendi `users/{uid}` belgesindeki
  `ilerleme` haritasına yazılır ([veri modeli](#firestore)). Yazma `HesapServisi.ilerlemeyiYaz`
  üzerinden, yalnızca bu alanı değiştiren bir `update` ile gider; belge yoksa oluşturulmaz.
- **Eğitmenin özeti belgeye yazılmaz.** Eğitmen belgesini giriş yapan herkes okuyabildiği için
  eğitmen hesabının özeti yalnızca telefonda kalır; belgede öğrencilikten kalma `ilerleme` alanı
  varsa silinir. Rol, oturumun ilk eşitlemesinde belgeden okunur; uygulama açıkken rol değişirse
  ana menü, zaten dinlediği profil akışındaki her olayda `IlerlemeServisi.rolBildir` ile bunu
  bildirir (ayrı dinleyici açılmaz). Eğitmenlikten öğrenciliğe geri alınan hesap, uygulama yeniden
  açılınca yazmaya başlar.

### Yazma zamanlaması

Belgeye tek bir `update` şu anlarda gider; arada biriken olaylar aynı yazmada toplanır:

- ilk değişiklikten 2 dakika sonra (`yazmaBeklemesi`),
- uygulama arka plana geçerken (`paused`, `hidden`),
- bir modülden ana menüye dönülünce (`ana_menu.dart`, `simdiYaz`),
- Profilim'de çıkış onaylandıktan sonra, oturum kapanmadan önce; en çok 2 saniye beklenir, internet
  yoksa çıkış bekletilmez.

Belgedekiyle aynı özet yeniden yazılmaz (karşılaştırma özetin JSON metniyle yapılır). Yazma
reddedilirse sonraki denemede yeniden gönderilir; zaman aşımında yazmanın Firestore'un kendi
kuyruğunda kalıp bağlantı gelince gittiği varsayılır ve aynı özet o oturumda yeniden gönderilmez.

### Birleştirme kuralı

Oturumda hesap başına bir kez belge okunur ve telefondaki kayıtla birleştirilir (`birlestir`);
yeni telefonda özet böyle geri gelir.

- Sayaçlarda ve en iyi test sonucunda **büyük olan** alınır; iki taraf toplanmaz.
- Bir modülün "son" değerleri (son test puanı ve seviyesi, son okuma puanı ve puan toplamı) o
  modülde sayısı büyük olan taraftan, sayılar eşitse son etkinliği yeni olan taraftan gelir.
- Son etkinliğin zamanı ve türü yeni olandan alınır.
- Aktif günler iki tarafın birleşimidir; en yeni güne göre son 14 güne indirilir.
- Günlük sayaçlar ve seri, son aktif günü yeni olan taraftan gelir; son günler aynıysa her birinde
  büyük olan alınır. Seri birleşmede kısalmaz: öteki tarafın serisi yeni tarafın son gününe kadar
  aralıksız sürüyorsa üstüne eklenir (yeni telefonda ilk gün çalışıp sonra eşitlenen öğrencinin
  serisi 1'e düşmez).
- Anlama sorularının toplamı ve doğru sayısı, toplam soru sayısı büyük olan taraftan gelir.

### Nerede gösterilir

- **Ana menü:** `lib/screens/ana_menu/ozet_bolumu.dart`, `IlerlemeOzeti` kartını hiç etkinlik yokken
  çizmeden ağaçta tutar (kart özeti yüklemeyi ve oturumu izlemeyi kendisi yapar; giriş, çıkış ya da
  hesap değişiminde o kimliğin özetini yeniden yükler). Kart oturum durumu bilinmeden ve eğitmen
  hesabında gösterilmez; girişsizken telefondaki kayıtla çalışır. Kartın son satırı günlük hedef
  ve seridir ("Bugün: 6/10 kelime · 1 okuma · 3 günlük seri"); hedef tamamlanınca satır vurgu
  rengine ve kutlama simgesine döner.
- **Eğitmen Paneli:** öğrenci kartındaki "Son çalışma" satırı ve `OgrenciDetayEkrani`
  ([Eğitmen Paneli](#eğitmen-paneli)); özet ekranında günlük hedef satırı ve okuma kartında anlama
  sorularının sonucu da görünür.
- **Nova:** `AiCoachSystem.novaCalismaOzeti` telefondaki özeti (belgeyi okumadan) ve zor kelimeler
  destesini satırlara çevirip sistem metnine koyar; Nova bu veriye dayanan tek bir adım söyler.
  Profil, seviye için zaten yapılan tek okumayla gelir (`girisliProfil`); hedef alanı oradan alınır.

## Mesajlaşma

### Sohbet ekranı

`SohbetEkrani` Firestore'a `lib/hesap/sohbet/sohbet_kaynagi.dart` içindeki `SohbetKaynagi`
üzerinden ulaşır; varsayılan kaynak `MesajServisi`'ni kullanır.

- **Canlı pencere ve eski sayfalar.** Son 100 mesaj canlı dinlenir (`canliMesajSiniri`). Daha
  eskisi "Daha eski mesajlar" düğmesiyle 50'lik sayfalar hâlinde (`eskiMesajSayfasi`) bir kez
  okunur; dinleyici açılmaz. Eski sayfa yalnızca sunucudan okunur: çevrimdışıyken hata verir, ekran
  "Eski mesajlar yüklenemedi." der ve düğme kalır. Canlı pencereden kayan ve sayfayla yüklenen
  mesajlar ekranda kalır (`mesajlariBirlestir`).
- **Okundu.** Gelen mesajlar yalnızca uygulama öndeyken (`resumed`) ve sohbet sayfası en üstteyken
  okundu işaretlenir; arka planda ya da üstte başka sayfa varken gelen mesaj, ekran yeniden öne
  gelince işaretlenir. Bağlantı yokken (sohbet belgesi önbellekten geliyorsa) okundu yazılmaz;
  sunucudan gelen ilk görüntü beklenir, yoksa bayat sayaçla yazılan sıfır henüz görülmemiş
  mesajları da okundu yapardı. Sunucu okundu yazmasını reddederse (sohbet kapanmış) yeniden denenmez;
  geçici hatada aynı sayaç değeri için yeniden denenmez.
- **"Görüldü".** Yeni alan yoktur. Karşı tarafın okunmamış sayacı 0 ise ve kullanıcının son mesajı
  sunucuya ulaşmışsa o mesajın altında "Görüldü" yazar. Yani bilgi "karşı taraf bütün mesajlarımı
  okudu" demektir; mesaj başına okuma zamanı tutulmaz.
- **Bağlantılar.** Mesajdaki `http://` ve `https://` adresleri tıklanır ve dış uygulamada açılır
  (`url_launcher`). Adresin sonundaki noktalama, açılışı olmayan kapanış parantezi ve kesme
  işaretiyle gelen 1–5 küçük harflik Türkçe ek ("...hij'e") adrese katılmaz. `www.` ile başlayan ya
  da şemasız adresler düz yazı kalır; virgülden sonra boşluksuz yazılan kelime adresten ayrılamaz.
- **Gönderilemeyen mesajın** metni yazı kutusuna geri konur; kutu bu arada doluysa eski metin başa
  eklenir, ikisi birlikte 1000 karakteri aşıyorsa kutuya dokunulmaz.
- Mesaja uzun basınca metni panoya kopyalanır; günler arasına "Bugün", "Dün" ya da tarih yazılır.
  Eğitmen tarafında başlığın altında öğrencinin seviyesi görünür (`karsiSeviye`).

### Herkese mesaj

`lib/hesap/toplu_mesaj.dart` ortak bir duyuru belgesi yazmaz: metin, her öğrenciye kendi
sohbetinde ayrı bir mesaj olarak, var olan `MesajServisi.gonder` yazmasıyla gider. Öğrencide
sıradan bir mesaj gibi görünür; bir öğrencinin yanıtını ötekiler görmez.

- Gönderimler koşut yapılır; her biri sunucu onayını en çok 15 saniye bekler
  (`gonderimBeklemeSuresi`). Sonuç dört listedir: gönderilen, sırada (süre doldu, yazma telefonda
  bekliyor), gönderilemeyen, atlanan. Bir öğrencideki hata ötekileri durdurmaz.
- Aynı metin 2 dakika içinde (`topluMesajTekrarSuresi`) aynı öğrenciye yeniden gönderilmez; bu
  yüzden "Gönderilemeyenlere yeniden dene" yalnızca hata alanlara gider. Bu kayıt bellektedir.
- Öğrenci eğitmeni bıraktıysa kurallar yazmayı reddeder ve o öğrenci "gönderilemeyenler"e düşer.

### "Eğitmenime gönder"

`lib/hesap/hocama_gonder.dart` içindeki `HocamaGonderDugmesi`, öğrencinin bir sonucunu seçtiği
eğitmenle olan sohbetine mesaj olarak yollar. Düğme giriş yoksa, eğitmen seçilmemişse ya da hesap
eğitmen hesabıysa hiç çizilmez; dokununca gidecek metni gösterip onay ister.

| Ekran | Yeri | Giden mesaj |
|---|---|---|
| Kelime testi (`kelime/test_ekrani.dart`) | Sonuç penceresi | Doğru sayısı, soru sayısı, yüzde, seviye |
| Reading (`reading_modulu.dart`) | Başarıyla puanlanan kartın altı | Puan, okunan bölüm ("Tam metin" ya da "N. cümle"), seviye |
| Voice Studio (`speaking/sohbet_gorunumu.dart`) | Sohbet başlığının altı, en az bir turdan sonra | Konu adı, tur sayısı, seviye |

- Mesaj metinlerini saf işlevler üretir (`kelimeTestiMesaji`, `okumaPuaniMesaji`,
  `voiceStudioMesaji`). Okunan metin, öğrencinin söyledikleri, geri bildirim ve konuşmanın içeriği
  gönderilmez.
- Aynı sonuç (sonuç kimliği) aynı oturumda ikinci kez gönderilmez; bu bellek uygulama kapanınca
  sıfırlanır. Voice Studio'da kimlik sohbetin ilk dört geçmiş girişinden türetilir ve tur sayısını
  taşır: sohbet sürüp tur sayısı artınca yeni özet gönderilebilir.
- Reading ve Voice Studio eğitmeni ekran başına bir kez, ilk puan ya da ilk tur geldiğinde (en az
  bir turu olan kayıtlı sohbet açılınca da) arar: öğrencinin kendi belgesinin tek okuması, en çok
  8 saniye. Okuma hata verirse sonraki puanda ya da turda yeniden dener. Kelime testi her sonuç
  penceresinde bir kez arar.
- Öğrencinin eğitmeni bu arada değiştiyse kurallar yazmayı reddeder; mesaj eski eğitmene gitmez.
- Kelime testinin sonuç penceresi kendi bildirim alanıyla sarılıdır; gönderim bildirimi pencerenin
  arkasında kalmaz.

### Eğitmeni bırakma ve değiştirme

Öğrencinin belgesindeki `egitmenId` değişince kurallardaki `aktif` koşulu eski sohbete iki tarafın
da yazmasını reddeder; eski mesajlar okunabilir kalır ve aynı eğitmen yeniden seçilirse sohbet
(kimliği aynı olduğu için) kaldığı yerden açılır. Eski eğitmen öğrencinin belgesini, dolayısıyla
ilerleme özetini artık okuyamaz. Bırakma ve başka eğitmen seçme bunu söyleyen bir onay ister
(`giris_ekrani.dart`, `egitmenDegisimOnayiIste`); ilk kez eğitmen seçerken onay sorulmaz.

## Eğitmen Paneli

`EgitmenPaneliEkrani` üstte "Öğrencilerim" bölümünü (`OgrenciListesiBolumu`), altında speaking
randevularını (`RandevuBolumu`) gösterir. İkisi ayrı kümelerdir: "Öğrencilerim" eğitmeni uygulamadan
seçmiş hesaplardır; randevulardaki öğrenciler eğitmenin elle eklediği, yalnızca telefonda duran
kayıtlardır ([karar 0003](kararlar/0003-randevular-telefonda.md)).

- **Veri.** Bölüm iki canlı sorgu dinler ve ekrandan çıkınca bırakır: eğitmeni seçmiş öğrenciler
  (`HesapServisi.ogrencilerimiIzle`) ve eğitmenin sohbetleri
  (`MesajServisi.egitmenSohbetleriniIzle`). Sohbetler yalnızca en az bir öğrenci varken dinlenir.
  İlerleme özeti öğrenci belgesinin içinde geldiği için kart başına ek okuma yapılmaz.
- **Sıralama** istemcide yapılır (`ogrenciSatiriKarsilastir`): önce okunmamış mesajı olan, sonra
  son mesajı ya da son çalışması (hangisi yeniyse) yeni olan, sonra Türk alfabesine göre ad, en son
  hesap kimliği. `turkceKarsilastir` ç, ğ, ı, ö, ş, ü harflerini alfabedeki yerine koyar; "I" ile
  "ı", "İ" ile "i" aynı harftir; boş ad sona gider.
- **Kart:** ad, seviye, son mesajın tek satırlık özeti (eğitmenin kendi mesajı "Sen: " ile başlar),
  son mesajın zamanı, okunmamış rozeti ve "Son çalışma" satırı. Karta dokununca
  `OgrenciDetayEkrani`, karttaki mesaj düğmesine dokununca sohbet açılır.
- **Öğrenci detayı** öğrencinin belgesini canlı dinler: son etkinlik, 14 günlük şerit ve beş modülün
  sayıları. Öğrenci eğitmeni bırakırsa dinleme reddedilir; ekran listeden gelen son bilinen özeti
  bir notla gösterir.
- **"Herkese mesaj"** düğmesi bölüm başlığındadır; liste gelmediyse ya da boşsa dokunulamaz
  ([herkese mesaj](#herkese-mesaj)).

## Ana menü: ilk adımlar kartı

`lib/screens/ana_menu/ilk_adimlar.dart` içindeki `IlkAdimlarKarti`, karşılamanın altında duruma göre
tek bir adım gösterir; gösterilecek adım yoksa yer kaplamaz. Hangi adımın gösterileceğini saf
`ilkAdim` işlevi hesaplar.

| Durum | Kart | Düğme nereye götürür |
|---|---|---|
| Giriş yok | "Giriş yap" | "My Tutor" ekranı (giriş yokken giriş ekranını gösterir) |
| Giriş var, profil henüz gelmedi | Kart yok | |
| Öğrenci, eğitmeni yok | "Eğitmenini seç" | Eğitmen listesi; sistemde tek eğitmen varsa doğrudan onun profili |
| Öğrenci, eğitmeni var | Kart yok | |
| Eğitmen hesabı | "Eğitmen hesabın hazır" | Profilim |

- Kart oturum durumu öğrenilmeden çizilmez (açılışta "Giriş yap" kartı bir an görünüp kaybolmasın).
- Kapatılan adım telefona yazılır ve geri gelmez. Giriş kartı telefona, öteki iki kart hesaba
  bağlıdır: aynı telefonda başka bir hesap kendi kartını görür.
- Kart Firestore'a yalnızca bir durumda gider: "Eğitmenini seç" görünürken eğitmen listesi hesap
  başına bir kez okunur (`ilkDeger`: ilk değerde ya da 10 saniyede abonelik kapanır). Okunamazsa
  kart genel metniyle kalır.
- Eğitmen kartı öğrenci sayısına bakmaz; eğitmen kapatana kadar görünür.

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
| `ilerleme` | harita | Öğrencinin ilerleme özeti (aşağıda); eğitmen belgesinde tutulmaz |
| `olusturma` | zaman | |

`ilerleme` haritasının alanları (`lib/core/ilerleme.dart`, `haritaya`). Haritayı öğrencinin kendi
telefonu yazar; öğrencinin kendisi ve `egitmenId` alanındaki eğitmen okur. Kurallarda bu alan için
ayrı bir koşul yoktur; belgenin okuma ve güncelleme kuralı geçerlidir.

| Alan | Tür | Not |
|---|---|---|
| `testSayisi` | sayı | Biten kelime testi |
| `testSonPuan`, `testSonToplam` | sayı | Son testin doğru ve soru sayısı |
| `testEnIyi` | sayı | En iyi test sonucu, yüzde |
| `testSeviye` | metin | Son testin seviyesi |
| `kelimeSayisi` | sayı | Word Vault'ta öğrenildi diye işaretlenen kelime; kelimelerin kendisi yazılmaz |
| `eslestirmeSayisi` | sayı | Word Match'te tamamlanan tur |
| `okumaSayisi`, `okumaSonPuan`, `okumaPuanToplami` | sayı | Puanlanan okuma, son puan (0–100), puanların toplamı |
| `anlamaDogru`, `anlamaToplam` | sayı | Reading'de yanıtlanan anlama sorularının doğru sayısı ve toplamı |
| `konusmaSohbet`, `konusmaMesaj` | sayı | Voice Studio'da başlatılan sohbet ve yanıt alınan tur |
| `sonZaman`, `sonTur` | sayı (Unix milisaniye), metin | Son etkinliğin zamanı ve türü (`test`, `kelime`, `eslestirme`, `okuma`, `konusma`) |
| `gunler` | metin listesi | Son 14 günün aktif günleri, `YYYY-AA-GG`, öğrencinin yerel gününe göre |
| `gunKelime`, `gunOkuma`, `gunKonusma` | sayı | Son aktif günün (`gunler`'in son ögesi) kelime, okuma ve konuşma turu sayıları |
| `seri` | sayı | Son aktif günde biten kesintisiz gün serisi |

`anlamaDogru`, `anlamaToplam`, `gunKelime`, `gunOkuma`, `gunKonusma` ve `seri` alanları teslim
planının 4. aşamasında eklendi; eski sürümün yazdığı haritada yoktur ve okunurken 0 sayılır.

**`sohbetler/{ogrenciId}_{egitmenId}`** – her öğrenci–eğitmen çifti için bir belge.

| Alan | Not |
|---|---|
| `ogrenciId`, `egitmenId` | Belge kimliğiyle aynı olmak zorunda |
| `sonMesaj`, `sonGonderen`, `sonZaman` | Eğitmen Paneli'ndeki öğrenci kartı ve sıralama için |
| `okunmamisOgrenci`, `okunmamisEgitmen` | Okunmamış sayaçları; karşı tarafın sayacı 0 ise sohbette "Görüldü" yazar |

**`sohbetler/{id}/mesajlar/{mesajId}`** – `gonderen`, `metin` (1–1000 karakter), `zaman`. Mesaj
değiştirilemez ve silinemez (herkese mesajla gidenler dahil). Öğrenci eğitmeni bırakırsa ya da
değiştirirse sohbete yazılamaz ([eğitmeni bırakma ve değiştirme](#eğitmeni-bırakma-ve-değiştirme)).

### Telefonda saklananlar (SharedPreferences)

| Anahtar | İçerik |
|---|---|
| `favori_sahneler` | Beğenilen reels ve verilen adlar |
| `konusmaKayitlari` | Kayıtlı Voice Studio sohbetleri |
| `egitmen_ogrencileri_<uid>` | Eğitmenin öğrencileri ve randevuları |
| `ilerleme_ozet_<uid>`, `ilerleme_ozet_misafir` | Hesabın ve girişsiz kullanımın ilerleme özeti (belgedekiyle aynı harita, JSON) |
| `ilerleme_kelimeler_<uid>`, `ilerleme_kelimeler_misafir` | Word Vault'ta sayılmış kelimeler (küçük harfle); aynı kelime ikinci kez sayılmasın diye. Belgeye gitmez |
| `zor_kelimeler_<uid>`, `zor_kelimeler_misafir` | "Zorlandıklarım" destesi: kelime başına kutu, tekrar günü ve yanlış sayısı (JSON). Belgeye gitmez |
| `ilerleme_hesap_kullanildi` | Bu telefonda bir hesap kullanıldı mı; girişsiz kaydın ilk hesaba devri için |
| `kapatilan_ilk_adimlar` | Kapatılan ilk adım kartları: `girisYap`, `egitmenSec:<uid>`, `egitmenBilgisi:<uid>` |
| `userLevel` | Seviye |
| `app_theme_index` | Seçili tema |
| `tts_perde`, `tts_hiz` | Sesli okuma ayarları |
| `nova_dili` | Nova'nın yanıt dili: `tr` (varsayılan) ya da `en` |
| `aiVoice`, `aiMode`, `speakingAutoSend` | Voice Studio tercihleri |
| `kapatilan_duyuru` | Kapatılan son duyurunun metni |
| `son_hata_ozeti`, `son_hata_zamani` | Yakalanan son hatanın özeti ve zamanı (Destek bilgisi'nde görünür) |

`egitmen_ogrencileri_<uid>`, `ilerleme_ozet_<uid>`, `ilerleme_kelimeler_<uid>`, `zor_kelimeler_<uid>`
ve `kapatilan_ilk_adimlar` içindeki hesaplı kayıtlar dışındaki anahtarlar hesaba bağlı değildir;
hiçbiri çıkış yapınca silinmez. Veriler uygulama silinince ya da telefon değişince kaybolur;
yalnızca giriş yapmış öğrencinin ilerleme özeti belgeden geri gelir.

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
- **İlerleme özeti kesin bir kayıt değildir.** Öğrenilen kelimelerin listesi yalnızca telefonda
  durur: yeni telefonda sayı geri gelir ama daha önce sayılmış bir kelime yeniden kaydırılırsa bir
  kez daha sayılır. Aynı hesap iki telefonda aynı anda kullanılırsa son yazan kazanır; öteki
  telefon ancak sonraki açılışında birleştirir. Aktif günler öğrencinin telefonunun yerel gününe
  göredir; eğitmenin gördüğü şerit saat farkında ya da yanlış telefon saatinde bir gün kayabilir.
  Özet eğitmene anında ulaşmaz ([yazma zamanlaması](#yazma-zamanlaması)).
- **Zor kelimeler destesi yalnızca telefondadır.** Telefon değişince ya da uygulama kaldırılınca
  sıfırlanır; girişsizken biriken deste hesaba devredilmez. Eğitmen desteyi görmez.
- **Reading puanı telaffuzu ölçmez.** Telefonun konuşma tanıması kelimeyi yanlış duyarsa doğru
  okunan kelime "tanınmadı" görünür; yanlış okunan kelimeyi doğru tahmin ederse puan düşmez.
- **Günlük hedef sabittir** (10 kelime ve bir okuma ya da konuşma); öğrenci ya da eğitmen
  değiştiremez. Seri telefonun yerel gününe göredir; saat değiştirilerek korunabilir ya da
  bozulabilir.
- **"Görüldü" bir sayaca dayanır,** mesaj başına okuma kaydına değil; karşı taraf okundu
  düzeltmesinden önceki bir sürümü kullanıyorsa erken görünebilir.
- **Çift gönderim korumaları bellektedir.** Herkese mesajdaki 2 dakikalık koruma ve "Eğitmenime
  gönder"deki "gönderildi" bilgisi uygulama kapatılıp açılınca sıfırlanır. Süre dolup "sırada"
  kalan bir mesaj sonradan reddedilirse gönderene bildirilmez.
- **Eğitmen Paneli'nde iki ayrı öğrenci kümesi vardır:** uygulamadan eğitmeni seçmiş hesaplar ve
  randevu için elle eklenen, yalnızca telefonda duran kayıtlar; birbirine bağlı değildir.
- **Eğitmen öğrenciyi listesinden çıkaramaz;** bağı yalnızca öğrenci koparır.

Bunların ne zaman ele alınacağı [yol haritasında](yol-haritasi.md) yazılıdır.
