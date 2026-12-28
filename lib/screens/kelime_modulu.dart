import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/globals.dart';
import '../services/ai_coach_system.dart';
import 'kelime/kelime_verisi.dart';
import 'kelime/test_ekrani.dart';

// Bu dosyayı içe aktaranlar veri yardımcılarına ve quiz ekranına da buradan ulaşır.
export 'kelime/kelime_verisi.dart';
export 'kelime/test_ekrani.dart';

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

  Future<void> kelimeleriGetir() async {
    final url = Uri.parse('https://opensheet.elk.sh/1hXXqO86XDXyelpIEuRSvyWr6OZafBaTV97_LG3YsjqY/WORD');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (response.statusCode == 200) {
        tumKelimeler = kelimeleriDuzenle(jsonListeCoz(response));
        _desteyiHazirla();
        setState(() { isLoading = false; hataMesaji = ""; });
      } else { setState(() { hataMesaji = "Server Error: ${response.statusCode}"; isLoading = false; }); }
    } catch (e) {
      debugPrint("Kelimeler alınamadı: $e");
      if (mounted) setState(() { hataMesaji = "Connection problem. Please check your internet and try again."; isLoading = false; });
    }
  }

  void _desteyiHazirla() {
    List<dynamic> filtrelenmis = tumKelimeler.where((k) {
      String gelenSeviye = alan(k, "lvl"); bool seviyeUyuyor = gelenSeviye == seciliSeviye;
      String kelime = alan(k, "ing"); bool harfUyuyor = seciliHarf == "All" || kelime.toUpperCase().startsWith(seciliHarf);
      String gelenTur = alan(k, "type").toLowerCase(); bool turUyuyor = seciliTur == "All" ? true : (gelenTur == seciliTur || gelenTur.startsWith(seciliTur));
      return seviyeUyuyor && turUyuyor && harfUyuyor;
    }).toList();

    List<String> siralama = ["n", "v", "adj", "adv", "prep", "conj", "pron", "det", "excl", "int", "poss", "dis"];
    Map<String, List<dynamic>> gruplar = {};
    for (var type in siralama) { gruplar[type] = []; }

    for(var k in filtrelenmis) {
       String t = alan(k, "type").toLowerCase();
       if(gruplar.containsKey(t)) {
         gruplar[t]!.add(k);
       } else if (t.isNotEmpty && siralama.contains(t.split(" ")[0])) {
         gruplar[t.split(" ")[0]]!.add(k);
       } else {
         gruplar["n"]!.add(k);
       }
    }

    List<dynamic> siraliDeste = [];
    for(var type in siralama) {
       if(gruplar[type]!.isNotEmpty) {
          gruplar[type]!.shuffle();
          siraliDeste.addAll(gruplar[type]!);
       }
    }

    setState(() {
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

    if (direction == DismissDirection.up) {
      ogrenilenKelimeler.add(kelime);
    } else if (direction == DismissDirection.down) {
      kelimeDestesi.add(kelime);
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
                  ? Center(child: Text(hataMesaji, style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 18), textAlign: TextAlign.center))
                  : Column(
                      children: [
                        _buildIlerlemeEkrani(theme),
                        Expanded(
                          child: Center(
                            child: kelimeDestesi.isEmpty
                                ? _buildTebriklerEkrani(theme)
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
