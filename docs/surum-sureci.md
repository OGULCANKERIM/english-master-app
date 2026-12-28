# Sürüm süreci

Yeni bir sürümün testerlara, sonra `main` dalına nasıl ulaştığını ve sorun çıkarsa nasıl geri
alındığını anlatır.

## Sürüm numarası

`BÜYÜK.KÜÇÜK.YAMA+DERLEME` biçimi kullanılır, ör. `1.1.1+3`.

| Parça | Ne zaman artar |
|---|---|
| BÜYÜK | Kullanıcının verisini ya da alışkanlığını bozan değişiklik |
| KÜÇÜK | Yeni özellik |
| YAMA | Yalnızca hata düzeltmesi (1.1.1 bu kuraldan önce çıktı ve yeni özellik de içerir) |
| DERLEME | Her sürümde bir artar; Android daha küçük sayılı APK'yı mevcut kurulumun üzerine kurmaz |

Denenmesi istenen her sürüm yeni bir numara alır; hatası düzeltilen sürüm aynı numarayla yeniden
çıkmaz. CI, sürüm numarası değişmese de `main`'e gelen her kod push'unda APK dağıtır, bu yüzden
App Tester'da aynı numaralı birden çok kayıt olabilir: geçerli olan en üstteki kayıttır. Yalnızca
doküman değişen push APK üretmez.

## Adımlar

1. **Sürümü yükselt.** `pubspec.yaml` içindeki `version` ile `lib/core/ayarlar.dart` içindeki
   `uygulamaSurumu` aynı sürüme çekilir; `version` satırındaki `+DERLEME` sayısı bir artırılır.
2. **Değişiklik günlüğünü kapat.** `CHANGELOG.md` içindeki "Yayımlanmamış" başlığı sürüm
   numarasına ve tarihe çevrilir, üstüne yeni boş bir "Yayımlanmamış" başlığı açılır.
3. **Gönder.** Değişiklik `main` dalına push edilir. CI
   bu dala gelen, doküman dışında dosya değiştiren her push'ta çalışır: analiz ve testleri çalıştırır,
   APK'yı derler ve `testerlar` grubuna dağıtır (pull request'te yalnızca analiz ve testler koşar).
   Sürüm yükseltmesi `pubspec.yaml` dosyasını değiştirdiği için her zaman derlenir. GitHub → Actions sayfasında çalışmanın yeşil olduğuna
   bak.
4. **Telefonda dene.** App Tester'dan yeni sürümü kur ve [test planını](test-plani.md) uygula.
   Kurulum "uygulama yüklenmedi" derse eski sürümü kaldırıp yeniden kur
   ([neden](test-plani.md#0-hazırlık)).
   Bir madde geçmezse düzeltme yeni bir YAMA sürümüyle çıkar; aynı numara yeniden kullanılmaz.
5. **Etiketle.** Test geçtikten sonra:

   ```bash
   git tag -a v1.1.1 -m "1.1.1"
   git push origin v1.1.1
   ```

6. **Güncelleme penceresini aç.** Firebase konsolu → Remote Config → `current_version` değerini
   yeni sürüm numarası yap → Publish. Eski sürümü kullananlara güncelleme penceresi çıkar. Uzak
   sürüm uygulamadakinden yeni değilse pencere çıkmaz.
7. **Kuralları yayımla.** Bu sürümde `firestore.rules` değiştiyse konsoldan yayımla
   ([kurulum](kurulum.md#firebase)).

## Geri alma

Yeni sürümde ciddi bir hata çıktıysa:

1. Remote Config'te `current_version` değerini bir önceki sürüme geri çek. Güncelleme penceresi
   yeni kullanıcılara çıkmayı bırakır.
2. Hatalı değişikliği `git revert` ile geri al ve YAMA numarasını artırarak yeni sürüm çıkar.
   Android daha küçük derleme numaralı APK'yı mevcut kurulumun üzerine kurmaz; bu yüzden geri alma
   da ileriye doğru bir sürümdür.
3. `firestore.rules` değiştiyse önceki kuralları konsoldan yeniden yayımla.
4. Ne olduğunu, kimin etkilendiğini ve tekrarını neyin önleyeceğini ilgili issue'ya yaz.

## Sürümden önce son kontrol

- [ ] CI yeşil
- [ ] Test planının tamamı telefonda geçti
- [ ] `CHANGELOG.md` güncel
- [ ] `pubspec.yaml` ve `uygulamaSurumu` aynı
- [ ] Derleme numarası bir öncekinden büyük
