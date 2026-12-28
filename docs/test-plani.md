# Test planı

Her sürümden önce telefonda elle yapılan kontroller. Otomatik testler (`flutter test`) mantığı
dener; bu liste mikrofonu, sesi, videoyu ve gerçek yapay zekâ yanıtlarını dener.

Sonucu madde numarasıyla bildir: "3.2 mikrofon ikinci cümlede kesiliyor". Ekran görüntüsü ekle.

## 0. Hazırlık

- 0.1 App Tester'da en üstteki kaydı kur. Kurulum "uygulama yüklenmedi" derse eski sürümü kaldırıp
  yeniden kur: APK'lar kalıcı bir yayın anahtarıyla imzalanmadığı için yeni sürüm eskisinin üzerine
  kurulmayabilir. Kaldırınca telefondaki favoriler, kayıtlı sohbetler ve randevular silinir.
- 0.2 App Tester'daki kaydın sürüm numarası, denenecek sürümle aynı olmalı. 1.1.1'den sonraki
  sürümlerde numara Ayarlar ekranının en altında da yazar.

## 1. Reading Lounge

- 1.1 Bir metin iste. Birkaç saniyede seviyene uygun İngilizce bir metin gelir.
- 1.2 Metni sesli oku. Sonunda puan ve geri bildirim gelir.
- 1.3 "Yapay zekâ bu sürümde bağlı değil" mesajı ya da boş ekran çıkmaz.

## 2. Nova

- 2.1 Ana menüde ya da bir öğrenme modülünde sağ alttaki düğmeye bas (Voice Studio'da yalnızca
  konu seçim ekranında, Cinematic Mode'da hiç yoktur). Bulunduğun ekrana uygun kısa bir tavsiye yazar.
- 2.2 Tekrar bas. Tavsiye bir öncekinin aynısı değildir.
- 2.3 Tavsiye baştan sona Türkçedir; araya İngilizce cümle ya da ünlem karışmaz.
- 2.4 Ayarlar → "Nova's Language" altında "English" seç, Nova'ya yeniden bas. Tavsiye baştan sona
  İngilizcedir. Uygulamayı kapatıp aç: seçim durur. Sonra "Türkçe"ye geri al.

## 3. Voice Studio

- 3.1 Mikrofona bas, bir iki cümle söyle. Ses dalgası oynar, sözlerin yazı kutusuna düşer.
- 3.2 Cümle arasında kısa dur. Dinleme kesilmez, yazılanlar silinmez.
- 3.3 Yaklaşık 3 saniye sus. Mesaj kendiliğinden gönderilir ve karakter yanıt verir.
- 3.4 Otomatik göndermeyi kapat, tekrar konuş. Yazı kutuda bekler; gönder'e basınca gider.
- 3.5 Klavyeyle bir mesaj yaz ve gönder.
- 3.6 Bir mesajın çevirisini iste. Türkçe çeviri gelir.
- 3.7 İpucu iste. Söyleyebileceğin örnek cümleler gelir.
- 3.8 En az bir yanıt aldıktan sonra Voice Studio'dan ana menüye çık ve yeniden gir. Konu
  ekranındaki menü simgesine bas: sohbet kayıtlı sohbetler listesindedir; aç ve devam et. (Sohbet,
  Voice Studio'dan çıkınca ya da yeni sohbet başlayınca kendiliğinden saklanır; sohbet
  ekranındaki geri oku tek başına saklamaz.)
- 3.9 Sohbet açıkken telefonun geri tuşuna bas. Ana menüye değil, konu ekranına dönersin.

## 4. Cinematic Mode

- 4.1 10–15 videoyu arka arkaya kaydır. Geçişlerde donma ya da uzun siyah ekran olmaz.
- 4.2 Geri kaydır. Az önce izlenen video hemen başlar.
- 4.3 İnterneti kapatıp bir sonraki videoya geç. "Tekrar dene" düğmesi çıkar; interneti açıp
  basınca video oynar.

## 5. Favoriler

- 5.1 Birkaç reeli çift dokunarak beğen ve ana menüdeki "Favorite Reels" kartını aç. Her birinde önizleme resmi ve ad vardır.
- 5.2 Birini yeniden adlandır, uygulamayı kapatıp aç. Ad yerinde durur.
- 5.3 Birini sil. Listeden kalkar.

## 6. Kelime modülleri

- 6.1 Word Vault'u aç. Kartlar seviye, harf ve türe göre süzülür; sesli okuma çalışır.
- 6.2 Quiz'i bitir. Sonuç ekranı gelir.
- 6.3 Word Match'te bir tur oyna. Doğru eşleşmeler kapanır, tur biter.

## 7. Hesap ve eğitmen

- 7.1 Yeni bir hesapla kayıt ol; çıkış yapıp yeniden gir.
- 7.2 Profilde ad, seviye ve hedefi değiştir. Değişiklik kalır.
- 7.3 Öğrenci olarak bir eğitmen seç, mesaj yaz.
- 7.4 Eğitmen hesabıyla gir. Mesaj görünür, okunmamış işareti çıkar; yanıt yaz.
- 7.5 Öğrenci eğitmeni bıraksın. Sohbete artık yazılamaz.

## 8. Eğitmen Paneli: speaking randevuları

- 8.1 Paneli aç. Randevu bölümünde öğrenciler bir sonraki randevuya göre sıralıdır.
- 8.2 Bir öğrenci ekle, birinin gününü ve saatini değiştir, birini sil.
- 8.3 Uygulamayı kapatıp aç. Değişiklikler yerinde durur.
- 8.4 Bölüm görünmüyorsa hesabın rolü `egitmen` değildir ([kurulum](kurulum.md#birini-eğitmen-yapmak)).

## 9. Genel

- 9.1 5 temanın her birini seç. Yazılar ve düğmeler her temada okunur.
- 9.2 Uçak modunda uygulamayı aç. Çökmez; internet isteyen ekranlar anlaşılır bir mesaj verir.
- 9.3 Girişsiz kullan. My Tutor ve My Profile dışındaki her şey çalışır.

## Hangi değişiklikte hangi bölüm

| Değişen yer | Denenecek bölümler |
|---|---|
| `lib/core/claude_servisi.dart` | 1, 2, 3 |
| `lib/screens/speaking_modulu.dart`, `lib/core/dikte.dart`, `lib/core/konusma_kaydi.dart` | 3 |
| `lib/screens/reading_modulu.dart` | 1 |
| `lib/services/ai_coach_system.dart` | 2 |
| `lib/screens/kelime_modulu.dart`, `lib/screens/eslestirme_modulu.dart` | 6 |
| `lib/screens/reels_modulu.dart`, `lib/core/video_onbellek.dart` | 4, 5 |
| `lib/hesap/`, `firestore.rules` | 7, 8 |
| `lib/core/randevu.dart` | 8 |
| `lib/core/temalar.dart`, `lib/screens/ana_menu.dart` | 9 ve her modülün ilk maddesi |
| Sürüm çıkarken | Tamamı |
