# Plan 1 – preverjanje na napravi

Datum preverjanja: 2026-12-10. Naprave: iOS simulator »iPhone 18 Pro« (20BF236F-F9D2-4D92-A35F-42836FE7ACBD), Android emulator `Medium_Phone_API_37.0` (emulator-5554, Android 17 / API 37).

## Samodejno preverjeno

- [x] Ponovljeno po popravkih končnega pregleda (commit d59ff31): integracijski test zelen na obeh napravah, `check_privacy.sh` (polna release gradnja) → »Privacy check OK«.
- [x] Integracijski test šifriranja in izključitve iz varnostne kopije: `flutter test integration_test/device_checks_test.dart -d 20BF236F-F9D2-4D92-A35F-42836FE7ACBD` → All tests passed (iOS, vključno z `isExcluded` == true); `-d emulator-5554` → All tests passed (Android).
- [x] `bash tool/check_privacy.sh` → »Privacy check OK« (release merged manifest brez `INTERNET`).
- [x] Android: `adb shell bmgr backupnow si.ritem.ritem` → »Package si.ritem.ritem with result: Backup is not allowed« (varnostna kopija podatkov aplikacije ni dovoljena).
- [x] Android v letalskem načinu (`adb shell cmd connectivity airplane-mode enable`, `settings get global airplane_mode_on` = 1): release APK (preverjeno samo z release APK) se zažene in prikaže prvi korak čarovnika (posnetek zaslona, ikona letala v vrstici stanja).

## Odprta opomba

- Debug APK, zagnan z `adb shell monkey` v emulatorju, je ostal na Flutter splash zaslonu. **Raziskano:** ni napaka. Prvi zagon debug (JIT) gradnje po namestitvi traja na emulatorju ~20–25 s (ustvarjanje ključa, prevajanje); posnetek pri 15 s je bil prezgoden. Drugi hladni zagon pokaže čarovnika v ~6 s, `flutter run -d emulator-5554` brez napak v logcatu.

## Ročno – za uporabnico

- [ ] Čarovnik do konca, Danes in beleženje v letalskem načinu delujejo enako — ročno — za uporabnico. Kako: vklopi letalski način, prehodi vseh 7 korakov čarovnika, na Danes odpri list za beleženje in shrani vnos.
- [ ] iOS: v Xcode → Debug Navigator → Network ni nobene aktivnosti med uporabo — ročno — za uporabnico. Kako: zaženi aplikacijo iz Xcoda, odpri Debug Navigator (⌘7) → Network in uporabljaj aplikacijo nekaj minut.
- [ ] Ponovni zagon aplikacije ohrani vse podatke; brisanje in ponovna namestitev začne s čarovnikom — ročno — za uporabnico. Kako: opravi čarovnika, zabeleži dan, aplikacijo zapri in znova odpri (podatki so tu); nato jo odstrani, namesti znova (začne s čarovnikom).
- [ ] Temni in svetli način, velikost pisave »največja« — brez prekrivanja na Danes in v listu — ročno — za uporabnico. Kako: iOS Nastavitve → Dostopnost → Prikaz in velikost besedila → Večje besedilo (največja); Android Nastavitve → Zaslon → Velikost pisave; preklopi tudi temni/svetli videz in oglej si Danes ter list za beleženje.
