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
- `CHANGELOG.md` içindeki "Yayımlanmamış" başlığının, sürüm `main`'e alınmadan önce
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
| Kelime ve video listesi `opensheet.elk.sh` üzerinden geliyor | Denetimimizde olmayan ücretsiz bir servis; kapanırsa üç modül boş kalır |
| Video ve kelime içeriğinin kullanım hakkı belgelenmemiş | Ticari yayında telif sorunu çıkarabilir |
| Lisans dosyası yok | Kodun kimin olduğu ve nasıl kullanılabileceği belirsiz |
| Çökme ve kullanım kaydı yok | Kullanıcıda ne bozulduğunu göremiyoruz |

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
- Yapay zekâ yoğunken (429, 529) istek kendiliğinden yeniden denenmiyor.
- Randevular Firestore'a taşınmalı; öğrenci randevusunu görebilmeli.
- Reel adları içerikten üretilmiyor; kaynakta başlık yoksa "Reel 17" görünüyor.
- Sürüm etiketi artık sınıfa dağıtım tetikleyicisi ([sürüm süreci](surum-sureci.md)); eski sürümler
  (`v1.0.0`, `v1.1.0`) için geriye dönük etiket atılmaz.
- Actions'taki `actions/checkout` ve `actions/setup-java` eski ana sürümde; dağıtım `FIREBASE_TOKEN`
  ile yapılıyor, servis hesabına geçilmeli.
- iOS ve web için Firebase ayarı yok.
- Telefona bildirim yok (Blaze planı gerektirir).
