import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Palette for the "Mirna noč" theme, exposed as a [ThemeExtension].
@immutable
class RitemColors extends ThemeExtension<RitemColors> {
  const RitemColors({
    required this.background,
    required this.surface,
    required this.border,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.chip,
    required this.onChip,
    required this.selectedRow,
    required this.violet,
    required this.violetLight,
  });

  final Color background;
  final Color surface;
  final Color border;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color accentText;
  final Color chip;
  final Color onChip;
  final Color selectedRow;
  final Color violet;
  final Color violetLight;

  static const dark = RitemColors(
    background: Color(0xFF1E1B2E),
    surface: Color(0xFF2E2A44),
    border: Color(0xFF2E2A44),
    text: Color(0xFFEDE8F5),
    textSecondary: Color(0xFF9C94B8),
    textMuted: Color(0xFF6F6890),
    accent: Color(0xFFE58F7B),
    onAccent: Color(0xFF1E1B2E),
    accentText: Color(0xFFE58F7B),
    chip: Color(0xFF2E2A44),
    onChip: Color(0xFFC9C0E6),
    selectedRow: Color(0xFF2A2236),
    violet: Color(0xFF7C6FA8),
    violetLight: Color(0xFFC9C0E6),
  );

  static const light = RitemColors(
    background: Color(0xFFF6F3FA),
    surface: Color(0xFFEAE5F2),
    border: Color(0xFFDCD5E8),
    text: Color(0xFF1E1B2E),
    textSecondary: Color(0xFF5E5680),
    textMuted: Color(0xFF7A7398),
    accent: Color(0xFFE58F7B),
    onAccent: Color(0xFF1E1B2E),
    accentText: Color(0xFFA84A36),
    chip: Color(0xFFEAE5F2),
    onChip: Color(0xFF4A3F78),
    selectedRow: Color(0xFFF1E6EA),
    violet: Color(0xFF7C6FA8),
    violetLight: Color(0xFFC9C0E6),
  );

  @override
  RitemColors copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? text,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? chip,
    Color? onChip,
    Color? selectedRow,
    Color? violet,
    Color? violetLight,
  }) => RitemColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    border: border ?? this.border,
    text: text ?? this.text,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentText: accentText ?? this.accentText,
    chip: chip ?? this.chip,
    onChip: onChip ?? this.onChip,
    selectedRow: selectedRow ?? this.selectedRow,
    violet: violet ?? this.violet,
    violetLight: violetLight ?? this.violetLight,
  );

  @override
  RitemColors lerp(ThemeExtension<RitemColors>? other, double t) {
    if (other is! RitemColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return RitemColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      border: l(border, other.border),
      text: l(text, other.text),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentText: l(accentText, other.accentText),
      chip: l(chip, other.chip),
      onChip: l(onChip, other.onChip),
      selectedRow: l(selectedRow, other.selectedRow),
      violet: l(violet, other.violet),
      violetLight: l(violetLight, other.violetLight),
    );
  }
}

/// WCAG 2.x contrast ratio between two opaque colors (1.0 to 21.0).
double contrastRatio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

double _luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}
