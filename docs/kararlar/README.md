# Karar kayıtları

Geri dönüşü zor ya da sonradan "neden böyle?" diye sorulacak teknik seçimler burada birer sayfa
olarak durur. Kayıt, kararın verildiği günkü durumu anlatır ve sonradan değiştirilmez; karar
değişirse yeni bir kayıt yazılır ve eskisinin durumu "yerini … aldı" yapılır.

| No | Karar | Durum |
|---|---|---|
| [0001](0001-claude-ve-anahtarlar.md) | Yapay zekâ için yalnızca Claude; anahtar derlemede verilir | Geçerli |
| [0002](0002-firebase-auth-ve-firestore.md) | Hesap ve mesajlar için Firebase Authentication ve Firestore | Geçerli |
| [0003](0003-randevular-telefonda.md) | Speaking randevuları telefonda saklanır | Geçerli, geçici |
| [0004](0004-apk-ci-da-derlenir.md) | APK'yı GitHub Actions derler ve dağıtır | Geçerli |
| [0005](0005-kalici-imza-ve-iki-gruplu-dagitim.md) | Kalıcı imza anahtarı; sınıfa sürüm etiketiyle dağıtım | Geçerli |
| [0006](0006-uzaktan-yonetim-remote-config.md) | Uzaktan yönetim Remote Config ile; gizli bilgi orada durmaz | Geçerli |
| [0007](0007-ilerleme-ozeti-users-belgesinde.md) | İlerleme özeti `users` belgesinde tek harita; eğitmen belgesine yazılmaz | Geçerli |
| [0008](0008-zor-kelimeler-telefonda.md) | Zor kelimeler destesi telefonda; günlük hedef ve seri ilerleme haritasında | Geçerli |

## Yeni kayıt

Sıradaki numarayla `NNNN-kisa-ad.md` dosyası aç ve şu başlıkları doldur:

```markdown
# NNNN – Kararın adı

Tarih: YYYY-AA-GG · Durum: Öneri | Geçerli | Yerini NNNN aldı

## Durum ve sorun
## Seçenekler
## Karar
## Sonuçları
```
