# 0006 – Uzaktan yönetim Remote Config ile; gizli bilgi orada durmaz

Tarih: 2027-01-01 · Durum: Geçerli

## Durum ve sorun

Uygulama bir eğitmene ve öğrencilerine teslim edilecek ve aylarca geliştirici başında olmadan
kullanılacak. Bu sürede bazı şeyler uygulamanın dışında değişebilir: APK'ya derlenen model
kullanımdan kalkabilir, Claude anahtarı sızabilir ya da harcama beklenmedik biçimde artabilir,
kelime ve video listesini veren köprü kapanabilir, sınıfa bir haber vermek gerekebilir. Bunların
her biri için yeni APK derleyip herkese kurdurmak günler alır ve sahibin bilgisayar başında
olmasını ister. Uygulamanın kendi sunucusu yoktur ([mimari](../mimari.md)).

Remote Config zaten güncelleme penceresi için (`current_version`) kullanılıyordu.

## Seçenekler

- **Her değişiklikte yeni APK:** ek altyapı gerekmez, ama acil durumda (sızan anahtar) çok yavaştır
  ve eski sürümü güncellemeyen telefonlara ulaşmaz.
- **Kendi sunucumuz:** anahtar telefona hiç gitmez ve her şey anında değişir, ama barındırma ve
  bakım ister ([karar 0001](0001-claude-ve-anahtarlar.md) ile aynı gerekçeyle ertelendi).
- **Firebase Remote Config (seçildi):** zaten kurulu, ek sunucu istemez, sahibi değerleri Firebase
  konsolundan değiştirir. Değerler gizli değildir ve değişiklik anında yayılmaz.

## Karar

Uzaktan yönetilen değerler Remote Config'te durur ve yalnızca `lib/core/uzak_ayar.dart` içinde
okunur: `current_version`, `ai_acik`, `claude_model`, `duyuru`, `icerik_adresi`
([kurulum](../kurulum.md#uzaktan-yönetim-remote-config)).

Remote Config'e anahtar, parola ya da başka bir gizli bilgi yazılmaz. Oradaki değerleri uygulamayı
kuran herkes okuyabilir; Claude anahtarı derlemede verilmeye devam eder
([karar 0001](0001-claude-ve-anahtarlar.md)).

Uzaktan gelen hiçbir değer uygulamayı kullanılmaz hâle getirememelidir: her değer doğrulanır, bozuk
ya da boş değer koddaki varsayılana düşer, Remote Config'e ulaşılamazsa telefonda saklı son
değerler geçerli kalır.

## Sonuçları

- Sahibi yeni APK çıkarmadan yapay zekâyı kapatabilir, modeli ve içerik adresini değiştirebilir,
  duyuru gösterebilir.
- Değişiklik anında etkili değildir; telefona inmesi 30 dakikayı bulabilir
  ([mimari](../mimari.md#uzaktan-yönetim)). `ai_acik` bu yüzden sızan bir anahtar için asıl önlem
  değil, ilk adımdır: yalnızca uygulamanın kendi isteklerini durdurur, anahtarı ele geçireni
  durdurmaz ([güvenlik](../../SECURITY.md#bir-anahtar-sızarsa)).
- Remote Config'e yazılan her şey herkese açık sayılır; duyuruya kişisel bilgi yazılmaz.
- Konsola erişen kişi uygulamanın davranışını herkes için değiştirebilir; Firebase projesine kimin
  erişebildiği önem kazanır.
- Yanlış yazılan bir değer sessizce yok sayılır; sahibi değişikliğin etkisini telefonda denemelidir
  ([test planı](../test-plani.md#11-uzaktan-yönetim)).
- Herkese açık yayından önce çağrılar bir sunucudan geçirilirse ([yol haritası](../yol-haritasi.md))
  `ai_acik` ve `claude_model` o sunucuya taşınabilir; o gün bu kaydın yerini yeni bir kayıt alır.
