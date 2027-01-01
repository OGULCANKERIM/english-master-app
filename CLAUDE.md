# English Master

Flutter ile yazılmış İngilizce öğrenme uygulaması (paket adı `yeni_english`). Kullanıcıyla Türkçe konuş.

## Durum

- Yayımlanan kod `main` dalındadır. Yeni iş `main`'den açılan kısa bir dalda yapılır; dal adları ve akış `CONTRIBUTING.md` içindedir.
- Bu dosya başka bir dokümanla çelişirse bu dosya geçerlidir; çelişen dokümanı düzelt.
- `main` dalına dokunma: birleştirme ve `main`'e gönderme yalnızca kullanıcı açıkça "main'e al" derse yapılır.
- `v*` sürüm etiketi atma ve gönderme: etiket APK'yı hocaya ve öğrencilere (`sinif` grubu) dağıtır ve silmekle geri alınmaz. Yalnızca kullanıcı açıkça isterse yapılır.
- Sürüm `pubspec.yaml` içinde ve `lib/core/ayarlar.dart` içindeki `uygulamaSurumu` sabitinde tutulur; ikisini birlikte güncelle.

## Komutlar

- `flutter analyze` ve `flutter test` her değişiklikten sonra temiz geçmeli.
- Web önizlemesi: `flutter build web --release`, sonra `build/web` klasörünü sun. Bu önizlemede Claude anahtarı ve Firebase web ayarı yoktur; yapay zekâ, giriş ve Eğitmen Paneli çalışmaz.
- APK bu bilgisayarda derlenemez (kurulu JDK 25, proje 17 ister). APK'yı GitHub Actions derler: `main` dalına yapılan, doküman dışında dosya değiştiren her push `.github/workflows/flutter_build.yml` ile derlenir ve Firebase App Distribution'daki `testerlar` grubuna yüklenir. Kullanıcı telefonda App Tester ile kurar. Yalnızca `**.md` ve `docs/**` değişen push'ta derleme ve dağıtım çalışmaz. `v*` sürüm etiketi push'u da derlenir ve APK'yı `testerlar` ile `sinif` gruplarına dağıtır; etiketin adı `pubspec.yaml` sürümüyle aynı ve commit'i `main`'de değilse derleme durur. Akış `docs/surum-sureci.md` içindedir.
- APK, GitHub Secrets'taki kalıcı anahtarla imzalanır (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Secret'lar yoksa `main` derlemesi uyarı verip debug imzayla sürer, etiket derlemesi durur. Anahtarı yalnızca kullanıcı üretir; kurulum `docs/kurulum.md` içindedir.
- APK, Actions artifact'ı olarak yüklenmez (depo herkese açık, APK'nın içinde Claude anahtarı var); artifact yükleyen adım ekleme.
- Pull request'lerde `.github/workflows/pr_kontrol.yml` yalnızca `flutter analyze` ve `flutter test` koşar; APK derlemez, dağıtmaz ve secret kullanmaz.

## Anahtarlar

- Koda, `.env` dosyasına, asset'lere ya da depoya hiçbir anahtar yazma.
- Claude anahtarı GitHub Secrets içindeki `ANTHROPIC_API_KEY` değeridir ve derlemeye `--dart-define` ile geçer. `PIXABAY_API_KEY` isteğe bağlıdır.
- Derleme, `.github/claude_dene.py` ile anahtarı gerçek isteklerle dener; anahtar yoksa `main` derlemesi uyarı verip devam eder, sürüm etiketi (`v*`) derlemesi durur; anahtar var ama istek başarısızsa her derleme durur.
- Keystore dosyasını, parolasını ya da base64 metnini üretme, okuma, sohbete ya da depoya yazma.

## Yapı

- Klasörler, veri modeli ve dış servisler `docs/mimari.md` dosyasındadır.
- Tüm yapay zekâ çağrıları `lib/core/claude_servisi.dart` üzerinden Claude Messages API'ye gider.

## Dokümanlar

- Dizin `docs/README.md` dosyasındadır. Bir bilgi tek dosyada durur; tekrar yazma, bağlantı ver.
- Kullanıcıya görünen her değişiklikte `CHANGELOG.md` içindeki "Yayımlanmamış" başlığına satır ekle.
- Davranış, kurulum ya da komut değişirse ilgili dokümanı aynı değişiklikte güncelle.
- Geri dönüşü zor bir seçim yaparsan `docs/kararlar/` altına karar kaydı ekle.
- Commit mesajları `CONTRIBUTING.md` içindeki Conventional Commits biçimini izler.
- `docs/superpowers/` altındaki var olan dosyalar tarihsel kayıttır, güncelleme. Yeni bir tasarım belgesi oraya yeni dosya olarak eklenir.
- `main`'e giden ve doküman dışında dosya değiştiren her push App Tester'a yeni bir APK düşürür. Yalnızca doküman (`**.md`, `docs/**`) değişen push APK üretmez; yine de `main`'e ancak kullanıcı "main'e al" derse gider.

## Bilinmesi gerekenler

- Eğitmenin speaking randevuları yalnızca telefonda saklanır (SharedPreferences). `firestore.rules` alt koleksiyona izin vermiyor ve kurallar buradan yayınlanamıyor.
- `pubspec.yaml` CRLF satır sonlarıyla tutulur. `sed -i` satır sonlarını bozar; sonrasında `unix2dos pubspec.yaml` çalıştır ve `git -c core.autocrlf=false add pubspec.yaml` ile ekle.
- Bu ortamda bash aracı çoğu zaman github.com'a ulaşamaz; `git push` için PowerShell kullan.
- GitHub REST API'sini kimliksiz sorgularken saatte 60 istek sınırı var; derleme durumunu sık yoklama.
- Remote Config'e anahtar ya da parola yazılmaz; değerler `lib/core/uzak_ayar.dart` içinde okunur.
- Bu ortamda Write/Edit sonrası bir kanca Dart dosyasını `dart format` ile yeniden yazar; uzun satırlı mevcut dosyaları betikle (Bash) düzenle.
