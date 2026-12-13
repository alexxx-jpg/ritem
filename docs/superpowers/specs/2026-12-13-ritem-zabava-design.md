# Ritem — slog »Fun« z rakunčkom: dokument zasnove

Datum: 13. 12. 2026 · Seja Z (veja `plan-0Z` iz `plan-03`)
Nadgrajuje: `docs/superpowers/specs/2026-12-09-ritem-design.md` (§4 in §9 sta posodobljena skupaj s tem dokumentom)

---

## 1. Namen in zakaj

Ritem po sejah 1–3 deluje, a je **preveč miren in resen**. Uporabnica želi, da je aplikacija **zraven tudi zabavna**: živahna in igriva, da se jo prijetno odpre. Za zgled je pokazala glavni zaslon aplikacije Flo:
- živa scena z globino;
- velik lik v sezonski opravi, ki ga lahko poklikaš;
- pas s tednom na vrhu;
- velik napis stanja.

**Od Flo vzamemo samo ta občutek.** Lik, scena, barve, postavitev, besedila in imena so izvirno »Ritem«.

Dodatni zgled za interakcijo je figurica tipa »Talking Tom«: lik, ki se na dotike različnih delov telesa odzove na več smešnih načinov. Tudi tu vzamemo samo idejo in ne videza ali gibov.

**Uspeh:** uporabnica, ki izbere Fun, rakunčka rada poklika in se vrača. Hkrati nihče ne izgubi zaupanja, informacij ali diskretnosti, ki jih ima Classic.

## 2. Odločeno skupaj z uporabnico

1. **Izbira sloga na začetku:** prvi korak čarovnika ponudi dva sloga, **Classic** (»Mirna noč«, kot je zdaj) in **Fun**. Slog se lahko kadarkoli spremeni v nastavitvah. Ločeno stikalo za »mirnejši videz« ni potrebno, ker je to Classic.
2. **Lik je rakunček.** Ima sivo dlako, temno masko okoli oči, velike svetleče oči s sijem, rožnata lička, svetel smrček z ustki v obliki »w«, rožnata ušesa in progast rep. Pozimi nosi koralno pleteno kapo z rumeno obrobo in belim cofom ter turkizen pleten šal. Je »res lušten«.
3. **Lik je 3D iz Blenderja**, ne ploska risba. Na zaslonu je razmeroma majhen, da drobne napake modela niso opazne. Potrjena velikost je približno 145 logičnih px širine pri zaslonu, širokem 300 px (glej osnutek `ploski-ali-3d-v5.html`).
4. **Dotiki kot pri figurici:** glava, nos, trebušček in rep se vsak odzovejo drugače. Pozimi lahko vanj vržeš kepo. Ko zabeležiš dan, se razveseli.
5. **Lik ne ponavlja glasu in ne uporablja mikrofona.**
6. **Mirni dnevi:** ko menstruacija zamuja in v načinu »po porodu« je rakunček **doma v postelji**: pod odejo, s spalno kapo in skodelico čaja. Ne govori in ne poskakuje. Na dotik samo srkne čaj.
7. **Scena:** živa slovenska zimska noč s hribi, kozolcem, snegom, ki pada, in luno. Pas s tednom je na vrhu scene.
8. **Tehnična pot:** rakunček je izrisan vnaprej v Blenderju kot zaporedja slik, sceno pa nariše koda (glej §6).

## 3. Moje odločitve (uporabnica jih lahko popravi)

- **Dnevi menstruacije:** rakunček je **doma na toplem**, s termoforjem in čajem. Je buden in včasih kaj reče, za razliko od mirnih dni.
- **Fun je brezplačen** za vse in ni del Plusa.
- **Novi in obstoječi uporabniki** *(odločila uporabnica)*: novi izberejo slog v čarovniku. Kdor po posodobitvi slog še nima shranjenega (namestitve iz sej 1–3), dobi **Fun**; Classic izbere v nastavitvah. (Aplikacija še ni objavljena, zato to zadeva le preizkusne telefone.)
- **»Zmanjšaj gibanje«:** Fun upošteva sistemsko nastavitev `MediaQuery.disableAnimations`. Rakunček in scena takrat mirujeta, sneg ne pada, oblački z besedilom pa se še vedno pokažejo.
- **Zvoki so v tej seji izpuščeni.** Dogovorjeni so bili kot izbirni in privzeto izklopljeni. Vsak predvajalnik zvoka je nova odvisnost z lastnimi dovoljenji, zato pridejo v ločeni seji, ko se preveri, da ne doda omrežja.
- **Kje se Fun v tej seji pojavi:**
  - na zaslonu Danes;
  - v prvem koraku čarovnika, kjer rakunček pomaha na kartici Fun;
  - na zadnjem koraku čarovnika, kjer poskoči ob »Pripravljeno«.
- **Kje se Fun v tej seji ne pojavi:**
  - v koledarju, vpogledih in nastavitvah;
  - v listu za beleženje;
  - v obvestilih;
  - na zaklepnem zaslonu in v pokrovu predogleda opravil;
  - v PDF-ju;
  - v opozorilu o oceni plodnih dni.

  Ti zasloni ostanejo kot v Classic, z isto paleto barv.

## 4. Cilji

1. Zaslon Danes v slogu Fun z živo sceno, rakunčkom, pasom s tednom in velikim stanjem. **Vse informacije in dejanja iz Classic ostanejo dosegljivi.**
2. Izbira sloga v čarovniku (korak 1) in v Nastavitvah → Videz.
3. Rakunček s potrjenim videzom, ki diha in mežika, ter se odzove na dotike (glava, nos, trebušček, rep), kepo in shranjen zapis dneva.
4. Stanja rakunčka glede na letni čas, fazo in posebna stanja (§5.3).
5. Dostopnost:
   - kontrast WCAG AA za vse besedilo;
   - pri veliki pisavi se nič ne odreže;
   - bralnik zaslona prebere vse informacije zaslona Danes;
   - rakunček ima smiselno oznako in dejanje.
6. Brez omrežja: vsa sredstva so priložena, `bash tool/check_privacy.sh` ostane zelen.

## 5. Kako deluje

### 5.1 Nastavitev sloga

- `UserSettings` dobi novo polje `style` z naštevnim tipom `VisualStyle { classic, fun }`. Privzeta vrednost (tudi za shranjene nastavitve brez tega polja) je `fun`; čarovnik pa slog vedno zahteva izrecno (nobena kartica ni vnaprej izbrana). Shranjuje se kot ostale nastavitve, pisanje gre prek `settingsEditorProvider`.
- **Nastavitve → Videz** (`appearance_language.dart`): nova vrstica »Slog« z izbiro Classic / Fun (`showChoiceSheet`, kot pri temi). Opis vrstice: Classic »miren videz«, Fun »z rakunčkom«.
- Slog Fun deluje v temni in svetli temi. Scena je vedno nočna oziroma večerna paleta (glej §5.4), zato je v svetli temi scena temna kartica na svetlem ozadju.

### 5.2 Čarovnik

- **Korak 1 (dobrodošlica):** pod obstoječim besedilom sta dve veliki izbirni kartici.
  - **Classic:** ikona lune in kratek opis.
  - **Fun:** mala slika rakunčka, ki ob izbiri pomaha, in kratek opis. Oprava sledi mesecu kot na Danes (pozimi kapa in šal).
  - Kartici se obnašata kot ostale izbirne vrstice čarovnika: obroba `#E58F7B` in ozadje `selectedRow`, kadar sta izbrani.
  - Nobena ni vnaprej izbrana. »Začni« je onemogočen, dokler uporabnica ne izbere.
  - Izbira se shrani skupaj z ostalimi podatki čarovnika ob »Pripravljeno« (obstoječi `finish`).
  - Izbira velja v čarovniku takoj (rakunček na zadnjem koraku), v `UserSettings` pa se zapiše šele ob `finish`.
- **Zadnji korak:** v slogu Fun se nad gumbom »Pripravljeno« prikaže mali rakunček, ki ob pritisku poskoči.
- Ostali koraki čarovnika so v obeh slogih enaki.

### 5.3 Zaslon Danes v slogu Fun

**Postavitev** (od zgoraj navzdol):

```
┌ scena (≈ 45 % višine, vsaj 300 px) ───────────────┐
│  P   T   S   Č   P   S   N      ← pas s tednom    │
│ [7] [8] [9] [10][11][12][13]                       │
│                     ☾                              │
│          (rakunček v sceni)       kozolec          │
│     ❄ (gumb kepa, samo pozimi)                     │
└────────────────────────────────────────────────────┘
        nedelja, 13. december · Dober večer, Ana
                    4. dan                 ← velik, koralna
                 menstruacije              ← podnapis
              [ Lutealna faza ]            ← čip (kot Classic)
  (perimenopavza: N dni od zadnje · zanositev: izjava o oceni)
  ┌──────────────── Zabeleži dan ────────────────┐
  ┌──────────── Menstruacija se je začela ───────┐
                 povzetek današnjih zapisov
```

- **Stanje (velik napis):** uporabi isti `describeStatus`, kot ga ima Classic. Številka ali poudarjeni del (`accentPart`) je velik (≈ 28 px, koralna), ostalo je podnapis. Kjer `accentPart` ni, se celoten `headline` prikaže v velikosti ≈ 20 px. Krog cikla v Fun ni prikazan, zato dan cikla ostane v napisu in v oznaki za bralnik zaslona: »N. dan cikla«, če ni že v `headline`.
- **Pas s tednom:**
  - Prikazuje tekoči teden, od ponedeljka do nedelje, glede na `todayProvider`. Uporablja `Day` in obstoječe oznake dni iz `MonthGrid`.
  - Pretekli in današnji dnevi menstruacije: koralna obroba (2 px). Napovedani dnevi menstruacije: črtkana ali utišana koralna obroba. Danes: svetla zapolnjena ploščica s temno številko.
  - **Ocena plodnih dni v pasu ni prikazana**, da ostane diskretno in brez namigov.
  - Dotik preteklega ali današnjega dne odpre `showLogSheet` za ta dan. Prihodnji dnevi se ne odzovejo.
  - Za bralnik zaslona ima vsak dan oznako, ki vsebuje datum in stanje, na primer »petek, 11. december, menstruacija«.
- **Gumbi in povzetek** so enaki kot v Classic: isti `_openLog`, `_startPeriod`, `_endPeriod`, isti `_guard` in iste napake. Enaka sta tudi prikaz opozorila o oceni plodnih dni in logika »videno«.

**Izbira prizora rakunčka** (čista funkcija, testirana):

| Stanje | Prizor | Govori? | Dotiki |
|---|---|---|---|
| `Late`, `PostpartumWaiting` | **doma, mirno** (postelja, spalna kapa, čaj, priprte oči) | ne | samo srk čaja |
| zapis danes: razpoloženje `sad` ali `anxious` | doma, mirno | ne | samo srk čaja |
| `InPeriod` | **doma, na toplem** (odeja, termofor, čaj, buden) | da, umirjeni stavki | srk, pomah |
| vse ostalo (`Upcoming`, `PredictionsOff`, `NoData`) | **zunaj** (sezonski prizor) | da | vsi dotiki in kepa |

Ob stanju `Upcoming` z oceno ovulacije rakunček ne pokaže ničesar posebnega.

**Letni čas** (po mesecu iz `todayProvider`):
- **Zima (december–februar):** zunanji prizor je zimska noč s snegom in kozolcem. Rakunček ima kapo in šal, gumb kepa je viden.
- **Ostali meseci (v tej seji):** zunanji prizor je nevtralna noč na hribih, brez snega, rakunček je brez kape in šala, kepe ni. Pomlad, poletje, jesen in prazniki pridejo v kasnejših sejah.
- **Doma:** soba je enaka vse leto, pozimi okno kaže sneg.

**Ura** (iz `clockProvider`): nebo ima štiri tone, za jutro, dan, večer in noč, a **vsi štirje so temni** (*moja odločitev*: le rahel premik odtenka, npr. jutro `#3A3166`, dan `#34407A`, večer `#2B2650`, noč `#211D38`), da pas s tednom in oblački vedno dosežejo kontrast AA brez dodatne podlage. Zvezde in luna se pokažejo samo zvečer in ponoči.

**Dotiki in odzivi** (samo zunaj in doma-na-toplem, glej tabelo):

| Dotik | Gib | Primer stavka |
|---|---|---|
| glava | migne z ušesi, cof poskoči | »hihi, kapa mi bo zdrsnila« |
| nos | kihne, iz nosu puhne oblaček | »nos je mrzel« |
| trebušček | se zahihita in zdrgeta | »žgečka« |
| rep | zamahne z repom | »moj rep, moja pravila« |
| kepa (gumb ❄) | kepa prileti, rakunček poskoči | »zadela si me« |
| shranjen zapis dneva | poskoči od veselja | »zabeleženo« |

- **Stavki:** vsak dotik ima 3–4 stavke v slovenščini in angleščini (ARB), izbrane naključno, brez zaporednega ponavljanja istega stavka. Veljajo vsa obstoječa pravila besedil:
  - brez »!«;
  - nič o plodnosti, ovulaciji ali nosečnosti, nič medicinskega, nič o hujšanju ali telesu;
  - nič, kar bi krivilo (»spet nisi …«).
- **Doma na toplem** uporablja svoj nabor umirjenih stavkov, na primer »danes si privošči kaj toplega« ali »odeja in čaj, to je načrt«.
- **Oblaček** se pokaže nad rakunčkom za ≈ 1,8 s.
- **Gibi se ne prekrivajo.** Nov dotik med gibom prekine trenutni gib in začne novega.
- **Odziv na shranjen zapis v mirnih prizorih** *(moja odločitev)*: doma, mirno → `bedSip` brez stavka; doma, na toplem → `cozySip` in umirjen stavek (»zabeleženo«). Poskoka v teh prizorih ni nikoli.
- **Način življenja** *(moja odločitev)*: prizor je odvisen samo od `CycleStatus` in današnjega razpoloženja, ne od `LifeMode`. Pri »poskušam zanositi« in »perimenopavza« se rakunček vede po tabeli; ker stavki nikoli ne govorijo o plodnosti ali telesu, poseben nabor ni potreben. »Po porodu« pokrije stanje `PostpartumWaiting`; ko se menstruacija vrne, velja običajna tabela.
- **»Shranjen zapis dneva«** pomeni, da se je zaprl `showLogSheet`, odprt z zaslona Danes, in da je bil za ta dan med odprtjem shranjen vsaj en vnos. Zaprt list brez sprememb ne sproži odziva.
- **Bralnik zaslona:**
  - Rakunček ima oznako »Rakunček« in dejanje »Pobožaj«, ki sproži odziv glave.
  - Stavek iz oblačka se prebere kot obvestilo (`SemanticsService.announce` ali `liveRegion`).
  - Gumb kepa ima oznako »Vrzi kepo«.
  - Scena (hribi, sneg, luna) je okrasna in skrita bralniku zaslona.

### 5.4 Barve sloga Fun

- Osnova je paleta Mirne noči (§9 osnovne zasnove).
- Dodane so barve scene: nebo `#2B2650`, hribi `#3E3670`, sneg `#EDE8F5`, kozolec `#7C6FA8` in `#5C5190`.
- Dodane so barve oprave: turkizna `#45B5AA`, gorčična `#F2B84B`, koralna kapa.
- **Nebo** sme imeti preliv med tonoma za uro dneva.
- **Ostalo je enako kot v Classic:** besedilo pod sceno, gumbi in čip uporabljajo obstoječe `RitemColors`.
- **Svetla tema:** scena ostane temna kartica z zaobljenimi spodnjimi robovi. Besedilo pod njo uporablja barve svetle teme.

## 6. Pristopi (pregledano skupaj, izbran 1)

1. **Izbrano: rakunček je vnaprej izrisan v Blenderju, sceno nariše koda.**
   - Blender izriše vsak gib kot kratko zaporedje slik s prozornim ozadjem. Aplikacija jih predvaja kot risanko.
   - Opravo (kapa, šal) in telo izriše kot ločeni plasti, ki se v aplikaciji zložita. Isti gibi tako veljajo z opravo ali brez nje in za vse prihodnje oprave.
   - Sceno (nebo, hribi, sneg, kozolec, soba, svetilka, okno, lučke) nariše `CustomPainter`.
   - Prednosti: brez novih knjižnic, zanesljivo na vseh telefonih, brez omrežja.
   - Cena: velikost aplikacije in ponovno izrisovanje za vsak nov gib.
2. **Pravi 3D v telefonu (glTF in Flutter GPU / flutter_scene):** manjša aplikacija in oprave kot zamenljivi deli. Zavrnjeno, ker je v Flutterju še poskusno in je tveganje na cenejših telefonih z Androidom preveliko.
3. **Kratki videoposnetki s prozornim ozadjem:** zavrnjeno, ker je prozornost videa na Androidu in iOS nezanesljiva in nova knjižnica ne prinese prednosti pred prvo potjo.

Ploska risba s kodo je bila prikazana kot primerjava. Uporabnica je izbrala 3D.

## 7. Sredstva rakunčka (Blender)

- **Vir v repozitoriju:** skripta `tool/blender/raccoon.py` (Blender 5.x, brez dodatkov) zgradi model, opravo, luči in kamero ter izriše vse gibe. Ukaz za ponovno izrisovanje je zapisan na vrhu skripte.
  - Izhodiščni model je poskusna skripta iz seje, shranjena kot `tool/blender/raccoon_spike.py`. Graditelj jo očisti: lep stik kape in glave, gladek šal, cof, enak slog.
  - Izrisane slike so shranjene v repozitoriju (`assets/raccoon/…`), zato za gradnjo aplikacije Blender ni potreben.
- **Slog izrisa:**
  - Cycles, prozorno ozadje, mehka tri-točkovna svetloba kot v poskusu.
  - Pogled `Standard` z rahlo nižjo osvetlitvijo, da barve ostanejo zveste paleti.
  - Brez tal in sence v izrisu. Senco pod rakunčkom nariše koda kot mehko elipso.
- **Gibi (minimalen nabor te seje):**

  | Ime | Prizor | Opis | Zanka |
  |---|---|---|---|
  | `idle` | zunaj | dihanje in rahlo nihanje repa | da |
  | `blink` | zunaj | mežik, se vrine vsakih 3–6 s | ne |
  | `wave` | zunaj | pomah | ne |
  | `head` | zunaj | migne z ušesi | ne |
  | `nose` | zunaj | kihne | ne |
  | `belly` | zunaj | hihita se | ne |
  | `tail` | zunaj | zamahne z repom | ne |
  | `hop` | zunaj | poskok, za zapis dneva | ne |
  | `hit` | zunaj | zadet od kepe | ne |
  | `bedIdle` | doma, mirno | v postelji, priprte oči, para iz skodelice | da |
  | `bedSip` | doma, mirno | srkne čaj | ne |
  | `cozyIdle` | doma, na toplem | buden, odeja, termofor | da |
  | `cozySip` | doma, na toplem | srkne čaj | ne |
  | `cozyWave` | doma, na toplem | pomah | ne |

  Pri prizorih »doma« sta postelja, odeja, termofor in skodelica izrisani v Blenderju skupaj z rakunčkom (ena plast). Steno, okno, svetilko in lučke nariše koda.
- **Animacija brez okostja** *(moja odločitev)*: model je sestavljen iz ločenih delov (glava, ušesa, rep iz obročkov, tačke …), zato se gibi naredijo s ključnimi sličicami na teh delih (vrtenje, premik, raztezanje) in ne zahtevajo okostja. Vseh 14 gibov je v obsegu te seje; za gibe, ki niso zanka, sme graditelj znižati hitrost na 12–15 sličic/s, če je to potrebno za proračun.
- **Oprava kot plast:** kapa in šal se izrišeta kot ločena plast z istimi gibi. Telo se pri tem izriše kot nevidni zaslon (holdout), da plast pravilno prekriva. Plast oprave se izriše **samo za zunanje gibe** (*moja odločitev*); prizori »doma« imajo svoje predmete (spalna kapa, odeja, termofor, skodelica) že v svoji plasti in plasti oprave nimajo.
- **Format in velikost:**
  - 24 sličic/s, dolžina giba ≤ 1,5 s (zanke ≤ 3 s).
  - Izris 3× velikosti prikaza.
  - WebP z alfa kanalom, po potrebi zložen v liste sličic (sprite sheet).
  - **Proračun vseh novih sredstev ≤ 20 MB.** To preverja test, ki sešteje velikost `assets/raccoon/`.
- **Predvajanje v aplikaciji:** lasten gradnik `RaccoonSprite`, ki naloži sličice in jih predvaja s `Ticker`. Ne uporablja nove knjižnice. Gibi se naložijo vnaprej (`precacheImage`), ko je izbran Fun. Ob »zmanjšaj gibanje« se pokaže prva sličica `idle`, `bedIdle` ali `cozyIdle`.
- **Območja dotika** (glava, nos, trebušček, rep) so podana kot pravokotniki v koordinatah sličice. Za vsako zanko jih zapiše skripta Blender v `assets/raccoon/hitboxes.json`, na podlagi projekcije kosti oziroma delov modela.

## 8. Ne-cilji te seje

- Pomlad, poletje, jesen, prazniki in posebni dnevi (novo leto, prvi dan v Ritmu).
- Rakunček v listu za beleženje, koledarju, vpogledih in praznih stanjih.
- Zvoki.
- Ime rakunčka in poimenovanje s strani uporabnice.
- Ponavljanje glasu ali mikrofon (nikoli).
- Krožna ploščica tipa Flo s hitrimi dejanji (simptomi, spolnost …) in kartice vpogledov na Danes.

## 9. Anti-cilji (neuspeh, tudi če deluje)

- Karkoli kopirano iz Flo ali Talking Toma: lik, barve, postavitev, imena funkcij, besedila, zvoki.
- Rakunček, ki govori o plodnosti, ovulaciji, nosečnosti, telesu ali teži, ali karkoli medicinskega.
- Igrifikacija, ki krivi: nizi, točke, kazni, žalosten rakunček, ker je nisi odprla, ali »pogrešal sem te«.
- Rakunček, ki poskakuje in se šali, ko menstruacija zamuja, po porodu ali ko je zabeležila žalost.
- Kakršenkoli pritisk k nakupu ali razprodaje.
- Dekliško oziroma otročje: roza, bleščice, srčki, rožice. Rakunček je lušten, a nevtralen in deluje za 13 let in za 50 let.
- Nova omrežna knjižnica, dovoljenje `INTERNET` ali oddaljena sredstva.
- Slog Fun, ki v obvestilih, gradniku, zaklepnem zaslonu ali predogledu opravil razkrije, za kaj gre aplikacija.
- Informacija, ki je v Classic na Danes, v Fun pa je ni.

## 10. Omejitve

- `bash tool/check_privacy.sh` mora ostati zelen, brez novih knjižnic za izvajanje.
- Uvozi `package:material_ui/material_ui.dart` (pravilo projekta). Riverpod 3 vzorci kot doslej.
- Vsa besedila gredo v ARB (sl, en) in upoštevajo pravila besedil iz `tool/` (test nad ARB).
- Zmogljivost: animacija rakunčka in sneg ne smeta povzročati zatikanja. Ko zavihek Danes ni viden (`TickerMode`), se animacije ustavijo.
- Sredstva ≤ 20 MB (§7).
- Blender ni potreben za gradnjo, teste ali CI.

## 11. Prepuščeno graditelju

- Natančni koordinati in velikosti scene, oblika hribov in kozolca ter razporeditev lučk.
- Format zlaganja sličic (posamezne datoteke ali listi) in kakovost WebP, v okviru proračuna.
- Kako skripta Blender zapiše območja dotika.
- Ali je senca pod rakunčkom del kode ali izrisa.
- Natančno besedilo stavkov znotraj pravil (§5.3); 3–4 na dotik.
