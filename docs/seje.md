# Ritem — razdelitev dela na seje (sproti)

Vsaka seja začne brez spomina na prejšnje. Vse, kar potrebuje, je v repozitoriju:
zasnova `docs/superpowers/specs/2026-12-09-ritem-design.md`, načrti v `docs/superpowers/plans/`
in ta datoteka. Načrt za naslednji del se napiše **šele, ko je prejšnji izveden** — na podlagi
dejanske kode, ne predvidevanj. Ob koncu vsake seje: commit, push in posodobi tabelo spodaj.

## Stanje

| # | Seja | Kje | Stanje |
|---|---|---|---|
| 1 | Temelji (načrt že napisan) — izvedi | **Mac** | ⏳ naslednja |
| 2 | Koledar + Vpogledi — napiši načrt, izvedi | Mac | čaka na 1 |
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

(prazno — sem seja zapiše odstopanja od načrta, odprta vprašanja in znane težave)
