import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        colors: AppColors.dark,
        primary: AppColors.dark.accent,
        buttonPrimary: AppColors.dark.accentFill,
        surfaceColor: const Color(0xFF111827),
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        colors: AppColors.light,
        primary: AppColors.light.accent,
        buttonPrimary: AppColors.light.accentFill,
        surfaceColor: const Color(0xFFFFFFFF),
      );

  static ThemeData _build({
    required Brightness brightness,
    required AppColors colors,
    required Color primary,
    required Color buttonPrimary,
    required Color surfaceColor,
  }) {
    final isLight = brightness == Brightness.light;
    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: colors.bg,
      extensions: [colors],
      fontFamily: 'Inter',
      // Material's default letter spacing is tuned for Roboto; Inter is already
      // spaced and looks loose with it.
      textTheme: const TextTheme(
        bodyLarge: TextStyle(letterSpacing: 0),
        bodyMedium: TextStyle(letterSpacing: 0),
        bodySmall: TextStyle(letterSpacing: 0),
        labelLarge: TextStyle(letterSpacing: 0),
        labelMedium: TextStyle(letterSpacing: 0),
      ),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.white,
        secondary: primary,
        onSecondary: Colors.white,
        error: colors.short,
        onError: Colors.white,
        surface: surfaceColor,
        onSurface: colors.t1,
        // M3 tonal surface — same as surface to keep our custom bg
        surfaceContainerHighest: colors.card,
        outline: colors.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        iconTheme: IconThemeData(color: colors.t1),
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          color: colors.t1,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.card,
        elevation: isLight ? 2 : 0,
        shadowColor: Colors.black.withValues(alpha: 0.10),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        indicatorColor: primary.withValues(alpha: 0.13),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? primary : colors.t3,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? primary : colors.t3, size: 24);
        }),
        elevation: 0,
        height: 66,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: buttonPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.t2,
          minimumSize: const Size(44, 44),
          side: BorderSide(color: colors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.card,
        hintStyle: TextStyle(color: colors.t3, fontSize: 14),
        prefixIconColor: colors.t3,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.card,
        selectedColor: colors.accentFill,
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        showCheckmark: false,
        labelPadding: const EdgeInsets.symmetric(horizontal: 3),
        labelStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: WidgetStateColor.resolveWith((states) =>
              states.contains(WidgetState.selected) ? Colors.white : colors.t2),
        ),
      ),
      sliderTheme: SliderThemeData(
        inactiveTrackColor: colors.border,
        // Lines the track up with the card content; 18 keeps a 40dp grab area.
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          foregroundColor: colors.t2,
          selectedForegroundColor: Colors.white,
          selectedBackgroundColor: colors.accentFill,
          side: BorderSide(color: colors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        horizontalTitleGap: 12,
        iconColor: colors.t2,
        titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            color: colors.t1,
            fontSize: 14,
            fontWeight: FontWeight.w600),
        subtitleTextStyle:
            TextStyle(fontFamily: 'Inter', color: colors.t2, fontSize: 12),
      ),
      progressIndicatorTheme:
          ProgressIndicatorThemeData(refreshBackgroundColor: colors.card),
      dividerColor: colors.border,
      dividerTheme: DividerThemeData(color: colors.border, space: 1),
    );
  }
}
