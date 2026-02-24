import 'package:flutter/material.dart';

import '../../app/app_palette.dart';

class FuturisticBackground extends StatelessWidget {
  const FuturisticBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppPalette.backgroundTop
        : AppPalette.lightBackgroundTop;

    return ColoredBox(color: background, child: child);
  }
}
