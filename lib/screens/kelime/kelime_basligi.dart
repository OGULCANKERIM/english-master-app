import 'package:flutter/material.dart';

/// Kartta ve quizde büyük puntoyla gösterilen kelime.
///
/// Satıra sığmayan uzun sözcük harf ortasından bölünmez, sığacak kadar küçülür;
/// birden çok sözcük varsa satır yalnızca sözcük aralarında kırılır.
class KelimeBasligi extends StatelessWidget {
  const KelimeBasligi(this.metin, {super.key, required this.stil});

  final String metin;
  final TextStyle stil;

  @override
  Widget build(BuildContext context) {
    final List<String> sozcukler = metin
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    return Semantics(
      label: metin,
      child: ExcludeSemantics(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: (stil.fontSize ?? 14) * 0.28,
          children: [
            for (final sozcuk in sozcukler)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(sozcuk, style: stil, maxLines: 1, softWrap: false),
              ),
          ],
        ),
      ),
    );
  }
}
