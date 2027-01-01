# 0003 – Speaking randevuları telefonda saklanır

Tarih: 2026-11-20 · Durum: Geçerli, geçici

## Durum ve sorun

Eğitmenin kendi öğrencilerini ekleyip her birine haftalık bir speaking randevusu verebilmesi
istendi. Yürürlükteki `firestore.rules` yalnızca `users` ve `sohbetler` koleksiyonlarına izin
veriyor ve kurallar geliştirme ortamından yayımlanamıyordu.

## Seçenekler

- **Firestore'da yeni koleksiyon:** öğrenci de randevusunu görür, telefon değişince veri kalır;
  ama yeni kural yazılıp konsoldan yayımlanmadan çalışmaz.
- **Telefonda SharedPreferences (seçildi):** kural değişikliği gerekmez, hemen çalışır.

## Karar

Randevular `egitmen_ogrencileri_<uid>` anahtarıyla eğitmenin telefonunda saklanır
(`lib/core/randevu.dart`). Liste ilk açılışta iki örnek öğrenciyle dolar.

## Sonuçları

- Öğrenci kendi randevusunu uygulamada göremez; hatırlatma gelmez.
- Eğitmen telefon değiştirir ya da uygulamayı silerse liste kaybolur.
- Buradaki öğrenciler, eğitmeni uygulamadan seçen gerçek hesaplarla bağlantılı değildir.
- Ekranda "Bu liste yalnızca bu telefonda saklanır" notu gösterilir.

Kalıcı çözüm randevuları Firestore'a taşımaktır ([yol haritası](../yol-haritasi.md)). O gün bu
kaydın yerini yeni bir kayıt alır.

## Güncelleme (2027-01-01)

- Liste artık örnek öğrenciyle dolmaz; hiç kayıt yoksa boş açılır ve "Henüz öğrenci eklemedin"
  yazısı görünür. Yukarıdaki "Liste ilk açılışta iki örnek öğrenciyle dolar" cümlesi geçerli
  değildir: uygulamayı teslim alan eğitmen ilk açtığı panelde tanımadığı iki öğrenci görüyordu.
- Eski sürümlerin telefona yazdığı iki örnek kayıt, eğitmen onlara dokunmadıysa yüklenirken atılır
  ve listedeki ilk değişiklikte telefondan da silinir. Eğitmenin düzenlediği örnek (adı, seviyesi,
  günü, saati ya da konusu değişmiş) gerçek kayıt sayılır ve kalır.
