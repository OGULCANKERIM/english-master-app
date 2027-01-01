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
  ekranındaki menü simgesine bas: sohbet kayıtlı sohbetler listesindedir; aç ve devam et. (Sohbet,
  Voice Studio'dan çıkınca ya da yeni sohbet başlayınca kendiliğinden saklanır; sohbet
  ekranındaki geri oku tek başına saklamaz.)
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

## 4. Cinematic Mode

- 4.1 10–15 videoyu arka arkaya kaydır. Geçişlerde donma ya da uzun siyah ekran olmaz.
- 4.2 Geri kaydır. Az önce izlenen video hemen başlar.
- 4.3 İnterneti kapatıp bir sonraki videoya geç. "Tekrar dene" düğmesi çıkar; interneti açıp
  basınca video oynar.

## 5. Favoriler

- 5.1 Birkaç reeli çift dokunarak beğen ve ana menüdeki "Favorite Reels" kartını aç. Her birinde önizleme resmi ve ad vardır.
- 5.2 Birini yeniden adlandır, uygulamayı kapatıp aç. Ad yerinde durur.
- 5.3 Birini sil. Listeden kalkar.

## 6. Kelime modülleri

- 6.1 Word Vault'u aç. Kartlar seviye, harf ve türe göre süzülür; sesli okuma çalışır.
- 6.2 Quiz'i bitir. Sonuç ekranı gelir.
- 6.3 Word Match'te bir tur oyna. Doğru eşleşmeler kapanır, tur biter.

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

## Hangi değişiklikte hangi bölüm

| Değişen yer | Denenecek bölümler |
|---|---|
| `lib/core/claude_servisi.dart` | 1, 2, 3 |
| `lib/core/konusma_tanima.dart`, `lib/core/dikte.dart` | 1, 3 |
| `lib/screens/speaking_modulu.dart`, `lib/screens/speaking/`, `lib/core/konusma_istemi.dart`, `lib/core/konusma_kaydi.dart` | 3 |
| `lib/screens/reading_modulu.dart` | 1 |
| `lib/services/ai_coach_system.dart` | 2 |
| `lib/screens/kelime_modulu.dart`, `lib/screens/eslestirme_modulu.dart` | 6 |
| `lib/screens/reels_modulu.dart`, `lib/core/video_onbellek.dart` | 4, 5 |
| `lib/hesap/`, `firestore.rules` | 7, 8 |
| `lib/core/seviye.dart` | 1.1, 3.1, 7 |
| `lib/core/randevu.dart` | 8 |
| `android/app/build.gradle.kts`, `.github/workflows/flutter_build.yml` | 0.1, 10 |
| `lib/core/temalar.dart`, `lib/screens/ana_menu.dart` | 9 ve her modülün ilk maddesi |
| Sürüm çıkarken | Tamamı |
