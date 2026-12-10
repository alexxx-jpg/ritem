# Ritem — razdelitev dela na seje (sproti)

Vsaka seja začne brez spomina na prejšnje. Vse, kar potrebuje, je v repozitoriju:
zasnova `docs/superpowers/specs/2026-12-09-ritem-design.md`, načrti v `docs/superpowers/plans/`
in ta datoteka. Načrt za naslednji del se napiše **šele, ko je prejšnji izveden** — na podlagi
dejanske kode, ne predvidevanj. Ob koncu vsake seje: commit, push in posodobi tabelo spodaj.

## Stanje

| # | Seja | Kje | Stanje |
|---|---|---|---|
| 1 | Temelji (načrt že napisan) — izvedi | Mac | ✅ končano 10. 12. 2026 (veja `plan-01`, ni še združena v `main`) |
| 2 | Koledar + Vpogledi — napiši načrt, izvedi | **Mac** | ⏳ naslednja |
| 3 | Nastavitve, opomniki, zaklep — napiši načrt, izvedi | Mac | čaka na 2 |
| 4 | Izvoz/uvoz, PDF, izbris podatkov — napiši načrt, izvedi | Mac | čaka na 3 |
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

### Odprto za naslednje načrte

- **Načrt 2 (koledar, pretekli dnevi):** `showLogSheet(context, day)` je bil doslej klican samo za
  danes. Za pretekli dan: (a) »Označi kot začetek« ustvari *odprto* menstruacijo, ki se za Danes
  šteje do danes — za pretekle dni verjetno nastavi `end = start + periodLength − 1`; (b) ponudba se
  pokaže tudi, ko bi začetek prekril kasnejšo menstruacijo (pritisk nato vrne napako) — skrij jo.
  Ni testa za list na preteklem dnevu.
- `upsert` ne zapre starih odprtih menstruacij; po povečanju `periodLength` se lahko razpon
  prekrije s kasnejšo. Pri urejanju v koledarju to upoštevaj.
- **Android izguba ključa:** `flutter_secure_storage` ima `resetOnError: true`; ob napaki Keystore
  se ustvari nov ključ, stara baza se ne odpre → `StartupErrorApp`. Pravo pot obnove (začni znova /
  uvozi izvoz) doda načrt 4. Če se odpiranje baze *zatakne* (ne vrže napake), ostane splash.
- Pozdrav (jutro/dan/večer) se ne osveži sam, ko ura preide mejo, dokler se zaslon ne zgradi znova.
- Napake pri branju `todayLogsProvider` / lista se tiho skrijejo (prazen povzetek/list).
- Mesečna mreža v čarovniku računa s `DateTime.utc` (Day nima `weekday`/`daysInMonth`) — ob
  koledarju v načrtu 2 dodaj ta pomožna člana v `Day` in mrežo prestavi nanj (ponovna uporaba).
- Manjše: DST test je trivialen na UTC strojih; ni testov za `DbKeyStore`, `buildTheme`, pravilo
  »ocena«; `settle()` uporablja fiksno zakasnitev (lahko bi bil nestabilen na obremenjenem CI).
