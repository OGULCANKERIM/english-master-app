# Sürüm süreci

Yeni bir sürümün önce testerlara, sonra sınıfa (hoca ve öğrencilere) nasıl ulaştığını ve sorun
çıkarsa nasıl geri alındığını anlatır.

## Kim neyi, ne zaman alır

| Ne yapılır | APK kime gider |
|---|---|
| `main` dalına doküman dışında dosya değiştiren push | Yalnızca `testerlar` grubuna |
| `v*` sürüm etiketi push'u (ör. `v1.2.0`) | `testerlar` ve `sinif` gruplarına (hoca ve öğrenciler) |
| Yalnızca doküman değişen push, pull request, elle başlatılan başka dal | Kimseye |
| Actions sayfasından elle başlatma, `main` ya da bir `v*` etiketi seçilerek | Seçilen dal ya da etiketin satırındaki gruplara |

Etiket atmak sınıfa dağıtım demektir: derleme biter bitmez hoca ve öğrenciler App Tester'da yeni
sürümü görür. Bu yüzden etiket ancak sürüm telefonda denendikten sonra atılır. Grupların nasıl
açıldığı [kurulum](kurulum.md#sınıfı-eklemek) dosyasındadır.

## Sürüm numarası

`BÜYÜK.KÜÇÜK.YAMA+DERLEME` biçimi kullanılır, ör. `1.1.1+3`.

| Parça | Ne zaman artar |
|---|---|
| BÜYÜK | Kullanıcının verisini ya da alışkanlığını bozan değişiklik |
| KÜÇÜK | Yeni özellik |
| YAMA | Yalnızca hata düzeltmesi (1.1.1 bu kuraldan önce çıktı ve yeni özellik de içerir) |
| DERLEME | Her sürümde bir artar; Android daha küçük sayılı APK'yı mevcut kurulumun üzerine kurmaz |

Denenmesi istenen her sürüm yeni bir numara alır; hatası düzeltilen sürüm aynı numarayla yeniden
çıkmaz. CI, sürüm numarası değişmese de `main`'e gelen her kod push'unda testerlara APK dağıtır, bu
yüzden testerların App Tester'ında aynı numaralı birden çok kayıt olabilir: geçerli olan en üstteki
kayıttır. Sınıf yalnızca etiketlenen sürümleri görür. Yalnızca doküman değişen push APK üretmez.

## Adımlar

1. **Sürümü yükselt.** `pubspec.yaml` içindeki `version` ile `lib/core/ayarlar.dart` içindeki
   `uygulamaSurumu` aynı sürüme çekilir; `version` satırındaki `+DERLEME` sayısı bir artırılır.
2. **Değişiklik günlüğünü kapat.** `CHANGELOG.md` içindeki "Yayımlanmamış" başlığı sürüm
   numarasına ve tarihe çevrilir (`## 1.2.0 – 2027-01-15` gibi), üstüne yeni boş bir
   "Yayımlanmamış" başlığı açılır. Sınıfın App Tester'da gördüğü sürüm notu bu bölümden alınır
   ve en çok 4000 karakterdir: bölüm daha uzunsa not sığan son maddede kesilir ve sonuna
   "(Not kısaltıldı.)" yazılır. Başlık sürüm numarasıyla başlamazsa nota yalnızca etiketin adı
   yazılır.
3. **Kuralları yayımla.** Bu sürümde `firestore.rules` değiştiyse kuralları APK'dan önce konsoldan
   yayımla ([kurulum](kurulum.md#firebase)). Yayımlanan kural, eski sürümü kullanan telefonları da
   o an bağlar. Değişiklik yalnızca ekleme ise (yeni koleksiyon, yeni alan, yeni izin) eski APK
   etkilenmez ve yeni APK ilk açılışından itibaren çalışır. Bir izni daraltan ya da kaldıran kural
   eski APK'yı bozar: onu bu adımda değil, herkes yeni sürüme geçtikten sonra yayımla.
4. **Gönder.** Değişiklik `main` dalına push edilir. CI bu dala gelen, doküman dışında dosya
   değiştiren her push'ta çalışır: analiz ve testleri çalıştırır, APK'yı derler, imzalar ve yalnızca
   `testerlar` grubuna dağıtır (pull request'te yalnızca analiz ve testler koşar). Sürüm
   yükseltmesi `pubspec.yaml` dosyasını değiştirdiği için her zaman derlenir. GitHub → Actions
   sayfasında çalışmanın yeşil olduğuna bak.
5. **Telefonda dene.** App Tester'dan yeni sürümü kur ve [test planını](test-plani.md) uygula.
   Sürüm eskisinin üzerine kurulur. "Uygulama yüklenmedi" hatası, telefondaki kurulumun başka bir
   anahtarla imzalandığını gösterir ([kalıcı imzaya geçiş](kurulum.md#kalıcı-imza-anahtarı)): eski sürümü
   kaldırıp yeniden kur ve çalışmanın özetinde imza uyarısı var mı bak.
   Bir madde geçmezse düzeltme yeni bir YAMA sürümüyle çıkar; aynı numara yeniden kullanılmaz.
6. **Etiketle: sınıfa dağıt.** Test geçtikten sonra telefonda denediğin derlemenin commit'ini
   etiketle. Etiketin adı `v` ile sürüm numarasıdır. Commit'i komutta açıkça yaz: yazılmazsa
   `git tag` o an üzerinde durduğun dalın ucunu etiketler, o da denenmemiş kod olabilir. Denenen
   commit'in kimliği Actions sayfasında, telefona kurduğun `main` derlemesinin satırında yazar.

   ```bash
   git tag -a v1.2.0 <denenen-commit> -m "1.2.0"
   git push origin v1.2.0
   ```

   Etiket push'u ayrı bir derleme başlatır: aynı kod yeniden derlenir, aynı anahtarla imzalanır ve
   `testerlar` ile `sinif` gruplarına sürüm notuyla dağıtılır. Actions sayfasında bu çalışmanın da
   yeşil olduğuna bak. Etiket derlemesi `main` derlemesinden katıdır; şu durumlarda durur ve sınıfa
   APK gitmez:

   - Etiketin adı `pubspec.yaml` içindeki sürümle aynı değil (`version: 1.2.0+5` için etiket
     `v1.2.0` olmalıdır).
   - Etiketlenen commit `main` dalında değil.
   - İmza secret'larından biri eksik ya da derlenen APK'nın imzası denetlenemiyor.
   - `ANTHROPIC_API_KEY` secret'ı tanımlı değil ya da anahtar çalışmıyor. Elle başlatırken
     `anahtar_denemesini_atla` seçeneği etikette geçersizdir; anahtar her zaman denenir.

   Derleme dağıtımdan önce durduysa sınıfa bir şey gitmemiştir. Neden secret ise secret'ı düzeltip
   aynı çalışmayı Actions sayfasından yeniden başlat. Neden etiketin kendisi ise (yanlış ad, yanlış
   commit) etiketi sil (`git push origin --delete v1.2.0`, `git tag -d v1.2.0`) ve doğrusunu at.
   Dağıtılan sürüm ise etiketi silmekle geri alınmaz; [geri alma](#geri-alma) adımlarını izle.
7. **Güncelleme penceresini aç.** Etiket derlemesi yeşil olduktan sonra Firebase konsolu → Remote
   Config → `current_version` değerini yeni sürüm numarası yap → Publish. Eski sürümü kullananlara
   güncelleme penceresi çıkar. Uzak sürüm uygulamadakinden yeni değilse pencere çıkmaz.

## Geri alma

Yeni sürümde ciddi bir hata çıktıysa:

1. Remote Config'te `current_version` değerini bir önceki sürüme geri çek. Güncelleme penceresi
   yeni kullanıcılara çıkmayı bırakır.
2. Hatalı değişikliği `git revert` ile geri al ve YAMA numarasını artırarak yeni sürüm çıkar.
   Android daha küçük derleme numaralı APK'yı mevcut kurulumun üzerine kurmaz; bu yüzden geri alma
   da ileriye doğru bir sürümdür. Hatalı sürüm sınıfa gittiyse düzeltme de sınıfa ancak yeni bir
   etiketle gider.
3. `firestore.rules` değiştiyse önceki kuralları konsoldan yeniden yayımla.
4. Ne olduğunu, kimin etkilendiğini ve tekrarını neyin önleyeceğini ilgili issue'ya yaz.

## Etiketten önce son kontrol

- [ ] `main` derlemesi yeşil ve çalışmanın özetinde imza uyarısı yok
- [ ] Test planının tamamı telefonda geçti
- [ ] `CHANGELOG.md` güncel, sürüm başlığı sürüm numarasıyla başlıyor
- [ ] `pubspec.yaml` ve `uygulamaSurumu` aynı, etiket aynı numarayı taşıyor
- [ ] Etiketlenecek commit `main` dalında ve telefonda denenen derlemenin commit'i
- [ ] Derleme numarası bir öncekinden büyük
- [ ] `firestore.rules` değiştiyse kurallar yayımlandı
- [ ] İlk sürüm etiketinden önce, bir kez: Claude anahtarı yenilendi ve eski Actions artifact'ları
      silindi ([karar 0005](kararlar/0005-kalici-imza-ve-iki-gruplu-dagitim.md#bir-kerelik-geçiş-işi))
