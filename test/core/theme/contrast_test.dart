import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/theme/colors.dart';

void main() {
  test('text pairs meet WCAG AA in both themes', () {
    for (final c in [RitemColors.dark, RitemColors.light]) {
      expect(contrastRatio(c.text, c.background), greaterThanOrEqualTo(4.5));
      expect(
        contrastRatio(c.textSecondary, c.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrastRatio(c.textSecondary, c.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrastRatio(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
      expect(
        contrastRatio(c.accentText, c.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrastRatio(c.onChip, c.chip), greaterThanOrEqualTo(4.5));
      // large text / decoration only
      expect(
        contrastRatio(c.textMuted, c.background),
        greaterThanOrEqualTo(3.0),
      );
    }
  });
}
