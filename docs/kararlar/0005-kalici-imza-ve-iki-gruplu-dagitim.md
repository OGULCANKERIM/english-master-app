# 0005 – Kalıcı imza anahtarı ve iki gruplu dağıtım

Tarih: 2027-01-01 · Durum: Geçerli

## Durum ve sorun

Uygulama bir hocaya ve öğrencilerine teslim edilecek. Teslim öncesi denetimde
[0004](0004-apk-ci-da-derlenir.md) ile kurulan derleme hattında üç sorun bulundu:

- APK debug anahtarıyla imzalanıyordu ve CI her derlemede yeni bir debug anahtarı üretiyordu
  (iki APK'nın sertifikası karşılaştırılarak doğrulandı). Android farklı anahtarla imzalanmış
  sürümü mevcut kurulumun üzerine kurmaz: her güncelleme kaldırıp yeniden kurmak, yani telefondaki
  favorileri, kayıtlı sohbetleri ve hocanın randevu listesini silmek demekti.
- `main`'e giden her kod push'u tek grup olan `testerlar`'a dağıtılıyordu. Hoca ve öğrenciler aynı
  gruba eklenirse denenmemiş her değişiklik sınıfa da gider.
- APK ayrıca Actions artifact'ı olarak yükleniyordu. Depo herkese açık ve APK'nın içinde Claude
  anahtarı var; artifact'ı GitHub'a giriş yapan herkes indirebilir.

## Seçenekler

İmza:

- **Debug imzada kalmak:** iş yok, ama her güncelleme veri kaybı.
- **Depoya konan sabit bir debug keystore:** üzerine kurma sorunu çözülür, ama depo herkese açık
  olduğu için anahtarı herkes alır ve aynı imzayla sahte güncelleme üretebilir.
- **Sahibinin ürettiği kalıcı keystore, GitHub Secrets'ta (seçildi):** anahtar depoya girmez,
  her derleme aynı imzayı taşır.
- **Google Play uygulama imzalama:** mağaza yayını gerektirir; teslim kapsamında değil.

Dağıtım:

- **Tek grup:** basit, ama denenmemiş sürüm sınıfa gider.
- **İki grup, sınıfa elle dağıtım (konsoldan):** denetim sahibinde, ama her sürümde elle iş ve
  unutulma riski.
- **İki grup, sınıfa sürüm etiketiyle (seçildi):** sınıfa ne gittiği git geçmişinde etiket olarak
  kalır; `main` push'u eskisi gibi yalnızca testerlara gider.

## Karar

- `android/app/build.gradle.kts`, `android/key.properties` dosyası varsa sürüm derlemesini oradaki
  anahtarla imzalar; dosya yoksa (yerel derleme) debug imzaya düşer. Dosyayı CI dört secret'tan
  yazar: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
  `ANDROID_KEY_PASSWORD`. Anahtarı sahibi bir kez üretir ve yedekler
  ([kurulum](../kurulum.md#kalıcı-imza-anahtarı)).
- Secret eksikse `main` derlemesi uyarı verip debug imzayla sürer (değişiklik, secret'lar girilmeden
  `main`'e alınsa bile derlemeyi bozmaz); sürüm etiketi derlemesi durur, çünkü sınıfa debug imzalı
  APK gitmemelidir.
- `main` push'u yalnızca `testerlar` grubuna, `v*` sürüm etiketi `testerlar` ve `sinif` gruplarına
  dağıtılır ([sürüm süreci](../surum-sureci.md)).
- APK artık Actions artifact'ı olarak yüklenmez; tek kurulum yolu App Distribution'dır. Daha önce
  yüklenmiş artifact'lar bu kararla silinmez ([bir kerelik geçiş işi](#bir-kerelik-geçiş-işi)).

## Sonuçları

- Kalıcı anahtarla imzalanan ilk sürümde herkes son bir kez kaldırıp yeniden kurar. Sonraki
  sürümler üzerine kurulur ve telefondaki veri kalır.
- Keystore ya da parolası kaybolursa aynı imza bir daha üretilemez; herkes yeniden kaldırıp kurar.
  Yedek sahibinin sorumluluğundadır, GitHub secret'ı geri göstermez.
- Etiket atmak artık bir dağıtım eylemidir: yanlış atılan etiket sınıfa sürüm gönderir ve silmekle
  geri alınmaz.
- Etiket ayrı bir derleme başlatır; sınıfa giden APK, testerların denediği dosyanın kendisi değil,
  aynı commit'ten aynı anahtarla yeniden derlenmiş halidir.
- Elle başlatılan başka dalların derlemesi artık hiçbir yerden indirilemez; o derleme yalnızca
  kodun derlendiğini gösterir. Bu, iş akışının yeni hâlini taşıyan dallar için geçerlidir: GitHub iş
  akışını seçilen dal ya da etiketteki dosyadan çalıştırır
  ([bir kerelik geçiş işi](#bir-kerelik-geçiş-işi), 3. madde).
- Anahtar APK'nın içinde olduğu için artık öğrencilerin telefonunda da durur.
  [0001](0001-claude-ve-anahtarlar.md)'deki "yalnızca güvenilen testerlar" varsayımı sınıfı
  kapsayacak biçimde genişledi; güvence Anthropic Console'daki harcama sınırıdır
  ([güvenlik](../../SECURITY.md)).
- Mağaza yayını için gereken öteki işler (uygulama kimliği, Play imzalama) bu kararın dışındadır
  ([yol haritası](../yol-haritasi.md)).

### Bir kerelik geçiş işi

Bu karar yalnızca yeni artifact yüklenmesini durdurur; önceden yüklenenleri silmez. 1 Ocak 2027'de
depoda 16 APK artifact'ı duruyordu (adı `english-master-apk`; en yenisi 28 Aralık 2026 tarihli `main`
derlemesinden, GitHub onu 28 Mart 2027'ye kadar saklar). Depo herkese açık olduğu için GitHub'a giriş
yapan herkes bunları indirip içlerindeki Claude anahtarını çıkarabilir. Aşağıdaki işleri uygulama
sahibi elle yapar; CI bunları yapmaz. Üçü de bitmeden açık kapanmış sayılmaz:

1. **Claude anahtarını yenile.** Asıl çare budur: artifact'ı silmek, daha önce indirilmiş kopyayı
   geri almaz. Anthropic Console'da eski anahtarı iptal et, yenisini `ANTHROPIC_API_KEY` secret'ına
   gir ve `main`'de yeni bir derleme al ([güvenlik](../../SECURITY.md#bir-anahtar-sızarsa)). Yeni
   anahtarla ilk derlemeyi bu değişiklik `main`'e alındıktan sonra al: eski iş akışı yeni anahtarlı
   APK'yı da artifact olarak yükler. Eski anahtarla derlenmiş APK'larda yapay zekâ iptal anında
   durur; bu yüzden ilk `v*` etiketinden önce yap ki sınıfa eski anahtarlı APK hiç gitmesin.
2. **Eski artifact'ları sil.** GitHub → Actions → eski çalışmanın sayfası → "Artifacts" bölümündeki
   çöp kutusu; ya da depo klasöründe `gh api "repos/{owner}/{repo}/actions/artifacts"` ile kimlikleri
   listeleyip her biri için `gh api -X DELETE "repos/{owner}/{repo}/actions/artifacts/<id>"`.
   Silinmeyen artifact saklama süresi dolana kadar indirilebilir kalır.
3. **Eski iş akışını taşıyan dalları sil, eski etiketten derleme başlatma.** Bu değişiklik `main`'e
   alındıktan sonra da `bakim/buyuk-ekranlari-bol` ve `ozellik/gece-iyilestirmeleri` dalları ile
   `v1.1.2` etiketi artifact yükleyen eski iş akışı dosyasını taşır. Bunlardan biri seçilerek derleme
   elle başlatılırsa yeni anahtarı içeren APK yeniden herkese açık artifact olur. İki dal da
   `main`'e birleşmiştir: sil ([katkı rehberi](../../CONTRIBUTING.md#dallar)). `v1.1.2` etiketi
   yerinde kalır; ondan derleme elle başlatılmaz.
