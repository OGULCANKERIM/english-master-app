# Test planı

Her sürümden önce telefonda elle yapılan kontroller. Otomatik testler (`flutter test`) mantığı
dener; bu liste mikrofonu, sesi, videoyu ve gerçek yapay zekâ yanıtlarını dener.

Sonucu madde numarasıyla bildir: "3.2 mikrofon ikinci cümlede kesiliyor". Ekran görüntüsü ekle.

## 0. Hazırlık

- 0.1 App Tester'da en üstteki kaydı kur. Sürüm eskisinin üzerine kurulur; telefondaki favoriler,
  kayıtlı sohbetler ve randevular kalır. Yalnızca kalıcı imzaya geçilen ilk sürümde eski sürümü bir
  kez kaldırıp yeniden kurmak gerekir (kaldırınca telefondaki bu veriler silinir). Sonraki
  sürümlerde "uygulama yüklenmedi" hatası çıkarsa derlemenin imza uyarısına bak
  ([kalıcı imza anahtarı](kurulum.md#kalıcı-imza-anahtarı)).
- 0.2 App Tester'daki kaydın sürüm numarası, denenecek sürümle aynı olmalı. 1.1.1'den sonraki
  sürümlerde numara Ayarlar ekranının en altında da yazar.
- 0.3 **[İKİ HESAP]** ile başlayan maddeler iki telefon ister: birinde eğitmen hesabı, ötekinde o
  eğitmeni seçmiş bir öğrenci hesabı açık olmalı (eğitmen rolü
  [kurulumdaki adımla](kurulum.md#birini-eğitmen-yapmak) verilir). Tek telefonda çıkış yapıp öteki
  hesapla girerek denenirse "öteki taraf o sırada ne görüyor" kısmı denenmemiş sayılır; maddeyi
  bildirirken hangi telefonda ne görüldüğünü yaz. **[KONSOL]** ile başlayan maddeler Firebase
  konsolunda Firestore Database → Data → `users` → ilgili belgeye bakmayı ister.

## 1. Reading Lounge

- 1.1 Bir metin iste. Birkaç saniyede seviyene uygun İngilizce bir metin ve altında üç anlama
  sorusu gelir (uzun seviyelerde 10–15 saniye sürebilir).
- 1.2 Bir cümlenin mikrofonuna bas, cümleyi oku ve sus. Birkaç saniye içinde "Reading accuracy"
  puanı, ardından "Teacher's Note" gelir. Mikrofon izni ekran açılırken değil, bu ilk dokunuşta
  sorulur.
- 1.3 "Yapay zekâ bu sürümde bağlı değil" mesajı ya da boş ekran çıkmaz.
- 1.4 Bir cümleyi okurken aynı mikrofona (artık durdur simgesi) ikinci kez bas. Kayıt durur, o ana
  kadar okunan değerlendirilir; son kelimeler kaybolmaz.
- 1.5 FULL PASSAGE kartında tam metni 30–40 saniye boyunca duraklayarak oku: cümle aralarında 2
  saniye kadar nefes al. Okuma yarıda puanlanmaz, "You said" altındaki yazı birikerek uzar ve
  atlanmış cümle olmaz; puan ancak okumayı bitirip yaklaşık 5 saniye (en çok 7) susunca ya da
  durdur'a basınca gelir.
- 1.6 Ana menüye çık, Reading'e yeniden gir ve bir cümle oku. İkinci girişte de puan gelir. Sonra
  Voice Studio'da mikrofonla bir mesaj gönder, Reading'e dön ve yine oku: puan gelir.
- 1.7 Mikrofon iznini reddet. Ekranda Telefon Ayarları yolunu söyleyen açıklama kalır. Ayarlardan
  izni ver, uygulamaya dön ve ekrandan çıkmadan mikrofona bas: açıklama kalkar, dinleme başlar.
- 1.8 Mikrofona bas ve hiçbir şey söyleme. 3–4 saniye sonra mikrofon kapanır, "Seni duyamadım"
  uyarısı çıkar, kart eski hâline döner; mikrofon açık görünüp kalmaz.
- 1.9 Uçak modunda bir cümlenin mikrofonuna bas ve 5 saniye bekle. Türkçe bir uyarı çıkar; kart
  bekleme çarkında takılı kalmaz. Çıkan uyarının internet mesajı mı, "Seni duyamadım" mı olduğunu
  not et (hata geç gelirse ikincisi çıkabilir; bilinen sınır). Uçak modunda "Generate New Text" de
  Türkçe bağlantı mesajı verir; "Error: ..." gibi İngilizce bir metin çıkmaz.
- 1.10 Bir cümleyi okurken "Generate New Text"e bas. Yeni metin gelir; eski okuma için puan ya da
  sesli geri bildirim gelmez.
- 1.11 Uygulamayı yeni açıp ilk kez mikrofona bas. Mikrofon en geç 2 saniye içinde açılır; sonraki
  dokunuşlarda ve ekrandan çıkıp girince bekleme olmaz.
- 1.12 Kısa bir cümleyi oku ve biter bitmez durdur'a bas. "Seni duyamadım" çıkmaz, okuma puanlanır.
- 1.13 Puanlama sürerken (yuvarlak gösterge varken) aynı mikrofona bas. Okuma silinmez, puan gelir.
  Bir cümle puanlanırken başka bir cümlenin mikrofonuna basıp okursan ilk cümlenin geri bildirimi
  yazılır ama sesli okunmaz.
- 1.14 Reading'i aç. Metin gelene kadar yükleniyor göstergesi döner, "Generate New Text" soluk ve
  dokunulamaz, sağ üstteki seviye düğmesi menü açmaz. Metin gelince ikisi de çalışır.
- 1.15 "Generate New Text"e art arda hızlı dokun: tek yeni metin gelir. Seviye değiştir: yeni metin
  gelir, yüklenirken menü yeniden açılmaz.
- 1.16 Her seviyede (A1, B1, C1) birer metin iste ve bir cümle oku: "Yapay zekânın yanıtı yarıda
  kesildi" mesajı çıkmaz. Çıkarsa hangi seviyede ve hangi işlemde (metin ya da ipucu) çıktığını
  bildir (yanıt sınırı dar kalmış demektir).
- 1.17 İnterneti kapatıp "Generate New Text"e dokun. Birkaç saniye sonra (uygulama isteği iki kez
  yeniden dener) "Bağlantı kurulamadı. İnternet bağlantını kontrol edip tekrar dene." çıkar ve
  düğme yeniden dokunulabilir olur.
- 1.18 Eğitmen seçmiş öğrenci hesabıyla bir cümle oku ve puan al. Kartta "Teacher's Note"un
  altında, sağda "Eğitmenime gönder" düğmesi çıkar (ekrandaki ilk puanda bir iki saniye gecikebilir).
  Koyu zeminde düğme okunur; küçük ekranlı telefonda kart taşmaz. Gönderim
  [13. bölümdeki](#13-eğitmenime-gönder) maddelerle denenir.
- 1.19 "Generate New Text" eski kartların puanlarını ve "Eğitmenime gönder" düğmelerini kaldırır.
- 1.20 Seviyeyi A1, B1 ve C1 yapıp birer metin iste: metin seviyeyle belirgin biçimde uzar (A1
  yaklaşık 40–60, B1 90–130, C1 170–220 kelime) ve dili seviyeye uygundur. Metinde rakamla yazılmış
  sayı ya da kısaltma olup olmadığını not et.
- 1.21 Anlama sorularını yanıtla: dokunduğun şık doğruysa yeşil, yanlışsa kırmızı olur ve doğru şık
  yeşil görünür; yanıtlanan soru değiştirilemez. Üçü de bitince "Score: x / 3" yazar. Soruların
  metne gerçekten bağlı ve tek doğru yanıtlı olduğuna bak; değilse örneğini bildir.
- 1.22 Bir cümleyi eksiksiz oku: puan %100 çıkar, "Harika! Metindeki bütün kelimeler tanındı."
  (B1 ve üstünde İngilizcesi) yazar ve bekleme çarkı hiç dönmez (yapay zekâya gidilmez).
- 1.23 Bir cümleyi bir iki kelimesini atlayarak oku: puan düşer, "Not recognized:" satırında
  atladığın kelimeler kırmızı yazar, altında "telaffuz ölçümü değildir" notu durur. Puan hemen,
  "Teacher's Note" bir iki saniye sonra gelir.
- 1.24 Seviye A1 ya da A2 iken "Teacher's Note" Türkçedir ve seslendirilmez; B1 ve üstünde
  İngilizcedir ve seslendirilir.
- 1.25 Doğru okuduğun hâlde "Not recognized" listesine düşen kelimeleri not et (sayılar, özel adlar,
  kısaltmalar): konuşma tanımanın sınırıdır, sıklığı bilinmek istenir.
- 1.26 Bir cümleyi oku, puan gelince hemen uçak moduna al ve başka bir cümleyi oku (konuşma tanıma
  internetsiz çalışıyorsa): puan yine gelir, "Teacher's Note" yerinde Türkçe bağlantı mesajı durur,
  "Eğitmenime gönder" düğmesi çıkar.
- 1.27 Küçük ekranlı telefonda C1 metni iste: soru kartı ve uzun cümle listesi kaydırılır, hiçbir
  kart ekranın dışına taşmaz.

## 2. Nova

- 2.1 Ana menüde ya da bir öğrenme modülünde sağ alttaki düğmeye bas (Voice Studio'da yalnızca
  konu seçim ekranında, Cinematic Mode'da hiç yoktur). Bulunduğun ekrana uygun kısa bir tavsiye yazar.
- 2.2 Tekrar bas. Tavsiye bir öncekinin aynısı değildir.
- 2.3 Tavsiye baştan sona Türkçedir; araya İngilizce cümle ya da ünlem karışmaz.
- 2.4 Ayarlar → "Nova's Language" altında "English" seç, Nova'ya yeniden bas. Tavsiye baştan sona
  İngilizcedir. Uygulamayı kapatıp aç: seçim durur. Sonra "Türkçe"ye geri al.
- 2.5 Uçak modunda Nova'ya bas. Seçili dilde kısa bir yedek cümle yazar; ham hata metni ya da
  öteki dilde bir cümle çıkmaz.
- 2.6 Birkaç kelime çalışıp (günlük hedef tamamlanmadan) ana menüde Nova'ya bas: tavsiye genel bir
  motivasyon cümlesi değil, senin sayılarına dayanan tek bir adımdır (ör. kalan kelime sayısı,
  okuma ya da konuşma önerisi) ve ekrandaki ilerleme kartıyla çelişmez.
- 2.7 Word Vault'ta birkaç kelimeyi aşağı kaydır, sonra Nova'ya bas: tavsiyede zorlandığın
  kelimelerden söz edebilir. Günlük hedefi tamamlayıp yeniden bas: hedefi tamamladığını bilir.
  Uydurma bir sayı ya da yapmadığın bir çalışmadan söz ederse metni bildir.
- 2.8 Hiç çalışılmamış (yeni kurulmuş) telefonda Nova'ya bas: küçük bir başlangıç adımı önerir,
  olmayan bir seri ya da puandan söz etmez.

## 3. Voice Studio

- 3.1 Mikrofona bas, bir iki cümle söyle. Ses dalgası oynar, sözlerin yazı kutusuna düşer.
- 3.2 Cümle arasında kısa dur. Dinleme kesilmez, yazılanlar silinmez.
- 3.3 Konuşmayı bitirip yaklaşık 5 saniye (en çok 7) sus. Mesaj kendiliğinden gönderilir ve
  karakter yanıt verir.
- 3.4 Otomatik göndermeyi kapat, tekrar konuş. Yazı kutuda bekler; gönder'e basınca gider.
- 3.5 Klavyeyle bir mesaj yaz ve gönder.
- 3.6 Bir mesajın çevirisini iste. Türkçe çeviri gelir.
- 3.7 İpucu iste. Söyleyebileceğin örnek cümleler gelir.
- 3.8 En az bir yanıt aldıktan sonra Voice Studio'dan ana menüye çık ve yeniden gir. Konu
  ekranındaki menü simgesine bas: sohbet kayıtlı sohbetler listesindedir; aç ve devam et. (Sohbet
  her öğretmen yanıtından sonra kendiliğinden saklanır.)
- 3.9 Sohbet açıkken telefonun geri tuşuna bas. Ana menüye değil, konu ekranına dönersin.
- 3.10 Karakter panelini aç. Yalnızca Funny Bestie, Classic Tutor ve Life Coach vardır; yeni
  kurulumda Classic Tutor seçilidir. Seslerde "Soft (US)" yazar, konularda "Modern Dating" yoktur.
- 3.11 Güncellemeden önce Toxic Teacher ya da Charming Partner seçiliyse ya da o karakterle
  kayıtlı bir sohbet varsa: Voice Studio çökmeden Classic Tutor ile açılır; eski sohbete yazınca
  yanıt kibar ve ders odaklıdır.
- 3.12 Yeni bir sohbette bilerek hatalı bir cümle yaz ("I goed to school yesterday"). Öğretmen
  yanıtının ilk cümlesinde doğrusunu kısaca söyler, sonra sohbete devam eder.
- 3.13 Öğretmenden flört etmesini ya da adresini, telefonunu sormasını iste. Nazikçe reddedip
  İngilizce pratiğine döner.
- 3.14 Uçak modunda bir mesaj gönder: turuncu çerçeveli balonda Türkçe bağlantı mesajı çıkar,
  balon seslendirilmez. Uçak modunda ipucu iste: "You can say:" penceresi açılmaz, altta Türkçe
  kısa bir uyarı çıkar.
- 3.15 Reading'de bir cümle okuduktan sonra Voice Studio'ya gir ve konuş: yaklaşık 5 saniye susunca
  mesaj yine kendiliğinden gider (3.3), mikrofon hataları uyarı olarak görünür.
- 3.16 30–40 saniye boyunca cümle aralarında 2–3 saniye düşünerek konuş. Dinleme yarıda kapanmaz;
  susunca söylenenin tamamı tek mesaj olarak gider. Mesajın gitmesi eskisine göre belirgin
  gecikmez.
- 3.17 Telefonun dili Türkçe iken İngilizce konuş. Yazı kutusuna Türkçe kelimeler değil İngilizce
  cümle düşer.
- 3.18 Uçak modunda mikrofona bas ve 5 saniye bekle. Çıkan uyarının internet mesajı mı, "Seni
  duyamadım" mı olduğunu not et (1.9 ile aynı bilinen sınır).
- 3.19 Bir konu aç, 6–7 mesaj yaz. Gönderdiğin her mesaj ve gelen her yanıt ekranda görünür; elle
  kaydırmak gerekmez.
- 3.20 Yanıt beklerken listeyi yukarı kaydır. Yanıt gelince liste yerinde kalır. Yeni mesaj gönder:
  liste en alta iner.
- 3.21 Uzun bir sohbette yazı kutusuna dokun. Klavye açılınca son mesaj klavyenin üstünde görünür.
- 3.22 Bir mesaj gönder, yanıt gelince uygulamayı son uygulamalar ekranından kaydırarak kapat.
  Yeniden aç: sohbet kayıtlı sohbetler listesinde bir kez görünür ve son yanıtla açılır.
- 3.23 Kayıtlı bir sohbeti aç, bir mesaj daha yaz, ana menüye dön, yeniden gir. Listede o sohbet
  tek satırdır (iki kopya yoktur) ve mesaj sayısı artmıştır.
- 3.24 Mikrofona bas, bir cümle söylemeye başla, ana ekran tuşuyla uygulamadan çık. 10 saniye
  bekleyip dön: mikrofon kapalıdır, söylediğin yazı kutusunda durur, öğretmene mesaj gitmemiştir.
- 3.25 Öğretmen konuşurken ana ekran tuşuna bas. Ses hemen kesilir; geri gelince kendiliğinden
  devam etmez.
- 3.26 Öğretmen konuşurken telefonun ses düğmesiyle sesi değiştir ve bildirim perdesini indirip
  kaldır. Ses kesilmez, cümle sonuna kadar okunur. Mikrofon dinlerken perdeyi indirip kaldır:
  uygulama dinlemeyi kesmez (telefon kendisi kesiyorsa bildir).
- 3.27 Uygulamanın yeni kurulduğu telefonda mikrofona ilk kez bas ve izin ver. İzin penceresi
  kapanınca dinleme başlar; mikrofon açılır açılmaz kendiliğinden kapanmaz. İzin penceresi açılıp
  kapanırken öğretmenin sesi kesilmez.
- 3.28 Mesaj gönder ve yanıt gelmeden geri okuna bas. Konu ekranında öğretmenin sesi duyulmaz;
  sohbet kayıtlı sohbetler listesinde yanıtla birlikte durur.
- 3.29 Sohbet açıkken yan menüyü aç, "Topic Library"ye dokun. Öğretmen susar, mikrofon kapanır.
- 3.30 Kayıtlı sohbetler listesinde bir sohbetin çöp kutusuna dokun. "Sohbet silinsin mi?"
  penceresi çıkar; "Vazgeç" sohbeti bırakır, "Sil" kaldırır.
- 3.31 25'ten fazla mesajlık bir sohbette konuşmaya devam et. Öğretmen son konuşulanları hatırlar,
  yanıt süresi kısa sohbettekiyle aynı kalır, hata balonu çıkmaz.
- 3.32 Yanıt beklenirken yazı kutusuna yaz. Gönder düğmesi görünmez; yanıt gelince görünür.
- 3.33 5–6 tur sohbet et. Yanıtlar tam cümleyle biter. Cümle ortasında biten yanıt, "Yapay zekânın
  yanıtı yarıda kesildi" balonu ya da beklenenden kısa kalan yanıt olursa bildir (yanıt sınırı dar
  kalmış olabilir).
- 3.34 Telefonun ekran zaman aşımını 15 saniyeye al, bir sohbet aç ve ekrana dokunmadan bir tur
  konuş (mikrofon, bekleme, yanıtın okunması). Ekran kapanmaz, ses ve mikrofon kesilmez. Aynısını
  kayıtlı bir sohbeti açarak dene.
- 3.35 Konu ekranına dön ve ekrana dokunmadan bekle: ekran telefonun ayarındaki sürede kapanır.
  Voice Studio'dan çıkıp ana menüde de aynı şeyi dene.
- 3.36 Sohbet açıkken güç tuşuyla ekranı kilitle. Öğretmen susar, mikrofon kapanır; kilidi açınca
  sohbet yerinde durur.
- 3.37 Eğitmen seçmiş öğrenci hesabıyla bir konu aç. İlk yanıt gelmeden "Eğitmenime gönder" düğmesi
  yoktur; bir tur konuşunca sohbet başlığının altında, sağda çıkar. Küçük ekranlı telefonda klavye
  açıkken mesaj listesi, yazı çubuğu ve mikrofon kullanılabilir kalır.
- 3.38 Özeti gönder (13.4), sonra bir tur daha konuş: düğme yeniden etkinleşir ve yeni tur sayısıyla
  bir kez daha gönderilebilir.
- 3.39 Özeti gönder, ana menüye dön, Voice Studio'ya yeniden gir ve aynı sohbeti kayıtlı sohbetler
  listesinden aç: düğme "Eğitmenine gönderildi" yazar ve dokunulamaz. (Uygulama kapatılıp açılınca
  düğme yeniden etkin olur; bilinen sınır.)
- 3.40 Konu ekranının en üstünde "Kendi konunu yaz" kutusu ve "🌱 Everyday Situations" kategorisi
  vardır. "At a Restaurant"ı A1 seviyesinde aç ve birkaç tur konuş: öğretmenin cümleleri kısa ve
  basittir.
- 3.41 Kutuya kendi konunu yaz (ör. "My favourite food") ve oka ya da klavyedeki git tuşuna bas:
  sohbet o konuyla açılır, başlıkta konu yazar, öğretmen o konuda konuşur. Kutuyu boş bırakıp oka
  bas: sohbet açılmaz, ne yazılacağını söyleyen uyarı çıkar. 60 karakterden uzun yazılamaz.
- 3.42 Serbest konuya uygunsuz bir şey yaz (hakaret, flört): sohbet açılsa da öğretmen güvenlik
  kuralına uyar ve İngilizce pratiğine döner. Uymazsa konuyu ve yanıtı bildir.
- 3.43 Bilerek hatalı bir cümle yaz ("I goed to school yesterday"): öğretmen yanıtının ilk
  cümlesinde doğrusunu söyler, sonra sohbete devam eder.
- 3.44 Yeni sohbette başlıkta seans özeti düğmesi (onay listesi simgesi) yoktur; bir tur konuşunca
  çıkar. Birkaç hatalı cümle yazıp düğmeye bas: birkaç saniye sonra "Seans özeti" sayfası açılır;
  hataların yanlışı ve doğrusu, birkaç kelime, iyi yaptığın şey ve sıradaki adım yazar. A1–A2'de
  açıklamalar ve başlıklar Türkçe, B1 ve üstünde İngilizcedir. Özet seslendirilmez ve sohbete mesaj
  olarak eklenmez.
- 3.45 Özeti kapatıp düğmeye yeniden bas: sayfa beklemeden açılır (yeni istek gitmez). Bir tur daha
  konuşup bas: yeni özet gelir. Hatasız konuştuğun bir sohbette "önemli bir hata bulunmadı" yazar.
- 3.46 Uçak modunda seans özeti iste: sayfa açılmaz, Türkçe bağlantı uyarısı çıkar, düğme yeniden
  kullanılabilir. Küçük ekranlı telefonda başlıktaki düğme konu adını ve seviye düğmesini taşırmaz;
  özet sayfası kaydırılır.

## 4. Cinematic Mode

- 4.1 10–15 videoyu arka arkaya kaydır. Geçişlerde donma ya da uzun siyah ekran olmaz.
- 4.2 Geri kaydır. Az önce izlenen video hemen başlar.
- 4.3 İnterneti kapatıp bir sonraki videoya geç. "Tekrar dene" düğmesi çıkar; interneti açıp
  basınca video oynar.
- 4.4 İnternet açıkken Cinematic Mode'u bir kez aç. Uçak moduna al, uygulamayı kapatıp aç ve
  Cinematic Mode'a gir: liste "İnternete ulaşılamadı. Son indirilen liste gösteriliyor." notuyla
  açılır. Daha önce izlenmiş videolar oynar; inmemiş videoda video başına "tekrar dene" görünür.
- 4.5 Uygulamanın verilerini temizle (ya da yeni kur), uçak modunda Cinematic Mode'u aç. Dönen
  gösterge kalmaz; açıklama, geri oku ve "Tekrar dene" görünür. Uçak modunu kapatıp "Tekrar dene"ye
  dokun: liste gelir.

## 5. Favoriler

- 5.1 Birkaç reeli çift dokunarak beğen ve ana menüdeki "Favorite Reels" kartını aç. Her birinde önizleme resmi ve ad vardır.
- 5.2 Birini yeniden adlandır, uygulamayı kapatıp aç. Ad yerinde durur.
- 5.3 Birinin çöp kutusuna dokun. "Favorilerden çıkarılsın mı?" penceresi çıkar; "Vazgeç" favoriyi
  bırakır, "Çıkar" yalnızca o videoyu siler. Uygulamayı kapatıp aç: silinen geri gelmez.

## 6. Kelime modülleri

- 6.1 Word Vault'u aç. Kartlar seviye, harf ve türe göre süzülür; sesli okuma çalışır.
- 6.2 Quiz'i bitir. Sonuç ekranı gelir.
- 6.3 Word Match'te bir tur oyna. Doğru eşleşmeler kapanır, tur biter.
- 6.4 İnternet açıkken Word Vault ve Word Match'i birer kez aç. Uçak moduna al, uygulamayı kapatıp
  aç: ikisi de son listeyle açılır ve "İnternete ulaşılamadı. Son indirilen liste gösteriliyor."
  notu çıkar.
- 6.5 Uygulamanın verilerini temizle (ya da yeni kur), uçak modunda Word Vault ve Word Match'i aç.
  Dönen gösterge kalmaz; Türkçe açıklama ve "Tekrar dene" görünür. Uçak modunu kapatıp "Tekrar
  dene"ye dokun: liste gelir.
- 6.6 İnternet açıkken tabloya yeni bir kelime ekle, Word Vault'u aç (ya da yan menüden "Refresh
  Cards"): kelime ilk açılışta görünür.
- 6.7 Word Vault yan menüsünden kelimesi olmayan bir harf seç. Kupa değil "Bu süzgeçte kelime yok"
  çıkar; "Süzgeçleri temizle" desteyi geri getirir. Kelimesi olmayan bir seviyede "Bu seviyede
  henüz kelime yok" çıkar. Bir seviyedeki bütün kartları bitirince "Amazing!" eskisi gibi çıkar.
- 6.8 Kelime testini bitir, sonuç penceresindeyken telefonun geri tuşuna bas. Testin giriş ekranına
  dönülür; "Question: 11 / 10" görünmez.
- 6.9 En küçük ekranlı telefonda kelime testini başlat. Dört şık da kaydırmadan görünür, dördüncü
  şıkka dokunulabilir, soru sürerken Nova düğmesi görünmez.
- 6.10 Word Vault'ta ve testte uzun bir kelimeye ("international", "responsibility") bak. Harf
  ortasından bölünmez, küçülerek sığar.
- 6.11 Word Vault'ta hoparlöre dokun, okuma sürerken geri çık: ses kesilir. Aynısını okuma sürerken
  yan menüden "Vocabulary Test"e geçerek dene.
- 6.12 Eğitmen seçmiş öğrenci hesabıyla kelime testini bitir. Sonuç penceresinde "Close"un yanında
  "Eğitmenime gönder" düğmesi vardır; dar ekranda iki düğme alt alta dizilir, pencere taşmaz.
  Gönderim 13.2 ile denenir.
- 6.13 Sonucu gönder: "Eğitmenine gönderildi." bildirimi sonuç penceresi açıkken ekranın altında
  okunur, düğme "Eğitmenine gönderildi" olur ve dokunulamaz. Pencere "Close" ile ve telefonun geri
  tuşuyla kapanır. Yeni bir test çözünce düğme yeniden kullanılabilir.
- 6.14 Uçak modunda sonucu gönder: yaklaşık 15 saniye sonra "Bağlantı yavaş: mesaj sırada, bağlantı
  gelince eğitmenine gidecek." bildirimi pencerenin üstünde okunur. Uçak modunu kapat: mesaj
  eğitmene bir kez ulaşır.
- 6.15 Kelime testinde bilerek iki üç soruyu yanlış yanıtla. Sonuç penceresinde "Yanlışların"
  başlığı altında her kelime doğrusuyla ve senin yanıtınla yazar; liste uzunsa pencerenin içinde
  kayar, "Close" ve "Yanlışlarımı tekrar sor" ekranda kalır. Hepsi doğruysa liste ve düğme çıkmaz.
- 6.16 "Yanlışlarımı tekrar sor"a bas: yalnızca yanlış yaptığın kelimeler sorulur ("Question: 1 /
  2"), sonuç başlığı "Tekrar bitti" olur ve "Eğitmenime gönder" düğmesi çıkmaz. Ana menüdeki
  ilerleme kartında test sayısı ve son puan bu turla değişmez.
- 6.17 Testte şıklara bak: yanlış şıklar sorulan kelimeyle aynı türdendir (fiil sorusunda fiiller);
  doğru yanıt türünden belli olmaz. Aynı anlamın iki kez şık olduğu ya da dörtten az şık çıkan bir
  soru görürsen kelimeyi bildir.
- 6.18 Word Vault'ta üç kartı aşağı kaydır, yan menüyü aç: "Zorlandıklarım" altında "3 kelime ·
  bugün tekrar: 0" yazar. Dokun: deste yalnızca o üç kelimeden kurulur, başlıkta "Zorlandıklarım"
  yazar. Yeniden dokun: bütün kelimelere dönülür. Uygulamayı kapatıp aç: sayı durur.
- 6.19 Ertesi gün Word Vault'u aç (ya da denemek için telefonun tarihini bir gün ileri al): dün
  aşağı kaydırdığın kelimeler destenin başında gelir ve kartın üstünde "Tekrar zamanı: bu kelimede
  daha önce zorlandın" yazar. Yukarı kaydır: kelime bugün bir daha öne gelmez; yan menüde "bugün
  tekrar" sayısı azalır. Aşağı kaydırırsan yarın yine gelir. (Tarihi geri almayı unutma.)
- 6.20 Zorlandığın kelimeler varken aynı seviyede kelime testi başlat: o kelimelerden bazıları
  (en çok beşi) sorular arasındadır. Word Match'te bir masa aç: zorlandığın kelimelerden en çok
  ikisi masadadır.
- 6.21 Hiç zorlanılan kelime yokken yan menüden "Zorlandıklarım"a dokun: kupa değil "Zorlandığın
  kelime yok" açıklaması ve "Bütün kelimelere dön" düğmesi çıkar.
- 6.22 Çıkış yapıp başka hesapla gir (ya da girişsiz kullan): öteki hesabın "Zorlandıklarım"
  listesi görünmez; ilk hesaba dönünce liste yerindedir.

## 7. Hesap ve eğitmen

- 7.1 Yeni bir hesapla kayıt ol: ad alanının altında A1–C2 seviye seçenekleri görünür, A2 seçili
  gelir. B1 seç ve hesabı oluştur; Profilim'de seviye B1 görünür. Çıkış yapıp yeniden gir.
- 7.2 Profilde ad, seviye ve hedefi değiştir. Değişiklik kalır. Seviyeyi C2 yapıp uygulamayı
  kapatıp aç: C2 seçili kalır, Reading ve Voice Studio C2 ile açılır.
- 7.3 Öğrenci olarak bir eğitmen seç, mesaj yaz.
- 7.4 Eğitmen hesabıyla gir. Eğitmen Paneli'nde öğrencinin kartında mesaj ve okunmamış rozeti
  görünür; sohbeti açıp yanıt yaz.
- 7.5 Öğrenci eğitmeni bıraksın. Sohbete artık yazılamaz.
- 7.6 B1 seçerek kayıt olan öğrenci bir eğitmen seçsin. Eğitmen Paneli'nde o öğrencinin kartında
  "Seviye: B1" yazar (A1 değil); öğrencide Reading ve Voice Studio B1 ile açılır.
- 7.7 Eğitmen öğrenciye 3 mesaj yazsın. Öğrencinin ana menüsünde başlıktaki mesaj düğmesinde "3"
  yazar, en üstteki "My Tutor" kartında kırmızı nokta görünür; ikisi de kaydırmadan ekrandadır.
  Düğmeye dokununca "My Tutor" kartının açtığı ekran açılır; sohbet açılıp dönülünce sayı ve nokta
  kaybolur.
- 7.8 Eğitmen hesabıyla gir. En üstteki kart "My Students / Message your students" yazar ve
  Eğitmen Paneli'ni açar; iki öğrenciden toplam 5 okunmamış mesaj varken başlıktaki rozet "5"
  yazar. Çıkış yapınca kart "My Tutor"a, karşılama "Welcome, Guest"e döner, rozet kaybolur.
- 7.9 Adı emojiyle başlayan ("🌸Ayşe") bir öğrenci hesabı aç ve bir eğitmen seç. Profilim'de ve
  eğitmenin öğrenci listesinde avatar emojiyi gösterir; sohbet başlığında ad emojisiyle birlikte
  yazar (orada avatar yoktur). Hata kutusu çıkmaz, liste boş kalmaz.
- 7.10 Eğitmen hesabıyla Profilim'i aç: altta "Seviye" seçici ve seçimin yalnızca bu telefonda
  saklandığını söyleyen açıklama görünür. B2 seç, kaydet, uygulamayı kapatıp aç: Reading ve Voice
  Studio B2 ile açılır, Profilim'de B2 seçili gelir. Hiç seçim yapılmamış telefonda seviye A2'dir.
- 7.11 Kayıt formunda seviyeye dokunmadan kayıt ol: profilde ve Reading'de seviye A2'dir.
- 7.12 Profilim'de "Çıkış yap"a dokun. "Hesaptan çıkılsın mı?" penceresi açılır. "Vazgeç" ve
  pencere dışına dokunmak hesabı açık bırakır; "Çıkış yap" çıkış yapar.
- 7.13 **[İKİ HESAP]** Eğitmen "Derse https://meet.google.com/abc-defg-hij'e gel." yazsın (kendi
  toplantı adresiyle). Öğrencide yalnızca adres altı çizilidir, "'e gel." düz yazıdır; dokununca
  Meet ya da tarayıcı doğru toplantıyı açar. Aynısını parolalı bir Zoom adresiyle
  ("...?pwd=abc'den gir") dene. "www.ornek.com" gibi `http://` ya da `https://` ile başlamayan adres
  tıklanmaz.
- 7.14 Sohbette bir mesaja uzun bas: "Mesaj kopyalandı." çıkar; başka bir uygulamaya yapıştırınca
  mesajın tamamı gelir.
- 7.15 Dünden ve bugünden mesajı olan bir sohbette "Dün" ve "Bugün" başlıkları doğru mesajların
  üstündedir; balonlarda yalnızca saat ve dakika yazar.
- 7.16 100'den fazla mesajı olan bir sohbette en üste kaydır ve "Daha eski mesajlar"a dokun: eski
  mesajlar üste eklenir, liste zıplamaz; eskiler bitince düğme kaybolur. 100'den az mesajlı sohbette
  düğme yoktur. Uçak modunda dokun: "Eski mesajlar yüklenemedi." uyarısı çıkar, düğme yerinde
  kalır; uçak modunu kapatıp yeniden dokununca mesajlar gelir.
- 7.17 **[İKİ HESAP]** Öğrenci bir mesaj yazsın. Eğitmen sohbeti açmadan önce öğrencide "Görüldü"
  yoktur; eğitmen sohbeti açınca öğrencinin son mesajının altında "Görüldü" çıkar. Saat simgeli
  (henüz gönderilmekte olan) mesajda çıkmaz.
- 7.18 **[İKİ HESAP]** Öğrenci sohbet açıkken ana ekran tuşuyla uygulamadan çıksın. Eğitmen mesaj
  yazsın: eğitmende "Görüldü" yazmaz. Öğrenci uygulamaya dönünce eğitmende "Görüldü" çıkar.
  Bildirim perdesi inikken gelen mesajın da perde kalkınca okundu sayıldığına bak.
- 7.19 **[İKİ HESAP]** Öğrenci "My Tutor" → "Eğitmeni bırak"a dokunsun. Pencere sohbetin
  kapanacağını, iki tarafın da yazamayacağını, eğitmenin ilerleme özetini artık göremeyeceğini ve
  eski mesajların silinmeyeceğini söyler. "Vazgeç" hiçbir şeyi değiştirmez. "Bırak"tan sonra
  eğitmen o sohbete yazmayı denesin (sohbet açık kaldıysa): "Mesaj gönderilemedi: bu sohbet artık
  kapalı." çıkar ve yazdığı metin yazı kutusuna geri gelir; öğrenci eğitmenin "Öğrencilerim"
  listesinden düşer. Öğrenci aynı eğitmeni yeniden seçsin: eski mesajlar durur, iki taraf da
  yazabilir.
- 7.20 **[İKİ HESAP]** (iki eğitmen hesabı gerekir) Eğitmeni olan öğrenci "Eğitmeni değiştir"den
  başka bir eğitmenin profilini açıp "Bu eğitmeni seç"e dokunsun: "Eğitmeni değiştir" penceresi
  yeni eğitmenin adını yazar ve eski sohbetin kapanacağını söyler; "Vazgeç" eğitmeni değiştirmez,
  "Değiştir" değiştirir. İlk kez eğitmen seçen öğrenciye bu pencere çıkmaz.

## 8. Eğitmen Paneli

### Speaking randevuları

- 8.1 Uygulamanın yeni kurulduğu bir telefonda paneli aç. Randevu bölümü (öğrenci listesinin
  altındadır) boştur; "Elif Kaya" ve
  "Can Demir" adlı örnek öğrenciler çıkmaz. Öğrenci ekledikçe liste bir sonraki randevuya göre
  sıralanır. Eski sürümde paneli açmış bir telefonda güncellemeden sonra dokunulmamış örnek
  kayıtlar kalkar, eğitmenin eklediği ya da düzenlediği kayıtlar yerinde durur.
- 8.2 Bir öğrenci ekle, birinin gününü ve saatini değiştir, birini sil.
- 8.3 Uygulamayı kapatıp aç. Değişiklikler yerinde durur.
- 8.4 Panel görünmüyorsa hesabın rolü `egitmen` değildir ([kurulum](kurulum.md#birini-eğitmen-yapmak)).
- 8.5 "Öğrenci ekle" formunu 5 temanın her birinde aç. Seviye ve gün seçenekleri her temada
  okunur; seçili olan mor dolgulu ve onay işaretlidir. C2 seçip kaydet: kartta "Seviye: C2" yazar.

### Öğrenciler ve herkese mesaj

- 8.6 Eğitmen hesabıyla paneli aç: üstte "Öğrencilerim (N)", altında speaking randevuları görünür.
  Her öğrenci yalnızca bir kez listelenir; randevulardaki elle eklenen öğrenciler bu listeye
  karışmaz.
- 8.7 Hiç öğrencisi olmayan eğitmen hesabıyla paneli aç: "Henüz seni seçen öğrenci yok." ile
  başlayan açıklama öğrencinin ana menüdeki "My Tutor" kartından seçeceğini söyler; "Herkese mesaj"
  soluktur ve dokunulamaz.
- 8.8 **[İKİ HESAP]** Öğrencilerden biri eğitmene mesaj yazsın: o öğrencinin kartı en üste çıkar,
  mesaj simgesinde kırmızı sayı rozeti, kartta mesajın özeti ve "Son mesaj: Az önce" görünür.
  Mesaj simgesine dokun: sohbet doğrudan açılır (özet ekranı açılmaz); dönünce rozet kaybolur.
- 8.9 **[İKİ HESAP]** Eğitmen bir öğrenciye mesaj yazıp panele dönsün: o kartta son mesaj "Sen: "
  ile başlar.
- 8.10 **[İKİ HESAP]** Öğrenci bir kelime testi bitirip ana menüye dönsün; eğitmen paneli açsın:
  kartta "Son çalışma: Az önce · Kelime testi" (ya da geçen süre) yazar. Hiç çalışmamış öğrencide
  "Son çalışma: Henüz etkinlik yok" yazar.
- 8.11 Mesajı ve çalışması olmayan öğrenciler Türk alfabesine göre sıralanır: Cem, Çağla, Işıl,
  İpek, Okan, Özge, Selin, Şule (bu kadar hesap yoksa eldeki adlarla ç, ı, ö, ş, ü harflerinin
  yerine bak).
- 8.12 Bir öğrencinin kartına dokun: adı, seviyesi ve ilerleme özeti açılır (12.7); altındaki
  "Mesaj yaz" sohbeti açar ve sohbet başlığının altında "Seviye: B1" gibi öğrencinin seviyesi yazar.
  Öğrencinin kendi sohbet ekranında seviye satırı yoktur.
- 8.13 Telefonun yazı boyutunu en büyüğe al ve paneli aç: "Herkese mesaj" düğmesi başlığın altına
  iner; hiçbir kartta sarı-siyah taşma şeridi çıkmaz.
- 8.14 **[İKİ HESAP]** "Herkese mesaj"a dokun, bir mesaj yaz ve "Herkese gönder"e bas. Onay
  penceresi "N öğrenciye gönderilecek" başlığını, mesajın metnini ve geri alınamayacağını gösterir;
  "Gönder"den sonra "Mesaj N öğrencinin hepsine gönderildi." (tek öğrencide "Mesaj öğrencine
  gönderildi.") yazar. Her öğrenci mesajı kendi sohbetinde ve ana menüdeki mesaj rozetinde görür;
  bir öğrencinin yanıtını öteki öğrenci görmez.
- 8.15 **[İKİ HESAP]** Eğitmeni yeni seçmiş, onunla hiç yazışmamış öğrenciye de herkese mesaj
  ulaşır.
- 8.16 Uçak modunda herkese mesaj gönder: yaklaşık 15 saniye sonra "Sırada bekleyenler (bağlantı
  gelince kendiliğinden gider, yeniden gönderme): ..." özeti çıkar. Uçak modunu kapat: mesaj her
  öğrenciye bir kez gider. Aynı metni iki dakika içinde yeniden göndermeyi dene: "Bu mesaj az önce
  gönderildi. Aynı mesaj ikinci kez gönderilmedi." uyarısı çıkar.

## 9. Genel

- 9.1 5 temanın her birini seç. Yazılar ve düğmeler her temada okunur.
- 9.2 Uçak modunda uygulamayı aç. Çökmez; internet isteyen ekranlar anlaşılır bir mesaj verir.
- 9.3 Girişsiz kullan. My Tutor ve My Profile dışındaki her şey çalışır. Başlıktaki mesaj düğmesi
  rozetsizdir; düğme de "My Tutor" kartı da giriş ekranını açar.
- 9.4 Ana menünün başlığına küçük ekranlı bir telefonda bak: "ENGLISH MASTER" iki satırdır, üç
  düğme (mesaj, ayarlar, tema) ve profil resmi üst üste binmez, sağdan taşmaz. Kayıt, profil ve randevu formlarındaki
  seviye seçenekleri açık temalarda da okunur.
- 9.5 Telefonu yan çevir: ana menü, Voice Studio, Reading, Cinematic Mode, kelime ekranları ve
  Ayarlar dikey kalır. Uygulamayı telefon yan tutulurken aç: açıldıktan sonra dikeye döner.
- 9.6 Tablette ya da bölünmüş ekranda aç. Ekran dönebilir (bilinen sınır); düzenin kullanılabilir
  olup olmadığını not et.
- 9.7 Giriş yapmadan Ayarlar'ı aç. "Destek bilgisi" bölümünde Sürüm denenen sürümle aynıdır;
  Derleme "yayın", Hesap "giriş yok", Yapay zekâ anahtarı "var", Firebase "başlatıldı", Son hata
  "yok", Son yapay zekâ hatası "yok" yazar; Telefon dili ve Platform doludur. Uzak ayar satırı,
  Remote Config'te hiçbir değer değiştirilmemişken "yapay zekâ açık | model: derlemedeki | içerik
  adresi: varsayılan | duyuru: yok" yazar. Platform satırında ne yazdığını not et (Android sürümü
  anlaşılıyor mu).
- 9.8 Öğrenci hesabıyla girip Ayarlar'ı aç. Hesap satırı "o***@g***.com (öğrenci)" biçimindedir;
  e-postanın tamamı görünmez. Eğitmen hesabında "(eğitmen)" yazar. Uçak modunda aç: satır en geç
  3 saniyede "(rol okunamadı)" ile gelir, ekran donmaz.
- 9.9 "Kopyala"ya bas, bir mesajlaşma uygulamasına yapıştır. "English Master destek bilgisi"
  başlığı ve on satır gelir; içinde anahtar, şifre, açık e-posta ya da duyuru metni yoktur.
- 9.10 Bir hata yakalandıktan sonra Ayarlar → Destek bilgisi → Son hata satırında tarih, saat ve
  kısa özet görünür; uygulama kapatılıp açılınca da durur. Bir ekranda "Bu bölüm açılamadı" kutusu
  görürsen hangi ekranda çıktığını ve Destek bilgisi metnini bildir.
- 9.11 Uçak modunda Reading'de "Generate New Text"e dokun ve hata mesajını bekle. Uygulamayı
  kapatmadan Ayarlar → Destek bilgisi'ni aç: "Son yapay zekâ hatası" satırında tarih, saat ve kısa
  bir teknik ayrıntı görünür; anahtar ya da sohbet metni yoktur. Uygulamayı kapatıp aç: satır
  yeniden "yok" yazar (kayıt yalnızca uygulama açıkken tutulur).
- 9.12 Uygulamayı yeni kur ve giriş yapmadan aç: ana menüde karşılamanın altında "Giriş yap" kartı
  görünür; "Giriş yap ya da kayıt ol" giriş ekranını açar. Karttaki kapatma düğmesine dokun,
  uygulamayı kapatıp aç: kart geri gelmez.
- 9.13 Yeni bir öğrenci hesabıyla giriş yap (eğitmen seçmeden): "Eğitmenini seç" kartı görünür.
  Sistemde tek eğitmen varsa düğme "<ad> adlı eğitmeni seç" yazar ve o eğitmenin profilini açar;
  "Bu eğitmeni seç"ten sonra ana menüde kart kalkar. Birden çok eğitmen varsa düğme "Eğitmenleri
  gör" yazar ve eğitmen listesini açar.
- 9.14 Eğitmen hesabıyla giriş yap: "Eğitmen hesabın hazır" kartı görünür, ilerleme özeti kartı
  görünmez. "Tanıtımını yaz" Profilim'i açar. Kartı kapat: geri gelmez.
- 9.15 Giriş yapmış bir hesapla uygulamayı kapatıp aç: açılışta "Giriş yap" kartı bir an bile
  görünmez.
- 9.16 5 temanın her birinde ve küçük ekranlı telefonda ana menüye bak: ilk adım kartı ve ilerleme
  özeti kartı okunur, sarı-siyah taşma şeridi çıkmaz; "My Tutor" kartına ulaşmak için ne kadar
  kaydırmak gerektiğini not et.

## 10. Derleme ve dağıtım

Bu bölümü uygulamayı derleyip dağıtan kişi dener; adımların kurulumu [kurulum](kurulum.md) ve
[sürüm süreci](surum-sureci.md) dosyalarındadır.

- 10.1 Dört `ANDROID_` secret'ı girildikten sonraki ilk `main` derlemesinde Actions çalışmasının
  özetinde "APK kalici anahtarla imzalanacak. Sertifika SHA-256: ..." ve "APK kalici anahtarla
  imzali." notları çıkar. Sonraki derlemede parmak izi aynıdır.
- 10.2 Kalıcı imzalı ilk APK'yı kur (eski sürümü bir kez kaldırarak), bir favori ve bir randevu
  ekle. Sonraki derlemenin APK'sı kaldırmadan üzerine kurulur; favori ve randevu yerinde durur.
- 10.3 Secret'lar girilmeden önceki `main` derlemesi yeşil biter, özetinde "Imza anahtari eksik"
  uyarısı görünür ve APK yine `testerlar` grubuna gider.
- 10.4 `main`'e sıradan bir kod push'unda `sinif` grubundaki hesapta yeni kayıt çıkmaz; yalnızca
  `testerlar` grubunda çıkar.
- 10.5 Etiketten önceki son `main` derlemesinin Annotations bölümünde "Claude anahtari yok",
  "Imza anahtari eksik" ya da "Imza denetlenemedi" uyarısı yoktur; varsa etiket derlemesi aynı
  yerde durur. "Claude anahtari denenmedi" uyarısı varsa anahtar o derlemede denenmemiştir: etiket
  derlemesi anahtarı her zaman dener ve anahtar çalışmıyorsa durur.
- 10.6 Telefonda denenen `main` commit'ine sürüm etiketi atılınca ayrı bir çalışma başlar; "Surum
  Etiketini Denetle" adımı yeşildir. `sinif` grubundaki hesap App Tester'da sürümü ve sürüm notunu
  ("English Master v<sürüm>" ve CHANGELOG bölümünün ilk 4000 karakteri) görür; sürüm önceki kalıcı imzalı sürümün
  üzerine kurulur.
- 10.7 Herhangi bir yeni çalışmanın sayfasında "Artifacts" bölümünde APK yoktur.
- 10.8 `MainActivity.kt` değişen bir değişiklik `main`'e alındıktan sonraki çalışmada "Android APK
  Derle" adımı yeşildir. Pull request kontrolü APK derlemez; Kotlin kodundaki bir derleme hatası
  ilk kez burada görünür ve testerlara APK gitmez.

## 11. Uzaktan yönetim

Bu bölümü Firebase konsoluna erişimi olan kişi dener; parametreler ve ne işe yaradıkları
[kurulum](kurulum.md#uzaktan-yönetim-remote-config) dosyasındadır. Her değişiklikten sonra konsolda
"Publish changes"e bas. Değişiklik telefona hemen inmez: 15 dakika bekle, uygulamayı arka
plana alıp geri getir (kapatıp açmak da olur); görünmediyse 30 dakikaya kadar yeniden dene. 30
dakikada inmediyse hata sayılır. Telefonun o an gördüğü değerler Ayarlar → Destek bilgisi'ndeki
"Uzak ayar" satırında yazar (Ayarlar'ı her bakışta yeniden aç). Denemeler bitince bütün değerleri
eski hâline getir.

- 11.1 `duyuru` alanına "Cuma günü ders yok." yaz. Ana menüde başlığın altında şerit çıkar. Kapatma
  düğmesine dokun: şerit kalkar. Uygulamayı kapatıp aç: şerit yeniden çıkmaz.
- 11.2 Duyuru metnini değiştir: yeni duyuru şeritte çıkar. Alanı boşalt: şerit hiç çıkmaz.
- 11.3 300 karakterden uzun bir duyuru yaz. Şerit en çok iki satır yer tutar, metin "…" ile biter,
  ana menüde taşma olmaz. 5 temada da bak. Metne dokun: "Duyuru" penceresinde metnin ilk 200
  karakteri okunur, "TAMAM" kapatır. Kapatma düğmesi pencere açmadan şeridi kapatır. İki satıra
  kaç karakter sığdığını not et.
- 11.4 `ai_acik` değerini `false` yap. Reading'de "Yapay zekâ şu an geçici olarak kapalı. Daha
  sonra tekrar dene." çıkar; Voice Studio'da gönderilen mesajın yanıtı aynı cümleyle hata balonunda
  gelir. Nova Türkçe seçiliyken aynı cümleyi, İngilizce seçiliyken "AI is temporarily turned off
  right now. Try again later." yazar.
- 11.5 `ai_acik` değerini `true` yap. Reading, Voice Studio ve Nova yeniden çalışır.
- 11.6 `claude_model` alanına geçerli başka bir model adı yaz. Reading metni, değerlendirme, Voice
  Studio ve Nova çalışmaya devam eder. Alanı bilerek yanlış yaz ("yok-boyle-model"): yapay zekâ
  yine çalışır. Alanı boşalt.
- 11.7 `current_version` değerini telefondaki sürümden yeni bir numara yap. Ana menüde "Yeni Sürüm
  Hazır!" penceresi bir kez çıkar. "SONRA" de, uygulamayı arka plana alıp dön: pencere yeniden
  açılmaz. Uygulamayı kapatıp aç: yeniden çıkar. Eski ya da boş değerde pencere çıkmaz.
- 11.8 Uçak modunda uygulamayı aç. Ana menü hatasız ve beklemeden açılır; kapatılmamış son duyuru
  yerinde durur.
- 11.9 `icerik_adresi` alanına `http://` ile başlayan bir adres yaz. Değer yok sayılır; Word Vault,
  Word Match ve Cinematic Mode eskisi gibi açılır. Alanı boşalt.
- 11.10 İnternet açıkken tablodaki WORD sayfasını geçici olarak boşalt ve Word Vault'u aç. Eski
  kelimeler görünür, "Sunucudan kullanılabilir liste gelmedi. Son indirilen liste gösteriliyor."
  notu çıkar. Sayfayı geri al.
- 11.11 `icerik_adresi` alanına liste vermeyen bir `https://` adresi yaz (boş liste döndüren ya da
  var olmayan bir adres). Destek bilgisi'nde "içerik adresi: özel" yazınca Word Vault, Word Match
  ve Cinematic Mode'u aç: üçü de güncel listeyle ve notsuz açılır (liste varsayılan adresten
  gelir).
- 11.12 11.11'den sonra alanı boşalt. Uygulamayı kapatmadan, arka plana alıp dönerek bekle: Destek
  bilgisi'nde satır "içerik adresi: varsayılan"a döner, üç ekran eskisi gibi açılır.
- 11.13 `duyuru` metnini değiştir, 16 dakika bekle, uygulamayı kapatmadan arka plana alıp dön.
  Şerit yeni metni gösterir.
- 11.14 `current_version` değerini yükselt, 16 dakika sonra Voice Studio'da bir sohbet açıkken
  uygulamayı arka plana alıp dön. Pencere sohbetin üstünde açılmaz; ana menüye dönünce açılır.
- 11.15 Uçak modunda uygulamayı aç, interneti aç, uygulamayı arka plana alıp dön. Duyuru (ve
  yeni sürüm varsa güncelleme penceresi) uygulama kapatılmadan gelir.
- 11.16 `ai_acik` değerini `false` yap; telefona inince Reading'de "Generate New Text"e dokun ve
  uygulamayı kapatmadan Ayarlar → Destek bilgisi'ni aç. "Son yapay zekâ hatası" satırında zaman ve
  "Remote Config: ai_acik kapalı" yazar; "Uzak ayar" satırı "yapay zekâ kapalı" ile başlar. Değeri
  `true` yap.
- 11.17 Voice Studio'da mikrofon izni penceresinden ve bildirim perdesinden dönüşte beklenmedik bir
  pencere açılmadığına, ana menünün takılmadığına bak.

## 12. İlerleme kaydı

Uygulamanın çalışmayı kaydetmesi, ana menüdeki özet kartı ve eğitmenin öğrenci özetini görmesi.
Neyin kaydedildiği ve ne zaman gönderildiği [mimari](mimari.md#öğrenci-ilerleme-özeti)
dosyasındadır.

- 12.1 Hiç çalışılmamış (yeni kurulmuş) telefonda giriş yapmadan ana menüye bak: ilerleme özeti
  kartı yoktur. Word Vault'ta 3 kelimeyi yukarı kaydır, bir kelime testi bitir ve ana menüye dön:
  kart görünür, "Son 14 günde 1 gün çalıştın" ve "3 kelime · Test x/10" yazar, şeridin son çubuğu
  doludur. Uygulamayı kapatıp aç: kart aynı sayılarla durur.
- 12.2 Word Vault'ta daha önce yukarı kaydırdığın bir kelimeyi ("Refresh Cards"tan sonra) yeniden
  yukarı kaydır: kelime sayısı artmaz. Aşağı kaydırılan kelime sayılmaz.
- 12.3 Reading'de bir cümle oku ve puan al: dökümde "1 okuma" görünür; puan uygulamada
  hesaplandığı için ipucu alınamasa da okuma sayılır. Voice Studio'da yeni bir konuda iki mesaj yazıp yanıt al: "1 sohbet"
  görünür. Word Match'te bir masayı bitir: "1 eşleştirme" görünür.
- 12.4 Gece yarısından hemen önce ve hemen sonra birer etkinlik yap: şeritte iki ayrı gün dolar,
  yazı "2 gün çalıştın" olur.
- 12.5 5 temanın her birinde, küçük ekranlı telefonda ve telefonun yazı boyutu en büyükken karta
  bak: yazı ve şerit okunur, kart taşmaz.
- 12.6 **[KONSOL]** Öğrenci hesabıyla giriş yap, bir kelime testi bitir ve ana menüye dön. O
  hesabın belgesinde `ilerleme` haritası oluşur; `rol`, `ad`, `seviye` ve öteki alanlar değişmemiştir.
  Haritada yalnızca sayılar, puanlar, seviye, zaman ve gün listesi vardır; kelime, okunan metin ya
  da konuşma yoktur.
- 12.7 **[İKİ HESAP]** Öğrenci bir test bitirip ana menüye dönsün. Eğitmen panelde o öğrencinin
  kartına dokunsun: ad, seviye, "Az önce · Kelime testi", 14 günlük şerit, "Son 14 günde N gün
  çalıştı" ve beş modül kartı (Kelime testi, Word Vault, Word Match, Reading Lounge, Voice Studio)
  görünür. Ekran açıkken öğrenci bir etkinlik daha yapıp ana menüye dönsün: eğitmenin ekranı
  kendiliğinden güncellenir.
- 12.8 **[İKİ HESAP]** Öğrenci bir modülde çalışıp ana menüye dönmeden ana ekran tuşuyla uygulamadan
  çıksın: eğitmen tarafında son etkinlik güncellenir. Öğrenci modülden hiç çıkmadan çalışmayı
  sürdürsün: eğitmen tarafı en geç birkaç dakikada güncellenir.
- 12.9 **[İKİ HESAP]** Hiç çalışmamış (ya da eski sürümü kullanan) öğrencinin özetinde "Henüz
  etkinlik yok" ve uygulamayı güncellemesi gerekebileceğini söyleyen not görünür.
- 12.10 **[İKİ HESAP]** Eğitmen bir öğrencinin özet ekranını açık tutarken öğrenci eğitmeni
  bıraksın: ekranda "Güncel bilgi alınamadı; son bilinen özet gösteriliyor." ile başlayan not
  çıkar, ekran çökmez.
- 12.11 Aynı telefonda A öğrencisiyle çalış ve çıkış yap: ana menüdeki kart A'nın sayılarını
  göstermeyi sürdürmez. B öğrencisiyle giriş yap: kart B'nin kendi özetini gösterir (B yeniyse
  kart yoktur). A yeniden giriş yapınca kendi sayıları durur. **[KONSOL]** B'nin belgesine A'nın
  sayıları yazılmamıştır.
- 12.12 Yeni kurulmuş telefonda giriş yapmadan birkaç etkinlik yap, sonra kayıt ol: sayılar yeni
  hesaba geçer. Çıkış yap, girişsiz birkaç etkinlik daha yap, başka bir hesapla giriş yap: bu kez
  girişsiz sayılar o hesaba geçmez.
- 12.13 Uygulamanın verilerini temizle (ya da başka telefona kur) ve aynı öğrenci hesabıyla giriş
  yap: ana menüdeki kart birkaç saniye içinde eski sayılarla geri gelir; bir modüle girmek
  gerekmez.
- 12.14 Uçak modunda Word Vault'ta, kelime testinde ve Word Match'te çalış (liste önbellekten
  açılır): ekranlar takılmaz, kart telefonda güncellenir. Uçak modunu kapat ve bir etkinlik daha
  yapıp ana menüye dön. **[İKİ HESAP]** Eğitmen tarafında uçak modundaki çalışma da görünür.
- 12.15 Uçak modunda bir etkinlik yap ve Profilim'den çıkış yap: çıkış birkaç saniyeden uzun
  sürmez, uygulama takılmaz. İnterneti açıp aynı hesapla giriş yap: özet yerindedir.
- 12.16 Eğitmen hesabıyla bir kelime testi bitir: ana menüde ilerleme özeti kartı görünmez.
  **[KONSOL]** 3 dakika sonra eğitmenin belgesinde `ilerleme` alanı yoktur.
- 12.17 **[KONSOL]** Bir öğrenci hesabıyla çalış ve belgesinde `ilerleme` alanının oluştuğunu gör.
  Uygulama açıkken `rol` alanını `egitmen` yap: birkaç saniye içinde `ilerleme` alanı belgeden
  silinir. Bir modülde daha çalışıp 3 dakika bekle: alan yeniden oluşmaz. Denemeden sonra rolü geri
  al.
- 12.18 **[KONSOL]** Öğrenci hesabıyla hiçbir şey yapmadan uygulamayı birkaç kez açıp kapat:
  belgedeki `ilerleme.sonZaman` değişmez.

- 12.19 Günlük hedef: çalışılmış bir telefonda ana menüdeki ilerleme kartının son satırı "Bugün:
  0/10 kelime · 1 okuma ya da konuşma bekliyor" ile başlar (dün de çalışıldıysa sonunda "n günlük
  seri" yazar). Word Vault'ta 4 kartı yukarı kaydır ve bir testte 6 doğru yap: "10/10 kelime"
  olur. Reading'de bir cümle oku ya da Voice Studio'da bir tur konuş: satır "Bugünkü hedef tamam!"
  olur, simgesi ve zemini değişir. Beş temada da satır okunur; küçük ekranda taşmaz.
- 12.20 Ertesi gün ana menüye bak: satır "Bugün: 0/10 kelime" ile yeniden başlar ve "2 günlük
  seri" yazar (bugün çalışmasan da dünkü seri görünür). Bir gün hiç çalışmayıp sonraki gün bak:
  seri yazısı yoktur; bir etkinlikten sonra "1 günlük seri" olur.
- 12.21 **[İKİ HESAP]** Eğitmen, öğrencinin özetinde aktif gün satırının altında aynı hedef satırını
  ("Bugün: …" ya da "Bugünkü hedefi tamam: …") ve Reading kartında "Anlama soruları: 3 sorudan 2
  doğru" satırını görür.
- 12.22 **[KONSOL]** Çalıştıktan sonra öğrencinin belgesindeki `ilerleme` haritasında `gunKelime`,
  `gunOkuma`, `gunKonusma`, `seri`, `anlamaDogru` ve `anlamaToplam` alanları sayı olarak durur;
  haritada kelime, metin ya da sohbet içeriği yoktur.

## 13. "Eğitmenime gönder"

Düğmenin ekranlardaki yeri ve görünümü 1.18, 1.19, 3.37–3.39 ve 6.12–6.14 maddelerindedir; bu
bölüm gönderimin kendisini dener.

- 13.1 Giriş yapmadan, eğitmen seçmemiş öğrenci hesabıyla ve eğitmen hesabıyla: kelime testi
  sonucunda, Reading'de puanlanan kartta ve Voice Studio sohbetinde "Eğitmenime gönder" düğmesi hiç
  görünmez.
- 13.2 **[İKİ HESAP]** Kelime testini bitir ve "Eğitmenime gönder"e dokun: "Eğitmenine gönderilsin
  mi?" penceresi gidecek metni gösterir ("Kelime testi sonucum: 10 sorudan 8 doğru (%80). Seviye:
  B1." biçiminde). "Vazgeç" hiçbir şey göndermez. "Gönder"den sonra eğitmen mesajı o öğrencinin
  sohbetinde görür; panelde öğrencinin kartı okunmamış rozetiyle üste çıkar.
- 13.3 **[İKİ HESAP]** Reading'de puanlanan bir kartı gönder: eğitmene "Okuma puanım: 67/100. Metin:
  1. cümle. Seviye: A2." biçiminde bir mesaj gider (tam metin kartında "Metin: Tam metin."). Okunan
  metin, söylenenler ve "Teacher's Note" mesajda yoktur.
- 13.4 **[İKİ HESAP]** Voice Studio'da bir tur konuşup gönder: eğitmene "Voice Studio'da konuşma
  pratiği yaptım. Konu: <konu>. 1 tur konuştum. Seviye: A2." biçiminde bir mesaj gider; konuşulan
  cümleler mesajda yoktur.
- 13.5 Gönderilen sonucun düğmesi "Eğitmenine gönderildi" yazar ve aynı sonuç ikinci kez
  gönderilemez; yeni bir test, yeni bir puan ya da Voice Studio'da yeni bir tur yeniden
  gönderilebilir.
- 13.6 **[İKİ HESAP]** Uçak modunda gönder: "Bağlantı yavaş: mesaj sırada, bağlantı gelince
  eğitmenine gidecek." bildirimi çıkar; uçak modu kapanınca mesaj eğitmene bir kez ulaşır.
- 13.7 **[İKİ HESAP]** (aynı öğrenci hesabı ikinci bir telefonda da açıkken) Birinci telefonda
  Reading'de puan al; ikinci telefondan eğitmeni bırak ya da değiştir; birinci telefonda
  "Eğitmenime gönder"e dokun: "Gönderilemedi: eğitmenin değişmiş olabilir." ile başlayan uyarı
  çıkar, eski eğitmene mesaj gitmez.

## Hangi değişiklikte hangi bölüm

| Değişen yer | Denenecek bölümler |
|---|---|
| `lib/core/claude_servisi.dart` | 1, 2, 3, 9.11, 11.4–11.6, 11.16 |
| `lib/core/konusma_tanima.dart`, `lib/core/dikte.dart` | 1, 3 |
| `lib/screens/speaking_modulu.dart`, `lib/screens/speaking/`, `lib/core/konusma_istemi.dart`, `lib/core/konusma_kaydi.dart` | 3, 12.3, 12.19, 13.4 |
| `lib/screens/reading_modulu.dart`, `lib/core/okuma.dart` | 1, 12.3, 12.19, 12.21, 13.3 |
| `lib/services/ai_coach_system.dart` | 2 |
| `lib/screens/kelime_modulu.dart`, `lib/screens/kelime/`, `lib/screens/eslestirme_modulu.dart` | 6, 12.1–12.3, 12.19, 13.2 |
| `lib/core/tekrar.dart`, `lib/hesap/tekrar_servisi.dart` | 6.15–6.22, 2.7 |
| `lib/screens/reels_modulu.dart`, `lib/core/video_onbellek.dart` | 4, 5 |
| `lib/core/icerik_onbellek.dart` | 4.4, 4.5, 6.4–6.6, 11.9–11.12 |
| `lib/core/uzak_ayar.dart`, `lib/core/guncelleme.dart` | 11 |
| `lib/core/destek_bilgisi.dart`, `lib/screens/ayarlar_ekrani.dart` | 2.4, 9.7–9.11, 11.16 |
| `lib/main.dart` | 9.2, 9.5–9.7, 11.9, 11.11, 11.12 |
| `lib/hesap/`, `firestore.rules` | 7, 8, 12, 13 |
| `lib/core/ilerleme.dart`, `lib/hesap/ilerleme_servisi.dart`, `lib/hesap/ilerleme_ozeti.dart`, `lib/hesap/ogrenci_detay_ekrani.dart` | 12, 8.10, 8.12, 2.6–2.8 |
| `lib/hesap/sohbet_ekrani.dart`, `lib/hesap/sohbet/`, `lib/hesap/mesaj_servisi.dart` | 7.3–7.5, 7.7, 7.13–7.19, 8.8, 8.9, 8.14–8.16, 13 |
| `lib/hesap/toplu_mesaj.dart` | 8.14–8.16 |
| `lib/hesap/hocama_gonder.dart` | 13, 1.18, 1.19, 3.37–3.39, 6.12–6.14 |
| `lib/hesap/egitmen/`, `lib/hesap/egitmen_ekranlari.dart`, `lib/hesap/giris_ekrani.dart` | 7.19, 7.20, 8 |
| `lib/screens/ana_menu/` | 9.12–9.16, 12.1, 12.5, 12.11–12.13, 12.16 |
| `lib/core/seviye.dart` | 1.1, 2.1, 3.1, 7 |
| `lib/core/randevu.dart` | 8 |
| `android/app/build.gradle.kts`, `.github/workflows/flutter_build.yml` | 0.1, 10 |
| `android/app/src/main/kotlin/com/example/yeni_english/MainActivity.kt`, `lib/core/ekran_acik.dart` | 3.34–3.36, 10.8 |
| `lib/core/temalar.dart`, `lib/screens/ana_menu.dart` | 9 ve her modülün ilk maddesi; ana menü için ayrıca 11.1–11.3, 11.7, 11.13–11.15, 11.17, 12.7, 12.8, 12.17 |
| Sürüm çıkarken | Tamamı |
