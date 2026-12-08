import 'package:flutter/material.dart';

import '../theme.dart';

/// Uygulama imzası: "Designed by Mehmet Bilir".
///
/// Apple'ın "Designed by Apple in California" yazısı gibi küçük, açık harf aralıklı ve
/// soluk bir satırdır; dikkat çekmez ama aranınca görülür. Renk temadan okunur
/// (açık ve koyu temada okunur kalır).
class DesignerSignature extends StatelessWidget {
  const DesignerSignature({super.key, this.topPadding = 8});

  /// Üstündeki boşluk.
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.labelSmall;
    final faint = subtleColor(context).withValues(alpha: 0.85);
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Center(
        child: Semantics(
          label: 'Designed by Mehmet Bilir',
          excludeSemantics: true,
          child: Text.rich(
            TextSpan(
              style: base?.copyWith(fontSize: 11, letterSpacing: 0.9, color: faint),
              children: [
                const TextSpan(text: 'Designed by '),
                TextSpan(
                  text: 'Mehmet Bilir',
                  style: TextStyle(fontWeight: FontWeight.w600, color: mutedColor(context)),
                ),
              ],
            ),
            key: const ValueKey('designer-signature'),
          ),
        ),
      ),
    );
  }
}
