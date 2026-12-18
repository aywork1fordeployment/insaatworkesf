import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';

/// Liquid Glass'ın yerine geçici cam efekti: bulanık, yarı saydam yüzey.
/// Flutter'ın resmi Liquid Glass desteği (cupertino_ui) çıkınca bununla değiştirilecek.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 32});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: (dark ? const Color(0xFF1C1C1E) : CupertinoColors.white)
                .withValues(alpha: dark ? 0.55 : 0.6),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: CupertinoColors.white.withValues(alpha: dark ? 0.12 : 0.5),
              width: 0.5,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
