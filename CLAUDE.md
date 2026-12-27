# English Master

Flutter ile yazılmış İngilizce öğrenme uygulaması (paket adı `yeni_english`). Kullanıcıyla Türkçe konuş.

## Durum

- Çalışma dalı `birlestirme`. İki eski proje bu dalda birleştirildi; `main`'e alınana dek yeni iş doğrudan bu dala gider. `CONTRIBUTING.md` içindeki dal ve pull request akışı ondan sonra başlar.
- Bu dosya başka bir dokümanla çelişirse bu dosya geçerlidir; çelişen dokümanı düzelt.
- `main` dalına dokunma: birleştirme ve `main`'e gönderme yalnızca kullanıcı açıkça "main'e al" derse yapılır.
- Sürüm `pubspec.yaml` içinde ve `lib/core/ayarlar.dart` içindeki `uygulamaSurumu` sabitinde tutulur; ikisini birlikte güncelle.

## Komutlar

- `flutter analyze` ve `flutter test` her değişiklikten sonra temiz geçmeli.
- Web önizlemesi: `flutter build web --release`, sonra `build/web` klasörünü sun. Bu önizlemede Claude anahtarı ve Firebase web ayarı yoktur; yapay zekâ, giriş ve Eğitmen Paneli çalışmaz.
- APK bu bilgisayarda derlenemez (kurulu JDK 25, proje 17 ister). APK'yı GitHub Actions derler: `birlestirme` ya da `main` dalına yapılan her push (pull request değil) `.github/workflows/flutter_build.yml` ile derlenir ve Firebase App Distribution'daki `testerlar` grubuna yüklenir. Kullanıcı telefonda App Tester ile kurar.

## Anahtarlar

- Koda, `.env` dosyasına, asset'lere ya da depoya hiçbir anahtar yazma.
- Claude anahtarı GitHub Secrets içindeki `ANTHROPIC_API_KEY` değeridir ve derlemeye `--dart-define` ile geçer. `PIXABAY_API_KEY` isteğe bağlıdır.
- Derleme, `.github/claude_dene.py` ile anahtarı gerçek isteklerle dener; anahtar yoksa uyarı verip devam eder, anahtar var ama istek başarısızsa durur.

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
- Her push App Tester'a yeni bir APK düşürür. Yalnızca doküman değişikliğini tek başına gönderme; bir sonraki kod değişikliğiyle birlikte gönder ya da kullanıcıya sor.

## Bilinmesi gerekenler

- Eğitmenin speaking randevuları yalnızca telefonda saklanır (SharedPreferences). `firestore.rules` alt koleksiyona izin vermiyor ve kurallar buradan yayınlanamıyor.
- `pubspec.yaml` CRLF satır sonlarıyla tutulur. `sed -i` satır sonlarını bozar; sonrasında `unix2dos pubspec.yaml` çalıştır ve `git -c core.autocrlf=false add pubspec.yaml` ile ekle.
- Bu ortamda bash aracı çoğu zaman github.com'a ulaşamaz; `git push` için PowerShell kullan.
- GitHub REST API'sini kimliksiz sorgularken saatte 60 istek sınırı var; derleme durumunu sık yoklama.
