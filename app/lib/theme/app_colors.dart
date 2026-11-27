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

  // Luminous Cobalt & Gold palette (rich sapphire surfaces, electric blue & gold).
  static const dark = AppColors(
    bg: Color(0xFF0B1528),
    surface: Color(0xFF101D36),
    card: Color(0xFF142342),
    border: Color(0xFF233963),
    long: Color(0xFF4ADE80),
    longBg: Color(0xFF0E3325),
    short: Color(0xFFFB7185),
    shortBg: Color(0xFF381628),
    accent: Color(0xFF60A5FA),
    accentBg: Color(0xFF172E59),
    gold: Color(0xFFFBBF24),
    goldBg: Color(0xFF2A221A),
    t1: Color(0xFFF8FAFC),
    t2: Color(0xFFCBD5E1),
    t3: Color(0xFF94A3B8),
  );

  // Paired Bright Royal Blue daylight counterpart.
  static const light = AppColors(
    bg: Color(0xFFF8FAFC),
    surface: Color(0xFFF1F5F9),
    card: Color(0xFFFFFFFF),
    border: Color(0xFFDCE5F2),
    long: Color(0xFF15803D),
    longBg: Color(0xFFDCFCE7),
    short: Color(0xFFBE123C),
    shortBg: Color(0xFFFFF1F2),
    accent: Color(0xFF1D4ED8),
    accentBg: Color(0xFFEFF6FF),
    gold: Color(0xFFB45309),
    goldBg: Color(0xFFFFFBEB),
    t1: Color(0xFF0F172A),
    t2: Color(0xFF475569),
    t3: Color(0xFF57657A),
  );

  bool get isDark => bg.computeLuminance() < 0.2;

  /// Vivid royal cobalt fill for primary CTA buttons carrying white label text.
  Color get accentFill => const Color(0xFF2563EB);

  /// Distinct Algo 4 color meeting 4.5:1 contrast in both themes.
  Color get algo4 => isDark ? const Color(0xFFC084FC) : const Color(0xFF7E22CE);

  /// Soft purple tint backing Algo 4 icon/badges.
  Color get algo4Bg => isDark ? const Color(0xFF231942) : const Color(0xFFF3E8FF);

  /// Rich sapphire gradient for hero performance cards.
  List<Color> get heroGradient => isDark
      ? const [Color(0xFF1E3A8A), Color(0xFF172554)]
      : const [Color(0xFF1E3A8A), Color(0xFF1E40AF)];

  Color get heroBorder => isDark
      ? const Color(0xFF3B82F6)
      : const Color(0xFF1D4ED8);

  Color get heroLabel => isDark ? const Color(0xFFBFDBFE) : const Color(0xFFDBEAFE);

  Color get heroProfit => isDark ? const Color(0xFF4ADE80) : const Color(0xFF86EFAC);

  Color get heroLoss => isDark ? const Color(0xFFFDA4AF) : const Color(0xFFFECDD3);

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
