import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_sl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('sl'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In sl, this message translates to:
  /// **'Ritem'**
  String get appTitle;

  /// No description provided for @tabToday.
  ///
  /// In sl, this message translates to:
  /// **'Danes'**
  String get tabToday;

  /// No description provided for @tabCalendar.
  ///
  /// In sl, this message translates to:
  /// **'Koledar'**
  String get tabCalendar;

  /// No description provided for @tabInsights.
  ///
  /// In sl, this message translates to:
  /// **'Vpogledi'**
  String get tabInsights;

  /// No description provided for @tabSettings.
  ///
  /// In sl, this message translates to:
  /// **'Nastavitve'**
  String get tabSettings;

  /// No description provided for @greetingMorning.
  ///
  /// In sl, this message translates to:
  /// **'Dobro jutro'**
  String get greetingMorning;

  /// No description provided for @greetingMorningName.
  ///
  /// In sl, this message translates to:
  /// **'Dobro jutro, {name}'**
  String greetingMorningName(String name);

  /// No description provided for @greetingDay.
  ///
  /// In sl, this message translates to:
  /// **'Dober dan'**
  String get greetingDay;

  /// No description provided for @greetingDayName.
  ///
  /// In sl, this message translates to:
  /// **'Dober dan, {name}'**
  String greetingDayName(String name);

  /// No description provided for @greetingEvening.
  ///
  /// In sl, this message translates to:
  /// **'Dober večer'**
  String get greetingEvening;

  /// No description provided for @greetingEveningName.
  ///
  /// In sl, this message translates to:
  /// **'Dober večer, {name}'**
  String greetingEveningName(String name);

  /// No description provided for @cycleDayLabel.
  ///
  /// In sl, this message translates to:
  /// **'dan'**
  String get cycleDayLabel;

  /// No description provided for @daysCount.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{{count} dan} two{{count} dneva} few{{count} dni} other{{count} dni}}'**
  String daysCount(int count);

  /// No description provided for @periodInDays.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{Menstruacija čez {count} dan} two{Menstruacija čez {count} dneva} few{Menstruacija čez {count} dni} other{Menstruacija čez {count} dni}}'**
  String periodInDays(int count);

  /// No description provided for @periodExpectedBetween.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija pričakovana med {from} in {to}'**
  String periodExpectedBetween(String from, String to);

  /// No description provided for @roughEstimate.
  ///
  /// In sl, this message translates to:
  /// **'groba ocena'**
  String get roughEstimate;

  /// No description provided for @periodDayAccent.
  ///
  /// In sl, this message translates to:
  /// **'{n}. dan'**
  String periodDayAccent(int n);

  /// No description provided for @periodDaySubtitle.
  ///
  /// In sl, this message translates to:
  /// **'menstruacije'**
  String get periodDaySubtitle;

  /// No description provided for @periodDay.
  ///
  /// In sl, this message translates to:
  /// **'{n}. dan menstruacije'**
  String periodDay(int n);

  /// No description provided for @periodLate.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{Menstruacija zamuja {count} dan} two{Menstruacija zamuja {count} dneva} few{Menstruacija zamuja {count} dni} other{Menstruacija zamuja {count} dni}}'**
  String periodLate(int count);

  /// No description provided for @daysSinceLastPeriod.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{{count} dan od zadnje menstruacije} two{{count} dneva od zadnje menstruacije} few{{count} dni od zadnje menstruacije} other{{count} dni od zadnje menstruacije}}'**
  String daysSinceLastPeriod(int count);

  /// No description provided for @noDataHint.
  ///
  /// In sl, this message translates to:
  /// **'Zabeleži, ko se menstruacija začne'**
  String get noDataHint;

  /// No description provided for @postpartumHint.
  ///
  /// In sl, this message translates to:
  /// **'Beleži, ko se menstruacija vrne'**
  String get postpartumHint;

  /// No description provided for @phaseMenstruation.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija'**
  String get phaseMenstruation;

  /// No description provided for @phaseFollicular.
  ///
  /// In sl, this message translates to:
  /// **'Folikularna faza'**
  String get phaseFollicular;

  /// No description provided for @phaseOvulation.
  ///
  /// In sl, this message translates to:
  /// **'Ocena ovulacije'**
  String get phaseOvulation;

  /// No description provided for @phaseLuteal.
  ///
  /// In sl, this message translates to:
  /// **'Lutealna faza'**
  String get phaseLuteal;

  /// No description provided for @fertileDisclaimer.
  ///
  /// In sl, this message translates to:
  /// **'Ocena plodnih dni ni metoda preprečevanja nosečnosti.'**
  String get fertileDisclaimer;

  /// No description provided for @logDay.
  ///
  /// In sl, this message translates to:
  /// **'Zabeleži dan'**
  String get logDay;

  /// No description provided for @periodStarted.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija se je začela'**
  String get periodStarted;

  /// No description provided for @periodEnded.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija se je končala'**
  String get periodEnded;

  /// No description provided for @quickPeriodStart.
  ///
  /// In sl, this message translates to:
  /// **'Začetek menstruacije'**
  String get quickPeriodStart;

  /// No description provided for @quickPeriodEnd.
  ///
  /// In sl, this message translates to:
  /// **'Konec menstruacije'**
  String get quickPeriodEnd;

  /// No description provided for @quickSymptoms.
  ///
  /// In sl, this message translates to:
  /// **'Simptomi'**
  String get quickSymptoms;

  /// No description provided for @quickSex.
  ///
  /// In sl, this message translates to:
  /// **'Spolnost'**
  String get quickSex;

  /// No description provided for @quickMood.
  ///
  /// In sl, this message translates to:
  /// **'Počutje'**
  String get quickMood;

  /// No description provided for @markAsPeriodStart.
  ///
  /// In sl, this message translates to:
  /// **'Označi kot začetek menstruacije?'**
  String get markAsPeriodStart;

  /// No description provided for @errFutureDate.
  ///
  /// In sl, this message translates to:
  /// **'Datum ne more biti v prihodnosti.'**
  String get errFutureDate;

  /// No description provided for @errEndBeforeStart.
  ///
  /// In sl, this message translates to:
  /// **'Konec ne more biti pred začetkom.'**
  String get errEndBeforeStart;

  /// No description provided for @errOverlaps.
  ///
  /// In sl, this message translates to:
  /// **'To se prekriva z drugo menstruacijo.'**
  String get errOverlaps;

  /// No description provided for @cat_flow.
  ///
  /// In sl, this message translates to:
  /// **'Pretok'**
  String get cat_flow;

  /// No description provided for @cat_pain.
  ///
  /// In sl, this message translates to:
  /// **'Bolečine'**
  String get cat_pain;

  /// No description provided for @cat_mood.
  ///
  /// In sl, this message translates to:
  /// **'Razpoloženje'**
  String get cat_mood;

  /// No description provided for @cat_energy.
  ///
  /// In sl, this message translates to:
  /// **'Energija'**
  String get cat_energy;

  /// No description provided for @cat_sleep.
  ///
  /// In sl, this message translates to:
  /// **'Spanje'**
  String get cat_sleep;

  /// No description provided for @cat_skin.
  ///
  /// In sl, this message translates to:
  /// **'Koža'**
  String get cat_skin;

  /// No description provided for @cat_discharge.
  ///
  /// In sl, this message translates to:
  /// **'Izcedek'**
  String get cat_discharge;

  /// No description provided for @cat_sex.
  ///
  /// In sl, this message translates to:
  /// **'Spolnost'**
  String get cat_sex;

  /// No description provided for @cat_temperature.
  ///
  /// In sl, this message translates to:
  /// **'Temperatura'**
  String get cat_temperature;

  /// No description provided for @cat_meds.
  ///
  /// In sl, this message translates to:
  /// **'Zdravila'**
  String get cat_meds;

  /// No description provided for @cat_ovulationTest.
  ///
  /// In sl, this message translates to:
  /// **'Test ovulacije'**
  String get cat_ovulationTest;

  /// No description provided for @cat_pregnancyTest.
  ///
  /// In sl, this message translates to:
  /// **'Test nosečnosti'**
  String get cat_pregnancyTest;

  /// No description provided for @cat_hotFlashes.
  ///
  /// In sl, this message translates to:
  /// **'Vročinski oblivi'**
  String get cat_hotFlashes;

  /// No description provided for @cat_nightSweats.
  ///
  /// In sl, this message translates to:
  /// **'Nočno potenje'**
  String get cat_nightSweats;

  /// No description provided for @cat_notes.
  ///
  /// In sl, this message translates to:
  /// **'Opombe'**
  String get cat_notes;

  /// No description provided for @val_flow_spotting.
  ///
  /// In sl, this message translates to:
  /// **'Madeži'**
  String get val_flow_spotting;

  /// No description provided for @val_flow_light.
  ///
  /// In sl, this message translates to:
  /// **'Šibek'**
  String get val_flow_light;

  /// No description provided for @val_flow_medium.
  ///
  /// In sl, this message translates to:
  /// **'Srednji'**
  String get val_flow_medium;

  /// No description provided for @val_flow_heavy.
  ///
  /// In sl, this message translates to:
  /// **'Močan'**
  String get val_flow_heavy;

  /// No description provided for @val_pain_cramps.
  ///
  /// In sl, this message translates to:
  /// **'Krči'**
  String get val_pain_cramps;

  /// No description provided for @val_pain_headache.
  ///
  /// In sl, this message translates to:
  /// **'Glavobol'**
  String get val_pain_headache;

  /// No description provided for @val_pain_back.
  ///
  /// In sl, this message translates to:
  /// **'Hrbet'**
  String get val_pain_back;

  /// No description provided for @val_pain_breasts.
  ///
  /// In sl, this message translates to:
  /// **'Prsi'**
  String get val_pain_breasts;

  /// No description provided for @val_pain_joints.
  ///
  /// In sl, this message translates to:
  /// **'Sklepi'**
  String get val_pain_joints;

  /// No description provided for @val_mood_calm.
  ///
  /// In sl, this message translates to:
  /// **'Mirno'**
  String get val_mood_calm;

  /// No description provided for @val_mood_happy.
  ///
  /// In sl, this message translates to:
  /// **'Veselo'**
  String get val_mood_happy;

  /// No description provided for @val_mood_sensitive.
  ///
  /// In sl, this message translates to:
  /// **'Občutljivo'**
  String get val_mood_sensitive;

  /// No description provided for @val_mood_irritable.
  ///
  /// In sl, this message translates to:
  /// **'Razdražljivo'**
  String get val_mood_irritable;

  /// No description provided for @val_mood_anxious.
  ///
  /// In sl, this message translates to:
  /// **'Tesnobno'**
  String get val_mood_anxious;

  /// No description provided for @val_mood_sad.
  ///
  /// In sl, this message translates to:
  /// **'Žalostno'**
  String get val_mood_sad;

  /// No description provided for @val_energy_low.
  ///
  /// In sl, this message translates to:
  /// **'Nizka'**
  String get val_energy_low;

  /// No description provided for @val_energy_medium.
  ///
  /// In sl, this message translates to:
  /// **'Srednja'**
  String get val_energy_medium;

  /// No description provided for @val_energy_high.
  ///
  /// In sl, this message translates to:
  /// **'Visoka'**
  String get val_energy_high;

  /// No description provided for @val_sleep_poor.
  ///
  /// In sl, this message translates to:
  /// **'Slabo'**
  String get val_sleep_poor;

  /// No description provided for @val_sleep_ok.
  ///
  /// In sl, this message translates to:
  /// **'V redu'**
  String get val_sleep_ok;

  /// No description provided for @val_sleep_good.
  ///
  /// In sl, this message translates to:
  /// **'Dobro'**
  String get val_sleep_good;

  /// No description provided for @val_skin_clear.
  ///
  /// In sl, this message translates to:
  /// **'Čista'**
  String get val_skin_clear;

  /// No description provided for @val_skin_oily.
  ///
  /// In sl, this message translates to:
  /// **'Mastna'**
  String get val_skin_oily;

  /// No description provided for @val_skin_dry.
  ///
  /// In sl, this message translates to:
  /// **'Suha'**
  String get val_skin_dry;

  /// No description provided for @val_skin_acne.
  ///
  /// In sl, this message translates to:
  /// **'Akne'**
  String get val_skin_acne;

  /// No description provided for @val_discharge_none.
  ///
  /// In sl, this message translates to:
  /// **'Brez'**
  String get val_discharge_none;

  /// No description provided for @val_discharge_sticky.
  ///
  /// In sl, this message translates to:
  /// **'Lepljiv'**
  String get val_discharge_sticky;

  /// No description provided for @val_discharge_creamy.
  ///
  /// In sl, this message translates to:
  /// **'Kremast'**
  String get val_discharge_creamy;

  /// No description provided for @val_discharge_watery.
  ///
  /// In sl, this message translates to:
  /// **'Vodén'**
  String get val_discharge_watery;

  /// No description provided for @val_discharge_eggWhite.
  ///
  /// In sl, this message translates to:
  /// **'Kot beljak'**
  String get val_discharge_eggWhite;

  /// No description provided for @val_sex_protected.
  ///
  /// In sl, this message translates to:
  /// **'Z zaščito'**
  String get val_sex_protected;

  /// No description provided for @val_sex_unprotected.
  ///
  /// In sl, this message translates to:
  /// **'Brez zaščite'**
  String get val_sex_unprotected;

  /// No description provided for @val_meds_pill.
  ///
  /// In sl, this message translates to:
  /// **'Tableta'**
  String get val_meds_pill;

  /// No description provided for @val_meds_painkiller.
  ///
  /// In sl, this message translates to:
  /// **'Protibolečinsko'**
  String get val_meds_painkiller;

  /// No description provided for @val_meds_other.
  ///
  /// In sl, this message translates to:
  /// **'Drugo'**
  String get val_meds_other;

  /// No description provided for @val_ovulationTest_negative.
  ///
  /// In sl, this message translates to:
  /// **'Negativen'**
  String get val_ovulationTest_negative;

  /// No description provided for @val_ovulationTest_positive.
  ///
  /// In sl, this message translates to:
  /// **'Pozitiven'**
  String get val_ovulationTest_positive;

  /// No description provided for @val_pregnancyTest_negative.
  ///
  /// In sl, this message translates to:
  /// **'Negativen'**
  String get val_pregnancyTest_negative;

  /// No description provided for @val_pregnancyTest_positive.
  ///
  /// In sl, this message translates to:
  /// **'Pozitiven'**
  String get val_pregnancyTest_positive;

  /// No description provided for @val_hotFlashes_mild.
  ///
  /// In sl, this message translates to:
  /// **'Blagi'**
  String get val_hotFlashes_mild;

  /// No description provided for @val_hotFlashes_moderate.
  ///
  /// In sl, this message translates to:
  /// **'Zmerni'**
  String get val_hotFlashes_moderate;

  /// No description provided for @val_hotFlashes_severe.
  ///
  /// In sl, this message translates to:
  /// **'Močni'**
  String get val_hotFlashes_severe;

  /// No description provided for @val_nightSweats_present.
  ///
  /// In sl, this message translates to:
  /// **'Prisotno'**
  String get val_nightSweats_present;

  /// No description provided for @obWelcomeTitle.
  ///
  /// In sl, this message translates to:
  /// **'Tvoj cikel, tvoja pravila.'**
  String get obWelcomeTitle;

  /// No description provided for @obWelcomeBody.
  ///
  /// In sl, this message translates to:
  /// **'Vse ostane na tem telefonu. Brez računa, brez oglasov.'**
  String get obWelcomeBody;

  /// No description provided for @obStyleClassicTitle.
  ///
  /// In sl, this message translates to:
  /// **'Classic'**
  String get obStyleClassicTitle;

  /// No description provided for @obStyleClassicBody.
  ///
  /// In sl, this message translates to:
  /// **'Miren videz, brez lika.'**
  String get obStyleClassicBody;

  /// No description provided for @obStyleFunTitle.
  ///
  /// In sl, this message translates to:
  /// **'Fun'**
  String get obStyleFunTitle;

  /// No description provided for @obStyleFunBody.
  ///
  /// In sl, this message translates to:
  /// **'Z rakunčkom, ki se odziva na dotik.'**
  String get obStyleFunBody;

  /// No description provided for @obStyleHint.
  ///
  /// In sl, this message translates to:
  /// **'Izberi slog. Kasneje ga lahko spremeniš v nastavitvah.'**
  String get obStyleHint;

  /// No description provided for @obStart.
  ///
  /// In sl, this message translates to:
  /// **'Začni'**
  String get obStart;

  /// No description provided for @obNext.
  ///
  /// In sl, this message translates to:
  /// **'Naprej'**
  String get obNext;

  /// No description provided for @obSkip.
  ///
  /// In sl, this message translates to:
  /// **'Preskoči'**
  String get obSkip;

  /// No description provided for @obDone.
  ///
  /// In sl, this message translates to:
  /// **'Pripravljeno'**
  String get obDone;

  /// No description provided for @obEstimateEnough.
  ///
  /// In sl, this message translates to:
  /// **'Ocena je dovolj, učim se sproti.'**
  String get obEstimateEnough;

  /// No description provided for @obDontRemember.
  ///
  /// In sl, this message translates to:
  /// **'Ne spomnim se'**
  String get obDontRemember;

  /// No description provided for @obDataOnDevice.
  ///
  /// In sl, this message translates to:
  /// **'Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.'**
  String get obDataOnDevice;

  /// No description provided for @obPostpartumReturned.
  ///
  /// In sl, this message translates to:
  /// **'Se je menstruacija že vrnila?'**
  String get obPostpartumReturned;

  /// No description provided for @obNameTitle.
  ///
  /// In sl, this message translates to:
  /// **'Kako ti je ime?'**
  String get obNameTitle;

  /// No description provided for @obNameHint.
  ///
  /// In sl, this message translates to:
  /// **'Ime (neobvezno)'**
  String get obNameHint;

  /// No description provided for @obModeTitle.
  ///
  /// In sl, this message translates to:
  /// **'Kaj ti je zdaj pomembno?'**
  String get obModeTitle;

  /// No description provided for @modeTracking.
  ///
  /// In sl, this message translates to:
  /// **'Spremljam svoj cikel'**
  String get modeTracking;

  /// No description provided for @modeConceiving.
  ///
  /// In sl, this message translates to:
  /// **'Poskušam zanositi'**
  String get modeConceiving;

  /// No description provided for @modePostpartum.
  ///
  /// In sl, this message translates to:
  /// **'Po porodu ali dojim'**
  String get modePostpartum;

  /// No description provided for @modePerimenopause.
  ///
  /// In sl, this message translates to:
  /// **'Perimenopavza'**
  String get modePerimenopause;

  /// No description provided for @obLastPeriodTitle.
  ///
  /// In sl, this message translates to:
  /// **'Zadnja menstruacija'**
  String get obLastPeriodTitle;

  /// No description provided for @obCycleTitle.
  ///
  /// In sl, this message translates to:
  /// **'Kakšen je tvoj cikel?'**
  String get obCycleTitle;

  /// No description provided for @obPeriodLength.
  ///
  /// In sl, this message translates to:
  /// **'Dolžina menstruacije'**
  String get obPeriodLength;

  /// No description provided for @obCycleLength.
  ///
  /// In sl, this message translates to:
  /// **'Dolžina cikla'**
  String get obCycleLength;

  /// No description provided for @obRegularQuestion.
  ///
  /// In sl, this message translates to:
  /// **'Je reden?'**
  String get obRegularQuestion;

  /// No description provided for @regMostly.
  ///
  /// In sl, this message translates to:
  /// **'Večinoma'**
  String get regMostly;

  /// No description provided for @regNo.
  ///
  /// In sl, this message translates to:
  /// **'Ne'**
  String get regNo;

  /// No description provided for @regUnknown.
  ///
  /// In sl, this message translates to:
  /// **'Ne vem'**
  String get regUnknown;

  /// No description provided for @obBirthDate.
  ///
  /// In sl, this message translates to:
  /// **'Rodila sem'**
  String get obBirthDate;

  /// No description provided for @yes.
  ///
  /// In sl, this message translates to:
  /// **'Da'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In sl, this message translates to:
  /// **'Ne'**
  String get no;

  /// No description provided for @obCategoriesTitle.
  ///
  /// In sl, this message translates to:
  /// **'Kaj želiš beležiti?'**
  String get obCategoriesTitle;

  /// No description provided for @obRemindersTitle.
  ///
  /// In sl, this message translates to:
  /// **'Opomniki'**
  String get obRemindersTitle;

  /// No description provided for @obReminderLabel.
  ///
  /// In sl, this message translates to:
  /// **'Opomni me pred menstruacijo'**
  String get obReminderLabel;

  /// No description provided for @obReminderDesc.
  ///
  /// In sl, this message translates to:
  /// **'Obvestilo je diskretno in ne omenja menstruacije.'**
  String get obReminderDesc;

  /// No description provided for @understood.
  ///
  /// In sl, this message translates to:
  /// **'Razumem'**
  String get understood;

  /// No description provided for @cycleDayA11y.
  ///
  /// In sl, this message translates to:
  /// **'dan cikla {n}'**
  String cycleDayA11y(int n);

  /// No description provided for @errLoad.
  ///
  /// In sl, this message translates to:
  /// **'Podatkov ni bilo mogoče naložiti.'**
  String get errLoad;

  /// No description provided for @obNameBody.
  ///
  /// In sl, this message translates to:
  /// **'Uporabim ga samo za pozdrav.'**
  String get obNameBody;

  /// No description provided for @obPickRangeHint.
  ///
  /// In sl, this message translates to:
  /// **'Tapni prvi dan, po želji še zadnjega.'**
  String get obPickRangeHint;

  /// No description provided for @obOptional.
  ///
  /// In sl, this message translates to:
  /// **'Neobvezno'**
  String get obOptional;

  /// No description provided for @errGeneric.
  ///
  /// In sl, this message translates to:
  /// **'Nekaj ni uspelo. Poskusi znova.'**
  String get errGeneric;

  /// No description provided for @errTemperatureRange.
  ///
  /// In sl, this message translates to:
  /// **'Vnesi temperaturo med 34,0 in 42,0 °C.'**
  String get errTemperatureRange;

  /// No description provided for @temperatureHint.
  ///
  /// In sl, this message translates to:
  /// **'npr. 36,55'**
  String get temperatureHint;

  /// No description provided for @notesHint.
  ///
  /// In sl, this message translates to:
  /// **'Karkoli o tem dnevu'**
  String get notesHint;

  /// No description provided for @markPeriodStartAction.
  ///
  /// In sl, this message translates to:
  /// **'Označi'**
  String get markPeriodStartAction;

  /// No description provided for @periodToday.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija je pričakovana danes'**
  String get periodToday;

  /// No description provided for @periodTodayAccent.
  ///
  /// In sl, this message translates to:
  /// **'danes'**
  String get periodTodayAccent;

  /// No description provided for @startupErrorTitle.
  ///
  /// In sl, this message translates to:
  /// **'Podatkov ni bilo mogoče odpreti.'**
  String get startupErrorTitle;

  /// No description provided for @startupErrorBody.
  ///
  /// In sl, this message translates to:
  /// **'Nič ni izbrisano. Zapri aplikacijo in jo odpri znova.'**
  String get startupErrorBody;

  /// No description provided for @calLegendPeriod.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija'**
  String get calLegendPeriod;

  /// No description provided for @calLegendPredicted.
  ///
  /// In sl, this message translates to:
  /// **'Napovedana menstruacija'**
  String get calLegendPredicted;

  /// No description provided for @calLegendPossibleStart.
  ///
  /// In sl, this message translates to:
  /// **'Možen začetek (ocena)'**
  String get calLegendPossibleStart;

  /// No description provided for @calLegendFertile.
  ///
  /// In sl, this message translates to:
  /// **'Ocena plodnih dni'**
  String get calLegendFertile;

  /// No description provided for @calLegendOvulation.
  ///
  /// In sl, this message translates to:
  /// **'Ocena ovulacije'**
  String get calLegendOvulation;

  /// No description provided for @calLegendEntries.
  ///
  /// In sl, this message translates to:
  /// **'Zapis'**
  String get calLegendEntries;

  /// No description provided for @calLegendSex.
  ///
  /// In sl, this message translates to:
  /// **'Spolni odnos'**
  String get calLegendSex;

  /// No description provided for @calToday.
  ///
  /// In sl, this message translates to:
  /// **'danes'**
  String get calToday;

  /// No description provided for @calEditPeriods.
  ///
  /// In sl, this message translates to:
  /// **'Uredi menstruacije'**
  String get calEditPeriods;

  /// No description provided for @calEditHint.
  ///
  /// In sl, this message translates to:
  /// **'Tapni dneve menstruacije. Shrani, ko končaš.'**
  String get calEditHint;

  /// No description provided for @save.
  ///
  /// In sl, this message translates to:
  /// **'Shrani'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In sl, this message translates to:
  /// **'Prekliči'**
  String get cancel;

  /// No description provided for @calEditStale.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacije so se medtem spremenile. Uredi jih znova.'**
  String get calEditStale;

  /// No description provided for @insightsAvgCycle.
  ///
  /// In sl, this message translates to:
  /// **'Povprečen cikel'**
  String get insightsAvgCycle;

  /// No description provided for @insightsAvgPeriod.
  ///
  /// In sl, this message translates to:
  /// **'Povprečna menstruacija'**
  String get insightsAvgPeriod;

  /// No description provided for @insightsShortest.
  ///
  /// In sl, this message translates to:
  /// **'Najkrajši cikel'**
  String get insightsShortest;

  /// No description provided for @insightsLongest.
  ///
  /// In sl, this message translates to:
  /// **'Najdaljši cikel'**
  String get insightsLongest;

  /// No description provided for @insightsVariability.
  ///
  /// In sl, this message translates to:
  /// **'Razlika med najkrajšim in najdaljšim'**
  String get insightsVariability;

  /// No description provided for @insightsCycles.
  ///
  /// In sl, this message translates to:
  /// **'Pretekli cikli'**
  String get insightsCycles;

  /// No description provided for @insightsNotCounted.
  ///
  /// In sl, this message translates to:
  /// **'ni upoštevano v povprečju'**
  String get insightsNotCounted;

  /// No description provided for @insightsSymptoms.
  ///
  /// In sl, this message translates to:
  /// **'Najpogostejši zapisi po fazah'**
  String get insightsSymptoms;

  /// No description provided for @insightsPhaseNote.
  ///
  /// In sl, this message translates to:
  /// **'Faze so ocena iz datumov menstruacij.'**
  String get insightsPhaseNote;

  /// No description provided for @insightsEmpty.
  ///
  /// In sl, this message translates to:
  /// **'Vpogledi se pokažejo, ko zabeležiš vsaj dva začetka menstruacije.'**
  String get insightsEmpty;

  /// No description provided for @insightsTimes.
  ///
  /// In sl, this message translates to:
  /// **'{count}×'**
  String insightsTimes(int count);

  /// Screen reader label for one past cycle; values are already formatted.
  ///
  /// In sl, this message translates to:
  /// **'Cikel od {start}, {days}, menstruacija {period}'**
  String insightsCycleA11y(String start, String days, String period);

  /// No description provided for @settingsSectionYou.
  ///
  /// In sl, this message translates to:
  /// **'Ti'**
  String get settingsSectionYou;

  /// No description provided for @settingsSectionRemindersPrivacy.
  ///
  /// In sl, this message translates to:
  /// **'Opomniki in zasebnost'**
  String get settingsSectionRemindersPrivacy;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In sl, this message translates to:
  /// **'Videz'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionData.
  ///
  /// In sl, this message translates to:
  /// **'Podatki'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionMore.
  ///
  /// In sl, this message translates to:
  /// **'Več'**
  String get settingsSectionMore;

  /// No description provided for @settingsProfile.
  ///
  /// In sl, this message translates to:
  /// **'Ime in cikel'**
  String get settingsProfile;

  /// No description provided for @settingsNoName.
  ///
  /// In sl, this message translates to:
  /// **'Brez imena'**
  String get settingsNoName;

  /// No description provided for @settingsCategories.
  ///
  /// In sl, this message translates to:
  /// **'Kaj beležim'**
  String get settingsCategories;

  /// No description provided for @categoriesCount.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{{count} kategorija} two{{count} kategoriji} few{{count} kategorije} other{{count} kategorij}}'**
  String categoriesCount(num count);

  /// No description provided for @settingsReminders.
  ///
  /// In sl, this message translates to:
  /// **'Opomniki'**
  String get settingsReminders;

  /// No description provided for @settingsLock.
  ///
  /// In sl, this message translates to:
  /// **'Zaklep'**
  String get settingsLock;

  /// No description provided for @stateOn.
  ///
  /// In sl, this message translates to:
  /// **'Vklopljen'**
  String get stateOn;

  /// No description provided for @stateOff.
  ///
  /// In sl, this message translates to:
  /// **'Izklopljen'**
  String get stateOff;

  /// No description provided for @settingsTheme.
  ///
  /// In sl, this message translates to:
  /// **'Videz'**
  String get settingsTheme;

  /// No description provided for @settingsStyle.
  ///
  /// In sl, this message translates to:
  /// **'Slog'**
  String get settingsStyle;

  /// No description provided for @styleClassic.
  ///
  /// In sl, this message translates to:
  /// **'Classic'**
  String get styleClassic;

  /// No description provided for @styleFun.
  ///
  /// In sl, this message translates to:
  /// **'Fun'**
  String get styleFun;

  /// No description provided for @styleClassicHint.
  ///
  /// In sl, this message translates to:
  /// **'Miren videz'**
  String get styleClassicHint;

  /// No description provided for @styleFunHint.
  ///
  /// In sl, this message translates to:
  /// **'Z rakunčkom'**
  String get styleFunHint;

  /// No description provided for @themeDark.
  ///
  /// In sl, this message translates to:
  /// **'Temen'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In sl, this message translates to:
  /// **'Svetel'**
  String get themeLight;

  /// No description provided for @followSystem.
  ///
  /// In sl, this message translates to:
  /// **'Kot sistem'**
  String get followSystem;

  /// No description provided for @settingsLanguage.
  ///
  /// In sl, this message translates to:
  /// **'Jezik'**
  String get settingsLanguage;

  /// No description provided for @settingsDataOnDevice.
  ///
  /// In sl, this message translates to:
  /// **'Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.'**
  String get settingsDataOnDevice;

  /// No description provided for @settingsInfo.
  ///
  /// In sl, this message translates to:
  /// **'Splošne informacije'**
  String get settingsInfo;

  /// No description provided for @settingsAbout.
  ///
  /// In sl, this message translates to:
  /// **'O aplikaciji'**
  String get settingsAbout;

  /// No description provided for @settingsBirthDate.
  ///
  /// In sl, this message translates to:
  /// **'Datum poroda'**
  String get settingsBirthDate;

  /// No description provided for @removeDate.
  ///
  /// In sl, this message translates to:
  /// **'Odstrani datum'**
  String get removeDate;

  /// No description provided for @settingsShowPredictions.
  ///
  /// In sl, this message translates to:
  /// **'Pokaži napovedi'**
  String get settingsShowPredictions;

  /// No description provided for @settingsShowPredictionsHint.
  ///
  /// In sl, this message translates to:
  /// **'Ko je izklopljeno, Ritem samo beleži.'**
  String get settingsShowPredictionsHint;

  /// No description provided for @flowAlwaysOn.
  ///
  /// In sl, this message translates to:
  /// **'Pretok je vedno vklopljen.'**
  String get flowAlwaysOn;

  /// No description provided for @settingsName.
  ///
  /// In sl, this message translates to:
  /// **'Ime'**
  String get settingsName;

  /// No description provided for @settingsMode.
  ///
  /// In sl, this message translates to:
  /// **'Način'**
  String get settingsMode;

  /// No description provided for @notifTitle.
  ///
  /// In sl, this message translates to:
  /// **'Ritem'**
  String get notifTitle;

  /// No description provided for @notifPeriodDiscreet.
  ///
  /// In sl, this message translates to:
  /// **'Poglej svoj koledar.'**
  String get notifPeriodDiscreet;

  /// No description provided for @notifPeriodDescriptive.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija je pričakovana čez {days}.'**
  String notifPeriodDescriptive(String days);

  /// No description provided for @notifDailyDiscreet.
  ///
  /// In sl, this message translates to:
  /// **'Nov dan je tu.'**
  String get notifDailyDiscreet;

  /// No description provided for @notifDailyDescriptive.
  ///
  /// In sl, this message translates to:
  /// **'Kako je bil tvoj dan? Zabeleži ga v nekaj dotikih.'**
  String get notifDailyDescriptive;

  /// No description provided for @notifPillDiscreet.
  ///
  /// In sl, this message translates to:
  /// **'Čas za tvoj opomnik.'**
  String get notifPillDiscreet;

  /// No description provided for @notifPillDescriptive.
  ///
  /// In sl, this message translates to:
  /// **'Čas za tabletko.'**
  String get notifPillDescriptive;

  /// No description provided for @notifChannel.
  ///
  /// In sl, this message translates to:
  /// **'Opomniki'**
  String get notifChannel;

  /// No description provided for @remPeriod.
  ///
  /// In sl, this message translates to:
  /// **'Pred menstruacijo'**
  String get remPeriod;

  /// No description provided for @remDaysBefore.
  ///
  /// In sl, this message translates to:
  /// **'Koliko dni prej'**
  String get remDaysBefore;

  /// No description provided for @remTime.
  ///
  /// In sl, this message translates to:
  /// **'Ura'**
  String get remTime;

  /// No description provided for @remDaily.
  ///
  /// In sl, this message translates to:
  /// **'Dnevno beleženje'**
  String get remDaily;

  /// No description provided for @remPill.
  ///
  /// In sl, this message translates to:
  /// **'Tabletka'**
  String get remPill;

  /// No description provided for @remDescriptive.
  ///
  /// In sl, this message translates to:
  /// **'Opisna besedila'**
  String get remDescriptive;

  /// No description provided for @remDescriptiveHint.
  ///
  /// In sl, this message translates to:
  /// **'Privzeto obvestila ne povedo, za kaj gre.'**
  String get remDescriptiveHint;

  /// No description provided for @remPreview.
  ///
  /// In sl, this message translates to:
  /// **'Primer: {text}'**
  String remPreview(String text);

  /// No description provided for @remPermissionDenied.
  ///
  /// In sl, this message translates to:
  /// **'Obvestila so izklopljena v nastavitvah telefona.'**
  String get remPermissionDenied;

  /// No description provided for @lockEnterPin.
  ///
  /// In sl, this message translates to:
  /// **'Vpiši PIN'**
  String get lockEnterPin;

  /// No description provided for @lockWrongPin.
  ///
  /// In sl, this message translates to:
  /// **'Napačen PIN.'**
  String get lockWrongPin;

  /// No description provided for @lockTooMany.
  ///
  /// In sl, this message translates to:
  /// **'Preveč poskusov. Poskusi znova čez {seconds} s.'**
  String lockTooMany(int seconds);

  /// No description provided for @lockForgot.
  ///
  /// In sl, this message translates to:
  /// **'Pozabila sem PIN'**
  String get lockForgot;

  /// No description provided for @lockBiometric.
  ///
  /// In sl, this message translates to:
  /// **'Odkleni z biometrijo'**
  String get lockBiometric;

  /// No description provided for @lockReason.
  ///
  /// In sl, this message translates to:
  /// **'Odkleni Ritem'**
  String get lockReason;

  /// No description provided for @lockResetReason.
  ///
  /// In sl, this message translates to:
  /// **'Potrdi, da si lastnica telefona, in nastavi nov PIN.'**
  String get lockResetReason;

  /// No description provided for @authTitle.
  ///
  /// In sl, this message translates to:
  /// **'Odklep Ritem'**
  String get authTitle;

  /// No description provided for @authHint.
  ///
  /// In sl, this message translates to:
  /// **'Potrdi svojo identiteto'**
  String get authHint;

  /// No description provided for @pinDigitsEntered.
  ///
  /// In sl, this message translates to:
  /// **'{count, plural, one{Vnesena {count} števka} two{Vneseni {count} števki} few{Vnesene {count} števke} other{Vnesenih {count} števk}}'**
  String pinDigitsEntered(int count);

  /// No description provided for @pinChoose.
  ///
  /// In sl, this message translates to:
  /// **'Izberi PIN (4–8 številk)'**
  String get pinChoose;

  /// No description provided for @pinRepeat.
  ///
  /// In sl, this message translates to:
  /// **'Ponovi PIN'**
  String get pinRepeat;

  /// No description provided for @pinMismatch.
  ///
  /// In sl, this message translates to:
  /// **'PIN-a se ne ujemata.'**
  String get pinMismatch;

  /// No description provided for @pinDelete.
  ///
  /// In sl, this message translates to:
  /// **'Izbriši števko'**
  String get pinDelete;

  /// No description provided for @pinConfirm.
  ///
  /// In sl, this message translates to:
  /// **'Potrdi'**
  String get pinConfirm;

  /// No description provided for @lockEnable.
  ///
  /// In sl, this message translates to:
  /// **'Zakleni s PIN-om'**
  String get lockEnable;

  /// No description provided for @lockChange.
  ///
  /// In sl, this message translates to:
  /// **'Spremeni PIN'**
  String get lockChange;

  /// No description provided for @lockBioToggle.
  ///
  /// In sl, this message translates to:
  /// **'Odklep z biometrijo'**
  String get lockBioToggle;

  /// No description provided for @lockExplain.
  ///
  /// In sl, this message translates to:
  /// **'Zaklep skrije vsebino aplikacije. Podatki so ves čas šifrirani. Če pozabiš PIN, ga ponastaviš s kodo telefona.'**
  String get lockExplain;

  /// No description provided for @lockNeedsDeviceLock.
  ///
  /// In sl, this message translates to:
  /// **'Za zaklep najprej nastavi kodo za odklep telefona. Tako lahko pozabljen PIN vedno ponastaviš.'**
  String get lockNeedsDeviceLock;

  /// No description provided for @lockEnterCurrent.
  ///
  /// In sl, this message translates to:
  /// **'Vpiši trenutni PIN'**
  String get lockEnterCurrent;

  /// No description provided for @aboutVersion.
  ///
  /// In sl, this message translates to:
  /// **'Različica {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutDisclaimerTitle.
  ///
  /// In sl, this message translates to:
  /// **'Izjava'**
  String get aboutDisclaimerTitle;

  /// No description provided for @aboutDisclaimer.
  ///
  /// In sl, this message translates to:
  /// **'Ritem je orodje za samospremljanje, ne medicinski pripomoček. Napovedi in ocene so izračunane iz tvojih vnosov in so lahko netočne.'**
  String get aboutDisclaimer;

  /// No description provided for @aboutPrivacyTitle.
  ///
  /// In sl, this message translates to:
  /// **'Zasebnost'**
  String get aboutPrivacyTitle;

  /// No description provided for @aboutPrivacy.
  ///
  /// In sl, this message translates to:
  /// **'Ritem ne zbira ničesar. Brez računa, brez oglasov, brez analitike. Podatki so šifrirani in shranjeni samo na tem telefonu.'**
  String get aboutPrivacy;

  /// No description provided for @aboutLicenses.
  ///
  /// In sl, this message translates to:
  /// **'Licence'**
  String get aboutLicenses;

  /// No description provided for @infoCycleTitle.
  ///
  /// In sl, this message translates to:
  /// **'Cikel'**
  String get infoCycleTitle;

  /// No description provided for @infoCycleBody.
  ///
  /// In sl, this message translates to:
  /// **'Cikel se šteje od prvega dne menstruacije do dneva pred naslednjo. Pri odraslih je pogosto dolg od 21 do 35 dni in se lahko od meseca do meseca nekoliko razlikuje.'**
  String get infoCycleBody;

  /// No description provided for @infoMenstruationTitle.
  ///
  /// In sl, this message translates to:
  /// **'Menstruacija'**
  String get infoMenstruationTitle;

  /// No description provided for @infoMenstruationBody.
  ///
  /// In sl, this message translates to:
  /// **'Običajno traja od 2 do 7 dni. Prvi dnevi so pogosto najmočnejši.'**
  String get infoMenstruationBody;

  /// No description provided for @infoFollicularTitle.
  ///
  /// In sl, this message translates to:
  /// **'Folikularna faza'**
  String get infoFollicularTitle;

  /// No description provided for @infoFollicularBody.
  ///
  /// In sl, this message translates to:
  /// **'Od prvega dne menstruacije do ocenjene ovulacije. Njena dolžina se med cikli najbolj spreminja.'**
  String get infoFollicularBody;

  /// No description provided for @infoOvulationTitle.
  ///
  /// In sl, this message translates to:
  /// **'Ovulacija (ocena)'**
  String get infoOvulationTitle;

  /// No description provided for @infoOvulationBody.
  ///
  /// In sl, this message translates to:
  /// **'Jajčece se sprosti približno 12 do 16 dni pred naslednjo menstruacijo. Ritem ta dan samo oceni iz datumov tvojih menstruacij. Ocena plodnih dni ni metoda preprečevanja nosečnosti.'**
  String get infoOvulationBody;

  /// No description provided for @infoLutealTitle.
  ///
  /// In sl, this message translates to:
  /// **'Lutealna faza'**
  String get infoLutealTitle;

  /// No description provided for @infoLutealBody.
  ///
  /// In sl, this message translates to:
  /// **'Od ocenjene ovulacije do naslednje menstruacije, običajno okoli 14 dni.'**
  String get infoLutealBody;

  /// No description provided for @infoDoctorTitle.
  ///
  /// In sl, this message translates to:
  /// **'Kdaj se posvetovati z zdravnikom'**
  String get infoDoctorTitle;

  /// No description provided for @infoDoctorBody.
  ///
  /// In sl, this message translates to:
  /// **'Pogovor z zdravnikom ali ginekologom je smiseln, če menstruacije ni več kot tri mesece in nisi noseča, če je krvavitev zelo močna ali traja več kot sedem dni, če krvaviš med menstruacijami ali po spolnem odnosu, če te bolečine ovirajo pri vsakdanjih opravilih, če se tvoj cikel nenadoma opazno spremeni ali če krvaviš po menopavzi. Ob nenadni zelo hudi bolečini poišči pomoč takoj.'**
  String get infoDoctorBody;

  /// No description provided for @infoSources.
  ///
  /// In sl, this message translates to:
  /// **'Viri: NIJZ, ACOG, NHS. Splošne informacije ne nadomestijo nasveta zdravnika.'**
  String get infoSources;

  /// No description provided for @raccoonLabel.
  ///
  /// In sl, this message translates to:
  /// **'Rakunček'**
  String get raccoonLabel;

  /// No description provided for @raccoonPet.
  ///
  /// In sl, this message translates to:
  /// **'Pobožaj'**
  String get raccoonPet;

  /// No description provided for @throwSnowball.
  ///
  /// In sl, this message translates to:
  /// **'Vrzi kepo'**
  String get throwSnowball;

  /// No description provided for @raccoonHead1.
  ///
  /// In sl, this message translates to:
  /// **'hihi, kapa mi bo zdrsnila'**
  String get raccoonHead1;

  /// No description provided for @raccoonHead2.
  ///
  /// In sl, this message translates to:
  /// **'ušesa so občutljiva'**
  String get raccoonHead2;

  /// No description provided for @raccoonHead3.
  ///
  /// In sl, this message translates to:
  /// **'to je moja nova kapa'**
  String get raccoonHead3;

  /// No description provided for @raccoonHead4.
  ///
  /// In sl, this message translates to:
  /// **'mig mig z ušesi'**
  String get raccoonHead4;

  /// No description provided for @raccoonHead5.
  ///
  /// In sl, this message translates to:
  /// **'kdo me to boža'**
  String get raccoonHead5;

  /// No description provided for @raccoonNose1.
  ///
  /// In sl, this message translates to:
  /// **'aaa… apči'**
  String get raccoonNose1;

  /// No description provided for @raccoonNose2.
  ///
  /// In sl, this message translates to:
  /// **'nos je mrzel'**
  String get raccoonNose2;

  /// No description provided for @raccoonNose3.
  ///
  /// In sl, this message translates to:
  /// **'pik'**
  String get raccoonNose3;

  /// No description provided for @raccoonBelly1.
  ///
  /// In sl, this message translates to:
  /// **'žgečka'**
  String get raccoonBelly1;

  /// No description provided for @raccoonBelly2.
  ///
  /// In sl, this message translates to:
  /// **'ne trebušček'**
  String get raccoonBelly2;

  /// No description provided for @raccoonBelly3.
  ///
  /// In sl, this message translates to:
  /// **'hahaha, nehaj'**
  String get raccoonBelly3;

  /// No description provided for @raccoonTail1.
  ///
  /// In sl, this message translates to:
  /// **'moj rep, moja pravila'**
  String get raccoonTail1;

  /// No description provided for @raccoonTail2.
  ///
  /// In sl, this message translates to:
  /// **'vidiš proge'**
  String get raccoonTail2;

  /// No description provided for @raccoonTail3.
  ///
  /// In sl, this message translates to:
  /// **'mah mah'**
  String get raccoonTail3;

  /// No description provided for @raccoonSnowball1.
  ///
  /// In sl, this message translates to:
  /// **'ej, kepa'**
  String get raccoonSnowball1;

  /// No description provided for @raccoonSnowball2.
  ///
  /// In sl, this message translates to:
  /// **'zadela si me'**
  String get raccoonSnowball2;

  /// No description provided for @raccoonSnowball3.
  ///
  /// In sl, this message translates to:
  /// **'zdaj si ti na vrsti'**
  String get raccoonSnowball3;

  /// No description provided for @raccoonLogged1.
  ///
  /// In sl, this message translates to:
  /// **'zabeleženo'**
  String get raccoonLogged1;

  /// No description provided for @raccoonLogged2.
  ///
  /// In sl, this message translates to:
  /// **'lepo, da si se oglasila'**
  String get raccoonLogged2;

  /// No description provided for @raccoonLogged3.
  ///
  /// In sl, this message translates to:
  /// **'hvala, da paziš nase'**
  String get raccoonLogged3;

  /// No description provided for @raccoonCozy1.
  ///
  /// In sl, this message translates to:
  /// **'danes si privošči kaj toplega'**
  String get raccoonCozy1;

  /// No description provided for @raccoonCozy2.
  ///
  /// In sl, this message translates to:
  /// **'odeja in čaj, to je načrt'**
  String get raccoonCozy2;

  /// No description provided for @raccoonCozy3.
  ///
  /// In sl, this message translates to:
  /// **'počasi je tudi v redu'**
  String get raccoonCozy3;

  /// No description provided for @raccoonCozy4.
  ///
  /// In sl, this message translates to:
  /// **'še en požirek'**
  String get raccoonCozy4;

  /// No description provided for @raccoonCozyLogged1.
  ///
  /// In sl, this message translates to:
  /// **'zabeleženo'**
  String get raccoonCozyLogged1;

  /// No description provided for @tipsTitle.
  ///
  /// In sl, this message translates to:
  /// **'Moji nasveti'**
  String get tipsTitle;

  /// No description provided for @tipsToday.
  ///
  /// In sl, this message translates to:
  /// **'Danes'**
  String get tipsToday;

  /// No description provided for @tipSource.
  ///
  /// In sl, this message translates to:
  /// **'Vir: {name} – {title}'**
  String tipSource(String name, String title);

  /// No description provided for @tipCardA11y.
  ///
  /// In sl, this message translates to:
  /// **'{title}, vir {name}'**
  String tipCardA11y(String name, String title);

  /// No description provided for @tipDisclaimer.
  ///
  /// In sl, this message translates to:
  /// **'Splošne informacije, ne nadomeščajo nasveta zdravnika.'**
  String get tipDisclaimer;

  /// No description provided for @tipSeeDoctor.
  ///
  /// In sl, this message translates to:
  /// **'Če te težave močno ovirajo pri vsakdanu, se posvetuj z zdravnikom.'**
  String get tipSeeDoctor;

  /// No description provided for @tipLinkFailed.
  ///
  /// In sl, this message translates to:
  /// **'Povezave ni bilo mogoče odpreti.'**
  String get tipLinkFailed;

  /// No description provided for @tipOpensBrowser.
  ///
  /// In sl, this message translates to:
  /// **'Odpre se v brskalniku'**
  String get tipOpensBrowser;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'sl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'sl':
      return AppLocalizationsSl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
