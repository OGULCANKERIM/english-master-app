# English Master

Flutter ile yazılmış, yapay zekâ destekli İngilizce öğrenme uygulaması. Android'de çalışır;
testerlara ve sınıfa (hoca ve öğrenciler) Firebase App Distribution ile dağıtılır.

Sürüm geçmişi [CHANGELOG.md](CHANGELOG.md) dosyasında, bütün dokümanların dizini
[docs/README.md](docs/README.md) dosyasındadır.

## Özellikler

- **Word Vault** – seviye / harf / kelime türüne göre filtrelenen, kaydırmalı ve resimli kelime kartları, sesli okuma, quiz ve aralıklı tekrar edilen "Zorlandıklarım" destesi
- **Cinematic Mode** – dikey kaydırmalı kısa video kesitleri
- **Favorite Reels** – beğenilen videolar (cihazda kalıcı saklanır)
- **Voice Studio** – Claude destekli sesli konuşma pratiği: 3 karakter, konu kütüphanesi ve serbest konu, mesaj çevirisi, ipuçları, seans özeti ve kayıtlı sohbetler
- **Reading Lounge** – seviyeye göre üretilen metni sesli okuma, okuma doğruluğu puanı ve anlama soruları
- **Word Match** – İngilizce–Türkçe kelime eşleştirme oyunu
- **Nova** – ana menüde ve öğrenme modüllerinde (kelime, quiz, eşleştirme, okuma, konuşmada konu seçimi) öğrencinin çalışma kaydına bakıp bugün yapılacak adımı söyleyen yapay zekâ koçu
- **Temalar ve ayarlar** – 5 tema, sesli okuma perdesi ve hızı, Nova'nın dili, kopyalanabilir destek bilgisi (giriş gerektirmez)
- **My Tutor / My Profile** – e-posta ve şifreyle hesap, öğrenci ve eğitmen profilleri, eğitmen seçme

## Hesaplar ve eğitmenler

Kelime kartları, quiz, reels, favoriler, konuşma, okuma, eşleştirme ve ayarlar girişsiz kullanılır. "My Tutor" ve
"My Profile" kartları giriş ister (Firebase Authentication + Firestore, yalnızca Android).

- **Öğrenci:** kayıtta adını ve seviyesini (A1–C2) seçer, profilinde öğrenme hedefini girer; listeden bir eğitmen seçer, istediği
  zaman değiştirir veya bırakır.
- **Eğitmen:** tanıtım yazısı, uzmanlık alanları, konuştuğu diller ve müsait günlerini girer;
  panelinde kendisini seçen öğrencileri görür. Ayrıca kendi öğrencilerini ekleyip her birine haftalık
  bir speaking randevusu (gün ve saat) verebilir; bu liste yalnızca eğitmenin telefonunda saklanır.
- **Mesajlaşma:** öğrenci seçtiği eğitmenle, eğitmen de her öğrencisiyle birebir yazışır (yalnızca
  metin). Okunmamış mesaj ana menünün başlığındaki mesaj düğmesinde sayıyla, en üstteki "My Tutor"
  kartında (eğitmende "My Students") kırmızı noktayla görünür. Uygulama kapalıyken telefona
  bildirim gelmez. Öğrenci eğitmeni bırakırsa sohbet kapanır.
- Herkes öğrenci olarak kayıt olur. Kimin eğitmen olacağına uygulama sahibi karar verir
  ([nasıl yapılır](docs/kurulum.md#birini-eğitmen-yapmak)).

Profilde ad, seviye, hedef ve şifre değiştirilebilir. Profildeki seviye konuşma, okuma ve Nova
tarafından kullanılır; giriş yapılmamışsa telefonda kayıtlı son seviye, o da yoksa A2 kullanılır.
Eğitmen kendi deneme seviyesini Profilim'den seçer; bu seçim yalnızca o telefonda saklanır.

## Çalıştırma

Flutter 3.47.7 gerekir. API anahtarları koda yazılmaz, derleme sırasında verilir:

```bash
flutter pub get
flutter run --dart-define=ANTHROPIC_API_KEY=ANAHTARINIZ --dart-define=PIXABAY_API_KEY=PIXABAY_ANAHTARINIZ
```

- `ANTHROPIC_API_KEY` verilmezse konuşma, okuma ve Nova "Yapay zekâ bu sürümde bağlı değil"
  uyarısı gösterir; diğer modüller çalışır.
- `PIXABAY_API_KEY` isteğe bağlıdır (kelime kartlarındaki resimler için). Verilmezse kartlar
  resimsiz gösterilir.
- `--dart-define=CLAUDE_MODEL=claude-opus-5-5` ile model değiştirilebilir (varsayılan
  `claude-haiku-5-5`). Kurulu uygulamada model, yapay zekâyı açıp kapama, duyuru ve içerik adresi
  Firebase Remote Config'ten de yönetilir ([uzaktan yönetim](docs/kurulum.md#uzaktan-yönetim-remote-config)).

Firebase, GitHub Secrets ve tester kurulumu için [docs/kurulum.md](docs/kurulum.md) dosyasına bak.

## Test

```bash
flutter analyze
flutter test
```

Telefonda elle yapılan kontroller [docs/test-plani.md](docs/test-plani.md) dosyasındadır.

## Kod düzeni

```text
lib/
  main.dart      başlatma ve tema
  core/          Claude servisi, derleme ayarları, temalar, seviye, kalıcılık, içerik önbelleği,
                 uzaktan yönetim, destek bilgisi, güncelleme kontrolü
  services/      Nova koçu
  screens/       açılış, ana menü, ayarlar ve öğrenme modülleri
  hesap/         giriş, profil, eğitmenler, mesajlaşma, ilerleme özeti, randevular
test/            birim testleri
docs/            mimari, kurulum, sürüm süreci, test planı, karar kayıtları, yol haritası
```

Bütün yapay zekâ çağrıları `lib/core/claude_servisi.dart` üzerinden geçer. Veri modeli ve dış
servisler [docs/mimari.md](docs/mimari.md) dosyasında anlatılır.

## Derleme ve dağıtım

`main` dalına her kod push'unda GitHub Actions önce Claude anahtarını dener, sonra
`flutter analyze` ve `flutter test` çalıştırır, APK'yı derler ve Firebase App Distribution'daki
`testerlar` grubuna yükler. Yalnızca doküman değişen push'ta derleme çalışmaz; pull request'lerde
yalnızca analiz ve testler koşar. `v*` sürüm etiketi atılınca aynı adımlar çalışır ve APK `sinif`
grubuna (hoca ve öğrenciler) da gider. Yeni sürüm çıkarma ve geri alma adımları
[docs/surum-sureci.md](docs/surum-sureci.md) dosyasındadır.

## Katkı

Dal, commit ve pull request kuralları [CONTRIBUTING.md](CONTRIBUTING.md) dosyasındadır. Güvenlik
açığı bildirmek için [SECURITY.md](SECURITY.md) dosyasına bak.

## Lisans

Bu depoda henüz bir lisans dosyası yoktur; bütün hakları saklıdır.
