import 'package:flutter/material.dart';

/// 기존 teal/ink 색을 라이트·다크 토큰으로 정리한 확장 색.
@immutable
class BusColors extends ThemeExtension<BusColors> {
  const BusColors({
    required this.canvas,
    required this.card,
    required this.border,
    required this.ink,
    required this.muted,
    required this.note,
    required this.warning,
    required this.heroBackground,
    required this.heroForeground,
    required this.heroMuted,
    required this.heroAccent,
    required this.badge,
    required this.onBadge,
    required this.softPanel,
  });

  final Color canvas, card, border, ink, muted, note, warning;
  final Color heroBackground, heroForeground, heroMuted, heroAccent;
  final Color badge, onBadge, softPanel;

  static const light = BusColors(
    canvas: Color(0xFFF5F7F6),
    card: Colors.white,
    border: Color(0xFFDCE5E1),
    ink: Color(0xFF17343D),
    muted: Color(0xFF526970),
    note: Color(0xFF685119),
    warning: Color(0xFF8A3B00),
    heroBackground: Color(0xFF122D37),
    heroForeground: Colors.white,
    heroMuted: Color(0xFFB9D5CF),
    heroAccent: Color(0xFFF7D88C),
    badge: Color(0xFF086B64),
    onBadge: Colors.white,
    softPanel: Color(0xFFEAF0ED),
  );

  static const dark = BusColors(
    canvas: Color(0xFF0E1A1E),
    card: Color(0xFF16272D),
    border: Color(0xFF2B4249),
    ink: Color(0xFFE8F0ED),
    muted: Color(0xFFA9BDB8),
    note: Color(0xFFE6C77E),
    warning: Color(0xFFFFB27A),
    heroBackground: Color(0xFF1B4550),
    heroForeground: Colors.white,
    heroMuted: Color(0xFFC3DCD6),
    heroAccent: Color(0xFFF7D88C),
    badge: Color(0xFF5CC7BC),
    onBadge: Color(0xFF05302C),
    softPanel: Color(0xFF1B2F35),
  );

  @override
  BusColors copyWith() => this;

  @override
  BusColors lerp(ThemeExtension<BusColors>? other, double t) =>
      t < 0.5 ? this : (other as BusColors? ?? this);
}

extension BusThemeContext on BuildContext {
  BusColors get bus => Theme.of(this).extension<BusColors>() ?? BusColors.light;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = dark ? BusColors.dark : BusColors.light;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF086B64),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFF5CC7BC) : const Color(0xFF086B64),
        onPrimary: dark ? const Color(0xFF05302C) : Colors.white,
        primaryContainer: dark
            ? const Color(0xFF17504B)
            : const Color(0xFFCFEAE5),
        onPrimaryContainer: dark ? Colors.white : const Color(0xFF05302C),
        surface: colors.card,
        onSurface: colors.ink,
        onSurfaceVariant: colors.muted,
        outline: colors.muted,
        outlineVariant: colors.border,
        error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E),
      );
  TextStyle ink(double size, FontWeight weight, [double? height]) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: colors.ink,
    height: height,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.canvas,
    extensions: [colors],
    cardTheme: CardThemeData(
      color: colors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border),
      ),
    ),
    listTileTheme: ListTileThemeData(
      textColor: colors.ink,
      subtitleTextStyle: TextStyle(fontSize: 14, color: colors.muted),
    ),
    dividerTheme: DividerThemeData(color: colors.border, space: 1),
    textTheme: TextTheme(
      bodyLarge: ink(16, FontWeight.w400, 1.5),
      bodyMedium: ink(14, FontWeight.w400, 1.5),
      titleLarge: ink(22, FontWeight.w700),
      titleMedium: ink(16, FontWeight.w700),
      headlineSmall: ink(24, FontWeight.w700, 1.25),
      headlineMedium: ink(28, FontWeight.w800, 1.2),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.card,
      contentPadding: const EdgeInsets.all(16),
      hintStyle: TextStyle(color: colors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.border),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.card,
      foregroundColor: colors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: ink(20, FontWeight.w700),
    ),
    chipTheme: ChipThemeData(
      labelStyle: TextStyle(fontSize: 15, color: colors.ink),
      side: BorderSide(color: colors.border),
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: colors.border),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      actionTextColor: dark ? const Color(0xFF05302C) : colors.heroAccent,
    ),
  );
}

/// 시각·남은 시간처럼 줄바꿈되면 읽기 어려운 숫자는 글자 크기를 키우는 한도를 둔다.
TextScaler capped(BuildContext context, [double max = 1.6]) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: max);
