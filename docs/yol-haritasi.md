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
- Eğitmen–öğrenci işlerinin ([aşağıdaki tablo](#teslim-öncesi-eğitmenöğrenci-işleri), 3.1–3.6) bir
  eğitmen ve bir öğrenci hesabıyla, iki telefonda denenmesi: test planında **[İKİ HESAP]** ile
  işaretli maddeler ([0.3](test-plani.md#0-hazırlık)) ile 12. ve 13. bölüm. Hiçbiri telefonda
  ve gerçek Firebase'de denenmedi; ilerleme özetinin belgeye yazılması, "Görüldü", herkese mesaj
  ve eğitmen değişince sohbetin kapanması yalnızca sahte servislerle ve `firestore.rules` metni
  okunarak doğrulandı.
- Öğretim değeri işlerinin ([aşağıdaki tablo](#teslim-öncesi-öğretim-değeri-işleri), 4.1–4.4)
  telefonda denenmesi; hiçbiri telefonda ve gerçek yapay zekâyla denenmedi. Önce şunlar: Reading'de
  her seviyede metin ve soruların gelmesi, yanıtın yarıda kesilmemesi ve soruların kalitesi
  (1.16, 1.20, 1.21), okuma doğruluğunun gerçek konuşma tanımayla makul çıkması (1.22–1.25), Voice
  Studio seans özeti ve serbest konu (3.41–3.46), zor kelimelerin ertesi gün öne gelmesi (6.18,
  6.19), günlük hedef ve seri (12.19, 12.20), Nova'nın sayılara dayanması (2.6–2.8).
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
- Konsoldaki Firestore kurallarının depodaki `firestore.rules` ile karşılaştırılması. İlerleme
  özetini yalnızca seçili eğitmenin görmesi, eğitmen değişince sohbetin kapanması ve "Eğitmenime
  gönder"in eski eğitmene gitmemesi yayındaki kuralların depodakiyle aynı olmasına dayanır.
- Teslimden önce eğitmen yapılmış hesap daha önce öğrenci olarak çalıştıysa belgesindeki `ilerleme`
  alanının silindiğine konsoldan bakılması ([kurulum](kurulum.md#birini-eğitmen-yapmak)).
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

### Teslim öncesi eğitmen–öğrenci işleri

Teslim hazırlığının üçüncü adımı, eğitmenin günlük işini kolaylaştıran dokuz iştir. Firestore
kuralı değişikliği istemeyen altısı yapıldı ve "Yayımlanmamış" başlığındadır
([değişiklik günlüğü](../CHANGELOG.md)); kalan üçü, sahibin Firebase konsolundan yeni kural
yayınlamasını bekliyor (kurallar bu ortamdan yayınlanamıyor).

| No | İş | Durum |
|---|---|---|
| 3.1 | İlerleme kaydı: öğrencinin özeti, eğitmenin öğrenci özetini görmesi ([mimari](mimari.md#öğrenci-ilerleme-özeti)) | Yapıldı; telefonda denenmedi |
| 3.2 | Eğitmen Paneli'nde tek öğrenci listesi ([mimari](mimari.md#eğitmen-paneli)) | Yapıldı; telefonda denenmedi |
| 3.3 | Sohbet: bağlantılar, kopyalama, gün başlıkları, eski mesajlar, "Görüldü", okundu düzeltmesi ([mimari](mimari.md#sohbet-ekranı)) | Yapıldı; telefonda denenmedi |
| 3.4 | Herkese mesaj ([mimari](mimari.md#herkese-mesaj)) | Yapıldı; telefonda denenmedi |
| 3.5 | "Eğitmenime gönder" ([mimari](mimari.md#eğitmenime-gönder)) | Yapıldı; telefonda denenmedi |
| 3.6 | Ana menüde ilerleme özeti ve ilk adımlar kartı, eğitmeni bırakma ve değiştirme onayı ([mimari](mimari.md#ana-menü-ilk-adımlar-kartı)) | Yapıldı; telefonda denenmedi |
| 3.7 | Speaking randevularının Firestore'a taşınması; öğrencinin randevusunu görmesi | Bekliyor: kural yayını gerekir |
| 3.8 | Ödevler | Bekliyor: kural yayını gerekir |
| 3.9 | Eğitmenin öğrenciyi listesinden çıkarabilmesi | Bekliyor: kural yayını gerekir |

3.7–3.9 için sıra: kural değişikliği `firestore.rules` içinde yazılır, sahibi konsoldan yayınlar
([kurulum](kurulum.md#firebase)), sonra uygulama tarafı yapılır. 3.8, yukarıdaki tablonun 3.
aşamasının (haftalık ödevler ve görevler) ilk adımıdır. Neden şimdilik yalnızca `users` belgesinin
kullanıldığı [karar 0007](kararlar/0007-ilerleme-ozeti-users-belgesinde.md) kaydındadır.

### Teslim öncesi öğretim değeri işleri

Teslim hazırlığının dördüncü adımı, uygulamanın öğretme değerini artıran işlerdir. Dördü yapıldı ve
"Yayımlanmamış" başlığındadır ([değişiklik günlüğü](../CHANGELOG.md)); hiçbiri Firestore kuralı
değişikliği istemez.

| No | İş | Durum |
|---|---|---|
| 4.1 | Yanlışların tekrarı: "Zorlandıklarım" destesi, aralıklı tekrar, testte yanlış listesi ve tekrar turu ([mimari](mimari.md#zor-kelimeler-ve-aralıklı-tekrar)) | Yapıldı; telefonda denenmedi |
| 4.2 | Voice Studio: seans özeti, başlangıç konuları, serbest konu ([mimari](mimari.md#voice-studio-konular-ve-seans-özeti)) | Yapıldı; telefonda denenmedi |
| 4.3 | Reading: anlama soruları, seviyeye göre uzunluk, "Reading accuracy", A1–A2'ye Türkçe ipucu ([mimari](mimari.md#reading-lounge-metin-sorular-ve-okuma-doğruluğu)) | Yapıldı; telefonda denenmedi |
| 4.4 | Günlük hedef ve seri; Nova'nın ilerleme kaydına dayanması ([mimari](mimari.md#günlük-hedef-ve-seri)) | Yapıldı; telefonda denenmedi |
| 4.5 | Kelime tablosunun içeriği ve video başlıkları | Kapsam dışı: tablo sahibin Google hesabındadır, içerik onun kararıdır |

Bu aşamada bilerek yapılmayanlar (sıradaki adaylar):

- Kelime testinde yeni soru tipleri (Türkçeden İngilizceye, örnek cümlede boşluk doldurma); tek soru
  tipi duruyor.
- Word Vault'ta günlük yeni kelime seti (10–15 kelime); deste seviyenin bütün kelimeleriyle açılır.
- Reading'de metnin altında Türkçeli "Key words" listesi ve öğrencinin konu seçebilmesi.
- Zor kelimeler destesinin hesaba yedeklenmesi ve eğitmene görünmesi (kelime listesi içerik olduğu
  için `ilerleme` haritasına yazılmaz; [karar 0008](kararlar/0008-zor-kelimeler-telefonda.md)).
- Günlük hedefin öğrenci ya da eğitmen tarafından ayarlanması; hedef sabittir.
- Ödevler (3.8); kural yayını bekliyor.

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

- Ekran (widget) testlerinin kapsamı [mimarideki](mimari.md#kod-düzeni) `test/` satırındadır.
  "My Tutor" akışının eğitmen listesi ve seçili eğitmen ekranları ile Cinematic Mode'un video
  oynatımı testsiz. Hesap ekranlarının testleri sahte servis ve akışlarla çalışır; gerçek
  Firestore'a giden yol (`HesapServisi`, `MesajServisi`) ve ana menünün gerçek oturum ve profil
  yolu testsiz.
- Reading'in anlama sorularının ve seans özetinin kalitesi yalnızca istem metniyle sağlanıyor;
  gerçek modelle denenmedi. Model soruyu metne bağlamazsa ya da iki doğru şık yazarsa uygulama bunu
  ayırt edemez (yalnızca biçimi denetler).
- Reading'de okuma doğruluğu kelime eşleşmesine dayanır: konuşma tanıma sayıyı rakamla yazarsa ya
  da özel adı tanımazsa doğru okunan kelime "tanınmadı" görünür (test planı 1.25). Yakın yazılışları
  (ör. "colour"/"color") eşleştiren bir hoşgörü yok.
- Reading'in uzun seviyelerinde (C1–C2) cümle kartlarının sayısı 15'i bulabilir; tam metin ve soru
  kartı bitince öğrenci uzun bir liste kaydırır. Metin isteği seviyeye göre 900–2000 token sınırıyla
  gider; sınırın her seviyede yettiği telefonda denenmedi (test planı 1.16).
- Zor kelimeler destesi 300 kelimeyle sınırlı ve yalnızca telefonda; girişsizken biriken deste
  hesaba devredilmiyor. Word Vault'ta tekrarı gelen kelimeler yalnızca tür ve harf süzgeci yokken
  öne alınıyor. Destedeki kelime tablodan silinirse kayıt destede kalıyor ve "Zorlandıklarım"
  sayısında görünmeye devam ediyor.
- Kelime testinde "Yanlışlarımı tekrar sor" turu en çok 10 kelime sorar (bir testte en çok 10
  yanlış olabildiği için yeter); yanlış şıklar için aynı seviye ve türde yeterli kelime yoksa şıklar
  başka seviyelerden tamamlanır.
- Voice Studio serbest konusu yalnızca biçim olarak temizleniyor (uzunluk, tırnak, satır sonu);
  içerik denetimi sistem metnindeki güvenlik kuralına bırakıldı (test planı 3.42). Serbest konuyla
  açılan sohbetlerin konuları kayıtlı sohbetler listesinde ve "Eğitmenime gönder" mesajında görünür.
- Seans özeti saklanmıyor: sayfa kapatılıp sohbet ilerlerse eski özet yeniden görülemez. Özet
  isteği, sohbetin yalnızca son 20 mesajını kapsar.
- Günlük hedef tamamlanınca yalnızca karttaki satır değişiyor; ayrı bir bildirim ya da kutlama
  penceresi yok. Hedefin tamamlandığı günlerin sayısı tutulmuyor.
- Nova her dokunuşta yeni bir istek atıyor; aynı gün içinde aynı veriye dayanan tavsiye
  önbelleğe alınmıyor.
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
- İlerleme özetinin bilinen sınırları [mimaridedir](mimari.md#bilinen-sınırlar). Ayrıca: internet
  yokken gönderilen özet yazmasının Firestore'un kendi kuyruğunda kalıp bağlantı gelince gittiği
  varsayıldı ve aynı özet o oturumda yeniden gönderilmiyor; uygulama arka plana geçerken başlatılan
  yazmanın Android süreci askıya alınmadan tamamlandığı denenmedi (tamamlanmazsa özet telefonda
  durur, sonraki açılışta yazılır). Günlük yazma sayısı ölçülmedi; Firebase konsolundaki Usage
  sekmesinden izlenmeli.
- Eğitmen yapılan hesabın belgesindeki `ilerleme` alanını silme isteği reddedilir ya da zaman
  aşımına uğrarsa aynı oturumda yeniden denenmiyor; alan uygulama yeniden açılınca silinir.
- Word Vault'ta öğrenilen kelimelerin listesi belgeye yedeklenmiyor ve kelimeler desteden
  düşmüyor; ekrandaki "Learned" sayacı oturumluktur, kalıcı sayı yalnızca ilerleme özetindedir.
- Profil yüklenemediğinde çıkan ikinci "Çıkış yap" düğmesi, çıkıştan önce bekleyen ilerleme
  özetini göndermiyor; özet telefonda durur ve aynı hesap yeniden giriş yapınca yazılır.
- "Görüldü" mesaj başına değil, karşı tarafın okunmamış sayacına göre yazılıyor; mesaj başına
  okuma zamanı için sohbet belgesine yeni alan ve kural değişikliği gerekir.
- Herkese mesajdaki ve "Eğitmenime gönder"deki çift gönderim korumaları yalnızca bellekte;
  uygulama kapatılıp açılınca sıfırlanır. Kayıtlı bir Voice Studio sohbetinin özeti bu yüzden
  uygulama yeniden açıldıktan sonra ikinci kez gönderilebilir.
- "Daha eski mesajlar" sayfasının gerçek Firestore'da doğru sayfayı getirdiği ve çevrimdışıyken
  hata verdiği denenmedi (test planı 7.16); zayıf bağlantıda okumanın kendi zaman aşımı yok, düğme
  yükleniyor göstergesinde kalabilir. Herkese mesajın kalabalık bir sınıfta (30 öğrenci) ne kadar
  sürdüğü ölçülmedi.
- Sohbette `www.` ile başlayan ya da şemasız adresler tıklanmıyor; büyük harfle başlayan ya da beş
  harften uzun kesmeli ek adresten ayrılmıyor.
- Eğitmen Paneli: eğitmen mesaj gönderdiği anda, sunucu onayı gelene kadar kartta "Son mesaj"
  satırı görünmez ve sıralamada mesajın zamanı sayılmaz. Öğrenci özetindeki "Mesaj yaz" düğmesi
  okunmamış sayısını göstermez. Eğitmeni bırakmış öğrencinin eski sohbeti panelde görünmez. Liste
  tembel çizilmiyor; çok öğrencili (50 ve üstü) eğitmende denenmedi.
- Eğitmen Paneli'ndeki iki öğrenci kümesi (uygulamadan seçenler ve randevu için elle eklenenler)
  birbirine bağlı değil; randevular Firestore'a taşınınca (3.7) birleştirilmeli.
- Öğrencinin gördüğü eğitmen listesi adları Türk alfabesine göre sıralamıyor (`HesapServisi`
  içindeki sıralama); Eğitmen Paneli kendi sıralamasını kullanır.
- Ana menüdeki "Eğitmen hesabın hazır" kartı öğrenci sayısına bakmıyor; öğrencisi olan eğitmene
  de kapatana kadar görünür. "Eğitmenini seç" kartı eğitmen listesini çevrimdışıyken boş okursa o
  oturumda yeniden okumaz ve genel metniyle kalır.
- "Eğitmenime gönder" düğmesi, profil 8 saniyede okunamazsa (bağlantı yok) o sonuçta çıkmaz;
  Reading'de sonraki puanda yeniden aranır.
  Reading'de okunan metnin başlığı yok; mesaja bölüm adı ("Tam metin", "N. cümle") yazılır. Açılış
  cümlesi, ilk mesajı ve ilk yanıtı harfi harfine aynı olan iki Voice Studio sohbeti aynı sonuç
  sayılır.
- Yeni ekranların görünümü (beş tema, küçük ekran, büyük yazı boyutu, ekran okuyucu) yalnızca
  widget testinde ve renk karşıtlığı hesabıyla denetlendi; telefonda bakılmadı (test planı 8.13,
  9.16, 12.5). Kelime testi sonuç penceresindeki gönderim bildiriminin pencerenin üstünde okunur
  göründüğü de telefonda görülmedi (6.13).
