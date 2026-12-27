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

`main` ve `birlestirme` dallarına gelen her push `.github/workflows/flutter_build.yml` ile
derlenir: Claude anahtarı denenir, `flutter analyze` ve `flutter test` çalışır, APK derlenir ve
Firebase App Distribution'daki `testerlar` grubuna yüklenir. Pull request'te çalışmaz; Actions
sayfasından elle başlatılabilir. Flutter sürümü `3.47.7`, Java sürümü
17 olarak sabittir.

## Sonuçları

- Analiz ya da test başarısızsa testerlara sürüm gitmez.
- Doküman dahil her push yeni bir APK üretir ve App Tester'a aynı sürüm numarasıyla bir kayıt daha
  düşer. Yalnızca doküman değişen push'lar için derlemeyi atlamak yapılacaklar arasındadır
  ([yol haritası](../yol-haritasi.md)).
- `birlestirme` dalının dağıtım izni geçicidir; dal `main`'e alınınca kaldırılır.
- APK debug anahtarıyla imzalanır. Mağaza yayını için ayrı bir imzalama anahtarı gerekir.
