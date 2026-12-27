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
3. **Dal aç.** `main` dalından ayrıl ([geçiş dönemi](#dallar) bitene dek dal açılmaz, iş doğrudan
   `birlestirme` dalına gider). Dal adı türle başlar:
   - `ozellik/kisa-ad` yeni özellik
   - `duzeltme/kisa-ad` hata düzeltmesi
   - `bakim/kisa-ad` CI, bağımlılık, kodla birlikte giden doküman
4. **Küçük adımlarla ilerle.** Her commit tek bir şeyi yapar ve kendi başına derlenir.
5. **Yerelde kontrol et.** Aşağıdaki "Göndermeden önce" listesi temiz olmalı. CI pull request'te
   çalışmaz; birleşmeden önceki tek kontrol budur.
6. **Pull request aç ve birleştir.** Şablonu doldur, yerel kontrolün geçtiğini işaretle.
7. **CI'yi izle.** Birleşen değişiklik `main`'e push olur; CI analiz ve testleri çalıştırır,
   APK'yı derler ve testerlara dağıtır. CI kırmızıysa testerlara sürüm gitmez; hemen düzelt.
8. **Telefonda dene.** Kullanıcıya görünen her değişiklik [test planındaki](docs/test-plani.md)
   ilgili maddelerle App Tester'a düşen sürümde denenir. Geçmeyen madde yeni bir düzeltmeyle kapanır.
9. **Sürüm çıkar.** Değişiklik testerlara yeni bir sürüm olarak duyurulacaksa sürüm numarası
   gönderilmeden önce yükseltilir, deneme geçince etiket atılır; adımlar
   [sürüm sürecindedir](docs/surum-sureci.md).

## Göndermeden önce

```bash
flutter pub get
flutter analyze
flutter test
```

- `flutter analyze` ve `flutter test` hatasız geçmeli. CI aynı iki komutu çalıştırır; hata varsa
  APK derlenmez.
- Yeni mantık (hesaplama, ayrıştırma, sıralama, kalıcılık) için `test/` altına birim testi ekle.
  Ekran kodundaki mantığı test edilebilsin diye `lib/core` altındaki saf fonksiyonlara taşı.
- Kullanıcıya görünen bir şey değiştiyse `CHANGELOG.md` dosyasında "Yayımlanmamış" başlığına bir
  satır ekle.
- Davranış, kurulum ya da komut değiştiyse ilgili dokümanı aynı pull request içinde güncelle.
- Yalnızca doküman değişen bir işi tek başına gönderme; bir sonraki kod değişikliğiyle birlikte
  gönder. CI her push'ta APK dağıttığı için testerlara aynı numaralı boş bir sürüm gider
  ([yol haritası](docs/yol-haritasi.md)).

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

Kapsam modülün adıdır: `speaking`, `reading`, `reels`, `kelime`, `nova`, `hesap`, `mesaj`,
`randevu`, `core`. Örnek: `fix(reels): geri kaydırınca video baştan yüklenmesin`.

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
- **Geçiş dönemi:** `main` bugün 1.0.0'dadır; 1.1.x kodunun tamamı `birlestirme` dalındadır. Bu
  dal `main`'e alınana dek yeni iş doğrudan `birlestirme` dalına gider ve yukarıdaki dal ile pull
  request adımları uygulanmaz. `main`'e alma kararını uygulama sahibi verir.
- `birlestirme` `main`'e alındıktan sonra silinir, CI'daki özel izni kaldırılır ve bu rehberdeki
  akış başlar.
- Birleşen dallar silinir. Üç haftadan eski, birleşmemiş dal ya bitirilir ya kapatılır.
