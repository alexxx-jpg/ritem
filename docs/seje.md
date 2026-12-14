# Ritem — razdelitev dela na seje (sproti)

Vsaka seja začne brez spomina na prejšnje. Vse, kar potrebuje, je v repozitoriju:
zasnova `docs/superpowers/specs/2026-12-09-ritem-design.md`, načrti v `docs/superpowers/plans/`
in ta datoteka. Načrt za naslednji del se napiše **šele, ko je prejšnji izveden** — na podlagi
dejanske kode, ne predvidevanj. Ob koncu vsake seje: commit, push in posodobi tabelo spodaj.

## Stanje

| # | Seja | Kje | Stanje |
|---|---|---|---|
| 1 | Temelji (načrt že napisan) — izvedi | Mac | ✅ končano 10. 12. 2026 (veja `plan-01`, ni še združena v `main`) |
| 2 | Koledar + Vpogledi — napiši načrt, izvedi | Mac | ✅ končano 10. 12. 2026 (veja `plan-02` iz `plan-01`, ni še združena v `main`) |
| 3 | Nastavitve, opomniki, zaklep — napiši načrt, izvedi | Mac | ✅ končano 13. 12. 2026 (veja `plan-03` iz `plan-02`, ni še združena v `main`) |
| Z | Zabavni slog z rakunčkom (izbirno) — zasnova, načrt, izvedi | Mac | ✅ končano 14. 12. 2026 (veja `plan-0Z` iz `plan-03`, ni še združena v `main`) |
| N | Gumbi in »Moji nasveti« (Zabaven) — zasnova, načrt, izvedi | Mac | ✅ končano 14. 12. 2026 (veja `plan-0N` iz `plan-0Z`, ni še združena v `main`) |
| 4 | Izvoz/uvoz, PDF, izbris podatkov — napiši načrt, izvedi | **Mac** | ⏳ naslednja |
| 5 | Plus + priprava objave — napiši načrt, izvedi | Mac | čaka na 4 in P |
| P | Pravna besedila in besedila za trgovine | oblak ali Mac | kadarkoli, vzporedno |

Obseg posamezne seje je opisan v načrtu 1, sekcija »Zaporedje načrtov«.

---

## Seja 1 — izvedi načrt 1 (na Macu)

```
Izvedi načrt docs/superpowers/plans/2026-12-09-ritem-01-temelji.md z veščino
superpowers:subagent-driven-development. Zasnova: docs/superpowers/specs/2026-12-09-ritem-design.md.
Delaj na veji plan-01. Po vsaki nalogi commit. Na koncu zaženi flutter test,
bash tool/check_privacy.sh in integracijski test iz naloge 11 na iOS simulatorju
in Android emulatorju. Nato v docs/seje.md posodobi stanje in pod »Zapiski za naslednjo sejo«
zapiši, kje se je koda razlikovala od načrta. Push.
```

## Seje 2–5 — napiši načrt N in ga izvedi (na Macu)

```
Smo pri seji N v docs/seje.md. Preberi zasnovo docs/superpowers/specs/2026-12-09-ritem-design.md,
načrt 1 (sekcija »Zaporedje načrtov« za obseg seje N), »Zapiske za naslednjo sejo« v
docs/seje.md in obstoječo kodo v lib/. Preveri, da je flutter test zelen.
Z veščino superpowers:writing-plans napiši docs/superpowers/plans/2026-12-09-ritem-0N-<ime>.md,
pri čemer uporabljaš dejanska imena in tipe iz kode. Pokaži mi načrt v pregled.
Po moji potrditvi ga izvedi s superpowers:subagent-driven-development na veji plan-0N.
Na koncu flutter test, bash tool/check_privacy.sh, posodobi docs/seje.md, push.
```

## Seja P — pravna besedila in besedila za trgovine

```
Na podlagi docs/superpowers/specs/2026-12-09-ritem-design.md (§3a, §4, §5.1, §8.1 Zasebnost)
pripravi v docs/legal/:
- politika-zasebnosti.sl.md in privacy-policy.en.md (nič se ne zbira, vse je na napravi,
  izvoz v rokah uporabnice, nakup prek trgovine, kontakt kot nadomestno polje)
- izjava-o-omejitvi-odgovornosti.sl.md / disclaimer.en.md
- trgovine.md: App Store »Data Not Collected«, Google Play Data safety, Health apps
  declaration, izvozno šifriranje v App Store Connect, starostna ocena (13+),
  opis aplikacije SL/EN brez medicinskih trditev
- docs/legal/index.html: statična stran za GitHub Pages brez sledilnikov in zunanjih virov.
Ni pravni nasvet; na vrhu vsake datoteke označi, kaj mora preveriti človek. Trenutne
zahteve Apple/Google preveri na spletu. Posodobi docs/seje.md, commit in push.
```

---

## Zapiski za naslednjo sejo

### Stanje po seji 1 (10. 12. 2026)

- Veja `plan-01`: vseh 11 nalog načrta 1 + popravki končnega pregleda. **Ni združena v `main`** —
  pred sejo 2 jo preglej in združi (ali začni `plan-02` iz `plan-01`).
- `flutter test`: 135/135 zelenih. `flutter analyze`: brez opozoril. `bash tool/check_privacy.sh`
  (polna release gradnja): OK. Integracijski test `integration_test/device_checks_test.dart`:
  zelen na iOS simulatorju (iPhone 18 Pro, iOS 27.2) in Android emulatorju (API 37).
- Ročni kontrolni seznam: `docs/checklists/plan-01-device-checks.md` — štiri točke čakajo na
  uporabnico (letalski način skozi cel tok, Xcode Network, ohranitev podatkov ob ponovnem zagonu,
  največja pisava). Svetlega načina zaenkrat ni mogoče vklopiti (privzeto `ThemePref.dark`,
  nastavitve pridejo v načrtu 3).

### Kje se koda razlikuje od načrta 1

- **Flutter 3.50:** `package:flutter/material.dart` je opuščen; povsod se uvaža
  `package:material_ui/material_ui.dart` (tudi `GlobalMaterialLocalizations` pride od tam).
  Generirane l10n datoteke so v `lib/l10n/`, commitane in izključene iz `flutter analyze`.
- **SQLCipher:** `sqlcipher_flutter_libs` je EOL. Uporablja se sqlite3 v3 build hook:
  v `pubspec.yaml` `hooks: user_defines: sqlite3: source: sqlcipher`. Na Androidu se poveže
  OpenSSL — **njegova licenca mora na zaslon licenc** (načrt 3/5). Drift dokumentacija zdaj
  priporoča SQLite3MultipleCiphers (`sqlite3mc`); ostali smo pri SQLCipher zaradi zasnove.
- `LogCategory` ima polje **`options`** namesto `values` (Dart prepoveduje člana `values` v enumu).
  ARB ključi `val_<kategorija>_<option>`; pomožni `categoryLabel` / `valueLabel` v `lib/l10n/labels.dart`.
- `Period` in `UserSettings` imata vrednostno `==`; `copyWith` z »sentinel« vzorcem, da lahko
  nastavi `null`. Privzete kategorije v `const UserSettings()` so const množica (test preverja
  enakost z `defaultCategoriesFor(tracking)`).
- `PeriodRepository.endPeriod(id, day, {required Day today})` — dodan parameter `today`
  (zavrne konec v prihodnosti). Prekrivanje se računa z `effectiveEnd`/`coversDay` iz
  `lib/core/prediction/predictor.dart` (en vir pravila 14 dni za odprte menstruacije).
- `computeStatus`: `daysSinceLastStart` je izpolnjen za vsa stanja razen `NoData` (UI ga kaže samo
  v perimenopavzi). Način **po porodu brez kakršnih koli menstruacij** vrne `PostpartumWaiting`
  (ne `NoData`), skladno z zasnovo §8.1. Na dan napovedi Danes pokaže »Menstruacija je
  pričakovana danes« (ne »čez 0 dni«).
- »Menstruacija se je končala« nastavi `end = danes`; danes ostane zadnji dan menstruacije
  (pravilo 4), zato naslov po pritisku še kaže »N. dan menstruacije«. Ponovni »se je začela«
  isti dan da sporočilo o prekrivanju. Če to moti, odloči v načrtu 2/3.
- **Čarovnik:** če uporabnica izbere samo začetek in je `začetek + dolžina − 1` pred danes, se
  menstruacija shrani zaprta (`end = začetek + periodLength − 1`), sicer ostane odprta. `finish()`
  zapiše menstruacijo in nastavitve v eni transakciji. Dodan gumb nazaj (in sistemski nazaj).
  Pri »Po porodu« + »Ne« se korak 5 preskoči, datum poroda gre v `birthDate`.
- Vrstni red izvedbe: naloga 9 (Danes) pred nalogo 8 (čarovnik), ker testi čarovnika preverjajo
  zaslon Danes.
- Testni pomočnik: `test/helpers.dart` → `pumpTestApp(t, {settings, periods, now})` vrne
  `TestHarness` (db, settings, periods, logs, clock, today). Po pisanju v bazo pokliči
  `settle(t)` (drift tokovi potrebujejo pravi async); sejanje/zapiranje baze prek `t.runAsync`.
- `check_privacy.sh` preverja prepovedane pakete v **runtime** grafu (`flutter pub deps --no-dev`),
  ne v `pubspec.lock`. `minSdk` = Flutterjev privzeti (24), ne 23.
- Manrope: statične uteži 400/500/600/700 so izdelane iz spremenljive pisave (fontTools).
- Dodano izven načrta: `/splash` in `/error` poti v routerju, `StartupErrorApp` (miren zaslon, če
  se baza ne odpre — podatki se ne brišejo), `lib/core/widgets/category_chip.dart`,
  `lib/l10n/date_format.dart` (sl `EEEE, d. MMMM`, en `EEEE, MMMM d`), `fake_async` (dev).
- Slovenski izrazi, ki jih je izbral graditelj, so v ARB; »Vročinski oblivi« po zasnovi.

### Stanje po seji 2 (10. 12. 2026)

- Načrt: `docs/superpowers/plans/2026-12-10-ritem-02-koledar-vpogledi.md` (7 nalog + popravki
  končnega pregleda). Veja `plan-02` (izhaja iz `plan-01`). **Nobena veja še ni v `main`.**
- `flutter test`: 203/203 zelenih. `flutter analyze`: brez opozoril. `check_privacy.sh`: OK.
- Na željo uporabnice dodana diskretna oznaka **spolnega odnosa** v koledarju (obrobljen
  kvadratek, samo če je kategorija »Spolnost« vklopljena; brez razlikovanja z/brez zaščite).
- Ročno na napravi še ni preverjeno: koledar v temnem načinu z največjo pisavo, urejanje čez mejo
  meseca, vpogledi z več cikli.

### Kje se koda razlikuje od načrta 2

- `periodsFromDays`: niz ostane odprt samo, če se konča danes **in** se je začel pred manj kot
  14 dnevi **in** (vsebuje obstoječi sveži odprti začetek **ali** danes ni bila nobena menstruacija
  izrecno zaključena — parameter `openRunEndingToday`). Tako urejanje »do danes« da tekočo
  menstruacijo kot gumb na Danes, »končala« danes pa se ne odpre znova.
- Log list: »Označi kot začetek« se ne pokaže, če je prejšnji dan že menstruacija (nadaljevanje),
  sicer bi nastala sosednja menstruacija in zamaknila napovedi.
- Urejanje v koledarju: osnutek si zapomni menstruacije in »danes« ob začetku. Če so se medtem
  menstruacije spremenile (npr. na zavihku Danes), Shrani ne zapiše ničesar in pokaže
  »Menstruacije so se medtem spremenile. Uredi jih znova.« (`calEditStale`). Shrani brez sprememb
  ne piše v bazo. Gumb za urejanje se pokaže šele, ko so menstruacije naložene.
- Opozorilo o plodnih dneh: skupno `showFertileDisclaimerOnce` (`lib/features/disclaimer/`),
  straža »v teku« v providerju, list na korenskem navigatorju (prekrije zavihke), ne načrtuje se,
  ko zavihek ni viden (`TickerMode`).
- Koledar ob napaki baze pokaže `errLoad` (ne prazen mesec). Nov `LogRepository.watchDaysWithCategory`.
- Oznake: plodna okna za vse tri napovedane cikle (tabela v načrtu je izpustila tretjega).
- Vpogledi: stolpec izstopajočega cikla je omejen na najdaljši upoštevani cikel (ali 90);
  kratek datum `formatShortDate` (sl `d. M.`, leto samo, če ni letošnje); pri besedilu > 1,5×
  ploščice v enem stolpcu; razdelek zapisov po fazah se skrije, če ni zapisov.
- Riverpod 3: namesto `AutoDisposeNotifier` `Notifier` + `NotifierProvider.autoDispose`.
- Testi: več drift zapisov v enem `t.runAsync` se lahko zatakne — en zapis na `runAsync`, nato
  `settle(t)`. Skupni pomočniki koledarja: `test/features/calendar/calendar_test_utils.dart`
  (`closed`, `done`, `openCalendar`, `tapDay`).

### Stanje po seji 3 (13. 12. 2026)

- Načrt: `docs/superpowers/plans/2026-12-10-ritem-03-nastavitve-opomniki-zaklep.md` (9 nalog +
  popravki končnega pregleda). Veja `plan-03` (iz `plan-02`). **Nobena veja še ni v `main`.**
- `flutter test`: 324/324 zelenih. `flutter analyze`: brez opozoril. `check_privacy.sh`: OK.
- Ročni kontrolni seznam `docs/checklists/plan-03-device-checks.md`: na Android emulatorju preverjen
  zakrit predogled opravil; ostalo (Face ID, prstni odtis, prihod obvestil, ponovni zagon, API ≤ 32
  za `FLAG_SECURE`, iOS pokrov) čaka na napravo.
- Po seji popravljeno: v Vpogledih je bil vijolični del stolpca cikla nevidne višine (0 px).

### Kje se koda razlikuje od načrta 3

- **Novi paketi:** `flutter_local_notifications` 23, `timezone`, `flutter_timezone`, `local_auth` 3
  (+ neposredno `local_auth_android`/`local_auth_darwin` zaradi lokaliziranih besedil pogovora),
  `crypto`. `http` pride prehodno prek `timezone`; `check_privacy.sh` dovoli `http` samo, če ga
  zahteva izključno `timezone` (neposredna odvisnost pade). Vtičnik doda še `VIBRATE`; `INTERNET` ni.
  `compileSdk` = 37 (zahteva vtičnika), core library desugaring vklopljen.
- **Vsa pisanja nastavitev gredo prek `settingsEditorProvider`** (`lib/core/db/settings_editor.dart`):
  zaporedno, vsaka sprememba se uporabi na sveže naloženih nastavitvah (prej so hitri dotiki izgubljali
  spremembe). Izjema: čarovnik (`finish` v transakciji z menstruacijo). Napaka → `errGeneric` SnackBar
  (`lib/features/settings/update_settings.dart`).
- `OptionRow`, `StepperRow` so v `lib/core/widgets/`. `CategoryChip` ima onemogočeno stanje in besedilo
  se lomi (prej preliv pri veliki pisavi). »Kaj beležim« nima čipa za opombe (kot čarovnik).
- Opomniki: besedilo »čez 2 dneva« (pravilna dvojina). Jezik obvestil iz `localeCode` ali sistemskega
  (`lib/l10n/app_locale.dart`). Obvestila `NotificationVisibility.private`. Če časovni pas ni znan:
  `Etc/GMT±N` ali UTC. Ob odklonjenem dovoljenju v čarovniku opomnik ostane vklopljen (telefon ga ne
  prikaže).
- **Zaklep:** PIN (PBKDF2, v izolatu) v `flutter_secure_storage` (`pin_v1`). Zapora po 5 napakah je
  **samo v pomnilniku** (po ponovnem zagonu se ponastavi) — zaklep ščiti vmesnik, podatke ščiti
  šifriranje. Izklop/sprememba PIN-a v nastavitvah zahteva trenutni PIN (pozabljen PIN se ponastavi na
  zaklepnem zaslonu s kodo telefona). Koda telefona se preveri samo ob vklopu: če jo uporabnica pozneje
  odstrani in pozabi PIN, vmesnika ni mogoče odkleniti (podatki ostanejo). Ob `inactive` (ko je zaklep
  vklopljen) LockGate pokaže neprozoren pokrov, da ob vrnitvi ni vidna vsebina; pokrov se pokaže tudi ob
  potegu obvestil/razdeljenem zaslonu. Pogovor za biometrijo je lokaliziran (`authTitle`, `authHint`).
- `MainActivity` je `FlutterFragmentActivity` (AppCompat temi). Predogled opravil: Android 13+
  `setRecentsScreenshotEnabled(false)`, starejši `FLAG_SECURE` (prepreči tudi posnetke zaslona);
  iOS pokrov v `SceneDelegate`. `sl.lproj/InfoPlist.strings` za Face ID.
- Splošne informacije: folikularna/lutealna kartica govorita o »ocenjeni ovulaciji« (pravilo »ocena«).
  Test nad ARB preverja pravila besedil. Licence: SQLCipher (uradni LICENSE.md), OpenSSL, Manrope.

### Stanje po seji Z (14. 12. 2026)

- Zasnova: `docs/superpowers/specs/2026-12-13-ritem-zabava-design.md` (+ posodobljena §4 in §9 glavne
  zasnove). Načrt: `docs/superpowers/plans/2026-12-13-ritem-0Z-zabava.md` (8 nalog + končni popravki).
  Veja `plan-0Z` (iz `plan-03`). **Nobena veja še ni v `main`.**
- `flutter test`: 422/422 zelenih. `flutter analyze`: brez opozoril. `check_privacy.sh` (z gradnjo): OK.
- Na Android emulatorju preverjeno: obstoječa uporabnica po posodobitvi dobi Zabavni slog; dotik glave
  (oblaček), kepa (»zadela si me«), sneg, preklop Klasičen ↔ Zabaven v Nastavitvah.
- Rakunček: Blender skripta `tool/blender/raccoon.py` (Cycles, 32 vzorcev, 15 fps, 440 px WebP z
  alfo), 14 gibov v `assets/raccoon/` (4,2 MB), ploskve za dotik v `manifest.json`. Ponovni izris:
  `/Applications/Blender.app/Contents/MacOS/Blender -b -P tool/blender/raccoon.py -- assets/raccoon`
  (~8,5 min).

### Kje se koda razlikuje od načrta Z

- **Privzeti slog:** konstruktor `UserSettings()` ima `classic` (testi), shranjene nastavitve brez ključa
  `style` pa se naložijo kot `fun` (po posodobitvi Zabavni). Čarovnik zahteva izbiro (Začni onemogočen).
- Ploskve za dotik so v `manifest.json` (ne `hitboxes.json`); vrstni red preverjanja nos, trebuh, rep,
  glava (glava prekriva ostale). Kihanje je izrisano v sličicah nosu.
- Telo in oblačilo (kapa, šal) sta ločena sloja v sredstvih, ob nalaganju se združita v eno sliko na
  sličico; `cacheWidth` je omejen na 440 px; sprite je za `RepaintBoundary`. Gibi se nalagajo sproti
  (ne vnaprej, kot pravi §7 zasnove) zaradi omejitve pomnilnika; mežik ostane v pomnilniku.
- Zgornja vrstica med menstruacijo v Zabavnem: velik »4. dan« nad »menstruacije« (kot odobreni osnutek;
  nova ključa `periodDayAccent`, `periodDaySubtitle`). Če je poudarek na koncu stavka, gre ostanek nad
  njega (»Menstruacija čez« / velik »6 dni«). Dan cikla je viden kot svoja vrstica (»dan cikla 24«,
  obstoječa beseda `cycleDayA11y` — zasnova je imela »24. dan cikla«), razen med menstruacijo.
- homeCozy (menstruacija): dotik izmenično srkne/pomaha z vrstico; homeCalm (zamuda, po porodu, žalost,
  tesnoba): samo srkne, brez oblačka in brez napovedi bralniku.
- Zaznava shranjenega vnosa: primerjava `watchDay(day).first` pred in po listu (samo v Zabavnem).
  Znana omejitev: opomba, natipkana < 500 ms pred zaprtjem lista, se shrani prepozno za veselje.
- Oblaček besedila je omejen na 1,5× velikost pisave (celotno besedilo vseeno prebere bralnik).
- V Nastavitvah imata možnosti podnaslova »Miren videz« / »Z rakunčkom«.
- Zabavni Danes nastavi svetle ikone statusne vrstice (temna scena).

### Stanje po seji N (14. 12. 2026)

- Zasnova: `docs/superpowers/specs/2026-12-14-ritem-nasveti-design.md`. Načrt:
  `docs/superpowers/plans/2026-12-14-ritem-0N-nasveti.md` (6 nalog + končni popravki). Veja `plan-0N`
  (iz `plan-0Z`). **Nobena veja še ni v `main`.**
- `flutter test`: 495/495 zelenih. `flutter analyze`: brez opozoril. `check_privacy.sh` (z gradnjo): OK.
- Na emulatorju preverjeno: okrogli gumbi, kartice nasvetov, članek, povezava odpre Chrome.
- Vsebina: 31 nasvetov (sl, en) v `assets/tips/`, viri in datum preverjanja v `docs/tips-sources.md`
  (NHS, NIJZ, WHO; ACOG ni dostopen za samodejno branje, zato ni uporabljen).

### Kje se koda razlikuje od načrta N

- `url_launcher` (nova odvisnost) odpre samo zunanji brskalnik; v manifestu `<queries>` za https, brez
  INTERNET. `check_privacy.sh` ima korak [4/4]: URL-ji v `assets/tips/` samo https na nhs.uk, nijz.si,
  who.int, acog.org. Aplikacija pred odprtjem še enkrat preveri domeno (`isAllowedTipUrl`).
- Gumb menstruacije: »Začetek menstruacije« / »Konec menstruacije« (en »Start period« / »End period«);
  bralnik prebere isto. »Spolnost« in »Počutje« sta vidna le, če je kategorija vklopljena; odpreta list
  pomaknjen na kategorijo (`showLogSheet(focus:)`).
- Velika pisava: nad 1,3× so gumbi v mreži 2 × 2, kartice se razširijo do 200 px. Skupni `FittedLabel`
  (`lib/core/widgets/fitted_label.dart`) prepreči lom sredi besede.
- Pravilo mirnega dne je eno: `isCalmState` v `scene_rules.dart` (rakunček in nasveti).
- Mirni nasveti (razpoloženje, tesnoba, po porodu) imajo stavek o takojšnji pomoči, brez telefonskih
  številk (aplikacija je brez omrežja in za več držav). Nasvet o rednem spanju se po porodu ne kaže.
- Opomba »Splošne informacije, ne nadomeščajo nasveta zdravnika.« v `textSecondary` (AA kontrast).
- Angleški nasveti imajo lahko drug vir kot slovenski (isti `id`).

### Odprto za naslednje načrte

- Iz seje 3: opomniki se ne osvežijo ob spremembi časovnega pasu ali sistemskega jezika (dokler se ne
  spremeni kaj drugega); en neuspešen `zonedSchedule` ustavi ostale v istem `sync`; zaslon Opomniki
  ne preveri, ali so obvestila v telefonu dovoljena; ni testa za napake razporejevalnika.
- Iz seje Z: druge letne čase (pomlad/poletje/jesen) **naredimo kot posodobitev pred menjavo letnega
  časa** (pomlad pred 1. 3. 2027; do takrat zima z oblačilom, drugače brez). Še: praznike, zvoke (odloženi), rakunčka v listu za beleženje/koledarju/praznih stanjih. Videz (umetniški
  prehod): zaprte oči berejo kot temne veke, blazina v postelji spominja na krilo, odeja v homeCozy na
  kapuco, kapa ne meče sence na obraz. Manjše: redka dvojna predvajanja giba ob zagonu, predpomnjenje se
  ne ponovi po izklopu »zmanjšaj gibanje«, pri svetli temi in odmaknjeni sceni ostanejo ikone statusne
  vrstice svetle, okno v sobi preveri na napravi.
- Iz seje N: nasveti tudi v slogu Klasičen; teme plodnosti/kontracepcije/spolnosti (zahtevajo posebno
  skrbnost za 13+); nasvet o gibanju za najstnice (vir WHO ga ne navaja jasno); nočno potenje po porodu
  (vir NHS ga ne omenja). Vsebino nasvetov enkrat letno preveri (povezave, datum v `docs/tips-sources.md`).
- Načrt 4: `LockController.runUnguarded` okoli menija za deljenje in izbirnika datotek; ID 4 za
  mesečni opomnik za izvoz (`planReminders`); razdelek »Podatki« v Nastavitvah za izvoz/uvoz/izbris.

#### Starejše

- Iz seje 2 (manjše): povprečna menstruacija v vpogledih šteje tudi privzete konce (pretekli
  začetek dobi `periodLength`); če se shranjevanje »videno« ne posreči, se opozorilo pokaže šele ob
  naslednjem zagonu; Danes ob napaki ne kaže Scaffolda kot Koledar; ni testa za preskok
  opozorila na skritem zavihku.

- ~~Načrt 2: pretekli dan v listu~~ — rešeno v seji 2 (zaprta menstruacija, omejena pred kasnejšo).
- `upsert` ne zapre starih odprtih menstruacij; po povečanju `periodLength` se lahko razpon
  prekrije s kasnejšo. Pri urejanju v koledarju to upoštevaj.
- **Android izguba ključa:** `flutter_secure_storage` ima `resetOnError: true`; ob napaki Keystore
  se ustvari nov ključ, stara baza se ne odpre → `StartupErrorApp`. Pravo pot obnove (začni znova /
  uvozi izvoz) doda načrt 4. Če se odpiranje baze *zatakne* (ne vrže napake), ostane splash.
- Pozdrav (jutro/dan/večer) se ne osveži sam, ko ura preide mejo, dokler se zaslon ne zgradi znova.
- Napake pri branju `todayLogsProvider` / lista se tiho skrijejo (prazen povzetek/list).
- ~~Mesečna mreža z `DateTime.utc`~~ — rešeno v seji 2 (`MonthGrid`, `Day.weekday` …).
- Manjše: DST test je trivialen na UTC strojih; ni testov za `DbKeyStore`, `buildTheme`, pravilo
  »ocena«; `settle()` uporablja fiksno zakasnitev (lahko bi bil nestabilen na obremenjenem CI).
