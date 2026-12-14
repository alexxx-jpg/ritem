import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/log/log_sheet.dart';

import '../../helpers.dart';

Future<TestHarness> openWithFocus(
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

void main() {
  final all = LogCategory.values.toSet();

  testWidgets('opens scrolled to focus', (t) async {
    await openWithFocus(t, categories: all, focus: LogCategory.sex);
    final top = t.getRect(find.text('Spolnost')).top;
    final height = t.view.physicalSize.height / t.view.devicePixelRatio;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(height));
  });

  testWidgets('without focus the date stays on top', (t) async {
    await openWithFocus(t, categories: all);
    final date = find.text('sreda, 9. december').last;
    expect(t.getRect(date).top, greaterThanOrEqualTo(0));
    final height = t.view.physicalSize.height / t.view.devicePixelRatio;
    expect(t.getRect(find.text('Spolnost')).top, greaterThan(height));
  });

  testWidgets('focus on a disabled category is harmless', (t) async {
    await openWithFocus(
      t,
      categories: {LogCategory.flow, LogCategory.mood},
      focus: LogCategory.sex,
    );
    expect(t.takeException(), isNull);
    expect(find.text('Spolnost'), findsNothing);
    expect(find.text('sreda, 9. december').last, findsOneWidget);
  });
}
