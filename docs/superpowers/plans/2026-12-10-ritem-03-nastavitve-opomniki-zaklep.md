# Ritem — načrt 3: nastavitve, opomniki, zaklep — načrt izvedbe

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Zavihek Nastavitve (ime, način, dolžine, kaj beležim, opomniki, zaklep, videz, jezik, podatki, o aplikaciji, splošne informacije), diskretni lokalni opomniki (pred menstruacijo, dnevno beleženje, tabletka) in neobvezen zaklep s PIN-om/biometrijo z zakrivanjem v predogledu opravil.

**Architecture:** Gradi na `plan-02` (glej `docs/seje.md` »Zapiski za naslednjo sejo«). Platformski paketi so skriti za majhnimi vmesniki (`ReminderScheduler`, `Authenticator`, `PinStore`), ki imajo v testih ponaredke; vsa logika (kateri opomniki, kdaj, s kakšnim besedilom; kdaj zakleniti) je v čistih, testiranih funkcijah in Riverpod kontrolerjih. Zaklep je plast nad celotnim usmerjevalnikom (`MaterialApp.router(builder:)`).

**Tech Stack:** Flutter 3.50 (`package:material_ui/material_ui.dart`), flutter_riverpod 3, drift (SQLCipher), go_router, intl. **Novi paketi:** `flutter_local_notifications` ^23.0.4, `timezone` ^0.11.2, `flutter_timezone` ^5.1.1, `local_auth` ^3.0.2, `crypto` (dart-lang, za zgoščevanje PIN-a).

**Spec:** `docs/superpowers/specs/2026-12-09-ritem-design.md` (§5.1, §8.1 Opomniki, Zasebnost in varnost, Nastavitve, Splošne informacije; §10 korak 7; §12)

## Global Constraints

- Brez dovoljenja `android.permission.INTERNET` v združenem release manifestu. Brez paketov `google_fonts`, `firebase_*`, `sentry*`, `dio`, analitike/oglasov/poročanja napak. **`http` ne sme biti neposredna odvisnost**; kot prehodna je dovoljena **samo** prek `timezone` (ki ga potrebuje `flutter_local_notifications`; koda `http` se v aplikaciji nikoli ne kliče). `tool/check_privacy.sh` to preverja.
- Uvoz `package:material_ui/material_ui.dart`, nikoli `package:flutter/material.dart`.
- Vsi izračuni z datumi uporabljajo `Day`; ura opomnika je »minute od polnoči« (`int`), pretvorba v `TZDateTime` samo v izvedbi `ReminderScheduler`.
- Barve samo prek `RitemColors` (nativni pokrov v predogledu opravil sme uporabiti `#1E1B2E`).
- Besedila: kratka, topla, odrasla, brez »!«, brez medicinskih trditev; nikoli »varen dan«, »ne moreš zanositi«, »ni normalno«. Vse o ovulaciji/plodnih dneh vsebuje »ocena«. Opozorilo dobesedno: »Ocena plodnih dni ni metoda preprečevanja nosečnosti.«
- **Diskretni opomniki privzeto:** naslov in besedilo diskretnih obvestil ne vsebujeta »menstruacija«/»menstruacij«, »period«, »tabletka«/»pill«, »cikel«/»cycle«. Opisna besedila samo, če uporabnica to vklopi.
- Zaklep ščiti vmesnik; podatki se ob pozabljenem PIN-u **nikoli ne brišejo**. PIN se ne shrani v bazo, ampak kot PBKDF2-HMAC-SHA256 (naključna 16-bajtna sol, 20 000 ponovitev) v `flutter_secure_storage`.
- Lokalizacija: vsi nizi v `app_sl.arb` in `app_en.arb`; ICU `plural` (sl: `one`, `two`, `few`, `other`).
- Testni pomočnik: `pumpTestApp(t, {settings, periods, now, overrides})` (`test/helpers.dart`). Ta načrt doda privzete ponaredke `FakeReminderScheduler`, `FakeAuthenticator`, `FakePinStore` (dostopne prek `TestHarness`), da noben test ne kliče platformskih vtičnikov. Po pisanju v bazo `settle(t)`; en drift zapis na `t.runAsync`.

## Review Focus

1. **Zaklep po vrnitvi v aplikacijo** — uporabnica preklopi v drugo aplikacijo in nazaj (ali tapne obvestilo). Pričakovano: zaklepni zaslon je viden, preden se pokaže kakršna koli vsebina; vsebina pod njim je izključena iz bralnikov zaslona. Test v nalogi 6.
2. **Pozabljen PIN** — Pričakovano: »Pozabila sem PIN« → sistemska koda naprave/biometrija → nastavitev novega PIN-a → aplikacija odklenjena, vsi podatki ostanejo. Zaklepa ni mogoče vklopiti, če naprava nima kode za odklep (sicer obnova ne bi bila mogoča). Test v nalogah 6 in 7.
3. **Opomnik pred menstruacijo sledi podatkom** — uporabnica zabeleži začetek menstruacije; napoved se premakne. Pričakovano: opomnik se prestavi; med menstruacijo, pri zamudi, z izklopljenimi napovedmi ali »po porodu« brez dveh menstruacij ga ni. Test v nalogah 4 in 5.
4. **Diskretna besedila** — Pričakovano: privzeta obvestila v obeh jezikih ne razkrijejo vsebine (glej Global Constraints); opisna samo po vklopu. Test v nalogi 4.
5. **Sprememba nastavitev takoj vpliva na Danes in koledar** — dolžina cikla, način »Po porodu«, izklop napovedi. Pričakovano: Danes in koledar se takoj osvežita; pri »Po porodu« z manj kot dvema menstruacijama ni napovedi. Test v nalogi 3.

---

## Struktura datotek

```
lib/core/model/user_settings.dart        + polja za opomnike in zaklep
lib/core/db/settings_repository.dart     + ključi
lib/core/app_info.dart                   kAppVersion (usklajen s pubspec, test)
lib/features/settings/
  settings_screen.dart                   seznam razdelkov
  widgets/settings_tile.dart             skupna vrstica / razdelek
  profile_cycle_screen.dart              ime, način, datum poroda, dolžine, »je reden«, napovedi
  categories_screen.dart                 kaj beležim
  appearance_language.dart               videz + jezik (lista izbire)
  reminders_screen.dart
  lock_settings_screen.dart
  about_screen.dart                      izjava, zasebnost, licence, različica
  info_screen.dart                       splošne informacije (kartice)
lib/features/reminders/
  reminder_plan.dart                     PlannedReminder, ReminderTexts, planReminders(...)
  reminder_scheduler.dart                vmesnik + LocalNotificationsScheduler
  reminder_sync.dart                     reminderSchedulerProvider, reminderSyncProvider
lib/features/lock/
  pin_store.dart                         PinStore (+ SecurePinStore), pbkdf2
  authenticator.dart                     Authenticator (+ LocalAuthAuthenticator)
  lock_controller.dart                   LockController, LockState
  lock_screen.dart                       zaklepni zaslon + številčnica
  pin_setup_sheet.dart                   nastavitev / sprememba PIN-a
  lock_gate.dart                         plast nad aplikacijo
lib/app.dart                             builder: LockGate; watch reminderSyncProvider
lib/router.dart                          /settings in podpoti
lib/features/onboarding/steps/reminders_step.dart   + vrstica zaklepa
android/…, ios/…                         konfiguracija obvestil, biometrije, pokrova
tool/check_privacy.sh                    http samo prek timezone
docs/checklists/plan-03-device-checks.md
```

---

### Task 1: Nastavitve — model in shramba

**Files:**
- Modify: `lib/core/model/user_settings.dart`, `lib/core/db/settings_repository.dart`
- Create: `lib/core/app_info.dart`
- Test: `test/core/model/user_settings_test.dart` (ali obstoječi), `test/core/db/settings_repository_test.dart`, `test/core/app_info_test.dart`

**Interfaces:**
- Produces — nova polja `UserSettings` (privzeto v oklepaju), vključena v `copyWith`, `==`, `hashCode`, `save`/`load`:
  - `int periodReminderDays` (2; 1–7), `int periodReminderMinutes` (540 = 9:00)
  - `bool dailyReminder` (false), `int dailyReminderMinutes` (1200 = 20:00)
  - `bool pillReminder` (false), `int pillReminderMinutes` (1260 = 21:00)
  - `bool descriptiveReminders` (false)
  - `bool lockEnabled` (false), `bool biometricUnlock` (false)
  - Minute so v `0…1439`; neveljavne/neberljive shranjene vrednosti → privzeto (kot za obstoječa polja).
- `const String kAppVersion = '1.0.0';` — test prebere `pubspec.yaml` in preveri, da se ujema z delom `version:` pred `+`.

- [ ] **Step 1: Testi** — `copyWith` vsakega novega polja; `save`→`load` vrne enako; neveljavne vrednosti (`'abc'`, `'2000'` za minute, `'9'` za dni) → privzeto; app_info test.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS** (`flutter test`)
- [ ] **Step 5: Commit** — `feat(settings): reminder and lock fields in settings`

---

### Task 2: Zaslon Nastavitve — ogrodje, videz, jezik, podatki

**Files:**
- Create: `lib/features/settings/settings_screen.dart`, `widgets/settings_tile.dart`, `appearance_language.dart`
- Modify: `lib/router.dart` (`/settings` → `SettingsScreen`, podpoti `/settings/<ime>`; `PlaceholderScreen` in njegova datoteka se odstranita), ARB
- Test: `test/features/settings/settings_screen_test.dart`

**Interfaces:**
- Produces:
  - `SettingsScreen` — `AppBar(title: tabSettings)`, `ListView` z razdelki (naslov razdelka 13 px `textSecondary`, vrstice na `surface`, radij 14) v tem vrstnem redu in s ključi vrstic:
    1. **Ti** — `set-profile` »Ime in cikel« (podnapis: ime ali »Brez imena« · način), `set-categories` »Kaj beležim« (podnapis: število kategorij, `categoriesCount` plural).
    2. **Opomniki in zasebnost** — `set-reminders` »Opomniki«, `set-lock` »Zaklep« (podnapis »Vklopljen«/»Izklopljen«).
    3. **Videz** — `set-theme` »Videz« (podnapis: »Temen« / »Svetel« / »Kot sistem«), `set-language` »Jezik« (»Kot sistem« / »Slovenščina« / »English«).
    4. **Podatki** — besedilo (ne vrstica) `settingsDataOnDevice` »Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.« (izvoz, uvoz in brisanje doda načrt 4).
    5. **Več** — `set-info` »Splošne informacije«, `set-about` »O aplikaciji«.
  - `Future<void> showChoiceSheet<T>(BuildContext context, {required String title, required List<(T value, String label)> options, required T selected, required ValueChanged<T> onSelected})` — spodnji list z `OptionRow` (iz čarovnika) — uporablja se za videz, jezik in način.
  - Videz: `ThemePref.dark` »Temen«, `.light` »Svetel«, `.system` »Kot sistem«. Jezik: `null` »Kot sistem«, `'sl'` »Slovenščina«, `'en'` »English«. Shranjeno takoj (`SettingsRepository.save(settings.copyWith(...))`).
  - Novi nizi (sl / en): `settingsSectionYou` »Ti« / "You", `settingsSectionRemindersPrivacy` »Opomniki in zasebnost« / "Reminders and privacy", `settingsSectionAppearance` »Videz« / "Appearance", `settingsSectionData` »Podatki« / "Data", `settingsSectionMore` »Več« / "More", `settingsProfile` »Ime in cikel« / "Name and cycle", `settingsNoName` »Brez imena« / "No name", `settingsCategories` »Kaj beležim« / "What I track", `categoriesCount(count)` »{count} kategorij…« (plural: one »{count} kategorija«, two »{count} kategoriji«, few »{count} kategorije«, other »{count} kategorij«) / "{count} categories" (one "1 category"), `settingsReminders` »Opomniki« / "Reminders", `settingsLock` »Zaklep« / "App lock", `stateOn` »Vklopljen« / "On", `stateOff` »Izklopljen« / "Off", `settingsTheme` »Videz« / "Theme", `themeDark` »Temen« / "Dark", `themeLight` »Svetel« / "Light", `followSystem` »Kot sistem« / "System default", `settingsLanguage` »Jezik« / "Language", `settingsDataOnDevice` (zgoraj) / "Your data is only on this phone. Export it before you switch phones.", `settingsInfo` »Splošne informacije« / "General information", `settingsAbout` »O aplikaciji« / "About".

- [ ] **Step 1: Testi** — zavihek »Nastavitve« pokaže vse razdelke in besedilo o podatkih; `set-theme` → »Svetel« → `settings.theme == ThemePref.light` in `Theme.of(context).brightness == Brightness.light`; `set-language` → »English« → zavihek se imenuje "Settings"; nazaj na »Kot sistem« → `localeCode == null`; textScaler 2.0 na telefonski širini (1080×2340, dpr 3) brez izjem.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `feat(settings): settings screen with theme and language`

---

### Task 3: Ime in cikel, kaj beležim

**Files:**
- Create: `lib/features/settings/profile_cycle_screen.dart`, `categories_screen.dart`
- Modify: `lib/features/settings/settings_screen.dart`, `lib/router.dart`, ARB; po potrebi premakni `OptionRow`, `StepperRow` iz `lib/features/onboarding/widgets/` v `lib/core/widgets/` (čarovnik ju uvozi od tam)
- Test: `test/features/settings/profile_cycle_test.dart`, `test/features/settings/categories_test.dart`

**Interfaces:**
- Consumes: `defaultCategoriesFor(LifeMode)`, `LogCategory.values`, `categoryLabel`, `CategoryChip`, `StepperRow`, `OptionRow`, `MonthCalendar` (za datum poroda), `showChoiceSheet`.
- Produces:
  - `ProfileCycleScreen` (`/settings/profile`): polje ime (`Key('set-name')`, shrani ob potrditvi ali izhodu iz polja; prazno/samo presledki → `null`), način (`Key('set-mode')` → `showChoiceSheet` z obstoječimi nizi `mode*`), pri `LifeMode.postpartum` vrstica »Datum poroda« (`Key('set-birth')`, neobvezno, `MonthCalendar` v listu, »Odstrani datum«), `StepperRow` za dolžino menstruacije (1–14) in cikla (15–90) z obstoječima nizoma iz čarovnika, »Je reden?« (`Regularity`, obstoječi nizi `reg*`), stikalo »Pokaži napovedi« (`Key('set-predictions')`, `showPredictions`). Vsaka sprememba se shrani takoj.
  - **Pravilo za način:** ob spremembi načina se kategorijam **doda** `defaultCategoriesFor(novNačin)` (nobena se ne odstrani; `sex` nikoli ni dodan).
  - `CategoriesScreen` (`/settings/categories`): čipi za vse `LogCategory.values` v vrstnem redu enuma (izbrani polni koralni), takojšnje shranjevanje; `flow` ostane vedno izbran (čip onemogočen, podnapis »Pretok je vedno vklopljen.«).
  - Novi nizi: `settingsBirthDate` »Datum poroda« / "Birth date", `removeDate` »Odstrani datum« / "Remove date", `settingsShowPredictions` »Pokaži napovedi« / "Show predictions", `settingsShowPredictionsHint` »Ko je izklopljeno, Ritem samo beleži.« / "When off, Ritem only keeps your log.", `flowAlwaysOn` »Pretok je vedno vklopljen.« / "Flow is always on.", `settingsName` »Ime« / "Name", `settingsMode` »Način« / "Mode".

- [ ] **Step 1: Testi** (danes 12-09; `closed(...)` iz `calendar_test_utils.dart`)
  - ena menstruacija `closed([11-22])`, `regularity: mostly`: dolžina cikla 28 → 30 (dva dotika `+`) → Danes pokaže napoved čez 13 dni (22. 12.; uporabi dejanski niz `periodInDays`). (Nastavljena dolžina cikla vpliva samo, dokler ni vsaj enega veljavnega cikla v zgodovini — `predictor.dart`.);
  - način → »Po porodu ali dojim« z eno samo menstruacijo → Danes pokaže `postpartumHint`, koledar nima `predictedPeriod` oznak; kategorije vsebujejo prejšnje + nič novega (postpartum nima dodatnih);
  - način → »Perimenopavza« → kategorije vsebujejo `hotFlashes`, `nightSweats`, `sleep`, ne vsebujejo `sex`;
  - `set-predictions` izklop → Danes nima napovedi (`PredictionsOff` besedilo);
  - ime »  « → shranjeno `null`, pozdrav brez imena;
  - kategorije: vklop »Koža« → beleženje dneva pokaže razdelek »Koža«; čip »Pretok« onemogočen;
  - datum poroda: izbira in odstranitev.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS** (tudi vsi testi čarovnika)
- [ ] **Step 5: Commit** — `feat(settings): name, mode, cycle and categories`

---

### Task 4: Načrtovanje opomnikov in razporejevalnik

**Files:**
- Create: `lib/features/reminders/reminder_plan.dart`, `reminder_scheduler.dart`, `reminder_sync.dart`
- Modify: `pubspec.yaml` (`flutter_local_notifications`, `timezone`, `flutter_timezone`, `crypto` — slednji za nalogo 6, dodaj tukaj), `lib/app.dart`, `tool/check_privacy.sh`, Android (`android/app/build.gradle(.kts)`: core library desugaring; `AndroidManifest.xml`: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, prejemnika `ScheduledNotificationReceiver` in `ScheduledNotificationBootReceiver`; ikona obvestila `res/drawable/ic_stat_ritem.xml` — enobarvna luna), iOS (`AppDelegate.swift` po navodilih paketa za `UNUserNotificationCenter` delegata), ARB, `test/helpers.dart`
- Test: `test/features/reminders/reminder_plan_test.dart`, `test/features/reminders/reminder_sync_test.dart`, `test/tool/` ni potreben (check_privacy se požene ročno)

**Interfaces:**
- Consumes: `CycleStatus` (`Upcoming`, `InPeriod`, `Late`, …, `DatePrediction`, `RangePrediction`), `cycleStatusProvider` (`lib/features/today/today_providers.dart`), `settingsProvider`, `clockProvider`, `lookupAppLocalizations` (generirani `app_localizations.dart`).
- Produces:
  - `sealed class ReminderWhen` — `OnceAt(Day day, int minutes)`, `DailyAt(int minutes)`.
  - `class PlannedReminder { const PlannedReminder({required int id, required String title, required String body, required ReminderWhen when}); }` z vrednostnim `==`. ID-ji: `kPeriodReminderId = 1`, `kDailyReminderId = 2`, `kPillReminderId = 3` (4 je rezerviran za mesečni izvoz v načrtu 4).
  - `class ReminderTexts` — zgrajen iz `AppLocalizations`: `title`, `periodDiscreet`, `periodDescriptive(int days)`, `dailyDiscreet`, `dailyDescriptive`, `pillDiscreet`, `pillDescriptive`.
  - `List<PlannedReminder> planReminders({required UserSettings settings, required CycleStatus status, required DateTime now, required ReminderTexts texts})`:
    - period (če `settings.periodReminder`): samo pri `Upcoming` z `next` (`DatePrediction.day` ali `RangePrediction.from` = `s`): `OnceAt(s − periodReminderDays, periodReminderMinutes)`, če je ta trenutek po `now`; besedilo `periodDescriptive(s − dan opomnika)` ali `periodDiscreet`. Sicer ga ni (`InPeriod`, `Late`, `PredictionsOff`, `NoData`, `PostpartumWaiting`).
    - dnevni (če `dailyReminder`): `DailyAt(dailyReminderMinutes)`; tabletka (če `pillReminder`): `DailyAt(pillReminderMinutes)`.
    - opisno/diskretno po `settings.descriptiveReminders`. Naslov vedno `texts.title`.
  - `abstract interface class ReminderScheduler { Future<bool> requestPermission(); Future<void> sync(List<PlannedReminder> reminders); }` — `sync` prekliče ID-je 1–3, ki jih ni v seznamu, in (ponovno) razporedi podane.
  - `class LocalNotificationsScheduler implements ReminderScheduler` — leno inicializira `timezone` (`initializeTimeZones()` iz `latest_10y`, lokacija iz `FlutterTimezone`), `zonedSchedule` z `AndroidScheduleMode.inexactAllowWhileIdle` (brez dovoljenja za točne alarme), `DailyAt` z `matchDateTimeComponents: DateTimeComponents.time`; Android kanal `reminders` »Opomniki« / "Reminders"; ob tapu odpre aplikacijo (brez posebne navigacije).
  - `final reminderSchedulerProvider = Provider<ReminderScheduler>((_) => LocalNotificationsScheduler());`
  - `final reminderSyncProvider = Provider<void>(...)` — gleda `settingsProvider`, `cycleStatusProvider`, `todayProvider`; ko so podatki naloženi in `onboardingDone`, pokliče `sync(planReminders(...))` (ne čaka, napake ujame in zapiše samo v debug). `RitemApp.build` ga `ref.watch`-a.
  - `test/helpers.dart`: `class FakeReminderScheduler implements ReminderScheduler { List<PlannedReminder> current; bool permissionGranted = true; int permissionRequests; }`; `pumpTestApp` ga privzeto vstavi, `TestHarness.reminders`.
  - `tool/check_privacy.sh`: `http` ni dovoljen kot neposredna odvisnost (`pubspec.yaml` `dependencies:`); v runtime grafu (`flutter pub deps --no-dev --style=list` ali `--json`) je dovoljen samo, če so vsi, ki ga zahtevajo, `timezone`. Ostala prepovedana imena ostanejo.
  - Novi nizi (sl / en): `notifTitle` »Ritem« / "Ritem", `notifPeriodDiscreet` »Poglej svoj koledar.« / "Take a look at your calendar.", `notifPeriodDescriptive(days)` »Menstruacija je pričakovana čez {days}.« (`days` = že oblikovan `daysCount`) / "Your period is expected in {days}.", `notifDailyDiscreet` »Nov dan je tu.« / "A new day is here.", `notifDailyDescriptive` »Kako je bil tvoj dan? Zabeleži ga v nekaj dotikih.« / "How was your day? Log it in a few taps.", `notifPillDiscreet` »Čas za tvoj opomnik.« / "Time for your reminder.", `notifPillDescriptive` »Čas za tabletko.« / "Time for your pill.", `notifChannel` »Opomniki« / "Reminders".

- [ ] **Step 1: Testi** (`now = 2026-12-09 20:00`; zgodovina a → `Upcoming`, `DatePrediction(12-20)`)
  - privzete nastavitve → `[PlannedReminder(id: 1, title: 'Ritem', body: 'Poglej svoj koledar.', when: OnceAt(Day(2026,12,18), 540))]`;
  - `descriptiveReminders: true` → telo »Menstruacija je pričakovana čez 2 dni.«;
  - `RangePrediction(from: 12-10, …)`, `periodReminderDays: 2` → opomnik bi bil 12-08 (preteklost) → ni ga; `periodReminderDays: 1` in `now = 12-09 08:00` → `OnceAt(12-09, 540)`;
  - `InPeriod`, `Late`, `PredictionsOff`, `PostpartumWaiting`, `NoData` → brez opomnika za menstruacijo;
  - `dailyReminder` + `pillReminder` → `DailyAt(1200)` (id 2), `DailyAt(1260)` (id 3);
  - **diskretnost:** za oba jezika (`lookupAppLocalizations(Locale('sl'/'en'))`) diskretna naslov in telesa ne vsebujejo (brez razlike v velikosti črk) `menstruac`, `period`, `tablet`, `pill`, `cikel`, `cycle`;
  - sync: `pumpTestApp` z zgodovino a → `h.reminders.current` vsebuje opomnik 1 za 12-18; zabeleži začetek menstruacije danes (`h.periods.startPeriod(today)`) → po `settle` opomnika 1 ni več (`InPeriod`); `periodReminder: false` → prazno; `onboardingDone: false` → `sync` ni klican.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** (navodila za Android/iOS nastavitev preberi v README paketa v pub cache)
- [ ] **Step 4: Run — PASS** (`flutter test`), `flutter build apk --debug` uspe, `bash tool/check_privacy.sh` OK
- [ ] **Step 5: Commit** — `feat(reminders): discreet local reminders planned from predictions`

---

### Task 5: Zaslon Opomniki in dovoljenje

**Files:**
- Create: `lib/features/settings/reminders_screen.dart`
- Modify: `settings_screen.dart`, `lib/router.dart`, `lib/features/onboarding/onboarding_controller.dart` (po `finish`), ARB
- Test: `test/features/settings/reminders_screen_test.dart`, `test/features/onboarding/…` (obstoječi + nov)

**Interfaces:**
- Consumes: `reminderSchedulerProvider`, `ReminderScheduler.requestPermission`, `showTimePicker`, `daysCount`.
- Produces:
  - `RemindersScreen` (`/settings/reminders`):
    - stikalo »Pred menstruacijo« (`Key('rem-period')`), pod njim (ko je vklopljeno) `StepperRow` »Koliko dni prej« (1–7, `daysCount`) in vrstica ure (`Key('rem-period-time')`, `showTimePicker`, prikaz `HH:mm` po `MaterialLocalizations.formatTimeOfDay` z 24-urno obliko v sl);
    - stikalo »Dnevno beleženje« (`rem-daily`) + ura (`rem-daily-time`);
    - stikalo »Tabletka« (`rem-pill`) + ura (`rem-pill-time`);
    - stikalo »Opisna besedila« (`rem-descriptive`) s podnapisom »Privzeto obvestila ne povedo, za kaj gre.«;
    - besedilo predogleda: »Primer: »Ritem — Nov dan je tu.««, ki sledi stikalu opisnih besedil (`notifTitle — notifDailyDiscreet/Descriptive`).
  - **Dovoljenje:** ob vklopu kateregakoli stikala za opomnik se pokliče `requestPermission()`; če vrne `false`, se stikalo ne vklopi in pokaže se `SnackBar` »Obvestila so izklopljena v nastavitvah telefona.« Ob koncu čarovnika (`finish` uspe) se `requestPermission()` pokliče, če je `periodReminder` vklopljen (napaka ali `false` ne ustavi čarovnika; nastavitev ostane, telefon pač ne bo prikazoval obvestil).
  - Novi nizi: `remPeriod` »Pred menstruacijo« / "Before your period", `remDaysBefore` »Koliko dni prej« / "Days before", `remTime` »Ura« / "Time", `remDaily` »Dnevno beleženje« / "Daily log", `remPill` »Tabletka« / "Pill", `remDescriptive` »Opisna besedila« / "Descriptive text", `remDescriptiveHint` »Privzeto obvestila ne povedo, za kaj gre.« / "By default, notifications don't say what they're about.", `remPreview(text)` »Primer: {text}« / "Example: {text}", `remPermissionDenied` »Obvestila so izklopljena v nastavitvah telefona.« / "Notifications are turned off in your phone's settings.".

- [ ] **Step 1: Testi** — vklop `rem-daily` → `settings.dailyReminder == true`, `h.reminders.permissionRequests == 1`, `h.reminders.current` vsebuje id 2; `permissionGranted = false` → stikalo ostane izklopljeno + SnackBar; sprememba ure prek časovnega izbirnika (vnos 07:30) → `dailyReminderMinutes == 450` in `DailyAt(450)`; `rem-descriptive` → predogled se spremeni v opisno besedilo; čarovnik s privzetim opomnikom → `permissionRequests == 1`; čarovnik z izklopljenim → 0; textScaler 2.0 brez izjem.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `feat(settings): reminders screen with permission handling`

---

### Task 6: Zaklep — PIN, biometrija, zaklepni zaslon

**Files:**
- Create: `lib/features/lock/pin_store.dart`, `authenticator.dart`, `lock_controller.dart`, `lock_screen.dart`, `pin_setup_sheet.dart`, `lock_gate.dart`
- Modify: `pubspec.yaml` (`local_auth`), `lib/app.dart` (`builder: (c, child) => LockGate(child: child!)`), `test/helpers.dart` (ponaredka), Android (`MainActivity` → `FlutterFragmentActivity`; tema, ki jo zahteva `local_auth`; `USE_BIOMETRIC`), iOS (`Info.plist` `NSFaceIDUsageDescription` »Ritem uporablja Face ID za odklep aplikacije.« + `en.lproj/InfoPlist.strings` "Ritem uses Face ID to unlock the app."), ARB
- Test: `test/features/lock/pin_store_test.dart`, `test/features/lock/lock_controller_test.dart`, `test/features/lock/lock_screen_test.dart`

**Interfaces:**
- Produces:
  - `abstract interface class PinStore { Future<bool> hasPin(); Future<void> setPin(String pin); Future<bool> verify(String pin); Future<void> clear(); }`; `SecurePinStore` (ključ `pin_v1` v `flutter_secure_storage` z enakimi možnostmi kot `DbKeyStore`; vrednost `base64(sol):base64(hash)`; primerjava v konstantnem času); `String pbkdf2Sha256(String pin, List<int> salt, {int iterations = 20000})` (32-bajtni izhod) — izpostavljen za test.
  - `abstract interface class Authenticator { Future<bool> isDeviceSecure(); Future<bool> canUseBiometrics(); Future<bool> authenticate({required String reason, required bool biometricOnly}); }`; `LocalAuthAuthenticator` prek `local_auth` (`isDeviceSupported`, `canCheckBiometrics` + `getAvailableBiometrics().isNotEmpty`; izjeme → `false`).
  - Providerja `pinStoreProvider`, `authenticatorProvider`.
  - `class LockState { final bool locked; final int failedAttempts; final DateTime? lockedOutUntil; }`
  - `LockController extends Notifier<LockState>`:
    - začetno `locked = settings.lockEnabled` (ko se nastavitve prvič naložijo; dokler niso naložene in je zaklep morda vklopljen, gate pokaže prazen zaslon v barvi ozadja);
    - `void onLifecycle(AppLifecycleState s)` — pri `hidden` ali `paused` in `lockEnabled` → `locked = true`, razen med `runUnguarded`; `inactive` ne zaklene;
    - `Future<T> runUnguarded<T>(Future<T> Function() f)` — med lastnimi sistemskimi pogovori (biometrija, koda naprave) prehod v ozadje ne zaklene;
    - `Future<bool> unlockWithPin(String pin)` — 5 zaporednih napak → `lockedOutUntil = now + 30 s` (ura iz `clockProvider`); med zaporo vrne `false` brez preverjanja;
    - `Future<bool> unlockWithBiometrics(String reason)` (samo če `biometricUnlock` in `canUseBiometrics`);
    - `Future<bool> verifyDeviceForReset(String reason)` → `authenticate(biometricOnly: false)` prek `runUnguarded`.
  - `LockGate` — `WidgetsBindingObserver`, posreduje stanje kontrolerju; ko je `locked`: `Stack` z `ExcludeSemantics(child: Offstage? ne — ostane zgrajen)` + neprozoren `LockScreen` čez celoten zaslon (tudi čez spodnjo navigacijo in liste na korenskem navigatorju — `LockGate` je nad `Navigator`). Vsebina pod zaklepom je `ExcludeSemantics` in `IgnorePointer`.
  - `LockScreen` — ikona lune (`accent`), »Vpiši PIN«, pike za vnesene števke (4–8), lastna številčnica 0–9 (`Key('pin-0')`…`Key('pin-9')`, `pin-back`, `pin-ok`; `Semantics(button: true, label: '<števka>')`), gumb biometrije (`Key('pin-bio')`, ikona prstnega odtisa, `tooltip` »Odkleni z biometrijo«) samo, če je na voljo — ob prikazu se biometrija ponudi samodejno enkrat na zaklep; napačen PIN → besedilo »Napačen PIN.«; zapora → »Preveč poskusov. Poskusi znova čez {seconds} s.«; `TextButton` »Pozabila sem PIN« (`Key('pin-forgot')`) → `verifyDeviceForReset` → uspeh → `showPinSetupSheet(mustSet: true)` → nov PIN shranjen → odklenjeno; neuspeh → ostane zaklenjeno.
  - `Future<bool> showPinSetupSheet(BuildContext context, WidgetRef ref, {bool mustSet = false})` — dva koraka »Izberi PIN (4–8 številk)« in »Ponovi PIN«; neujemanje → »PIN-a se ne ujemata.« in nazaj na prvi korak; uspeh → `PinStore.setPin`, vrne `true`. Z `mustSet` lista ni mogoče zapreti brez nastavitve (brez potega in brez gumba Prekliči).
  - Ponaredki v `test/helpers.dart`: `FakePinStore` (v pomnilniku), `FakeAuthenticator { bool deviceSecure = true; bool biometrics = false; bool nextResult = true; int calls; }`; `TestHarness.pins`, `TestHarness.auth`.
  - Novi nizi (sl / en): `lockEnterPin` »Vpiši PIN« / "Enter PIN", `lockWrongPin` »Napačen PIN.« / "Wrong PIN.", `lockTooMany(seconds)` »Preveč poskusov. Poskusi znova čez {seconds} s.« / "Too many attempts. Try again in {seconds} s.", `lockForgot` »Pozabila sem PIN« / "Forgot PIN", `lockBiometric` »Odkleni z biometrijo« / "Unlock with biometrics", `lockReason` »Odkleni Ritem« / "Unlock Ritem", `lockResetReason` »Potrdi, da si lastnica telefona, in nastavi nov PIN.« / "Confirm it's your phone, then set a new PIN.", `pinChoose` »Izberi PIN (4–8 številk)« / "Choose a PIN (4–8 digits)", `pinRepeat` »Ponovi PIN« / "Repeat your PIN", `pinMismatch` »PIN-a se ne ujemata.« / "The PINs don't match.", `pinDelete` »Izbriši števko« / "Delete digit", `pinConfirm` »Potrdi« / "Confirm".

- [ ] **Step 1: Testi**
  - `pbkdf2Sha256('1234', [0x00…0x0f], iterations: 1)` je deterministična in 64 hex znakov; `SecurePinStore` prek ponaredka `FlutterSecureStorage` (ali `FlutterSecureStorage.setMockInitialValues({})`): `setPin('2580')`, `verify('2580')` true, `verify('0000')` false, shranjena vrednost ne vsebuje `2580`;
  - `lockEnabled: true` → ob zagonu je viden `LockScreen`, `find.text('Danes', skipOffstage: false)` obstaja, a `tester.getSemantics` ne vsebuje vsebine Danes; pravilen PIN → vsebina vidna;
  - odklenjeno → `AppLifecycleState.inactive` → še vedno odklenjeno; `hidden` → `paused` → `resumed` → `LockScreen`;
  - `runUnguarded` med `paused` ne zaklene;
  - 5× napačen PIN → besedilo zapore; po 30 s (`h.clock` + `settle`) ponovno mogoče;
  - pozabljen PIN: `auth.nextResult = true` → list za nov PIN → »1111« dvakrat → odklenjeno, `pins.verify('1111')`, menstruacije in zapisi v bazi nespremenjeni; `auth.nextResult = false` → ostane zaklenjeno;
  - biometrija: `biometricUnlock: true`, `auth.biometrics = true`, `nextResult = true` → ob prikazu samodejno odklene; `biometricUnlock: false` → gumba `pin-bio` ni;
  - textScaler 2.0 na telefonski širini: številčnica brez izjem.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** (navodila za Android/iOS nastavitev `local_auth` v README paketa)
- [ ] **Step 4: Run — PASS**, `flutter build apk --debug` uspe
- [ ] **Step 5: Commit** — `feat(lock): PIN and biometric app lock`

---

### Task 7: Nastavitve zaklepa in korak 7 čarovnika

**Files:**
- Create: `lib/features/settings/lock_settings_screen.dart`
- Modify: `settings_screen.dart`, `lib/router.dart`, `lib/features/onboarding/steps/reminders_step.dart`, `onboarding_controller.dart` (osnutek `lockEnabled`), ARB
- Test: `test/features/settings/lock_settings_test.dart`, `test/features/onboarding/onboarding_lock_test.dart`

**Interfaces:**
- Consumes: `showPinSetupSheet`, `PinStore`, `Authenticator`, `LockController`.
- Produces:
  - `LockSettingsScreen` (`/settings/lock`):
    - stikalo »Zakleni s PIN-om« (`Key('lock-enable')`): vklop → če `!isDeviceSecure()` → list z besedilom »Za zaklep najprej nastavi kodo za odklep telefona. Tako lahko pozabljen PIN vedno ponastaviš.« in stikalo ostane izklopljeno; sicer `showPinSetupSheet` → uspeh → `lockEnabled: true`. Izklop → potrditev s trenutnim PIN-om (enak številčni list, »Vpiši trenutni PIN«) ali kodo naprave → `lockEnabled: false, biometricUnlock: false`, `PinStore.clear()`.
    - ko je vklopljeno: `Key('lock-change')` »Spremeni PIN« (najprej trenutni PIN, nato nov), `Key('lock-bio')` stikalo »Odklep z biometrijo« (samo če `canUseBiometrics`; vklop zahteva uspešen `authenticate(biometricOnly: true)`).
    - pojasnilo pod stikali (12 px, `textSecondary`): »Zaklep skrije vsebino aplikacije. Podatki so ves čas šifrirani. Če pozabiš PIN, ga ponastaviš s kodo telefona.«
  - Čarovnik, korak 7: pod opomnikom vrstica »Zakleni s PIN-om« (`Key('ob-lock')`, enak videz kot opomnik) → enak tok kot `lock-enable` (preverba naprave, `showPinSetupSheet`), osnutek `lockEnabled`, ki ga `finish` zapiše. Komentar »Zaklep doda načrt 3« odstrani.
  - Novi nizi: `lockEnable` »Zakleni s PIN-om« / "Lock with a PIN", `lockChange` »Spremeni PIN« / "Change PIN", `lockBioToggle` »Odklep z biometrijo« / "Unlock with biometrics", `lockExplain` (zgoraj) / "The lock hides the app's content. Your data is always encrypted. If you forget your PIN, reset it with your phone's passcode.", `lockNeedsDeviceLock` (zgoraj) / "To use a lock, first set a screen lock on your phone. That way you can always reset a forgotten PIN.", `lockEnterCurrent` »Vpiši trenutni PIN« / "Enter your current PIN".

- [ ] **Step 1: Testi** — vklop z `deviceSecure = false` → pojasnilo, `lockEnabled` ostane false, `pins.hasPin()` false; vklop → PIN 2580 dvakrat → `lockEnabled` true, `pins.verify('2580')`; izklop z napačnim PIN-om → ostane vklopljen; s pravim → izklopljen, `hasPin()` false; sprememba PIN-a; biometrija vidna samo z `auth.biometrics = true`; čarovnik: `ob-lock` → PIN → »Pripravljeno« → `settings.lockEnabled` true in ob naslednjem zagonu (nov `pumpTestApp` na isti bazi ali `LockController` ponovno ustvarjen) `LockScreen`; textScaler 2.0.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `feat(lock): lock settings and onboarding lock step`

---

### Task 8: Zakrivanje v predogledu opravil

**Files:**
- Modify: `ios/Runner/SceneDelegate.swift`, `android/app/src/main/kotlin/si/ritem/ritem/MainActivity.kt`
- Create: `docs/checklists/plan-03-device-checks.md`
- Test: ročno (kontrolni seznam); `flutter build apk --debug`, `flutter build ios --simulator --debug` (ali `xcodebuild` za simulator) uspeta

**Interfaces:**
- iOS: v `sceneWillResignActive` doda čez okno `UIView` v barvi `#1E1B2E` z ikono lune v sredini (SF Symbol `moon.fill`, barva `#E58F7B`); v `sceneDidBecomeActive` jo odstrani. Pokliči `super`. Vedno vklopljeno (ne glede na zaklep).
- Android: v `onCreate` na API 33+ `setRecentsScreenshotEnabled(false)`; pod API 33 `window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)` (opomba: pod API 33 to prepreči tudi posnetke zaslona — sprejeto zaradi zasebnosti).
- Kontrolni seznam `plan-03-device-checks.md` (iOS simulator + Android emulator; vsak z ☐ in rezultatom): predogled opravil zakrit; zaklep po preklopu aplikacije; Face ID/prstni odtis; pozabljen PIN s kodo naprave; dnevni opomnik prispe ob nastavljeni uri (nastavi minuto naprej); opomnik pred menstruacijo (testni podatki, ura naprej); obvestila po ponovnem zagonu telefona (Android); diskretno besedilo na zaklenjenem zaslonu; svetel način in angleščina; največja pisava v nastavitvah.

- [ ] **Step 1:** Implementiraj nativno kodo.
- [ ] **Step 2:** Oba builda uspeta; na emulatorju/simulatorju ročno preveri predogled opravil in vpiši rezultat v kontrolni seznam.
- [ ] **Step 3: Commit** — `feat(privacy): hide content in the app switcher`

---

### Task 9: O aplikaciji in splošne informacije

**Files:**
- Create: `lib/features/settings/about_screen.dart`, `info_screen.dart`, `assets/licenses/` (besedila licenc), `lib/core/licenses.dart`
- Modify: `settings_screen.dart`, `lib/router.dart`, `lib/main.dart` (`registerNativeLicenses()`), `pubspec.yaml` (assets), ARB
- Test: `test/features/settings/about_info_test.dart`, `test/core/licenses_test.dart`

**Interfaces:**
- `AboutScreen` (`/settings/about`): ime »Ritem« in `aboutVersion(kAppVersion)` »Različica {version}«; razdelek »Izjava« z `aboutDisclaimer`; razdelek »Zasebnost« z `aboutPrivacy`; `fertileDisclaimer` dobesedno; vrstica »Licence« (`Key('about-licenses')`) → `showLicensePage(applicationName: 'Ritem', applicationVersion: kAppVersion)`. Brez povezav na splet (politika zasebnosti na spletu pride v načrtu 5 / seji P).
- `void registerNativeLicenses()` — `LicenseRegistry.addLicense` za: SQLCipher (BSD, paket »SQLCipher«), OpenSSL (Apache 2.0, »OpenSSL«; samo Android, a se doda vedno), Manrope (SIL OFL 1.1, »Manrope«). Besedila v `assets/licenses/sqlcipher.txt`, `openssl.txt`, `manrope_ofl.txt` — iz izvornih paketov v pub/gradle cache ali uradnih virov (ne izmišljaj besedila; če datoteke ni mogoče najti lokalno, uporabi kanonično besedilo licence in v poročilu navedi vir).
- `InfoScreen` (`/settings/info`): kartice (`surface`, radij 18, naslov 16 px, besedilo 14 px) z besedilom **dobesedno**; en = zvest prevod:
  1. `infoCycleTitle` »Cikel« — `infoCycleBody` »Cikel se šteje od prvega dne menstruacije do dneva pred naslednjo. Pri odraslih je pogosto dolg od 21 do 35 dni in se lahko od meseca do meseca nekoliko razlikuje.«
  2. `infoMenstruationTitle` »Menstruacija« — `infoMenstruationBody` »Običajno traja od 2 do 7 dni. Prvi dnevi so pogosto najmočnejši.«
  3. `infoFollicularTitle` »Folikularna faza« — `infoFollicularBody` »Od prvega dne menstruacije do ovulacije. Njena dolžina se med cikli najbolj spreminja.«
  4. `infoOvulationTitle` »Ovulacija (ocena)« — `infoOvulationBody` »Jajčece se sprosti približno 12 do 16 dni pred naslednjo menstruacijo. Ritem ta dan samo oceni iz datumov tvojih menstruacij. Ocena plodnih dni ni metoda preprečevanja nosečnosti.«
  5. `infoLutealTitle` »Lutealna faza« — `infoLutealBody` »Od ovulacije do naslednje menstruacije, običajno okoli 14 dni.«
  6. `infoDoctorTitle` »Kdaj se posvetovati z zdravnikom« — `infoDoctorBody` »Pogovor z zdravnikom ali ginekologom je smiseln, če menstruacije ni več kot tri mesece in nisi noseča, če je krvavitev zelo močna ali traja več kot sedem dni, če krvaviš med menstruacijami ali po spolnem odnosu, če te bolečine ovirajo pri vsakdanjih opravilih, če se tvoj cikel nenadoma opazno spremeni ali če krvaviš po menopavzi. Ob nenadni zelo hudi bolečini poišči pomoč takoj.«
  - Pod karticami `infoSources` »Viri: NIJZ, ACOG, NHS. Splošne informacije ne nadomestijo nasveta zdravnika.«
- Novi nizi O aplikaciji: `aboutVersion(version)`, `aboutDisclaimerTitle` »Izjava« / "Disclaimer", `aboutDisclaimer` »Ritem je orodje za samospremljanje, ne medicinski pripomoček. Napovedi in ocene so izračunane iz tvojih vnosov in so lahko netočne.« / "Ritem is a self-tracking tool, not a medical device. Predictions and estimates are calculated from your entries and may be inaccurate.", `aboutPrivacyTitle` »Zasebnost« / "Privacy", `aboutPrivacy` »Ritem ne zbira ničesar. Brez računa, brez oglasov, brez analitike. Podatki so šifrirani in shranjeni samo na tem telefonu.« / "Ritem collects nothing. No account, no ads, no analytics. Your data is encrypted and stored only on this phone.", `aboutLicenses` »Licence« / "Licenses".

- [ ] **Step 1: Testi** — O aplikaciji pokaže različico »Različica 1.0.0«, izjavo, zasebnost in `fertileDisclaimer` dobesedno; `about-licenses` odpre stran licenc; `registerNativeLicenses` → `LicenseRegistry.licenses` vsebuje pakete »SQLCipher«, »OpenSSL«, »Manrope«; splošne informacije pokažejo vseh 6 naslovov in vire; **pravila besedil:** v vseh nizih obeh ARB datotek ni »!« in nobene od prepovedanih fraz (`varen dan`, `ne moreš zanositi`, `ni normalno`); vsak niz, ki vsebuje `ovulac` ali `plodn`, vsebuje tudi `ocen` (en: `ovulat`/`fertile` → `estimat`) — test nad ARB datotekama (to zapre vrzel iz načrta 1); textScaler 2.0 brez izjem.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj**
- [ ] **Step 4: Run — PASS**, `flutter analyze`, `bash tool/check_privacy.sh`
- [ ] **Step 5: Commit** — `feat(settings): about, licenses and general information`

---

## Po zaključku

`flutter test`, `flutter analyze`, `bash tool/check_privacy.sh` (polna gradnja), ročni kontrolni seznam `plan-03-device-checks.md` na Android emulatorju (iOS simulator nima okna na tem Macu — kar se da, preveri prek posnetkov zaslona/`simctl`), posodobi `docs/seje.md`, push.

Naslednji je **načrt 4** (izvoz/uvoz, PDF, izbris podatkov). Iz tega načrta uporabi: `LockController.runUnguarded` okoli sistemskega menija za deljenje in izbirnika datotek; ID 4 v `ReminderScheduler` za mesečni opomnik za izvoz (razširi `planReminders`); razdelek »Podatki« v `SettingsScreen` za gumbe izvoz/uvoz/izbris in »Menjava telefona«.
