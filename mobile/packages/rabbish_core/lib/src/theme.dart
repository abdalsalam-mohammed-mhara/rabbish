import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';

/// Rabbish design tokens — identical to admin-dashboard/src/styles.css.
class RC {
  static const ink900 = Color(0xFF15171A);
  static const ink800 = Color(0xFF1C1F23);
  static const ink700 = Color(0xFF2A2E34);
  static const ink600 = Color(0xFF3A3F46);
  static const ink400 = Color(0xFF6B7078);
  static const ink300 = Color(0xFF9A9EA5);
  static const ink200 = Color(0xFFC9CBCF);

  static const bg = Color(0xFFF2F1EE);
  static const surface = Colors.white;
  static const surface2 = Color(0xFFF8F7F5);
  static const line = Color(0xFFE4E2DD);
  static const lineStrong = Color(0xFFD3D0C9);

  static const text1 = Color(0xFF15171A);
  static const text2 = Color(0xFF4D5158);
  static const text3 = Color(0xFF80848B);

  static const accent = Color(0xFFE2611D);
  static const accentBright = Color(0xFFF26A1B); // logo on dark
  static const accentInk = Color(0xFFB9480C);
  static const accentSoft = Color(0xFFFDEEE4);

  static const good = Color(0xFF12805C);
  static const goodSoft = Color(0xFFE3F3EC);
  static const warn = Color(0xFFA86400);
  static const warnSoft = Color(0xFFFBF0DB);
  static const bad = Color(0xFFC42F2F);
  static const badSoft = Color(0xFFFBE7E6);
  static const info = Color(0xFF2A62B8);
  static const infoSoft = Color(0xFFE6EEFA);
  static const neutralSoft = Color(0xFFEEEDE9);

  static const radius = 14.0;
  static const font = 'Plex';
  static const shadow = [BoxShadow(color: Color(0x0F15171A), blurRadius: 18, offset: Offset(0, 6))];
}

ThemeData rabbishTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: RC.accent,
      primary: RC.ink800,
      onPrimary: Colors.white,
      secondary: RC.accent,
      onSecondary: Colors.white,
      surface: RC.surface,
      error: RC.bad,
      // Neutral surfaces: the seed colour would tint dialogs, switches and date pickers pink.
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: const Color(0xFFF6F5F2),
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: RC.neutralSoft,
      onSurface: RC.text1,
      onSurfaceVariant: RC.text2,
      outline: RC.ink400,
      outlineVariant: RC.line,
    ),
    scaffoldBackgroundColor: RC.bg,
    fontFamily: RC.font,
    package: 'rabbish_core',
    splashFactory: InkSparkle.splashFactory,
  );
  final textTheme = base.textTheme;

  return base.copyWith(
    textTheme: textTheme.apply(bodyColor: RC.text1, displayColor: RC.text1),
    appBarTheme: AppBarTheme(
      backgroundColor: RC.bg,
      foregroundColor: RC.text1,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 19, color: RC.text1),
    ),
    cardTheme: CardThemeData(
      color: RC.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RC.radius), side: const BorderSide(color: RC.line)),
    ),
    dividerTheme: const DividerThemeData(color: RC.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: RC.ink800,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: RC.text1,
        minimumSize: const Size(64, 52),
        side: const BorderSide(color: RC.lineStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: RC.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: RC.lineStrong)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: RC.lineStrong)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: RC.ink700, width: 1.5)),
      labelStyle: const TextStyle(color: RC.text2),
      hintStyle: const TextStyle(color: RC.text3),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: RC.surface,
      selectedColor: RC.ink800,
      side: const BorderSide(color: RC.lineStrong),
      // Chips do not inherit the ambient text style: the style must name the app font itself.
      labelStyle: textTheme.labelLarge?.copyWith(color: RC.text2, fontWeight: FontWeight.w500, fontSize: 13.5),
      secondaryLabelStyle: textTheme.labelLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      showCheckmark: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: RC.surface,
      indicatorColor: RC.accentSoft,
      surfaceTintColor: Colors.transparent,
      height: 66,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? RC.accentInk : RC.ink400)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? RC.text1 : RC.text3,
          )),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: RC.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()}),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: RC.accent),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: RC.ink900),
  );
}

/// Monospace style for order numbers, plates, OEM codes.
TextStyle monoStyle([double size = 13]) => TextStyle(fontFamily: 'PlexMono', package: 'rabbish_core', fontSize: size, fontWeight: FontWeight.w500, color: RC.text1);
