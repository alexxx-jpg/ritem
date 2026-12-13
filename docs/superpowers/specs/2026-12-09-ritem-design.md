# Aplikacija za spremljanje cikla — dokument zasnove

Datum: 9. 12. 2026
Delovno ime: **Ritem** (začasno, ime še ni izbrano)
Platforma: Flutter (iOS + Android), razvoj s Claude Code na MacBooku

---

## 1. Namen in zakaj

Aplikacija za spremljanje menstrualnega cikla za dekleta in ženske, najprej v Sloveniji (kasneje regija: HR, SR, BS, EN).

Cilj je izdelek, ki je **boljši od Flo, Clue in podobnih** na točkah, ki uporabnice pri teh aplikacijah najbolj jezijo:

- plačljivi zidovi, ki zaklepajo tudi osnovne funkcije in celo uporabničine lastne podatke,
- slaba zasebnost (Flo: postopek FTC 2021, poravnava 59,5 mio $ v 2025; tudi »zasebni« Clue zahteva račun in hrani podatke v oblaku),
- preobremenjen vmesnik z vsem mogočim, česar ne potrebuje,
- slaba podpora nerednim ciklom, času po porodu in perimenopavzi,
- ni slovenščine.

**Uspeh:** uporabnice jo uporabljajo namesto Flo/Clue in jo priporočajo naprej.

## 2. Cilji

1. **Zaupanje:** podatki nikoli ne zapustijo telefona. Brez računa, brez oglasov, brez analitike in sledilnikov tretjih oseb.
2. **Pošten model:** vsi njeni podatki in vse osnovne funkcije so za vedno brezplačni. Enkratni nakup »Plus« za dodatke, brez naročnine.
3. **Preprostost:** na zaslonu je samo to, kar je izbrala v čarovniku. Beleženje dneva vzame 1–2 dotika.
4. **Vsa življenjska obdobja:** reden cikel, neredni cikli, poskus zanositve, po porodu/dojenje, perimenopavza.
5. **Domača:** v celoti v slovenščini, z vsem pripravljenim za dodatne jezike.
6. **Videz:** sodoben, topel, ženskam prijazen, a **ne dekliški** (brez roza bleščic, srčkov, rožic).

## 3. Ne-cilji (namerno izpuščeno)

- **Kontracepcijski način** (»varni dnevi«, zeleni/rdeči dnevi). To bi aplikacijo uvrstilo med medicinske pripomočke (EU MDR).
- **Diagnoze in ocene tveganja** (»morda imaš PCOS / endometriozo«), tudi ne z AI.
- **Potrjevanje ovulacije s temperaturo** za načrtovanje ali preprečevanje nosečnosti (beleženje temperature je dovoljeno, trditve ne).
- **Skupnost, forumi, klepeti.**
- **Deljenje s partnerjem v živo** (prva različica: samo deljenje PDF/povzetka).
- **Pogovor z zdravnikom, plačljive strokovne vsebine.**
- **AI v oblaku, ki bere podatke.**
- **Sodelovanje v raziskavah, prodaja ali deljenje podatkov.**
- **Samodejna sinhronizacija v oblak** — v prvi različici ne, mogoče kasneje.
- **Lastni strežnik / backend** — ga ni.
- **Uvoz iz Flo, Clue in drugih aplikacij** — odločitev uporabnice: v drugi različici. V prvi različici naj bo uvoz zasnovan tako, da se lahko kasneje dodajo novi »uvozniki« (vmesnik `CycleImporter`).

## 3a. Objava

- Objavi **fizična oseba** (odločitev uporabnice), osebna računa Apple Developer in Google Play.
- Google Play: nov osebni račun mora pred objavo v produkcijo opraviti zaprto testiranje z zahtevanim številom preizkuševalcev in trajanjem (preveriti aktualne pogoje v Play Console); to se načrtuje v časovnico. Pri prodaji (Plus) Google prikaže naslov prodajalca.
- Politika zasebnosti se objavi kot preprosta statična stran (npr. GitHub Pages), brez sledilnikov.

## 4. Anti-cilji (kar bi bil neuspeh, tudi če aplikacija »deluje«)

- Karkoli, kar bi pošiljalo zdravstvene podatke s telefona (tudi posredno: analitika, crash reporting tretjih, nalaganje pisav z interneta, oddaljene slike).
- Besedilo v aplikaciji, trgovini ali oglasih, ki trdi, da aplikacija preprečuje nosečnost, postavlja diagnoze ali nadomešča zdravnika.
- Zaklepanje lastnih podatkov, zgodovine, izvoza ali PDF poročila za plačilo.
- Agresivno prikazovanje nakupa (celozaslonski »paywall« ob odprtju ipd.).
- Dekliški ali otročji videz (roza, bleščice, srčki, rožice, otročje ilustracije). *Posodobljeno 13. 12. 2026:* igrivost je dovoljena in zaželena v izbirnem slogu **Fun** (lušten 3D rakunček, žive sezonske scene), a pravilo »ne dekliško, ne otročje« velja za oba sloga; lik je nevtralen in deluje za 13 in za 50 let. Glej `2026-12-13-ritem-zabava-design.md`.
- Obvestila, ki na zaklenjenem zaslonu razkrijejo, za kaj gre.

## 5. Omejitve

### 5.1 Pravne (»zakonita brez posebnih stroškov«)

- Aplikacija je **orodje za samospremljanje in dobro počutje**, ne medicinski pripomoček. Namen, kot ga sporočamo (v aplikaciji, v trgovinah, na spletu, v oglasih), mora to vedno odražati.
- **Dovoljeno:** prikaz podatkov, povprečij, vzorcev in napovedi z jasno oznako »ocena«; splošne informacije z navedenimi viri; splošni nasveti tipa »ta vzorec je vredno pokazati zdravniku«; PDF poročilo za zdravnika.
- **Ni dovoljeno:** razlage tipa »imaš X«, »tvoj cikel ni normalen«, »danes ne moreš zanositi«, »varen dan«.
- Plodno okno in ovulacija sta prikazana **samo kot ocena** z vidnim opozorilom: »Ocena plodnih dni ni metoda preprečevanja nosečnosti.«
- Ob prvem prikazu plodnega okna in v nastavitvah (»O aplikaciji«) je kratka izjava o omejitvi odgovornosti.
- Ker podatkov ne obdelujemo mi (ostanejo na napravi), so obveznosti GDPR minimalne; trgovini pa vseeno zahtevata **politiko zasebnosti** (javni URL) in izjave o podatkih. Pripravi se besedilo politike zasebnosti (SL + EN), ki pove: ničesar ne zbiramo, vse je na napravi, izvoz je v rokah uporabnice.
- **App Store:** zasebnostna oznaka »Data Not Collected«. **Google Play:** obrazec Data safety (ni zbiranja/deljenja) + izjava za zdravstvene aplikacije (Health apps declaration).
- Šifriranje: uporablja se standardno šifriranje (SQLCipher / platformno), kar se ustrezno označi pri izvoznih vprašanjih v App Store Connect.
- Neizogibna stroška: Apple Developer Program (99 $/leto), Google Play (25 $ enkratno).

### 5.2 Tehnične

- Flutter, ena koda za iOS in Android.
- **Brez omrežnih klicev**, razen nakupa v trgovini (StoreKit / Google Play Billing). Aplikacija na Androidu **ne zahteva dovoljenja INTERNET**, če ga nakup ne potrebuje (Play Billing teče prek Play storitev); če kakšen paket dovoljenje doda, se preveri, zakaj, in ga po možnosti odstrani.
- Vse pisave in slike so priložene v aplikaciji (ne `google_fonts` z nalaganjem z interneta).
- Brez paketov tretjih oseb za analitiko, oglase ali poročanje o napakah.

## 6. Pristopi (kako zgraditi) — pregledano skupaj

| Pristop | Prednosti | Slabosti |
|---|---|---|
| **1. Podatki samo na telefonu, kopija na ukaz** (šifriran izvoz/uvoz datoteke) | brez strežnikov in stroškov, najmanj pravnih obveznosti, najlažja izdelava, obljuba »nič ne zapusti telefona« je dobesedna | kopija ni samodejna; ob izgubi telefona brez izvoza so podatki izgubljeni |
| 2. Na telefonu + samodejna sinhronizacija v njen iCloud/Google Drive | udobno, deluje ob menjavi telefona | dve ločeni rešitvi za iOS/Android, več napak in dovoljenj, strožji pregled v trgovinah |
| 3. Ločeni nativni aplikaciji (Swift + Kotlin) | najboljša integracija s platformo | dvojno delo brez prave koristi; odpade |

**Izbrano: pristop 1** (izbrala uporabnica). Samodejna sinhronizacija je kandidat za kasnejšo različico.

## 7. Odločeno skupaj z uporabnico

- **Poslovni model:** enkratni nakup »Plus«. Osnova je za vedno brezplačna.
- **Vizualna smer B — »Mirna noč«:** temno vijolična osnova s koralnim poudarkom (glej §9).
- **Čarovnik ob prvem odprtju:** 7 korakov, kot so bili prikazani in potrjeni (glej §10).
- **Podatki samo na telefonu**, kopija z izvozom (pristop 1).

## 8. Funkcije prve različice (MVP)

### 8.1 Brezplačno (za vedno)

**Glavni zaslon (Danes)**
- Pozdrav (z imenom, če ga je vpisala), datum.
- Krog cikla: trenutni dan cikla, napredek v krogu, faza cikla (menstruacija / folikularna / ocena ovulacije / lutealna) kot oznaka.
- »Menstruacija čez N dni« ali pri nerednem ciklu »Menstruacija pričakovana med X in Y«. Med menstruacijo: »N. dan menstruacije«. Ko zamuja: »Menstruacija zamuja N dni« (nevtralen ton, brez alarmov).
- Gumb »Zabeleži dan« (odpre spodnji list za beleženje).
- Hiter gumb »Menstruacija se je začela / končala«.
- Kratek povzetek že zabeleženega za danes.

**Beleženje dneva (spodnji list)**
- Prikazane so samo kategorije, ki jih je izbrala v čarovniku/nastavitvah.
- Kategorije (vgrajene): pretok (madeži, šibek, srednji, močan), bolečine (krči, glava, hrbet, prsi, …), razpoloženje, energija, spanje, koža, izcedek, spolnost (z/brez zaščite — samo zapis, brez interpretacije), bazalna temperatura (samo zapis), zdravila/kontracepcijske tabletke (samo zapis), opombe.
- Vsak vnos 1–2 dotika (gumbi/čipi), brez obveznih polj.
- Urejanje kateregakoli preteklega dne.

**Koledar**
- Mesečni pogled: pretekle menstruacije (polne pike), napovedane (obrobljene), ocena plodnega okna (diskretno, z oznako »ocena« v legendi), dnevi z zapisi (majhna pika).
- **Enostavno urejanje menstruacije:** dotik začetka in konca obsega, deluje čez mejo meseca, enostaven popravek napačnih datumov (znana pritožba pri drugih aplikacijah).
- Dotik dneva odpre beleženje tega dne.

**Vpogledi (osnovni)**
- Povprečna dolžina cikla in menstruacije, najkrajši/najdaljši cikel, variabilnost.
- Seznam preteklih ciklov (stolpci dolžin).
- Najpogostejši simptomi po fazah cikla (preprosti štetji, brez interpretacije).

**PDF poročilo za ginekologa** — brezplačno
- Obdobje po izbiri (3/6/12 mesecev), dolžine ciklov in menstruacij, povprečja, zabeleženi simptomi in zdravila po dnevih cikla, opombe.
- V slovenščini, nevtralen videz za tisk. Deli se prek sistemskega menija za deljenje.

**Življenjski načini** (izbira v čarovniku, spremenljivo v nastavitvah)
- **Spremljam svoj cikel** — privzeto.
- **Poskušam zanositi** — bolj izpostavljena ocena plodnega okna (z oznako »ocena«), beleženje testov ovulacije in nosečnosti (samo zapis).
- **Po porodu ali dojim** — napovedi so izklopljene, dokler se ne zabeležita vsaj 2 menstruaciji; nevtralen pogled »Beleži, ko se menstruacija vrne«. Možnost označiti »Rodila sem« (datum).
- **Perimenopavza** — poudarek na nerednih ciklih (napoved kot razpon ali izklopljena), dodatne kategorije: vročinski oblivi, nočno potenje, spanje, razpoloženje; prikaz »dni od zadnje menstruacije«.
- **Neredni cikli** niso poseben način, ampak lastnost (»Je reden?«), ki vpliva na prikaz napovedi (razpon namesto datuma).

**Opomniki** (lokalna obvestila)
- Pred pričakovano menstruacijo (N dni prej), dnevni opomnik za beleženje, opomnik za tabletko.
- **Diskretni privzeto:** besedilo brez besede »menstruacija« (npr. »Ritem: nov dan je tu«). Uporabnica lahko vklopi bolj opisna besedila.

**Zasebnost in varnost**
- Neobvezen zaklep s PIN-om in/ali biometrijo (Face ID / prstni odtis).
- **Pozabljen PIN** *(moja izbira)*: odklep s sistemsko kodo naprave ali biometrijo (local_auth z device credential), nato nastavitev novega PIN-a. Podatki se ne brišejo. Zaklep ščiti vmesnik; bazo ščiti šifriranje s ključem v Keychain/Keystore.
- Ob preklopu iz aplikacije se vsebina zakrije v predogledu opravil.
- **Izvoz:** šifrirana datoteka (geslo določi uporabnica) + neobvezen nešifriran JSON/CSV za prenos drugam. Deli se prek sistemskega menija (iCloud Drive, Google Drive, e-pošta …).
- **Uvoz** iz lastne izvozne datoteke.
- Diskreten mesečni opomnik za izvoz kopije (izklopljiv).
- **Sistemske varnostne kopije so izključene** (odločitev uporabnice): Android `android:allowBackup="false"` (in `dataExtractionRules`/`fullBackupContent`, ki izključijo vse), na iOS baza in ključ z `isExcludedFromBackup` / Keychain `...ThisDeviceOnly`. V čarovniku (korak 1 ali 7) in v nastavitvah jasno piše: »Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.« V nastavitvah je izpostavljen razdelek »Menjava telefona« z navodilom izvoz → uvoz.
- **Izbriši vse podatke** (z jasno potrditvijo).

**Nastavitve**
- Ime, način, dolžine (ročni popravek), kaj beležim, opomniki, zaklep, svetel/temen/sistemski način, jezik, izvoz/uvoz/brisanje, o aplikaciji (izjava, politika zasebnosti, viri informacij), obnovi nakup.

**Splošne informacije**
- Kratke kartice o fazah cikla in kdaj se posvetovati z zdravnikom; pisane splošno, z navedenimi viri (npr. NIJZ, ACOG, NHS), brez personaliziranih zaključkov.

### 8.2 Plus (enkratni nakup, okvirno 4,99 €)

- Dodatne barvne teme / poudarki (znotraj smeri »Mirna noč«, npr. 4–6 dodatnih poudarkov).
- Gradnik za začetni zaslon (dan cikla, dni do menstruacije) — iOS in Android.
- Poglobljeni grafi: simptomi skozi več ciklov, primerjava ciklov, trend dolžine cikla.
- Lastne kategorije beleženja.
- Ikona aplikacije po izbiri (alternativne ikone).

**Gradnik in diskretnost** *(moja izbira)*: gradnik privzeto prikazuje samo številko dneva cikla in nevtralno ikono (brez besede »menstruacija«); opisno besedilo (»dni do menstruacije«) je izbira. Ko je vklopljen zaklep aplikacije, gradnik prikaže samo ikono. Za gradnik se zapiše minimalen posnetek (dan cikla, dni do napovedi) v skupni prostor aplikacije, brez simptomov ali drugih podatkov. Ni gradnika na zaklenjenem zaslonu iOS v prvi različici.

**Meja Plus** *(moja izbira, iz anti-ciljev)*: Plus zaklene samo *ustvarjanje* in *prikaz poglobljenih analiz* ter teme/ikone/gradnik. Vsi podatki, tudi tisti v lastnih kategorijah, so vedno vidni v dnevnih zapisih in koledarju ter vedno vključeni v izvoz in PDF, ne glede na to, ali je Plus aktiven (npr. po uvozu na novem telefonu pred obnovitvijo nakupa).

Nakup se kupi enkrat, se obnovi na novi napravi prek trgovine (»Obnovi nakup«), brez računa. Nakup se nikoli ne prikazuje kot celozaslonski »paywall« ob odprtju; omenjen je samo pri Plus funkcijah in v nastavitvah.

## 9. Vizualni slog — »Mirna noč« (potrjeno) in izbirni »Fun«

*Posodobljeno 13. 12. 2026:* uporabnica v prvem koraku čarovnika izbere slog **Classic** (»Mirna noč«, spodaj) ali **Fun** (živa scena s 3D rakunčkom iz Blenderja, pas s tednom, dotiki; glej `2026-12-13-ritem-zabava-design.md`). Mirna noč ostaja osnovna paleta obeh slogov; Fun ji doda barve scene in oprave ter dovoli preliv neba. Opisi spodaj veljajo za Classic in za vse zaslone razen Danes v slogu Fun.

Prikazani in potrjeni osnutek glavnega zaslona:

- **Temni način (privzeto, osnovni videz):**
  - ozadje `#1E1B2E`, površine/obrobe `#2E2A44`
  - besedilo `#EDE8F5`, sekundarno besedilo `#9C94B8`, utišano `#6F6890`
  - poudarek (koralna) `#E58F7B`, besedilo na poudarku `#1E1B2E`
  - sekundarna vijolična za oznake `#7C6FA8` / `#C9C0E6`
- **Svetli način:** isti toni, obrnjeni (svetlo sivo-vijolično ozadje, temno vijolično besedilo, isti koralni poudarek, preverjen kontrast).
- Barva menstruacije v koledarju: koralna; ocena plodnega okna: utišana vijolična (ne zelena — da ne namiguje »varno«).
- Oblika: zaobljeni robovi (kartice ~16–20 px, gumbi ~14 px), velik razmik, mirna ploskovna površina, brez prelivov in bleščic.
- Krog cikla kot osrednji element glavnega zaslona (debelina ~10 px, zaobljen konec loka).
- Ikone: obrisne (outline), enotna družina.
- Tipografija: ena sodobna sans pisava, priložena v aplikaciji (graditelj izbere, npr. Inter, Manrope ali DM Sans; licenca OFL).
- Spodnja navigacija s 4 zavihki: Danes, Koledar, Vpogledi, Nastavitve.
- Mikro-animacije mehke in kratke (napredek kroga, odpiranje lista).

**Potrjena postavitev glavnega zaslona** (od zgoraj navzdol, sredinsko poravnano):

```
 sreda, 9. december                 (12 px, #9C94B8)
 Dober večer, Ana                   (20 px, #EDE8F5)

        ╭──────────╮
       │    dan    │                krog ~140 px, sled #2E2A44,
       │    12     │                lok #E58F7B (12/29 cikla)
        ╰──────────╯

   Menstruacija čez 17 dni          "17 dni" v koralni
     [ Folikularna faza ]           čip: ozadje #2E2A44, besedilo #C9C0E6

 ┌──────────────────────────────┐
 │         Zabeleži dan          │  poln gumb #E58F7B, besedilo #1E1B2E
 └──────────────────────────────┘
 ──────────────────────────────────  obroba #2E2A44
  ⌂(koralna)   ▦     ⟋     ⚙       Danes · Koledar · Vpogledi · Nastavitve
```

**Potrjeni zasloni čarovnika:** temno ozadje `#1E1B2E`; na vrhu 7 segmentov napredka (aktivni `#E58F7B`, neaktivni `#2E2A44`); naslov ~16–20 px, podnaslov v `#9C94B8`; možnosti kot obrobljene vrstice (obroba `#2E2A44`, izbrana: obroba `#E58F7B` + ozadje `#2A2236`); čipi zaobljeni (izbrani: polni koralni z besedilom `#1E1B2E`); števci »− 29 dni +« v obrobljeni vrstici; spodaj poln koralni gumb »Naprej«, pod njim utišan »Preskoči«. Korak 1 ima sredinsko ikono lune v koralni.

## 10. Čarovnik ob prvem odprtju (potrjeno)

7 korakov, vrstica napredka na vrhu, vsak korak (razen 1) se lahko preskoči in kasneje spremeni v nastavitvah. Skupno ~30 sekund.

1. **Dobrodošlica** — »Tvoj cikel, tvoja pravila. Vse ostane na tem telefonu. Brez računa, brez oglasov.« Gumb »Začni«.
2. **Ime** — neobvezno, samo za pozdrav.
3. **Kaj ti je zdaj pomembno?** — Spremljam svoj cikel / Poskušam zanositi / Po porodu ali dojim / Perimenopavza.
4. **Zadnja menstruacija** — izbira na koledarju (začetek, po želji konec), možnost »Ne spomnim se«.
5. **Kakšen je tvoj cikel?** — dolžina menstruacije (privzeto 5), dolžina cikla (privzeto 28), »Je reden?« Večinoma / Ne / Ne vem. »Ocena je dovolj, učim se sproti.«
6. **Kaj želiš beležiti?** — čipi; vnaprej izbrani: pretok, bolečine, razpoloženje. Ostalo po izbiri.
7. **Opomniki in zaklep** — opomnik pred menstruacijo (vklop/izklop, diskretno besedilo), PIN/biometrija (neobvezno). Zaključni gumb »Pripravljeno«.

Pri načinu »Po porodu« se korak 4–5 prilagodi (»Se je menstruacija že vrnila?«). Pri »Perimenopavza« se v koraku 6 vnaprej predlagajo vročinski oblivi in spanje.

## 11. Napovedi (pravila)

- Dolžina cikla = utežno povprečje zadnjih do 6 zabeleženih ciklov (novejši imajo večjo težo); dokler ni podatkov, se uporabi vrednost iz čarovnika.
- Izločijo se očitne napake (cikel < 15 ali > 90 dni se ne upošteva v povprečju, a ostane v zgodovini).
- **Reden cikel** (razlika najkrajši–najdaljši ≤ 7 dni): napoved kot datum.
- **Neredni cikel** (razlika > 7 dni ali uporabnica izbrala »Ne«): napoved kot razpon (min–max zadnjih ciklov).
- Ocena ovulacije = pričakovani začetek naslednje menstruacije − 14 dni; plodno okno = 5 dni pred oceno ovulacije + dan ovulacije. Vedno označeno »ocena«.
- Pri načinu »Po porodu« in pri premalo podatkih se napovedi ne prikažejo (namesto njih prijazno sporočilo).
- Vse izračuni so lokalni, deterministični in pokriti s testi enot.

**Pravilo minimalnih podatkov** *(moja izbira)*:
- Za napoved je potreben vsaj en znan začetek menstruacije (iz čarovnika ali zabeležen). Če je izbrala »Ne spomnim se«, napovedi ni, dokler ne zabeleži prve menstruacije; glavni zaslon prikaže »Zabeleži, ko se menstruacija začne«.
- Z enim znanim začetkom in brez zgodovine: reden cikel → datum iz vrednosti v čarovniku; neredni ali »Ne vem« → razpon (dolžina iz čarovnika ± 7 dni), označen kot »groba ocena«.
- Od 2 zabeleženih ciklov naprej se uporablja zgodovina po pravilih zgoraj.
- **Perimenopavza:** samodejno razpon; v nastavitvah lahko napovedi izklopi (stikalo »Prikaži napovedi« obstaja za vse načine).

## 12. Tehnične odločitve (moje izbire, graditelj jih lahko utemeljeno spremeni)

- **Upravljanje stanja:** Riverpod.
- **Baza:** Drift + SQLCipher (šifrirana); ključ v `flutter_secure_storage` (Keychain / Keystore).
- **Navigacija:** go_router.
- **Obvestila:** flutter_local_notifications (+ timezone za pravilno uro).
- **Zaklep:** local_auth.
- **PDF:** paket `pdf` + `printing`/`share_plus` za deljenje.
- **Grafi:** fl_chart.
- **Nakup:** `in_app_purchase` (en nekonzumni izdelek »plus«), preverjanje lokalno prek trgovine, brez strežnika.
- **Gradniki za začetni zaslon (Plus):** home_widget (+ minimalni nativni del).
- **Lokalizacija:** flutter_localizations + ARB datoteke. *(Moja izbira:)* prva različica izide v **slovenščini in angleščini** (privzeto po jeziku naprave, preklop v nastavitvah); struktura pripravljena za `hr`, `sr`, `bs`.
- **Ciljna starost** *(moja izbira)*: 13+. Aplikacija ni namenjena otrokom, zato se ne prijavlja v Google Play Families. Starostna ocena v trgovinah se določi z vprašalnikom (pričakovano 12+/Teen zaradi zdravstvenih tem). Kategorija »spolnost« ni vnaprej izbrana v čarovniku.
- **Pisava:** priložena v `assets/fonts`.
- **Arhitektura:** po funkcijah (feature-first): `onboarding`, `today`, `log`, `calendar`, `insights`, `settings`, `backup`, `purchase`, `core` (tema, baza, napovedi).
- **Testi:** testi enot za napovedi in izvoz/uvoz; widget testi za čarovnik in beleženje.
- **Dostopnost:** zadosten kontrast v obeh načinih, podpora večji pisavi, barva nikoli edini nosilec pomena (npr. ikona/oblika poleg barve v koledarju), semantične oznake za bralnike zaslona.

## 13. Kaj je prepuščeno graditelju

- Točna izbira pisave (med Inter / Manrope / DM Sans ali podobno z OFL licenco).
- Točni odtenki za svetli način in preverjanje kontrasta (WCAG AA).
- Točna besedila v aplikaciji (v duhu: kratko, toplo, odraslo, brez »!« in brez medicinskih trditev) — ob upoštevanju §5.1.
- Ikona aplikacije in zaslon ob zagonu v slogu »Mirna noč« (brez dekliških motivov).
- Struktura sheme baze, format izvozne datoteke (z verzijo sheme za prihodnje migracije).
- Vrstni red izdelave (priporočeno: jedro + baza + napovedi → čarovnik → Danes → beleženje → koledar → vpogledi → opomniki → zaklep → izvoz/PDF → Plus).
- Končno ime aplikacije (do takrat »Ritem«).
