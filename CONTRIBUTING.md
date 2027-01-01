# Katkı rehberi

Bu projede bir değişikliğin fikirden telefona nasıl ulaştığını anlatır. Tek kişi de çalışsa aynı
adımlar izlenir; amaç her değişikliğin izinin kalması ve bozuk sürümün testerlara gitmemesidir.

## Bir değişikliğin yolu

1. **İş kaydı aç.** GitHub'da bir issue aç (hata ya da özellik şablonu). Ne istendiği ve "bitti"
   sayılması için neyin görülmesi gerektiği yazılır.
2. **Büyük işse önce tasarım yaz.** Yeni bir modül, veri modeli değişikliği ya da dış servis
   ekleniyorsa `docs/superpowers/specs/` altına yeni, tarihli bir tasarım belgesi eklenir (oradaki
   eski belgeler değiştirilmez). Geri dönüşü zor
   bir seçim yapılıyorsa `docs/kararlar/` altına bir karar kaydı eklenir.
3. **Dal aç.** `main` dalından ayrıl. Dal adı türle başlar:
   - `ozellik/kisa-ad` yeni özellik
   - `duzeltme/kisa-ad` hata düzeltmesi
   - `bakim/kisa-ad` CI, bağımlılık, kodla birlikte giden doküman
4. **Küçük adımlarla ilerle.** Her commit tek bir şeyi yapar ve kendi başına derlenir.
5. **Yerelde kontrol et.** Aşağıdaki "Göndermeden önce" listesi temiz olmalı.
6. **Pull request aç ve birleştir.** Şablonu doldur, yerel kontrolün geçtiğini işaretle. CI pull
   request'te `flutter analyze` ve `flutter test` koşar (APK derlemez, dağıtmaz); kırmızıysa
   birleştirme.
7. **CI'yi izle.** Birleşen değişiklik `main`'e push olur; CI analiz ve testleri çalıştırır,
   APK'yı derler ve testerlara dağıtır. CI kırmızıysa testerlara sürüm gitmez; hemen düzelt.
8. **Telefonda dene.** Kullanıcıya görünen her değişiklik [test planındaki](docs/test-plani.md)
   ilgili maddelerle App Tester'a düşen sürümde denenir. Geçmeyen madde yeni bir düzeltmeyle kapanır.
9. **Sürüm çıkar.** Değişiklik sınıfa (hoca ve öğrencilere) gidecekse sürüm numarası gönderilmeden
   önce yükseltilir, deneme geçince `v*` etiketi atılır. Etiket APK'yı sınıfa dağıtır; adımlar
   [sürüm sürecindedir](docs/surum-sureci.md).

## Göndermeden önce

```bash
flutter pub get
flutter analyze
flutter test
```

- `flutter analyze` ve `flutter test` hatasız geçmeli. CI aynı iki komutu hem pull request'te hem
  `main`'e push'ta çalıştırır; hata varsa APK derlenmez.
- Birleştirmeden önce test dosyaları bir kez de tek tek koşulur (`flutter test test/main_test.dart`
  gibi; CI her dosyayı ayrı yükler), böylece bir dosyanın başka dosyanın kurduğu duruma yaslanması
  yakalanır.
- Yeni mantık (hesaplama, ayrıştırma, sıralama, kalıcılık) için `test/` altına birim testi ekle.
  Ekran kodundaki mantığı test edilebilsin diye `lib/core` altındaki saf fonksiyonlara taşı.
- Kullanıcıya görünen bir şey değiştiyse `CHANGELOG.md` dosyasında "Yayımlanmamış" başlığına bir
  satır ekle.
- Davranış, kurulum ya da komut değiştiyse ilgili dokümanı aynı pull request içinde güncelle.
- Yalnızca doküman (`**.md`, `docs/**`) değişen push `main`'de APK derletmez ve dağıtmaz; tek
  başına gönderilebilir. Doküman dışında tek bir dosya bile değiştiyse derleme çalışır.

## Commit mesajları

[Conventional Commits](https://www.conventionalcommits.org/tr/v1.0.0/) biçimi kullanılır:

```text
tür(kapsam): ne değişti, emir kipinde ve kısa

Gerekirse neden değiştiğini anlatan bir iki cümle.
```

| Tür | Ne zaman |
|---|---|
| `feat` | Kullanıcıya yeni bir yetenek |
| `fix` | Hata düzeltmesi |
| `docs` | Yalnızca doküman |
| `test` | Yalnızca test |
| `refactor` | Davranışı değiştirmeyen kod düzenlemesi |
| `ci` | Derleme ve dağıtım ayarı |
| `chore` | Bağımlılık, sürüm numarası, bakım |

Kapsam modülün ya da alanın adıdır: `speaking`, `reading`, `reels`, `kelime`, `nova`, `hesap`,
`mesaj`, `randevu`, `ana-menu`, `konusma` (konuşma tanıma), `android` (Android derleme ve imza
ayarı), `core`. Örnek: `fix(reels): geri kaydırınca video baştan yüklenmesin`.

20 Kasım 2026 ve öncesindeki commit'ler bu biçimi izlemez; geçmiş yeniden yazılmaz.

## Kod kuralları

- Adlar Türkçe yazılır (`dinlemeyiBitir`, `OgrenciKaydi`); kodda Türkçe karakter kullanılmaz.
- Yapay zekâ çağrısı yalnızca `lib/core/claude_servisi.dart` üzerinden yapılır. Ekranlar HTTP
  isteğini kendisi kurmaz.
- Anahtar, parola ya da token koda, `.env` dosyasına, asset'lere ve depoya yazılmaz
  ([güvenlik](SECURITY.md)).
- Ekran dosyası büyüyorsa mantığı `lib/core` altına, tekrar eden arayüzü ayrı bir widget'a taşı.
- `flutter analyze` uyarısı `// ignore` ile susturulmaz; nedeni düzeltilir.

## "Bitti" ne demek

Bir iş şu dördü sağlandığında biter:

- Birleşme sonrası CI yeşil.
- İlgili test planı maddeleri telefonda geçti.
- `CHANGELOG.md` ve etkilenen dokümanlar güncel.
- Issue kapatıldı; pull request açıldıysa ona bağlandı.

## Dallar

- `main` yayımlanan koddur. Doğrudan commit atılmaz; yalnızca pull request ile değişir.
- `main`'e alma kararını uygulama sahibi verir.
- Birleşen dallar silinir. Üç haftadan eski, birleşmemiş dal ya bitirilir ya kapatılır.
