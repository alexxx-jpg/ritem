# Ritem — načrt 1: temelji in prvi uporabni rez — načrt izvedbe

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Flutter aplikacija (iOS + Android), ki se namesti, opravi čarovnik v 7 korakih, shrani podatke v šifrirano lokalno bazo, na zaslonu Danes pravilno prikaže stanje cikla po pravilih §11 in omogoča beleženje dneva ter začetek/konec menstruacije — brez kakršnegakoli omrežnega dostopa.

**Architecture:** Feature-first (`lib/features/<funkcija>/`) nad jedrom `lib/core/` (vrednostni tip `Day`, domenski modeli, čisti napovedovalni motor, Drift baza s SQLCipher, tema, lokalizacija). Napovedovalni motor je čista, deterministična Dart koda brez Flutterja in brez ure — »danes« vedno dobi kot parameter. UI bere stanje prek Riverpod providerjev, ki ovijajo repozitorije.

**Tech Stack:** Flutter (zadnja stabilna, ≥ 3.35), Dart 3, flutter_riverpod, drift + drift_dev + build_runner, sqlcipher_flutter_libs, flutter_secure_storage, path_provider, go_router, intl, flutter_localizations, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-09-ritem-design.md`

**Kje se izvaja:** na MacBooku uporabnice (Xcode, Android Studio, simulator/emulator). Naloge 1–10 so večinoma `flutter test`; naloga 11 zahteva napravo/simulator.

**Zaporedje načrtov** (vsak da delujočo, preizkusljivo programsko opremo):
1. **Ta načrt** — jedro, baza, napovedi, čarovnik, Danes, beleženje.
2. Koledar (prikaz + urejanje obsegov menstruacije, beleženje preteklih dni) + osnovni Vpogledi + izjava ob prvem prikazu plodnega okna v koledarju.
3. Nastavitve (vse iz §8.1), opomniki (diskretni), zaklep PIN/biometrija + zakrivanje v predogledu opravil, splošne informacije.
4. Izvoz/uvoz (šifrirana datoteka, JSON/CSV, vmesnik `CycleImporter`), mesečni opomnik za izvoz, »Menjava telefona«, PDF poročilo, izbris vseh podatkov.
5. Plus (`in_app_purchase`, teme, lastne kategorije, poglobljeni grafi, gradnik, alternativne ikone) + priprava objave (politika zasebnosti SL/EN, oznake v trgovinah, zaprto testiranje Play).

## Global Constraints

- Brez dovoljenja `android.permission.INTERNET` v združenem (merged) release manifestu. Brez paketov: `google_fonts`, `firebase_*`, `sentry*`, `http`, `dio`, karkoli za analitiko/oglase/poročanje napak.
- Pisava **Manrope** (OFL), priložena v `assets/fonts/`, nikoli nalaganje z interneta.
- Android: `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, `android:dataExtractionRules="@xml/data_extraction_rules"`; obe XML datoteki izključita vse domene (`root`, `file`, `database`, `sharedpref`, `external`).
- iOS: datoteka baze z `isExcludedFromBackup = true`; Keychain dostopnost `first_unlock_this_device` (»ThisDeviceOnly«).
- Baza je šifrirana s SQLCipher; ključ (32 naključnih bajtov, hex) v `flutter_secure_storage`, ustvarjen ob prvem zagonu.
- Barve temnega načina točno: ozadje `#1E1B2E`, površina/obroba `#2E2A44`, besedilo `#EDE8F5`, sekundarno `#9C94B8`, utišano `#6F6890`, poudarek `#E58F7B`, na poudarku `#1E1B2E`, vijolična `#7C6FA8` / `#C9C0E6`, izbrana vrstica v čarovniku `#2A2236`.
- Svetli način (odločitev tega načrta, preverjen kontrast): ozadje `#F6F3FA`, površina `#EAE5F2`, obroba `#DCD5E8`, besedilo `#1E1B2E`, sekundarno `#5E5680`, utišano `#7A7398`, poudarek (polnilo) `#E58F7B` z besedilom `#1E1B2E`, poudarek kot besedilo `#A84A36`, čip `#EAE5F2` z besedilom `#4A3F78`.
- Besedila: kratka, topla, odrasla, brez »!«, brez medicinskih trditev. Nikoli »varen dan«, »ne moreš zanositi«, »ni normalno«. Vse, kar se nanaša na ovulacijo/plodne dni, vsebuje besedo »ocena«.
- Opozorilo dobesedno: »Ocena plodnih dni ni metoda preprečevanja nosečnosti.«
- Lokalizacija: `sl` (privzeto) in `en`; vsi nizi v ARB; števniki prek ICU `plural` z oblikami `one`, `two`, `few`, `other` za slovenščino.
- Vsi izračuni z datumi uporabljajo `Day` (koledarski dan brez ure in časovnega pasu), nikoli `DateTime` z uro.
- Kategorija `sex` ni nikoli vnaprej izbrana.

## Review Focus

1. **Odprta menstruacija, ki je nihče ne zaključi** — uporabnica pritisne »se je začela«, pozabi »se je končala«. Pričakovano: po 14 dneh se ne šteje več za tekočo (Danes ne kaže »38. dan menstruacije«), za prikaz se šteje kot končana na `start + periodLength − 1`. Test v nalogi 4.
2. **Polnoč in vrnitev v aplikacijo naslednji dan** — aplikacija ostane odprta čez noč ali v ozadju. Pričakovano: Danes pokaže nov dan cikla in nov datum brez ponovnega zagona. Test v nalogi 7 (`todayProvider` se osveži ob `resumed`).
3. **Slovenske dvojinske/množinske oblike** — »čez 1 dan / 2 dneva / 3 dni / 5 dni / 101 dan / 102 dneva«. Pričakovano: slovnično pravilno pri vseh številih. Test v nalogi 6.
4. **Prekrivajoči se ali nemogoči datumi menstruacije** — začetek v prihodnosti, konec pred začetkom, nov začetek znotraj obstoječe menstruacije, dvojni pritisk na »se je začela«. Pričakovano: zavrnjeno z razumljivim sporočilom, baza ostane konsistentna. Test v nalogi 5.
5. **Zabeležen pretok brez označene menstruacije** — uporabnica izbere »močan« na dan, ki ni del nobene menstruacije. Pričakovano: zapis se shrani, list ponudi »Označi kot začetek menstruacije?«, napovedi pa se ne spremenijo, dokler tega ne potrdi. Test v nalogi 10.

---

## Struktura datotek

```
lib/
  main.dart                         zagon: odpre bazo, ProviderScope, RitemApp
  app.dart                          MaterialApp.router, tema, lokalizacija
  router.dart                       go_router: /onboarding, shell s 4 zavihki
  core/
    day.dart                        Day (koledarski dan)
    clock.dart                      Clock (vir »danes«), todayProvider
    model/
      period.dart                   Period
      enums.dart                    LifeMode, Regularity, ThemePref
      log_category.dart             LogCategory, LogCategoryKind, katalog vrednosti
      user_settings.dart            UserSettings
    prediction/
      cycle_math.dart               cycleLengths, weightedCycleLength, validCycles
      cycle_status.dart             CycleStatus (sealed), Prediction, CyclePhase
      predictor.dart                computeStatus(...)
    db/
      database.dart                 Drift: tabele + AppDatabase
      db_key.dart                   ustvarjanje/branje ključa
      open_database.dart            odpiranje šifrirane baze, izključitev iz varnostne kopije
      period_repository.dart
      log_repository.dart
      settings_repository.dart
      providers.dart                databaseProvider, repozitoriji, stream providerji
    theme/
      colors.dart                   RitemColors (temna/svetla paleta)
      theme.dart                    buildTheme(Brightness)
  l10n/
    app_sl.arb, app_en.arb          (l10n.yaml generira AppLocalizations)
  features/
    onboarding/
      onboarding_controller.dart    OnboardingDraft + Notifier
      onboarding_screen.dart        PageView s 7 koraki
      steps/*.dart                  po en widget na korak
    today/
      today_screen.dart
      cycle_ring.dart
      status_text.dart              CycleStatus -> lokalizirano besedilo
    log/
      log_sheet.dart
      category_section.dart
    shell/
      home_shell.dart               spodnja navigacija
      placeholder_screen.dart       Koledar/Vpogledi/Nastavitve do načrtov 2–3
assets/fonts/Manrope-*.ttf, assets/fonts/OFL.txt
android/app/src/main/res/xml/backup_rules.xml, data_extraction_rules.xml
ios/Runner/AppDelegate.swift        kanal ritem/backup
tool/check_privacy.sh
test/ … (zrcali lib/)
integration_test/device_checks_test.dart
```

---

### Task 1: Ogrodje projekta, zasebnostna konfiguracija, pisava

**Files:**
- Create: projekt s `flutter create --org si.ritem --project-name ritem --platforms ios,android .` (v korenu repozitorija, kjer že obstaja `docs/`)
- Modify: `pubspec.yaml`, `analysis_options.yaml`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/debug/AndroidManifest.xml`, `android/app/src/profile/AndroidManifest.xml`
- Create: `android/app/src/main/res/xml/backup_rules.xml`, `android/app/src/main/res/xml/data_extraction_rules.xml`, `assets/fonts/` (Manrope Regular/Medium/SemiBold/Bold + `OFL.txt`), `tool/check_privacy.sh`, `.gitignore` dopolnitve

**Interfaces:**
- Produces: projekt `ritem`, ki se zgradi; skripta `tool/check_privacy.sh` (izhod 0 = v redu), ki jo kličejo vse kasnejše naloge pred commitom, ko dodajajo pakete.

- [ ] **Step 1: Ustvari projekt in dodaj odvisnosti**

`flutter create ...` kot zgoraj. Dodaj s `flutter pub add`: `flutter_riverpod drift sqlcipher_flutter_libs flutter_secure_storage path_provider path go_router intl flutter_localizations:{sdk: flutter}`; dev: `drift_dev build_runner integration_test:{sdk: flutter}`. Ne dodaj `sqlite3_flutter_libs` (spori se s `sqlcipher_flutter_libs`). V `pubspec.yaml` nastavi `flutter: generate: true`, registriraj družino `Manrope` s štirimi utežmi (400, 500, 600, 700). Pisave prenesi ročno iz uradnega repozitorija Manrope (OFL) in priloži `OFL.txt`. `analysis_options.yaml`: `include: package:flutter_lints/flutter.yaml` + `prefer_const_constructors`, `always_declare_return_types`.

- [ ] **Step 2: Napiši `tool/check_privacy.sh`**

Skripta (bash, `set -euo pipefail`):
1. V `pubspec.lock` poišče prepovedana imena paketov (`google_fonts|firebase_|sentry|^  http:|^  dio:|analytics|admob|crashlytics|amplitude|mixpanel`); če najde, izpiše vrstico in vrne 1.
2. Zgradi `flutter build apk --release` (ali sprejme `--skip-build`) in prebere `build/app/intermediates/merged_manifest/release/**/AndroidManifest.xml`; če vsebuje `android.permission.INTERNET`, vrne 1.
3. V `lib/` poišče `http://`/`https://` (dovoljeno samo v datoteki `lib/core/links.dart`, ki jo dodajo kasnejši načrti); najdba drugje → 1.

- [ ] **Step 3: Zaženi skripto in preveri, da pade**

Run: `bash tool/check_privacy.sh`
Expected: FAIL — `flutter create` v debug/profile manifest doda `INTERNET`; release merged manifest pa ga ne bi smel imeti. Če pade samo zaradi debug/profile, popravi skripto, da preverja samo release. Če release vsebuje `INTERNET`, ugotovi, kateri paket ga doda (`build/app/outputs/logs/manifest-merger-release-report.txt`).

- [ ] **Step 4: Konfiguriraj Android manifest in pravila varnostnih kopij**

V `main/AndroidManifest.xml` na `<application>`: `android:allowBackup="false"`, `android:fullBackupContent="@xml/backup_rules"`, `android:dataExtractionRules="@xml/data_extraction_rules"`, `android:label="Ritem"`. Če kak paket vseeno doda `INTERNET`, ga odstrani z `<uses-permission android:name="android.permission.INTERNET" tools:node="remove"/>` in v commit sporočilu zapiši, kateri paket in zakaj je to varno. `backup_rules.xml`: `<full-backup-content>` z `<exclude domain="root|file|database|sharedpref|external" path="."/>` (pet vrstic). `data_extraction_rules.xml`: `<data-extraction-rules>` z enakim naborom `exclude` v `<cloud-backup>` in v `<device-transfer>`. `minSdkVersion` 23 (zahteva flutter_secure_storage).

- [ ] **Step 5: Zaženi preverjanje**

Run: `bash tool/check_privacy.sh && flutter analyze && flutter test`
Expected: vse uspešno (privzeti test iz `flutter create` zamenjaj s praznim `test/smoke_test.dart`, ki preveri `1 + 1 == 2`; pravi testi pridejo v nadaljnjih nalogah).

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "chore: scaffold Flutter project with privacy-first config"
```

---

### Task 2: Vrednostni tip `Day`

**Files:**
- Create: `lib/core/day.dart`
- Test: `test/core/day_test.dart`

**Interfaces:**
- Produces: `class Day implements Comparable<Day>` z `const Day(int year, int month, int day)`, `factory Day.fromDateTime(DateTime local)`, `factory Day.parse(String iso)` (`yyyy-MM-dd`), `String toIso()`, `Day addDays(int n)`, `int differenceInDays(Day other)` (`this − other`), `bool isBefore/isAfter/isSameOrBefore/isSameOrAfter(Day)`, `DateTime toDateTime()` (lokalna polnoč, samo za prikaz), `==`/`hashCode`, `compareTo`. Interno računa prek `DateTime.utc`, da DST ne vpliva.

- [ ] **Step 1: Napiši test**

```dart
void main() {
  test('addDays crosses month and year boundaries', () {
    expect(const Day(2026, 12, 9).addDays(23), const Day(2027, 1, 1));
    expect(const Day(2026, 3, 1).addDays(-1), const Day(2026, 2, 28));
    expect(const Day(2028, 2, 28).addDays(1), const Day(2028, 2, 29));
  });
  test('difference is DST-safe', () {
    // EU DST change 2026-03-29 and 2026-10-25
    expect(const Day(2026, 3, 30).differenceInDays(const Day(2026, 3, 28)), 2);
    expect(const Day(2026, 10, 26).differenceInDays(const Day(2026, 10, 24)), 2);
  });
  test('iso round trip and ordering', () {
    expect(Day.parse('2026-12-09'), const Day(2026, 12, 9));
    expect(const Day(2026, 1, 5).toIso(), '2026-01-05');
    expect(const Day(2026, 1, 5).compareTo(const Day(2026, 1, 6)), lessThan(0));
  });
  test('fromDateTime ignores time of day', () {
    expect(Day.fromDateTime(DateTime(2026, 12, 9, 23, 59)), const Day(2026, 12, 9));
  });
}
```

- [ ] **Step 2: Run — FAIL** (`flutter test test/core/day_test.dart`, »Day not found«)
- [ ] **Step 3: Implementiraj `Day`** po vmesniku zgoraj.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `git commit -m "feat(core): add Day calendar date type"`

---

### Task 3: Domenski modeli in katalog kategorij beleženja

**Files:**
- Create: `lib/core/model/period.dart`, `lib/core/model/enums.dart`, `lib/core/model/log_category.dart`, `lib/core/model/user_settings.dart`
- Test: `test/core/model/log_category_test.dart`, `test/core/model/period_test.dart`

**Interfaces:**
- Consumes: `Day`.
- Produces:
  - `class Period { final int? id; final Day start; final Day? end; bool get isOpen; Period copyWith(...) }`
  - `enum LifeMode { tracking, conceiving, postpartum, perimenopause }`
  - `enum Regularity { mostly, no, unknown }`
  - `enum ThemePref { system, dark, light }`
  - `enum LogCategoryKind { single, multi, temperature, text }`
  - `enum LogCategory` s polji `kind` in `List<String> values` (ključi vrednosti, ne besedila):
    - `flow` single: `spotting, light, medium, heavy`
    - `pain` multi: `cramps, headache, back, breasts, joints`
    - `mood` multi: `calm, happy, sensitive, irritable, anxious, sad`
    - `energy` single: `low, medium, high`
    - `sleep` single: `poor, ok, good`
    - `skin` multi: `clear, oily, dry, acne`
    - `discharge` single: `none, sticky, creamy, watery, eggWhite`
    - `sex` multi: `protected, unprotected`
    - `temperature` temperature: `[]` (vrednost °C, 34.0–42.0, korak 0.05)
    - `meds` multi: `pill, painkiller, other`
    - `ovulationTest` single: `negative, positive`
    - `pregnancyTest` single: `negative, positive`
    - `hotFlashes` single: `mild, moderate, severe`
    - `nightSweats` single: `present`
    - `notes` text: `[]`
  - `Set<LogCategory> defaultCategoriesFor(LifeMode mode)`: vedno `{flow, pain, mood}`; `conceiving` doda `{ovulationTest, pregnancyTest}`; `perimenopause` doda `{hotFlashes, nightSweats, sleep}`; nikoli `sex`.
  - `class UserSettings { String? name; LifeMode mode; int cycleLength; int periodLength; Regularity regularity; Set<LogCategory> categories; bool showPredictions; Day? birthDate; bool onboardingDone; bool periodReminder; ThemePref theme; String? localeCode; bool fertileDisclaimerSeen; }` s privzetimi vrednostmi `mode: tracking, cycleLength: 28, periodLength: 5, regularity: unknown, categories: defaultCategoriesFor(tracking), showPredictions: true, onboardingDone: false, periodReminder: true, theme: dark, fertileDisclaimerSeen: false`; `copyWith`. Omejitve: `cycleLength` 15–90, `periodLength` 1–14 (konstruktor uveljavi z `assert`, UI s števcem).

- [ ] **Step 1: Napiši teste**

```dart
test('defaults never include sex', () {
  for (final m in LifeMode.values) {
    expect(defaultCategoriesFor(m), isNot(contains(LogCategory.sex)));
    expect(defaultCategoriesFor(m), containsAll([LogCategory.flow, LogCategory.pain, LogCategory.mood]));
  }
});
test('perimenopause suggests hot flashes and sleep', () {
  expect(defaultCategoriesFor(LifeMode.perimenopause), containsAll([LogCategory.hotFlashes, LogCategory.sleep]));
});
test('flow values in order', () {
  expect(LogCategory.flow.values, ['spotting', 'light', 'medium', 'heavy']);
  expect(LogCategory.flow.kind, LogCategoryKind.single);
});
test('Period.isOpen', () {
  expect(Period(start: const Day(2026, 12, 7)).isOpen, isTrue);
  expect(Period(start: const Day(2026, 12, 7), end: const Day(2026, 12, 11)).isOpen, isFalse);
});
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj modele** po vmesnikih zgoraj (ročni `copyWith`, brez freezed).
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `git commit -m "feat(core): domain models and log category catalog"`

---

### Task 4: Napovedovalni motor

**Files:**
- Create: `lib/core/prediction/cycle_math.dart`, `lib/core/prediction/cycle_status.dart`, `lib/core/prediction/predictor.dart`
- Test: `test/core/prediction/cycle_math_test.dart`, `test/core/prediction/predictor_test.dart`

**Interfaces:**
- Consumes: `Day`, `Period`, `UserSettings`, `LifeMode`, `Regularity`.
- Produces:
  - `List<int> cycleLengths(List<Day> sortedStarts)` — razlike med zaporednimi začetki.
  - `List<int> validCycles(List<int> lengths)` — samo 15..90 vključno.
  - `int weightedCycleLength(List<int> validLengths)` — zadnjih do 6, linearne uteži 1..n (najstarejši 1, najnovejši n), zaokroženo na najbližje celo (`.round()`).
  - `enum CyclePhase { menstruation, follicular, ovulationEstimate, luteal }`
  - `sealed class Prediction` → `DatePrediction(Day day, int daysUntil)` | `RangePrediction(Day from, Day to, {required bool rough})`
  - `sealed class CycleStatus`:
    - `NoData()`
    - `PostpartumWaiting({int? daysSinceLastStart})`
    - `PredictionsOff({required int cycleDay})`
    - `InPeriod({required int dayOfPeriod, required int cycleDay, required int expectedCycleLength, Prediction? next})`
    - `Upcoming({required int cycleDay, required int expectedCycleLength, required Prediction next, CyclePhase? phase, ({Day from, Day to})? fertileWindow, Day? ovulationEstimate})`
    - `Late({required int daysLate, required int cycleDay})`
    - Vsi razen `NoData` imajo tudi `int? daysSinceLastStart` (za perimenopavzo).
  - `CycleStatus computeStatus({required List<Period> periods, required UserSettings settings, required Day today})`
  - `const kOpenPeriodMaxDays = 14;`

**Pravila (odločitve tega načrta, kjer §11 molči):**
1. Upoštevajo se samo menstruacije z `start ≤ today`, urejene po začetku. Pri `postpartum` z `birthDate` samo tiste z `start > birthDate`.
2. Ni nobenega začetka → `NoData`. `postpartum` in < 2 začetka po porodu → `PostpartumWaiting`.
3. `cycleDay = today − lastStart + 1`.
4. **Tekoča menstruacija:** zadnja menstruacija pokriva `today`, če `end != null && today ≤ end`, ali če `end == null && today − start < kOpenPeriodMaxDays`. Tedaj `InPeriod(dayOfPeriod = cycleDay)`. Odprta menstruacija, starejša od 14 dni, se za prikaz obravnava kot končana na `start + periodLength − 1`.
5. `settings.showPredictions == false` → `PredictionsOff` (ali `InPeriod` z `next: null`, če teče menstruacija).
6. **Dolžina in rednost:**
   - `valid = validCycles(cycleLengths(starts))`, zadnjih do 6.
   - `valid.isEmpty` (en začetek): dolžina = `settings.cycleLength`; `Regularity.mostly` → datum; `no`/`unknown` → `RangePrediction(last+L−7, last+L+7, rough: true)`.
   - `valid.length == 1`: dolžina = ta cikel; rednost iz izbire (`mostly` → datum, sicer razpon `±7`, `rough: true`).
   - `valid.length ≥ 2`: dolžina = `weightedCycleLength`; nereden, če `max − min > 7` ali `regularity == no` → `RangePrediction(last+min, last+max, rough: false)`; sicer datum `last + dolžina`.
   - `perimenopause`: vedno razpon (pri ≥ 2 ciklih `min..max`, sicer `±7` rough).
7. **Ovulacija in faza** samo pri `DatePrediction`: `ovulation = next − 14`, `fertile = ovulation−5 .. ovulation`. Faza: `today` v `fertile` → `ovulationEstimate`; pred → `follicular`; po → `luteal`. Pri razponu sta `phase`, `fertileWindow`, `ovulationEstimate` `null` (ne izmišljujemo si ocene, ko je ni).
8. **Zamuda:** datum: `today > next` → `Late(daysLate: today − next)`. Razpon: `today > to` → `Late(daysLate: today − to)`.
9. `expectedCycleLength`: pri datumu dolžina; pri razponu `((from−last)+(to−last))/2` zaokroženo — samo za napredek kroga.
10. `daysUntil = next − today`.

- [ ] **Step 1: Napiši teste za `cycle_math`**

```dart
test('weighted average favours recent cycles', () {
  expect(weightedCycleLength([28, 29, 28, 28]), 28); // 282/10 = 28.2
  expect(weightedCycleLength([26, 26, 26, 34]), 29); // (26+52+78+136)/10 = 29.2
});
test('outliers excluded from validCycles', () {
  expect(validCycles([14, 28, 120, 28, 30]), [28, 28, 30]);
  expect(weightedCycleLength(validCycles([28, 120, 28, 30])), 29); // (28+56+90)/6 = 29
});
test('only last 6 cycles count', () {
  expect(weightedCycleLength([60, 60, 28, 28, 28, 28, 28, 28]), 28);
});
test('cycleLengths from starts', () {
  expect(cycleLengths([const Day(2026, 8, 1), const Day(2026, 8, 29), const Day(2026, 9, 27)]), [28, 29]);
});
```

- [ ] **Step 2: Napiši teste za `computeStatus`** (`today = Day(2026, 12, 9)`, `s = UserSettings()` s spremembami po potrebi; pomožna `starts(List<Day>)` ustvari zaprte menstruacije po 5 dni)

| # | Vhod | Pričakovano |
|---|---|---|
| a | brez menstruacij | `NoData` |
| b | en začetek 2026-11-28 (zaprt), L=28, `mostly` | `Upcoming(cycleDay 12, next DatePrediction(2026-12-26, daysUntil 17), phase ovulationEstimate, fertile 12-07..12-12, ovulation 12-12)` |
| c | en začetek 2026-12-03, konec 12-07, L=28, `mostly` | `Upcoming(cycleDay 7, DatePrediction(2026-12-31, 22), phase follicular)` |
| d | začetki 08-01, 08-29, 09-27, 10-25, 11-22 | `Upcoming(cycleDay 18, DatePrediction(2026-12-20, 11), phase luteal, expectedCycleLength 28)` |
| e | začetki 06-01, 07-06, 07-30, 09-08, 10-08, 11-10 (cikli 35, 24, 40, 30, 33) | `Upcoming(cycleDay 30, RangePrediction(2026-12-04, 2026-12-20, rough: false), phase null, fertileWindow null)` |
| f | en začetek 2026-11-20, L=30, `no` | `Upcoming(RangePrediction(2026-12-13, 2026-12-27, rough: true))` |
| g | en začetek 2026-11-20, L=30, `unknown` | enako kot f |
| h | en začetek 2026-11-01, L=28, `mostly` | `Late(daysLate 10, cycleDay 39)` |
| i | odprta menstruacija od 2026-12-07 (+ prejšnji začetek 11-09) | `InPeriod(dayOfPeriod 3, cycleDay 3)` |
| j | odprta menstruacija od 2026-11-20, brez konca, L=28, `mostly` | ni `InPeriod`; `Upcoming(cycleDay 20, DatePrediction(2026-12-18, 9))` |
| k | `postpartum`, birthDate 2026-09-01, en začetek 11-20 | `PostpartumWaiting` |
| l | `postpartum`, birthDate 2026-09-01, začetki 10-20, 11-20, `mostly` | `Upcoming(DatePrediction(2026-12-21, 12))` (en cikel 31 dni) |
| m | `perimenopause`, začetki kot d | `Upcoming(RangePrediction(2026-12-20, 2026-12-21, rough: false), daysSinceLastStart 17)` |
| n | `showPredictions: false`, en začetek 11-28 | `PredictionsOff(cycleDay 12)` |
| o | začetki kot d, `regularity: no` | `RangePrediction(2026-12-20, 2026-12-21)` |
| p | razpon kot e, `today = 2026-12-25` | `Late(daysLate 5)` |
| q | menstruacija z začetkom v prihodnosti (2026-12-15) + začetek 11-28 | prihodnja se ignorira; rezultat enak kot b |

Vsako vrstico zapiši kot svoj `test(...)` z `isA<...>()` in preverjanjem polj, npr.:

```dart
test('d: regular history gives date and luteal phase', () {
  final st = computeStatus(periods: starts(d), settings: const UserSettings(), today: today);
  expect(st, isA<Upcoming>());
  final u = st as Upcoming;
  expect(u.cycleDay, 18);
  expect(u.next, DatePrediction(const Day(2026, 12, 20), 11));
  expect(u.phase, CyclePhase.luteal);
});
```

(`Prediction` in `CycleStatus` podtipi imajo `==` po vrednosti.)

- [ ] **Step 3: Run — FAIL** (`flutter test test/core/prediction`)
- [ ] **Step 4: Implementiraj** `cycle_math.dart`, `cycle_status.dart`, `predictor.dart` po pravilih 1–10. Brez `DateTime.now()` kjerkoli v `lib/core/prediction/`.
- [ ] **Step 5: Run — PASS** (vseh 17 + cycle_math)
- [ ] **Step 6: Commit** — `git commit -m "feat(core): deterministic cycle prediction engine"`

---

### Task 5: Šifrirana baza in repozitoriji

**Files:**
- Create: `lib/core/db/database.dart`, `db_key.dart`, `open_database.dart`, `period_repository.dart`, `log_repository.dart`, `settings_repository.dart`, `providers.dart`
- Modify: `ios/Runner/AppDelegate.swift`
- Test: `test/core/db/period_repository_test.dart`, `log_repository_test.dart`, `settings_repository_test.dart`

**Interfaces:**
- Consumes: `Day`, `Period`, `LogCategory`, `UserSettings`.
- Produces:
  - Tabele (Drift, `schemaVersion: 1`):
    - `Periods`: `id INTEGER PK autoincrement`, `start TEXT NOT NULL UNIQUE` (ISO), `end TEXT NULL`.
    - `LogEntries`: `day TEXT`, `category TEXT` (ime enuma), `value TEXT`; PK `(day, category, value)`. Temperatura: `value` kot `"36.55"`; opombe: ena vrstica z besedilom.
    - `Prefs`: `key TEXT PK`, `value TEXT`.
  - `AppDatabase(QueryExecutor e)`; za teste `AppDatabase(NativeDatabase.memory())`.
  - `Future<AppDatabase> openEncryptedDatabase()` — ključ iz `DbKeyStore`, datoteka `ritem.db` v `getApplicationSupportDirectory()`, `PRAGMA key = "x'<hex>'"` v `setup`, nato preveri `PRAGMA cipher_version` (prazno → `StateError`). Na iOS po odprtju pokliče `MethodChannel('ritem/backup').invokeMethod('exclude', path)`. Nastavitev SQLCipher izvedi po trenutni dokumentaciji drift »Encryption« za `sqlcipher_flutter_libs`.
  - `class DbKeyStore { Future<String> readOrCreate(); }` — `flutter_secure_storage` z `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device)`, ključ `db_key`, 32 bajtov iz `Random.secure()` kot hex.
  - `class PeriodRepository`:
    - `Stream<List<Period>> watchAll()` (urejeno po začetku)
    - `Future<Period> startPeriod(Day day, {required Day today})`
    - `Future<void> endPeriod(int id, Day day)`
    - `Future<void> upsert(Period p, {required Day today})` (za čarovnik in kasneje koledar)
    - `Future<void> delete(int id)`
    - Napake: `sealed class PeriodError implements Exception` → `FutureDate`, `EndBeforeStart`, `Overlaps(Period existing)`.
  - `class LogRepository`:
    - `Stream<Map<LogCategory, List<String>>> watchDay(Day day)`
    - `Stream<Set<Day>> watchDaysWithEntries()`
    - `Future<void> toggle(Day day, LogCategory c, String value)` — `single`: nastavi vrednost (zamenja prejšnjo) ali jo odstrani, če je že izbrana; `multi`: dodaj/odstrani.
    - `Future<void> setTemperature(Day day, double? celsius)` (34.0–42.0, sicer `ArgumentError`; `null` izbriše)
    - `Future<void> setNote(Day day, String? text)` (prazno → izbriše)
  - `class SettingsRepository { Stream<UserSettings> watch(); Future<UserSettings> load(); Future<void> save(UserSettings s); }` — shranjeno v `Prefs` kot ključ/vrednost; neznani ključi se ignorirajo, manjkajoči dobijo privzete vrednosti.
  - `providers.dart`: `databaseProvider` (override v `main` z odprto bazo), `periodRepositoryProvider`, `logRepositoryProvider`, `settingsRepositoryProvider`, `periodsProvider` (StreamProvider), `settingsProvider` (StreamProvider).
  - iOS `AppDelegate.swift`: `FlutterMethodChannel(name: "ritem/backup")`, metoda `exclude(path)` nastavi `URLResourceValues.isExcludedFromBackup = true` na datoteko in na `-wal`/`-shm`, če obstajata.

- [ ] **Step 1: Napiši teste repozitorijev** (z `AppDatabase(NativeDatabase.memory())`; `today = Day(2026, 12, 9)`)

```dart
test('startPeriod rejects future date', () async {
  expect(() => repo.startPeriod(const Day(2026, 12, 10), today: today), throwsA(isA<FutureDate>()));
});
test('startPeriod inside existing period is rejected', () async {
  final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
  await repo.endPeriod(p.id!, const Day(2026, 12, 9));
  expect(() => repo.startPeriod(const Day(2026, 12, 7), today: today), throwsA(isA<Overlaps>()));
});
test('double start on same day is rejected, data unchanged', () async {
  await repo.startPeriod(today, today: today);
  await expectLater(repo.startPeriod(today, today: today), throwsA(isA<Overlaps>()));
  expect((await repo.watchAll().first).length, 1);
});
test('end before start rejected', () async {
  final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
  expect(() => repo.endPeriod(p.id!, const Day(2026, 12, 4)), throwsA(isA<EndBeforeStart>()));
});
test('open period blocks a new start within 14 days only', () async {
  await repo.startPeriod(const Day(2026, 11, 1), today: today);
  await repo.startPeriod(const Day(2026, 11, 29), today: today); // ok: old open one is stale
  expect((await repo.watchAll().first).length, 2);
});
```

Pri zadnjem testu: ob novem začetku repozitorij prejšnjo odprto menstruacijo, starejšo od `kOpenPeriodMaxDays`, zapre na `start + periodLength − 1` (periodLength prebere iz `SettingsRepository`; konstruktor `PeriodRepository(db, settingsRepo)`).

```dart
test('single-kind toggle replaces value', () async {
  await logs.toggle(today, LogCategory.flow, 'light');
  await logs.toggle(today, LogCategory.flow, 'heavy');
  expect((await logs.watchDay(today).first)[LogCategory.flow], ['heavy']);
  await logs.toggle(today, LogCategory.flow, 'heavy');
  expect((await logs.watchDay(today).first)[LogCategory.flow], isNull);
});
test('multi-kind toggle adds and removes', () async {
  await logs.toggle(today, LogCategory.pain, 'cramps');
  await logs.toggle(today, LogCategory.pain, 'back');
  expect((await logs.watchDay(today).first)[LogCategory.pain], unorderedEquals(['cramps', 'back']));
});
test('temperature bounds', () async {
  expect(() => logs.setTemperature(today, 33.9), throwsArgumentError);
  await logs.setTemperature(today, 36.55);
  expect((await logs.watchDay(today).first)[LogCategory.temperature], ['36.55']);
});
test('settings round trip keeps all fields', () async {
  final s = const UserSettings().copyWith(name: 'Ana', mode: LifeMode.perimenopause, cycleLength: 31,
      categories: {LogCategory.flow, LogCategory.hotFlashes}, birthDate: const Day(2026, 1, 2));
  await settings.save(s);
  expect(await settings.load(), s);
});
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj tabele, zaženi** `dart run build_runner build --delete-conflicting-outputs`, nato repozitorije, `DbKeyStore`, `openEncryptedDatabase`, kanal v `AppDelegate.swift`.
- [ ] **Step 4: Run — PASS** (`flutter test test/core/db`) in `bash tool/check_privacy.sh`
- [ ] **Step 5: Commit** — `git commit -m "feat(core): encrypted Drift database and repositories"`

---

### Task 6: Tema in lokalizacija

**Files:**
- Create: `lib/core/theme/colors.dart`, `lib/core/theme/theme.dart`, `l10n.yaml`, `lib/l10n/app_sl.arb`, `lib/l10n/app_en.arb`
- Test: `test/core/theme/contrast_test.dart`, `test/l10n/plural_test.dart`

**Interfaces:**
- Produces:
  - `class RitemColors extends ThemeExtension<RitemColors>` s polji `background, surface, border, text, textSecondary, textMuted, accent, onAccent, accentText, chip, onChip, selectedRow, violet`; `static const dark`, `static const light` (vrednosti iz Global Constraints; `selectedRow` svetlo `#F1E6EA`).
  - `ThemeData buildTheme(Brightness b)` — Material 3, `fontFamily: 'Manrope'`, kartice radij 18, gumbi radij 14, brez senc (`elevation: 0`), `NavigationBarTheme` s poudarkom za izbrani zavihek, `extensions: [RitemColors.dark|light]`.
  - `double contrastRatio(Color a, Color b)` (WCAG formula) v `colors.dart`.
  - `l10n.yaml`: `arb-dir: lib/l10n`, `template-arb-file: app_sl.arb`, `output-class: AppLocalizations`.
  - ARB ključi, ki jih uporabljajo naloge 7–10 (slovenska besedila dobesedno iz specifikacije, kjer jih ta določa):
    - `tabToday` »Danes«, `tabCalendar` »Koledar«, `tabInsights` »Vpogledi«, `tabSettings` »Nastavitve«
    - `greetingMorning` »Dobro jutro«, `greetingDay` »Dober dan«, `greetingEvening` »Dober večer« (vsak z neobveznim `{name}` prek dveh ključev ali `select`)
    - `cycleDayLabel` »dan«
    - `periodInDays(count)` »Menstruacija čez {count} …« — ICU plural: one »dan«, two »dneva«, few »dni«, other »dni«
    - `periodExpectedBetween(from, to)` »Menstruacija pričakovana med {from} in {to}«, `roughEstimate` »groba ocena«
    - `periodDay(n)` »{n}. dan menstruacije«
    - `periodLate(count)` »Menstruacija zamuja {count} …« — one »dan«, two »dneva«, few »dni«, other »dni«
    - `daysSinceLastPeriod(count)` »{count} … od zadnje menstruacije« — one »dan«, two »dneva«, few »dni«, other »dni«
    - `noDataHint` »Zabeleži, ko se menstruacija začne«, `postpartumHint` »Beleži, ko se menstruacija vrne«
    - `phaseMenstruation` »Menstruacija«, `phaseFollicular` »Folikularna faza«, `phaseOvulation` »Ocena ovulacije«, `phaseLuteal` »Lutealna faza«
    - `fertileDisclaimer` »Ocena plodnih dni ni metoda preprečevanja nosečnosti.«
    - `logDay` »Zabeleži dan«, `periodStarted` »Menstruacija se je začela«, `periodEnded` »Menstruacija se je končala«
    - `markAsPeriodStart` »Označi kot začetek menstruacije?«
    - imena kategorij `cat_<ime>` in vrednosti `val_<kategorija>_<vrednost>` za vse iz naloge 3
    - napake `errFutureDate`, `errEndBeforeStart`, `errOverlaps`
    - čarovnik: besedila iz §10 dobesedno (`obWelcomeTitle` »Tvoj cikel, tvoja pravila.«, `obWelcomeBody` »Vse ostane na tem telefonu. Brez računa, brez oglasov.«, `obStart` »Začni«, `obNext` »Naprej«, `obSkip` »Preskoči«, `obDone` »Pripravljeno«, `obEstimateEnough` »Ocena je dovolj, učim se sproti.«, `obDontRemember` »Ne spomnim se«, `obDataOnDevice` »Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.«, `obPostpartumReturned` »Se je menstruacija že vrnila?«, `modeTracking` »Spremljam svoj cikel«, `modeConceiving` »Poskušam zanositi«, `modePostpartum` »Po porodu ali dojim«, `modePerimenopause` »Perimenopavza«, `regMostly` »Večinoma«, `regNo` »Ne«, `regUnknown` »Ne vem«, …) — ostala besedila po §13.
  - Angleški ARB z enakimi ključi (EN plural: one/other).

- [ ] **Step 1: Napiši teste**

```dart
test('text pairs meet WCAG AA in both themes', () {
  for (final c in [RitemColors.dark, RitemColors.light]) {
    expect(contrastRatio(c.text, c.background), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.textSecondary, c.background), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.textSecondary, c.surface), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.accentText, c.background), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.onChip, c.chip), greaterThanOrEqualTo(4.5));
    expect(contrastRatio(c.textMuted, c.background), greaterThanOrEqualTo(3.0)); // large text / decoration only
  }
});
```

```dart
testWidgets('Slovenian plural forms', (t) async {
  final l = await AppLocalizations.delegate.load(const Locale('sl'));
  expect(l.periodInDays(1), 'Menstruacija čez 1 dan');
  expect(l.periodInDays(2), 'Menstruacija čez 2 dneva');
  expect(l.periodInDays(3), 'Menstruacija čez 3 dni');
  expect(l.periodInDays(4), 'Menstruacija čez 4 dni');
  expect(l.periodInDays(5), 'Menstruacija čez 5 dni');
  expect(l.periodInDays(101), 'Menstruacija čez 101 dan');
  expect(l.periodInDays(102), 'Menstruacija čez 102 dneva');
  expect(l.periodLate(2), 'Menstruacija zamuja 2 dneva');
});
test('no exclamation marks and no forbidden phrases in ARB', () {
  for (final f in ['lib/l10n/app_sl.arb', 'lib/l10n/app_en.arb']) {
    final s = File(f).readAsStringSync();
    expect(s.contains('!'), isFalse, reason: f);
    for (final bad in ['varen dan', 'varni dnevi', 'ne moreš zanositi', 'safe day', "can't get pregnant"]) {
      expect(s.toLowerCase().contains(bad), isFalse, reason: '$f: $bad');
    }
  }
});
```

(Opomba: »!« se v ARB ne sme pojaviti niti v ICU skladnji; ICU je ne potrebuje.)

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** barve, temo, ARB datoteke; `flutter gen-l10n`.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `git commit -m "feat(core): Mirna noc theme and sl/en localization"`

---

### Task 7: Zagon aplikacije, usmerjanje, lupina z zavihki, »danes«

**Files:**
- Create: `lib/main.dart`, `lib/app.dart`, `lib/router.dart`, `lib/core/clock.dart`, `lib/features/shell/home_shell.dart`, `lib/features/shell/placeholder_screen.dart`
- Test: `test/app/routing_test.dart`, `test/core/clock_test.dart`

**Interfaces:**
- Consumes: `openEncryptedDatabase`, `databaseProvider`, `settingsProvider`, `buildTheme`, `AppLocalizations`.
- Produces:
  - `abstract class Clock { DateTime now(); }`, `clockProvider` (privzeto sistemska ura; testi jo prepišejo).
  - `todayProvider` (`NotifierProvider<TodayNotifier, Day>`) — vrednost `Day.fromDateTime(clock.now())`; posluša `AppLifecycleListener(onResume: refresh)` in nastavi `Timer` do naslednje polnoči, ki pokliče `refresh`.
  - `RitemApp` (ConsumerWidget) — `MaterialApp.router`, `themeMode` iz `settings.theme`, `locale` iz `settings.localeCode` (null = sistem), `supportedLocales: [sl, en]`, ob zagonu `initializeDateFormatting('sl')` in `'en'`.
  - Poti: `/onboarding`; `StatefulShellRoute.indexedStack` z `/today`, `/calendar`, `/insights`, `/settings`. `redirect`: dokler `settings.onboardingDone == false` → `/onboarding`; po končanem → `/today`. Koledar/Vpogledi/Nastavitve so `PlaceholderScreen` do načrtov 2–3.
  - `main()`: `WidgetsFlutterBinding.ensureInitialized()`, `final db = await openEncryptedDatabase()`, `runApp(ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: RitemApp()))`.

- [ ] **Step 1: Napiši teste**

```dart
testWidgets('fresh install goes to onboarding', (t) async {
  await t.pumpWidget(testApp(settings: const UserSettings()));
  await t.pumpAndSettle();
  expect(find.text('Tvoj cikel, tvoja pravila.'), findsOneWidget);
});
testWidgets('completed onboarding shows Today with 4 tabs', (t) async {
  await t.pumpWidget(testApp(settings: const UserSettings().copyWith(onboardingDone: true)));
  await t.pumpAndSettle();
  for (final l in ['Danes', 'Koledar', 'Vpogledi', 'Nastavitve']) { expect(find.text(l), findsWidgets); }
});
test('today refreshes on resume after midnight', () {
  final clock = FakeClock(DateTime(2026, 12, 9, 23, 58));
  final c = ProviderContainer(overrides: [clockProvider.overrideWithValue(clock)]);
  expect(c.read(todayProvider), const Day(2026, 12, 9));
  clock.time = DateTime(2026, 12, 10, 7, 0);
  c.read(todayProvider.notifier).refresh();
  expect(c.read(todayProvider), const Day(2026, 12, 10));
});
```

`testApp(...)` (v `test/helpers.dart`) zgradi `RitemApp` z bazo v pomnilniku, vnaprej shranjenimi nastavitvami in `FakeClock(DateTime(2026, 12, 9, 20))`; uporabljajo ga tudi naloge 8–10.

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** po vmesnikih.
- [ ] **Step 4: Run — PASS**; ročno `flutter run` na simulatorju odpre čarovnik (prazen zaslon prvega koraka je dovolj do naloge 8).
- [ ] **Step 5: Commit** — `git commit -m "feat: app bootstrap, routing and tab shell"`

---

### Task 8: Čarovnik ob prvem odprtju (7 korakov)

**Files:**
- Create: `lib/features/onboarding/onboarding_controller.dart`, `onboarding_screen.dart`, `steps/welcome_step.dart`, `name_step.dart`, `mode_step.dart`, `last_period_step.dart`, `cycle_step.dart`, `categories_step.dart`, `reminders_step.dart`, `widgets/progress_segments.dart`, `widgets/option_row.dart`, `widgets/stepper_row.dart`
- Test: `test/features/onboarding/onboarding_flow_test.dart`, `onboarding_controller_test.dart`

**Interfaces:**
- Consumes: `SettingsRepository.save`, `PeriodRepository.upsert`, `defaultCategoriesFor`, `todayProvider`.
- Produces:
  - `class OnboardingDraft { String? name; LifeMode mode; Day? lastStart; Day? lastEnd; bool dontRemember; bool periodReturned; Day? birthDate; int cycleLength; int periodLength; Regularity regularity; Set<LogCategory> categories; bool periodReminder; }`
  - `OnboardingController` (Notifier) z metodami za vsak korak in `Future<void> finish()`: shrani `UserSettings(... onboardingDone: true)` in, če je `lastStart != null`, `PeriodRepository.upsert(Period(start: lastStart, end: lastEnd))`. Ob spremembi načina na `perimenopause`/`conceiving` se `categories` ponastavijo na `defaultCategoriesFor(mode)`, razen če jih je uporabnica v koraku 6 že ročno spremenila.
  - Stikala za PIN/biometrijo v koraku 7 v tem načrtu ni; doda ga načrt 3 skupaj z zaklepom. Opomnik pred menstruacijo se shrani v `periodReminder`; obvestila načrtuje načrt 3.

**Vedenje (iz §9, §10):**
- 7 segmentov napredka na vrhu; aktivni `accent`, neaktivni `surface`.
- Korak 1: ikona lune (outline, `accent`), naslov, telo, besedilo `obDataOnDevice`, gumb »Začni«; brez »Preskoči«.
- Koraki 2–7: spodaj »Naprej«, pod njim »Preskoči« (preskok obdrži privzete vrednosti).
- Korak 4: koledar za izbiro začetka (ne v prihodnosti) in neobvezno konca (≥ začetek); možnost »Ne spomnim se« (počisti izbiro). Pri `postpartum`: najprej vprašanje »Se je menstruacija že vrnila?« (Da/Ne); pri »Ne« se namesto koledarja menstruacije pokaže izbira datuma poroda (»Rodila sem«, neobvezno) in korak 5 se preskoči.
- Korak 5: števca `periodLength` (1–14, privzeto 5) in `cycleLength` (15–90, privzeto 28), izbira rednosti, besedilo `obEstimateEnough`.
- Korak 6: čipi vseh kategorij razen `notes` (opombe so vedno na voljo), predizbrane po `defaultCategoriesFor(mode)`.
- Korak 7: stikalo za opomnik pred menstruacijo z opisom, da je besedilo diskretno; gumb »Pripravljeno« pokliče `finish()` in preusmeri na `/today`.

- [ ] **Step 1: Napiši teste**

```dart
testWidgets('happy path saves settings and last period', (t) async {
  final h = await pumpOnboarding(t); // testApp z novimi nastavitvami
  await t.tap(find.text('Začni')); await t.pumpAndSettle();
  await t.enterText(find.byType(TextField), 'Ana'); await t.tap(find.text('Naprej')); await t.pumpAndSettle();
  await t.tap(find.text('Spremljam svoj cikel')); await t.tap(find.text('Naprej')); await t.pumpAndSettle();
  await h.pickDay(t, const Day(2026, 11, 28)); await t.tap(find.text('Naprej')); await t.pumpAndSettle();
  await t.tap(find.text('Večinoma')); await t.tap(find.text('Naprej')); await t.pumpAndSettle();
  await t.tap(find.text('Naprej')); await t.pumpAndSettle();
  await t.tap(find.text('Pripravljeno')); await t.pumpAndSettle();
  final s = await h.settings.load();
  expect(s.onboardingDone, isTrue);
  expect(s.name, 'Ana');
  expect(s.regularity, Regularity.mostly);
  expect((await h.periods.watchAll().first).single.start, const Day(2026, 11, 28));
  expect(find.text('Dober večer, Ana'), findsOneWidget);
});
testWidgets('skipping every step keeps defaults and no period', (t) async {
  final h = await pumpOnboarding(t);
  await t.tap(find.text('Začni')); await t.pumpAndSettle();
  for (var i = 0; i < 5; i++) { await t.tap(find.text('Preskoči')); await t.pumpAndSettle(); }
  await t.tap(find.text('Pripravljeno')); await t.pumpAndSettle();
  final s = await h.settings.load();
  expect(s.cycleLength, 28); expect(s.periodLength, 5);
  expect(s.categories, {LogCategory.flow, LogCategory.pain, LogCategory.mood});
  expect(await h.periods.watchAll().first, isEmpty);
  expect(find.text('Zabeleži, ko se menstruacija začne'), findsOneWidget);
});
testWidgets('perimenopause preselects hot flashes and sleep', (t) async { /* korak 3 izbere Perimenopavza, v koraku 6 sta čipa izbrana */ });
testWidgets('postpartum without return skips cycle step and stores birth date', (t) async { /* … */ });
testWidgets('welcome step has no skip', (t) async {
  await pumpOnboarding(t);
  expect(find.text('Preskoči'), findsNothing);
});
testWidgets('sex chip is never preselected', (t) async { /* v koraku 6 čip spolnosti ni izbran pri vseh 4 načinih */ });
```

`pickDay` izbere dan v koledarskem gradniku koraka 4 (gradnik izpostavi `Key('day-yyyy-MM-dd')` na vsaki celici).

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** korake in kontroler.
- [ ] **Step 4: Run — PASS**; ročni pregled na simulatorju v temnem in svetlem načinu proti §9 (barve, segmenti, izbrana vrstica `#2A2236`).
- [ ] **Step 5: Commit** — `git commit -m "feat(onboarding): seven-step first-run wizard"`

---

### Task 9: Zaslon Danes

**Files:**
- Create: `lib/features/today/today_screen.dart`, `cycle_ring.dart`, `status_text.dart`, `today_providers.dart`
- Test: `test/features/today/today_screen_test.dart`, `status_text_test.dart`

**Interfaces:**
- Consumes: `computeStatus`, `periodsProvider`, `settingsProvider`, `todayProvider`, `LogRepository.watchDay`, `PeriodRepository.startPeriod/endPeriod`, `AppLocalizations`.
- Produces:
  - `cycleStatusProvider` (`Provider<AsyncValue<CycleStatus>>`) — kombinira periode, nastavitve, danes.
  - `({String headline, String? accentPart, String? chip})  describeStatus(CycleStatus s, AppLocalizations l, String localeCode)` — čista funkcija; `accentPart` je del naslova v barvi `accentText` (npr. »17 dni«). Datumi razpona v obliki `d. MMMM` (`DateFormat('d. MMMM', 'sl')` → »20. december«).
  - `CycleRing({required int? cycleDay, required double progress})` — ~140 px, sled `surface`, lok `accent`, debelina 10, zaobljen konec, animacija napredka 400 ms `easeOutCubic`; pri `cycleDay == null` (NoData/PostpartumWaiting) prikaže samo sled in ikono lune. `Semantics(label: 'dan cikla 12')`.

**Postavitev (§9):** datum (`EEEE, d. MMMM`, 12 px, `textSecondary`), pozdrav (20 px; jutro 5:00–9:59, dan 10:00–17:59, večer sicer; z imenom, če obstaja), krog, naslov stanja, čip faze (»ocena« je v besedilu `phaseOvulation`), gumb »Zabeleži dan« (poln `accent`), sekundarni gumb »Menstruacija se je začela« / »… končala« (obrobljen), kratek povzetek današnjih zapisov (do 4 lokalizirane vrednosti, ločene s » · «).

**Preslikava stanj:**
- `NoData` → `noDataHint`, krog brez dneva, gumb »se je začela«.
- `PostpartumWaiting` → `postpartumHint`.
- `PredictionsOff` → samo dan cikla, brez naslova napovedi.
- `InPeriod` → `periodDay(n)`, čip `phaseMenstruation`, gumb »se je končala«.
- `Upcoming` + `DatePrediction` → `periodInDays`; + `RangePrediction` → `periodExpectedBetween` (+ » · groba ocena«, če `rough`).
- `Late` → `periodLate` (barva `text`, ne opozorilna).
- `daysSinceLastStart != null` in `mode == perimenopause` → dodatna vrstica `daysSinceLastPeriod`.
- Faza `ovulationEstimate` prvič prikazana in `!fertileDisclaimerSeen` → enkraten `showModalBottomSheet` z `fertileDisclaimer` in gumbom »Razumem«; shrani `fertileDisclaimerSeen: true`. Pri `mode == conceiving` je pod čipom faze vedno majhna vrstica `fertileDisclaimer`, ko je faza `ovulationEstimate`.
- Napaka iz `startPeriod`/`endPeriod` → `SnackBar` z `errFutureDate`/`errEndBeforeStart`/`errOverlaps`.

- [ ] **Step 1: Napiši teste**

```dart
test('describeStatus covers every status type', () {
  final l = lookupAppLocalizations(const Locale('sl'));
  expect(describeStatus(const NoData(), l, 'sl').headline, 'Zabeleži, ko se menstruacija začne');
  expect(describeStatus(Upcoming(cycleDay: 12, expectedCycleLength: 28,
      next: DatePrediction(const Day(2026, 12, 26), 17), phase: CyclePhase.follicular), l, 'sl'),
      (headline: 'Menstruacija čez 17 dni', accentPart: '17 dni', chip: 'Folikularna faza'));
  expect(describeStatus(Upcoming(cycleDay: 30, expectedCycleLength: 32,
      next: RangePrediction(const Day(2026, 12, 4), const Day(2026, 12, 20), rough: false)), l, 'sl').headline,
      'Menstruacija pričakovana med 4. 12. in 20. 12.');
  expect(describeStatus(const InPeriod(dayOfPeriod: 3, cycleDay: 3, expectedCycleLength: 28), l, 'sl').headline,
      '3. dan menstruacije');
  expect(describeStatus(const Late(daysLate: 2, cycleDay: 31), l, 'sl').headline, 'Menstruacija zamuja 2 dneva');
});
```

Odločitev: »med X in Y« bi z imeni mesecev zahteval orodnik (»med 4. decembrom …«), ki ga `DateFormat` ne zna, zato razpon uporablja številčne datume `d. M.` (»med 4. 12. in 20. 12.«). Za `en` uporabi `MMM d`.

```dart
testWidgets('Today shows mock-up state for one known start', (t) async {
  await t.pumpWidget(testApp(settings: done.copyWith(name: 'Ana', regularity: Regularity.mostly),
      periods: [Period(start: const Day(2026, 11, 28), end: const Day(2026, 12, 2))]));
  await t.pumpAndSettle();
  expect(find.text('sreda, 9. december'), findsOneWidget);
  expect(find.text('Dober večer, Ana'), findsOneWidget);
  expect(find.text('12'), findsOneWidget);
  expect(find.textContaining('Menstruacija čez 17 dni'), findsOneWidget);
  expect(find.text('Zabeleži dan'), findsOneWidget);
});
testWidgets('first ovulation-estimate display shows disclaimer once', (t) async { /* dvakrat pumpWidget; list se pokaže le prvič */ });
testWidgets('start/end period buttons toggle and persist', (t) async {
  /* NoData -> tap »Menstruacija se je začela« -> »1. dan menstruacije«, gumb »… končala« -> tap -> ni več InPeriod */
});
testWidgets('Today updates after midnight resume', (t) async {
  /* FakeClock 23:58 -> dan 12; nastavi 00:05 naslednji dan, pokliči refresh -> dan 13 */
});
testWidgets('large text scale does not overflow', (t) async {
  /* MediaQuery textScaler 2.0, brez izjem RenderFlex overflow */
});
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** zaslon, krog, `describeStatus`.
- [ ] **Step 4: Run — PASS**; ročna primerjava s postavitvijo v §9 na simulatorju (temni način).
- [ ] **Step 5: Commit** — `git commit -m "feat(today): Today screen with cycle ring and status"`

---

### Task 10: Spodnji list za beleženje dneva

**Files:**
- Create: `lib/features/log/log_sheet.dart`, `category_section.dart`, `temperature_field.dart`
- Modify: `lib/features/today/today_screen.dart` (gumb »Zabeleži dan« odpre list za `todayProvider`)
- Test: `test/features/log/log_sheet_test.dart`

**Interfaces:**
- Consumes: `LogRepository`, `PeriodRepository.startPeriod`, `settingsProvider`, `periodsProvider`, `AppLocalizations`.
- Produces: `Future<void> showLogSheet(BuildContext context, Day day)` — uporabi ga tudi načrt 2 (koledar) za pretekle dni.

**Vedenje:**
- Naslov: datum dneva (`EEEE, d. MMMM`). Prikazane so samo kategorije iz `settings.categories`, v vrstnem redu enuma, plus vedno `notes` na dnu.
- `single`/`multi`: `ChoiceChip`/`FilterChip`; dotik takoj shrani (`toggle`) — brez gumba »Shrani«. Izbrani čip: polno `accent` z `onAccent` + kljukica (barva ni edini nosilec pomena).
- `temperature`: polje s številsko tipkovnico, sprejme vejico ali piko, shrani ob `onSubmitted`/izgubi fokusa; izven 34,0–42,0 prikaže napako pod poljem in ne shrani.
- `notes`: večvrstično polje, shrani z zamikom 500 ms (debounce) in ob zaprtju lista.
- **Pretok brez menstruacije:** če je izbran `flow` z vrednostjo `light|medium|heavy` in dan ni znotraj nobene menstruacije (upoštevaj pravilo 14 dni za odprte), se pod pretokom prikaže vrstica `markAsPeriodStart` z gumbom; dotik pokliče `startPeriod(day)`. Brez dotika se menstruacije ne spremenijo. Pri `spotting` vrstice ni.
- List je `DraggableScrollableSheet` (začetno 0,6, največ 0,95), zaobljeni zgornji robovi 20.

- [ ] **Step 1: Napiši teste**

```dart
testWidgets('only selected categories are shown', (t) async {
  await openSheet(t, categories: {LogCategory.flow, LogCategory.mood});
  expect(find.text('Pretok'), findsOneWidget);
  expect(find.text('Razpoloženje'), findsOneWidget);
  expect(find.text('Bolečine'), findsNothing);
  expect(find.text('Opombe'), findsOneWidget);
});
testWidgets('one tap saves a value', (t) async {
  final h = await openSheet(t, categories: {LogCategory.flow});
  await t.tap(find.text('Srednji')); await t.pumpAndSettle();
  expect((await h.logs.watchDay(h.today).first)[LogCategory.flow], ['medium']);
});
testWidgets('heavy flow outside a period offers start, does not auto-create', (t) async {
  final h = await openSheet(t, categories: {LogCategory.flow}, periods: []);
  await t.tap(find.text('Močan')); await t.pumpAndSettle();
  expect(find.text('Označi kot začetek menstruacije?'), findsOneWidget);
  expect(await h.periods.watchAll().first, isEmpty);
  await t.tap(find.byKey(const Key('mark-period-start'))); await t.pumpAndSettle();
  expect((await h.periods.watchAll().first).single.start, h.today);
});
testWidgets('spotting does not offer period start', (t) async { /* … findsNothing */ });
testWidgets('temperature accepts comma and rejects out of range', (t) async {
  /* '36,55' -> ['36.55']; '45' -> napaka, nič shranjeno */
});
testWidgets('summary on Today reflects logged values', (t) async {
  /* po izbiri »Krči« in »Srednji« zaslon Danes pokaže »Srednji · Krči« */
});
```

Oznake čipov (»Srednji«, »Močan«, »Krči« …) so slovenska besedila ključev `val_*` iz naloge 6.

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** list.
- [ ] **Step 4: Run — PASS** (`flutter test`, celoten nabor) in `bash tool/check_privacy.sh`
- [ ] **Step 5: Commit** — `git commit -m "feat(log): one-tap daily logging sheet"`

---

### Task 11: Preverjanje na napravi (šifriranje, varnostne kopije, omrežje)

**Files:**
- Create: `integration_test/device_checks_test.dart`, `docs/checklists/plan-01-device-checks.md`

**Interfaces:**
- Consumes: `openEncryptedDatabase`, `DbKeyStore`.

- [ ] **Step 1: Napiši integracijski test**

```dart
testWidgets('database is SQLCipher-encrypted and excluded from backup', (t) async {
  final db = await openEncryptedDatabase();
  final v = await db.customSelect('PRAGMA cipher_version').getSingle();
  expect(v.data.values.first.toString(), isNotEmpty);
  final dir = await getApplicationSupportDirectory();
  final header = File('${dir.path}/ritem.db').openSync().readSync(16);
  expect(String.fromCharCodes(header).startsWith('SQLite format 3'), isFalse);
  if (Platform.isIOS) {
    expect(await const MethodChannel('ritem/backup').invokeMethod<bool>('isExcluded', '${dir.path}/ritem.db'), isTrue);
  }
});
```

(Dodaj metodo `isExcluded(path)` v `AppDelegate.swift` poleg `exclude`.)

- [ ] **Step 2: Zaženi na iOS simulatorju in Android emulatorju**

Run: `flutter test integration_test/device_checks_test.dart -d <ios-sim>` in `-d <android-emulator>`
Expected: PASS na obeh.

- [ ] **Step 3: Ročni kontrolni seznam** — zapiši v `docs/checklists/plan-01-device-checks.md` in odkljukaj:
  - `bash tool/check_privacy.sh` → OK (release merged manifest brez `INTERNET`).
  - Android: `adb shell bmgr backupnow si.ritem.ritem` ne zapiše podatkov aplikacije (ali poroča, da je varnostna kopija onemogočena).
  - Android emulator v letalskem načinu: čarovnik, Danes, beleženje delujejo enako.
  - iOS: v Xcode → Debug Navigator → Network ni nobene aktivnosti med uporabo.
  - Ponovni zagon aplikacije ohrani vse podatke; brisanje in ponovna namestitev začne s čarovnikom.
  - Temni in svetli način, velikost pisave »največja« (iOS Dynamic Type / Android Font size) — brez prekrivanja na Danes in v listu.

- [ ] **Step 4: Commit** — `git commit -m "test: on-device encryption, backup and network checks"`

---

## Po zaključku

Ko so vse naloge zelene, je aplikacija uporabna za vsakodnevno spremljanje (brez koledarja, vpogledov, opomnikov, zaklepa in izvoza). Naslednji korak je **načrt 2** (Koledar + Vpogledi), ki uporablja `showLogSheet`, `PeriodRepository.upsert/delete`, `watchDaysWithEntries` in `computeStatus` iz tega načrta. **Pomembno:** dokler ni načrta 4 (izvoz), testne uporabnice podatkov ne morejo prenesti na drug telefon — tega ne dajaj v roke uporabnicam pred načrtom 4.
