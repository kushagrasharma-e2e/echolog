import 'package:flutter/material.dart';

import '../../app/app_palette.dart';

class FuturisticBackground extends StatelessWidget {
  const FuturisticBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final top = isDark
        ? AppPalette.backgroundTop
        : AppPalette.lightBackgroundTop;
    final bottom = isDark
        ? AppPalette.backgroundBottom
        : AppPalette.lightBackgroundBottom;
    final orbA = isDark ? AppPalette.accent : const Color(0xFF3BA8FF);
    final orbB = isDark ? AppPalette.accentAlt : const Color(0xFF7BD8B8);
    final overlayTop = isDark
        ? const Color(0x22000000)
        : const Color(0x44FFFFFF);
    final overlayBottom = isDark
        ? const Color(0x77000000)
        : const Color(0x11FFFFFF);

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
          ),
        ),
        Positioned(
          top: -150,
          right: -110,
          child: _GlowOrb(size: 320, color: orbA),
        ),
        Positioned(
          top: 220,
          left: -100,
          child: _GlowOrb(size: 220, color: orbB),
        ),
        Positioned(
          bottom: -200,
          left: -120,
          child: _GlowOrb(size: 360, color: orbA),
        ),
        Positioned(
          bottom: -170,
          right: -110,
          child: _GlowOrb(size: 300, color: orbB),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [overlayTop, overlayBottom],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
