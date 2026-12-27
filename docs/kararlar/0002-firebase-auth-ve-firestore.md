# 0002 – Hesap ve mesajlar için Firebase Authentication ve Firestore

Tarih: 2026-11-19 · Durum: Geçerli

## Durum ve sorun

Eğitmen–öğrenci sistemi için hesap, profil ve birebir mesajlaşma gerekiyordu. Projenin kendi
sunucusu yok.

## Seçenekler

- **Firebase Authentication + Firestore (seçildi):** Firebase projede zaten kuruluydu (Remote
  Config ve App Distribution için). Sunucu yazmadan giriş, veri ve erişim kuralı sağlar.
- **Kendi sunucumuz ve veritabanımız:** tam denetim, ama yazılacak ve işletilecek çok şey var.
- **Başka bir hazır arka uç:** ikinci bir sağlayıcı ve ikinci bir kurulum demek.

## Karar

Giriş e-posta ve şifreyle Firebase Authentication üzerinden yapılır. Profiller `users/{uid}`,
sohbetler `sohbetler/{ogrenciId}_{egitmenId}` ve altındaki `mesajlar` koleksiyonunda durur.
Erişim tamamen `firestore.rules` ile sınırlanır.

Eğitmen rolü uygulamadan verilemez; yalnızca uygulama sahibi Firebase konsolundan verir.

## Sonuçları

- Sunucu kodu yok; güvenlik kuralları tek savunma hattıdır ve her değişiklikte dikkatle gözden
  geçirilmelidir.
- Kurallar depoya girince yayımlanmaz; konsoldan ayrıca yayımlanır.
- Telefona bildirim (FCM + Cloud Functions) ücretli Blaze planını gerektirdiği için ertelendi.
  Mesajlar yalnızca uygulama açıkken görünür.
- Yalnızca Android yapılandırıldı.

Ayrıntılı tasarım: [hesaplar ve profiller](../superpowers/specs/2026-11-19-hesaplar-ve-profiller-design.md),
[mesajlaşma](../superpowers/specs/2026-11-19-mesajlasma-design.md).
