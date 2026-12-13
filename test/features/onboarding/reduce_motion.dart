import 'package:flutter_test/flutter_test.dart';

/// Čarovnik na prvem koraku kaže rakunčka, ki brez »zmanjšaj gibanje« teče
/// ves čas, zato bi se `pumpAndSettle` nikoli ne končal.
void reduceMotion(WidgetTester t) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Isto za vse teste v datoteki; pokliči iz `main()`.
void reduceMotionForWizardTests() {
  setUp(() {
    final d = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    d.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(d.clearAccessibilityFeaturesTestValue);
  });
}
