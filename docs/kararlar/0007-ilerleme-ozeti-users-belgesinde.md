# 0007 – İlerleme özeti `users` belgesinde tek harita; eğitmen belgesine yazılmaz

Tarih: 2027-01-02 · Durum: Geçerli

## Durum ve sorun

Eğitmen, öğrencilerinin uygulamada ne kadar çalıştığını göremiyordu; çalışma hiçbir yere
kaydedilmiyordu. Eğitmenin göreceği bir özet için verinin Firestore'da durması gerekir.

İki kısıt vardı:

- Firestore kuralları bu ortamdan yayınlanamıyor; yeni bir koleksiyon ya da alt koleksiyon, sahibin
  konsoldan kural yayınlamasını ister ([karar 0003](0003-randevular-telefonda.md) aynı kısıtla
  verildi). Uygulama telefonda denenmeden teslim edilebilir; yayınlanmamış bir kurala yaslanan
  özellik teslimde hiç çalışmaz.
- Var olan kurallar `users/{uid}` belgesini sahibine, `egitmenId` alanındaki eğitmene ve belge bir
  eğitmenin belgesiyse giriş yapan herkese açar; sahibi `rol` dışındaki alanları değiştirebilir.

## Seçenekler

- **Öğrencinin belgesinin altında alt koleksiyon (`users/{uid}/ilerleme/...`) ya da ayrı koleksiyon:**
  olay başına kayıt, ayrıntılı geçmiş ve eğitmene göre ayrım sağlar; ama yeni kural ister ve
  eğitmen listesi her öğrenci için ek okuma yapar.
- **Sohbet belgesine yazmak:** eğitmen zaten okuyor; ama kurallar sohbet belgesinde yalnızca yedi
  alana izin verir ve eğitmeni olmayan öğrencinin özeti saklanamaz.
- **`users/{uid}` belgesinde tek bir `ilerleme` haritası (seçildi):** kural değişikliği istemez.
  Eğitmenin öğrenci listesi sorgusu belgeyi zaten getirdiği için ek okuma yoktur; özet öğrenciyle
  birlikte taşınır.
- **Yalnızca telefonda tutmak:** en basiti; ama eğitmen göremez ve telefon değişince kaybolur.

## Karar

İlerleme özeti, öğrencinin kendi `users/{uid}` belgesindeki `ilerleme` alanında tek bir harita
olarak durur ([alanlar](../mimari.md#firestore)). Harita yalnızca sayı, puan, tarih ve seviye
taşır; kelime, okunan metin ve konuşma içeriği yazılmaz. Olay başına kayıt tutulmaz; telefon özeti
biriktirir ve belgeye seyrek yazar ([zamanlama](../mimari.md#yazma-zamanlaması)).

Eğitmen hesabının özeti belgeye yazılmaz. Eğitmen belgesini giriş yapan herkes okuyabildiği için
oraya yazılan özet herkese açık olurdu; eğitmenin çalışması yalnızca telefonunda kalır ve belgede
öğrencilikten kalma alan varsa uygulama onu siler.

`firestore.rules` değişmedi.

## Sonuçları

- Özelliğin çalışması için konsoldan kural yayınlamak gerekmez.
- Özeti, öğrencinin o anda seçili eğitmeni görür. Öğrenci eğitmen değiştirince yeni eğitmen özetin
  tamamını görür, eskisi göremez; özet eğitmene göre ayrılamaz
  ([güvenlik](../../SECURITY.md#öğrenci-ilerleme-özeti)).
- Kurallar haritanın içeriğini denetlemez: öğrenci kendi belgesine istediği sayıyı yazabilir. Özet
  bir not ya da sınav kaydı değildir; uygulama okurken her alanı doğrular ve bozuk değeri güvenli
  değere çevirir.
- Geçmiş yoktur: yalnızca toplam sayılar, "son" değerler ve son 14 günün aktif günleri durur.
  Haftalık rapor ya da modül başına ayrıntı için yeni bir yapı gerekir.
- Aynı hesap iki telefonda kullanılırsa son yazan kazanır; sayılar toplanmaz, büyük olan alınır
  ([birleştirme kuralı](../mimari.md#birleştirme-kuralı)).
- Bir öğrenci eğitmen yapılınca alanın silinmesi o kişinin telefonuna bağlıdır; telefon açılana
  kadar alan eğitmen belgesinde okunabilir kalır ([kurulum](../kurulum.md#birini-eğitmen-yapmak)).
- Ödevler, randevuların Firestore'a taşınması ve eğitmenin öğrenciyi listeden çıkarması bu yolla
  yapılamaz; üçü de kural değişikliği ister ([yol haritası](../yol-haritasi.md)).
