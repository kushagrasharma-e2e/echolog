import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';

class EchoLogTheme {
  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: AppPalette.accent,
        secondary: AppPalette.accentAlt,
        surface: AppPalette.surface,
        onSurface: AppPalette.textHigh,
        onPrimary: Color(0xFF00202A),
      ),
      scaffoldBackgroundColor: AppPalette.backgroundTop,
      textTheme: base.textTheme
          .apply(
            fontFamily: 'monospace',
            bodyColor: AppPalette.textHigh,
            displayColor: AppPalette.textHigh,
          )
          .copyWith(
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
            titleMedium: base.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(
              color: AppPalette.textMuted,
            ),
            labelLarge: base.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.black,
        foregroundColor: AppPalette.textHigh,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surface,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.stroke, width: 1),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppPalette.surfaceSoft,
        selectedColor: AppPalette.surfaceSoft,
        side: const BorderSide(color: AppPalette.stroke),
        labelStyle: const TextStyle(
          color: AppPalette.textHigh,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.stroke,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: AppPalette.textMuted),
      listTileTheme: const ListTileThemeData(iconColor: AppPalette.textMuted),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: AppPalette.textHigh,
          backgroundColor: AppPalette.surfaceSoft,
          side: const BorderSide(color: AppPalette.stroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: const Color(0xFF001821),
          backgroundColor: AppPalette.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.textHigh,
          side: const BorderSide(color: AppPalette.stroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }

  static ThemeData lightTheme() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF006D92),
        secondary: Color(0xFF0A8F70),
        surface: AppPalette.lightSurface,
        onSurface: Color(0xFF10263A),
      ),
      scaffoldBackgroundColor: AppPalette.lightBackgroundTop,
      textTheme: base.textTheme
          .apply(
            fontFamily: 'monospace',
            bodyColor: const Color(0xFF10263A),
            displayColor: const Color(0xFF10263A),
          )
          .copyWith(
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
            titleMedium: base.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF4A6580),
            ),
            labelLarge: base.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: AppPalette.lightSurface,
        foregroundColor: Color(0xFF10263A),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.lightSurface.withValues(alpha: 0.92),
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.lightStroke, width: 1),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppPalette.lightSurfaceSoft,
        selectedColor: AppPalette.lightSurfaceSoft,
        side: const BorderSide(color: AppPalette.lightStroke),
        labelStyle: const TextStyle(
          color: Color(0xFF15344F),
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.lightStroke,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF4A6580)),
      listTileTheme: const ListTileThemeData(iconColor: Color(0xFF4A6580)),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: const Color(0xFF10263A),
          backgroundColor: AppPalette.lightSurfaceSoft,
          side: const BorderSide(color: AppPalette.lightStroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: const Color(0xFF007CA6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF10263A),
          side: const BorderSide(color: AppPalette.lightStroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }
}
