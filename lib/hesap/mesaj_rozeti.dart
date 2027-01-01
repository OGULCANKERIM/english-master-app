import 'package:flutter/material.dart';

import 'mesaj_servisi.dart';

// ==========================================
// MESAJ ROZETİ (ana menü başlığı için)
// ==========================================

/// Rozette yazacak metin: okunmamış yoksa boş, 99'a kadar sayının kendisi, fazlası "99+".
String okunmamisRozetMetni(int sayi) {
  if (sayi <= 0) return '';
  return sayi > 99 ? '99+' : '$sayi';
}

/// Mesaj düğmesinin ipucu ve ekran okuyucu etiketi.
String mesajRozetiEtiketi(int sayi) => sayi <= 0 ? 'Mesajlar' : '$sayi okunmamış mesaj';

/// Yuvarlak mesaj düğmesi; okunmamış mesaj varsa sağ üstünde sayısı yazar.
class MesajRozeti extends StatefulWidget {
  const MesajRozeti({super.key, required this.onTap, this.sayi});

  final VoidCallback onTap;

  /// Okunmamış mesaj sayısı. Verilmezse [MesajServisi.okunmamisSayisiniIzle]
  /// dinlenir; o akış giriş ya da Firebase yokken hata vermez, 0 yayınlar.
  final Stream<int>? sayi;

  @override
  State<MesajRozeti> createState() => _MesajRozetiState();
}

class _MesajRozetiState extends State<MesajRozeti> {
  late Stream<int> _sayi = widget.sayi ?? MesajServisi.okunmamisSayisiniIzle();

  @override
  void didUpdateWidget(MesajRozeti eski) {
    super.didUpdateWidget(eski);
    if (widget.sayi != eski.sayi) {
      _sayi = widget.sayi ?? MesajServisi.okunmamisSayisiniIzle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final koyu = theme.brightness == Brightness.dark;
    return StreamBuilder<int>(
      stream: _sayi,
      builder: (context, anlik) {
        final sayi = anlik.data ?? 0;
        final etiket = mesajRozetiEtiketi(sayi);
        final metin = okunmamisRozetMetni(sayi);
        return Semantics(
          button: true,
          label: etiket,
          child: Tooltip(
            message: etiket,
            excludeFromSemantics: true,
            child: GestureDetector(
              onTap: widget.onTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withValues(alpha: koyu ? 0.3 : 0.05),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(Icons.forum_rounded, color: theme.primaryColor, size: 24),
                  ),
                  // Sağ kenarı sabittir, uzadıkça sola büyür: yandaki düğmenin üstüne binmez.
                  if (metin.isNotEmpty)
                    Positioned(
                      top: -4,
                      right: -4,
                      // Sayı etikette zaten okunuyor; ekran okuyucu ikinci kez söylemesin.
                      child: ExcludeSemantics(
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            metin,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, height: 1.2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
