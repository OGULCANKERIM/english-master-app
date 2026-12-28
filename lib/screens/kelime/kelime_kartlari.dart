part of '../kelime_modulu.dart';

// ==========================================
// WORD VAULT: kelime kartları (ön yüz, arka yüz, çevirme ve arka plan kartları)
// ==========================================
extension _KelimeKartlari on _SeviyeliKelimeEkraniState {
  Widget _buildAnimatedBackgroundCard(dynamic kelimeVerisi, int index, ThemeData theme, bool isDark) {
    double targetScale = index == 1 ? 0.92 : 0.85;
    double startScale = index == 1 ? 0.85 : 0.78;
    double targetOffset = index == 1 ? 20.0 : 40.0;
    double startOffset = index == 1 ? 40.0 : 60.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey("bg_${index}_${kelimeVerisi['ing']}"),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, val, child) {
        return Transform.translate(
          offset: Offset(0, startOffset + (targetOffset - startOffset) * val),
          child: Transform.scale(
            scale: startScale + (targetScale - startScale) * val,
            child: child,
          ),
        );
      },
      child: _buildStaticDepthCard(kelimeVerisi, theme, isDark),
    );
  }

  Widget _buildFrontCardAnimated(dynamic kelimeVerisi, ThemeData theme, bool isDark) {
    return TweenAnimationBuilder<double>(
      key: ValueKey("front_${kelimeVerisi['ing']}"),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack, // Öne gelirken hafif bir yaylanma (bounce) efekti
      builder: (context, val, child) {
        return Transform.translate(
          offset: Offset(0, 20.0 * (1 - val)),
          child: Transform.scale(
            scale: 0.92 + (0.08 * val),
            child: child,
          ),
        );
      },
      child: _build3DFlipCard(kelimeVerisi, theme, isDark),
    );
  }

  Widget _build3DFlipCard(dynamic kelimeVerisi, ThemeData theme, bool isDark) {
    return GestureDetector(
      onTap: () {
        _yenile(() => anlamigoster = !anlamigoster);
      },
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: anlamigoster ? 1 : 0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutBack,
        builder: (context, double val, child) {
          bool isBack = val >= 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..setEntry(3, 2, 0.0015)..rotateY(val * pi),
            child: isBack
                ? Transform(alignment: Alignment.center, transform: Matrix4.identity()..rotateY(pi), child: _buildCardBack(kelimeVerisi, theme, isDark))
                : _buildCardFront(kelimeVerisi, theme, isDark),
          );
        },
      ),
    );
  }

  Widget _buildStaticDepthCard(dynamic kelimeVerisi, ThemeData theme, bool isDark) {
    Color staticTurRengi = turRenkleri[alan(kelimeVerisi, "type")] ?? theme.primaryColor;
    return Container(
      height: 480, width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(40),
        border: Border.all(color: staticTurRengi.withValues(alpha: 0.1), width: 1.5)
      ),
    );
  }

  Widget _buildCardFront(dynamic kelimeVerisi, ThemeData theme, bool isDark) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      height: 480, width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 24), padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: theme.cardColor, borderRadius: BorderRadius.circular(40),
        border: Border.all(color: aktifAuraRengi.withValues(alpha: isDark ? 0.4 : 0.2), width: 2.5),
        boxShadow: [BoxShadow(color: aktifAuraRengi.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 40, offset: const Offset(0, 15))]
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: aktifAuraRengi.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: aktifAuraRengi.withValues(alpha: 0.5))),
              child: Text(turEtiketleri[alan(kelimeVerisi, "type")]?.split("(")[0] ?? (alan(kelimeVerisi, "type").isEmpty ? "?" : alan(kelimeVerisi, "type")), style: TextStyle(color: aktifAuraRengi, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.5))
            )
          ),
          const Spacer(),
          Text(alan(kelimeVerisi, "ing"), style: GoogleFonts.poppins(fontSize: 50, fontWeight: FontWeight.w800, color: theme.textTheme.bodyLarge?.color), textAlign: TextAlign.center),
          const SizedBox(height: 15),
          IconButton(icon: Icon(Icons.volume_up_rounded, size: 45, color: aktifAuraRengi), onPressed: () { metniOku(alan(kelimeVerisi, "ing")); }),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
            decoration: BoxDecoration(color: aktifAuraRengi.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20)),
            child: Text("Tap card to flip", style: TextStyle(color: aktifAuraRengi.withValues(alpha: 0.8), fontSize: 14, fontWeight: FontWeight.w600)),
          )
        ],
      ),
    );
  }

  Widget _buildCardBack(dynamic kelimeVerisi, ThemeData theme, bool isDark) {
    String kelime = alan(kelimeVerisi, "ing");
    String? resimUrl = kelimeResimleri[kelime];

    Widget resimWidget;
    if (resimUrl == null || resimUrl == "loading") {
      resimWidget = Center(child: CircularProgressIndicator(color: aktifAuraRengi, strokeWidth: 2));
    } else if (resimUrl == "not_found") {
      resimWidget = Icon(Icons.lightbulb_rounded, color: aktifAuraRengi, size: 50);
    } else {
      resimWidget = ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          resimUrl,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Icon(Icons.image_not_supported_rounded, size: 40, color: aktifAuraRengi.withValues(alpha: 0.5)),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      height: 480, width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 24), padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: aktifAuraRengi.withValues(alpha: isDark ? 0.12 : 0.05), borderRadius: BorderRadius.circular(40),
        border: Border.all(color: aktifAuraRengi.withValues(alpha: 0.5), width: 2.5),
        boxShadow: [BoxShadow(color: aktifAuraRengi.withValues(alpha: 0.2), blurRadius: 40, spreadRadius: 5)]
      ),
      child: Column(
        children: [
          Expanded(
            flex: 4,
            child: Container(
              width: double.infinity,
              decoration: resimUrl == "not_found" ? null : BoxDecoration(color: aktifAuraRengi.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20)),
              child: resimWidget,
            )
          ),
          const SizedBox(height: 15),
          Text(alan(kelimeVerisi, "tr"), style: TextStyle(fontSize: 28, color: aktifAuraRengi, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          const SizedBox(height: 15),
          if (alan(kelimeVerisi, "sentence").isNotEmpty) Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(color: theme.cardColor.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(20), border: Border.all(color: aktifAuraRengi.withValues(alpha: 0.2))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(child: Text("\"${alan(kelimeVerisi, "sentence")}\"", textAlign: TextAlign.center, style: GoogleFonts.lora(fontSize: 16, fontStyle: FontStyle.italic, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.9)))),
                IconButton(icon: Icon(Icons.volume_down_rounded, size: 24, color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.7)), onPressed: () => metniOku(alan(kelimeVerisi, "sentence")))
              ]
            ),
          ),
          const SizedBox(height: 15),
          Text("Swipe UP to Ascend\nSwipe DOWN to Drop", textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyLarge?.color?.withValues(alpha: 0.4), fontSize: 12, fontWeight: FontWeight.bold, height: 1.3))
        ],
      ),
    );
  }
}
