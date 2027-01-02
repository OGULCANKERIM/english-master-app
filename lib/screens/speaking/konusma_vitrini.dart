part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: konu seçim ekranı (Discovery)
// ==========================================
extension _KonusmaVitrini on _KonusmaPratigiEkraniState {
  Widget _buildVitrinEkrani(ThemeData theme, bool isDark) {
    final colorTitle = theme.textTheme.bodyLarge?.color ?? Colors.white;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Builder(
                  builder: (context) => IconButton(icon: Icon(Icons.menu_rounded, color: colorTitle, size: 30), onPressed: () => Scaffold.of(context).openDrawer()),
                ),
                Text("Discovery", style: GoogleFonts.poppins(color: colorTitle, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.2)),

                GestureDetector(
                  onTap: () => _aiAyarPaneliniGoster(theme, isDark),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _aiModlari[_seciliAiModu]!["renk"].withValues(alpha: 0.2), shape: BoxShape.circle, border: Border.all(color: _aiModlari[_seciliAiModu]!["renk"].withValues(alpha: 0.5))),
                    child: Icon(_aiModlari[_seciliAiModu]!["ikon"], color: _aiModlari[_seciliAiModu]!["renk"], size: 24),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(), itemCount: _kategoriHavuzu.length + 1,
              itemBuilder: (context, sira) {
                // İlk satır: öğrencinin kendi konusunu yazdığı kutu.
                if (sira == 0) return _buildSerbestKonuKutusu(theme, isDark);
                final int index = sira - 1;
                String kategori = _kategoriHavuzu.keys.elementAt(index);
                List<String> konular = _kategoriHavuzu[kategori]!;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 30.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 25.0), child: Text(kategori, style: GoogleFonts.poppins(color: colorTitle, fontSize: 18, fontWeight: FontWeight.w600))),
                      const SizedBox(height: 15),
                      SizedBox(
                        height: 140,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: konular.length,
                          itemBuilder: (context, i) {
                            String konu = konular[i];
                            final colorPrimary = index % 2 == 0 ? theme.primaryColor : (isDark ? Colors.tealAccent.shade400 : Colors.teal.shade600);
                            final colorSecondary = index % 2 == 0 ? theme.primaryColor.withValues(alpha: 0.6) : (isDark ? Colors.teal.shade300 : Colors.tealAccent.shade700);

                            return GestureDetector(
                              onTap: () => _konuyuSecVeBasla(kategori, konu),
                              child: Container(
                                width: 140, margin: const EdgeInsets.only(right: 15), padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [colorPrimary, colorSecondary]),
                                  borderRadius: BorderRadius.circular(25),
                                  boxShadow: [BoxShadow(color: colorPrimary.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                                  border: Border.all(color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.4), width: 1.5)
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle), child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 24)),
                                    const Spacer(),
                                    Text(konu, style: GoogleFonts.poppins(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, height: 1.2), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      )
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

extension _SerbestKonu on _KonusmaPratigiEkraniState {
  /// "Kendi konunu yaz" kutusu: listede olmayan bir konuda sohbet başlatır.
  Widget _buildSerbestKonuKutusu(ThemeData theme, bool isDark) {
    final Color yazi = theme.textTheme.bodyLarge?.color ?? Colors.white;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        decoration: BoxDecoration(color: theme.cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: theme.primaryColor.withValues(alpha: isDark ? 0.4 : 0.25))),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('serbest-konu'),
                controller: _serbestKonu,
                maxLength: serbestKonuSiniri,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _serbestKonuylaBasla(),
                style: GoogleFonts.poppins(color: yazi, fontSize: 15),
                decoration: InputDecoration(
                  border: InputBorder.none, counterText: "", isDense: true,
                  labelText: "Kendi konunu yaz",
                  labelStyle: GoogleFonts.poppins(color: yazi.withValues(alpha: 0.6), fontSize: 14),
                  hintText: "My favourite food",
                  hintStyle: GoogleFonts.poppins(color: yazi.withValues(alpha: 0.35), fontSize: 14),
                ),
              ),
            ),
            IconButton(key: const ValueKey('serbest-konu-basla'), tooltip: "Bu konuda konuş", icon: Icon(Icons.arrow_circle_right_rounded, color: theme.primaryColor, size: 34), onPressed: _serbestKonuylaBasla),
          ],
        ),
      ),
    );
  }
}
