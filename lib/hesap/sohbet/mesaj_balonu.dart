import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../giris_ekrani.dart';
import '../mesaj_servisi.dart';
import 'baglanti.dart';
import 'sohbet_mantigi.dart';

/// Bağlantıyı açar; açılamadıysa false döner ya da hata atar.
typedef BaglantiAcici = Future<bool> Function(Uri adres);

/// Bağlantıyı uygulamanın dışında (tarayıcı, Meet, Zoom) açar.
Future<bool> baglantiyiDisaridaAc(Uri adres) => launchUrl(adres, mode: LaunchMode.externalApplication);

/// Gün ayırıcısı: "Bugün", "Dün" ya da tarih.
class GunAyirici extends StatelessWidget {
  const GunAyirici({super.key, required this.etiket});

  final String etiket;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(etiket, style: hesapYazi(boyut: 12, renk: Colors.white70)),
      ),
    );
  }
}

/// Mesaj metni; içindeki http/https adresleri altı çizili ve tıklanabilir yazılır.
class BaglantiliMetin extends StatefulWidget {
  const BaglantiliMetin({super.key, required this.metin, required this.onBaglanti});

  final String metin;
  final void Function(Uri adres) onBaglanti;

  @override
  State<BaglantiliMetin> createState() => _BaglantiliMetinState();
}

class _BaglantiliMetinState extends State<BaglantiliMetin> {
  final List<TapGestureRecognizer> _tanimlayicilar = [];
  late List<InlineSpan> _parcalar = _kur();

  List<InlineSpan> _kur() {
    final stil = hesapYazi(boyut: 15);
    return [
      for (final parca in baglantilariAyikla(widget.metin))
        if (parca.adres case final adres?)
          TextSpan(
            text: parca.metin,
            style: stil.copyWith(decoration: TextDecoration.underline, decorationColor: Colors.white),
            recognizer: _tanimlayici(adres),
            semanticsLabel: 'Bağlantı: ${parca.metin}',
          )
        else
          TextSpan(text: parca.metin, style: stil),
    ];
  }

  TapGestureRecognizer _tanimlayici(Uri adres) {
    final tanimlayici = TapGestureRecognizer()..onTap = () => widget.onBaglanti(adres);
    _tanimlayicilar.add(tanimlayici);
    return tanimlayici;
  }

  void _temizle() {
    for (final tanimlayici in _tanimlayicilar) {
      tanimlayici.dispose();
    }
    _tanimlayicilar.clear();
  }

  @override
  void didUpdateWidget(BaglantiliMetin eski) {
    super.didUpdateWidget(eski);
    if (eski.metin != widget.metin) {
      _temizle();
      _parcalar = _kur();
    }
  }

  @override
  void dispose() {
    _temizle();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: _parcalar));
}

/// Tek mesaj balonu. Bağlantıya dokununca dışarıda açılır, balona uzun basınca metin kopyalanır.
class MesajBalonu extends StatelessWidget {
  const MesajBalonu({
    super.key,
    required this.mesaj,
    required this.benim,
    this.goruldu = false,
    this.baglantiAc = baglantiyiDisaridaAc,
  });

  final Mesaj mesaj;
  final bool benim;

  /// Balonun altına "Görüldü" yazılsın mı (yalnızca kendi son mesajımda).
  final bool goruldu;

  final BaglantiAcici baglantiAc;

  Future<void> _ac(ScaffoldMessengerState mesajci, Uri adres) async {
    var acildi = false;
    try {
      acildi = await baglantiAc(adres);
    } catch (_) {
      acildi = false;
    }
    if (acildi) return;
    mesajci
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Bağlantı açılamadı. Kopyalamak için mesaja uzun bas.')),
      );
  }

  Future<void> _kopyala(ScaffoldMessengerState mesajci) async {
    await Clipboard.setData(ClipboardData(text: mesaj.metin));
    mesajci
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Mesaj kopyalandı.')));
  }

  @override
  Widget build(BuildContext context) {
    const kose = Radius.circular(18);
    final mesajci = ScaffoldMessenger.of(context);
    return Column(
      crossAxisAlignment: benim ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          onLongPressHint: 'Mesajı kopyala',
          child: GestureDetector(
            onLongPress: () => unawaited(_kopyala(mesajci)),
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
              decoration: BoxDecoration(
                color: benim ? hesapVurgu.withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.only(
                  topLeft: kose,
                  topRight: kose,
                  bottomLeft: benim ? kose : const Radius.circular(4),
                  bottomRight: benim ? const Radius.circular(4) : kose,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  BaglantiliMetin(metin: mesaj.metin, onBaglanti: (adres) => unawaited(_ac(mesajci, adres))),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(mesajSaati(mesaj.zaman), style: hesapYazi(boyut: 11, renk: Colors.white60)),
                      if (benim && mesaj.bekliyor) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.schedule_rounded,
                          size: 12,
                          color: Colors.white60,
                          semanticLabel: 'Gönderiliyor',
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (goruldu)
          Padding(
            padding: const EdgeInsets.only(right: 4, bottom: 2),
            child: Text('Görüldü', style: hesapYazi(boyut: 11, renk: Colors.white60)),
          ),
      ],
    );
  }
}
