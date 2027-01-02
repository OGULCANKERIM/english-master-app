part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: açılır paneller (ipucu, karakter ve ses ayarı, kayıtlı sohbetler menüsü)
// ==========================================
extension _KonusmaPanelleri on _KonusmaPratigiEkraniState {
  void _ipucuPenceresiniGoster(String ipuclari) {
    showModalBottomSheet(
      context: context, backgroundColor: const Color(0xFF2A2A3D), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(padding: const EdgeInsets.all(25.0), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const Icon(Icons.lightbulb_outline_rounded, color: Colors.amber, size: 30), const SizedBox(width: 10), Text("You can say:", style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))]), const Divider(color: Colors.white24, height: 30), Text(ipuclari, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 16, height: 1.5)), const SizedBox(height: 20), Center(child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: Colors.white24, foregroundColor: Colors.white), child: const Text("Got it!")))])),
    );
  }

  /// Seans özetini alttan açılan sayfada gösterir. Başlıklar A1-A2 öğrencisine Türkçedir.
  void _seansOzetiniGoster(SeansOzeti ozet) {
    final bool turkce = turkceAciklamaSeviyesiMi(_seciliSeviye);
    Widget baslik(IconData ikon, Color renk, String metin) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Row(children: [Icon(ikon, color: renk, size: 20), const SizedBox(width: 8), Expanded(child: Text(metin, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)))]),
        );
    Widget yazi(String metin, {Color renk = Colors.white70, FontWeight? kalinlik}) => Text(metin, style: GoogleFonts.poppins(color: renk, fontSize: 14, height: 1.4, fontWeight: kalinlik));
    showModalBottomSheet(
      context: context, backgroundColor: const Color(0xFF2A2A3D), isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
          child: SingleChildScrollView(
            key: const ValueKey('seans-ozeti'),
            padding: const EdgeInsets.fromLTRB(25, 25, 25, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Icon(Icons.fact_check_rounded, color: Colors.tealAccent, size: 28), const SizedBox(width: 10), Expanded(child: Text(turkce ? "Seans özeti" : "Session feedback", style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)))]),
              const Divider(color: Colors.white24, height: 26),
              if (ozet.gucluYon.isNotEmpty) ...[baslik(Icons.thumb_up_alt_rounded, Colors.greenAccent, turkce ? "İyi yaptığın" : "What you did well"), yazi(ozet.gucluYon)],
              baslik(Icons.edit_note_rounded, Colors.orangeAccent, turkce ? "Düzeltmeler" : "Corrections"),
              if (ozet.duzeltmeler.isEmpty) yazi(turkce ? "Bu sohbette önemli bir hata bulunmadı." : "No important mistakes in this conversation."),
              for (final SeansDuzeltmesi duzeltme in ozet.duzeltmeler)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    yazi("✗ ${duzeltme.yanlis}", renk: Colors.redAccent),
                    yazi("✓ ${duzeltme.dogru}", renk: Colors.greenAccent, kalinlik: FontWeight.w600),
                    if (duzeltme.aciklama.isNotEmpty) yazi(duzeltme.aciklama, renk: Colors.white60),
                  ]),
                ),
              if (ozet.kelimeler.isNotEmpty) ...[
                baslik(Icons.style_rounded, Colors.lightBlueAccent, turkce ? "İşine yarayacak kelimeler" : "Useful words"),
                for (final SeansKelimesi kelime in ozet.kelimeler) Padding(padding: const EdgeInsets.only(bottom: 4), child: yazi(kelime.tr.isEmpty ? kelime.ing : "${kelime.ing} = ${kelime.tr}")),
              ],
              if (ozet.oneri.isNotEmpty) ...[baslik(Icons.flag_rounded, Colors.amber, turkce ? "Sıradaki adım" : "Next step"), yazi(ozet.oneri)],
              const SizedBox(height: 20),
              Center(child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: Colors.white24, foregroundColor: Colors.white), child: Text(turkce ? "Tamam" : "Got it!"))),
            ]),
          ),
        ),
      ),
    );
  }

  // YAPAY ZEKA AYAR PANELİ (BOTTOM SHEET)
  void _aiAyarPaneliniGoster(ThemeData theme, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final colorTitle = theme.textTheme.bodyLarge?.color ?? Colors.white;
          final colorTextSecondary = colorTitle.withValues(alpha: 0.6);
          final colorBg = theme.scaffoldBackgroundColor.withValues(alpha: 0.85);

          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0),
              child: Container(
                padding: const EdgeInsets.all(25.0),
                decoration: BoxDecoration(color: colorBg, border: Border(top: BorderSide(color: theme.primaryColor.withValues(alpha: 0.2)))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: colorTitle.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)))),
                    const SizedBox(height: 25),
                    Text("AI Personality", style: GoogleFonts.poppins(color: colorTitle, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),

                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: _aiModlari.length,
                        itemBuilder: (context, index) {
                          String modId = _aiModlari.keys.elementAt(index);
                          var modData = _aiModlari[modId]!;
                          bool seciliMi = _seciliAiModu == modId;
                          return GestureDetector(
                            onTap: () { setModalState(() => _seciliAiModu = modId); _ayarlariKaydet("mod", modId); },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200), width: 100, margin: const EdgeInsets.only(right: 15),
                              decoration: BoxDecoration(color: seciliMi ? modData["renk"].withValues(alpha: isDark ? 0.2 : 0.1) : colorTitle.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: seciliMi ? modData["renk"] : Colors.transparent)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(modData["ikon"], color: seciliMi ? modData["renk"] : colorTextSecondary, size: 30),
                                  const SizedBox(height: 8),
                                  Text(modData["isim"], textAlign: TextAlign.center, style: GoogleFonts.poppins(color: seciliMi ? (isDark ? Colors.white : Colors.black) : colorTextSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 30),
                    Text("AI Voice", style: GoogleFonts.poppins(color: colorTitle, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 15),

                    SizedBox(
                      height: 100,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: _sesProfilleri.length,
                        itemBuilder: (context, index) {
                          String sesId = _sesProfilleri.keys.elementAt(index);
                          var sesData = _sesProfilleri[sesId]!;
                          bool seciliMi = _seciliSesProfili == sesId;
                          return GestureDetector(
                            onTap: () { setModalState(() => _seciliSesProfili = sesId); _ayarlariKaydet("ses", sesId); },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200), width: 100, margin: const EdgeInsets.only(right: 15),
                              decoration: BoxDecoration(color: seciliMi ? sesData["renk"].withValues(alpha: isDark ? 0.2 : 0.1) : colorTitle.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20), border: Border.all(color: seciliMi ? sesData["renk"] : Colors.transparent)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(sesData["ikon"], color: seciliMi ? sesData["renk"] : colorTextSecondary, size: 30),
                                  const SizedBox(height: 8),
                                  Text(sesData["isim"], textAlign: TextAlign.center, style: GoogleFonts.poppins(color: seciliMi ? (isDark ? Colors.white : Colors.black) : colorTextSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          );
        }
      )
    );
  }

  Widget _buildDrawer(ThemeData theme, bool isDark) {
    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Padding(padding: const EdgeInsets.all(20.0), child: ElevatedButton.icon(onPressed: () { Navigator.pop(context); _konuEkraninaDon(); }, icon: const Icon(Icons.dashboard_customize_rounded, color: Colors.white), label: const Text("Topic Library", style: TextStyle(color: Colors.white, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))))),
            Divider(color: theme.dividerColor),
            Expanded(child: _kayitliSohbetler.isEmpty ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.history_rounded, color: theme.iconTheme.color?.withValues(alpha: 0.2), size: 60), const SizedBox(height: 10), Text("No past conversations", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5)))])) : ListView.builder(itemCount: _kayitliSohbetler.length, itemBuilder: (context, index) { return ListTile(leading: Icon(Icons.chat_bubble_outline_rounded, color: theme.iconTheme.color?.withValues(alpha: 0.7)), title: Text(_kayitliSohbetler[index].konu.isNotEmpty ? _kayitliSohbetler[index].konu : "Saved Conversation ${index + 1}", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.w600)), subtitle: Text("${_kayitliSohbetler[index].mesajlar.length} messages", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5), fontSize: 12)), trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20), onPressed: () => _sohbetiSil(index)), onTap: () => _eskiSohbetiYukle(index)); })),
          ],
        ),
      ),
    );
  }
}
