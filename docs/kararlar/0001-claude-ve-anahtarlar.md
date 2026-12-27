# 0001 – Yapay zekâ için yalnızca Claude; anahtar derlemede verilir

Tarih: 2026-11-19 · Durum: Geçerli

## Durum ve sorun

Birleştirilen iki projeden biri konuşma pratiğinde Claude, öteki Gemini kullanıyordu. Eski projede
API anahtarları kodun içine yazılmıştı ve depoya girmişti.

## Seçenekler

- **İki sağlayıcıyı da tutmak:** iki ayrı anahtar, iki ayrı hata yolu, iki ayrı fatura.
- **Yalnızca Claude, anahtar derlemede (seçildi):** tek servis sınıfı, anahtar depoda yok.
- **Araya kendi sunucumuzu koymak:** anahtar telefona hiç gitmez, ama barındırma ve bakım ister.

## Karar

Bütün yapay zekâ çağrıları `lib/core/claude_servisi.dart` üzerinden Claude Messages API'ye gider.
Anahtar GitHub Secrets'ta durur ve derlemeye `--dart-define=ANTHROPIC_API_KEY` ile verilir.
Varsayılan model `claude-haiku-5-5`.

## Sonuçları

- Model, zaman aşımı ve hata mesajı tek yerden değişir; ekranlar sağlayıcıyı bilmez.
- Anahtar depoda yoktur ama APK'nın içindedir. APK'yı eline alan biri anahtarı çıkarabilir.
  Dağıtım yalnızca güvenilen testerlara yapıldığı sürece kabul edilir.
- Herkese açık yayından önce bu karar yeniden ele alınmalı ve çağrılar bir sunucudan
  geçirilmelidir ([yol haritası](../yol-haritasi.md)).
- Anahtar yoksa uygulama çökmez; yapay zekâ ekranları açıklayıcı bir mesaj gösterir.
