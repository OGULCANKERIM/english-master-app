import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/globals.dart';
import '../core/icerik_onbellek.dart';
import '../core/tekrar.dart';
import '../hesap/ilerleme_servisi.dart';
import '../hesap/tekrar_servisi.dart';
import '../services/ai_coach_system.dart';
import 'kelime/kelime_basligi.dart';
import 'kelime/kelime_verisi.dart';
import 'kelime/test_ekrani.dart';

// Bu dosyayı içe aktaranlar veri yardımcılarına ve quiz ekranına da buradan ulaşır.
export 'kelime/kelime_basligi.dart';
export 'kelime/kelime_verisi.dart';
export 'kelime/test_ekrani.dart';
export 'kelime/test_mantigi.dart';

part 'kelime/kelime_kartlari.dart';
part 'kelime/kelime_panelleri.dart';

// ==========================================
// 3D FLIP & ASCEND COLOR-CODED LEARNING
// ==========================================
class SeviyeliKelimeEkrani extends StatefulWidget {
  const SeviyeliKelimeEkrani({super.key});

  @override
  State<SeviyeliKelimeEkrani> createState() => _SeviyeliKelimeEkraniState();
}

class _SeviyeliKelimeEkraniState extends State<SeviyeliKelimeEkrani> {
  FlutterTts flutterTts = FlutterTts();
  List<dynamic> tumKelimeler = [];

  List<dynamic> kelimeDestesi = [];
  List<dynamic> ogrenilenKelimeler = [];
  Key _aktifKey = UniqueKey();

  Map<String, String?> kelimeResimleri = {};

  Future<void> _resmiHazirla(String kelime) async {
    if (kelime.isEmpty || kelimeResimleri.containsKey(kelime)) return;
    kelimeResimleri[kelime] = "loading";
    final String? imageUrl = await kelimeResmiGetir(kelime);
    if (!mounted) return;
    setState(() { kelimeResimleri[kelime] = imageUrl ?? "not_found"; });
    if (imageUrl != null) {
      // Resim açılamazsa kart kendi yedek simgesini gösterir; burada hata bastırılır.
      precacheImage(NetworkImage(imageUrl), context, onError: (_, _) {});
    }
  }

  bool isLoading = true;
  String hataMesaji = "";

  String seciliSeviye = "A1";
  String seciliTur = "All";
  String seciliHarf = "All";

  bool anlamigoster = false;

  // "Zorlandıklarım" süzgeci: deste seviye, tür ve harfe bakmadan zor kelimelerden kurulur.
  bool zorModu = false;
  // Deste kurulurken tekrarı gelmiş kelimeler (küçük harfli yazılış); kartın üstündeki
  // "Tekrar zamanı" notu buna bakar.
  Set<String> _tekrariGelenler = {};

  String? sonOkunanMetin;
  bool okumaYapiliyor = false;
  bool siradakiOkumaYavas = false;
  double _ttsHiz = varsayilanTtsHiz;

  final List<String> seviyeListesi = ["A1", "A2", "B1", "B2", "C1", "C2"];
  final Map<String, Color> seviyeRenkleri = {"A1": Colors.green, "A2": Colors.teal, "B1": Colors.blue, "B2": Colors.indigo, "C1": Colors.purple, "C2": Colors.red};
  final List<String> alfabeListesi = ["All"] + List.generate(26, (index) => String.fromCharCode(index + 65));

  final Map<String, String> turEtiketleri = {
    "All": "All Types", "n": "Noun (İsim)", "v": "Verb (Fiil)", "adj": "Adjective (Sıfat)",
    "adv": "Adverb (Zarf)", "prep": "Preposition (Edat)", "pron": "Pronoun (Zamir)",
    "conj": "Conjunction (Bağlaç)", "det": "Determiner (Belirteç)", "excl": "Exclamation (Ünlem)",
    "int": "Interrogative (Soru)", "poss": "Possessive (Sahiplik)", "dis": "Discourse Marker",
  };

  final Map<String, Color> turRenkleri = {
    "All": Colors.orangeAccent, "n": Colors.blueAccent, "v": Colors.greenAccent, "adj": Colors.pinkAccent,
    "adv": Colors.deepPurpleAccent, "prep": Colors.tealAccent, "pron": Colors.indigo, "conj": Colors.brown,
    "det": Colors.blueGrey, "excl": Colors.redAccent, "int": Colors.amberAccent, "poss": Colors.cyanAccent, "dis": Colors.limeAccent,
  };

  // Dinamik Ekran Renk Kodlaması
  Color get aktifAuraRengi {
    if (kelimeDestesi.isEmpty) return Theme.of(context).primaryColor;
    String type = alan(kelimeDestesi[0], "type").toLowerCase();
    return turRenkleri[type] ?? Theme.of(context).primaryColor;
  }

  /// Ayrı dosyalardaki parçalar (kartlar, paneller) ekranı bununla yeniler;
  /// `setState` yalnızca State sınıfının içinden çağrılabilir.
  void _yenile(VoidCallback degisiklik) => setState(degisiklik);

  @override
  void initState() {
    super.initState();
    kelimeleriGetir();
    ayarlariYap();
  }

  Future<void> ayarlariYap() async {
    try {
      final ayar = await ttsAyarlariniOku();
      _ttsHiz = ayar.hiz;
      await flutterTts.awaitSpeakCompletion(true);
      await flutterTts.setPitch(ayar.perde);
      await flutterTts.setSpeechRate(_ttsHiz);
    } catch (e) {
      debugPrint("TTS ayar hatası: $e");
    }

    try {
      var rawVoices = await flutterTts.getVoices;
      if (rawVoices != null) {
        List<dynamic> sesler = rawVoices;
        Map<dynamic, dynamic>? secilecekSes;

        for (var ses in sesler) {
          if (ses["locale"] == null) continue;
          String loc = ses["locale"].toString().toLowerCase();
          String name = ses["name"].toString().toLowerCase();

          bool isMale = name.contains("male") || name.contains("daniel") || name.contains("arthur") || name.contains("iom") || name.contains("tpm") || name.contains("rjs") || name.contains("bruce");

          if ((loc.contains("en-gb") || loc.contains("en-au") || loc.contains("en-ie")) && isMale) {
            secilecekSes = ses;
            break;
          }
        }
        if (secilecekSes != null) {
          await flutterTts.setVoice({"name": secilecekSes["name"], "locale": secilecekSes["locale"]});
        } else {
          await flutterTts.setLanguage("en-GB");
        }
      }
    } catch (e) {
      try { await flutterTts.setLanguage("en-GB"); } catch (_) {}
    }
  }

  Future<void> metniOku(String metin) async {
    if (okumaYapiliyor || !mounted) return;
    setState(() => okumaYapiliyor = true);
    try {
      if (sonOkunanMetin != metin) { sonOkunanMetin = metin; siradakiOkumaYavas = false; }
      if (siradakiOkumaYavas) { await flutterTts.setSpeechRate(_ttsHiz * 0.45); await flutterTts.speak(metin); siradakiOkumaYavas = false; }
      else { await flutterTts.setSpeechRate(_ttsHiz); await flutterTts.speak(metin); siradakiOkumaYavas = true; }
    } catch (e) { debugPrint("Okuma hatası: $e"); }
    if (mounted) setState(() => okumaYapiliyor = false);
  }

  /// Süren sesli okumayı keser (ekrandan çıkarken ve quize geçerken).
  Future<void> _okumayiDurdur() async {
    try {
      await flutterTts.stop();
    } catch (e) {
      debugPrint("Okuma durdurulamadı: $e");
    }
  }

  @override
  void dispose() {
    _okumayiDurdur();
    super.dispose();
  }

  Future<void> kelimeleriGetir() async {
    if (mounted) setState(() { isLoading = true; hataMesaji = ""; });
    final sonuc = await IcerikOnbellek.getir('WORD', satirGecerli: (s) => alan(s, "ing").isNotEmpty && alan(s, "tr").isNotEmpty);
    if (!mounted) return;
    if (!sonuc.veriVar) {
      setState(() { hataMesaji = icerikHataMetni(sonuc.durum, bosMetin: "Kelime listesi şu an boş görünüyor. Biraz sonra tekrar dene."); isLoading = false; });
      return;
    }
    tumKelimeler = kelimeleriDuzenle(sonuc.satirlar);
    // Zor kelimeler destesi telefondan yüklenir: tekrarı gelenler destenin başına alınır.
    await TekrarServisi.varsayilan.yukle();
    if (!mounted) return;
    _desteyiHazirla();
    setState(() { isLoading = false; hataMesaji = ""; });
    final String? onbellekNotu = sonuc.onbellekNotu;
    if (onbellekNotu != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(onbellekNotu)));
    }
  }

  void _desteyiHazirla() {
    final DateTime bugun = TekrarServisi.varsayilan.bugun;
    final TekrarDestesi zorlar = TekrarServisi.varsayilan.deste.value;
    final List<String> gelenler = zorlar.tekrariGelenler(bugun);
    List<dynamic> siraliDeste;
    if (zorModu) {
      // Zorlandıklarım: seviye, tür ve harf süzgeci uygulanmaz; tekrarı gelenler önde.
      siraliDeste = kelimeleriBul(tumKelimeler, zorlar.hepsi(bugun));
    } else {
      List<dynamic> filtrelenmis = kelimeleriFiltrele(tumKelimeler, seciliSeviye: seciliSeviye, seciliTur: seciliTur, seciliHarf: seciliHarf);
      siraliDeste = tureGoreDiz(filtrelenmis);
      // Tür ya da harf süzgeci yokken bugün tekrarı gelen kelimeler (hangi seviyeden olursa olsun) önce gelir.
      if (seciliTur == "All" && seciliHarf == "All") siraliDeste = tekrarlariOneAl(siraliDeste, kelimeleriBul(tumKelimeler, gelenler));
    }

    setState(() {
      _tekrariGelenler = gelenler.toSet();
      kelimeDestesi = siraliDeste;
      ogrenilenKelimeler.clear();
      anlamigoster = false;
      _aktifKey = UniqueKey();
    });

    if (mounted) {
      for (int i = 0; i < min(3, kelimeDestesi.length); i++) {
        _resmiHazirla(alan(kelimeDestesi[i], "ing"));
      }
    }
  }

  void _kartKaydirildi(DismissDirection direction) {
    if (kelimeDestesi.isEmpty) return;
    final kelime = kelimeDestesi.removeAt(0);
    // Kart bu oturumda yanıtlandı: destenin sonuna dönse de "Tekrar zamanı" notu yeniden çıkmaz.
    _tekrariGelenler.remove(TekrarDestesi.anahtar(alan(kelime, "ing")));

    if (direction == DismissDirection.up) {
      ogrenilenKelimeler.add(kelime);
      // İlerleme özeti: aynı kelime bir kez sayılır.
      IlerlemeServisi.varsayilan.kelimeOgrenildi(alan(kelime, "ing"));
      // Zor kelime destesindeyse ve tekrarı geldiyse bir üst kutuya çıkar.
      TekrarServisi.varsayilan.bildi(alan(kelime, "ing"));
    } else if (direction == DismissDirection.down) {
      kelimeDestesi.add(kelime);
      // Bilinemeyen kelime "Zorlandıklarım" destesine girer ve yarından başlayarak aralıklı sorulur.
      TekrarServisi.varsayilan.bilemedi(alan(kelime, "ing"));
    }

    setState(() {
      anlamigoster = false;
      _aktifKey = UniqueKey();
    });

    if (kelimeDestesi.length > 2) {
      _resmiHazirla(alan(kelimeDestesi[2], "ing"));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      drawer: _buildDrawer(theme),
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => Navigator.pop(context)),
        title: Text("Word Vault", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)),
        centerTitle: true, backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: theme.textTheme.bodyLarge?.color),
        actions: [
          Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded, size: 28), color: theme.textTheme.bodyLarge?.color, onPressed: () => Scaffold.of(ctx).openDrawer())),
          IconButton(
            icon: const Icon(Icons.data_exploration_rounded, size: 28),
            color: aktifAuraRengi,
            onPressed: () => _istatistikleriGoster(), // STATS BUTTON
            tooltip: "View Deck Statistics",
          ),
          const SizedBox(width: 5),
        ],
      ),
      floatingActionButton: AiCoachSystem.globalCoachButton(context, "KelimeModulu", data: {"currentType": seciliTur, "learnedCount": ogrenilenKelimeler.length}),
      body: Stack(
        children: [
          if (isDark)
            Positioned(
              top: -100, right: -50,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 700), width: 350, height: 350,
                decoration: BoxDecoration(shape: BoxShape.circle, color: aktifAuraRengi.withValues(alpha: 0.12), boxShadow: [BoxShadow(color: aktifAuraRengi.withValues(alpha: 0.15), blurRadius: 120, spreadRadius: 60)]),
              ),
            ),

          SafeArea(
            child: isLoading
              ? Center(child: CircularProgressIndicator(color: theme.primaryColor))
              : hataMesaji.isNotEmpty
                  ? IcerikYokGorunumu(mesaj: hataMesaji, onTekrarDene: kelimeleriGetir)
                  : Column(
                      children: [
                        _buildIlerlemeEkrani(theme),
                        Expanded(
                          child: Center(
                            child: kelimeDestesi.isEmpty
                                // Hiç kart çalışılmadan deste boşsa süzgeç boş sonuç vermiştir.
                                ? (ogrenilenKelimeler.isEmpty ? _buildBosSuzgecEkrani(theme) : _buildTebriklerEkrani(theme))
                                : Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (kelimeDestesi.length > 2) _buildAnimatedBackgroundCard(kelimeDestesi[2], 2, theme, isDark),
                                      if (kelimeDestesi.length > 1) _buildAnimatedBackgroundCard(kelimeDestesi[1], 1, theme, isDark),

                                      Dismissible(
                                        key: _aktifKey,
                                        direction: DismissDirection.vertical,
                                        movementDuration: const Duration(milliseconds: 200), // Daha hızlı ekrandan çıkma
                                        dismissThresholds: const {
                                          DismissDirection.up: 0.22, // %22 kaydırmada kabul et (Daha hassas)
                                          DismissDirection.down: 0.22,
                                        },
                                        resizeDuration: null,
                                        onDismissed: (direction) => _kartKaydirildi(direction),
                                        background: _buildVerticalPortal(false, theme),
                                        secondaryBackground: _buildVerticalPortal(true, theme),
                                        child: _buildFrontCardAnimated(kelimeDestesi[0], theme, isDark),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        if (kelimeDestesi.isNotEmpty)
                          _buildBottomControls(theme, isDark),
                      ],
                    ),
          ),
        ],
      ),
    );
  }
}
