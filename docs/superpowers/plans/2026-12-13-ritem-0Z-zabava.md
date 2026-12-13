# Ritem — načrt Z: slog »Fun« z 3D rakunčkom — načrt izvedbe

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Izbirni slog »Fun«. Zaslon Danes dobi živo zimsko sceno s 3D rakunčkom iz Blenderja, ki se odziva na dotike, in pas s tednom. Slog se izbere v prvem koraku čarovnika in v Nastavitvah. Classic ostane nespremenjen.

**Architecture:** Gradi na `plan-03`.
- Rakunček je **vnaprej izrisan** v Blenderju (`tool/blender/raccoon.py`) kot zaporedja WebP sličic z alfo. Telo in oprava sta ločeni plasti.
- Predvaja ga lasten gradnik `RaccoonSprite` s `Ticker`, brez novih knjižnic.
- Sceno (nebo, hribi, sneg, kozolec, soba) nariše `CustomPainter`.
- Odločitve (prizor, letni čas, ton neba, izbira stavka) so čiste testirane funkcije.
- `TodayScreen` glede na `UserSettings.style` zgradi Classic ali Fun telo. Oba si delita ista dejanja (`_openLog`, `_startPeriod`, `_endPeriod`, `_guard`).

**Tech Stack:**
- Flutter 3.50 (`package:material_ui/material_ui.dart`), flutter_riverpod 3, drift, intl.
- Blender 5.3 (`/Applications/Blender.app/Contents/MacOS/Blender`), samo za izris sredstev. Ni potreben za gradnjo, teste ali CI.
- **Brez novih paketov.**

**Spec:** `docs/superpowers/specs/2026-12-13-ritem-zabava-design.md` (in §4, §9 v `2026-12-09-ritem-design.md`)

## Global Constraints

- **Brez novih odvisnosti v `pubspec.yaml`.** Brez dovoljenja `INTERNET`. Brez oddaljenih sredstev. `bash tool/check_privacy.sh` mora ostati zelen.
- **Uvozi:** vedno `package:material_ui/material_ui.dart`, nikoli `package:flutter/material.dart`.
- **Riverpod 3:** uporabljaj `Notifier` + `NotifierProvider.autoDispose`. Vsako pisanje nastavitev gre prek `settingsEditorProvider.update((cur) => cur.copyWith(...))` oziroma `updateSettings` iz `lib/features/settings/update_settings.dart`.
- **Datumi:** vsi izračuni uporabljajo `Day`. Ura prihaja iz `clockProvider`, »danes« iz `todayProvider`.
- **Barve:** samo prek `RitemColors`. Izjema so barve scene in oprave iz spec §5.4, ki živijo v novem razredu `FunPalette` (`lib/features/fun/fun_palette.dart`):
  - nebo: jutro `#3A3166`, dan `#34407A`, večer `#2B2650`, noč `#211D38`;
  - hribi `#3E3670`, sneg `#EDE8F5`;
  - kozolec `#7C6FA8` / `#5C5190`;
  - turkizna `#45B5AA`, gorčična `#F2B84B`.
- **Besedila:** vsa so v `app_sl.arb` in `app_en.arb`.
  - Brez »!«.
  - Stavki rakunčka ne vsebujejo nič o plodnosti, ovulaciji, nosečnosti, telesu, teži ali medicini. Prepovedani podnizi (velike in male črke): `plod`, `ovulac`, `nosečn`, `zanosi`, `fertil`, `ovulat`, `pregnan`, `period`, `menstrua`, `teža`, `weight`, `diet`.
  - Brez krivde: nič takega kot »spet nisi«, »pogrešal«, »missed you«.
- **Mirni prizori:** v `RaccoonScene.homeCalm` rakunček ne govori, ne poskakuje in ne maha. V `homeCalm` in `homeCozy` nikoli ne poskoči.
- **Dostopnost:**
  - Kontrast besedila AA (4,5 : 1) na ozadju, kjer stoji.
  - Pri `textScaler` 2.0 brez preliva.
  - Scena je `ExcludeSemantics`. Rakunček ima oznako »Rakunček« in dejanje »Pobožaj«. Gumb kepa ima oznako »Vrzi kepo«.
- **»Zmanjšaj gibanje«:** `MediaQuery.disableAnimationsOf(context) == true` pomeni, da ni nobenega `Ticker`-ja, ki teče: ni zank, ni snega in ni gibov ob dotiku. Oblaček s stavkom se še vedno pokaže.
- **Skrit zavihek:** ko je `TickerMode.valuesOf(context).enabled == false`, se animacije ne izvajajo.
- **Sredstva:** skupna velikost `assets/raccoon/` ≤ 20 MB (test v nalogi 2). Velikost izrisa je 440 × 440 px.
- **Pomnilnik:** `RaccoonSprite` drži dekodirane največ trenutno zanko in en dodatni gib. Ostalo sprosti. Pri dekodiranju uporabi `cacheWidth` = prikazana širina × `devicePixelRatio`.
- **Testni pomočnik:** `pumpTestApp(t, {settings, periods, now, overrides})` iz `test/helpers.dart` (ura 2026-12-09 20:00).
  - Po pisanju v bazo pokliči `settle(t)`.
  - En drift zapis na `t.runAsync`.
  - Testi rakunčka uporabljajo `FakeRaccoonFrames` (naloga 3), da ne dekodirajo pravih WebP.

## Rulings (odločitve pri načrtovanju)

- **Privzeti slog:** `UserSettings()` ima privzeto `style: VisualStyle.classic`, da obstoječi testi ostanejo testi Classic. `SettingsRepository.load()` za **manjkajoči ključ** `style` vrne `VisualStyle.fun`, kar izpolni spec »kdor slog še nima shranjenega, dobi Fun«. Čarovnik slog vedno zahteva izrecno.
- **Pogon izrisa:** Cycles (≤ 32 vzorcev + odšumljanje), 440 px, 15 sličic/s. Če EEVEE da enak videz kot `tool/blender/raccoon_spike.py`, ga graditelj sme uporabiti. To dokaže s primerjalno sličico v poročilu.
- **Zanke so »ping-pong«**, kadar je gib simetričen (dihanje), z ≤ 24 sličicami.
- **Zaznava shranjenega zapisa:** `TodayScreen` pred odprtjem `showLogSheet` prebere `logRepository.watchDay(day).first`. Po zaprtju počaka en mikrotask in prebere znova. Če se zapisa razlikujeta, je zapis »shranjen«. `LogSheet` se ne spreminja.
- **Pas s tednom** uporablja obstoječi `calendarMarks(...)` (`lib/features/calendar/calendar_marks.dart`) za ponedeljek–nedelja, z `entryDays: {}`. Oznak plodnosti in ovulacije ne prikazuje.

## Review Focus

1. **Velika pisava (`textScaler` 2.0) na Fun Danes:** vse besedilo in gumbi ostanejo vidni in brez preliva. Scena ne izrine stanja. Test v nalogi 6.
2. **»Zmanjšaj gibanje« in skrit zavihek:** po `pumpAndSettle` ni nobenega aktivnega `Ticker`-ja oziroma časovnika. Test se ne zatakne in ne javi »A Timer is still pending«. Testi v nalogah 3, 4 in 6.
3. **Polnoč in menjava letnega časa:** ura preide iz 28. 2. v 1. 3. ali iz 30. 11. v 1. 12. Scena preklopi med zimsko in nevtralno, pas s tednom se premakne, brez ponovnega zagona. Test v nalogi 6.
4. **Zamuda ali žalost in dotik:** ob `Late` ali današnjem razpoloženju `sad` dotik rakunčka ne pokaže oblačka in ne sproži giba razen `bedSip`. Gumba kepa ni. Test v nalogi 7.
5. **Manjkajoča ali pokvarjena sredstva:** če manifesta ali sličice ni mogoče naložiti, Danes v Fun še vedno pokaže vse informacije in gumbe, rakunčka pa ne (brez izjeme v konzoli testa). Test v nalogi 3.

---

## Struktura datotek

```
lib/core/model/enums.dart                    + enum VisualStyle { classic, fun }
lib/core/model/user_settings.dart            + style
lib/core/db/settings_repository.dart         + ključ 'style' (manjka → fun)
lib/features/settings/settings_screen.dart   + vrstica »Slog«
lib/features/settings/appearance_language.dart + styleLabel()
tool/blender/raccoon.py                      izris vseh gibov + manifest + hitboxi
assets/raccoon/manifest.json                 fps, velikost, gibi, plasti, hitboxi
assets/raccoon/<gib>/<plast>_NNN.webp        sličice (plast: body | outfit)
lib/features/fun/fun_palette.dart            barve scene in oprave
lib/features/fun/raccoon/raccoon_motion.dart RaccoonMotion, RaccoonZone, RaccoonManifest
lib/features/fun/raccoon/raccoon_frames.dart RaccoonFrames (vmesnik), AssetRaccoonFrames, provider
lib/features/fun/raccoon/raccoon_sprite.dart RaccoonSprite + RaccoonSpriteController
lib/features/fun/scene/scene_rules.dart      RaccoonScene, Season, SkyTone + čiste funkcije
lib/features/fun/scene/fun_scene.dart        FunSceneBackground (CustomPainter + sneg)
lib/features/fun/week_strip.dart             WeekStrip + weekMarksProvider
lib/features/fun/raccoon/raccoon_lines.dart  RaccoonReaction, raccoonLines(), LinePicker
lib/features/fun/raccoon/raccoon_stage.dart  RaccoonStage: sprite + dotiki + oblaček + kepa
lib/features/fun/fun_today.dart              FunTodayBody
lib/features/today/today_screen.dart         izbira Classic/Fun, skupna dejanja, odziv na zapis
lib/features/onboarding/...                  izbira sloga v koraku 1, poskok na zadnjem
test/fakes/fake_raccoon_frames.dart          FakeRaccoonFrames
```

---

### Task 1: Nastavitev sloga (model, shramba, Nastavitve)

**Files:**
- Modify: `lib/core/model/enums.dart`, `lib/core/model/user_settings.dart` (polje, `copyWith`, `==`/`hashCode`, `toString`, če obstaja), `lib/core/db/settings_repository.dart`
- Modify: `lib/features/settings/settings_screen.dart` (sekcija Videz, pod »Tema«), `lib/features/settings/appearance_language.dart`
- Modify: `lib/l10n/app_sl.arb`, `lib/l10n/app_en.arb`, nato `flutter gen-l10n`
- Test: `test/core/db/settings_repository_test.dart` (obstoječi ali nov), `test/features/settings/settings_screen_test.dart`

**Interfaces:**
- Produces:
  - `enum VisualStyle { classic, fun }`
  - `UserSettings.style` (privzeto `VisualStyle.classic`) in `copyWith(style:)`
  - ključ shrambe `'style'`
  - `String styleLabel(AppLocalizations l, VisualStyle s)`
  - ARB: `settingsStyle` »Slog« / "Style", `styleClassic` »Classic« / "Classic", `styleFun` »Fun« / "Fun", `styleClassicHint` »Miren videz« / "Calm look", `styleFunHint` »Z rakunčkom« / "With the raccoon"

- [ ] **Step 1: Write the failing tests**

```dart
test('style round-trips and a missing key loads as fun', () async {
  // shrani copyWith(style: VisualStyle.classic) → load → classic
  // shrani fun → load → fun
  // izbriši vrstico 'style' iz shrambe (ali sveža baza z onboardingDone: true brez ključa) → load → VisualStyle.fun
});
testWidgets('settings: Slog shows current style and switches to Classic', (t) async {
  final h = await pumpTestApp(t, settings: done.copyWith(style: VisualStyle.fun));
  // odpri Nastavitve; najdi Key('set-style') s podnapisom 'Fun'
  // tapni → list z 'Classic' in 'Fun' → tapni 'Classic' → settle
  // expect((await h.db-settings load).style, VisualStyle.classic) in podnapis 'Classic'
});
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/core/db test/features/settings/settings_screen_test.dart`. Pričakovano: FAIL (`VisualStyle` ni definiran).
- [ ] **Step 3: Implement.** Dodaj polje in ključ. Pri `load` uporabi `enumOr(VisualStyle.values, _style, VisualStyle.fun)`. Vrstica `SettingsTile(key: Key('set-style'), title: l.settingsStyle, subtitle: styleLabel(l, s.style))` odpre `showChoiceSheet<VisualStyle>` z možnostma Classic in Fun (v tem vrstnem redu) in piše prek `update((s) => s.copyWith(style: v))`.
- [ ] **Step 4: Run the full suite.** Ukaz: `/Users/alex/flutter/bin/flutter test`. Pričakovano: vse zeleno, tudi 324 obstoječih testov.
- [ ] **Step 5: Commit** `feat(settings): visual style setting (classic/fun)`

---

### Task 2: Izris rakunčka v Blenderju (sredstva, manifest, proračun)

**Files:**
- Create: `tool/blender/raccoon.py` (iz `tool/blender/raccoon_spike.py`; spike ostane kot zgodovina)
- Create: `assets/raccoon/manifest.json`, `assets/raccoon/<gib>/<plast>_NNN.webp`
- Modify: `pubspec.yaml` (`flutter.assets`: `assets/raccoon/` in vsak podimenik gibov, ker Flutter ne vključi podimenikov samodejno)
- Test: `test/assets/raccoon_assets_test.dart`

**Interfaces:**
- Produces: struktura `assets/raccoon/manifest.json`:

```json
{
  "fps": 15,
  "size": 440,
  "motions": {
    "idle":   {"frames": 24, "loop": true,  "pingPong": true,  "layers": ["body", "outfit"]},
    "bedIdle":{"frames": 24, "loop": true,  "pingPong": true,  "layers": ["body"]}
  },
  "hitboxes": {
    "head":  [0.30, 0.10, 0.40, 0.32],
    "nose":  [0.45, 0.33, 0.10, 0.07],
    "belly": [0.36, 0.50, 0.28, 0.26],
    "tail":  [0.66, 0.30, 0.22, 0.45]
  }
}
```

  - Hitboxi so normalizirani na sličico (`[x, y, širina, višina]`, izhodišče zgoraj levo). Skripta jih izračuna iz projekcije mejnih škatel delov na kamero v sličici 0 giba `idle`. Nos ima prednost pred glavo, ker se pokrivata.
  - Imena datotek: `assets/raccoon/<gib>/<plast>_<NNN>.webp`, `NNN` od `000`.
  - Gibi in plasti (spec §7):
    - `idle`, `blink`, `wave`, `head`, `nose`, `belly`, `tail`, `hop`, `hit`: plasti `body` + `outfit`.
    - `bedIdle`, `bedSip`, `cozyIdle`, `cozySip`, `cozyWave`: samo `body`. Prizor vključuje posteljo oziroma odejo, termofor, skodelico in spalno kapo.

- [ ] **Step 1: Write the failing test**

```dart
test('raccoon manifest lists every motion with existing frames', () {
  final m = jsonDecode(File('assets/raccoon/manifest.json').readAsStringSync());
  const motions = ['idle','blink','wave','head','nose','belly','tail','hop','hit',
                   'bedIdle','bedSip','cozyIdle','cozySip','cozyWave'];
  for (final name in motions) { /* frames > 0; vsaka plast ima frames datotek; prva je PNG/WebP z alfo (RIFF....WEBP glava) */ }
  expect(m['fps'], inInclusiveRange(12, 24));
  expect(m['size'], 440);
  for (final z in ['head','nose','belly','tail']) { /* 4 števila v [0,1] */ }
});
test('raccoon assets stay within 20 MB', () { /* vsota velikosti datotek pod assets/raccoon ≤ 20 * 1024 * 1024 */ });
test('pubspec lists every raccoon asset directory', () { /* vsak podimenik assets/raccoon/<gib>/ je v pubspec.yaml */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/assets/raccoon_assets_test.dart`. Pričakovano: FAIL (datoteke ne obstajajo).
- [ ] **Step 3: Write `tool/blender/raccoon.py`.**
  - **Model:** isti kot spike, izboljšan po spec §2 in §7:
    - kapa sedi na glavi brez reže; ušesa gledajo ven;
    - šal je gladek, objame vrat, en konec visi naprej;
    - cof, rebra kape samo kot izboklina;
    - pogled `Standard`, osvetlitev ≈ −0,2, barve iz `FunPalette`.
  - **Animacija:** brez okostja. Uporabi ključne sličice na delih modela (pivot ušes na dnu, rep iz obročkov z zamikom faze, raztezanje telesa). Vsak gib se začne in konča v pozi `idle`, sličica 0.
  - **Plasti:**
    - `body` je vse razen oprave.
    - `outfit` je kapa, obroba, cof in šal. Telo je pri tem `holdout`, da plast pravilno skrije dele oprave za glavo.
  - **Prizori doma:** posebna kamera in predmeti, enaka velikost sličice. Spalna kapa je v `body`.
  - **Izhod:**
    - WebP RGBA (`image_settings.file_format = 'WEBP'`, `color_mode = 'RGBA'`, kakovost ≈ 80), 440 × 440;
    - `manifest.json` s hitboxi;
    - na vrhu skripte je komentar z ukazom za zagon: `/Applications/Blender.app/Contents/MacOS/Blender -b -P tool/blender/raccoon.py -- assets/raccoon`.
- [ ] **Step 4: Run the script, then the tests.** Izriši vse gibe. Ukaz: `/Users/alex/flutter/bin/flutter test test/assets/raccoon_assets_test.dart`. Pričakovano: PASS. V poročilo dodaj sličico 0 giba `idle` (body + outfit, zloženo) in `bedIdle` kot PNG v `.superpowers/` za vizualni pregled ter skupno velikost.
- [ ] **Step 5: Commit** `feat(fun): blender raccoon renders, manifest and size budget`

---

### Task 3: `RaccoonSprite`: nalaganje in predvajanje sličic

**Files:**
- Create: `lib/features/fun/raccoon/raccoon_motion.dart`, `lib/features/fun/raccoon/raccoon_frames.dart`, `lib/features/fun/raccoon/raccoon_sprite.dart`, `lib/features/fun/fun_palette.dart`
- Create: `test/fakes/fake_raccoon_frames.dart`
- Test: `test/features/fun/raccoon_sprite_test.dart`

**Interfaces:**
- Consumes: `assets/raccoon/manifest.json` (naloga 2)
- Produces:
  - `enum RaccoonMotion { idle, blink, wave, head, nose, belly, tail, hop, hit, bedIdle, bedSip, cozyIdle, cozySip, cozyWave }` (ime enuma = ključ v manifestu)
  - `enum RaccoonZone { head, nose, belly, tail }`
  - `class MotionInfo { final int frames; final bool loop; final bool pingPong; final bool hasOutfit; }`
  - `class RaccoonManifest { final int fps; final int size; final Map<RaccoonMotion, MotionInfo> motions; final Map<RaccoonZone, Rect> hitboxes; static RaccoonManifest fromJson(Map<String, dynamic>); RaccoonZone? zoneAt(Offset normalized); }`. `zoneAt` vrne nos pred glavo, sicer prvi zadetek, sicer `null`.
  - `abstract interface class RaccoonFrames { Future<RaccoonManifest> manifest(); Future<ui.Image> frame(RaccoonMotion m, String layer, int index, {required int cacheWidth}); }`
  - `class AssetRaccoonFrames implements RaccoonFrames` (rootBundle + `ui.instantiateImageCodec(..., targetWidth: cacheWidth)`)
  - `final raccoonFramesProvider = Provider<RaccoonFrames>((ref) => AssetRaccoonFrames());` (v testih prepisan s `FakeRaccoonFrames`)
  - `class RaccoonSpriteController extends ChangeNotifier { void play(RaccoonMotion m); RaccoonMotion? get playing; void celebrate(); int get celebrations; }`. `celebrate()` samo poveča `celebrations` in obvesti poslušalce; kateri gib in stavek sledita, odloči `RaccoonStage` (naloga 7) glede na prizor.
  - `class RaccoonSprite extends ConsumerStatefulWidget { const RaccoonSprite({super.key, required this.loop, required this.outfit, required this.controller, this.width = 145, this.onTapZone, this.onMotionEnd}); final RaccoonMotion loop; final bool outfit; final RaccoonSpriteController controller; final double width; final void Function(RaccoonZone? zone)? onTapZone; final void Function(RaccoonMotion m)? onMotionEnd; }`
  - `FakeRaccoonFrames({bool failManifest = false})` vrača 1 × 1 slike in manifest z vsemi gibi (`frames: 3`) ter hitboxi kot v nalogi 2. Šteje klice `frame()` (`int loads`).
- Obnašanje:
  - Zanka teče s `fps` iz manifesta, ping-pong, če je tako označeno.
  - `blink` se samodejno vrine v `idle` vsakih 3–6 s (naključno, `Random` je mogoče vbrizgati).
  - `controller.play(m)` prekine trenutni gib, odigra `m` enkrat, nato pokliče `onMotionEnd(m)` in se vrne v `loop`.
  - Sprememba `loop` (npr. `idle` → `bedIdle`) zamenja zanko brez izjeme.
  - Plast `outfit` se nariše nad `body` samo, če je `outfit == true` in ima gib plast.
  - Dotik pretvori lokalno točko v normalizirano in pokliče `onTapZone(manifest.zoneAt(p))`.
  - Ob napaki manifesta ali sličice gradnik nariše `SizedBox` iste velikosti, brez izjeme, in v načinu `kDebugMode` izpiše `debugPrint`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('plays the loop and returns to it after a played motion', (t) async { /* FakeRaccoonFrames; controller.play(RaccoonMotion.head); pump fps*frames; onMotionEnd klican z head; controller.playing == null */ });
testWidgets('tap maps to zones; nose wins over head', (t) async { /* tap v središče nos-hitboxa → RaccoonZone.nose; tap izven → null */ });
testWidgets('reduce motion: shows a still frame and no ticker runs', (t) async { /* MediaQuery(disableAnimations: true); pumpAndSettle konča; play(head) ne zažene tickerja; onMotionEnd klican takoj */ });
testWidgets('hidden tab (TickerMode false) stops frame changes', (t) async { /* TickerMode(enabled:false); fake.loads ostane enak po pump(Duration(seconds:2)) */ });
testWidgets('broken manifest renders an empty box without throwing', (t) async { /* FakeRaccoonFrames(failManifest: true); expect(t.takeException(), isNull) */ });
test('manifest parses the real asset file', () { /* RaccoonManifest.fromJson(jsonDecode(File('assets/raccoon/manifest.json')...)) vsebuje vseh 14 gibov */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/fun/raccoon_sprite_test.dart`. Pričakovano: FAIL.
- [ ] **Step 3: Implement** po vmesnikih zgoraj. Uporabi `Ticker` prek `SingleTickerProviderStateMixin`, ki ga ustaviš, ko je `TickerMode` izklopljen ali je vklopljen »zmanjšaj gibanje«. Sliko izriši s `RawImage` ali `CustomPaint`. Upoštevaj pravilo o pomnilniku iz Global Constraints.
- [ ] **Step 4: Run tests.** Pričakovano: PASS. Nato zaženi celoten `flutter test` in `flutter analyze`.
- [ ] **Step 5: Commit** `feat(fun): raccoon sprite player with tap zones`

---

### Task 4: Pravila prizora in slikar scene

**Files:**
- Create: `lib/features/fun/scene/scene_rules.dart`, `lib/features/fun/scene/fun_scene.dart`
- Test: `test/features/fun/scene_rules_test.dart`, `test/features/fun/fun_scene_test.dart`

**Interfaces:**
- Consumes: `CycleStatus` (`lib/core/prediction/cycle_status.dart`), `LogCategory`, `Day`, `FunPalette` (naloga 3)
- Produces:
  - `enum RaccoonScene { outdoor, homeCalm, homeCozy }`
  - `enum Season { winter, neutral }`
  - `enum SkyTone { morning, day, evening, night }`
  - `RaccoonScene raccoonSceneFor(CycleStatus status, Map<LogCategory, List<String>> todayLogs)`:
    - `Late` ali `PostpartumWaiting` → `homeCalm`;
    - sicer, če `todayLogs[LogCategory.mood]` vsebuje `sad` ali `anxious` → `homeCalm`;
    - sicer `InPeriod` → `homeCozy`;
    - sicer `outdoor`.
  - `Season seasonOf(Day d)`: mesec 12, 1, 2 → `winter`, sicer `neutral`.
  - `SkyTone skyToneFor(int hour)`: 5–9 → `morning`, 10–16 → `day`, 17–20 → `evening`, sicer `night`.
  - `RaccoonMotion loopFor(RaccoonScene s)`: `outdoor` → `idle`, `homeCalm` → `bedIdle`, `homeCozy` → `cozyIdle`.
  - `bool outfitFor(RaccoonScene s, Season season)`: `true` samo za `outdoor` + `winter`.
  - `class FunSceneBackground extends StatefulWidget { const FunSceneBackground({super.key, required this.scene, required this.season, required this.sky}); }`
    - `outdoor`: nebo (ton po `sky`, rahel navpični preliv), zvezde in luna samo za `evening` ali `night`, hribi z zasneženim vrhom, kozolec. V `winter` je sneg v ospredju in snežinke padajo; v `neutral` so tla `#3E3670` in snega ni.
    - `homeCalm` in `homeCozy`: stena, okno (pozimi sneg zunaj), svetilka s toplim sijem, lučke.
    - Spodaj je mehka eliptična senca, kamor stopi rakunček.
    - Snežinke so ~20 delcev s `Ticker`, izklopljene pri »zmanjšaj gibanje« ali skritem zavihku.
    - Vse je `ExcludeSemantics`.

- [ ] **Step 1: Write the failing tests**

```dart
test('scene table', () {
  // Late → homeCalm; PostpartumWaiting → homeCalm; InPeriod → homeCozy
  // Upcoming + mood [sad] → homeCalm; Upcoming + mood [anxious] → homeCalm; InPeriod + mood [sad] → homeCalm
  // Upcoming → outdoor; PredictionsOff → outdoor; NoData → outdoor
  // Upcoming s phase == CyclePhase.ovulationEstimate → outdoor (nič posebnega)
});
test('season boundaries', () { /* 2026-11-30 neutral; 12-01 winter; 2027-02-28 winter; 03-01 neutral */ });
test('sky tone boundaries', () { /* 4 night, 5 morning, 9 morning, 10 day, 16 day, 17 evening, 20 evening, 21 night, 0 night */ });
test('outfit only outdoors in winter', () { /* 4 kombinacije */ });
testWidgets('scene paints without semantics and stops snow under reduce motion', (t) async { /* expect semantics brez vozlišč; disableAnimations → pumpAndSettle konča */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/fun/scene_rules_test.dart test/features/fun/fun_scene_test.dart`. Pričakovano: FAIL.
- [ ] **Step 3: Implement.** Konstruktorje stanj sestavi kot v obstoječih testih `test/core/prediction/`.
- [ ] **Step 4: Run tests.** Pričakovano: PASS.
- [ ] **Step 5: Commit** `feat(fun): scene rules and painted winter/neutral/home scenes`

---

### Task 5: Pas s tednom

**Files:**
- Create: `lib/features/fun/week_strip.dart`
- Test: `test/features/fun/week_strip_test.dart`

**Interfaces:**
- Consumes: `calendarMarks(...)` in `DayMarks` (`lib/features/calendar/calendar_marks.dart`), `periodsProvider`, `settingsProvider`, `todayProvider`, `formatLongDate` (`lib/l10n/date_format.dart`)
- Produces:
  - `final weekMarksProvider = Provider<Map<Day, DayMarks>>` za ponedeljek–nedelja tekočega tedna (glede na `todayProvider`), `entryDays: const {}`.
  - `class WeekStrip extends ConsumerWidget { const WeekStrip({super.key, required this.onOpenDay}); final void Function(Day day) onOpenDay; }`
- Prikaz:
  - 7 stolpcev: kratko ime dneva (`DateFormat.E(locale)`) in številka v zaobljeni ploščici, ≥ 44 × 44 dotikalnega območja.
  - `period`: koralna obroba 2 px.
  - `predictedPeriod`: koralna obroba z 50-odstotno prosojnostjo.
  - Danes: zapolnjena `#EDE8F5`, številka `#1E1B2E`.
  - Ostalo: podlaga `rgba(30,27,46,.45)`, besedilo `#EDE8F5`.
  - Fertile in ovulation oznake se ignorirajo.
- Semantika: vsak dan je gumb z oznako `formatLongDate(day)`, ki ji sledi `, ` in `l.legendPeriod` oziroma `l.legendPredicted`, kadar velja. Pri danes doda `, l.today`. Če katerega ARB ključa še ni, ga dodaj.
- Dotik preteklega ali današnjega dne pokliče `onOpenDay(day)`. Prihodnji dan ni gumb (brez dejanja).

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('week strip marks period, predicted and today; no fertile marks', (t) async { /* ura 2026-12-09 (sreda); periods tako, da 7.–8. 12. menstruacija, napoved v nedeljo 13. 12.; preveri obrobe prek ključev Key('week-2026-12-07') ...; dan s fertile oznako nima obrobe */ });
testWidgets('tapping past/today opens, future does nothing', (t) async { /* onOpenDay klican za 8. in 9.; ne za 10. */ });
testWidgets('semantics labels include date and state', (t) async { /* bySemanticsLabel(RegExp('ponedeljek, 7. december.*menstruacija')) */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/fun/week_strip_test.dart`. Pričakovano: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run tests.** Pričakovano: PASS.
- [ ] **Step 5: Commit** `feat(fun): week strip for the Fun Today screen`

---

### Task 6: Fun telo zaslona Danes

**Files:**
- Create: `lib/features/fun/fun_today.dart`
- Modify: `lib/features/today/today_screen.dart`
- Test: `test/features/fun/fun_today_test.dart`

**Interfaces:**
- Consumes: naloge 3–5; `describeStatus`, `daysSinceLastStartOf`, `logSummary`, `cycleDayOf` (`lib/features/today/status_text.dart`); `todayLogsProvider`, `cycleStatusProvider`
- Produces:
  - `class FunTodayBody extends ConsumerWidget { const FunTodayBody({super.key, required this.actions}); final TodayActions actions; }`
  - `class TodayActions { final VoidCallback openLog; final void Function(Day day) openLogFor; final VoidCallback? startOrEnd; final String startOrEndLabel; final RaccoonSpriteController raccoon; }`. `startOrEnd` je `null`, ko je `_busy`.
  - `TodayScreen` ostane javni vstop. Ko je `settings.style == VisualStyle.fun`, zgradi `FunTodayBody`, sicer obstoječe Classic telo, nespremenjeno.
  - Opozorilo o oceni plodnih dni (`showFertileDisclaimerOnce`) deluje v obeh slogih enako.
- Postavitev (spec §5.3):
  - **Scena:** višina `max(300, 0,45 × višina zaslona)` in ne več kot 420. Zaobljeni spodnji robovi 24.
  - **V sceni:** `WeekStrip` zgoraj, `FunSceneBackground` in rakunček (`RaccoonStage` iz naloge 7; v tej nalogi samo `RaccoonSprite` brez dotikov) spodaj na sredini, širina 145.
  - **Pod sceno**, v drsni koloni, ki se ob veliki pisavi drsi in nič ne odreže:
    - datum in pozdrav v eni vrstici: `formatLongDate · greeting`, 13 px, `textSecondary`;
    - velik napis: kadar ima `headline` `accentPart`, se `accentPart` prikaže z 28 px w800 v `accentText`, preostanek `headline` pa pod njim kot podnapis 14 px `textSecondary`; sicer celoten `headline` 20 px w700 `text`;
    - čip faze;
    - perimenopavza: `daysSinceLastPeriod`;
    - zanositev ob oceni ovulacije: `fertileDisclaimer`;
    - gumba;
    - povzetek.
  - **Semantika** za napis: `Semantics(label: headline + (cycleDay != null && !headline.contains('$cycleDay') ? ', ${l.cycleDayA11y(cycleDay)}' : ''))`. Dodaj ARB `cycleDayA11y` »{day}. dan cikla« / "cycle day {day}".

- [ ] **Step 1: Write the failing tests**

```dart
// pumpTestApp z settings: done.copyWith(style: VisualStyle.fun), overrides: [raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames())]
testWidgets('Fun Today shows the same information and actions as Classic', (t) async {
  // za vsak primer iz today_screen_test.dart (ena znana menstruacija; InPeriod; Late; perimenopavza; conceiving+ovulacija):
  // isti headline/chip/daysSinceLastPeriod/disclaimer tekst je najden, 'Zabeleži dan' in start/end gumb obstajata, krog (CycleRing) ne
});
testWidgets('classic style still renders the ring', (t) async { /* style: classic → find.byType(CycleRing) */ });
testWidgets('large text: no overflow on Fun Today', (t) async { /* MediaQuery textScaler 2.0; t.takeException() == null; 'Zabeleži dan' je dosegljiv s scrollUntilVisible */ });
testWidgets('season switches at midnight without restart', (t) async { /* ura 2027-02-28 23:59:58 → outfit true; clock na 2027-03-01 00:00:01 + pump → FunSceneBackground.season == neutral, RaccoonSprite.outfit == false */ });
testWidgets('scene follows status: Late shows bedIdle loop', (t) async { /* RaccoonSprite.loop == RaccoonMotion.bedIdle */ });
testWidgets('week strip tap opens the log sheet for that day', (t) async { /* tap Key('week-2026-12-08') → LogSheet z day 2026-12-08 */ });
testWidgets('reduce motion: Fun Today settles', (t) async { /* disableAnimations: true; pumpAndSettle konča brez pending timer */ });
testWidgets('Fun headline contrast is AA', (t) async { /* za temno in svetlo temo: kontrast accentText in text proti background ≥ 4.5 (uporabi pomočnik iz test/core/theme/contrast_test.dart) */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/fun/fun_today_test.dart`. Pričakovano: FAIL.
- [ ] **Step 3: Implement.** Iz `_TodayScreenState` izlušči `TodayActions`. Dodaj `openLogFor(Day)` z enako logiko kot `_openLog`. Classic pot naj se po vedenju ne spremeni: obstoječi `test/features/today/today_screen_test.dart` mora ostati zelen brez sprememb.
- [ ] **Step 4: Run** `/Users/alex/flutter/bin/flutter test` in `/Users/alex/flutter/bin/flutter analyze`. Pričakovano: vse zeleno.
- [ ] **Step 5: Commit** `feat(today): Fun body with scene, raccoon and week strip`

---

### Task 7: Dotiki, oblački, kepa in odziv na zapis

**Files:**
- Create: `lib/features/fun/raccoon/raccoon_lines.dart`, `lib/features/fun/raccoon/raccoon_stage.dart`
- Modify: `lib/features/fun/fun_today.dart` (namesto golega `RaccoonSprite` uporabi `RaccoonStage`), `lib/features/today/today_screen.dart` (zaznava shranjenega zapisa, glej Rulings)
- Modify: ARB (sl, en), `test/l10n/plural_test.dart` (nov test prepovedanih podnizov za `raccoon*`)
- Test: `test/features/fun/raccoon_stage_test.dart`, `test/features/fun/raccoon_lines_test.dart`

**Interfaces:**
- Consumes: `RaccoonSprite`, `RaccoonSpriteController`, `RaccoonZone`, `RaccoonScene`, `Season` (naloge 3–4)
- Produces:
  - `enum RaccoonReaction { head, nose, belly, tail, snowball, logged, cozyTap, cozyLogged }`
  - `List<String> raccoonLines(AppLocalizations l, RaccoonReaction r)` (3–4 na reakcijo; `cozyLogged` ima 1–2)
  - `class LinePicker { LinePicker([Random? random]); String pick(RaccoonReaction r, List<String> lines); }`, ki nikoli ne vrne istega stavka dvakrat zapored za isto reakcijo
  - `class RaccoonStage extends StatefulWidget { const RaccoonStage({super.key, required this.scene, required this.season, required this.controller}); }`
  - `RaccoonStage` posluša `controller.celebrations`; ob povečanju izvede vrstico »Shranjen zapis« iz tabele. `TodayScreen` ob zaznanem shranjenem zapisu pokliče `actions.raccoon.celebrate()`.
- ARB ključi (sl, en): `raccoonHead1..3`, `raccoonNose1..3`, `raccoonBelly1..3`, `raccoonTail1..3`, `raccoonSnowball1..3`, `raccoonLogged1..3`, `raccoonCozy1..4`, `raccoonCozyLogged1`, `raccoonLabel` »Rakunček« / "Raccoon", `raccoonPet` »Pobožaj« / "Pet", `throwSnowball` »Vrzi kepo« / "Throw a snowball".
  - Predlogi sl (iz potrjenih osnutkov; implementer jih sme izboljšati znotraj pravil):
    - glava: »hihi, kapa mi bo zdrsnila«, »ušesa so občutljiva«, »to je moja nova kapa«;
    - nos: »aaa… apči«, »nos je mrzel«, »pik«;
    - trebušček: »žgečka«, »ne trebušček«, »hahaha, nehaj«;
    - rep: »moj rep, moja pravila«, »vidiš proge«, »mah mah«;
    - kepa: »ej, kepa«, »zadela si me«, »zdaj si ti na vrsti«;
    - zapis: »zabeleženo«, »lepo, da si se oglasila«, »hvala, da paziš nase«;
    - na toplem: »danes si privošči kaj toplega«, »odeja in čaj, to je načrt«, »počasi je tudi v redu«, »še en požirek«;
    - na toplem ob zapisu: »zabeleženo«.
  - Glava in kapa: zunaj brez kape (`neutral`) uporabi stavke glave, ki ne omenjajo kape (zamenjaj »kapa« z drugim stavkom v `raccoonLines`, ko `outfit == false`). Implementer to reši s parametrom `outfit` v `raccoonLines`.
- Obnašanje po prizoru:

  | Prizor | Dotik rakunčka | Kepa | Shranjen zapis |
  |---|---|---|---|
  | `outdoor` | cona → gib (`head`, `nose`, `belly`, `tail`) + oblaček; dotik izven con → `head` | gumb ❄ samo v `winter`: kepa prileti (≤ 0,5 s), nato `hit` + `snowball` | `hop` + `logged` |
  | `homeCozy` | `cozySip` ali `cozyWave` (izmenično) + `cozyTap` | ni gumba | `cozySip` + `cozyLogged` |
  | `homeCalm` | samo `bedSip`, brez oblačka | ni gumba | `bedSip`, brez oblačka |

  - Oblaček nad rakunčkom je viden 1,8 s; nov oblaček zamenja starega.
  - Ob »zmanjšaj gibanje« se oblaček pokaže brez giba.
  - Vsak stavek se objavi bralniku zaslona prek `SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context))` ali `Semantics(liveRegion: true)`.
  - Rakunček je ovit v `Semantics(label: l.raccoonLabel, button: true, onTapHint: l.raccoonPet, onTap: ...)`. Dejanje sproži isto kot dotik glave (oziroma dotik prizora).

- [ ] **Step 1: Write the failing tests**

```dart
test('LinePicker never repeats consecutively', () { /* 200 izbir z Random(1); nobena zaporedna enaka */ });
test('raccoon lines obey copy rules in sl and en', () { /* vse raccoon* vrednosti: brez '!', brez prepovedanih podnizov iz Global Constraints, brez 'pogreša', 'missed you', 'spet nisi' */ });
testWidgets('outdoor: tapping nose plays nose and shows a line', (t) async { /* FakeRaccoonFrames; tap v nos-hitbox → controller.playing == nose; najden eden od raccoonNose stavkov */ });
testWidgets('outdoor winter has snowball; neutral does not', (t) async { /* bySemanticsLabel('Vrzi kepo') */ });
testWidgets('homeCalm: tap only sips, no bubble, no snowball', (t) async { /* scene homeCalm; tap → playing == bedSip; nobenega raccoon* besedila; ni 'Vrzi kepo' */ });
testWidgets('Late on Today: tap gives no line', (t) async { /* pumpTestApp style fun, Late stanje → tap rakunčka → brez stavka */ });
testWidgets('saving an entry from Today celebrates; closing without changes does not', (t) async {
  // Fun, outdoor: odpri 'Zabeleži dan', zapri brez dotika → noben 'logged' stavek
  // odpri, tapni čip (npr. Krči), zapri → playing == hop in viden eden od raccoonLogged
});
testWidgets('homeCozy saving an entry sips, never hops', (t) async { /* InPeriod → po zapisu playing == cozySip */ });
testWidgets('raccoon semantics: label and pet action', (t) async { /* bySemanticsLabel('Rakunček'); performAction tap → oblaček */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/fun/raccoon_stage_test.dart test/features/fun/raccoon_lines_test.dart`. Pričakovano: FAIL.
- [ ] **Step 3: Implement** po tabeli zgoraj in po pravilu zaznave zapisa iz Rulings.
- [ ] **Step 4: Run** `/Users/alex/flutter/bin/flutter test` in `/Users/alex/flutter/bin/flutter analyze`. Pričakovano: vse zeleno.
- [ ] **Step 5: Commit** `feat(fun): raccoon reactions, snowball and log celebration`

---

### Task 8: Izbira sloga v čarovniku

**Files:**
- Modify: `lib/features/onboarding/onboarding_controller.dart` (`OnboardingDraft.style`, `setStyle`, `finish` shrani `style`)
- Modify: `lib/features/onboarding/steps/welcome_step.dart` (dve kartici), `lib/features/onboarding/onboarding_screen.dart` (»Začni« onemogočen brez izbire; na zadnjem koraku mali rakunček, ki ob »Pripravljeno« poskoči), `lib/features/onboarding/steps/reminders_step.dart`, če je rakunček tam
- Modify: ARB: `obStyleClassicTitle` »Classic«, `obStyleClassicBody` »Miren videz, brez lika.«, `obStyleFunTitle` »Fun«, `obStyleFunBody` »Z rakunčkom, ki se odziva na dotik.«, `obStyleHint` »Izberi slog. Kasneje ga lahko spremeniš v nastavitvah.« (en enakovredno)
- Modify: obstoječi testi čarovnika (`test/features/onboarding/*.dart`), ki pritisnejo »Začni«: pred tem tapnejo kartico Classic
- Test: `test/features/onboarding/onboarding_style_test.dart`

**Interfaces:**
- Consumes: `VisualStyle` (naloga 1), `RaccoonSprite` (naloga 3), `seasonOf` in `outfitFor` (naloga 4)
- Produces:
  - `OnboardingDraft.style` (`VisualStyle?`, privzeto `null`)
  - `OnboardingController.setStyle(VisualStyle s)`
  - `finish()` zapiše `style: d.style ?? VisualStyle.classic` (varovalo; zaradi onemogočenega gumba `null` ne pride do sem)
- Kartici:
  - Izgled in velikost dotikalnega območja kot `OptionRow`, z izbranim stanjem (obroba `accent`, ozadje `selectedRow`).
  - Classic ima ikono `Icons.nightlight_outlined`.
  - Fun ima `RaccoonSprite(loop: idle, width: 72, outfit: outfitFor(RaccoonScene.outdoor, seasonOf(today)))`. Ob izbiri se pokliče `play(RaccoonMotion.wave)`.
  - Kartici sta `Semantics(selected: …, button: true)`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('Start is disabled until a style is chosen', (t) async { /* sveža namestitev; FilledButton 'Začni' onPressed == null; tap 'Fun' → omogočen */ });
testWidgets('choosing Fun waves and is saved on finish', (t) async { /* tap Fun → controller.playing == wave; preskoči do konca → 'Pripravljeno' → settings.style == fun */ });
testWidgets('choosing Classic is saved on finish', (t) async { /* … style == classic */ });
testWidgets('last step shows a hopping raccoon only for Fun', (t) async { /* Fun: RaccoonSprite na zadnjem koraku; ob 'Pripravljeno' play(hop); Classic: ni RaccoonSprite */ });
```

- [ ] **Step 2: Run and confirm failure.** Ukaz: `/Users/alex/flutter/bin/flutter test test/features/onboarding`. Pričakovano: novi testi FAIL.
- [ ] **Step 3: Implement.** Posodobi obstoječe teste čarovnika, da najprej izberejo Classic.
- [ ] **Step 4: Run** `/Users/alex/flutter/bin/flutter test`, `/Users/alex/flutter/bin/flutter analyze` in `bash tool/check_privacy.sh --skip-build`. Pričakovano: vse zeleno.
- [ ] **Step 5: Commit** `feat(onboarding): choose Classic or Fun on the first step`

---

## Po zadnji nalogi (nadzornik)

- Ukazi: `/Users/alex/flutter/bin/flutter test`, `/Users/alex/flutter/bin/flutter analyze` in `bash tool/check_privacy.sh` (polno, z release gradnjo).
- Ročni ogled na Android emulatorju (`Medium_Phone_API_37.0`): Fun Danes pozimi, dotiki, kepa, zamuda, »zmanjšaj gibanje«, svetla tema. Posnetki zaslona v poročilo uporabnici.
- Posodobi `docs/seje.md`:
  - vrstica seje Z;
  - »Stanje po seji Z«;
  - »Kje se koda razlikuje od načrta Z«;
  - odprto za naslednje seje: pomlad, poletje, jesen, prazniki, zvoki, rakunček v listu, koledarju in praznih stanjih.
- Push veje `plan-0Z`.
