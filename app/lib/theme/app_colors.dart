import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.card,
    required this.border,
    required this.long,
    required this.longBg,
    required this.short,
    required this.shortBg,
    required this.accent,
    required this.accentBg,
    required this.gold,
    required this.goldBg,
    required this.t1,
    required this.t2,
    required this.t3,
  });

  final Color bg;
  final Color surface;
  final Color card;
  final Color border;
  final Color long;
  final Color longBg;
  final Color short;
  final Color shortBg;
  final Color accent;
  final Color accentBg;
  final Color gold;
  final Color goldBg;
  final Color t1;
  final Color t2;
  final Color t3;

  // Cinema Dark palette (deep obsidian surfaces, hairline borders, indigo accent).
  static const dark = AppColors(
    bg: Color(0xFF050506),
    surface: Color(0xFF0A0A0D),
    card: Color(0xFF0F1014),
    border: Color(0xFF232530),
    long: Color(0xFF4ADE80),
    longBg: Color(0xFF0A1F14),
    short: Color(0xFFFB7185),
    shortBg: Color(0xFF240D14),
    accent: Color(0xFF818CF8),
    accentBg: Color(0xFF141528),
    gold: Color(0xFFFBBF24),
    goldBg: Color(0xFF1F180A),
    t1: Color(0xFFEDEDEF),
    t2: Color(0xFFA1A6B3),
    t3: Color(0xFF8E93A2),
  );

  // Cinema Light counterpart tuned for WCAG AA contrast on paper surfaces.
  static const light = AppColors(
    bg: Color(0xFFF7F7F9),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFE2E4EA),
    long: Color(0xFF15803D),
    longBg: Color(0xFFF0FDF4),
    short: Color(0xFFBE123C),
    shortBg: Color(0xFFFFF1F2),
    accent: Color(0xFF4338CA),
    accentBg: Color(0xFFEEF2FF),
    gold: Color(0xFFB45309),
    goldBg: Color(0xFFFFFBEB),
    t1: Color(0xFF0F1014),
    t2: Color(0xFF474A57),
    t3: Color(0xFF575B6B),
  );

  bool get isDark => bg.computeLuminance() < 0.2;

  /// High-contrast indigo fill for primary buttons carrying white label text.
  Color get accentFill => const Color(0xFF4F46E5);

  /// Distinct Algo 4 color meeting 4.5:1 contrast in both themes.
  Color get algo4 => isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);

  /// Soft purple tint backing Algo 4 icon/badges.
  Color get algo4Bg => isDark ? const Color(0xFF1E1033) : const Color(0xFFF3E8FF);

  /// Cinema Dark subtle obsidian-indigo gradient for hero performance cards.
  List<Color> get heroGradient => isDark
      ? const [Color(0xFF131526), Color(0xFF0A0A0F)]
      : const [Color(0xFF1E1B4B), Color(0xFF312E81)];

  Color get heroBorder => isDark
      ? const Color(0xFF4F46E5).withValues(alpha: 0.45)
      : const Color(0xFF4338CA).withValues(alpha: 0.65);

  Color get heroLabel => const Color(0xFFC7D2FE);

  Color get heroProfit => isDark ? const Color(0xFF4ADE80) : const Color(0xFF86EFAC);

  Color get heroLoss => isDark ? const Color(0xFFFB7185) : const Color(0xFFFCA5A5);

  @override
  AppColors copyWith({
    Color? bg, Color? surface, Color? card, Color? border,
    Color? long, Color? longBg, Color? short, Color? shortBg,
    Color? accent, Color? accentBg, Color? gold, Color? goldBg,
    Color? t1, Color? t2, Color? t3,
  }) {
    return AppColors(
      bg: bg ?? this.bg, surface: surface ?? this.surface,
      card: card ?? this.card, border: border ?? this.border,
      long: long ?? this.long, longBg: longBg ?? this.longBg,
      short: short ?? this.short, shortBg: shortBg ?? this.shortBg,
      accent: accent ?? this.accent, accentBg: accentBg ?? this.accentBg,
      gold: gold ?? this.gold, goldBg: goldBg ?? this.goldBg,
      t1: t1 ?? this.t1, t2: t2 ?? this.t2, t3: t3 ?? this.t3,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      border: Color.lerp(border, other.border, t)!,
      long: Color.lerp(long, other.long, t)!,
      longBg: Color.lerp(longBg, other.longBg, t)!,
      short: Color.lerp(short, other.short, t)!,
      shortBg: Color.lerp(shortBg, other.shortBg, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentBg: Color.lerp(accentBg, other.accentBg, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldBg: Color.lerp(goldBg, other.goldBg, t)!,
      t1: Color.lerp(t1, other.t1, t)!,
      t2: Color.lerp(t2, other.t2, t)!,
      t3: Color.lerp(t3, other.t3, t)!,
    );
  }
}

// Shorthand — context.colors.bg, context.colors.long, etc.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
