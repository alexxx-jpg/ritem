// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Ritem';

  @override
  String get tabToday => 'Today';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabInsights => 'Insights';

  @override
  String get tabSettings => 'Settings';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String greetingMorningName(String name) {
    return 'Good morning, $name';
  }

  @override
  String get greetingDay => 'Good afternoon';

  @override
  String greetingDayName(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String get greetingEvening => 'Good evening';

  @override
  String greetingEveningName(String name) {
    return 'Good evening, $name';
  }

  @override
  String get cycleDayLabel => 'day';

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '$count day',
    );
    return '$_temp0';
  }

  @override
  String periodInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Period in $count days',
      one: 'Period in $count day',
    );
    return '$_temp0';
  }

  @override
  String periodExpectedBetween(String from, String to) {
    return 'Period expected between $from and $to';
  }

  @override
  String get roughEstimate => 'rough estimate';

  @override
  String periodDayAccent(int n) {
    return 'Day $n';
  }

  @override
  String get periodDaySubtitle => 'of your period';

  @override
  String periodDay(int n) {
    return 'Day $n of your period';
  }

  @override
  String periodLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Period is $count days late',
      one: 'Period is $count day late',
    );
    return '$_temp0';
  }

  @override
  String daysSinceLastPeriod(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days since your last period',
      one: '$count day since your last period',
    );
    return '$_temp0';
  }

  @override
  String get noDataHint => 'Log when your period starts';

  @override
  String get postpartumHint => 'Log when your period returns';

  @override
  String get phaseMenstruation => 'Menstruation';

  @override
  String get phaseFollicular => 'Follicular phase';

  @override
  String get phaseOvulation => 'Estimated ovulation';

  @override
  String get phaseLuteal => 'Luteal phase';

  @override
  String get fertileDisclaimer =>
      'The fertile window estimate is not a method of contraception.';

  @override
  String get logDay => 'Log day';

  @override
  String get periodStarted => 'Period started';

  @override
  String get periodEnded => 'Period ended';

  @override
  String get quickPeriodStart => 'Start period';

  @override
  String get quickPeriodEnd => 'Period ended';

  @override
  String get quickSymptoms => 'Symptoms';

  @override
  String get quickSex => 'Intimacy';

  @override
  String get quickMood => 'Mood';

  @override
  String get markAsPeriodStart => 'Mark as the start of your period?';

  @override
  String get errFutureDate => 'The date cannot be in the future.';

  @override
  String get errEndBeforeStart => 'The end cannot be before the start.';

  @override
  String get errOverlaps => 'This overlaps another period.';

  @override
  String get cat_flow => 'Flow';

  @override
  String get cat_pain => 'Pain';

  @override
  String get cat_mood => 'Mood';

  @override
  String get cat_energy => 'Energy';

  @override
  String get cat_sleep => 'Sleep';

  @override
  String get cat_skin => 'Skin';

  @override
  String get cat_discharge => 'Discharge';

  @override
  String get cat_sex => 'Sex';

  @override
  String get cat_temperature => 'Temperature';

  @override
  String get cat_meds => 'Medication';

  @override
  String get cat_ovulationTest => 'Ovulation test';

  @override
  String get cat_pregnancyTest => 'Pregnancy test';

  @override
  String get cat_hotFlashes => 'Hot flashes';

  @override
  String get cat_nightSweats => 'Night sweats';

  @override
  String get cat_notes => 'Notes';

  @override
  String get val_flow_spotting => 'Spotting';

  @override
  String get val_flow_light => 'Light';

  @override
  String get val_flow_medium => 'Medium';

  @override
  String get val_flow_heavy => 'Heavy';

  @override
  String get val_pain_cramps => 'Cramps';

  @override
  String get val_pain_headache => 'Headache';

  @override
  String get val_pain_back => 'Back';

  @override
  String get val_pain_breasts => 'Breasts';

  @override
  String get val_pain_joints => 'Joints';

  @override
  String get val_mood_calm => 'Calm';

  @override
  String get val_mood_happy => 'Happy';

  @override
  String get val_mood_sensitive => 'Sensitive';

  @override
  String get val_mood_irritable => 'Irritable';

  @override
  String get val_mood_anxious => 'Anxious';

  @override
  String get val_mood_sad => 'Sad';

  @override
  String get val_energy_low => 'Low';

  @override
  String get val_energy_medium => 'Medium';

  @override
  String get val_energy_high => 'High';

  @override
  String get val_sleep_poor => 'Poor';

  @override
  String get val_sleep_ok => 'Okay';

  @override
  String get val_sleep_good => 'Good';

  @override
  String get val_skin_clear => 'Clear';

  @override
  String get val_skin_oily => 'Oily';

  @override
  String get val_skin_dry => 'Dry';

  @override
  String get val_skin_acne => 'Acne';

  @override
  String get val_discharge_none => 'None';

  @override
  String get val_discharge_sticky => 'Sticky';

  @override
  String get val_discharge_creamy => 'Creamy';

  @override
  String get val_discharge_watery => 'Watery';

  @override
  String get val_discharge_eggWhite => 'Egg white';

  @override
  String get val_sex_protected => 'Protected';

  @override
  String get val_sex_unprotected => 'Unprotected';

  @override
  String get val_meds_pill => 'Pill';

  @override
  String get val_meds_painkiller => 'Painkiller';

  @override
  String get val_meds_other => 'Other';

  @override
  String get val_ovulationTest_negative => 'Negative';

  @override
  String get val_ovulationTest_positive => 'Positive';

  @override
  String get val_pregnancyTest_negative => 'Negative';

  @override
  String get val_pregnancyTest_positive => 'Positive';

  @override
  String get val_hotFlashes_mild => 'Mild';

  @override
  String get val_hotFlashes_moderate => 'Moderate';

  @override
  String get val_hotFlashes_severe => 'Severe';

  @override
  String get val_nightSweats_present => 'Present';

  @override
  String get obWelcomeTitle => 'Your cycle, your rules.';

  @override
  String get obWelcomeBody =>
      'Everything stays on this phone. No account, no ads.';

  @override
  String get obStyleClassicTitle => 'Classic';

  @override
  String get obStyleClassicBody => 'A calm look, no character.';

  @override
  String get obStyleFunTitle => 'Fun';

  @override
  String get obStyleFunBody => 'With a raccoon that reacts to your touch.';

  @override
  String get obStyleHint =>
      'Choose a style. You can change it later in settings.';

  @override
  String get obStart => 'Start';

  @override
  String get obNext => 'Next';

  @override
  String get obSkip => 'Skip';

  @override
  String get obDone => 'Done';

  @override
  String get obEstimateEnough => 'An estimate is enough, I learn as I go.';

  @override
  String get obDontRemember => 'I do not remember';

  @override
  String get obDataOnDevice =>
      'Your data stays on this phone only. Export it before you change phones.';

  @override
  String get obPostpartumReturned => 'Has your period returned yet?';

  @override
  String get obNameTitle => 'What is your name?';

  @override
  String get obNameHint => 'Name (optional)';

  @override
  String get obModeTitle => 'What matters to you right now?';

  @override
  String get modeTracking => 'Tracking my cycle';

  @override
  String get modeConceiving => 'Trying to conceive';

  @override
  String get modePostpartum => 'Postpartum or breastfeeding';

  @override
  String get modePerimenopause => 'Perimenopause';

  @override
  String get obLastPeriodTitle => 'Last period';

  @override
  String get obCycleTitle => 'What is your cycle like?';

  @override
  String get obPeriodLength => 'Period length';

  @override
  String get obCycleLength => 'Cycle length';

  @override
  String get obRegularQuestion => 'Is it regular?';

  @override
  String get regMostly => 'Mostly';

  @override
  String get regNo => 'No';

  @override
  String get regUnknown => 'Not sure';

  @override
  String get obBirthDate => 'I gave birth';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get obCategoriesTitle => 'What would you like to log?';

  @override
  String get obRemindersTitle => 'Reminders';

  @override
  String get obReminderLabel => 'Remind me before my period';

  @override
  String get obReminderDesc =>
      'The notification is discreet and does not mention your period.';

  @override
  String get understood => 'Understood';

  @override
  String cycleDayA11y(int n) {
    return 'cycle day $n';
  }

  @override
  String get errLoad => 'Your data could not be loaded.';

  @override
  String get obNameBody => 'Only used to greet you.';

  @override
  String get obPickRangeHint =>
      'Tap the first day, and the last one if you like.';

  @override
  String get obOptional => 'Optional';

  @override
  String get errGeneric => 'Something went wrong. Please try again.';

  @override
  String get errTemperatureRange =>
      'Enter a temperature between 34.0 and 42.0 °C.';

  @override
  String get temperatureHint => 'e.g. 36.55';

  @override
  String get notesHint => 'Anything about this day';

  @override
  String get markPeriodStartAction => 'Mark';

  @override
  String get periodToday => 'Period expected today';

  @override
  String get periodTodayAccent => 'today';

  @override
  String get startupErrorTitle => 'Your data couldn\'t be opened.';

  @override
  String get startupErrorBody =>
      'Nothing was deleted. Close the app and open it again.';

  @override
  String get calLegendPeriod => 'Period';

  @override
  String get calLegendPredicted => 'Predicted period';

  @override
  String get calLegendPossibleStart => 'Possible start (estimate)';

  @override
  String get calLegendFertile => 'Fertile days (estimate)';

  @override
  String get calLegendOvulation => 'Ovulation (estimate)';

  @override
  String get calLegendEntries => 'Entry';

  @override
  String get calLegendSex => 'Sex';

  @override
  String get calToday => 'today';

  @override
  String get calEditPeriods => 'Edit periods';

  @override
  String get calEditHint => 'Tap your period days. Save when you\'re done.';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get calEditStale =>
      'Your periods changed in the meantime. Please edit them again.';

  @override
  String get insightsAvgCycle => 'Average cycle';

  @override
  String get insightsAvgPeriod => 'Average period';

  @override
  String get insightsShortest => 'Shortest cycle';

  @override
  String get insightsLongest => 'Longest cycle';

  @override
  String get insightsVariability => 'Difference between shortest and longest';

  @override
  String get insightsCycles => 'Past cycles';

  @override
  String get insightsNotCounted => 'not included in averages';

  @override
  String get insightsSymptoms => 'Most frequent entries by phase';

  @override
  String get insightsPhaseNote =>
      'Phases are estimated from your period dates.';

  @override
  String get insightsEmpty =>
      'Insights appear once you\'ve logged at least two period starts.';

  @override
  String insightsTimes(int count) {
    return '$count×';
  }

  @override
  String insightsCycleA11y(String start, String days, String period) {
    return 'Cycle from $start, $days, period $period';
  }

  @override
  String get settingsSectionYou => 'You';

  @override
  String get settingsSectionRemindersPrivacy => 'Reminders and privacy';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsSectionMore => 'More';

  @override
  String get settingsProfile => 'Name and cycle';

  @override
  String get settingsNoName => 'No name';

  @override
  String get settingsCategories => 'What I track';

  @override
  String categoriesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories',
      one: '$count category',
    );
    return '$_temp0';
  }

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsLock => 'App lock';

  @override
  String get stateOn => 'On';

  @override
  String get stateOff => 'Off';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsStyle => 'Style';

  @override
  String get styleClassic => 'Classic';

  @override
  String get styleFun => 'Fun';

  @override
  String get styleClassicHint => 'Calm look';

  @override
  String get styleFunHint => 'With the raccoon';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get followSystem => 'System default';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsDataOnDevice =>
      'Your data is only on this phone. Export it before you switch phones.';

  @override
  String get settingsInfo => 'General information';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsBirthDate => 'Birth date';

  @override
  String get removeDate => 'Remove date';

  @override
  String get settingsShowPredictions => 'Show predictions';

  @override
  String get settingsShowPredictionsHint =>
      'When off, Ritem only keeps your log.';

  @override
  String get flowAlwaysOn => 'Flow is always on.';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsMode => 'Mode';

  @override
  String get notifTitle => 'Ritem';

  @override
  String get notifPeriodDiscreet => 'Take a look at your calendar.';

  @override
  String notifPeriodDescriptive(String days) {
    return 'Your period is expected in $days.';
  }

  @override
  String get notifDailyDiscreet => 'A new day is here.';

  @override
  String get notifDailyDescriptive => 'How was your day? Log it in a few taps.';

  @override
  String get notifPillDiscreet => 'Time for your reminder.';

  @override
  String get notifPillDescriptive => 'Time for your pill.';

  @override
  String get notifChannel => 'Reminders';

  @override
  String get remPeriod => 'Before your period';

  @override
  String get remDaysBefore => 'Days before';

  @override
  String get remTime => 'Time';

  @override
  String get remDaily => 'Daily log';

  @override
  String get remPill => 'Pill';

  @override
  String get remDescriptive => 'Descriptive text';

  @override
  String get remDescriptiveHint =>
      'By default, notifications don\'t say what they\'re about.';

  @override
  String remPreview(String text) {
    return 'Example: $text';
  }

  @override
  String get remPermissionDenied =>
      'Notifications are turned off in your phone\'s settings.';

  @override
  String get lockEnterPin => 'Enter PIN';

  @override
  String get lockWrongPin => 'Wrong PIN.';

  @override
  String lockTooMany(int seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get lockForgot => 'Forgot PIN';

  @override
  String get lockBiometric => 'Unlock with biometrics';

  @override
  String get lockReason => 'Unlock Ritem';

  @override
  String get lockResetReason => 'Confirm it\'s your phone, then set a new PIN.';

  @override
  String get authTitle => 'Unlock Ritem';

  @override
  String get authHint => 'Verify your identity';

  @override
  String pinDigitsEntered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count digits entered',
      one: '$count digit entered',
    );
    return '$_temp0';
  }

  @override
  String get pinChoose => 'Choose a PIN (4–8 digits)';

  @override
  String get pinRepeat => 'Repeat your PIN';

  @override
  String get pinMismatch => 'The PINs don\'t match.';

  @override
  String get pinDelete => 'Delete digit';

  @override
  String get pinConfirm => 'Confirm';

  @override
  String get lockEnable => 'Lock with a PIN';

  @override
  String get lockChange => 'Change PIN';

  @override
  String get lockBioToggle => 'Unlock with biometrics';

  @override
  String get lockExplain =>
      'The lock hides the app\'s content. Your data is always encrypted. If you forget your PIN, reset it with your phone\'s passcode.';

  @override
  String get lockNeedsDeviceLock =>
      'To use a lock, first set a screen lock on your phone. That way you can always reset a forgotten PIN.';

  @override
  String get lockEnterCurrent => 'Enter your current PIN';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutDisclaimerTitle => 'Disclaimer';

  @override
  String get aboutDisclaimer =>
      'Ritem is a self-tracking tool, not a medical device. Predictions and estimates are calculated from your entries and may be inaccurate.';

  @override
  String get aboutPrivacyTitle => 'Privacy';

  @override
  String get aboutPrivacy =>
      'Ritem collects nothing. No account, no ads, no analytics. Your data is encrypted and stored only on this phone.';

  @override
  String get aboutLicenses => 'Licenses';

  @override
  String get infoCycleTitle => 'Cycle';

  @override
  String get infoCycleBody =>
      'A cycle is counted from the first day of your period to the day before the next one. In adults it is often 21 to 35 days long and can vary a little from month to month.';

  @override
  String get infoMenstruationTitle => 'Menstruation';

  @override
  String get infoMenstruationBody =>
      'It usually lasts 2 to 7 days. The first days are often the heaviest.';

  @override
  String get infoFollicularTitle => 'Follicular phase';

  @override
  String get infoFollicularBody =>
      'From the first day of your period until the estimated ovulation. Its length varies the most between cycles.';

  @override
  String get infoOvulationTitle => 'Ovulation (estimate)';

  @override
  String get infoOvulationBody =>
      'The egg is released about 12 to 16 days before the next period. Ritem only estimates this day from the dates of your periods. The fertile window estimate is not a method of contraception.';

  @override
  String get infoLutealTitle => 'Luteal phase';

  @override
  String get infoLutealBody =>
      'From the estimated ovulation until the next period, usually around 14 days.';

  @override
  String get infoDoctorTitle => 'When to see a doctor';

  @override
  String get infoDoctorBody =>
      'Talking to a doctor or gynecologist makes sense if you have not had a period for more than three months and are not pregnant, if bleeding is very heavy or lasts more than seven days, if you bleed between periods or after sex, if pain gets in the way of daily activities, if your cycle suddenly changes noticeably, or if you bleed after menopause. If you have sudden, very severe pain, get help right away.';

  @override
  String get infoSources =>
      'Sources: NIJZ, ACOG, NHS. General information does not replace a doctor\'s advice.';

  @override
  String get raccoonLabel => 'Raccoon';

  @override
  String get raccoonPet => 'Pet';

  @override
  String get throwSnowball => 'Throw a snowball';

  @override
  String get raccoonHead1 => 'hehe, my hat is slipping';

  @override
  String get raccoonHead2 => 'my ears are ticklish';

  @override
  String get raccoonHead3 => 'this is my new hat';

  @override
  String get raccoonHead4 => 'wiggle wiggle go the ears';

  @override
  String get raccoonHead5 => 'who is petting me';

  @override
  String get raccoonNose1 => 'aaa… choo';

  @override
  String get raccoonNose2 => 'my nose is cold';

  @override
  String get raccoonNose3 => 'boop';

  @override
  String get raccoonBelly1 => 'that tickles';

  @override
  String get raccoonBelly2 => 'not the tummy';

  @override
  String get raccoonBelly3 => 'hahaha, stop it';

  @override
  String get raccoonTail1 => 'my tail, my rules';

  @override
  String get raccoonTail2 => 'see the stripes';

  @override
  String get raccoonTail3 => 'swish swish';

  @override
  String get raccoonSnowball1 => 'hey, a snowball';

  @override
  String get raccoonSnowball2 => 'you got me';

  @override
  String get raccoonSnowball3 => 'your turn now';

  @override
  String get raccoonLogged1 => 'noted';

  @override
  String get raccoonLogged2 => 'nice of you to check in';

  @override
  String get raccoonLogged3 => 'thanks for looking after yourself';

  @override
  String get raccoonCozy1 => 'treat yourself to something warm today';

  @override
  String get raccoonCozy2 => 'blanket and tea, that\'s the plan';

  @override
  String get raccoonCozy3 => 'slow is fine too';

  @override
  String get raccoonCozy4 => 'one more sip';

  @override
  String get raccoonCozyLogged1 => 'noted';

  @override
  String get tipsTitle => 'My tips';

  @override
  String get tipsToday => 'Today';

  @override
  String tipSource(String name, String title) {
    return 'Source: $name – $title';
  }

  @override
  String tipCardA11y(String name, String title) {
    return '$title, source $name';
  }

  @override
  String get tipDisclaimer =>
      'General information, not a substitute for medical advice.';

  @override
  String get tipSeeDoctor =>
      'If this gets in the way of daily life, talk to a doctor.';

  @override
  String get tipLinkFailed => 'The link could not be opened.';

  @override
  String get tipOpensBrowser => 'Opens in your browser';
}
