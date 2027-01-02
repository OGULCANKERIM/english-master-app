# Değişiklik günlüğü

Bu dosya uygulamanın kullanıcıya görünen değişikliklerini ve projenin kayda değer öteki
değişikliklerini sürüm sürüm tutar. Biçim
[Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) düzenini, sürüm numaraları
[Anlamsal Sürümleme](https://semver.org/lang/tr/) kuralını izler.

Yeni bir değişiklik önce "Yayımlanmamış" başlığına yazılır; sürüm çıkarken o başlık sürüm
numarasına ve tarihe çevrilir ([sürüm süreci](docs/surum-sureci.md)).

## Yayımlanmamış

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
- Kelime ve video listesi telefonda saklanır: internet ya da içerik köprüsü yokken Word Vault, Word
  Match ve Cinematic Mode son indirilen listeyle açılır ve bunu kısa bir notla söyler. Liste hiç
  indirilemediyse üç ekranda da Türkçe açıklama ve "Tekrar dene" düğmesi çıkar.
- Uzaktan yönetim: uygulama sahibi Firebase Remote Config'ten yapay zekâyı geçici olarak
  kapatabilir (`ai_acik`), modeli değiştirebilir (`claude_model`), ana menüde duyuru gösterebilir
  (`duyuru`) ve kelime ile video listesinin adresini değiştirebilir (`icerik_adresi`); yeni APK
  gerekmez ([rehber](docs/kurulum.md#uzaktan-yönetim-remote-config)).
- `icerik_adresi` yanlış yazılırsa kelime ve video listesi kesilmez: uygulama koddaki varsayılan
  adresi dener. Düzeltilen ya da boşaltılan adres uygulama yeniden başlatılmadan uygulanır.
- Ana menüde başlığın altında kapatılabilir duyuru şeridi. Şeritte en çok iki satır görünür; metne
  dokununca duyurunun tamamı küçük bir pencerede açılır. Kapatılan duyuru yeniden gösterilmez;
  metin değişince yeniden çıkar.
- Yapay zekâ uzaktan kapatıldığında Reading, Voice Studio ve Nova "Yapay zekâ şu an geçici olarak
  kapalı. Daha sonra tekrar dene." der; Nova İngilizce seçiliyken karşılığını yazar.
- Ayarlar'da "Destek bilgisi" bölümü: sürüm, derleme türü, hesap durumu (e-posta maskeli), yapay
  zekâ anahtarının derlemede olup olmadığı, Firebase durumu, telefon dili, platform, yakalanan
  son hata, son yapay zekâ hatası (zaman ve kısa teknik ayrıntı) ve telefonun gördüğü uzak
  ayarların özeti (yapay zekâ açık ya da kapalı, model, içerik adresi varsayılan ya da özel, duyuru
  var ya da yok). Anahtar, açık e-posta, duyuru metni ve sohbet içeriği yazılmaz. "Kopyala" düğmesi
  bunu düz metin olarak panoya koyar; giriş yapmadan da çalışır.
- Bir ekran çökerse gri ekran yerine "Bu bölüm açılamadı" mesajı ve ne yapılacağı gösterilir;
  yakalanan son hata telefona kaydedilir ve Destek bilgisi'nde görünür.
- Uygulama çalışmayı kaydeder: biten kelime testleri ve puanları, Word Vault'ta yukarı kaydırılan
  ("öğrendim") kelime sayısı, Word Match turları, Reading puanları ve Voice Studio'da yanıt alınan
  sohbet turları. Kayıt telefonda tutulur ve giriş yapmadan da çalışır; yalnızca sayı, puan, tarih
  ve seviye saklanır, kelimeler, okunan metin ve konuşmaların içeriği saklanmaz.
- Ana menüde ilerleme özeti kartı: son 14 günde çalışılan günlerin şeridi ve kısa döküm ("42 kelime
  · Test 8/10"). Hiç etkinlik yokken yer kaplamaz; eğitmen hesabında gösterilmez.
- Giriş yapmış öğrencinin ilerleme özeti hesabına da yazılır; yalnızca kendisi ve seçtiği eğitmen
  görür. Telefon değişince aynı hesapla giriş yapınca özet geri gelir. Özet, çalışma sürerken en
  geç iki dakikada, ayrıca modülden ana menüye dönünce, uygulama arka plana geçince ve çıkış
  yapmadan önce gönderilir; internet yoksa çıkış bekletilmez.
- Eğitmen, panelde bir öğrencinin kartına dokununca ilerleme özetini görür: son etkinlik, son 14
  günün şeridi ve beş modülün sayıları ile puanları; altındaki "Mesaj yaz" sohbeti açar.
- Eğitmen Paneli'nde "Herkese mesaj": eğitmen tek yazıyla bütün öğrencilerine mesaj gönderir. Her
  öğrenci mesajı kendi sohbetinde görür, başkasının yanıtını görmez; gönderimden önce kaç öğrenciye
  gideceği onaylatılır, sonunda kime ulaştığı yazılır. Gönderilen mesaj geri alınamaz.
- "Eğitmenime gönder": eğitmen seçmiş öğrenci kelime testi sonucunu (sonuç penceresinden), Reading
  puanını (puanlanan karttan) ve Voice Studio sohbetinin özetini (en az bir tur konuştuktan sonra,
  sohbet başlığının altından) onaylayarak eğitmenine mesaj olarak gönderir. Yalnızca sayı, puan,
  seviye, okunan bölüm ve konu adı gider; okunan metin, söylenenler ve konuşmanın içeriği gitmez.
  Aynı sonuç ikinci kez gönderilemez; düğme girişsizken, eğitmen seçilmemişken ve eğitmen
  hesabında görünmez.
- Sohbette mesajdaki `http://` ve `https://` bağlantılarına dokununca adres ilgili uygulamada ya da
  tarayıcıda açılır (adrese kesme işaretiyle eklenen Türkçe ek adrese katılmaz); mesaja uzun basınca
  metni kopyalanır; günler arasına "Bugün", "Dün" ya da tarih yazılır; "Daha eski mesajlar" son 100
  mesajdan eskisini yükler; kendi son mesajının altında, karşı taraf okuduysa "Görüldü" yazar.
  Eğitmen sohbet başlığının altında öğrencinin seviyesini görür.
- Ana menüde yeni kullanıcıya sıradaki adımı gösteren kapatılabilir kart: giriş yapılmamışsa
  giriş önerir (giriş zorunlu değildir), eğitmeni olmayan öğrenciyi eğitmen seçmeye götürür
  (sistemde tek eğitmen varsa onu adıyla önerir), eğitmen hesabında öğrencilerin onu nasıl
  seçeceğini anlatır. Kapatılan kart geri gelmez.

- Word Vault'ta "Zorlandıklarım": aşağı kaydırılan ve kelime testinde yanlış yanıtlanan kelimeler
  telefonda tutulan bir desteye girer ve aralıklı olarak yeniden sorulur (1, 2, 4, 7 ve 15 gün
  sonra; beş kez üst üste bilinen kelime desteden çıkar, bilinemeyen başa döner). Tekrarı gelen
  kelimeler Word Vault'ta destenin başında "Tekrar zamanı" notuyla gelir; yan menüdeki
  "Zorlandıklarım" yalnızca bu kelimeleri gösterir. Deste hesaba yazılmaz; telefon değişince
  sıfırlanır.
- Kelime testinin sonucunda yanlış yanıtlanan kelimeler doğrusuyla listelenir ve "Yanlışlarımı
  tekrar sor" yalnızca o kelimeleri yeniden sorar (bu tur test sayısına ve son puana yazılmaz).
  Zorlanılan kelimeler teste ve Word Match masasına öncelikle girer.
- Reading'de her metnin altında üç çoktan seçmeli anlama sorusu çıkar; şıkka dokununca doğru ve
  yanlış işaretlenir, hepsi yanıtlanınca sonuç yazılır.
- Voice Studio'da "Seans özeti": en az bir tur konuştuktan sonra sohbet başlığındaki düğme,
  öğrencinin hatalarını doğrularıyla, işe yarayacak kelimeleri, iyi yaptığı şeyi ve sıradaki adımı
  gösterir (A1–A2 seviyesinde açıklamalar Türkçedir). Özet yalnızca öğrenci isteyince alınır.
- Voice Studio konu ekranının başında başlangıç seviyesi için "Everyday Situations" kategorisi
  (tanışma, günlük rutin, aile, restoran, alışveriş, yol tarifi, doktor, hafta sonu planı) ve
  "Kendi konunu yaz" kutusu: öğrenci listede olmayan bir konuda sohbet başlatabilir.
- Günlük hedef ve seri: ana menüdeki ilerleme kartında "Bugün: 6/10 kelime · 1 okuma · 3 günlük
  seri" satırı görünür. Hedef günde 10 kelime (Word Vault'ta yukarı kaydırılan kelime ve testte
  doğru yanıt) ile bir okuma ya da bir konuşma turudur; tamamlanınca satır "Bugünkü hedef tamam!"
  olur. Eğitmen aynı satırı ve anlama sorularının sonucunu öğrenci özetinde görür.

### Değişti

- Reading'in puanı artık yapay zekânın tahmini değil, uygulamanın hesapladığı orandır: metindeki
  kelimelerden kaçını telefonun konuşma tanıması duydu. Adı "Pronunciation Score" yerine "Reading
  accuracy" oldu, altında telaffuz ölçümü olmadığı yazar ve tanınmayan kelimeler listelenir. Puan
  yapay zekâya ulaşılamasa da görünür. Yapay zekâdan yalnızca kısa bir ipucu istenir; A1–A2
  seviyesinde ipucu Türkçe yazılır ve seslendirilmez. Bütün kelimeler tanındıysa ipucu istenmez.
- Reading metninin uzunluğu seviyeye göre değişir (A1 40–60, A2 60–90, B1 90–130, B2 130–170,
  C1 170–220, C2 200–260 kelime; önceden her seviyede 40–50 kelimeydi).
- Kelime testinde yanlış şıklar önce sorulan kelimeyle aynı seviye ve türden seçilir.
- Nova genel motivasyon cümlesi yerine gerçek çalışmaya bakar (seri, bugünün sayıları, son test ve
  okuma puanı, en çok zorlanılan kelimeler, öğrencinin hedefi) ve bugün yapılacak tek somut adımı
  söyler.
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
- Yapay zekâ servisi yoğunken ya da bağlantı anlık koptuğunda istek kısa bir bekleyip kendiliğinden
  en çok iki kez yeniden denenir; hata yalnızca sorun sürerse görünür.
- Yapay zekâ yanıtlarının uzunluğu çağrının ihtiyacına göre sınırlandı (sohbet 800, okuma
  ipucu 600, seans özeti 1000, okuma metni seviyeye göre 900–2000 token; önceki varsayılan 4096
  idi).
- Voice Studio'da uzun sohbetlerde yapay zekâya yalnızca son 20 mesaj gönderilir; ekranda ve
  kayıtta sohbetin tamamı durur. İpucu isteği de aynı sınırı kullanır.
- Kelime ve video listesi 12 saniyede inmezse son indirilen liste gösterilir (önceden 30 saniye
  beklenirdi). Word Match ve Cinematic Mode'un bağlantı hatası metinleri Türkçe oldu.
- Uygulama yalnızca dikey kullanılır; telefon yan çevrilince ekran dönmez (tablette ve bölünmüş
  ekranda Android bunu yok sayabilir).
- "Çıkış yap", Favorite Reels'te videoyu silme ve Voice Studio'da kayıtlı sohbeti silme artık onay
  ister.
- Kelime testinde soru sürerken Nova düğmesi gizlenir.
- Voice Studio'da sohbet açıkken telefonun ekranı kendiliğinden kapanmaz; konu ekranına dönünce ve
  Voice Studio'dan çıkınca telefonun kendi ekran zaman aşımı yeniden geçerli olur.
- Duyuru ve güncelleme denetimi uygulama arka plandan öne gelince ve ana menüye dönülünce de
  yenilenir. Güncelleme penceresi yalnızca ana menü ekrandayken açılır; alıştırmanın ortasında
  çıkmaz, menüye dönüşü bekler.
- Eğitmen Paneli'nde öğrenciler tek listede ("Öğrencilerim") ve en üsttedir; speaking randevuları
  listenin altına indi (davranışı değişmedi). Her kartta seviye, son mesajın özeti ve zamanı,
  okunmamış mesaj rozeti ve "Son çalışma" satırı görünür. Okunmamış mesajı olan öğrenci en üste
  çıkar, sonra son mesajı ya da çalışması yeni olan gelir; adlar Türk alfabesine göre sıralanır.
  Karttaki mesaj düğmesi sohbeti doğrudan açar. Hiç öğrencisi olmayan eğitmene öğrencilerin onu
  nasıl seçeceği anlatılır.
- Eğitmeni bırakma onayı, sohbetin kapanacağını (iki taraf da yazamaz, eski mesajlar silinmez) ve
  eğitmenin ilerleme özetini artık göremeyeceğini söyler. Eğitmeni olan öğrenci başka bir eğitmen
  seçerken de aynı uyarıyla onay istenir.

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
- Yapay zekâ yanıt veremediğinde Reading ve Voice Studio İngilizce teknik metin ya da sunucunun
  ham mesajı yerine ne yapılacağını söyleyen kısa bir Türkçe mesaj gösterir; Nova aynı durumda ham
  metin yerine seçili dilde kısa bir cümle yazar. Voice Studio'da ipucu alınamadığında hata, ipucu
  penceresinde değil kısa bir uyarı olarak çıkar.
- Yeni hesaplar sorulmadan A1 olmaz; eğitmen öğrencisinin kayıtta seçtiği seviyeyi görür.
- Eğitmen Paneli'ndeki randevu listesi "Elif Kaya" ve "Can Demir" adlı örnek öğrencilerle dolmaz;
  eski sürümden kalan, dokunulmamış örnek kayıtlar da listeden kalkar.
- Adı emojiyle başlayan kullanıcının avatarı hata vermeden çizilir; bir öğrencinin adı eğitmenin
  listesini bozamaz.
- Kayıt, profil ve randevu formlarındaki seviye ve gün seçenekleri açık temalarda da okunur.
- Eğitmen hesabında ana menü kartı "Chat with your tutor" yerine "Message your students" yazar.
- Nova tek dilde cevap verir; İngilizce cümlelerin arasına Türkçe ünlemler karıştırmaz. Bağlantı
  sorunu mesajları da seçili dildedir.
- Voice Studio'da konuşma her öğretmen yanıtından sonra saklanır; uygulama yarıda kapansa da
  kaybolmaz. Açılan kayıtlı sohbet listeden silinmez, sürdükçe aynı kayıt güncellenir.
- Voice Studio'da başka uygulamaya geçince, ana ekrana dönünce ya da ekran kilitlenince mikrofon
  ve öğretmenin sesi kapanır; söylenen yazı kutusunda kalır, kendiliğinden gönderilmez. Bildirim
  perdesi, izin penceresi ya da ses paneli açılınca ses ve mikrofon kesilmez. Konu ekranına
  döndükten sonra gelen yanıt seslendirilmez; yan menüdeki "Topic Library" de mikrofonu ve sesi
  kapatır.
- Voice Studio'da sohbet yeni mesajda, öğretmen yazarken ve klavye açılınca kendiliğinden en alta
  kayar; eski mesajları okumak için yukarı kaydıranı gelen yanıt aşağı çekmez.
- Reading'de metin yüklenirken "Generate New Text" düğmesi ve seviye menüsü kilitlenir; art arda
  dokunuş birden çok ücretli istek göndermez.
- Yarıda kesilen yapay zekâ yanıtı "Yapay zekânın yanıtı yarıda kesildi. Tekrar dene." mesajını
  verir; yarım okuma metni pratik kartına düşmez.
- Voice Studio'da uzunluk sınırına takılan öğretmen yanıtı yarım cümlesiyle okunmaz ve saklanmaz:
  yanıt son tam cümlesinde kesilir; hiç tam cümle yoksa "Yapay zekânın yanıtı yarıda kesildi.
  Tekrar dene." balonu çıkar. Yarıda kesilen çeviri ve ipucu da gösterilmez, aynı uyarı çıkar.
- Word Vault'ta süzgece uyan kelime yokken "Amazing!" kupası yerine "Bu süzgeçte kelime yok" ve
  "Süzgeçleri temizle" gösterilir. Word Vault'tan çıkınca ve teste geçerken sesli okuma durur.
- Kelime testinin sonuç penceresi geri tuşuyla kapatılınca ekran "Question: 11 / 10"da
  kilitlenmez; küçük ekranlı telefonda dört şık da ekrana sığar.
- Uzun kelimeler Word Vault kartında ve kelime testinde harf ortasından bölünmez.
- Firebase açılışta 15 saniye içinde başlamazsa uygulama beklemeden girişsiz açılır.
- Sohbette uygulama arka plandayken ya da sohbetin üstünde başka bir sayfa açıkken gelen mesajlar
  okundu sayılmaz; uygulamaya dönülünce sayılır.
- Sohbette gönderilemeyen mesajın metni kaybolmaz, yazı kutusuna geri döner.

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
