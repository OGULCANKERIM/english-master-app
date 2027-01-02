part of '../kelime_modulu.dart';

// ==========================================
// WORD VAULT: kartların çevresindeki parçalar (ilerleme, kaydırma hedefleri,
// alt düğmeler, yan menü, filtre penceresi, oturum istatistikleri)
// ==========================================
extension _KelimePanelleri on _SeviyeliKelimeEkraniState {
  // YENİ: Oturum İstatistikleri (Kelimeler nereye gidiyor?)
  void _istatistikleriGoster() {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(color: theme.cardColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(35))),
          child: Column(
            children: [
              Container(margin: const EdgeInsets.only(top: 15, bottom: 20), height: 5, width: 60, decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(10))),
              Text("Deck Statistics", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
              const SizedBox(height: 10),

              Expanded(
                child: DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        labelColor: theme.primaryColor, unselectedLabelColor: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5), indicatorColor: theme.primaryColor,
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        tabs: [
                          Tab(text: "Vault (${ogrenilenKelimeler.length})", icon: const Icon(Icons.check_circle_rounded)),
                          Tab(text: "Remaining (${kelimeDestesi.length})", icon: const Icon(Icons.loop_rounded)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: TabBarView(
                          children: [
                            // ÖĞRENİLENLER LİSTESİ (Vault)
                            ogrenilenKelimeler.isEmpty
                              ? Center(child: Text("You haven't mastered any words yet.\nSwipe UP to ascend them here!", textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5))))
                              : ListView.builder(
                                  padding: const EdgeInsets.all(15), itemCount: ogrenilenKelimeler.length,
                                  itemBuilder: (context, index) {
                                    final k = ogrenilenKelimeler[index];
                                    return ListTile(
                                      leading: const Icon(Icons.rocket_launch_rounded, color: Colors.amberAccent),
                                      title: Text(alan(k, "ing"), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                      subtitle: Text(alan(k, "tr")),
                                      trailing: IconButton(icon: const Icon(Icons.volume_up_rounded), onPressed: () => metniOku(alan(k, "ing"))),
                                    );
                                  },
                                ),
                            // KALANLAR LİSTESİ (Remaining)
                            kelimeDestesi.isEmpty
                              ? Center(child: Text("Deck is empty!\nCongratulations!", textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.5))))
                              : ListView.builder(
                                  padding: const EdgeInsets.all(15), itemCount: kelimeDestesi.length,
                                  itemBuilder: (context, index) {
                                    final k = kelimeDestesi[index];
                                    return ListTile(
                                      leading: Icon(Icons.access_time_filled_rounded, color: theme.primaryColor.withValues(alpha: 0.5)),
                                      title: Text(alan(k, "ing"), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7))),
                                      subtitle: const Text("Waiting in cycle..."),
                                    );
                                  },
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      }
    );
  }

  Route _alttanKayarakGecis(Widget gidilecekSayfa) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => gidilecekSayfa,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(position: animation.drive(Tween(begin: const Offset(0.0, 1.0), end: Offset.zero).chain(CurveTween(curve: Curves.easeOutQuart))), child: child);
      }, transitionDuration: const Duration(milliseconds: 600),
    );
  }

  void _pencereAc({required String baslik, required List<String> liste, required String seciliDeger, required Function(String) onSecim, Map<String, Color>? renkler}) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: theme.cardColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(baslik, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: theme.primaryColor), textAlign: TextAlign.center),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center, spacing: 8, runSpacing: 8,
                children: liste.map((String item) {
                  String label = item; if (baslik.contains("Type") && turEtiketleri.containsKey(item)) label = turEtiketleri[item]!.split(" ")[0];
                  bool isSelected = seciliDeger == item;
                  return ChoiceChip(
                    label: Text(label),
                    labelStyle: TextStyle(color: isSelected ? Colors.white : theme.textTheme.bodyLarge?.color, fontWeight: FontWeight.bold, fontSize: 13),
                    selected: isSelected, selectedColor: isSelected ? theme.primaryColor : theme.cardColor, backgroundColor: theme.cardColor,
                    side: BorderSide(color: isSelected ? theme.primaryColor : theme.textTheme.bodyLarge!.color!.withValues(alpha: 0.2)),
                    onSelected: (bool selected) { onSecim(item); Navigator.of(context).pop(); }, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [TextButton(child: Text("Close", style: TextStyle(color: theme.textTheme.bodyLarge?.color)), onPressed: () => Navigator.of(context).pop())],
        );
      },
    );
  }

  Widget _buildIlerlemeEkrani(ThemeData theme) {
    int total = ogrenilenKelimeler.length + kelimeDestesi.length;
    double progress = total == 0 ? 0 : (ogrenilenKelimeler.length / total);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(zorModu ? "Zorlandıklarım" : "Mastery Progress", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6), fontSize: 13, fontWeight: FontWeight.bold)),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 500),
                style: TextStyle(color: aktifAuraRengi, fontSize: 13, fontWeight: FontWeight.bold),
                child: Text("${ogrenilenKelimeler.length} / $total Learned"),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: aktifAuraRengi.withValues(alpha: 0.1), valueColor: AlwaysStoppedAnimation<Color>(aktifAuraRengi)),
          ),
          // Üstteki kart bugün tekrarı gelen bir zor kelimeyse bunu söyler.
          if (kelimeDestesi.isNotEmpty && _tekrariGelenler.contains(TekrarDestesi.anahtar(alan(kelimeDestesi[0], "ing"))))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.replay_rounded, size: 16, color: theme.colorScheme.secondary), const SizedBox(width: 6),
                Flexible(child: Text("Tekrar zamanı: bu kelimede daha önce zorlandın", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: theme.colorScheme.secondary, fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _buildVerticalPortal(bool isUp, ThemeData theme) {
    Color glowColor = isUp ? aktifAuraRengi : Colors.redAccent.shade700;
    IconData portalIcon = isUp ? Icons.check_circle_rounded : Icons.all_inclusive_rounded;
    String portalText = isUp ? "ASCEND TO VAULT\n(Knew it)" : "RETURN TO CYCLE\n(Review later)";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: glowColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(40),
        border: Border.all(color: glowColor.withValues(alpha: 0.5), width: 3),
        boxShadow: [BoxShadow(color: glowColor.withValues(alpha: 0.2), blurRadius: 40, spreadRadius: 10)]
      ),
      alignment: isUp ? Alignment.bottomCenter : Alignment.topCenter,
      padding: const EdgeInsets.all(50),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(portalIcon, color: glowColor, size: 70), const SizedBox(height: 15),
          Text(portalText, style: GoogleFonts.poppins(color: glowColor, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2), textAlign: TextAlign.center)
        ],
      ),
    );
  }

  Widget _buildTebriklerEkrani(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.emoji_events_rounded, size: 120, color: Colors.amber.shade400), const SizedBox(height: 20),
        Text("Amazing!", style: GoogleFonts.poppins(fontSize: 40, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)), const SizedBox(height: 10),
        Text(zorModu ? "Zorlandığın kelimeleri bu oturumda bitirdin." : "You mastered $seciliSeviye level words for this session.", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6))), const SizedBox(height: 40),
        ElevatedButton.icon(
          onPressed: () { _desteyiHazirla(); }, icon: const Icon(Icons.refresh_rounded), label: const Text("Study Again", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))
        )
      ],
    );
  }

  /// Seçili seviye, tür ve harfe uyan kelime yokken gösterilir (tebrik ekranı değil).
  Widget _buildBosSuzgecEkrani(ThemeData theme) {
    if (zorModu) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sentiment_satisfied_alt_rounded, size: 90, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.4)), const SizedBox(height: 20),
            Text("Zorlandığın kelime yok", textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)), const SizedBox(height: 10),
            Text("Bir kartı aşağı kaydırdığında ya da testte yanlış yaptığında kelime buraya eklenir ve aralıklı olarak yeniden sorulur.", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6))),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () { _yenile(() { zorModu = false; }); _desteyiHazirla(); }, icon: const Icon(Icons.style_rounded), label: const Text("Bütün kelimelere dön", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))
            ),
          ],
        ),
      );
    }
    final bool suzgecVar = seciliTur != "All" || seciliHarf != "All";
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.filter_alt_off_rounded, size: 90, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.4)), const SizedBox(height: 20),
          Text(suzgecVar ? "Bu süzgeçte kelime yok" : "Bu seviyede henüz kelime yok", textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)), const SizedBox(height: 10),
          Text(
            suzgecVar ? "$seciliSeviye seviyesinde seçtiğin tür ve harfe uyan kelime bulunamadı." : "$seciliSeviye seviyesi için kelime eklenmemiş. Sağ üstteki menüden başka bir seviye seçebilirsin.",
            textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6)),
          ),
          if (suzgecVar) ...[
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () { _yenile(() { seciliTur = "All"; seciliHarf = "All"; }); _desteyiHazirla(); }, icon: const Icon(Icons.filter_alt_off_rounded), label: const Text("Süzgeçleri temizle", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(backgroundColor: theme.primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)))
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomControls(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 25, left: 30, right: 30, top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: () => _kartKaydirildi(DismissDirection.down),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardColor, shape: BoxShape.circle,
                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5), width: 2.5),
                boxShadow: [BoxShadow(color: Colors.redAccent.withValues(alpha: 0.2), blurRadius: 15, offset: const Offset(0, 5))]
              ),
              child: const Icon(Icons.all_inclusive_rounded, color: Colors.redAccent, size: 36),
            ),
          ),

           GestureDetector(
            onTap: () => _kartKaydirildi(DismissDirection.up),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardColor, shape: BoxShape.circle,
                border: Border.all(color: aktifAuraRengi.withValues(alpha: 0.6), width: 2.5),
                boxShadow: [BoxShadow(color: aktifAuraRengi.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))]
              ),
              child: Icon(Icons.check_circle_rounded, color: aktifAuraRengi, size: 36),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer(ThemeData theme) {
    return Drawer(
      backgroundColor: theme.cardColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [theme.primaryColor, theme.colorScheme.secondary])),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.style_rounded, size: 60, color: Colors.white), const SizedBox(height: 10), Text("Word Vault", style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))])
          ),
          ListTile(
            leading: Icon(Icons.quiz_rounded, color: theme.colorScheme.secondary, size: 28),
            title: Text("Vocabulary Test", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.w600)),
            onTap: () { Navigator.pop(context); if (tumKelimeler.isNotEmpty) { _okumayiDurdur(); Navigator.push(context, _alttanKayarakGecis(TestEkrani(tumKelimeler: tumKelimeler))); } else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen bekleyin!"))); } }
          ),
          ListTile(
            leading: Icon(Icons.data_exploration_rounded, color: Colors.amberAccent, size: 28),
            title: Text("Mastery Stats", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.w600)),
            onTap: () { Navigator.pop(context); _istatistikleriGoster(); } // YENİ: DRAWER İSTATİSTİK BUTONU
          ),
          ListTile(
            leading: Icon(Icons.refresh, color: theme.primaryColor, size: 28),
            title: Text("Refresh Cards", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.w600)),
            onTap: () { Navigator.pop(context); kelimeleriGetir(); }
          ),
          // Zorlandıklarım: aşağı kaydırılan ve testte yanlış yapılan kelimeler. Açıkken deste yalnızca
          // bu kelimelerden kurulur (tekrarı gelenler önde); yeniden dokununca bütün kelimelere dönülür.
          ValueListenableBuilder<TekrarDestesi>(
            valueListenable: TekrarServisi.varsayilan.deste,
            builder: (context, zorlar, _) {
              final int gelen = zorlar.tekrariGelenler(TekrarServisi.varsayilan.bugun).length;
              return ListTile(
                key: const ValueKey('zorlandiklarim'),
                leading: Icon(zorModu ? Icons.check_box_rounded : Icons.replay_circle_filled_rounded, color: Colors.redAccent, size: 28),
                title: Text("Zorlandıklarım", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 16, fontWeight: FontWeight.w600)),
                subtitle: Text(zorlar.bosMu ? "Henüz zorlandığın kelime yok" : "${zorlar.sayi} kelime · bugün tekrar: $gelen", style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.6), fontSize: 12)),
                onTap: () { Navigator.pop(context); _yenile(() { zorModu = !zorModu; }); _desteyiHazirla(); },
              );
            },
          ),
          Divider(thickness: 1, color: theme.textTheme.bodyLarge!.color!.withValues(alpha: 0.1)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: Text("FILTERS", style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge!.color!.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2))),
           _buildFilterTile(theme, "Level", Icons.bar_chart_rounded, seciliSeviye, seviyeListesi, seviyeRenkleri, (val) { _yenile(() { seciliSeviye = val; }); _desteyiHazirla(); }),
          _buildFilterTile(theme, "Letter", Icons.sort_by_alpha_rounded, seciliHarf == "All" ? "A-Z" : seciliHarf, alfabeListesi, null, (val) { _yenile(() { seciliHarf = val; }); _desteyiHazirla(); }, isLetter: true),
          _buildFilterTile(theme, "Word Type", Icons.category_rounded, turEtiketleri[seciliTur]?.split(" ")[0] ?? "Type", turEtiketleri.keys.toList(), turRenkleri, (val) { _yenile(() { seciliTur = val; }); _desteyiHazirla(); }),
        ],
      ),
    );
  }

  Widget _buildFilterTile(ThemeData theme, String title, IconData icon, String currentVal, List<String> list, Map<String, Color>? colors, Function(String) onSelect, {bool isLetter = false}) {
    Color badgeColor = theme.primaryColor;
    if (colors != null && colors.containsKey(currentVal)) { badgeColor = colors[currentVal]!; } else if (isLetter) { badgeColor = theme.colorScheme.secondary; }

    return ListTile(
      leading: Icon(icon, color: badgeColor),
      title: Text(title, style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 15, fontWeight: FontWeight.w500)),
      trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(12)), child: Text(currentVal, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
      onTap: () { _pencereAc(baslik: "Select $title", liste: list, seciliDeger: isLetter ? (currentVal == "A-Z" ? "All" : currentVal) : currentVal, renkler: colors, onSecim: onSelect); }
    );
  }
}
