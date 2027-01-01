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
- APK artık Actions artifact'ı olarak yüklenmez; tek kurulum yolu App Distribution'dır.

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
  kodun derlendiğini gösterir.
- Anahtar APK'nın içinde olduğu için artık öğrencilerin telefonunda da durur.
  [0001](0001-claude-ve-anahtarlar.md)'deki "yalnızca güvenilen testerlar" varsayımı sınıfı
  kapsayacak biçimde genişledi; güvence Anthropic Console'daki harcama sınırıdır
  ([güvenlik](../../SECURITY.md)).
- Mağaza yayını için gereken öteki işler (uygulama kimliği, Play imzalama) bu kararın dışındadır
  ([yol haritası](../yol-haritasi.md)).
