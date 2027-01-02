part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: sohbet ekranı (mesaj balonları, yazı ve ses çubuğu)
// ==========================================
extension _SohbetGorunumu on _KonusmaPratigiEkraniState {
  /// Liste alttan bu kadar yakındaysa "en altta" sayılır.
  static const double _altEsigi = 80;

  /// Sohbet listesini son mesaja kaydırır. Kullanıcı yukarı kaydırmış eski mesajları okuyorsa
  /// dokunmaz; [zorla] true ise (kendi mesajını gönderdi, sohbet açıldı) her durumda kaydırır.
  /// [aninda] true ise canlandırma yapılmaz (klavye açılırken liste klavyeyi izlesin diye).
  void _altaKaydir({bool zorla = false, bool aninda = false, int kalanDeneme = 3}) {
    if (zorla) _altaYapisik = true;
    if (!_altaYapisik) return;
    // Yeni mesaj çizildikten sonra kaydırılır; alt sınır ancak o zaman bellidir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_kaydirma.hasClients || !_altaYapisik) return;
      final ScrollPosition konum = _kaydirma.position;
      if (konum.extentAfter <= 0) return;
      if (aninda) {
        _kaydirma.jumpTo(konum.maxScrollExtent);
        // Uzun listede alt sınır tahminidir; alttaki mesajlar çizilince yeniden bakılır.
        if (kalanDeneme > 0) _altaKaydir(aninda: true, kalanDeneme: kalanDeneme - 1);
        return;
      }
      _kaydirma
          .animateTo(konum.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
          .then((_) {
        // Uzaktan gelindiyse (tahmini alt sınır) kalan aralık kapatılır.
        if (mounted) _altaKaydir(aninda: true);
      });
    });
  }

  /// Kullanıcının listeyi elle kaydırmasını izler.
  bool _kaydirmayiIzle(ScrollNotification bildirim) {
    if (bildirim.depth != 0) return false;
    if (bildirim is ScrollStartNotification && bildirim.dragDetails != null) {
      // Kullanıcı listeyi tuttu: en alta dönene kadar gelen yanıt listeyi çekmez.
      _altaYapisik = false;
    } else if (bildirim is ScrollEndNotification && bildirim.metrics.extentAfter < _altEsigi) {
      _altaYapisik = true;
    }
    return false;
  }

  Widget _buildSohbetEkrani(ThemeData theme, bool isDark) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 10, bottom: 15, left: 10, right: 20),
          decoration: BoxDecoration(
            color: theme.cardColor,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05), blurRadius: 10, offset: const Offset(0, 5))]
          ),
          child: Row(
            children: [
              IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.iconTheme.color), onPressed: _konuEkraninaDon),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Topic:", style: GoogleFonts.poppins(color: theme.primaryColor, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5)), Text(_seciliKonu, style: GoogleFonts.poppins(color: theme.textTheme.bodyLarge?.color, fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)])),

              // Seans özeti: en az bir tur konuşulduysa görünür. Öğrenci isteyince tek istekle alınır.
              if (_turSayisi >= 1)
                _ozetBekleniyor
                    ? const SizedBox(width: 48, height: 48, child: Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 2)))
                    : IconButton(key: const ValueKey('seans-ozeti-dugmesi'), tooltip: "Seans özeti (Feedback)", icon: Icon(Icons.fact_check_rounded, color: theme.primaryColor), onPressed: _seansOzetiIste),
              PopupMenuButton<String>(
                icon: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)), child: Text(_seciliSeviye, style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold))),
                color: theme.cardColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), offset: const Offset(0, 50),
                onSelected: (yeni) { _yenile(() => _seciliSeviye = yeni); _yeniSohbetBaslat(); },
                itemBuilder: (context) => _seviyeler.map((s) => PopupMenuItem<String>(value: s, child: Text("Level $s", style: TextStyle(color: s == _seciliSeviye ? theme.primaryColor : theme.textTheme.bodyLarge?.color)))).toList(),
              )
            ],
          ),
        ),
        // En az bir tur konuşulduysa sohbet eğitmene haber verilebilir: yalnızca konu, tur sayısı ve
        // seviye gider, konuşmanın içeriği gitmez. Giriş yoksa, eğitmen seçilmemişse ya da hesap
        // eğitmense şerit hiç çizilmez. Kimlik tur sayısını da taşır: aynı özet iki kez gönderilemez,
        // sohbet sürünce yeni özet gönderilebilir.
        if (_hocaHedefi != null && _turSayisi >= 1)
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, top: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: HocamaGonderDugmesi(
                sonucKimligi: '$_sohbetKimligi-$_turSayisi',
                metinUret: () => voiceStudioMesaji(konu: _seciliKonu, turSayisi: _turSayisi, seviye: _seciliSeviye),
                hedefBul: () async => _hocaHedefi,
                gonderici: widget.hocaGonderici,
              ),
            ),
          ),
        Expanded(
          child: LayoutBuilder(builder: (context, kisit) {
            // Klavye açılınca ya da yazma göstergesi çıkınca liste daralır; son mesaj görünür kalır.
            if (kisit.maxHeight < _listeYuksekligi) _altaKaydir(aninda: true);
            _listeYuksekligi = kisit.maxHeight;
            return NotificationListener<ScrollNotification>(
              onNotification: _kaydirmayiIzle,
              child: ListView.builder(
                  controller: _kaydirma,
                  padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 20), itemCount: _mesajlar.length,
                  itemBuilder: (context, index) {
                    final mesaj = _mesajlar[index];
                    final isSen = mesaj["gonderen"] == "Sen";
                    final isHata = mesaj["gonderen"] == "Hata";
                    return Align(
                      alignment: isSen ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.only(bottom: 20, left: isSen ? 50 : 0, right: isSen ? 0 : 50),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        decoration: BoxDecoration(
                          gradient: isSen ? LinearGradient(colors: [theme.primaryColor, theme.primaryColor.withValues(alpha: 0.8)]) : null,
                          color: isSen ? null : theme.cardColor,
                          boxShadow: [BoxShadow(color: isSen ? theme.primaryColor.withValues(alpha: 0.3) : Colors.black.withValues(alpha: isDark ? 0.2 : 0.05), blurRadius: 10, offset: const Offset(0, 5))],
                          borderRadius: BorderRadius.only(topLeft: const Radius.circular(25), topRight: const Radius.circular(25), bottomLeft: Radius.circular(isSen ? 25 : 5), bottomRight: Radius.circular(isSen ? 5 : 25)),
                          border: isSen ? null : Border.all(color: isHata ? Colors.orange.withValues(alpha: 0.7) : theme.dividerColor.withValues(alpha: isDark ? 0.1 : 0.4), width: 1)
                        ),
                        child: Column(
                          crossAxisAlignment: isSen ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(mesaj["metin"]!, style: GoogleFonts.poppins(color: isSen ? Colors.white : theme.textTheme.bodyLarge?.color, fontSize: 15)),
                            if (!isSen && !isHata) ...[
                              const SizedBox(height: 12),
                              GestureDetector(onTap: () => _ceviriYap(index, mesaj["metin"]!), child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: theme.primaryColor.withValues(alpha: 0.2))), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.g_translate_rounded, color: theme.primaryColor, size: 14), const SizedBox(width: 5), Text("Translate", style: GoogleFonts.poppins(color: theme.primaryColor, fontSize: 12))]))),
                              if (mesaj["ceviriGoster"] == "yukleniyor") Padding(padding: const EdgeInsets.only(top: 10.0), child: SizedBox(width: 15, height: 15, child: CircularProgressIndicator(color: theme.primaryColor, strokeWidth: 2))),
                              if (mesaj["ceviriGoster"] == "true" && mesaj["ceviri"] != null) Padding(padding: const EdgeInsets.only(top: 10.0), child: Text(mesaj["ceviri"]!, style: GoogleFonts.poppins(color: isDark ? Colors.greenAccent : Colors.green.shade700, fontSize: 14, fontStyle: FontStyle.italic))),
                            ]
                          ],
                        ),
                      ),
                    );
                  },
                ),
            );
          }),
        ),
        if (_aiDusunuyor) Padding(padding: const EdgeInsets.all(8.0), child: CircularProgressIndicator(color: theme.primaryColor)),

        _buildYaziCubugu(theme, isDark),
      ],
    );
  }

  // YAZI + SES ÇUBUĞU: söylenen yazı kutusuna düşer; kutuya elle de yazılabilir.
  Widget _buildYaziCubugu(ThemeData theme, bool isDark) {
    final Color yaziRengi = theme.textTheme.bodyLarge?.color ?? Colors.white;
    final Color dinlemeRengi = isDark ? Colors.greenAccent : Colors.green.shade700;

    Widget kucukDugme({required IconData ikon, required String ipucu, required VoidCallback onTap, Color? renk, bool dolu = false}) {
      return Tooltip(
        message: ipucu,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: (renk ?? yaziRengi).withValues(alpha: dolu ? 0.2 : 0.06), shape: BoxShape.circle),
            child: Icon(ikon, color: renk ?? yaziRengi.withValues(alpha: 0.6), size: 22),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(left: 14, right: 14, bottom: 12, top: 4),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: theme.cardColor.withValues(alpha: isDark ? 0.95 : 1.0),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.1), blurRadius: 25, offset: const Offset(0, 10))],
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _isListening ? dinlemeRengi.withValues(alpha: 0.7) : Colors.white.withValues(alpha: isDark ? 0.05 : 0.5), width: _isListening ? 1.5 : 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isListening)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      _SesDalgasi(duzey: _sesDuzeyi, renk: dinlemeRengi),
                      const SizedBox(width: 10),
                      Expanded(child: Text("Listening… take your time. Tap ■ when you finish.", style: GoogleFonts.poppins(color: dinlemeRengi, fontSize: 12, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              TextField(
                controller: _yazi,
                focusNode: _yaziOdak,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                style: GoogleFonts.poppins(color: yaziRengi, fontSize: 15),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: _isListening ? "Speak now…" : "Tap the mic and speak, or type here",
                  hintStyle: GoogleFonts.poppins(color: yaziRengi.withValues(alpha: 0.4), fontSize: 14),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  kucukDugme(ikon: Icons.refresh_rounded, ipucu: "Yeni sohbet", onTap: _yeniSohbetBaslat),
                  const SizedBox(width: 8),
                  _ipucuBekleniyor
                      ? const SizedBox(width: 44, height: 44, child: Padding(padding: EdgeInsets.all(11), child: CircularProgressIndicator(color: Colors.amber, strokeWidth: 2)))
                      : kucukDugme(ikon: Icons.lightbulb_rounded, ipucu: "Ne diyebilirim?", onTap: _ipucuIste, renk: Colors.amber, dolu: true),
                  const SizedBox(width: 8),
                  kucukDugme(
                    ikon: _otomatikGonder ? Icons.bolt_rounded : Icons.edit_note_rounded,
                    ipucu: _otomatikGonder ? "Otomatik gönder açık" : "Otomatik gönder kapalı",
                    onTap: _otomatikGonderiDegistir,
                    renk: _otomatikGonder ? theme.primaryColor : null,
                    dolu: _otomatikGonder,
                  ),
                  const Spacer(),
                  // Kutuda yazı varsa gönder düğmesi görünür.
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _yazi,
                    builder: (context, deger, _) {
                      if (deger.text.trim().isEmpty || _aiDusunuyor) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Semantics(
                          button: true,
                          label: "Gönder",
                          child: InkResponse(
                            onTap: _yazilaniGonder,
                            radius: 28,
                            child: Container(
                              width: 48, height: 48,
                              decoration: BoxDecoration(color: theme.primaryColor.withValues(alpha: 0.18), shape: BoxShape.circle, border: Border.all(color: theme.primaryColor.withValues(alpha: 0.6))),
                              child: Icon(Icons.send_rounded, color: theme.primaryColor, size: 22),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Semantics(
                    button: true,
                    label: _isListening ? "Dinlemeyi bitir" : "Konuşmaya başla",
                    child: GestureDetector(
                      onTap: _mikrofonuTetikle,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: _isListening ? 64 : 58, height: _isListening ? 64 : 58,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: _isListening ? (isDark ? [Colors.greenAccent.shade400, Colors.tealAccent.shade400] : [Colors.green.shade500, Colors.teal.shade500]) : [theme.primaryColor, theme.primaryColor.withValues(alpha: 0.8)]),
                          shape: BoxShape.circle,
                          boxShadow: [if (_isListening) BoxShadow(color: Colors.greenAccent.withValues(alpha: 0.5), blurRadius: 20, spreadRadius: 4) else BoxShadow(color: theme.primaryColor.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: Icon(_isListening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mikrofonun duyduğu sese göre oynayan küçük dalga göstergesi.
class _SesDalgasi extends StatelessWidget {
  const _SesDalgasi({required this.duzey, required this.renk});

  final ValueListenable<double> duzey;
  final Color renk;

  static const List<double> _agirliklar = [0.5, 0.85, 1.0, 0.7, 0.45];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ValueListenableBuilder<double>(
        valueListenable: duzey,
        builder: (context, deger, _) => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (final agirlik in _agirliklar)
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                width: 4,
                height: 5 + 17 * deger * agirlik,
                decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ),
    );
  }
}
