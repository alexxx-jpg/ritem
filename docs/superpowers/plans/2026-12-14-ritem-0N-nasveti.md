# Gumbi in »Moji nasveti« (slog Zabaven) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Na zaslonu Danes v slogu Zabaven zamenjati dva velika gumba z vrstico okroglih gumbov in dodati vodoravne kartice »Moji nasveti · Danes« z lastnimi besedili in preverjenim virom.

**Architecture:** Nasveti so priloženi JSON (`assets/tips/tips_<lang>.json`), naloženi prek `tipsProvider`; čista funkcija `pickTips` izbere do 4 za danes; `TipCards` jih pokaže, `showTipSheet` odpre članek, povezava gre v zunanji brskalnik z `url_launcher`. `LogSheet` dobi neobvezen `focus`, da gumba »Spolnost«/»Počutje« odpreta list na kategoriji.

**Tech Stack:** Flutter 3.50 (`/Users/alex/flutter/bin`), Riverpod 3, drift, ARB (sl, en), `url_launcher` (nova odvisnost).

**Spec:** `docs/superpowers/specs/2026-12-14-ritem-nasveti-design.md` (nadgradnja `2026-12-13-ritem-zabava-design.md`).

## Global Constraints

- Uvoz `package:material_ui/material_ui.dart` (ne `material.dart`), kot povsod v projektu.
- Samo slog Zabaven; Classic Danes in njegovi testi se ne spremenijo.
- Brez omrežja v aplikaciji; `url_launcher` sme samo odpreti zunanji brskalnik (`LaunchMode.externalApplication`); brez dovoljenja INTERNET; `bash tool/check_privacy.sh` zelen.
- URL-ji samo v `assets/tips/*.json`, samo `https://` na domenah `nhs.uk`, `nijz.si`, `who.int`, `acog.org` (z poddomenami `www.`). V `lib/` ostane prepoved URL-jev.
- Besedila (ARB in nasveti): brez »!«, brez medicinskih trditev/diagnoz/obljub zdravljenja, brez krivde, brez pritiska ali nakupa, brez »možnosti nosečnosti«; teme plodnosti, kontracepcije, spolnosti in nosečnosti so izključene; primerno za 13+, po porodu, perimenopavzo. Nasveti so lastna besedila (ne kopija).
- Dostopnost: kontrast AA (`contrastRatio` iz `lib/core/theme/colors.dart`), velika pisava 2.0 brez preliva, bralnik zaslona (gumbi in kartice z oznako), dotik ≥ 48 px.
- Barve kartic in gumbov iz `FunPalette` (`lib/features/fun/fun_palette.dart`) ali `RitemColors`; brez surovih literalov v pripomočkih.
- Testi: `test/helpers.dart` (`pumpTestApp`, `settle`, `reduceMotion`), `FakeRaccoonFrames` iz `test/fakes/fake_raccoon_frames.dart`; en drift zapis na `t.runAsync`.
- Commit sporočila z vrstico `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. Uporabnica brez kategorije `sex` (npr. najstnica) nikoli ne vidi gumba »Spolnost« — test v Task 2.
2. Mirna stanja (Late, PostpartumWaiting, mood sad/anxious) dobijo samo nasvete z `calm: true` — test v Task 4.
3. Telefon brez brskalnika: tap na vir pokaže SnackBar, ne vrže izjeme — test v Task 5.
4. Velika pisava 2.0: gumbi in kartice se ne prelivajo, kartice zrastejo — test v Task 2 in Task 5.
5. Manjkajoč ali pokvarjen JSON nasvetov: razdelek se ne prikaže, zaslon deluje — test v Task 3.

---

### Task 1: `LogSheet` z neobveznim fokusom

**Files:**
- Modify: `lib/features/log/log_sheet.dart`
- Test: `test/features/log/log_sheet_focus_test.dart`

**Interfaces:**
- Produces: `Future<void> showLogSheet(BuildContext context, Day day, {LogCategory? focus})`; `LogSheet({required Day day, LogCategory? focus})`.

- [ ] **Step 1: Failing test** `opens scrolled to focus`: nastavitve z vklopljenimi vsemi kategorijami (dolg list), `showLogSheet(ctx, today, focus: LogCategory.sex)`, po `settle` je naslov kategorije `cat_sex` (»Spolnost«) viden v viewportu (`tester.getRect(find.text('Spolnost')).top` < višina zaslona in ≥ 0). Drugi test: brez `focus` je na vrhu datum (obstoječe vedenje). Tretji: `focus` na izklopljeni kategoriji → brez napake, list na vrhu.
- [ ] **Step 2:** Run `flutter test test/features/log/log_sheet_focus_test.dart` → FAIL (named parameter `focus` ne obstaja).
- [ ] **Step 3:** Implementiraj: `GlobalKey` na sekciji `focus` kategorije; po prvem okvirju (`addPostFrameCallback`) `Scrollable.ensureVisible(key.currentContext!, alignment: 0.1, duration: Duration.zero)` (brez animacije; ob `disableAnimations` enako). `showLogSheet` posreduje `focus`.
- [ ] **Step 4:** Run focused test → PASS; `flutter test` celoten → PASS (obstoječi klici brez `focus` nespremenjeni).
- [ ] **Step 5:** Commit `feat(log): open the log sheet at a category`.

### Task 2: Vrstica okroglih gumbov v slogu Zabaven

**Files:**
- Create: `lib/features/fun/quick_actions.dart`
- Modify: `lib/features/fun/fun_today.dart` (zamenja `FilledButton`/`OutlinedButton` v `FunTodayBody`), `lib/features/today/today_screen.dart` (`TodayActions` napolni `openLogAt`), `lib/l10n/app_sl.arb`, `lib/l10n/app_en.arb`, `lib/features/fun/fun_palette.dart` (če potrebno)
- Test: `test/features/fun/quick_actions_test.dart`

**Interfaces:**
- Consumes: Task 1 `showLogSheet(..., focus:)`.
- Produces: `TodayActions` dobi `final void Function(LogCategory? focus) openLogAt;` (za današnji dan, isto zaznavanje shranjenega vnosa in `celebrate()` kot `_openLogFor`). `QuickActions({required TodayActions actions, required Set<LogCategory> categories})`.

- [ ] **Step 1: Failing tests** (Fun Today, reduce motion, `FakeRaccoonFrames`):
  - `shows period, symptoms, sex, mood when sex and mood tracked`: najdi oznake ARB `quickPeriod` (sl »Menstruacija«), `quickSymptoms` (»Simptomi«), `quickSex` (»Spolnost«), `quickMood` (»Počutje«); velika gumba `logDay` in `startOrEndLabel` v Fun nista več prisotna.
  - `hides sex when not tracked`: `categories` brez `sex` → ni oznake »Spolnost« ne v drevesu ne v semantiki.
  - `hides mood when not tracked`.
  - `period button runs startOrEnd` (zabeleži začetek; enako kot prej) in je onemogočen, ko je `startOrEnd == null`.
  - `sex opens the log sheet at sex`: tap → `LogSheet` z `focus == LogCategory.sex`; `mood` → `LogCategory.mood`; `symptoms` → `focus == null`.
  - `logging via a quick action still celebrates` (zapiši vrednost v list, zapri → `raccoon.celebrate` sprožen, kot obstoječi test za `openLog`).
  - `text scale 2.0 no overflow` (`t.takeException()` null, gumbi hit-testable).
  - `semantics`: vsak gumb je `button` z oznako.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementiraj `QuickActions`: `Row` z `Expanded` stolpci (krog 58 px, `minHeight` dotika 48+, oznaka 12.5 sp pod krogom, `maxLines: 2`, sredinsko). »Menstruacija« polni krog `FunPalette.coral` z ikono kapljice (`Icons.water_drop`), ostali krog `FunPalette.snow`/svetla barva z ikonami `Icons.add`, `Icons.favorite_border`, `Icons.sentiment_satisfied_alt`, temna ikona `FunPalette.tileInk`. Oznaka gumba »Menstruacija« za bralnik: `actions.startOrEndLabel` (npr. »Menstruacija se je začela«), vidno besedilo `quickPeriod`. ARB ključi `quickPeriod`, `quickSymptoms`, `quickSex`, `quickMood` (en: »Period«, »Symptoms«, »Intimacy«, »Mood«). Povzetek `logSummary` ostane pod gumbi.
- [ ] **Step 4:** Run focused + full suite + `flutter analyze` → PASS (Classic testi nespremenjeni).
- [ ] **Step 5:** Commit `feat(fun): round quick actions on Fun Today`.

### Task 3: Model nasvetov, nalaganje, preverjanje in zasebnost

**Files:**
- Create: `lib/features/tips/tip.dart`, `lib/features/tips/tips_repository.dart`, `assets/tips/tips_sl.json`, `assets/tips/tips_en.json` (začasno 3 veljavni nasveti z istimi `id`; prava vsebina v Task 6)
- Modify: `pubspec.yaml` (`url_launcher`, asset `assets/tips/`), `android/app/src/main/AndroidManifest.xml` (`<queries>` z `<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>`), `ios/Runner/Info.plist` (če zahtevano za `https` ni potrebno — preveri), `tool/check_privacy.sh`
- Test: `test/features/tips/tips_content_test.dart`, `test/features/tips/tips_repository_test.dart`

**Interfaces:**
- Produces:
  - `enum TipWhen { inPeriod, follicular, ovulation, luteal, late, postpartum, perimenopause, any }`
  - `class TipSource { final String name, title, url; }`
  - `class Tip { final String id, title, tag; final List<String> paragraphs, bullets; final bool seeDoctor, calm; final TipSource source; final Set<String> topics; final Set<TipWhen> when; final int color; final String icon; factory Tip.fromJson(Map<String, Object?>); }`
  - `const kTipTopics = {'cramps','headache','back','breasts','fatigue','sleep','movement','food','bloating','pms','mood','anxiety','skin','discharge','hotFlashes','nightSweats','postpartum','late','hygiene','doctor','general'};`
  - `const kTipIcons = {'circle','moon','drop','leaf','wave','heart','sun','cup'};`
  - `const kTipDomains = {'nhs.uk','nijz.si','who.int','acog.org'};`
  - `Future<List<Tip>> loadTips(AssetBundle bundle, String languageCode)` — `sl` → `tips_sl.json`, sicer `tips_en.json`; pokvarjen/manjkajoč JSON → prazen seznam (debugPrint v debug).
  - `final tipsProvider = FutureProvider.autoDispose.family<List<Tip>, String>((ref, lang) => loadTips(rootBundle, lang));`

- [ ] **Step 1: Failing tests**
  - `tips_content_test.dart` (bere datoteki z diska): oba jezika imata isti nabor `id`; vsak nasvet ima neprazen `title`, `tag`, ≥1 odstavek; `topics ⊆ kTipTopics`; `icon ∈ kTipIcons`; `color ∈ 0..3`; `url` je `https://`, gostitelj je ena od `kTipDomains` ali `www.`+domena; nobeno besedilo ne vsebuje »!«; nobeno ne vsebuje (brez razlikovanja velikosti) »nosečn«, »plodn«, »kontracep«, »spolni odnos«, »zdravi«(obljuba: »ozdravi«), »pregnan«, »fertil«, »contracep«, »cure«; vsaj en nasvet `calm: true` za vsak `when` iz {late, postpartum} in vsaj en `calm` s temo `mood` ali `anxiety`.
  - `tips_repository_test.dart`: `loadTips` z lažnim `AssetBundle` vrne 3 nasvete za `sl` in `en`; `de` → angleški; pokvarjen JSON → `[]` brez izjeme.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementiraj model, nalagalnik, 3 začasne nasvete (npr. `cramps-heat`, `sleep-routine`, `late-gentle`, z resničnimi preverjenimi NHS URL-ji), `url_launcher` v `pubspec.yaml`, `<queries>` v manifestu. `check_privacy.sh`: nov korak (preštevilči na [4/4]) — vsi URL-ji v `assets/tips/*.json` morajo biti `https://(www\.)?(nhs\.uk|nijz\.si|who\.int|acog\.org)/`; drugače FAIL. `url_launcher` ne sme v runtime grafu prinesti `http` (obstoječi korak 1 to že preveri) in ne `INTERNET` (korak 2).
- [ ] **Step 4:** Run tests, `flutter analyze`, `bash tool/check_privacy.sh` (z gradnjo) → PASS.
- [ ] **Step 5:** Commit `feat(tips): tip model, bundled tips and privacy rule`.

### Task 4: Izbor nasvetov za danes

**Files:**
- Create: `lib/features/tips/pick_tips.dart`
- Test: `test/features/tips/pick_tips_test.dart`

**Interfaces:**
- Consumes: Task 3 `Tip`, `TipWhen`; `CycleStatus` (`lib/core/prediction/cycle_status.dart`), `CyclePhase`, `LifeMode`, `LogCategory`.
- Produces:
  - `Set<TipWhen> tipWhenFor(CycleStatus status, LifeMode mode)` — InPeriod→{inPeriod}; Upcoming s `phase` follicular/ovulationEstimate/luteal → ustrezni; Late→{late}; PostpartumWaiting→{postpartum}; `mode == perimenopause` doda {perimenopause}; vedno doda {any}.
  - `bool isCalmDay(CycleStatus status, Map<LogCategory, List<String>> logs)` — Late, PostpartumWaiting, ali mood vsebuje `sad`/`anxious` (isto pravilo kot `raccoonSceneFor` homeCalm).
  - `Set<String> topicsFromLogs(Map<LogCategory, List<String>> logs)` — pain cramps→cramps, headache→headache, back→back, breasts→breasts; energy low→fatigue; sleep poor→sleep; mood sad→mood, anxious→anxiety, irritable/sensitive→pms; skin acne/oily/dry→skin; hotFlashes→hotFlashes; nightSweats→nightSweats; discharge (karkoli razen none)→discharge.
  - `List<Tip> pickTips(List<Tip> all, {required CycleStatus status, required LifeMode mode, required Map<LogCategory, List<String>> logs, required Day today, int max = 4})`.
- Algoritem: kandidati = nasveti, ki se ujemajo z `tipWhenFor` (presek `when` ni prazen); ob `isCalmDay` samo `calm`. Skupina A = kandidati s presekom `topics` in `topicsFromLogs`; skupina B = kandidati z `when` brez `any` (posebni za stanje); skupina C = ostali. Vsako skupino deterministično premešaj s semenom `today.toIso().hashCode` (`Random(seed)`), stakni A, B, C, odstrani podvojene, vzemi `max`.

- [ ] **Step 1: Failing tests:** `cramps logged → cramps tip first`; `luteal → luteal tips before any`; `late → only calm tips`; `sad mood → only calm`; `perimenopause mode adds hot flashes tips`; `same day same order, next day may differ` (dva dneva z ≥5 kandidati dajo različen vrstni red za vsaj en par dni iz 7); `never more than max`; `empty list → empty`.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat(tips): pick today's tips`.

### Task 5: Kartice in članek na zaslonu Danes

**Files:**
- Create: `lib/features/tips/tip_cards.dart`, `lib/features/tips/tip_sheet.dart`
- Modify: `lib/features/fun/fun_today.dart` (pod `QuickActions`), `lib/features/fun/fun_palette.dart` (barve kartic: `tipCoral` #F6C9BC, `tipTeal` #BFE6E0, `tipMustard` #F3DC9A, `tipLavender` #D9D1F2 in temnejši odtenki ilustracij), ARB
- Test: `test/features/tips/tip_cards_test.dart`

**Interfaces:**
- Consumes: Task 3 `tipsProvider`, Task 4 `pickTips`.
- Produces: `TipCards()` (ConsumerWidget; bere `tipsProvider(lang)`, `cycleStatusProvider`, `settingsProvider`, `todayLogsProvider`, `todayProvider`; prazno/napaka/nalaganje → `SizedBox.shrink()`); `Future<void> showTipSheet(BuildContext context, Tip tip)`.
- ARB: `tipsTitle` (sl »Moji nasveti«, en »My tips«), `tipsToday` (»Danes«/»Today«), `tipSource` (»Vir: {name} – {title}«/»Source: {name} – {title}«), `tipDisclaimer` (»Splošne informacije, ne nadomeščajo nasveta zdravnika.«/»General information, not a substitute for medical advice.«), `tipSeeDoctor` (»Če te težave močno ovirajo pri vsakdanu, se posvetuj z zdravnikom.«/»If this gets in the way of daily life, talk to a doctor.«), `tipLinkFailed` (»Povezave ni bilo mogoče odpreti.«/»The link could not be opened.«).

- [ ] **Step 1: Failing tests** (override `tipsProvider` z 5 testnimi nasveti, reduce motion):
  - razdelek z naslovom »Moji nasveti · Danes« pod gumbi; največ 4 kartice; vodoravni seznam podrsljiv;
  - kartica: naslov + ime vira; semantika `button`, oznaka »<naslov>, vir <ime>«;
  - tap → list z naslovom, odstavki, alinejami, `tipSeeDoctor` samo ob `seeDoctor`, `tipDisclaimer` vedno, gumb vira;
  - tap vira kliče `launchUrl` z `LaunchMode.externalApplication` in pravim URL (uporabi `UrlLauncherPlatform.instance` lažnik iz `plugin_platform_interface`/`url_launcher_platform_interface`); ko vrne `false` ali vrže → SnackBar `tipLinkFailed`;
  - prazni nasveti → razdelka ni; Classic Danes nima `TipCards`;
  - text scale 2.0: brez preliva, kartice višje;
  - kontrast: naslov kartice (`FunPalette.tileInk`) na vsaki od 4 barv ≥ 4.5 (`contrastRatio`).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementiraj po odobrenem osnutku (`.superpowers/brainstorm/5759-1797234000/content/nasveti.html`): kartica 118 px široka, `minHeight` 150, zaobljenost 18, naslov 14 sp w800, ime vira 10.5 sp spodaj levo, ilustracija 44 px spodaj desno (`CustomPainter` po `icon`: krog s piko, luna, kapljica, list, val, srce, sonce, skodelica). Seznam `ListView.separated` vodoravno, višina = `MediaQuery.textScalerOf(context).scale(150)` omejena na ≥150. Članek: `showModalBottomSheet` (`isScrollControlled`, `useSafeArea`, ozadje `RitemColors.surface`), glava v barvi kartice z večjo ilustracijo, naslov 21 sp, oznaka `tag`, odstavki, alineje, opomba z levo turkizno črto, vir kot `TextButton` (»Vir: NHS – … ↗«), na dnu `tipDisclaimer` 12 sp `textMuted`. Bralnik prebere vse.
- [ ] **Step 4:** Run focused + full + analyze → PASS.
- [ ] **Step 5:** Commit `feat(tips): tip cards and article sheet on Fun Today`.

### Task 6: Vsebina — ~30 nasvetov s preverjenimi viri

**Files:**
- Modify: `assets/tips/tips_sl.json`, `assets/tips/tips_en.json`
- Create: `docs/tips-sources.md` (seznam: id, vir, URL, datum preverjanja, kratko »kaj iz vira povzemamo«)

**Interfaces:** Consumes Task 3 shema in `tips_content_test.dart` (mora ostati zelen).

- [ ] **Step 1:** Za vsako temo poišči in **odpri** stran vira (WebFetch) na NHS / NIJZ / WHO / ACOG; zabeleži v `docs/tips-sources.md` samo URL-je, ki si jih res odprl in ki govorijo o temi.
- [ ] **Step 2:** Napiši 28–32 nasvetov (sl in en, isti `id`), z lastnimi besedami, 1–3 kratki odstavki + do 5 alinej, prijazen ton, brez trditev, ki jih vir ne podpira. Pokritje: krči (2), glavobol, hrbet, občutljive dojke, utrujenost/železo, spanje (2), gibanje (2), prehrana/napihnjenost (2), PMS (2), razpoloženje (2, `calm`), tesnoba (`calm`), koža/akne, izcedek (splošno), higiena in pripomočki, vročinski oblivi, nočno potenje, perimenopavza splošno, po porodu (2, `calm`), zamuda (2, `calm`, nežno: stres, spremembe teže, gibanje; »če skrbi, se posvetuj z zdravnikom«), kdaj k zdravniku (`seeDoctor`), splošno dobro počutje (2, `any`). Ustrezni `when`, `topics`, `calm`, `color` (enakomerno 0–3), `icon`.
- [ ] **Step 3:** Run `flutter test test/features/tips/` → PASS; `bash tool/check_privacy.sh --skip-build` → OK.
- [ ] **Step 4:** Commit `content(tips): 30 tips with verified sources`.
