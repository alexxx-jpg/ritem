# Plan 3 – preverjanje na napravi

Naprave: iOS simulator »iPhone 18 Pro« (20BF236F-F9D2-4D92-A35F-42836FE7ACBD), Android emulator `Medium_Phone_API_37.0` (emulator-5554, Android 17 / API 37). Pravi telefon je potreben za biometrijo, obvestila na zaklenjenem zaslonu in ponovni zagon.

## Preverjeno (2026-12-10)

- [x] `flutter build apk --debug` in `flutter build ios --simulator --debug --no-codesign` uspeta.
- [x] Android (API 37, emulator): predogled opravil je zakrit. Po `adb shell input keyevent KEYCODE_APP_SWITCH` je kartica aplikacije »Ritem« prazna (samo ikona aplikacije), vsebine zaslona ni. (`setRecentsScreenshotEnabled(false)`; pod API 33 velja `FLAG_SECURE`, ki prepreči tudi posnetke zaslona.)

## Čaka na napravo

- [ ] iOS: predogled opravil zakrit — čaka na napravo. Simulator brez grafičnega vmesnika ne omogoča odprtja preklopnika aplikacij (`simctl` ga ne more sprožiti). Kako: v simulatorju ali na telefonu odpri aplikacijo, povleci od spodaj navzgor (ali dvakrat pritisni gumb Domov); kartica mora biti temno vijolična (#1E1B2E) z ikono lune, brez vsebine. Po vrnitvi v aplikacijo se prekrivni pogled odstrani.
- [ ] Android (pravi telefon): predogled opravil zakrit; pod API 33 tudi posnetek zaslona ni mogoč.

## Ročno – za uporabnico

- [ ] Zaklep po preklopu aplikacije: vklopi zaklep s PIN-om, preklopi v drugo aplikacijo in nazaj — pričakuj zaklenjen zaslon. Aplikacija se zaklene ob vsakem odhodu v ozadje (časovne zamude ni).
- [ ] Android: ob vrnitvi v aplikacijo ni niti za trenutek vidna vsebina. Preveri preklop iz druge aplikacije in tap na obvestilo (opomnik) z vklopljenim zaklepom.
- [ ] iOS: ob vrnitvi v aplikacijo ni niti za trenutek vidna vsebina. Preveri preklop iz druge aplikacije in tap na obvestilo (opomnik) z vklopljenim zaklepom.
- [ ] Sistemski pogovor za biometrijo in kodo naprave je v slovenščini (naslov »Odklep Ritem«, gumb »Prekliči«); na iOS je opis za Face ID v slovenščini.
- [ ] Face ID / prstni odtis: vklopi biometrijo v nastavitvah zaklepa, odkleni z obrazom/prstom; ob neuspehu je na voljo PIN.
- [ ] Pozabljen PIN s kodo naprave: na zaklenjenem zaslonu izberi pozabljen PIN, potrdi s kodo naprave in nastavi nov PIN.
- [ ] Dnevni opomnik prispe ob nastavljeni uri: nastavi uro eno minuto naprej, počakaj na obvestilo.
- [ ] Opomnik pred menstruacijo: vnesi testne podatke (napoved čez nekaj dni), nastavi uro opomnika naprej, preveri prihod obvestila.
- [ ] Obvestila po ponovnem zagonu telefona (Android): po ponovnem zagonu naprave se načrtovani opomniki še vedno sprožijo.
- [ ] Diskretno besedilo na zaklenjenem zaslonu: obvestilo ne razkrije občutljive vsebine.
- [ ] Svetel način in angleščina: preklopi temo na svetlo in jezik na angleščino v nastavitvah; vsi zasloni berljivi, brez neprevedenih nizov.
- [ ] Največja pisava v nastavitvah: v sistemskih nastavitvah nastavi največjo pisavo; zasloni nastavitev, opomnikov in zaklepa nimajo prelivanja in so uporabni.
