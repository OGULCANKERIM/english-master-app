import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/claude_servisi.dart';
import '../core/ilerleme.dart';
import '../core/nova_dili.dart';
import '../core/seviye.dart';
import '../hesap/hesap_servisi.dart';
import '../hesap/ilerleme_servisi.dart';
import '../hesap/tekrar_servisi.dart';

/// "Nova": bulunulan ekrana göre kısa, motive edici tavsiye veren yapay zekâ koçu.
class AiCoachSystem {
  /// Ekran adına göre Nova'ya verilen durum açıklaması.
  static String _ekranBaglami(String ekran, Map<String, dynamic> veri) {
    switch (ekran) {
      case "AnaMenu":
        return "Uygulamanın ana menüsünde geziyor. Uygulamayı yeni açmış olabilir, ne yapacağına karar verecek.";
      case "KelimeModulu":
        final String tur = (veri["currentType"] ?? "Unknown").toString();
        final int ogrenilen = veri["learnedCount"] is int ? veri["learnedCount"] as int : 0;
        return "Kelime öğrenme bölümünde. Şu an '$tur' (İsim/Fiil/Sıfat vb.) türünde kelimeleri ezberliyor. Bu oturumda $ogrenilen kelime Vault'a gönderilmiş (master edilmiş).";
      case "TestEkrani":
        return "Seçtiği İngilizce seviyesine göre kelime testine giriyor (Quiz).";
      case "SpeakingView":
        return "Konuşma (Speaking) stüdyosunda, AI karakterleriyle konuşma başlattı ya da başlatacak. Cesaretlendirilmeye ihtiyacı var.";
      case "ProfileScreen":
        return "Profil ayarlarını, temasını ve isim değişikliği yapabileceği sayfayı inceliyor.";
      case "Eşleştirme":
        return "Kelime eşleştirme oyununda (Word Match). İngilizce kelimeleri Türkçe anlamlarıyla eşleştirip hafızasını sınıyor.";
      case "ReadingView":
        return "Okuma (Reading) bölümünde. Seviyesine göre üretilen metni sesli okuyup okuma doğruluğu puanı alıyor ve metnin anlama sorularını yanıtlıyor.";
      default:
        return "Uygulamada İngilizce çalışıyor.";
    }
  }

  /// Nova'ya verilen gerçek çalışma özeti: seri, son 14 gün, bugünün sayıları, son test ve okuma
  /// puanları, en çok zorlanılan kelimeler ve öğrencinin hedefi. Yalnızca var olan bilgi yazılır;
  /// hiç kayıt yoksa bunu söyleyen tek satır döner. Metin yalnızca yapay zekâ isteğine girer;
  /// hiçbir yere saklanmaz.
  static String novaCalismaOzeti({
    required Ilerleme ozet,
    required DateTime bugun,
    List<String> zorKelimeler = const [],
    String hedef = '',
  }) {
    final String temizHedef = hedef.replaceAll(RegExp(r'\s+'), ' ').trim();
    final String hedefSatiri = temizHedef.isEmpty ? '' : '- Öğrencinin kendi yazdığı hedef: ${temizHedef.length > 120 ? temizHedef.substring(0, 120) : temizHedef}';
    final String kelimeSatiri = zorKelimeler.isEmpty ? '' : '- En çok zorlandığı kelimeler: ${zorKelimeler.take(5).join(', ')}';
    if (ozet.bosMu) {
      return [
        '- Henüz kayıtlı çalışması yok (uygulamaya yeni başlıyor).',
        if (kelimeSatiri.isNotEmpty) kelimeSatiri,
        if (hedefSatiri.isNotEmpty) hedefSatiri,
      ].join('\n');
    }
    final gun = ozet.bugunku(bugun);
    final int seri = ozet.guncelSeri(bugun);
    final bool bugunCalisti = ozet.sonGun == gunAnahtari(bugun);
    final int? okumaOrtalamasi = ozet.okumaOrtalamasi;
    return [
      seri > 0
          ? '- Seri: $seri gün (${bugunCalisti ? 'bugün çalıştı' : 'bugün henüz çalışmadı; çalışmazsa seri bozulur'})'
          : '- Seri yok: son çalışmasının üzerinden bir günden fazla geçti.',
      '- Son $ilerlemeGunSayisi günde ${ozet.aktifGunSayisi(bugun)} gün çalıştı.',
      '- Bugün: ${gun.kelime}/$gunlukKelimeHedefi kelime, ${gun.okuma} okuma, ${gun.konusma} konuşma turu '
          '(günlük hedef: $gunlukKelimeHedefi kelime ve 1 okuma ya da konuşma; ${ozet.hedefTamam(bugun) ? 'TAMAMLANDI' : 'henüz tamamlanmadı'}).',
      if (ozet.testSayisi > 0)
        '- Son kelime testi: ${ozet.testSonPuan}/${ozet.testSonToplam}${ozet.testSeviye.isEmpty ? '' : ' (${ozet.testSeviye})'}; en iyi sonucu %${ozet.testEnIyi}.'
      else
        '- Hiç kelime testi çözmedi.',
      if (okumaOrtalamasi != null)
        '- Okuma doğruluğu: son ${ozet.okumaSonPuan}, ortalama $okumaOrtalamasi (100 üzerinden).'
      else
        '- Hiç sesli okuma yapmadı.',
      if (ozet.anlamaToplam > 0) '- Okuma anlama soruları: ${ozet.anlamaToplam} sorudan ${ozet.anlamaDogru} doğru.',
      ozet.konusmaSohbet > 0 ? '- Voice Studio: ${ozet.konusmaSohbet} sohbet, ${ozet.konusmaMesaj} tur.' : '- Voice Studio\'da hiç konuşmadı.',
      if (kelimeSatiri.isNotEmpty) kelimeSatiri,
      if (hedefSatiri.isNotEmpty) hedefSatiri,
    ].join('\n');
  }

  /// Nova'nın kişiliğini, öğrencinin o anki ekranını ve gerçek çalışma özetini ([calisma],
  /// bkz. [novaCalismaOzeti]) anlatan sistem metni. Nova genel bir motivasyon cümlesi değil, bu
  /// veriye dayanan tek bir somut adım söyler. Yanıt tek dilde yazılır ([dil]); iki dil karıştırılmaz.
  static String novaIstemi({
    required String ekran,
    required String ad,
    required String seviye,
    Map<String, dynamic>? veri,
    NovaDili dil = varsayilanNovaDili,
    String calisma = '',
  }) {
    final String screenContext = _ekranBaglami(ekran, veri ?? const {});
    final String dilKurali = switch (dil) {
      NovaDili.turkce =>
        "Mesajın TAMAMI doğal ve akıcı bir TÜRKÇE olsun. İngilizce cümle kurma, araya İngilizce kelime ya da ünlem sıkıştırma; iki dili karıştırma.",
      NovaDili.ingilizce =>
        "Mesajın TAMAMI doğal ve akıcı bir İNGİLİZCE olsun; cümleleri öğrencinin seviyesine ($seviye) uygun tut. Türkçe cümle kurma, araya Türkçe kelime ya da ünlem sıkıştırma; iki dili karıştırma.",
    };
    final String dilAdi = dil == NovaDili.turkce ? "Türkçe" : "İngilizce";
    final String calismaOzeti = calisma.trim().isEmpty ? '- Çalışma kaydı okunamadı.' : calisma.trim();
    return """
Sen İngilizce öğretmeni "Nova"sın: zeki, sıcak ve kısa konuşan bir yapay zeka koçusun.
Öğrencinin Adı: $ad
Öğrencinin Mevcut Seviyesi: $seviye
Şu an ne yapıyor?: $screenContext

ÖĞRENCİNİN GERÇEK ÇALIŞMA VERİSİ (uygulamanın kaydı):
$calismaOzeti

GÖREV: Bu veriye dayanarak öğrenciye BUGÜN yapacağı TEK somut adımı söyleyen 2-3 cümlelik bir $dilAdi mesaj ver. Adım hangi bölümde ne kadar çalışılacağını söylesin (ör. "Word Vault'ta 4 kelime daha", "bir okuma", "zorlandığın şu kelimeleri tekrar et").
KURALLAR:
1) $dilKurali
2) Verideki sayılardan en az birini kullan; veride olmayan sayı, puan ya da başarı uydurma. Günlük hedef tamamlanmadıysa eksik kalan kısmı, tamamlandıysa zorlandığı kelimeleri ya da en zayıf görünen bölümü öner. Seri bozulmak üzereyse bunu söyle.
3) Genel "İngilizce çalışmak iyidir" kalıplarına girme; bir cümlelik sıcak bir espri ya da meydan okuma olabilir. $ad ismini en çok bir kez kullan.
4) Markdown (# veya *) kullanma. Yalnızca senin sesinden çıkacak mesaj olsun.
""";
  }

  /// Girişli kullanıcının adı; giriş yoksa seçili dilde genel bir hitap.
  static String _kullaniciAdi(NovaDili dil) {
    final String yedek = dil == NovaDili.turkce ? "Dostum" : "Friend";
    try {
      if (Firebase.apps.isEmpty) return yedek;
      final ad = FirebaseAuth.instance.currentUser?.displayName?.trim();
      return (ad == null || ad.isEmpty) ? yedek : ad;
    } catch (_) {
      return yedek;
    }
  }

  /// Claude'a ulaşılamadığında gösterilen cümle; o da seçili dilde ve tek dildedir.
  static String novaYedekCumlesi(NovaDili dil, {String? ad}) {
    if (ad != null) {
      return switch (dil) {
        NovaDili.turkce => "Şu an buluta bağlanmakta biraz zorlanıyorum ama sen devam et, $ad! Harikasın!",
        NovaDili.ingilizce =>
          "I'm having a little cloud connection issue right now, but keep pushing forward, $ad! You're doing great!",
      };
    }
    return switch (dil) {
      NovaDili.turkce => "Bulutlar bazen kararır ama senin ilerlemen pırıl pırıl. Odağını koru, aynen devam!",
      NovaDili.ingilizce => "Sometimes the cloud is dark, but your progress is bright. Stay focused and keep going!",
    };
  }

  /// Yeniden denemekle düzelmeyen sorunda (anahtar, model, tanınmayan hata) gösterilen cümle.
  /// Türkçede servisin nedeni ve yapılacak işi söyleyen mesajı ([turkceMesaj]) aynen kullanılır;
  /// İngilizcede aynı işi söyleyen tek bir cümle vardır. Ham hata metni hiç gösterilmez.
  static String novaKapaliCumlesi(NovaDili dil, String turkceMesaj) => switch (dil) {
        NovaDili.turkce => turkceMesaj,
        NovaDili.ingilizce => "I can't answer right now. Try again a little later; "
            "if it keeps happening, install the new version of the app or tell your teacher.",
      };

  /// Yapay zekâ uzaktan kapatıldığında (Remote Config `ai_acik`) gösterilen cümle.
  static String novaAiKapaliCumlesi(NovaDili dil) => switch (dil) {
        NovaDili.turkce => ClaudeServisi.aiKapaliMesaji,
        NovaDili.ingilizce => "AI is temporarily turned off right now. Try again later.",
      };

  /// Ekrana özel canlı tavsiye. Hiçbir durumda hata atmaz; sorun olursa yedek bir cümle döner.
  ///
  /// Öğrencinin çalışma özeti telefondaki ilerleme kaydından ve zor kelimeler destesinden okunur;
  /// Nova için ayrı bir Firestore okuması yapılmaz (özet henüz yüklenmediyse yükleme, oturumun
  /// bekleyen ilk eşitlemesini başlatabilir). Profil, seviye için zaten yapılan tek okumayla gelir.
  static Future<String> getLiveAdviceForScreen(
    String screenName, {
    dynamic data,
    ClaudeServisi? servis,
    IlerlemeServisi? ilerleme,
    TekrarServisi? tekrar,
    DateTime Function()? saat,
  }) async {
    final ClaudeServisi claude = servis ?? ClaudeServisi.varsayilan;
    final NovaDili dil = await novaDiliniOku();
    if (!claude.aiAcik) return novaAiKapaliCumlesi(dil);
    if (!claude.anahtarVar) return novaKapaliCumlesi(dil, ClaudeServisi.anahtarYokMesaji);

    final String userName = _kullaniciAdi(dil);
    try {
      // Profil bir kez okunur: seviye de hedef de ondan gelir.
      Kullanici? profil;
      final String seviye = await mevcutSeviye(profilOku: () async => profil = await girisliProfil());
      final Map<String, dynamic>? veri = data is Map ? Map<String, dynamic>.from(data) : null;
      // Özet bellekteyse (ana menü kartı yüklemiştir) olduğu gibi kullanılır; değilse telefondan
      // yüklenir. Yükleme, oturumun ilk eşitlemesi henüz yapılamadıysa onu da başlatır.
      final IlerlemeServisi ilerlemeServisi = ilerleme ?? IlerlemeServisi.varsayilan;
      final Ilerleme ozet = ilerlemeServisi.ozet.value.bosMu ? await ilerlemeServisi.yukle() : ilerlemeServisi.ozet.value;
      final zorlar = await (tekrar ?? TekrarServisi.varsayilan).yukle();
      final String calisma = novaCalismaOzeti(
        ozet: ozet,
        bugun: (saat ?? DateTime.now)(),
        zorKelimeler: zorlar.enCokYanlis(5),
        // Eğitmenin profilindeki hedef alanı öğrenci hedefi değildir.
        hedef: profil == null || profil!.egitmenMi ? '' : profil!.hedef,
      );
      return await claude.sor(
        sistem: novaIstemi(ekran: screenName, ad: userName, seviye: seviye, veri: veri, dil: dil, calisma: calisma),
        istem: dil == NovaDili.turkce
            ? "Şu an için canlı tavsiyeni ver."
            : "Give me your live advice for this moment.",
        maxTokens: ClaudeServisi.tavsiyeTokenSiniri,
      );
    } on ClaudeHatasi catch (e) {
      // Bağlantı sorunu geçicidir; anahtar/model gibi kalıcı sorunlar ise açıkça söylenir.
      // Teknik ayrıntıyı servis hata ayıklama kipinde günlüğe zaten yazar.
      if (e.kullaniciMesaji == ClaudeServisi.aiKapaliMesaji) return novaAiKapaliCumlesi(dil);
      if (!e.baglantiSorunu) return novaKapaliCumlesi(dil, e.kullaniciMesaji);
      return novaYedekCumlesi(dil, ad: userName);
    } catch (e) {
      if (kDebugMode) debugPrint("Nova hatası: $e");
      return novaYedekCumlesi(dil);
    }
  }

  static void showCoachDialog(BuildContext context, String screenName, {dynamic data}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Cache the initial text for the modal loading state
    
    final Future<String> tavsiye = getLiveAdviceForScreen(screenName, data: data);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3), width: 2),
            boxShadow: [
              BoxShadow(color: Colors.cyanAccent.withValues(alpha: isDark ? 0.15 : 0.05), blurRadius: 40, spreadRadius: 10)
            ]
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 50, height: 6, decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 30),
              
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.cyanAccent.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.cyanAccent.shade400, width: 3),
                  boxShadow: [BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.5), blurRadius: 30)]
                ),
                // Nova'nın yüzü uygulamanın içinde çizilir; internetten resim indirilmez.
                child: const Center(child: NovaOrbWidget(size: 56)),
              ),
              const SizedBox(height: 20),
              
              Text("NOVA", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.cyanAccent, letterSpacing: 5)),
              Text("Live AI Coach", style: TextStyle(fontSize: 14, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5))),
              const SizedBox(height: 30),
              
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 140),
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.cyanAccent.withValues(alpha: isDark ? 0.05 : 0.02),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2))
                ),
                child: FutureBuilder<String>(
                  future: tavsiye,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              width: 35, height: 35,
                              child: CircularProgressIndicator(color: Colors.cyanAccent, strokeWidth: 3),
                            ),
                            const SizedBox(height: 20),
                            Text("Nova is analyzing your aura...", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6), fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    } else if (snapshot.hasData) {
                      return _TypingTextWidget(text: snapshot.data!, textStyle: GoogleFonts.lora(fontSize: 18, color: theme.textTheme.bodyLarge?.color, height: 1.5, fontStyle: FontStyle.italic));
                    } else {
                      return Text("Nova şu an yanıt veremiyor. Biraz sonra tekrar dene.", style: GoogleFonts.lora(fontSize: 18, color: Colors.redAccent, height: 1.5, fontStyle: FontStyle.italic));
                    }
                  },
                ),
              ),
              const SizedBox(height: 30),
              
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text("Got it, Coach!", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent.shade700, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 5
                ),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 20),
            ],
          ),
          ),
        );
      }
    );
  }

  static Widget globalCoachButton(BuildContext context, String screenName, {dynamic data}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: FloatingActionButton(
        heroTag: "NovaFab_$screenName",
        onPressed: () => showCoachDialog(context, screenName, data: data),
        backgroundColor: Theme.of(context).cardColor,
        shape: const CircleBorder(),
        child: const NovaOrbWidget(size: 30),
      ),
    );
  }
}

class _TypingTextWidget extends StatefulWidget {
  final String text;
  final TextStyle textStyle;
  const _TypingTextWidget({required this.text, required this.textStyle});

  @override
  State<_TypingTextWidget> createState() => _TypingTextWidgetState();
}

class _TypingTextWidgetState extends State<_TypingTextWidget> {
  String _displayedText = "";
  late Timer _timer;
  int _currentIndex = 0;
  // Karakterler (rune) tek tek yazılır; emoji gibi çift kod birimli harfler bölünmez.
  late final List<int> _harfler = widget.text.runes.toList();

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  void _startTyping() {
    _timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentIndex < _harfler.length) {
        setState(() {
          _displayedText += String.fromCharCode(_harfler[_currentIndex]);
          _currentIndex++;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    if (_timer.isActive) _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text("$_displayedText|", style: widget.textStyle);
  }
}

// ==========================================
// YENİ: NEFES ALAN ENERJİ KÜRESİ (PULSING NOVA ORB)
// ==========================================
class NovaOrbWidget extends StatefulWidget {
  final double size;
  const NovaOrbWidget({super.key, this.size = 50});

  @override
  State<NovaOrbWidget> createState() => _NovaOrbWidgetState();
}

class _NovaOrbWidgetState extends State<NovaOrbWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.85, end: 1.15).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulse.value,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5 * _pulse.value), width: 1.5),
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF000000), // Singularity (Absolute Black)
                  Color(0xFF050014), // Deep Space Blue/Purple
                  Colors.deepPurpleAccent, // Event horizon
                  Colors.cyanAccent, // Light bending at the edge
                ],
                stops: [0.4, 0.75, 0.95, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurpleAccent.withValues(alpha: 0.8 * _pulse.value), 
                  blurRadius: 25 * _pulse.value, 
                  spreadRadius: 2 * _pulse.value
                ),
                BoxShadow(
                  color: Colors.cyanAccent.withValues(alpha: 0.4 * _pulse.value), 
                  blurRadius: 40 * _pulse.value, 
                  spreadRadius: 8 * _pulse.value
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
