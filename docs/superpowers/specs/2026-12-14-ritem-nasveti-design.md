# Ritem — gumbi in »Moji nasveti« na zaslonu Danes (slog Zabaven)

Datum: 14. 12. 2026. Nadgradnja zasnove `2026-12-13-ritem-zabava-design.md` (seja Z).
Odobreni osnutek: `.superpowers/brainstorm/5759-1797234000/content/nasveti.html`.

## 1. Namen in zakaj

Spodnji del zaslona Danes v slogu Zabaven je prazen. Uporabnica želi, da je bolj zanimiv in
uporaben, po vzoru ideje iz Flo (»daily insights« in okrogli gumbi za hitro beleženje) — prevzamemo
**samo idejo**; videz, besedila, imena in vsebina so izvirni Ritem.

## 2. Odločeno skupaj z uporabnico

- Pod velikim napisom vrstica **okroglih gumbov** (namesto dveh velikih gumbov v slogu Zabaven):
  »Menstruacija«, »Simptomi«, »Spolnost« (srček), »Počutje«.
- Pod gumbi vrsta **»Moji nasveti · Danes«**: barvne kartice, ki se podrsajo vstran; tap odpre kratek
  članek; na dnu članka »Vir: <ime> ↗« s povezavo, ki se odpre v brskalniku.
- Nasvete napišemo **sami, s svojimi besedami**, na podlagi resničnih člankov uradnih/strokovnih
  virov (člankov ne kopiramo).
- Nasveti se **prilagajajo** fazi cikla in temu, kar je danes zabeleženo (kot Flo).
- Brez kartic z razprodajo, »možnostjo nosečnosti danes« in »tvoje leto«.
- Videz kot v osnutku (uporabnica: »res super«).

## 3. Moje odločitve (uporabnica jih lahko popravi)

- Samo slog **Zabaven**; Klasičen ostane, kot je (lahko pozneje).
- Gumb »Spolnost« je viden **samo, če je kategorija `sex` vklopljena** v »Kaj beležim« (najstnica, ki
  tega ne beleži, ga ne vidi). »Počutje« viden, če je vklopljen `mood`; »Simptomi« vedno.
  Če so vidni le trije/dva, se enakomerno razporedijo.
- Gumbi odprejo obstoječi `LogSheet` za danes; »Spolnost« in »Počutje« ga odpreta **pomaknjenega na
  to kategorijo** (nov neobvezen parameter `focus`). »Menstruacija« = obstoječe dejanje
  začela/končala (enako vedenje in onemogočeno stanje kot zdaj). Veselje rakunčka po shranjenem vnosu
  ostane.
- Vsebina je **priložena** v aplikaciji (`assets/tips/tips_sl.json`, `tips_en.json`), aplikacija se ne
  povezuje na splet. Povezava do vira se odpre v zunanjem brskalniku s paketom `url_launcher`
  (ne doda dovoljenja INTERNET).
- Viri samo: **NHS** (nhs.uk), **NIJZ** (nijz.si), **WHO** (who.int), **ACOG** (acog.org). Vsak URL
  pred vključitvijo preverimo, da obstaja in govori o temi. `check_privacy.sh` dobi pravilo: URL-ji v
  `assets/tips/` so dovoljeni samo `https://` na teh domenah; v `lib/` ostane prepoved URL-jev.
- Začetni nabor: **~30 nasvetov** (sl in en, isti `id`). Teme: krči, glavobol, utrujenost/železo,
  spanje, gibanje, prehrana in napihnjenost, PMS, razpoloženje, koža, izcedek (splošno), vročinski
  oblivi in nočno potenje (perimenopavza), po porodu (počitek, prva menstruacija po porodu), ko
  menstruacija zamuja (splošno, nežno), menstrualni pripomočki in higiena, kdaj k zdravniku.
- **Brez** nasvetov o plodnosti, kontracepciji, spolnosti in nosečnosti v tej različici (občutljivo za
  13+; zahteva posebno skrbnost) — ne-cilj.
- Izbor za danes: največ **4 kartice**. Najprej nasveti za danes zabeležene simptome/počutje, nato za
  fazo/stanje (menstruacija, folikularna, okoli ovulacije — samo splošno o počutju, lutealna, zamuda,
  po porodu, perimenopavza), nato splošni. Znotraj skupine se vrstni red vrti **po dnevu** (isti dan
  isti izbor; jutri drugačen). V mirnih stanjih (zamuda, po porodu, žalost/tesnoba) samo nežne teme.
- Članek: naslov, oznaka (npr. »Lutealna faza · 1 min branja«), 1–3 odstavki, neobvezen seznam,
  opomba »Če te težave močno ovirajo pri vsakdanu, se posvetuj z zdravnikom.« (kjer smiselno), vir.
  Pod vsemi članki drobno: »Splošne informacije, ne nadomeščajo nasveta zdravnika.«
- Kartice: 4 barve iz palete (koralna svetla, turkizna svetla, gorčična svetla, sivkasta), preprosta
  ilustracija iz oblik (narisana v kodi, brez slik), temno besedilo — kontrast AA.

## 4. Cilji

- Zaslon Danes v slogu Zabaven je poln in uporaben do dna, brez pritiska.
- Hitro beleženje z enim tapom.
- Zanesljivi, kratki, prijazni nasveti s preverljivim virom.

## 5. Kako deluje

### 5.1 Gumbi

Krog 58 px (dotik ≥ 48 px), oznaka pod njim (≥ 12 sp, lomi se pri veliki pisavi). »Menstruacija«
koralna polna, ostali svetli z ikono. Bralnik: gumb z oznako. Pri onemogočenem dejanju (med
shranjevanjem) je gumb onemogočen.

### 5.2 Nasveti

- Naslov razdelka »Moji nasveti · Danes« / »My tips · Today«.
- Vodoravni seznam, kartica 118 × ≥150 px (raste z veliko pisavo), naslov kartice in drobno ime vira.
- Tap (ali bralnik) odpre spodnji list s člankom. Povezava je gumb »Vir: NHS – … ↗«; ob napaki
  (ni brskalnika) SnackBar »Povezave ni bilo mogoče odpreti«.
- Jezik vsebine sledi jeziku aplikacije.
- Ob polnoči (novi dan) in po shranjenem vnosu se izbor osveži.

### 5.3 Podatki nasveta

`id`, `title`, `tag` (kratka oznaka), `paragraphs[]`, `bullets[]`, `seeDoctor` (bool),
`source {name, title, url}`, `topics[]` (npr. `cramps`, `headache`, `sleep`), `when[]` (npr.
`inPeriod`, `follicular`, `ovulation`, `luteal`, `late`, `postpartum`, `perimenopause`, `any`),
`calm` (bool: primeren za mirna stanja), `color` (0–3), `icon` (ime oblike). Test preveri: vsak `id`
v obeh jezikih, vsi URL-ji https na dovoljenih domenah, pravila besedil (brez »!«, brez prepovedanih
fraz), vsak `topic` iz znanega nabora.

## 6. Pristopi

1. **Priložena vsebina + zunanja povezava (izbrano)** — deluje brez interneta, zasebno, preverljivo.
2. Prenos člankov s spleta — zavrnjeno: krši »brez omrežja«.
3. Brez virov, samo naša besedila — zavrnjeno: uporabnica želi vir; vir gradi zaupanje.

## 6a. Ne-cilji

Klasičen slog; plodnost, kontracepcija, spolnost, nosečnost kot teme; shranjevanje priljubljenih;
obvestila z nasveti; več kot ~30 nasvetov.

## 7. Anti-cilji

- Kopirano besedilo iz člankov ali Flo.
- Medicinska trditev, diagnoza ali obljuba zdravljenja; nasvet, ki krivi ali straši.
- Karkoli o možnosti nosečnosti, razprodaji, nakupu.
- Aplikacija sama karkoli prenese s spleta; povezava brez preverjenega vira.
- Gumb »Spolnost« viden uporabnici, ki tega ne beleži.

## 8. Omejitve

Kot seja Z: WCAG AA, velika pisava 2.0, bralnik zaslona, zmanjšaj gibanje, sl + en, pravila besedil
(test `plural_test.dart`), `check_privacy.sh` zelen.

## 9. Prepuščeno graditelju

Točne oblike ilustracij, ikone gumbov (Material ikone so v redu), razmiki, besedila nasvetov (po
pravilih zgoraj, viri preverjeni).
