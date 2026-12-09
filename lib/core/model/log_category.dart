import 'enums.dart';

const double kMinTemperature = 34.0;
const double kMaxTemperature = 42.0;
const double kTemperatureStep = 0.05;

enum LogCategory {
  flow(LogCategoryKind.single, ['spotting', 'light', 'medium', 'heavy']),
  pain(LogCategoryKind.multi, [
    'cramps',
    'headache',
    'back',
    'breasts',
    'joints',
  ]),
  mood(LogCategoryKind.multi, [
    'calm',
    'happy',
    'sensitive',
    'irritable',
    'anxious',
    'sad',
  ]),
  energy(LogCategoryKind.single, ['low', 'medium', 'high']),
  sleep(LogCategoryKind.single, ['poor', 'ok', 'good']),
  skin(LogCategoryKind.multi, ['clear', 'oily', 'dry', 'acne']),
  discharge(LogCategoryKind.single, [
    'none',
    'sticky',
    'creamy',
    'watery',
    'eggWhite',
  ]),
  sex(LogCategoryKind.multi, ['protected', 'unprotected']),
  temperature(LogCategoryKind.temperature, []),
  meds(LogCategoryKind.multi, ['pill', 'painkiller', 'other']),
  ovulationTest(LogCategoryKind.single, ['negative', 'positive']),
  pregnancyTest(LogCategoryKind.single, ['negative', 'positive']),
  hotFlashes(LogCategoryKind.single, ['mild', 'moderate', 'severe']),
  nightSweats(LogCategoryKind.single, ['present']),
  notes(LogCategoryKind.text, []);

  const LogCategory(this.kind, this.options);

  final LogCategoryKind kind;

  /// Value keys (not display text), in display order.
  final List<String> options;
}

Set<LogCategory> defaultCategoriesFor(LifeMode mode) => {
  LogCategory.flow,
  LogCategory.pain,
  LogCategory.mood,
  if (mode == LifeMode.conceiving) ...[
    LogCategory.ovulationTest,
    LogCategory.pregnancyTest,
  ],
  if (mode == LifeMode.perimenopause) ...[
    LogCategory.hotFlashes,
    LogCategory.nightSweats,
    LogCategory.sleep,
  ],
};
