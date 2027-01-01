# Dokümanlar

Aradığın şeye göre nereye bakacağını gösterir. Her bilgi tek bir yerde durur; başka dosyalar ona
bağlantı verir.

| Ne arıyorsun | Dosya |
|---|---|
| Uygulama ne yapar, nasıl çalıştırılır | [README](../README.md) |
| Kod nasıl düzenli, veri nerede durur, hangi dış servisler var | [Mimari](mimari.md) |
| Firebase, GitHub Secrets ve anahtarların ilk kurulumu | [Kurulum](kurulum.md) |
| Yapay zekâyı uzaktan kapatma, model, duyuru ve içerik adresi | [Kurulum: uzaktan yönetim](kurulum.md#uzaktan-yönetim-remote-config) |
| Bir değişiklik nasıl yapılır, commit ve dal kuralları | [Katkı rehberi](../CONTRIBUTING.md) |
| Yeni sürüm nasıl çıkar, sorun olursa nasıl geri alınır | [Sürüm süreci](surum-sureci.md) |
| Telefonda neyi, nasıl deneyeceğim | [Test planı](test-plani.md) |
| Hangi sürümde ne değişti | [Değişiklik günlüğü](../CHANGELOG.md) |
| Neden böyle yapıldı | [Karar kayıtları](kararlar/README.md) |
| Sırada ne var, bilinen eksikler | [Yol haritası](yol-haritasi.md) |
| Anahtarlar, kullanıcı verisi, açık bildirme | [Güvenlik](../SECURITY.md) |
| Claude Code'un bu projede bilmesi gerekenler | [CLAUDE.md](../CLAUDE.md) |

## Tasarım arşivi

`superpowers/` klasörü, büyük işlerden önce yazılmış tasarım ve uygulama planlarını tutar. Bunlar
yazıldıkları günün kaydıdır ve sonradan güncellenmez (yeni iş için yeni belge eklenir); içlerindeki dosya yolları bugün geçerli
olmayabilir. Güncel durum için yukarıdaki dosyalara bak.

| Tarih | Konu | Belge |
|---|---|---|
| 2026-11-19 | Hesaplar ve profiller | [tasarım](superpowers/specs/2026-11-19-hesaplar-ve-profiller-design.md) |
| 2026-11-19 | Mesajlaşma | [tasarım](superpowers/specs/2026-11-19-mesajlasma-design.md) |
| 2026-11-19 | İki projeyi birleştirme | [tasarım](superpowers/specs/2026-11-19-projeleri-birlestirme-design.md), [plan](superpowers/plans/2026-11-19-projeleri-birlestirme.md) |

## Doküman kuralları

- Bir bilgi tek dosyada yazılır, başka yerde tekrar edilmez; bağlantı verilir.
- Davranışı, kurulumu ya da komutu değiştiren her pull request ilgili dokümanı da değiştirir.
- Dosya yolları ve komutlar kodla aynı olmalıdır; olmayan bir yolu anlatan satır hatadır.
- Dil Türkçedir. Kod, komut ve dosya adları ters tırnak içinde yazılır.
