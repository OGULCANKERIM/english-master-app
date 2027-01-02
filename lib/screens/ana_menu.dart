import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/globals.dart';
import '../core/guncelleme.dart';
import '../core/temalar.dart';
import '../core/uzak_ayar.dart';
import '../hesap/egitmen_ekranlari.dart';
import '../hesap/hesap_servisi.dart';
import '../hesap/ilerleme_servisi.dart';
import '../hesap/mesaj_rozeti.dart';
import '../hesap/mesaj_servisi.dart';
import '../hesap/profil_ekrani.dart';
import '../hesap/sohbet_ekrani.dart';
import '../services/ai_coach_system.dart';
import 'ana_menu/ilk_adimlar.dart';
import 'ana_menu/ozet_bolumu.dart';
import 'ayarlar_ekrani.dart';
import 'eslestirme_modulu.dart';
import 'kelime_modulu.dart';
import 'reading_modulu.dart';
import 'reels_modulu.dart';
import 'speaking_modulu.dart';

/// Ana menünün hesaptan bildiği: oturumun uid'si (giriş yoksa null), gelmişse profil ve oturum
/// durumunun öğrenilip öğrenilmediği (açılışta ilk oturum olayı gelene kadar false).
typedef _Hesap = ({String? uid, Kullanici? profil, bool bilindi});

/// Eğitmen kartının başlığı ve alt metni. Kart öğrencide eğitmenini, eğitmende
/// Eğitmen Paneli'ni açar; bu yüzden eğitmen "tutor" değil "students" görür.
/// Rol bilinmiyorsa (giriş yok, profil henüz gelmedi) öğrenci metni kalır.
({String baslik, String altMetin}) egitmenKartiMetni(String? rol) => rol == rolEgitmen
    ? (baslik: "My\nStudents", altMetin: "Message your students")
    : (baslik: "My\nTutor", altMetin: "Chat with your tutor");

/// "Welcome, ..." yazısındaki ad: giriş yoksa "Guest", profilde ad yoksa "Friend",
/// varsa adın ilk kelimesi.
String karsilamaAdi({required String? uid, required Kullanici? profil}) {
  if (uid == null) return "Guest";
  final String ad = profil?.ad.trim() ?? "";
  return ad.isEmpty ? "Friend" : ad.split(" ").first;
}

// ==========================================
// ANA MENÜ (PREMIUM BENTO BOX / STAGGERED GRID TASARIMI)
// ==========================================
class AnaMenuEkrani extends StatefulWidget {
  const AnaMenuEkrani({super.key, this.okunmamis, this.profil, this.egitmenleriOku});

  /// Okunmamış mesaj sayısı. Uygulamada boş bırakılır ve
  /// [MesajServisi.okunmamisSayisiniIzle] dinlenir; testte Firebase'in yerine geçer.
  final Stream<int>? okunmamis;

  /// Giriş yapan kullanıcının profili; giriş yoksa null yayınlar. Uygulamada boş
  /// bırakılır ve [HesapServisi] dinlenir; testte Firebase'in yerine geçer.
  final Stream<Kullanici?>? profil;

  /// İlk adımlar kartının eğitmen listesini bir kez okuduğu işlev. Uygulamada boş bırakılır;
  /// testte Firebase'in yerine geçer.
  final Future<List<Kullanici>> Function()? egitmenleriOku;

  @override
  State<AnaMenuEkrani> createState() => _AnaMenuEkraniState();
}

class _AnaMenuEkraniState extends State<AnaMenuEkrani> {
  // Okunmamış sayısı bir kez dinlenir; baştaki rozet ve karttaki nokta aynı akışı
  // paylaşır. İkisi de ilk çizimde abone olur: yayın akışı sonradan katılana son
  // değeri vermediği için yeni bir dinleyici eklenirse o da ilk çizimde kurulmalı.
  late final Stream<int> _okunmamis = (widget.okunmamis ?? MesajServisi.okunmamisSayisiniIzle())
      .asBroadcastStream(onCancel: (abonelik) => unawaited(abonelik.cancel()));

  // Oturum ve profil bir kez dinlenir; karşılama yazısı ve eğitmen kartı aynı değeri
  // okur. Menü yeniden çizildiğinde (ör. tema değişince) Firestore'a yeniden abone olunmaz.
  final ValueNotifier<_Hesap> _hesap = ValueNotifier<_Hesap>((uid: null, profil: null, bilindi: false));
  StreamSubscription<String?>? _oturumAboneligi;
  StreamSubscription<Kullanici?>? _profilAboneligi;

  // Uygulama arka plandan öne gelince uzak ayarlar (duyuru, güncel sürüm) yenilenir.
  late final AppLifecycleListener _yasamDongusu;
  bool _enUstteydi = true;

  @override
  void initState() {
    super.initState();
    _hesabiDinle();
    _yasamDongusu = AppLifecycleListener(onResume: _uzakAyarlariYenile);
    // Uzak ayarlar (Remote Config) burada yüklenir; yeni sürüm varsa bir kez haber verilir.
    WidgetsBinding.instance.addPostFrameCallback((_) => _uzakAyarlariYenile());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Başka bir ekrandan ana menüye dönülünce de bakılır: güncelleme penceresi alıştırmanın
    // ortasında açılmaz, menüye dönüşü bekler.
    final bool enUstte = ModalRoute.of(context)?.isCurrent ?? true;
    if (enUstte && !_enUstteydi) {
      _uzakAyarlariYenile();
      // Modülde biriken ilerleme özeti iki dakikayı beklemeden belgeye gider. Sonuç beklenmez;
      // servis hata fırlatmaz, yazılacak bir şey yoksa Firestore'a gitmez.
      unawaited(IlerlemeServisi.varsayilan.simdiYaz());
    }
    _enUstteydi = enUstte;
  }

  // Uzak ayarları yükler (en sık 15 dakikada bir ağa gider); duyuru şeridi yeni değeri kendisi
  // dinler, yeni sürüm varsa ve menü en üstteyse güncelleme penceresi açılır.
  void _uzakAyarlariYenile() {
    if (mounted) unawaited(guncellemeKontrolEt(context));
  }

  @override
  void dispose() {
    _yasamDongusu.dispose();
    unawaited(_oturumAboneligi?.cancel());
    unawaited(_profilAboneligi?.cancel());
    _hesap.dispose();
    super.dispose();
  }

  void _hesabiDinle() {
    final disaridan = widget.profil;
    if (disaridan != null) {
      _profilAboneligi = disaridan.listen((ben) => _profilGeldi(ben?.uid, ben), onError: _hesapHatasi);
      return;
    }
    _oturumAboneligi = HesapServisi.oturumuIzle().listen(_oturumDegisti, onError: _hesapHatasi);
  }

  /// uid değişince (giriş, çıkış, başka hesap) profil akışı yeniden kurulur.
  void _oturumDegisti(String? uid) {
    if (uid == _hesap.value.uid && _profilAboneligi != null) return;
    unawaited(_profilAboneligi?.cancel());
    _profilAboneligi = null;
    _hesap.value = (uid: uid, profil: null, bilindi: true);
    if (uid == null) return;
    try {
      _profilAboneligi = HesapServisi.profilimiIzle().listen(
        (ben) => _profilGeldi(uid, ben),
        onError: _hesapHatasi,
      );
    } catch (e) {
      // Tam bu anda çıkış yapıldıysa profil akışı kurulamaz; "Friend" gösterilir.
      debugPrint("Profil akışı kurulamadı: $e");
    }
  }

  /// Her profil olayında çalışır. İlerleme servisi rolü oturumda bir kez okur; uygulama açıkken
  /// eğitmen yapılan hesabı buradan öğrenir ve özetini herkese açık eğitmen belgesine yazmaz.
  /// Ayrı bir dinleyici açılmaz: menünün zaten dinlediği profil akışı kullanılır.
  void _profilGeldi(String? uid, Kullanici? ben) {
    _hesap.value = (uid: uid, profil: ben, bilindi: true);
    if (uid != null && ben != null) IlerlemeServisi.varsayilan.rolBildir(uid: uid, rol: ben.rol);
  }

  /// İlk adımlar kartındaki düğme: giriş ve eğitmen seçimi "My Tutor" ekranından yapılır (giriş
  /// yoksa o ekran giriş ekranını, eğitmen yoksa eğitmen listesini gösterir); sistemde tek eğitmen
  /// varsa doğrudan onun profili açılır. Eğitmen kendi profiline gider.
  void _ilkAdimiAc(IlkAdim adim, Kullanici? tekEgitmen) {
    final Widget sayfa = switch (adim) {
      IlkAdim.girisYap => const EgitmenimEkrani(),
      IlkAdim.egitmenSec => tekEgitmen == null ? const EgitmenimEkrani() : EgitmenProfilEkrani(egitmen: tekEgitmen),
      IlkAdim.egitmenBilgisi => const ProfilEkrani(),
    };
    unawaited(Navigator.push(context, kayarakGecis(sayfa)));
  }

  // Oturum ya da profil okunamazsa menü son bildiğiyle kalır.
  void _hesapHatasi(Object hata) {
    if (kDebugMode) debugPrint("Hesap bilgisi okunamadı: $hata");
  }

  void _temaDegistir() {
    temaKaydet((appThemeNotifier.value + 1) % AppThemes.themes.length);
  }

  List<List<Color>> _getGradients(int themeIndex) {
    if (themeIndex == 0) { // Light / Indigo
      return [
        [const Color(0xFF6366F1), const Color(0xFFA855F7)], // Cinematic
        [const Color(0xFF06B6D4), const Color(0xFF10B981)], // Word Vault
        [const Color(0xFF3B82F6), const Color(0xFF60A5FA)], // Voice
        [const Color(0xFFF43F5E), const Color(0xFFFB923C)], // Reading
        [const Color(0xFFFACC15), const Color(0xFFF97316)], // Word Match
      ];
    } else if (themeIndex == 1) { // OLED Hacker / Neon
      return [
        [const Color(0xFF00E676), const Color(0xFF1DE9B6)], // Cinematic
        [const Color(0xFF651FFF), const Color(0xFF8D24AA)], // Word Vault
        [const Color(0xFFFF3D00), const Color(0xFFFF9100)], // Voice
        [const Color(0xFF2979FF), const Color(0xFF00B0FF)], // Reading
        [const Color(0xFFFFEA00), const Color(0xFFFF9100)], // Word Match
      ];
    } else if (themeIndex == 2) { // Velvet Violet / Soft Warm
      return [
        [const Color(0xFFE91E63), const Color(0xFFFF8A80)], // Cinematic
        [const Color(0xFFFFB300), const Color(0xFFFFD54F)], // Word Vault
        [const Color(0xFF673AB7), const Color(0xFF9575CD)], // Voice
        [const Color(0xFFD32F2F), const Color(0xFFEF5350)], // Reading
        [const Color(0xFFEC407A), const Color(0xFFF48FB1)], // Word Match
      ];
    } else if (themeIndex == 3) { // Forest Green
      return [
        [const Color(0xFF2E7D32), const Color(0xFF66BB6A)],
        [const Color(0xFF00796B), const Color(0xFF26A69A)],
        [const Color(0xFF558B2F), const Color(0xFF9CCC65)],
        [const Color(0xFFFF8F00), const Color(0xFFFFCA28)],
        [const Color(0xFF4E342E), const Color(0xFF8D6E63)],
      ];
    } else { // Sunset Crimson
      return [
        [const Color(0xFFFF3D00), const Color(0xFFFF8A65)],
        [const Color(0xFFD84315), const Color(0xFFFF7043)],
        [const Color(0xFFC2185B), const Color(0xFFF06292)],
        [const Color(0xFFE65100), const Color(0xFFFFB74D)],
        [const Color(0xFF5D4037), const Color(0xFF8D6E63)],
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gradients = _getGradients(appThemeNotifier.value);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: AiCoachSystem.globalCoachButton(context, "AnaMenu"),
      body: Stack(
        children: [
          // Subtly inject a glowing orb gradient at the top right for depth
          if (isDark)
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 350,
                height: 350,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.primaryColor.withValues(alpha: 0.12),
                  boxShadow: [
                    BoxShadow(color: theme.primaryColor.withValues(alpha: 0.15), blurRadius: 120, spreadRadius: 60)
                  ],
                ),
              ),
            ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. HEADER
                Padding(
                  padding: const EdgeInsets.fromLTRB(25, 20, 25, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                       child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dört düğmenin yanında tek satıra sığmaz; kelime ortasından
                          // bölünmesin diye iki satır yazılır, yine sığmazsa küçülür.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "ENGLISH\nMASTER",
                              style: GoogleFonts.poppins(color: theme.colorScheme.secondary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 2.5)
                            ),
                          ),
                        ],
                       ),
                      ),
                      Row(
                        children: [
                          // MESAJ BUTONU: okunmamış mesaj sayısı üstünde yazar.
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: MesajRozeti(
                              sayi: _okunmamis,
                              onTap: () => Navigator.push(context, kayarakGecis(const EgitmenimEkrani())),
                            ),
                          ),
                          // TEMA DEĞİŞTİRME BUTONU
                          GestureDetector(
                            onTap: () => Navigator.push(context, kayarakGecis(const AyarlarEkrani())),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: theme.shadowColor.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))
                                ],
                              ),
                              child: Icon(Icons.settings_rounded, color: theme.primaryColor, size: 24),
                            ),
                          ),
                          GestureDetector(
                            onTap: _temaDegistir,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.shadowColor.withValues(alpha: isDark ? 0.3 : 0.05),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  )
                                ],
                              ),
                              child: Icon(Icons.palette_rounded, color: theme.primaryColor, size: 24),
                            ),
                          ),
                          // PROFİL BUTONU
                          GestureDetector(
                            onTap: () => Navigator.push(context, kayarakGecis(const ProfilEkrani())),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: theme.primaryColor.withValues(alpha: 0.4), width: 2),
                                boxShadow: [BoxShadow(color: theme.primaryColor.withValues(alpha: 0.2), blurRadius: 15)],
                              ),
                              child: CircleAvatar(
                                radius: 22,
                                backgroundColor: theme.primaryColor.withValues(alpha: 0.15),
                                child: Icon(Icons.person_rounded, color: theme.primaryColor, size: 26),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Sahibinin duyurusu (Remote Config `duyuru`); boşsa yer kaplamaz.
                const DuyuruSeridi(),

                // Karşılama kendi satırında: düğmeler adı sıkıştırmasın.
                Padding(
                  padding: const EdgeInsets.fromLTRB(25, 0, 25, 8),
                  child: _KarsilamaYazisi(hesap: _hesap, stil: GoogleFonts.playfairDisplay(color: theme.textTheme.bodyLarge!.color, fontSize: 28, fontWeight: FontWeight.bold)),
                ),

                // 2. BENTO BOX STAGGERED GRID
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Yeni kullanıcıya sıradaki adım ve kullanıcının kendi ilerleme özeti.
                        // İkisi de gösterecek bir şey yokken yer kaplamaz.
                        ValueListenableBuilder<_Hesap>(
                          valueListenable: _hesap,
                          builder: (context, hesap, _) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IlkAdimlarKarti(
                                hazir: hesap.bilindi && (widget.profil != null || HesapServisi.hazir),
                                uid: hesap.uid,
                                profil: hesap.profil,
                                onAc: _ilkAdimiAc,
                                egitmenleriOku: widget.egitmenleriOku,
                              ),
                              if (ozetGosterilsinMi(oturumBilindi: hesap.bilindi, uid: hesap.uid, profil: hesap.profil))
                                const OzetBolumu(),
                            ],
                          ),
                        ),
                        Text(
                          "Your Learning Modules",
                          style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge!.color!.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.5)
                        ),
                        const SizedBox(height: 15),

                        // My Tutor en üstte: yeni mesaj kaydırmadan görünsün.
                        // Hesap gerektirir: giriş yapılmamışsa bu ekran giriş ekranını gösterir.
                        Stack(
                          children: [
                            // Eğitmende aynı kart paneli açar; yazısı role göre değişir.
                            ValueListenableBuilder<_Hesap>(
                              valueListenable: _hesap,
                              builder: (context, hesap, _) {
                                final metin = egitmenKartiMetni(hesap.profil?.rol);
                                return _buildBentoCard(
                                  context,
                                  title: metin.baslik,
                                  subtitle: metin.altMetin,
                                  icon: Icons.school_rounded,
                                  height: 170,
                                  gradientColors: gradients[2],
                                  route: const EgitmenimEkrani(),
                                );
                              },
                            ),
                            // Okunmamış mesaj varsa kırmızı nokta.
                            Positioned(top: 18, right: 18, child: OkunmamisNoktasi(sayi: _okunmamis)),
                          ],
                        ),
                        const SizedBox(height: 15),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // LEFT COLUMN
                            Expanded(
                              child: Column(
                                children: [
                                  // Cinematic Mode (Tall & Dominant)
                                  _buildBentoCard(
                                    context,
                                    title: "Cinematic\nMode",
                                    subtitle: "Learn with movie snippets",
                                    icon: Icons.movie_filter_rounded,
                                    height: 260,
                                    gradientColors: gradients[0],
                                    route: const FilmKesitleriEkrani(),
                                    isPrimary: true,
                                  ),
                                  const SizedBox(height: 15),
                                  // Word Vault (Short)
                                  _buildBentoCard(
                                    context,
                                    title: "Word\nVault",
                                    subtitle: "Expand vocabulary",
                                    icon: Icons.diamond_rounded,
                                    height: 180,
                                    gradientColors: gradients[1],
                                    route: const SeviyeliKelimeEkrani(),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 15),

                            // RIGHT COLUMN
                            Expanded(
                              child: Column(
                                children: [
                                  // Voice Studio (Medium)
                                  _buildBentoCard(
                                    context,
                                    title: "Voice\nStudio",
                                    subtitle: "Perfect your accent",
                                    icon: Icons.mic_rounded,
                                    height: 190,
                                    gradientColors: gradients[2],
                                    route: const KonusmaPratigiEkrani(),
                                  ),
                                  const SizedBox(height: 15),
                                  // Reading Lounge (Tall)
                                  _buildBentoCard(
                                    context,
                                    title: "Reading\nLounge",
                                    subtitle: "Articles & stories",
                                    icon: Icons.auto_stories_rounded,
                                    height: 250,
                                    gradientColors: gradients[3],
                                    route: const OkumaPratigiEkrani(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 15),
                        // Word Match (Full Width)
                        _buildBentoCard(
                          context,
                          title: "Word\nMatch",
                          subtitle: "Play & Memorize",
                          icon: Icons.extension_rounded,
                          height: 175,
                          gradientColors: gradients[4],
                          route: const EslestirmeModulu(),
                          isPrimary: false,
                        ),

                        const SizedBox(height: 15),
                        _buildBentoCard(
                          context,
                          title: "Favorite\nReels",
                          subtitle: "Your saved scenes",
                          icon: Icons.favorite_rounded,
                          height: 170,
                          gradientColors: gradients[3],
                          route: const FavorilerEkrani(),
                        ),
                        const SizedBox(height: 15),
                        _buildBentoCard(
                          context,
                          title: "My\nProfile",
                          subtitle: "Account, level & goals",
                          icon: Icons.person_rounded,
                          height: 150,
                          gradientColors: gradients[1],
                          route: const ProfilEkrani(),
                        ),

                        const SizedBox(height: 90),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BENTO CARD BUILDER
  Widget _buildBentoCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required double height,
    required List<Color> gradientColors,
    required Widget route,
    bool isPrimary = false,
  }) {
    return GestureDetector(
      onTap: () => Navigator.push(context, kayarakGecis(route)),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(36),
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(36),
          child: Stack(
            children: [
              // Oversized Background Icon (Bleeding Effect)
              Positioned(
                right: -30,
                bottom: -30,
                child: Transform.rotate(
                  angle: -0.2, // Hafif yan yatırılmış
                  child: Icon(
                    icon,
                    size: isPrimary ? 170 : 130,
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
              ),

              // Top-left Glow for highly glossy 3D feel
              Positioned(
                top: -30,
                left: -30,
                child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                    boxShadow: [
                      BoxShadow(color: Colors.white.withValues(alpha: 0.2), blurRadius: 40, spreadRadius: 20)
                    ],
                  ),
                ),
              ),

              // Content Padding
              Padding(
                padding: const EdgeInsets.all(22.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Section (Icon + Badge)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1),
                          ),
                          child: Icon(icon, color: Colors.white, size: 24),
                        ),
                        if (isPrimary)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text("PRO", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),

                    // Bottom Section (Texts)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dar ekranlarda başlık kelime ortasından bölünmesin; sığmazsa küçülür.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            style: GoogleFonts.playfairDisplay(
                              color: Colors.white,
                              fontSize: isPrimary ? 28 : 22,
                              fontWeight: FontWeight.bold,
                              height: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: GoogleFonts.poppins(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
/// "Welcome, ad" yazısı: giriş yapılmışsa profildeki ad, yapılmamışsa "Guest".
class _KarsilamaYazisi extends StatelessWidget {
  const _KarsilamaYazisi({required this.hesap, required this.stil});

  final ValueListenable<_Hesap> hesap;
  final TextStyle stil;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_Hesap>(
      valueListenable: hesap,
      builder: (context, hesap, _) => Text(
        "Welcome, ${karsilamaAdi(uid: hesap.uid, profil: hesap.profil)}",
        style: stil,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Kapatılan son duyurunun metni burada saklanır; aynı duyuru yeniden gösterilmez.
const String kapatilanDuyuruAnahtari = 'kapatilan_duyuru';

/// Remote Config'teki `duyuru` boş değilse başlığın altında çıkan, kapatılabilir şerit.
/// En çok iki satırdır; metne dokununca tamamı küçük bir pencerede açılır.
/// Kapatılan duyuru yeniden gösterilmez; metin değişirse yeniden çıkar.
class DuyuruSeridi extends StatefulWidget {
  const DuyuruSeridi({super.key});

  @override
  State<DuyuruSeridi> createState() => _DuyuruSeridiState();
}

class _DuyuruSeridiState extends State<DuyuruSeridi> {
  // Kapatılan duyuru okunana kadar şerit çizilmez (kapatılmış duyuru bir an görünüp kaybolmasın).
  bool _okundu = false;
  String? _kapatilan;

  @override
  void initState() {
    super.initState();
    _kapatilaniOku();
  }

  Future<void> _kapatilaniOku() async {
    String? kapatilan;
    try {
      kapatilan = (await SharedPreferences.getInstance()).getString(kapatilanDuyuruAnahtari);
    } catch (e) {
      if (kDebugMode) debugPrint("Kapatılan duyuru okunamadı: $e");
    }
    if (!mounted) return;
    setState(() {
      _kapatilan = kapatilan;
      _okundu = true;
    });
  }

  Future<void> _kapat(String duyuru) async {
    setState(() => _kapatilan = duyuru);
    try {
      await (await SharedPreferences.getInstance()).setString(kapatilanDuyuruAnahtari, duyuru);
    } catch (e) {
      if (kDebugMode) debugPrint("Kapatılan duyuru kaydedilemedi: $e");
    }
  }

  // Şeride iki satır sığar; uzun duyurunun tamamı burada okunur.
  void _tamMetniGoster(String duyuru) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Duyuru"),
        content: SingleChildScrollView(child: Text(duyuru)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("TAMAM")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<UzakAyarlar>(
      valueListenable: UzakAyar.degisim,
      builder: (context, ayar, _) {
        final String duyuru = ayar.duyuru;
        if (!_okundu || duyuru.isEmpty || duyuru == _kapatilan) return const SizedBox.shrink();
        final Color vurgu = theme.colorScheme.secondary;
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            color: vurgu.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: vurgu.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Icon(Icons.campaign_rounded, color: vurgu, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tamMetniGoster(duyuru),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      duyuru,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 13, height: 1.3),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: "Duyuruyu kapat",
                icon: Icon(Icons.close_rounded, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6), size: 20),
                onPressed: () => _kapat(duyuru),
              ),
            ],
          ),
        );
      },
    );
  }
}
