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

## 1. Reading Lounge

- 1.1 Bir metin iste. Birkaç saniyede seviyene uygun İngilizce bir metin gelir.
- 1.2 Bir cümlenin mikrofonuna bas, cümleyi oku ve sus. Birkaç saniye içinde puan ve geri bildirim
  gelir. Mikrofon izni ekran açılırken değil, bu ilk dokunuşta sorulur.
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
- 1.16 Bir cümle oku ve değerlendir: puan ve geri bildirim eskisi gibi gelir, "Yapay zekânın yanıtı
  yarıda kesildi" mesajı çıkmaz. Çıkarsa hangi işlemde çıktığını bildir (yanıt sınırı dar kalmış
  demektir).
- 1.17 İnterneti kapatıp "Generate New Text"e dokun. Birkaç saniye sonra (uygulama isteği iki kez
  yeniden dener) "Bağlantı kurulamadı. İnternet bağlantını kontrol edip tekrar dene." çıkar ve
  düğme yeniden dokunulabilir olur.

## 2. Nova

- 2.1 Ana menüde ya da bir öğrenme modülünde sağ alttaki düğmeye bas (Voice Studio'da yalnızca
  konu seçim ekranında, Cinematic Mode'da hiç yoktur). Bulunduğun ekrana uygun kısa bir tavsiye yazar.
- 2.2 Tekrar bas. Tavsiye bir öncekinin aynısı değildir.
- 2.3 Tavsiye baştan sona Türkçedir; araya İngilizce cümle ya da ünlem karışmaz.
- 2.4 Ayarlar → "Nova's Language" altında "English" seç, Nova'ya yeniden bas. Tavsiye baştan sona
  İngilizcedir. Uygulamayı kapatıp aç: seçim durur. Sonra "Türkçe"ye geri al.
- 2.5 Uçak modunda Nova'ya bas. Seçili dilde kısa bir yedek cümle yazar; ham hata metni ya da
  öteki dilde bir cümle çıkmaz.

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

## 7. Hesap ve eğitmen

- 7.1 Yeni bir hesapla kayıt ol: ad alanının altında A1–C2 seviye seçenekleri görünür, A2 seçili
  gelir. B1 seç ve hesabı oluştur; Profilim'de seviye B1 görünür. Çıkış yapıp yeniden gir.
- 7.2 Profilde ad, seviye ve hedefi değiştir. Değişiklik kalır. Seviyeyi C2 yapıp uygulamayı
  kapatıp aç: C2 seçili kalır, Reading ve Voice Studio C2 ile açılır.
- 7.3 Öğrenci olarak bir eğitmen seç, mesaj yaz.
- 7.4 Eğitmen hesabıyla gir. Mesaj görünür, okunmamış işareti çıkar; yanıt yaz.
- 7.5 Öğrenci eğitmeni bıraksın. Sohbete artık yazılamaz.
- 7.6 B1 seçerek kayıt olan öğrenci bir eğitmen seçsin. Eğitmen panelinde o öğrencinin kartında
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

## 8. Eğitmen Paneli: speaking randevuları

- 8.1 Uygulamanın yeni kurulduğu bir telefonda paneli aç. Randevu bölümü boştur; "Elif Kaya" ve
  "Can Demir" adlı örnek öğrenciler çıkmaz. Öğrenci ekledikçe liste bir sonraki randevuya göre
  sıralanır. Eski sürümde paneli açmış bir telefonda güncellemeden sonra dokunulmamış örnek
  kayıtlar kalkar, eğitmenin eklediği ya da düzenlediği kayıtlar yerinde durur.
- 8.2 Bir öğrenci ekle, birinin gününü ve saatini değiştir, birini sil.
- 8.3 Uygulamayı kapatıp aç. Değişiklikler yerinde durur.
- 8.4 Bölüm görünmüyorsa hesabın rolü `egitmen` değildir ([kurulum](kurulum.md#birini-eğitmen-yapmak)).
- 8.5 "Öğrenci ekle" formunu 5 temanın her birinde aç. Seviye ve gün seçenekleri her temada
  okunur; seçili olan mor dolgulu ve onay işaretlidir. C2 seçip kaydet: kartta "Seviye: C2" yazar.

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

## Hangi değişiklikte hangi bölüm

| Değişen yer | Denenecek bölümler |
|---|---|
| `lib/core/claude_servisi.dart` | 1, 2, 3, 9.11, 11.4–11.6, 11.16 |
| `lib/core/konusma_tanima.dart`, `lib/core/dikte.dart` | 1, 3 |
| `lib/screens/speaking_modulu.dart`, `lib/screens/speaking/`, `lib/core/konusma_istemi.dart`, `lib/core/konusma_kaydi.dart` | 3 |
| `lib/screens/reading_modulu.dart` | 1 |
| `lib/services/ai_coach_system.dart` | 2 |
| `lib/screens/kelime_modulu.dart`, `lib/screens/kelime/`, `lib/screens/eslestirme_modulu.dart` | 6 |
| `lib/screens/reels_modulu.dart`, `lib/core/video_onbellek.dart` | 4, 5 |
| `lib/core/icerik_onbellek.dart` | 4.4, 4.5, 6.4–6.6, 11.9–11.12 |
| `lib/core/uzak_ayar.dart`, `lib/core/guncelleme.dart` | 11 |
| `lib/core/destek_bilgisi.dart`, `lib/screens/ayarlar_ekrani.dart` | 2.4, 9.7–9.11, 11.16 |
| `lib/main.dart` | 9.2, 9.5–9.7, 11.9, 11.11, 11.12 |
| `lib/hesap/`, `firestore.rules` | 7, 8 |
| `lib/core/seviye.dart` | 1.1, 3.1, 7 |
| `lib/core/randevu.dart` | 8 |
| `android/app/build.gradle.kts`, `.github/workflows/flutter_build.yml` | 0.1, 10 |
| `android/app/src/main/kotlin/com/example/yeni_english/MainActivity.kt`, `lib/core/ekran_acik.dart` | 3.34–3.36, 10.8 |
| `lib/core/temalar.dart`, `lib/screens/ana_menu.dart` | 9 ve her modülün ilk maddesi; ana menü için ayrıca 11.1–11.3, 11.7, 11.13–11.15, 11.17 |
| Sürüm çıkarken | Tamamı |
