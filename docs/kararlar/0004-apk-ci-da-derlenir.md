# 0004 – APK'yı GitHub Actions derler ve dağıtır

Tarih: 2026-11-19 · Durum: Geçerli

## Durum ve sorun

Testerlara giden APK'nın her seferinde aynı araçlarla, testleri geçmiş koddan ve anahtarlar
kimsenin bilgisayarına inmeden üretilmesi gerekiyor.

## Seçenekler

- **Geliştiricinin bilgisayarında derlemek:** hızlı, ama sonuç bilgisayara göre değişir ve
  anahtarların yerelde durması gerekir.
- **GitHub Actions (seçildi):** her push'ta aynı ortam, anahtarlar Secrets'ta.

## Karar

`main` dalına gelen her push `.github/workflows/flutter_build.yml` ile
derlenir: Claude anahtarı denenir, `flutter analyze` ve `flutter test` çalışır, APK derlenir ve
Firebase App Distribution'daki `testerlar` grubuna yüklenir. Pull request'te çalışmaz; Actions
sayfasından elle başlatılabilir. Flutter sürümü `3.47.7`, Java sürümü
17 olarak sabittir.

## Sonuçları

- Analiz ya da test başarısızsa testerlara sürüm gitmez.
- Her kod push'u yeni bir APK üretir ve App Tester'a aynı sürüm numarasıyla bir kayıt daha düşer.
- APK debug anahtarıyla imzalanır. Mağaza yayını için ayrı bir imzalama anahtarı gerekir.

## Güncelleme (2026-12-28)

- Yalnızca doküman (`**.md`, `docs/**`) değişen push'ta derleme ve dağıtım artık çalışmaz.
- Pull request'lerde ayrı bir iş akışı (`.github/workflows/pr_kontrol.yml`) yalnızca
  `flutter analyze` ve `flutter test` koşar; APK derlemez, dağıtmaz ve secret kullanmaz. Yukarıdaki
  "Pull request'te çalışmaz" cümlesi derleme ve dağıtım iş akışı için geçerlidir.

## Güncelleme (2027-01-01)

- İmza, dağıtım grupları ve artifact [0005](0005-kalici-imza-ve-iki-gruplu-dagitim.md) ile değişti:
  APK kalıcı anahtarla imzalanır, sınıfa sürüm etiketiyle gider ve artifact olarak yüklenmez.
