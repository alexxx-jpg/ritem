import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/log/category_section.dart';
import 'package:ritem/features/log/log_sheet.dart';
import 'package:ritem/features/log/temperature_field.dart';

import '../../helpers.dart';

Future<TestHarness> _openWithFocus(
  WidgetTester t, {
  required Set<LogCategory> categories,
  LogCategory? focus,
}) async {
  final h = await pumpTestApp(
    t,
    settings: UserSettings(onboardingDone: true, categories: categories),
  );
  final ctx = t.element(find.byType(Scaffold).first);
  showLogSheet(ctx, h.today, focus: focus);
  await settle(t);
  return h;
}

/// Vidni del lista (okno drsnika v [LogSheet]).
Rect _viewport(WidgetTester t) => t.getRect(
  find
      .descendant(of: find.byType(LogSheet), matching: find.byType(Scrollable))
      .first,
);

/// Razdelek kategorije [cat] v listu.
Finder _section(LogCategory cat) => cat == LogCategory.temperature
    ? find.byType(TemperatureField)
    : find.byWidgetPredicate(
        (w) => w is CategorySection && w.category == cat,
        description: 'CategorySection($cat)',
      );

void main() {
  final all = LogCategory.values.toSet();

  for (final focus in [
    LogCategory.sex,
    LogCategory.mood,
    LogCategory.temperature,
  ]) {
    testWidgets('opens scrolled to $focus inside the sheet', (t) async {
      await _openWithFocus(t, categories: all, focus: focus);
      final view = _viewport(t);
      final section = t.getRect(_section(focus));
      expect(section.top, greaterThanOrEqualTo(view.top - 0.01));
      if (section.height <= view.height) {
        expect(section.bottom, lessThanOrEqualTo(view.bottom + 0.01));
      } else {
        expect(section.top, lessThan(view.bottom));
      }
    });
  }

  testWidgets('without focus the date stays on top', (t) async {
    await _openWithFocus(t, categories: all);
    final view = _viewport(t);
    final date = find.text('sreda, 9. december').last;
    expect(t.getRect(date).top, greaterThanOrEqualTo(view.top - 0.01));
    for (final cat in [LogCategory.sex, LogCategory.temperature]) {
      expect(
        t.getRect(_section(cat)).top,
        greaterThan(view.bottom),
        reason: '$cat is below the fold without focus',
      );
    }
  });

  testWidgets('focus on a disabled category is harmless', (t) async {
    await _openWithFocus(
      t,
      categories: {LogCategory.flow, LogCategory.mood},
      focus: LogCategory.sex,
    );
    expect(t.takeException(), isNull);
    expect(find.text('Spolnost'), findsNothing);
    expect(find.text('sreda, 9. december').last, findsOneWidget);
  });
}
