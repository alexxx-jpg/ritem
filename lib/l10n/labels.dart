import '../core/db/period_repository.dart';
import '../core/model/log_category.dart';
import 'app_localizations.dart';

/// Localized display name of a log category.
String categoryLabel(AppLocalizations l, LogCategory c) => switch (c) {
  LogCategory.flow => l.cat_flow,
  LogCategory.pain => l.cat_pain,
  LogCategory.mood => l.cat_mood,
  LogCategory.energy => l.cat_energy,
  LogCategory.sleep => l.cat_sleep,
  LogCategory.skin => l.cat_skin,
  LogCategory.discharge => l.cat_discharge,
  LogCategory.sex => l.cat_sex,
  LogCategory.temperature => l.cat_temperature,
  LogCategory.meds => l.cat_meds,
  LogCategory.ovulationTest => l.cat_ovulationTest,
  LogCategory.pregnancyTest => l.cat_pregnancyTest,
  LogCategory.hotFlashes => l.cat_hotFlashes,
  LogCategory.nightSweats => l.cat_nightSweats,
  LogCategory.notes => l.cat_notes,
};

/// Localized display text of a category option (value key from [LogCategory.options]).
String valueLabel(AppLocalizations l, LogCategory c, String option) =>
    switch ((c, option)) {
      (LogCategory.flow, 'spotting') => l.val_flow_spotting,
      (LogCategory.flow, 'light') => l.val_flow_light,
      (LogCategory.flow, 'medium') => l.val_flow_medium,
      (LogCategory.flow, 'heavy') => l.val_flow_heavy,
      (LogCategory.pain, 'cramps') => l.val_pain_cramps,
      (LogCategory.pain, 'headache') => l.val_pain_headache,
      (LogCategory.pain, 'back') => l.val_pain_back,
      (LogCategory.pain, 'breasts') => l.val_pain_breasts,
      (LogCategory.pain, 'joints') => l.val_pain_joints,
      (LogCategory.mood, 'calm') => l.val_mood_calm,
      (LogCategory.mood, 'happy') => l.val_mood_happy,
      (LogCategory.mood, 'sensitive') => l.val_mood_sensitive,
      (LogCategory.mood, 'irritable') => l.val_mood_irritable,
      (LogCategory.mood, 'anxious') => l.val_mood_anxious,
      (LogCategory.mood, 'sad') => l.val_mood_sad,
      (LogCategory.energy, 'low') => l.val_energy_low,
      (LogCategory.energy, 'medium') => l.val_energy_medium,
      (LogCategory.energy, 'high') => l.val_energy_high,
      (LogCategory.sleep, 'poor') => l.val_sleep_poor,
      (LogCategory.sleep, 'ok') => l.val_sleep_ok,
      (LogCategory.sleep, 'good') => l.val_sleep_good,
      (LogCategory.skin, 'clear') => l.val_skin_clear,
      (LogCategory.skin, 'oily') => l.val_skin_oily,
      (LogCategory.skin, 'dry') => l.val_skin_dry,
      (LogCategory.skin, 'acne') => l.val_skin_acne,
      (LogCategory.discharge, 'none') => l.val_discharge_none,
      (LogCategory.discharge, 'sticky') => l.val_discharge_sticky,
      (LogCategory.discharge, 'creamy') => l.val_discharge_creamy,
      (LogCategory.discharge, 'watery') => l.val_discharge_watery,
      (LogCategory.discharge, 'eggWhite') => l.val_discharge_eggWhite,
      (LogCategory.sex, 'protected') => l.val_sex_protected,
      (LogCategory.sex, 'unprotected') => l.val_sex_unprotected,
      (LogCategory.meds, 'pill') => l.val_meds_pill,
      (LogCategory.meds, 'painkiller') => l.val_meds_painkiller,
      (LogCategory.meds, 'other') => l.val_meds_other,
      (LogCategory.ovulationTest, 'negative') => l.val_ovulationTest_negative,
      (LogCategory.ovulationTest, 'positive') => l.val_ovulationTest_positive,
      (LogCategory.pregnancyTest, 'negative') => l.val_pregnancyTest_negative,
      (LogCategory.pregnancyTest, 'positive') => l.val_pregnancyTest_positive,
      (LogCategory.hotFlashes, 'mild') => l.val_hotFlashes_mild,
      (LogCategory.hotFlashes, 'moderate') => l.val_hotFlashes_moderate,
      (LogCategory.hotFlashes, 'severe') => l.val_hotFlashes_severe,
      (LogCategory.nightSweats, 'present') => l.val_nightSweats_present,
      _ => '',
    };

/// Localized message for an error from the period repository.
String periodErrorMessage(AppLocalizations l, PeriodError e) => switch (e) {
  FutureDate() => l.errFutureDate,
  EndBeforeStart() => l.errEndBeforeStart,
  Overlaps() => l.errOverlaps,
};
