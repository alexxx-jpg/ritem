# Ritem — načrt 2: koledar in vpogledi — načrt izvedbe

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Zavihek Koledar (mesečni pogled z menstruacijami, napovedmi, oceno plodnih dni in zapisi; dotik dneva odpre beleženje tega dne; enostavno urejanje menstruacij čez mejo meseca) in zavihek Vpogledi (povprečja, pretekli cikli kot stolpci, najpogostejši zapisi po fazah) — brez novih paketov in brez omrežja.

**Architecture:** Gradi na načrtu 1 (veja `plan-01`, glej `docs/seje.md` »Zapiski za naslednjo sejo«). Vsa logika je v čistih, testiranih funkcijah (`period_rules.dart`, `calendar_marks.dart`, `insights_math.dart`), ki dobijo »danes« kot parameter; zasloni jih le prikazujejo prek Riverpod providerjev. Mesečna mreža iz čarovnika postane skupni gradnik `MonthGrid`, ki ga uporabljata čarovnik in koledar.

**Tech Stack:** Flutter 3.50 (`package:material_ui/material_ui.dart`), flutter_riverpod 3, drift (SQLCipher), go_router, intl, flutter_test. Brez novih odvisnosti (tudi ne `table_calendar`, `fl_chart`).

**Spec:** `docs/superpowers/specs/2026-12-09-ritem-design.md` (§8.1 Koledar, Vpogledi; §5.1; §9; §11; §12 Dostopnost)

## Global Constraints

- Brez omrežja: brez `android.permission.INTERNET` v release manifestu; brez novih paketov. `bash tool/check_privacy.sh` mora ostati »Privacy check OK«.
- Uvoz `package:material_ui/material_ui.dart`, nikoli `package:flutter/material.dart` (opuščen v Flutter 3.50).
- Vsi izračuni z datumi uporabljajo `Day` (`lib/core/day.dart`), nikoli `DateTime` z uro; »danes« vedno iz `todayProvider` ali kot parameter.
- Barve samo prek `RitemColors` (`Theme.of(context).extension<RitemColors>()!`), brez trdo kodiranih hex vrednosti v gradnikih. Menstruacija = koralna (`accent`), ocena plodnega okna = utišana vijolična (`violet`), nikoli zelena.
- Barva ni nikoli edini nosilec pomena: vsak označen dan ima obliko (polno / obrobljeno / kvadrat / pika) in `Semantics` opis.
- Besedila: kratka, topla, odrasla, brez »!«, brez medicinskih trditev; nikoli »varen dan«, »ne moreš zanositi«, »ni normalno«. Vse o ovulaciji/plodnih dneh vsebuje »ocena«. Opozorilo dobesedno: »Ocena plodnih dni ni metoda preprečevanja nosečnosti.« (ključ `fertileDisclaimer`).
- Lokalizacija: vsi nizi v `lib/l10n/app_sl.arb` in `app_en.arb`; števniki prek ICU `plural` (sl: `one`, `two`, `few`, `other`); za »N dni« obstaja `daysCount`.
- Vpogledi so preprosta štetja brez interpretacije (§8.1); nobenih ocen tipa »to ni normalno«.
- Kategorija `sex` ni nikoli vnaprej izbrana (ne velja novo, ostaja).
- Testni pomočnik: `test/helpers.dart` → `pumpTestApp(t, {settings, periods, now})` vrne `TestHarness` (`db`, `settings`, `periods`, `logs`, `clock` = 2026-12-09 20:00, `today`). Po pisanju v bazo pokliči `settle(t)`; sejanje/zapiranje baze prek `t.runAsync`. `done` v testih = `const UserSettings().copyWith(onboardingDone: true)`.

## Review Focus

1. **Urejanje čez mejo meseca** — menstruacija 29. 11.–2. 12., označena v dveh mesecih. Pričakovano: shrani se kot ena menstruacija. Test v nalogi 5.
2. **Urejanje tekoče (odprte) menstruacije** — doda dan pred začetkom ali pusti danes označen. Pričakovano: ostane odprta (Danes še kaže »N. dan menstruacije«, gumb »… končala«). Test v nalogah 2 in 5.
3. **Odznačitev vseh dni menstruacije** — uporabnica popravlja napačen vnos. Pričakovano: menstruacija izgine, zapisi (simptomi) tistih dni ostanejo. Test v nalogi 5.
4. **»Označi kot začetek« na preteklem dnevu tik pred kasnejšo menstruacijo** — npr. 19. 11., ko obstaja 22.–26. 11. Pričakovano: ustvari se zaprta menstruacija 19.–21. 11., brez napake o prekrivanju; Danes se ne spremeni v »v menstruaciji«. Test v nalogah 2 in 4.
5. **Vpogledi z izstopajočim ciklom** — pozabljena menstruacija da 153-dnevni cikel. Pričakovano: cikel je na seznamu z oznako »ni upoštevano v povprečju«, povprečja ga ne upoštevajo. Z enim samim začetkom prijazno prazno stanje. Test v nalogah 6 in 7.

---

## Struktura datotek

```
lib/core/day.dart                         + weekday, daysInMonth, firstOfMonth, plusMonths
lib/core/widgets/month_grid.dart          MonthHeader + MonthGrid (skupno čarovniku in koledarju)
lib/features/onboarding/widgets/month_calendar.dart   prestavljen na MonthGrid (vedenje enako)
lib/core/prediction/period_rules.dart     assumedEnd, periodsFromDays
lib/core/db/period_repository.dart        startPeriod (pretekli dnevi), replaceAllFromDays
lib/core/db/log_repository.dart           LogRecord, watchAll()
lib/features/disclaimer/fertile_disclaimer.dart   enkraten list z opozorilom (iz today_screen)
lib/features/calendar/
  calendar_marks.dart                     DayMarks, calendarMarks(...)
  calendar_providers.dart                 entryDaysProvider, calendarMonthProvider
  calendar_day_cell.dart                  celica (pogled + urejanje)
  calendar_legend.dart
  period_edit_controller.dart             osnutek dni v načinu urejanja
  calendar_screen.dart
lib/features/insights/
  insights_math.dart                      CycleRecord, CycleStats, SymptomCount, Insights, computeInsights
  insights_providers.dart
  cycle_bars.dart
  insights_screen.dart
lib/router.dart                           /calendar → CalendarScreen, /insights → InsightsScreen
test/… (zrcali lib/)
```

---

### Task 1: Koledarski pomočniki v `Day` in skupna mesečna mreža

**Files:**
- Modify: `lib/core/day.dart`, `lib/features/onboarding/widgets/month_calendar.dart`
- Create: `lib/core/widgets/month_grid.dart`
- Test: `test/core/day_test.dart`, `test/core/widgets/month_grid_test.dart`

**Interfaces:**
- Produces:
  - `Day`: `int get weekday` (1 = ponedeljek … 7 = nedelja), `int get daysInMonth`, `Day get firstOfMonth`, `Day plusMonths(int n)` (isti dan v mesecu, omejen na dolžino ciljnega meseca: 31. 1. + 1 → 28./29. 2.). Interno prek `DateTime.utc`.
  - `class MonthHeader extends StatelessWidget { const MonthHeader({super.key, required Day month, VoidCallback? onPrev, VoidCallback? onNext}); }` — puščici s ključema `Key('cal-prev')`, `Key('cal-next')` (`null` callback = onemogočena), naslov `DateFormat('LLLL y', locale)` z veliko začetnico (»December 2026«).
  - `class MonthGrid extends StatelessWidget { const MonthGrid({super.key, required Day month, required Widget Function(BuildContext context, Day day) cellBuilder, double cellHeight = 44}); }` — vrstica kratkih imen dni (ponedeljek prvi, lokalizirano, `ExcludeSemantics`), nato tedni; celice zunaj meseca so prazne (`SizedBox(height: cellHeight)`).
  - `MonthCalendar` (čarovnik) uporablja `MonthHeader` + `MonthGrid`; javni API, ključi `day-yyyy-MM-dd`, `cal-prev`, `cal-next` in vedenje ostanejo enaki. V datoteki ne ostane noben `DateTime.utc`.

- [ ] **Step 1: Napiši teste**

```dart
test('calendar helpers', () {
  expect(const Day(2026, 12, 7).weekday, 1);   // ponedeljek
  expect(const Day(2026, 12, 13).weekday, 7);  // nedelja
  expect(const Day(2028, 2, 10).daysInMonth, 29);
  expect(const Day(2026, 2, 10).daysInMonth, 28);
  expect(const Day(2026, 12, 9).firstOfMonth, const Day(2026, 12, 1));
  expect(const Day(2026, 1, 31).plusMonths(1), const Day(2026, 2, 28));
  expect(const Day(2026, 12, 9).plusMonths(1), const Day(2027, 1, 9));
  expect(const Day(2026, 3, 31).plusMonths(-1), const Day(2026, 2, 28));
});
```

`month_grid_test.dart`: `MonthGrid(month: Day(2026, 12, 1), cellBuilder: (_, d) => Text('${d.day}', key: Key('c-${d.toIso()}')))` → najde `c-2026-12-01` … `c-2026-12-31`, ne najde `c-2026-11-30`; prva celica 1. 12. (torek) je v drugem stolpcu (`tester.getTopLeft(find.byKey(Key('c-2026-12-01'))).dx` > `getTopLeft(c-2026-12-07)`.dx, ker je 7. 12. ponedeljek v naslednji vrstici in prvem stolpcu). `MonthHeader` v `sl` pokaže »December 2026«; `onNext: null` → gumb `cal-next` onemogočen.

- [ ] **Step 2: Run — FAIL** (`flutter test test/core/day_test.dart test/core/widgets`)
- [ ] **Step 3: Implementiraj** pomočnike, `MonthGrid`, `MonthHeader`; prestavi `MonthCalendar` nanje.
- [ ] **Step 4: Run — PASS** (`flutter test` — vključno z vsemi testi čarovnika)
- [ ] **Step 5: Commit** — `git commit -m "refactor: shared MonthGrid and Day calendar helpers"`

---

### Task 2: Pravila menstruacij — pretekli začetek in zamenjava iz dni

**Files:**
- Create: `lib/core/prediction/period_rules.dart`
- Modify: `lib/core/db/period_repository.dart`, `lib/features/onboarding/onboarding_controller.dart` (~vrstice 180–190)
- Test: `test/core/prediction/period_rules_test.dart`, `test/core/db/period_repository_test.dart`, `test/features/onboarding/onboarding_controller_test.dart` (obstoječi testi morajo ostati zeleni)

**Interfaces:**
- Consumes: `Day`, `Period`, `effectiveEnd`, `kOpenPeriodMaxDays` (`predictor.dart`).
- Produces:
  - `Day? assumedEnd(Day start, int periodLength, Day today, {Day? nextStart})` — če je `nextStart != null`: `min(start + periodLength − 1, nextStart − 1)`; sicer `start + periodLength − 1`, če je to pred `today`, drugače `null` (menstruacija morda še teče).
  - `List<Period> periodsFromDays(Set<Day> days, {required Day today, Day? openStart})` — strnjeni nizi zaporednih dni, urejeni po začetku, vsak zaprt (`end` = zadnji dan niza), razen niza, ki vsebuje `openStart` in se konča na `today`: ta ima `end: null`. Prazna množica → `[]`. Vrnjene menstruacije imajo `id: null`.
  - `PeriodRepository.startPeriod(Day day, {required Day today})` — nova menstruacija dobi `end = assumedEnd(day, periodLength, today, nextStart: <najzgodnejši obstoječi začetek po day>)`. Za `day == today` brez kasnejše menstruacije ostane odprta (kot doslej). Ostale validacije in zapiranje starih odprtih ostanejo.
  - `Future<void> PeriodRepository.replaceAllFromDays(Set<Day> days, {required Day today})` — dan po `today` → `FutureDate`. `openStart` = začetek obstoječe odprte menstruacije, ki je sveža (`today − start < kOpenPeriodMaxDays`), sicer `null`. V eni transakciji izbriše vse menstruacije in vstavi `periodsFromDays(days, today: today, openStart: openStart)`. Zapisov (`LogEntries`) ne spreminja.
  - `OnboardingController.finish()` uporablja `assumedEnd(start, periodLength, today)` namesto vrstične logike.

- [ ] **Step 1: Napiši teste** (`today = Day(2026, 12, 9)`)

```dart
test('assumedEnd', () {
  expect(assumedEnd(const Day(2026, 11, 20), 5, today), const Day(2026, 11, 24));
  expect(assumedEnd(const Day(2026, 12, 8), 5, today), isNull);           // morda še teče
  expect(assumedEnd(const Day(2026, 11, 19), 5, today, nextStart: const Day(2026, 11, 22)),
      const Day(2026, 11, 21));                                            // omejeno pred naslednjo
  expect(assumedEnd(const Day(2026, 12, 8), 5, today, nextStart: const Day(2026, 12, 9)),
      const Day(2026, 12, 8));
});
test('periodsFromDays builds runs', () {
  final d = {for (var i = 0; i < 4; i++) const Day(2026, 11, 29).addDays(i)}  // 29. 11.–2. 12.
    ..addAll({const Day(2026, 12, 7), const Day(2026, 12, 8), const Day(2026, 12, 9)});
  expect(periodsFromDays(d, today: today, openStart: const Day(2026, 12, 7)), [
    const Period(start: Day(2026, 11, 29), end: Day(2026, 12, 2)),
    const Period(start: Day(2026, 12, 7)),                                  // ostane odprta
  ]);
  expect(periodsFromDays(d, today: today), [
    const Period(start: Day(2026, 11, 29), end: Day(2026, 12, 2)),
    const Period(start: Day(2026, 12, 7), end: Day(2026, 12, 9)),
  ]);
  expect(periodsFromDays({const Day(2026, 12, 6), ...{for (var i = 7; i <= 9; i++) Day(2026, 12, i)}},
      today: today, openStart: const Day(2026, 12, 7)),
      [const Period(start: Day(2026, 12, 6))]);                               // dodan dan pred začetkom
  expect(periodsFromDays({}, today: today), isEmpty);
});
```

Repozitorij:

```dart
test('past-day start becomes closed, clamped before a later period', () async {
  await repo.upsert(const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26)), today: today);
  await repo.startPeriod(const Day(2026, 11, 19), today: today);
  expect((await repo.watchAll().first).first, isA<Period>()
      .having((p) => p.start, 'start', const Day(2026, 11, 19))
      .having((p) => p.end, 'end', const Day(2026, 11, 21)));
});
test('past-day start without later period uses periodLength', () async {
  await repo.startPeriod(const Day(2026, 11, 20), today: today);
  expect((await repo.watchAll().first).single.end, const Day(2026, 11, 24));
});
test('replaceAllFromDays keeps logs and fresh open period', () async {
  await repo.startPeriod(const Day(2026, 12, 7), today: today);              // odprta
  await logs.toggle(const Day(2026, 12, 7), LogCategory.pain, 'cramps');
  await repo.replaceAllFromDays({const Day(2026, 12, 6), const Day(2026, 12, 7),
      const Day(2026, 12, 8), const Day(2026, 12, 9)}, today: today);
  expect((await repo.watchAll().first).single, isA<Period>()
      .having((p) => p.start, 'start', const Day(2026, 12, 6))
      .having((p) => p.isOpen, 'open', isTrue));
  expect((await logs.watchDay(const Day(2026, 12, 7)).first)[LogCategory.pain], ['cramps']);
  await repo.replaceAllFromDays({}, today: today);
  expect(await repo.watchAll().first, isEmpty);
});
test('replaceAllFromDays rejects future days and changes nothing', () async {
  await repo.startPeriod(const Day(2026, 12, 7), today: today);
  await expectLater(repo.replaceAllFromDays({const Day(2026, 12, 10)}, today: today),
      throwsA(isA<FutureDate>()));
  expect((await repo.watchAll().first).single.start, const Day(2026, 12, 7));
});
```

- [ ] **Step 2: Run — FAIL** (`flutter test test/core`)
- [ ] **Step 3: Implementiraj** `period_rules.dart`, spremembi repozitorija, prestavi čarovnik na `assumedEnd`.
- [ ] **Step 4: Run — PASS** (`flutter test`)
- [ ] **Step 5: Commit** — `git commit -m "feat(core): past-day period starts and replace periods from days"`

---

### Task 3: Oznake dni za koledar

**Files:**
- Create: `lib/features/calendar/calendar_marks.dart`
- Test: `test/features/calendar/calendar_marks_test.dart`

**Interfaces:**
- Consumes: `computeStatus`, `CycleStatus` (`Upcoming`, `InPeriod`, `DatePrediction`, `RangePrediction`), `coversDay`, `Period`, `UserSettings`, `Day`.
- Produces:
  - `class DayMarks { const DayMarks({this.period = false, this.predictedPeriod = false, this.possibleStart = false, this.fertile = false, this.ovulation = false, this.hasEntries = false, this.sex = false}); static const none = DayMarks(); bool get isEmpty; }` z vrednostnim `==`.
  - `Map<Day, DayMarks> calendarMarks({required List<Period> periods, required UserSettings settings, required Day today, required Set<Day> entryDays, Set<Day> sexDays = const {}, required Day from, required Day to})` — vsebuje samo dneve v `[from, to]` z vsaj eno oznako.

**Pravila:**
1. `period`: dan pokriva katera koli menstruacija (`coversDay(p, day, settings.periodLength, today)`).
2. `hasEntries`: dan je v `entryDays`. `sex`: dan je v `sexDays` **in** `settings.categories` vsebuje `LogCategory.sex` (kdor kategorije ne beleži, oznake nikoli ne vidi). Samo dejstvo zapisa — brez razlikovanja z/brez zaščite in brez sklepanja.
3. Napovedi iz `computeStatus(...)`, samo za `Upcoming` in `InPeriod` z `next != null`. Pri `Late`, `PredictionsOff`, `NoData`, `PostpartumWaiting` napovedi ni.
4. `DatePrediction(day: s0)`, `L = status.expectedCycleLength`: za `k = 0, 1, 2` je `s = s0 + k·L`; `predictedPeriod` za `s … s + periodLength − 1`, samo dnevi po `today` in ne `period`; `ov = s − 14`; `fertile` za `ov − 5 … ov`, `ovulation` za `ov` — samo dnevi na ali po začetku zadnje menstruacije in ne `period`.
5. `RangePrediction(from: a, to: b)`: `possibleStart` za `a … b`, samo dnevi po `today`; brez `fertile`/`ovulation`.

- [ ] **Step 1: Napiši teste** (`today = Day(2026, 12, 9)`; pomožna `closed(List<Day>)` ustvari zaprte 5-dnevne menstruacije; `done` nastavitve z `regularity: Regularity.mostly`)

| # | Vhod | Pričakovano |
|---|---|---|
| a | začetki 08-01, 08-29, 09-27, 10-25, 11-22; obseg 2026-11-01 … 2027-01-31 | `period` 11-22…11-26; `predictedPeriod` 12-20…12-24 in 2027-01-17…01-21; `fertile` 12-01…12-06 in 12-29…2027-01-03, `ovulation` 12-06 in 2027-01-03; 12-09 nima oznak |
| b | začetki 06-01, 07-06, 07-30, 09-08, 10-08, 11-10 (nereden) | `possibleStart` 12-10…12-20, nič `fertile`/`predictedPeriod`; 12-04 nima `possibleStart` (pred danes) |
| c | en začetek 11-01, L=28, `mostly` (zamuja) | samo `period` 11-01…11-05 |
| d | kot a, `showPredictions: false` | samo `period` |
| e | odprta menstruacija od 12-07 | `period` 12-07, 12-08, 12-09; 12-10 ni `period` |
| f | kot a + `entryDays {11-23, 12-02}` | 11-23 `period` in `hasEntries`; 12-02 `fertile` in `hasEntries` |
| g | kot a + `sexDays {12-03}`, `entryDays {12-03}`; kategorije `{flow, pain, mood, sex}` | 12-03 `fertile`, `hasEntries`, `sex` |
| h | kot g, kategorije brez `sex` | 12-03 brez `sex` |

```dart
test('a: regular history marks predictions and fertile estimate', () {
  final m = calendarMarks(periods: closed(a), settings: done.copyWith(regularity: Regularity.mostly),
      today: today, entryDays: {}, from: const Day(2026, 11, 1), to: const Day(2027, 1, 31));
  expect(m[const Day(2026, 11, 24)]!.period, isTrue);
  expect(m[const Day(2026, 12, 20)]!.predictedPeriod, isTrue);
  expect(m[const Day(2027, 1, 21)]!.predictedPeriod, isTrue);
  expect(m[const Day(2026, 12, 6)], const DayMarks(fertile: true, ovulation: true));
  expect(m[const Day(2026, 12, 29)]!.fertile, isTrue);
  expect(m.containsKey(const Day(2026, 12, 9)), isFalse);
});
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** `calendarMarks` po pravilih 1–5.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `git commit -m "feat(calendar): day marks from periods and predictions"`

---

### Task 4: Zaslon Koledar (pogled, dotik dneva, opozorilo)

**Files:**
- Create: `lib/features/calendar/calendar_screen.dart`, `calendar_day_cell.dart`, `calendar_legend.dart`, `calendar_providers.dart`, `lib/features/disclaimer/fertile_disclaimer.dart`
- Modify: `lib/router.dart` (`/calendar`), `lib/features/today/today_screen.dart` (uporabi `fertile_disclaimer.dart`), `lib/core/db/log_repository.dart`, `lib/l10n/app_sl.arb`, `app_en.arb`
- Test: `test/features/calendar/calendar_screen_test.dart`, `test/core/db/log_repository_test.dart`

**Interfaces:**
- Consumes: `MonthHeader`, `MonthGrid`, `calendarMarks`, `DayMarks`, `showLogSheet(BuildContext, Day)`, `LogRepository.watchDaysWithEntries()`, `periodsProvider`, `settingsProvider`, `todayProvider`.
- Produces:
  - `final entryDaysProvider = StreamProvider<Set<Day>>(...)`, `final sexDaysProvider = StreamProvider<Set<Day>>(...)`.
  - `Stream<Set<Day>> LogRepository.watchDaysWithCategory(LogCategory c)` — dnevi z vsaj enim zapisom kategorije `c` (test: po `toggle(…, sex, 'protected')` vrne ta dan, po `toggle(…, pain, …)` na drug dan ga ne).
  - `Future<void> showFertileDisclaimerOnce(BuildContext context, WidgetRef ref)` — če `!settings.fertileDisclaimerSeen`, pokaže list z `fertileDisclaimer` in gumbom `understood`, nato shrani `fertileDisclaimerSeen: true` (tudi ob zaprtju s potegom); napake ujame (ne sesuje). Danes ga kliče namesto `_showDisclaimer`; vedenje Danes se ne spremeni.
  - `class CalendarScreen extends ConsumerStatefulWidget` — ob odprtju prikazan mesec z `today`; nazaj do 120 mesecev, naprej do 12 mesecev (`onNext: null` na meji); gleda `todayProvider`.
  - `class CalendarDayCell extends StatelessWidget { const CalendarDayCell({super.key, required Day day, required DayMarks marks, required bool isToday, required bool isFuture, VoidCallback? onTap, bool editing = false, bool selected = false}); }` — ključ `Key('cal-day-yyyy-MM-dd')`.
  - Novi nizi (sl / en): `calLegendPeriod` »Menstruacija« / "Period", `calLegendPredicted` »Napovedana menstruacija« / "Predicted period", `calLegendPossibleStart` »Možen začetek (ocena)« / "Possible start (estimate)", `calLegendFertile` »Ocena plodnih dni« / "Fertile days (estimate)", `calLegendOvulation` »Ocena ovulacije« / "Ovulation (estimate)", `calLegendEntries` »Zapis« / "Entry", `calLegendSex` »Spolni odnos« / "Sex", `calToday` »danes« / "today".

**Videz celice (§9, dostopnost):** številka dneva v sredini, krog ~38 px.
- `period`: poln `accent` krog, številka `onAccent`.
- `predictedPeriod`: obrobljen krog `accent` (1,5 px), številka `text`.
- `possibleStart`: obrobljen krog `accent` z 50 % prosojnostjo (1 px).
- `fertile`: zaobljen kvadrat (radij 8) `violet` z 35 % prosojnostjo; `ovulation`: dodatno obroba `violet` (1,5 px).
- `hasEntries`: pika 4 px `textSecondary` pod številko.
- `sex`: obrobljen kvadratek 5 px (`violetLight`, 1 px, radij 1) pod številko, poleg pike za zapis — druga oblika kot pika. Brez srčkov ali drugih motivov.
- danes: številka krepko + kratka črta `accent` pod pikami.
- prihodnji dnevi: številka `textMuted` (razen napovedanih oznak); dotik ne naredi ničesar.
- `Semantics(label: '<DateFormat.yMMMMd(locale)>[, danes][, <oznaka>…]', button: !isFuture)`, oznake v vrstnem redu menstruacija, napovedana menstruacija, možen začetek (ocena), ocena plodnih dni, ocena ovulacije, zapis, spolni odnos (iz nizov legende z malo začetnico, kot jih vrne ARB).

**Postavitev:** `Scaffold` z `AppBar(title: tabCalendar)`, nato `MonthHeader`, `MonthGrid` (celice `CalendarDayCell`), legenda (samo oznake, ki se v prikazanem mesecu pojavijo; vsaka z enako malo obliko kot v celici), pod legendo vrstica `fertileDisclaimer` (12 px, `textSecondary`), kadar ima mesec `fertile` dneve. Vsebina je v `SingleChildScrollView` (velika pisava).

**Vedenje:** dotik dneva ≤ danes → `showLogSheet(context, day)`. Ko prikazani mesec vsebuje `fertile` dan → po izrisu `showFertileDisclaimerOnce` (enkrat na prikaz zaslona).

- [ ] **Step 1: Napiši teste** (`a` = začetki 08-01, 08-29, 09-27, 10-25, 11-22, zaprte po 5 dni; Danes je pri tem v lutealni fazi, zato Danes opozorila ne pokaže)

```dart
Future<TestHarness> openCalendar(WidgetTester t, {UserSettings? settings, List<Period> periods = const []}) async {
  final h = await pumpTestApp(t, settings: settings ?? done.copyWith(regularity: Regularity.mostly), periods: periods);
  await t.tap(find.text('Koledar')); await settle(t);
  return h;
}

testWidgets('shows period, prediction and fertile estimate with semantics', (t) async {
  await openCalendar(t, settings: done.copyWith(regularity: Regularity.mostly, fertileDisclaimerSeen: true),
      periods: closed(a));
  expect(find.text('December 2026'), findsOneWidget);
  expect(find.bySemanticsLabel(RegExp(r'^20\. december 2026, napovedana menstruacija')), findsOneWidget);
  expect(find.bySemanticsLabel(RegExp(r'^6\. december 2026, ocena plodnih dni, ocena ovulacije')), findsOneWidget);
  expect(find.bySemanticsLabel(RegExp(r'^9\. december 2026, danes')), findsOneWidget);
  expect(find.text('Ocena plodnih dni'), findsOneWidget);                 // legenda
  expect(find.text('Ocena plodnih dni ni metoda preprečevanja nosečnosti.'), findsOneWidget);
});
testWidgets('fertile disclaimer sheet appears once from calendar', (t) async {
  final h = await openCalendar(t, periods: closed(a));
  expect(find.text('Razumem'), findsOneWidget);
  await t.tap(find.text('Razumem')); await settle(t);
  expect((await h.settings.load()).fertileDisclaimerSeen, isTrue);
  await t.tap(find.text('Danes')); await settle(t);
  await t.tap(find.text('Koledar')); await settle(t);
  expect(find.text('Razumem'), findsNothing);
});
testWidgets('tap on a past day opens the log sheet for that day', (t) async {
  await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
  await t.tap(find.byKey(const Key('cal-prev'))); await settle(t);
  await t.tap(find.byKey(const Key('cal-day-2026-11-20'))); await settle(t);
  expect(find.text('petek, 20. november'), findsOneWidget);
});
testWidgets('marking a past day as period start creates a closed period', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
  await t.tap(find.byKey(const Key('cal-prev'))); await settle(t);
  await t.tap(find.byKey(const Key('cal-day-2026-11-20'))); await settle(t);
  await t.tap(find.text('Močan')); await settle(t);
  await t.tap(find.byKey(const Key('mark-period-start'))); await settle(t);
  expect(await h.periods.watchAll().first,
      [const Period(id: 1, start: Day(2026, 11, 20), end: Day(2026, 11, 24))]);
});
testWidgets('marking a day just before a later period clamps the end', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))]);
  await t.tap(find.byKey(const Key('cal-prev'))); await settle(t);
  await t.tap(find.byKey(const Key('cal-day-2026-11-19'))); await settle(t);
  await t.tap(find.text('Močan')); await settle(t);
  await t.tap(find.byKey(const Key('mark-period-start'))); await settle(t);
  expect(find.text('To se prekriva z drugo menstruacijo.'), findsNothing); // errOverlaps
  expect((await h.periods.watchAll().first).first.end, const Day(2026, 11, 21));
});
testWidgets('sex marker only when the category is tracked', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true,
      categories: {LogCategory.flow, LogCategory.pain, LogCategory.mood, LogCategory.sex}));
  await t.runAsync(() => h.logs.toggle(const Day(2026, 12, 3), LogCategory.sex, 'protected')); await settle(t);
  expect(find.bySemanticsLabel(RegExp(r'^3\. december 2026.*spolni odnos')), findsOneWidget);
  expect(find.text('Spolni odnos'), findsOneWidget);                       // legenda
  /* drugi test: enako, a kategorije brez sex → ni »spolni odnos« v opisu in ne v legendi (pika »zapis« ostane) */
});
testWidgets('future days do not open the sheet; next is disabled after 12 months', (t) async { /* tap cal-day-2026-12-15 → ni lista; 12× cal-next → gumb onemogočen */ });
testWidgets('large text does not overflow', (t) async { /* textScaler 2.0, brez izjem */ });
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** zaslon, celico, legendo, providerja, skupno opozorilo; poveži pot `/calendar`.
- [ ] **Step 4: Run — PASS** (`flutter test` — tudi obstoječi testi Danes za opozorilo)
- [ ] **Step 5: Commit** — `git commit -m "feat(calendar): month view with marks, legend and day logging"`

---

### Task 5: Urejanje menstruacij v koledarju

**Files:**
- Create: `lib/features/calendar/period_edit_controller.dart`
- Modify: `lib/features/calendar/calendar_screen.dart`, `calendar_day_cell.dart`, ARB datoteki
- Test: `test/features/calendar/period_edit_test.dart`

**Interfaces:**
- Consumes: `PeriodRepository.replaceAllFromDays`, `coversDay`, `periodsProvider`, `settingsProvider`, `todayProvider`, `periodErrorMessage`.
- Produces:
  - `class PeriodEditDraft { final Set<Day> days; final bool dirty; }` in `PeriodEditController` (`AutoDisposeNotifier<PeriodEditDraft?>`; `null` = ni urejanja): `void begin(List<Period> periods, int periodLength, Day today)` (osnutek = vsi dnevi, ki jih pokriva katera koli menstruacija, do `today`), `void toggle(Day day)` (prihodnji dan ignorira), `void cancel()`, `Future<void> save(PeriodRepository repo, Day today)` (pokliče `replaceAllFromDays`, nato `null`).
  - Novi nizi: `calEditPeriods` »Uredi menstruacije« / "Edit periods", `calEditHint` »Tapni dneve menstruacije. Shrani, ko končaš.« / "Tap your period days. Save when you're done.", `save` »Shrani« / "Save", `cancel` »Prekliči« / "Cancel".

**Vedenje:** gumb v `AppBar` (`Key('cal-edit')`, ikona svinčnik + `tooltip: calEditPeriods`) začne urejanje. Med urejanjem: pod glavo besedilo `calEditHint`; vsaka pretekla celica kaže okrogel izbirnik (izbran: poln `accent` s kljukico; neizbran: obroba `border`), napovedi in plodni dnevi se skrijejo; dotik preklopi dan (list se ne odpre); premikanje med meseci ohrani osnutek. Spodaj vrstica z `Key('cal-cancel')` (»Prekliči«) in `Key('cal-save')` (»Shrani«, poln `accent`). Shrani → `replaceAllFromDays`, konec urejanja; napaka → `SnackBar` (`periodErrorMessage` ali `errGeneric`), osnutek ostane.

- [ ] **Step 1: Napiši teste** (pomožna `tapDay(t, Day d)` tapne `cal-day-…`)

```dart
testWidgets('editing across the month boundary saves one period', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
  await t.tap(find.byKey(const Key('cal-edit'))); await settle(t);
  await t.tap(find.byKey(const Key('cal-prev'))); await settle(t);
  await tapDay(t, const Day(2026, 11, 29)); await tapDay(t, const Day(2026, 11, 30));
  await t.tap(find.byKey(const Key('cal-next'))); await settle(t);
  await tapDay(t, const Day(2026, 12, 1)); await tapDay(t, const Day(2026, 12, 2));
  await t.tap(find.byKey(const Key('cal-save'))); await settle(t);
  final p = (await h.periods.watchAll().first).single;
  expect((p.start, p.end), (const Day(2026, 11, 29), const Day(2026, 12, 2)));
});
testWidgets('unmarking every day removes the period but keeps logs', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))]);
  await t.runAsync(() => h.logs.toggle(const Day(2026, 11, 23), LogCategory.pain, 'cramps')); await settle(t);
  await t.tap(find.byKey(const Key('cal-edit'))); await settle(t);
  await t.tap(find.byKey(const Key('cal-prev'))); await settle(t);
  for (var d = 22; d <= 26; d++) { await tapDay(t, Day(2026, 11, d)); }
  await t.tap(find.byKey(const Key('cal-save'))); await settle(t);
  expect(await h.periods.watchAll().first, isEmpty);
  expect((await h.logs.watchDay(const Day(2026, 11, 23)).first)[LogCategory.pain], ['cramps']);
});
testWidgets('shortening a period moves its end', (t) async { /* 22.–26. 11., odznači 26. → konec 25. 11. */ });
testWidgets('an ongoing period stays ongoing after editing', (t) async {
  final h = await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: [const Period(start: Day(2026, 12, 7))]);
  await t.tap(find.byKey(const Key('cal-edit'))); await settle(t);
  await tapDay(t, const Day(2026, 12, 6));
  await t.tap(find.byKey(const Key('cal-save'))); await settle(t);
  final p = (await h.periods.watchAll().first).single;
  expect((p.start, p.isOpen), (const Day(2026, 12, 6), isTrue));
  await t.tap(find.text('Danes')); await settle(t);
  expect(find.text('Menstruacija se je končala'), findsOneWidget);
});
testWidgets('cancel discards the draft', (t) async { /* toggle 12-01, Prekliči → menstruacije nespremenjene, ni več cal-save */ });
testWidgets('future days cannot be toggled', (t) async { /* toggle 12-12, Shrani → prazno */ });
testWidgets('tap in edit mode does not open the log sheet', (t) async { /* ni naslova dneva v listu */ });
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** kontroler in način urejanja.
- [ ] **Step 4: Run — PASS** (`flutter test`)
- [ ] **Step 5: Commit** — `git commit -m "feat(calendar): edit period days across months"`

---

### Task 6: Izračun vpogledov

**Files:**
- Create: `lib/features/insights/insights_math.dart`
- Modify: `lib/core/db/log_repository.dart`
- Test: `test/features/insights/insights_math_test.dart`, `test/core/db/log_repository_test.dart`

**Interfaces:**
- Consumes: `Period`, `UserSettings`, `Day`, `effectiveEnd`, `kOpenPeriodMaxDays`, `validCycles` (15–90), `CyclePhase`, `LogCategory`.
- Produces:
  - `typedef LogRecord = ({Day day, LogCategory category, String value});` in `Stream<List<LogRecord>> LogRepository.watchAll()` (urejeno po dnevu).
  - `class CycleRecord { final Day start; final int length; final int? periodLength; final bool counted; }`
  - `class CycleStats { final int averageCycle; final int shortest; final int longest; final int variability; }` (`variability = longest − shortest`)
  - `class SymptomCount { final LogCategory category; final String value; final int count; }`
  - `class Insights { final List<CycleRecord> cycles; final CycleStats? cycleStats; final int? averagePeriod; final Map<CyclePhase, List<SymptomCount>> topSymptoms; bool get isEmpty => cycles.isEmpty; }` — vsi z vrednostnim `==`.
  - `const kInsightCategories = {LogCategory.pain, LogCategory.mood, LogCategory.energy, LogCategory.sleep, LogCategory.skin, LogCategory.discharge, LogCategory.hotFlashes, LogCategory.nightSweats};`
  - `Insights computeInsights({required List<Period> periods, required List<LogRecord> entries, required UserSettings settings, required Day today})`

**Pravila:**
1. Upoštevajo se menstruacije z `start ≤ today`, urejene po začetku. Zaključen cikel = med zaporednima začetkoma; `length` = razlika; `counted` = dolžina v 15–90.
2. `cycles`: zaključeni cikli, najnovejši prvi, največ 12. `periodLength` = `effectiveEnd(p, periodLength, today) − start + 1`, `null` za odprto svežo menstruacijo.
3. `cycleStats`: iz zadnjih do 12 `counted` ciklov; `averageCycle` = povprečje, zaokroženo (`.round()`); `null`, če jih ni.
4. `averagePeriod`: povprečje `periodLength` zadnjih do 12 menstruacij z znano dolžino (brez odprte sveže), zaokroženo; `null`, če jih ni.
5. Faza dneva: dan, ki ga pokriva menstruacija → `menstruation` (tudi v tekočem ciklu). Sicer samo v zaključenem ciklu `[s, next)`: `ov = next − 14`; `ov−5 … ov` → `ovulationEstimate`; prej → `follicular`; pozneje → `luteal`. Drugi dnevi (pred prvim začetkom, tekoči cikel izven menstruacije) se ne štejejo.
6. `topSymptoms`: štetje zapisov kategorij iz `kInsightCategories` po (kategorija, vrednost) za vsako fazo; največ 3 na fazo; urejeno po `count` padajoče, nato po vrstnem redu enuma kategorije, nato po vrstnem redu `options`. Faze brez zapisov niso v mapi.

- [ ] **Step 1: Napiši teste** (`today = Day(2026, 12, 9)`; `closed(...)` 5-dnevne menstruacije)

```dart
final starts = [Day(2026, 3, 1), Day(2026, 8, 1), Day(2026, 8, 29), Day(2026, 9, 27), Day(2026, 10, 25), Day(2026, 11, 22)];
test('cycles, outlier and averages', () {
  final i = computeInsights(periods: closed(starts), entries: const [], settings: done, today: today);
  expect(i.cycles.map((c) => (c.start, c.length, c.counted)).toList(), [
    (const Day(2026, 10, 25), 28, true), (const Day(2026, 9, 27), 28, true),
    (const Day(2026, 8, 29), 29, true), (const Day(2026, 8, 1), 28, true),
    (const Day(2026, 3, 1), 153, false),
  ]);
  expect(i.cycleStats, const CycleStats(averageCycle: 28, shortest: 28, longest: 29, variability: 1));
  expect(i.averagePeriod, 5);
});
test('single start gives empty insights', () {
  expect(computeInsights(periods: closed([const Day(2026, 11, 22)]), entries: const [], settings: done, today: today).isEmpty, isTrue);
});
test('symptoms grouped by estimated phase', () {
  LogRecord r(Day d, LogCategory c, String v) => (day: d, category: c, value: v);
  final entries = [
    r(Day(2026, 8, 1), LogCategory.pain, 'cramps'), r(Day(2026, 8, 29), LogCategory.pain, 'cramps'),
    r(Day(2026, 9, 27), LogCategory.pain, 'cramps'), r(Day(2026, 8, 5), LogCategory.pain, 'headache'),
    r(Day(2026, 8, 2), LogCategory.flow, 'heavy'),          // izključena kategorija
    r(Day(2026, 8, 12), LogCategory.energy, 'high'),        // ov 15. 8., okno 10.–15. 8.
    r(Day(2026, 8, 20), LogCategory.mood, 'irritable'), r(Day(2026, 9, 20), LogCategory.mood, 'irritable'),
    r(Day(2026, 12, 5), LogCategory.mood, 'sad'),           // tekoči cikel izven menstruacije
  ];
  final i = computeInsights(periods: closed(starts), entries: entries, settings: done, today: today);
  expect(i.topSymptoms, {
    CyclePhase.menstruation: [const SymptomCount(LogCategory.pain, 'cramps', 3), const SymptomCount(LogCategory.pain, 'headache', 1)],
    CyclePhase.ovulationEstimate: [const SymptomCount(LogCategory.energy, 'high', 1)],
    CyclePhase.luteal: [const SymptomCount(LogCategory.mood, 'irritable', 2)],
  });
});
```

(`SymptomCount` ima pozicijski `const` konstruktor `(category, value, count)`, `CycleStats` imenovanega.) Test repozitorija: po dveh `toggle` in `setNote` vrne `watchAll()` tri zapise, urejene po dnevu.

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** `watchAll`, modele in `computeInsights` po pravilih 1–6.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** — `git commit -m "feat(insights): cycle statistics and symptoms by phase"`

---

### Task 7: Zaslon Vpogledi

**Files:**
- Create: `lib/features/insights/insights_screen.dart`, `cycle_bars.dart`, `insights_providers.dart`
- Modify: `lib/router.dart` (`/insights`), ARB datoteki
- Test: `test/features/insights/insights_screen_test.dart`

**Interfaces:**
- Consumes: `computeInsights`, `Insights`, `LogRepository.watchAll`, `periodsProvider`, `settingsProvider`, `todayProvider`, `valueLabel`, `daysCount`, `phaseMenstruation/phaseFollicular/phaseOvulation/phaseLuteal`.
- Produces:
  - `final allEntriesProvider = StreamProvider<List<LogRecord>>(...)`, `final insightsProvider = Provider<AsyncValue<Insights>>(...)`.
  - `class CycleBars extends StatelessWidget { const CycleBars({super.key, required List<CycleRecord> cycles}); }`
  - Novi nizi (sl / en): `insightsAvgCycle` »Povprečen cikel« / "Average cycle", `insightsAvgPeriod` »Povprečna menstruacija« / "Average period", `insightsShortest` »Najkrajši cikel« / "Shortest cycle", `insightsLongest` »Najdaljši cikel« / "Longest cycle", `insightsVariability` »Razlika med najkrajšim in najdaljšim« / "Difference between shortest and longest", `insightsCycles` »Pretekli cikli« / "Past cycles", `insightsNotCounted` »ni upoštevano v povprečju« / "not included in averages", `insightsSymptoms` »Najpogostejši zapisi po fazah« / "Most frequent entries by phase", `insightsPhaseNote` »Faze so ocena iz datumov menstruacij.« / "Phases are estimated from your period dates.", `insightsEmpty` »Vpogledi se pokažejo, ko zabeležiš vsaj dva začetka menstruacije.« / "Insights appear once you've logged at least two period starts.", `insightsTimes(count)` »{count}×«, `insightsCycleA11y(start, days, period)` »Cikel od {start}, {days}, menstruacija {period}« (vrednosti so že oblikovani nizi).

**Postavitev:** `AppBar(title: tabInsights)`, `ListView`:
1. Mreža ploščic (2 v vrsti, kartice radij 18, `surface`): avg cikel, avg menstruacija, najkrajši, najdaljši, razlika — vrednost `daysCount(n)` (20 px), oznaka spodaj (12 px, `textSecondary`). Ploščica z `null` vrednostjo se ne pokaže.
2. `insightsCycles` + `CycleBars`: vrstica na cikel — datum začetka `d. M.` (sl) / `MMM d` (en), vodoravni stolpec (širina ∝ `length / max(length)`), del menstruacije v `accent`, preostanek `violet` 40 %; desno `daysCount(length)`; necounted cikli z utišanim stolpcem in podnapisom `insightsNotCounted`. `Semantics(label: insightsCycleA11y(...))`.
3. `insightsSymptoms` + `insightsPhaseNote` (12 px), nato za vsako fazo v vrstnem redu menstruacija, folikularna, ocena ovulacije, lutealna (samo prisotne): naslov faze in vrstice »<valueLabel> · <insightsTimes>«.
4. `Insights.isEmpty` → samo besedilo `insightsEmpty` na sredini.

- [ ] **Step 1: Napiši teste**

```dart
testWidgets('insights show averages, cycles and symptoms', (t) async {
  final h = await pumpTestApp(t, settings: done.copyWith(fertileDisclaimerSeen: true), periods: closed(starts));
  await t.runAsync(() async {
    await h.logs.toggle(const Day(2026, 8, 1), LogCategory.pain, 'cramps');
    await h.logs.toggle(const Day(2026, 8, 29), LogCategory.pain, 'cramps');
  });
  await t.tap(find.text('Vpogledi')); await settle(t);
  expect(find.text('Povprečen cikel'), findsOneWidget);
  expect(find.text('28 dni'), findsWidgets);
  expect(find.text('5 dni'), findsWidgets);                                // povprečna menstruacija
  expect(find.text('ni upoštevano v povprečju'), findsOneWidget);           // 153-dnevni cikel
  expect(find.text('Krči · 2×'), findsOneWidget);
  expect(find.text('Faze so ocena iz datumov menstruacij.'), findsOneWidget);
});
testWidgets('one start shows the friendly empty state', (t) async { /* periods: closed([11-22]) → insightsEmpty */ });
testWidgets('large text does not overflow', (t) async { /* textScaler 2.0 */ });
```

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implementiraj** providerja, `CycleBars`, zaslon; poveži pot `/insights`.
- [ ] **Step 4: Run — PASS** (`flutter test`), `flutter analyze`, `bash tool/check_privacy.sh`
- [ ] **Step 5: Commit** — `git commit -m "feat(insights): insights screen with stats, cycle bars and symptoms"`

---

## Po zaključku

Ročno na napravi (Android emulator; iOS simulator nima okna na tem Macu): koledar v temnem načinu in z največjo pisavo, urejanje čez mejo meseca, dotik preteklega dne in beleženje, vpogledi z nekaj vnesenimi cikli. Nato `flutter test`, `bash tool/check_privacy.sh`, posodobi `docs/seje.md` (stanje + odstopanja), push.

Naslednji je **načrt 3** (Nastavitve, opomniki, zaklep). Iz tega načrta lahko uporabi `showFertileDisclaimerOnce` (razdelek »O aplikaciji«). `PlaceholderScreen` ostane samo za Nastavitve.
