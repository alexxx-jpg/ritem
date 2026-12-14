// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovenian (`sl`).
class AppLocalizationsSl extends AppLocalizations {
  AppLocalizationsSl([String locale = 'sl']) : super(locale);

  @override
  String get appTitle => 'Ritem';

  @override
  String get tabToday => 'Danes';

  @override
  String get tabCalendar => 'Koledar';

  @override
  String get tabInsights => 'Vpogledi';

  @override
  String get tabSettings => 'Nastavitve';

  @override
  String get greetingMorning => 'Dobro jutro';

  @override
  String greetingMorningName(String name) {
    return 'Dobro jutro, $name';
  }

  @override
  String get greetingDay => 'Dober dan';

  @override
  String greetingDayName(String name) {
    return 'Dober dan, $name';
  }

  @override
  String get greetingEvening => 'Dober večer';

  @override
  String greetingEveningName(String name) {
    return 'Dober večer, $name';
  }

  @override
  String get cycleDayLabel => 'dan';

  @override
  String daysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dni',
      few: '$count dni',
      two: '$count dneva',
      one: '$count dan',
    );
    return '$_temp0';
  }

  @override
  String periodInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Menstruacija čez $count dni',
      few: 'Menstruacija čez $count dni',
      two: 'Menstruacija čez $count dneva',
      one: 'Menstruacija čez $count dan',
    );
    return '$_temp0';
  }

  @override
  String periodExpectedBetween(String from, String to) {
    return 'Menstruacija pričakovana med $from in $to';
  }

  @override
  String get roughEstimate => 'groba ocena';

  @override
  String periodDayAccent(int n) {
    return '$n. dan';
  }

  @override
  String get periodDaySubtitle => 'menstruacije';

  @override
  String periodDay(int n) {
    return '$n. dan menstruacije';
  }

  @override
  String periodLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Menstruacija zamuja $count dni',
      few: 'Menstruacija zamuja $count dni',
      two: 'Menstruacija zamuja $count dneva',
      one: 'Menstruacija zamuja $count dan',
    );
    return '$_temp0';
  }

  @override
  String daysSinceLastPeriod(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dni od zadnje menstruacije',
      few: '$count dni od zadnje menstruacije',
      two: '$count dneva od zadnje menstruacije',
      one: '$count dan od zadnje menstruacije',
    );
    return '$_temp0';
  }

  @override
  String get noDataHint => 'Zabeleži, ko se menstruacija začne';

  @override
  String get postpartumHint => 'Beleži, ko se menstruacija vrne';

  @override
  String get phaseMenstruation => 'Menstruacija';

  @override
  String get phaseFollicular => 'Folikularna faza';

  @override
  String get phaseOvulation => 'Ocena ovulacije';

  @override
  String get phaseLuteal => 'Lutealna faza';

  @override
  String get fertileDisclaimer =>
      'Ocena plodnih dni ni metoda preprečevanja nosečnosti.';

  @override
  String get logDay => 'Zabeleži dan';

  @override
  String get periodStarted => 'Menstruacija se je začela';

  @override
  String get periodEnded => 'Menstruacija se je končala';

  @override
  String get quickPeriodStart => 'Začetek menstruacije';

  @override
  String get quickPeriodEnd => 'Konec menstruacije';

  @override
  String get quickSymptoms => 'Simptomi';

  @override
  String get quickSex => 'Spolnost';

  @override
  String get quickMood => 'Počutje';

  @override
  String get markAsPeriodStart => 'Označi kot začetek menstruacije?';

  @override
  String get errFutureDate => 'Datum ne more biti v prihodnosti.';

  @override
  String get errEndBeforeStart => 'Konec ne more biti pred začetkom.';

  @override
  String get errOverlaps => 'To se prekriva z drugo menstruacijo.';

  @override
  String get cat_flow => 'Pretok';

  @override
  String get cat_pain => 'Bolečine';

  @override
  String get cat_mood => 'Razpoloženje';

  @override
  String get cat_energy => 'Energija';

  @override
  String get cat_sleep => 'Spanje';

  @override
  String get cat_skin => 'Koža';

  @override
  String get cat_discharge => 'Izcedek';

  @override
  String get cat_sex => 'Spolnost';

  @override
  String get cat_temperature => 'Temperatura';

  @override
  String get cat_meds => 'Zdravila';

  @override
  String get cat_ovulationTest => 'Test ovulacije';

  @override
  String get cat_pregnancyTest => 'Test nosečnosti';

  @override
  String get cat_hotFlashes => 'Vročinski oblivi';

  @override
  String get cat_nightSweats => 'Nočno potenje';

  @override
  String get cat_notes => 'Opombe';

  @override
  String get val_flow_spotting => 'Madeži';

  @override
  String get val_flow_light => 'Šibek';

  @override
  String get val_flow_medium => 'Srednji';

  @override
  String get val_flow_heavy => 'Močan';

  @override
  String get val_pain_cramps => 'Krči';

  @override
  String get val_pain_headache => 'Glavobol';

  @override
  String get val_pain_back => 'Hrbet';

  @override
  String get val_pain_breasts => 'Prsi';

  @override
  String get val_pain_joints => 'Sklepi';

  @override
  String get val_mood_calm => 'Mirno';

  @override
  String get val_mood_happy => 'Veselo';

  @override
  String get val_mood_sensitive => 'Občutljivo';

  @override
  String get val_mood_irritable => 'Razdražljivo';

  @override
  String get val_mood_anxious => 'Tesnobno';

  @override
  String get val_mood_sad => 'Žalostno';

  @override
  String get val_energy_low => 'Nizka';

  @override
  String get val_energy_medium => 'Srednja';

  @override
  String get val_energy_high => 'Visoka';

  @override
  String get val_sleep_poor => 'Slabo';

  @override
  String get val_sleep_ok => 'V redu';

  @override
  String get val_sleep_good => 'Dobro';

  @override
  String get val_skin_clear => 'Čista';

  @override
  String get val_skin_oily => 'Mastna';

  @override
  String get val_skin_dry => 'Suha';

  @override
  String get val_skin_acne => 'Akne';

  @override
  String get val_discharge_none => 'Brez';

  @override
  String get val_discharge_sticky => 'Lepljiv';

  @override
  String get val_discharge_creamy => 'Kremast';

  @override
  String get val_discharge_watery => 'Vodén';

  @override
  String get val_discharge_eggWhite => 'Kot beljak';

  @override
  String get val_sex_protected => 'Z zaščito';

  @override
  String get val_sex_unprotected => 'Brez zaščite';

  @override
  String get val_meds_pill => 'Tableta';

  @override
  String get val_meds_painkiller => 'Protibolečinsko';

  @override
  String get val_meds_other => 'Drugo';

  @override
  String get val_ovulationTest_negative => 'Negativen';

  @override
  String get val_ovulationTest_positive => 'Pozitiven';

  @override
  String get val_pregnancyTest_negative => 'Negativen';

  @override
  String get val_pregnancyTest_positive => 'Pozitiven';

  @override
  String get val_hotFlashes_mild => 'Blagi';

  @override
  String get val_hotFlashes_moderate => 'Zmerni';

  @override
  String get val_hotFlashes_severe => 'Močni';

  @override
  String get val_nightSweats_present => 'Prisotno';

  @override
  String get obWelcomeTitle => 'Tvoj cikel, tvoja pravila.';

  @override
  String get obWelcomeBody =>
      'Vse ostane na tem telefonu. Brez računa, brez oglasov.';

  @override
  String get obStyleClassicTitle => 'Classic';

  @override
  String get obStyleClassicBody => 'Miren videz, brez lika.';

  @override
  String get obStyleFunTitle => 'Fun';

  @override
  String get obStyleFunBody => 'Z rakunčkom, ki se odziva na dotik.';

  @override
  String get obStyleHint =>
      'Izberi slog. Kasneje ga lahko spremeniš v nastavitvah.';

  @override
  String get obStart => 'Začni';

  @override
  String get obNext => 'Naprej';

  @override
  String get obSkip => 'Preskoči';

  @override
  String get obDone => 'Pripravljeno';

  @override
  String get obEstimateEnough => 'Ocena je dovolj, učim se sproti.';

  @override
  String get obDontRemember => 'Ne spomnim se';

  @override
  String get obDataOnDevice =>
      'Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.';

  @override
  String get obPostpartumReturned => 'Se je menstruacija že vrnila?';

  @override
  String get obNameTitle => 'Kako ti je ime?';

  @override
  String get obNameHint => 'Ime (neobvezno)';

  @override
  String get obModeTitle => 'Kaj ti je zdaj pomembno?';

  @override
  String get modeTracking => 'Spremljam svoj cikel';

  @override
  String get modeConceiving => 'Poskušam zanositi';

  @override
  String get modePostpartum => 'Po porodu ali dojim';

  @override
  String get modePerimenopause => 'Perimenopavza';

  @override
  String get obLastPeriodTitle => 'Zadnja menstruacija';

  @override
  String get obCycleTitle => 'Kakšen je tvoj cikel?';

  @override
  String get obPeriodLength => 'Dolžina menstruacije';

  @override
  String get obCycleLength => 'Dolžina cikla';

  @override
  String get obRegularQuestion => 'Je reden?';

  @override
  String get regMostly => 'Večinoma';

  @override
  String get regNo => 'Ne';

  @override
  String get regUnknown => 'Ne vem';

  @override
  String get obBirthDate => 'Rodila sem';

  @override
  String get yes => 'Da';

  @override
  String get no => 'Ne';

  @override
  String get obCategoriesTitle => 'Kaj želiš beležiti?';

  @override
  String get obRemindersTitle => 'Opomniki';

  @override
  String get obReminderLabel => 'Opomni me pred menstruacijo';

  @override
  String get obReminderDesc =>
      'Obvestilo je diskretno in ne omenja menstruacije.';

  @override
  String get understood => 'Razumem';

  @override
  String cycleDayA11y(int n) {
    return 'dan cikla $n';
  }

  @override
  String get errLoad => 'Podatkov ni bilo mogoče naložiti.';

  @override
  String get obNameBody => 'Uporabim ga samo za pozdrav.';

  @override
  String get obPickRangeHint => 'Tapni prvi dan, po želji še zadnjega.';

  @override
  String get obOptional => 'Neobvezno';

  @override
  String get errGeneric => 'Nekaj ni uspelo. Poskusi znova.';

  @override
  String get errTemperatureRange => 'Vnesi temperaturo med 34,0 in 42,0 °C.';

  @override
  String get temperatureHint => 'npr. 36,55';

  @override
  String get notesHint => 'Karkoli o tem dnevu';

  @override
  String get markPeriodStartAction => 'Označi';

  @override
  String get periodToday => 'Menstruacija je pričakovana danes';

  @override
  String get periodTodayAccent => 'danes';

  @override
  String get startupErrorTitle => 'Podatkov ni bilo mogoče odpreti.';

  @override
  String get startupErrorBody =>
      'Nič ni izbrisano. Zapri aplikacijo in jo odpri znova.';

  @override
  String get calLegendPeriod => 'Menstruacija';

  @override
  String get calLegendPredicted => 'Napovedana menstruacija';

  @override
  String get calLegendPossibleStart => 'Možen začetek (ocena)';

  @override
  String get calLegendFertile => 'Ocena plodnih dni';

  @override
  String get calLegendOvulation => 'Ocena ovulacije';

  @override
  String get calLegendEntries => 'Zapis';

  @override
  String get calLegendSex => 'Spolni odnos';

  @override
  String get calToday => 'danes';

  @override
  String get calEditPeriods => 'Uredi menstruacije';

  @override
  String get calEditHint => 'Tapni dneve menstruacije. Shrani, ko končaš.';

  @override
  String get save => 'Shrani';

  @override
  String get cancel => 'Prekliči';

  @override
  String get calEditStale =>
      'Menstruacije so se medtem spremenile. Uredi jih znova.';

  @override
  String get insightsAvgCycle => 'Povprečen cikel';

  @override
  String get insightsAvgPeriod => 'Povprečna menstruacija';

  @override
  String get insightsShortest => 'Najkrajši cikel';

  @override
  String get insightsLongest => 'Najdaljši cikel';

  @override
  String get insightsVariability => 'Razlika med najkrajšim in najdaljšim';

  @override
  String get insightsCycles => 'Pretekli cikli';

  @override
  String get insightsNotCounted => 'ni upoštevano v povprečju';

  @override
  String get insightsSymptoms => 'Najpogostejši zapisi po fazah';

  @override
  String get insightsPhaseNote => 'Faze so ocena iz datumov menstruacij.';

  @override
  String get insightsEmpty =>
      'Vpogledi se pokažejo, ko zabeležiš vsaj dva začetka menstruacije.';

  @override
  String insightsTimes(int count) {
    return '$count×';
  }

  @override
  String insightsCycleA11y(String start, String days, String period) {
    return 'Cikel od $start, $days, menstruacija $period';
  }

  @override
  String get settingsSectionYou => 'Ti';

  @override
  String get settingsSectionRemindersPrivacy => 'Opomniki in zasebnost';

  @override
  String get settingsSectionAppearance => 'Videz';

  @override
  String get settingsSectionData => 'Podatki';

  @override
  String get settingsSectionMore => 'Več';

  @override
  String get settingsProfile => 'Ime in cikel';

  @override
  String get settingsNoName => 'Brez imena';

  @override
  String get settingsCategories => 'Kaj beležim';

  @override
  String categoriesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kategorij',
      few: '$count kategorije',
      two: '$count kategoriji',
      one: '$count kategorija',
    );
    return '$_temp0';
  }

  @override
  String get settingsReminders => 'Opomniki';

  @override
  String get settingsLock => 'Zaklep';

  @override
  String get stateOn => 'Vklopljen';

  @override
  String get stateOff => 'Izklopljen';

  @override
  String get settingsTheme => 'Videz';

  @override
  String get settingsStyle => 'Slog';

  @override
  String get styleClassic => 'Classic';

  @override
  String get styleFun => 'Fun';

  @override
  String get styleClassicHint => 'Miren videz';

  @override
  String get styleFunHint => 'Z rakunčkom';

  @override
  String get themeDark => 'Temen';

  @override
  String get themeLight => 'Svetel';

  @override
  String get followSystem => 'Kot sistem';

  @override
  String get settingsLanguage => 'Jezik';

  @override
  String get settingsDataOnDevice =>
      'Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.';

  @override
  String get settingsInfo => 'Splošne informacije';

  @override
  String get settingsAbout => 'O aplikaciji';

  @override
  String get settingsBirthDate => 'Datum poroda';

  @override
  String get removeDate => 'Odstrani datum';

  @override
  String get settingsShowPredictions => 'Pokaži napovedi';

  @override
  String get settingsShowPredictionsHint =>
      'Ko je izklopljeno, Ritem samo beleži.';

  @override
  String get flowAlwaysOn => 'Pretok je vedno vklopljen.';

  @override
  String get settingsName => 'Ime';

  @override
  String get settingsMode => 'Način';

  @override
  String get notifTitle => 'Ritem';

  @override
  String get notifPeriodDiscreet => 'Poglej svoj koledar.';

  @override
  String notifPeriodDescriptive(String days) {
    return 'Menstruacija je pričakovana čez $days.';
  }

  @override
  String get notifDailyDiscreet => 'Nov dan je tu.';

  @override
  String get notifDailyDescriptive =>
      'Kako je bil tvoj dan? Zabeleži ga v nekaj dotikih.';

  @override
  String get notifPillDiscreet => 'Čas za tvoj opomnik.';

  @override
  String get notifPillDescriptive => 'Čas za tabletko.';

  @override
  String get notifChannel => 'Opomniki';

  @override
  String get remPeriod => 'Pred menstruacijo';

  @override
  String get remDaysBefore => 'Koliko dni prej';

  @override
  String get remTime => 'Ura';

  @override
  String get remDaily => 'Dnevno beleženje';

  @override
  String get remPill => 'Tabletka';

  @override
  String get remDescriptive => 'Opisna besedila';

  @override
  String get remDescriptiveHint => 'Privzeto obvestila ne povedo, za kaj gre.';

  @override
  String remPreview(String text) {
    return 'Primer: $text';
  }

  @override
  String get remPermissionDenied =>
      'Obvestila so izklopljena v nastavitvah telefona.';

  @override
  String get lockEnterPin => 'Vpiši PIN';

  @override
  String get lockWrongPin => 'Napačen PIN.';

  @override
  String lockTooMany(int seconds) {
    return 'Preveč poskusov. Poskusi znova čez $seconds s.';
  }

  @override
  String get lockForgot => 'Pozabila sem PIN';

  @override
  String get lockBiometric => 'Odkleni z biometrijo';

  @override
  String get lockReason => 'Odkleni Ritem';

  @override
  String get lockResetReason =>
      'Potrdi, da si lastnica telefona, in nastavi nov PIN.';

  @override
  String get authTitle => 'Odklep Ritem';

  @override
  String get authHint => 'Potrdi svojo identiteto';

  @override
  String pinDigitsEntered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vnesenih $count števk',
      few: 'Vnesene $count števke',
      two: 'Vneseni $count števki',
      one: 'Vnesena $count števka',
    );
    return '$_temp0';
  }

  @override
  String get pinChoose => 'Izberi PIN (4–8 številk)';

  @override
  String get pinRepeat => 'Ponovi PIN';

  @override
  String get pinMismatch => 'PIN-a se ne ujemata.';

  @override
  String get pinDelete => 'Izbriši števko';

  @override
  String get pinConfirm => 'Potrdi';

  @override
  String get lockEnable => 'Zakleni s PIN-om';

  @override
  String get lockChange => 'Spremeni PIN';

  @override
  String get lockBioToggle => 'Odklep z biometrijo';

  @override
  String get lockExplain =>
      'Zaklep skrije vsebino aplikacije. Podatki so ves čas šifrirani. Če pozabiš PIN, ga ponastaviš s kodo telefona.';

  @override
  String get lockNeedsDeviceLock =>
      'Za zaklep najprej nastavi kodo za odklep telefona. Tako lahko pozabljen PIN vedno ponastaviš.';

  @override
  String get lockEnterCurrent => 'Vpiši trenutni PIN';

  @override
  String aboutVersion(String version) {
    return 'Različica $version';
  }

  @override
  String get aboutDisclaimerTitle => 'Izjava';

  @override
  String get aboutDisclaimer =>
      'Ritem je orodje za samospremljanje, ne medicinski pripomoček. Napovedi in ocene so izračunane iz tvojih vnosov in so lahko netočne.';

  @override
  String get aboutPrivacyTitle => 'Zasebnost';

  @override
  String get aboutPrivacy =>
      'Ritem ne zbira ničesar. Brez računa, brez oglasov, brez analitike. Podatki so šifrirani in shranjeni samo na tem telefonu.';

  @override
  String get aboutLicenses => 'Licence';

  @override
  String get infoCycleTitle => 'Cikel';

  @override
  String get infoCycleBody =>
      'Cikel se šteje od prvega dne menstruacije do dneva pred naslednjo. Pri odraslih je pogosto dolg od 21 do 35 dni in se lahko od meseca do meseca nekoliko razlikuje.';

  @override
  String get infoMenstruationTitle => 'Menstruacija';

  @override
  String get infoMenstruationBody =>
      'Običajno traja od 2 do 7 dni. Prvi dnevi so pogosto najmočnejši.';

  @override
  String get infoFollicularTitle => 'Folikularna faza';

  @override
  String get infoFollicularBody =>
      'Od prvega dne menstruacije do ocenjene ovulacije. Njena dolžina se med cikli najbolj spreminja.';

  @override
  String get infoOvulationTitle => 'Ovulacija (ocena)';

  @override
  String get infoOvulationBody =>
      'Jajčece se sprosti približno 12 do 16 dni pred naslednjo menstruacijo. Ritem ta dan samo oceni iz datumov tvojih menstruacij. Ocena plodnih dni ni metoda preprečevanja nosečnosti.';

  @override
  String get infoLutealTitle => 'Lutealna faza';

  @override
  String get infoLutealBody =>
      'Od ocenjene ovulacije do naslednje menstruacije, običajno okoli 14 dni.';

  @override
  String get infoDoctorTitle => 'Kdaj se posvetovati z zdravnikom';

  @override
  String get infoDoctorBody =>
      'Pogovor z zdravnikom ali ginekologom je smiseln, če menstruacije ni več kot tri mesece in nisi noseča, če je krvavitev zelo močna ali traja več kot sedem dni, če krvaviš med menstruacijami ali po spolnem odnosu, če te bolečine ovirajo pri vsakdanjih opravilih, če se tvoj cikel nenadoma opazno spremeni ali če krvaviš po menopavzi. Ob nenadni zelo hudi bolečini poišči pomoč takoj.';

  @override
  String get infoSources =>
      'Viri: NIJZ, ACOG, NHS. Splošne informacije ne nadomestijo nasveta zdravnika.';

  @override
  String get raccoonLabel => 'Rakunček';

  @override
  String get raccoonPet => 'Pobožaj';

  @override
  String get throwSnowball => 'Vrzi kepo';

  @override
  String get raccoonHead1 => 'hihi, kapa mi bo zdrsnila';

  @override
  String get raccoonHead2 => 'ušesa so občutljiva';

  @override
  String get raccoonHead3 => 'to je moja nova kapa';

  @override
  String get raccoonHead4 => 'mig mig z ušesi';

  @override
  String get raccoonHead5 => 'kdo me to boža';

  @override
  String get raccoonNose1 => 'aaa… apči';

  @override
  String get raccoonNose2 => 'nos je mrzel';

  @override
  String get raccoonNose3 => 'pik';

  @override
  String get raccoonBelly1 => 'žgečka';

  @override
  String get raccoonBelly2 => 'ne trebušček';

  @override
  String get raccoonBelly3 => 'hahaha, nehaj';

  @override
  String get raccoonTail1 => 'moj rep, moja pravila';

  @override
  String get raccoonTail2 => 'vidiš proge';

  @override
  String get raccoonTail3 => 'mah mah';

  @override
  String get raccoonSnowball1 => 'ej, kepa';

  @override
  String get raccoonSnowball2 => 'zadela si me';

  @override
  String get raccoonSnowball3 => 'zdaj si ti na vrsti';

  @override
  String get raccoonLogged1 => 'zabeleženo';

  @override
  String get raccoonLogged2 => 'lepo, da si se oglasila';

  @override
  String get raccoonLogged3 => 'hvala, da paziš nase';

  @override
  String get raccoonCozy1 => 'danes si privošči kaj toplega';

  @override
  String get raccoonCozy2 => 'odeja in čaj, to je načrt';

  @override
  String get raccoonCozy3 => 'počasi je tudi v redu';

  @override
  String get raccoonCozy4 => 'še en požirek';

  @override
  String get raccoonCozyLogged1 => 'zabeleženo';

  @override
  String get tipsTitle => 'Moji nasveti';

  @override
  String get tipsToday => 'Danes';

  @override
  String tipSource(String name, String title) {
    return 'Vir: $name – $title';
  }

  @override
  String tipCardA11y(String name, String title) {
    return '$title, vir $name';
  }

  @override
  String get tipDisclaimer =>
      'Splošne informacije, ne nadomeščajo nasveta zdravnika.';

  @override
  String get tipSeeDoctor =>
      'Če te težave močno ovirajo pri vsakdanu, se posvetuj z zdravnikom.';

  @override
  String get tipLinkFailed => 'Povezave ni bilo mogoče odpreti.';

  @override
  String get tipOpensBrowser => 'Odpre se v brskalniku';
}
