import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/globals.dart';
import '../../hesap/hocama_gonder.dart';
import '../../hesap/ilerleme_servisi.dart';
import '../../hesap/mesaj_servisi.dart';
import '../../hesap/tekrar_servisi.dart';
import '../../services/ai_coach_system.dart';
import 'kelime_basligi.dart';
import 'test_mantigi.dart';

// ==========================================
// TEST / QUIZ EKRANI
// ==========================================
class TestEkrani extends StatefulWidget {
  final List<dynamic> tumKelimeler;

  /// Testlerde "Eğitmenime gönder" düğmesine sahte hedef ve sahte gönderici vermek içindir;
  /// verilmezse giriş yapan öğrencinin seçili eğitmeni ve mesaj servisi kullanılır.
  final HocaHedefiBulucu? hocaHedefiBul;
  final MesajGonderici? hocaGonderici;

  const TestEkrani({super.key, required this.tumKelimeler, this.hocaHedefiBul, this.hocaGonderici});

  @override
  State<TestEkrani> createState() => _TestEkraniState();
}

class _TestEkraniState extends State<TestEkrani> {
  final List<String> seviyeListesi = ["A1", "A2", "B1", "B2", "C1", "C2"];
  String seciliSeviye = "A1";
  bool testDevamEdiyor = false;
  List<dynamic> testKelimeleri = [];

  int soruIndex = 0; int puan = 0; dynamic dogruKelime; List<String> secenekler = []; bool cevapSecildi = false; String secilenCevap = "";

  // Bu turda yanlış yanıtlanan sorular; sonuç penceresinde doğrusuyla listelenir ve yeniden sorulabilir.
  final List<TestYanlisi> _yanlislar = [];
  // "Yanlışlarımı tekrar sor" turu mu: bu tur ilerlemeye test olarak yazılmaz ve eğitmene gönderilmez.
  bool _tekrarTuru = false;

  @override
  void initState() {
    super.initState();
    // Zorlanılan kelimeler teste öncelikle girer; deste telefondan bir kez yüklenir.
    TekrarServisi.varsayilan.yukle();
  }

  void testiBaslat() {
    final deste = TekrarServisi.varsayilan.deste.value;
    final List<dynamic> secilen = testKelimeleriniSec(widget.tumKelimeler, seviye: seciliSeviye, oncelikli: deste.hepsi(TekrarServisi.varsayilan.bugun));
    if (secilen.length < 4) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Yeterli kelime yok!"))); return; }
    _turuBaslat(secilen, tekrar: false);
  }

  void _turuBaslat(List<dynamic> kelimeler, {required bool tekrar}) {
    testKelimeleri = kelimeler; _yanlislar.clear();
    setState(() { _tekrarTuru = tekrar; testDevamEdiyor = true; soruIndex = 0; puan = 0; }); yeniSoruHazirla();
  }

  void yeniSoruHazirla() {
    if (soruIndex >= testSoruSayisi || soruIndex >= testKelimeleri.length) { _sonucuGoster(); return; }
    cevapSecildi = false; secilenCevap = ""; dogruKelime = testKelimeleri[soruIndex];
    secenekler = [alan(dogruKelime, "tr"), ...celdiricileriSec(dogruKelime, widget.tumKelimeler)]; secenekler.shuffle(); setState(() {});
  }

  Future<void> _sonucuGoster() async {
    final int dogru = puan;
    final int toplam = min(testSoruSayisi, testKelimeleri.length);
    final String seviye = seciliSeviye;
    final bool tekrar = _tekrarTuru;
    final List<TestYanlisi> yanlislar = List.of(_yanlislar);
    // İlerleme özeti: yalnızca puan, soru sayısı ve seviye kaydedilir. Yanlışların tekrar turu ayrı
    // bir test sayılmaz (son test puanını ezmesin).
    if (!tekrar) IlerlemeServisi.varsayilan.testBitti(puan: dogru, toplam: toplam, seviye: seviye);
    // Bu teste özgü kimlik: aynı sonuç eğitmene ikinci kez gönderilemez.
    final String sonucKimligi = 'kelime-testi-${DateTime.now().microsecondsSinceEpoch}';
    final bool? tekrarSor = await showDialog<bool>(context: context, barrierDismissible: false, builder: (ctx) {
          final Color? yazi = Theme.of(context).textTheme.bodyLarge?.color;
          // Gönderim bildirimi (başarı, "sırada", hata) pencerenin karartmasının altında kalmasın diye
          // pencere kendi bildirim alanıyla sarılır: SnackBar pencerenin üstünde, ekranın altında çıkar.
          return ScaffoldMessenger(child: Scaffold(key: const ValueKey('test-sonucu-bildirim-alani'), backgroundColor: Colors.transparent, body: AlertDialog(backgroundColor: Theme.of(context).cardColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(tekrar ? "Tekrar bitti" : "Test Finished! 🎉", textAlign: TextAlign.center, style: TextStyle(color: yazi)),
            // Yanlışlar doğrusuyla listelenir; liste uzunsa pencerenin içinde kayar.
            content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text("Your Score: $dogru / $toplam", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary), textAlign: TextAlign.center),
              if (yanlislar.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text("Yanlışların", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: yazi?.withValues(alpha: 0.7))),
                const SizedBox(height: 6),
                for (final TestYanlisi yanlis in yanlislar)
                  Padding(key: ValueKey('test-yanlisi-${alan(yanlis.kelime, "ing")}'), padding: const EdgeInsets.symmetric(vertical: 4), child: Text.rich(TextSpan(style: TextStyle(fontSize: 15, color: yazi, height: 1.3), children: [
                    TextSpan(text: alan(yanlis.kelime, "ing"), style: const TextStyle(fontWeight: FontWeight.bold)),
                    const TextSpan(text: " = "),
                    TextSpan(text: alan(yanlis.kelime, "tr"), style: TextStyle(color: Colors.green.shade600, fontWeight: FontWeight.w600)),
                    TextSpan(text: "\nSenin yanıtın: ${yanlis.verilen}", style: TextStyle(fontSize: 13, color: Colors.red.shade400)),
                  ]))),
                const SizedBox(height: 6),
                Text("Bu kelimeler \"Zorlandıklarım\" listene eklendi; Word Vault'ta yeniden karşına çıkacak.", style: TextStyle(fontSize: 12, color: yazi?.withValues(alpha: 0.6))),
              ],
            ])),
            // Düğme giriş yoksa, eğitmen seçilmemişse ya da hesap eğitmense hiç çizilmez. Yalnızca
            // doğru sayısı, soru sayısı ve seviye gider. Dar ekranda düğmeler alt alta dizilir.
            actions: [
              if (yanlislar.isNotEmpty) TextButton(child: Text("Yanlışlarımı tekrar sor", style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 16)), onPressed: () => Navigator.of(ctx).pop(true)),
              if (!tekrar) HocamaGonderDugmesi(sonucKimligi: sonucKimligi, metinUret: () => kelimeTestiMesaji(dogru: dogru, toplam: toplam, seviye: seviye), hedefBul: widget.hocaHedefiBul ?? hocaHedefiniBul, gonderici: widget.hocaGonderici),
              TextButton(child: Text("Close", style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 16)), onPressed: () => Navigator.of(ctx).pop()),
            ]
          )));
        });
    if (!mounted) return;
    if (tekrarSor == true && yanlislar.isNotEmpty) {
      // Yalnızca yanlış yanıtlanan kelimeler, karışık sırayla yeniden sorulur.
      _turuBaslat([for (final TestYanlisi yanlis in yanlislar) yanlis.kelime]..shuffle(), tekrar: true);
      return;
    }
    // Pencere telefonun geri tuşuyla kapansa da giriş ekranına dönülür.
    setState(() => testDevamEdiyor = false);
  }

  void cevapKontrol(String cevap) {
    if (cevapSecildi) return;
    final bool dogruMu = cevap == alan(dogruKelime, "tr");
    setState(() { cevapSecildi = true; secilenCevap = cevap; if (dogruMu) puan++; });
    // Yanlış yanıtlanan kelime "Zorlandıklarım" destesine girer (ya da 1. kutuya döner); doğru
    // yanıtlanan kelime destedeyse ve tekrarı geldiyse bir üst kutuya çıkar.
    final String ing = alan(dogruKelime, "ing");
    if (dogruMu) { TekrarServisi.varsayilan.bildi(ing); } else { _yanlislar.add((kelime: dogruKelime, verilen: cevap)); TekrarServisi.varsayilan.bilemedi(ing); }
    Future.delayed(const Duration(milliseconds: 1500), () { if (mounted) { setState(() { soruIndex++; }); yeniSoruHazirla(); } });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text("Vocabulary Test", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.bold)), backgroundColor: Colors.transparent, elevation: 0, iconTheme: IconThemeData(color: theme.textTheme.bodyLarge?.color)),
      // Soru sürerken Nova düğmesi gizlenir; kısa ekranda son şıkkın üstüne biniyordu.
      floatingActionButton: testDevamEdiyor ? null : AiCoachSystem.globalCoachButton(context, "TestEkrani"),
      body: Stack(children: [if (isDark) Positioned(top: -100, right: -50, child: Container(width: 350, height: 350, decoration: BoxDecoration(shape: BoxShape.circle, color: theme.colorScheme.secondary.withValues(alpha: 0.12), boxShadow: [BoxShadow(color: theme.colorScheme.secondary.withValues(alpha: 0.15), blurRadius: 120, spreadRadius: 60)]))), SafeArea(child: !testDevamEdiyor ? _testGirisEkrani(theme, isDark) : _soruEkrani(theme, isDark))])
    );
  }

  Widget _testGirisEkrani(ThemeData theme, bool isDark) {
    // Kısa ekranda taşmasın diye kaydırılabilir.
    return Center(child: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(25.0), child: Container(decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(32), border: Border.all(color: theme.primaryColor.withValues(alpha: isDark ? 0.3 : 0.05)), boxShadow: [BoxShadow(color: theme.shadowColor.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 20, offset: const Offset(0, 10))]), padding: const EdgeInsets.all(35.0), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.1), shape: BoxShape.circle), child: Icon(Icons.school_rounded, size: 70, color: theme.primaryColor)),const SizedBox(height: 25), Text("Select Level for Quiz", style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)), const SizedBox(height: 25), Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5), decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: theme.primaryColor.withValues(alpha: 0.3))), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: seciliSeviye, isExpanded: true, dropdownColor: theme.cardColor, icon: Icon(Icons.arrow_drop_down, color: theme.primaryColor), style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 18, fontWeight: FontWeight.w600), items: seviyeListesi.map((String value) { return DropdownMenuItem<String>(value: value, child: Text("Level $value")); }).toList(), onChanged: (yeniDeger) { setState(() { seciliSeviye = yeniDeger!; }); }))), const SizedBox(height: 35), SizedBox(width: double.infinity, height: 55, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), elevation: 5), onPressed: testiBaslat, child: const Text("START TEST", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5))))])))));
  }

  Widget _soruEkrani(ThemeData theme, bool isDark) {
    final int toplam = min(testSoruSayisi, testKelimeleri.length);
    return LayoutBuilder(builder: (context, kutu) {
      // Kısa ekranda boşluklar küçülür; dört şık kaydırmadan ekrana sığar.
      final bool kisa = kutu.maxHeight < 700;
      return Padding(
        padding: EdgeInsets.all(kisa ? 16.0 : 25.0),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text("Question: ${min(soruIndex + 1, toplam)} / $toplam", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7), fontSize: 16, fontWeight: FontWeight.w600)))),
            const SizedBox(width: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8), decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: theme.primaryColor.withValues(alpha: 0.3))), child: Text("Score: $puan", style: TextStyle(color: theme.primaryColor, fontSize: 16, fontWeight: FontWeight.bold))),
          ]),
          SizedBox(height: kisa ? 12 : 30),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: kisa ? 14 : 50, horizontal: 20),
            decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(32), border: Border.all(color: theme.primaryColor.withValues(alpha: isDark ? 0.3 : 0.05)), boxShadow: [BoxShadow(color: theme.shadowColor.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 20, offset: const Offset(0, 10))]),
            child: Column(children: [
              Text("What does this mean?", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5), fontSize: 16, fontWeight: FontWeight.w500)),
              SizedBox(height: kisa ? 4 : 15),
              KelimeBasligi(alan(dogruKelime, "ing"), stil: GoogleFonts.poppins(fontSize: kisa ? 30 : 42, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
            ]),
          ),
          SizedBox(height: kisa ? 14 : 40),
          Expanded(
            child: Column(children: [
              for (final String secenek in secenekler) Flexible(child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 81), child: Padding(padding: EdgeInsets.only(bottom: kisa ? 8.0 : 16.0), child: _secenekDugmesi(theme, secenek, kisa)))),
            ]),
          ),
        ]),
      );
    });
  }

  Widget _secenekDugmesi(ThemeData theme, String secenek, bool kisa) {
    Color butonRengi = theme.cardColor; Color yaziRengi = theme.textTheme.bodyLarge!.color!; BorderSide sinir = BorderSide(color: theme.primaryColor.withValues(alpha: 0.2));
    if (cevapSecildi) {
      if (secenek == alan(dogruKelime, "tr")) { butonRengi = Colors.green.shade600; yaziRengi = Colors.white; sinir = BorderSide.none; }
      else if (secenek == secilenCevap) { butonRengi = Colors.red.shade600; yaziRengi = Colors.white; sinir = BorderSide.none; }
      else { butonRengi = theme.cardColor.withValues(alpha: 0.5); yaziRengi = theme.textTheme.bodyLarge!.color!.withValues(alpha: 0.3); }
    }
    return SizedBox(
      width: double.infinity, height: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: butonRengi, foregroundColor: yaziRengi, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), elevation: cevapSecildi ? 0 : 2, side: sinir),
        onPressed: () => cevapKontrol(secenek),
        child: Text(secenek, style: TextStyle(fontSize: kisa ? 16 : 18, fontWeight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
