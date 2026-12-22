
# Zsírozás – Fejlesztési ütemterv

## 1. A dokumentum célja

A dokumentum meghatározza a projekt fejlesztési
feladatait, prioritásait és végrehajtási sorrendjét.

A fejlesztés során az AGENTS.md utasításait és
a GAME_RULES.md játékszabályait kell követni.

Az ütemterv módosítható a projekt tulajdonosának
jóváhagyásával.

## 2. Fejlesztési alapelvek

- A meglévő játék stabilizálása elsőbbséget élvez.
- A játékszabályokat nem szabad önkényesen módosítani.
- A fejlesztés kis, ellenőrizhető lépésekben történjen.
- A játéklogika és a megjelenítés maradjon elkülönítve.
- A hibajavításokat lehetőség szerint tesztek kísérjék.
- Minden fejlesztési feladat után történjen ellenőrzés.
- Új függőség csak jóváhagyással vezethető be.
- A fejlesztés a development ágon történjen.
- Egyszerre egy jól meghatározott feladaton dolgozzunk.

## 3. Projekt előkészítése

### 0. mérföldkő – Fejlesztői környezet

- [x] Godot fejlesztői környezet előkészítése.
- [x] VSCodium beállítása.
- [x] Git és GitHub beállítása.
- [x] Codex CLI telepítése és beállítása.
- [x] Első statikus projektelemzés.
- [x] Development ág létrehozása.
- [x] AGENTS.md létrehozása.
- [x] Játékszabályok véglegesítése.
- [x] GAME_RULES.md létrehozása.
- [x] ROADMAP.md létrehozása és verziókezelése.

## 4. Automatizált tesztelés

### 1. mérföldkő – Tesztelési alapok (teljesítve)

- [x] A meglévő játéklogika tesztelhetőségének vizsgálata.
- [x] Megfelelő tesztelési megoldás kiválasztása.
- [x] Tesztkönyvtár kialakítása.
- [x] Parancssorból futtatható tesztek kialakítása.
- [x] Determinisztikus tesztjátékállapotok létrehozása.

### Játékszabályok tesztelése

- [x] A 32 lapos pakli ellenőrzése.
- [x] A lapok egyediségének ellenőrzése.
- [x] Osztás és kezdő játékos ellenőrzése.
- [x] Szabályos és szabálytalan lapkijátszás.
- [x] Egyszerű ütés ellenőrzése.
- [x] Azonos rangú lapok fogásának ellenőrzése.
- [x] Hetessel történő fogás ellenőrzése.
- [x] Hetes hívásának speciális esete.
- [x] Az eredeti hívott rang megőrzése.
- [x] Több lapváltásból álló párbaj.
- [x] Párbaj önkéntes átengedése.
- [x] Kötelező válaszadás ellenőrzése.
- [x] Húzási sorrend ellenőrzése.
- [x] A talon kiürülésének ellenőrzése.
- [x] A következő hívó meghatározása.
- [x] Pontszámítás ellenőrzése.
- [x] 40–40 pontos eredmény kezelése.
- [x] Kopasz győzelem ellenőrzése.
- [x] Csupasz győzelem ellenőrzése.
- [x] A lapok számának megőrzése.
- [x] A lezárt ütések utáni azonos kézméret.
- [x] A mérkőzés szabályos befejezése.
- [x] A 80 pontos összpontszám ellenőrzése.

A T001–T011 tesztcsoportok sikeresen lefutottak Godot 4.7 alatt (11/11, kilépési kód: 0). A lapok megmaradása és egyedisége a tesztelt stabil köztes állapotokban ellenőrzött.

## 5. Játéklogika stabilizálása

### 2. mérföldkő – Stabil játékmotor (teljesítve)

- [x] A megmaradt lapok automatikus jóváírásának
      eltávolítása.
- [x] A mérkőzés befejezési feltételeinek javítása.
- [x] Eltérő kézméretű hibás játékállapot felismerése és leállítása.
- [x] Egyéb hibás játékállapotok célzott ellenőrzése: érvénytelen osztó- és játékosindex elutasítása (T009), sérült végpakli elutasítása (T011), valamint T006 és T007 bővítése.
- [x] Az ütés lezárásakor jelentkező átmeneti lapduplikáció megszüntetése. A trick_ended és scores_changed jelzések előtt az ütés törlődik; a T005 mindkét jelzésnél ellenőrzi a 32 egyedi lap meglétét és az ütésenkénti pontszámfrissítést. Automatizált tesztek: 8/8; célzott manuális ellenőrzések: 8/8.
- [x] Szinkron signalokból indított újrabelépés vizsgálata és elutasítása a három nyilvános vezérlési műveletben (T010).
- [x] A decide_continue() inicializálás előtti
      meghívásának vizsgálata és kezelése.
- [x] A GAME_RULES.md és a játéklogika egyezésének
      ellenőrzése a szabályos helyi játékmenetben (statikus vizsgálat és meglévő tesztek alapján).
- [x] Az összes kapcsolódó teszt sikeres futtatása.
- [x] Teljes mérkőzések manuális tesztelése.
- [x] A README.md játékszabályainak aktualizálása.

A mérföldkő végső ellenőrzése: 11/11 automatizált tesztcsoport, 0 kilépési kód, 10/10 manuális ellenőrzés, sikeres git diff --check. A célzott vizsgálat nem teljes körű hibásállapot-védelem. A későbbi modellimport esetén külön validáció szükséges.

## 6. Számítógépes ellenfél

### 3. mérföldkő – Egyjátékos mód

Az AI bevezetése megelőzi az általános felületjavításokat, hogy az ember–AI mérkőzések segítsék a további tesztelést. Ebben a mérföldkőben csak az egyjátékos mód működéséhez szükséges felületi integráció történik.

- [ ] Az AI architektúrájának megtervezése.
- [ ] Az AI elkülönítése a megjelenítéstől.
- [ ] Szabályos lapkijátszás biztosítása.
- [ ] Párbaj folytatásáról történő döntés.
- [ ] Egyszerű számítógépes ellenfél létrehozása.
- [ ] Stratégiai döntéshozatal fejlesztése.
- [ ] Választható nehézségi szintek vizsgálata.
- [ ] Az AI információhoz való hozzáférésének
      korlátozása a szabályosan ismert adatokra.
- [ ] Automatizált AI-tesztek. A jelzésre reagáló vezérlési műveleteket az aktuális művelet befejezése után kell indítani.
- [ ] Ember és AI közötti mérkőzések tesztelése.
- [ ] Egyjátékos mód integrálása a főmenübe.

## 7. Felhasználói felület

### 4. mérföldkő – Stabil felhasználói felület

- [ ] Az ütést lezáró utolsó lap megjelenítési
      problémájának vizsgálata és javítása. A szinkron kijátszási és ütészáró jelzések miatt az utolsó lapnak nincs garantáltan külön megjelenített képkockája.
- [ ] Az ütés nyertesének egyértelmű megjelenítése.
- [ ] Az ütés lezárásának vizuális visszajelzése.
- [ ] A játékosváltási képernyő ellenőrzése.
- [ ] Az ellenfél lapjainak teljes elrejtése.
- [ ] Ablakátméretezés közbeni lapmozgatás vizsgálata.
- [ ] Drag and drop működésének ellenőrzése.
- [ ] Különböző ablakméretek és felbontások tesztelése.
- [ ] A menük és kezelőelemek egységesítése.
- [ ] A helyi kétjátékos mód teljes tesztelése.

### Ismert megjelenítési problémák

- [ ] Új mérkőzés indításakor jelentkező pillanatnyi villódzás/csíkozódás kivizsgálása és javítása.
  - Mindkét játékos kezdésekor jelentkezik, későbbi játékosváltásokkor nem.
  - A Godot szerkesztőn kívül is reprodukálható, Forward+ és Compatibility renderelővel egyaránt.
  - Bekapcsolt VSync mellett a 30 és 60 FPS-es korlátozás sem szünteti meg.
  - Kikapcsolt VSync mellett nem jelentkezett; ez kerülőmegoldás, nem igazolt kiváltó ok.
  - Vizsgálandó a jelenetváltás, a grafikus inicializálás és a megjelenítési szinkronizáció kapcsolata.
  - Tesztkörnyezet: Linux Mint, X11, NVIDIA GTX 1660 SUPER, NVIDIA 595.112.07, Godot 4.7.
  - Ideiglenes kerülőmegoldás: `godot --path . --disable-vsync --max-fps 60`.
- [ ] Érvénytelen játékállapot esetén egyértelmű felhasználói hibajelzés kialakítása.
  - Az eltérő kézméretű hibás állapotban a vezérlő jelenleg a DRAWING fázisban állítja meg a játékot, külön felhasználói hibajelzés nélkül.

## 8. Vizuális és hangélmény

### 5. mérföldkő – Megjelenés és játékélmény

- [ ] Lapok kiosztási animációja.
- [ ] Lapok kijátszási animációja.
- [ ] Ütés elvitelének animációja.
- [ ] Talonból húzás animációja.
- [ ] Felhasználói visszajelzések fejlesztése.
- [ ] Hanghatások hozzáadása.
- [ ] Hangerő-beállítások.
- [ ] Animációs sebesség beállításának vizsgálata.
- [ ] A felhasználói felület vizuális finomítása.

Az animációk és hanghatások nem módosíthatják
a játéklogikát vagy a mérkőzés eredményét.

## 9. Online többjátékos mód

### 6. mérföldkő – Hálózati játék

- [ ] Hálózati architektúra megtervezése.
- [ ] A kapcsolat létrehozásának megtervezése.
- [ ] Szerver- és kliensszerepek meghatározása.
- [ ] A hiteles játékállapot kezelése.
- [ ] Játékállapot szinkronizálása. Importált állapot esetén külön validáció szükséges; a szinkron jelzésből indított vezérlési műveleteket a jelenlegi védelem elutasítja.
- [ ] Játékosok műveleteinek ellenőrzése.
- [ ] Az ellenfél rejtett lapjainak védelme.
- [ ] Kapcsolat megszakadásának kezelése.
- [ ] Újracsatlakozás lehetőségének vizsgálata.
- [ ] Online játék felhasználói felülete.
- [ ] Hálózati és integrációs tesztek.
- [ ] Teljes online mérkőzések tesztelése.

A konkrét hálózati technológia kiválasztása
külön tervezési feladat.

## 10. Kiadás előkészítése

### 7. mérföldkő – Stabil kiadás

- [ ] Teljes regressziós tesztelés.
- [ ] Teljesítmény ellenőrzése.
- [ ] Hibás játékállapotok tesztelése.
- [ ] Felhasználói felület végső ellenőrzése.
- [ ] Támogatott platformok meghatározása.
- [ ] Exportálási beállítások elkészítése.
- [ ] Felhasználói dokumentáció.
- [ ] README.md aktualizálása.
- [ ] Verziószámozás kialakítása.
- [ ] Első stabil kiadás elkészítése.

## 11. Jelenleg nem tervezett funkciók

- Négyszemélyes páros játékmód.
- Több leosztásból álló mérkőzés.
- Külön 1/2/3 meccspontos rendszer.
- 5 vagy 10 meccspontig tartó mérkőzés.

Ezek kizárólag a projekt tulajdonosának
jóváhagyásával kerülhetnek vissza az ütemtervbe.

## 12. Feladatok lezárásának feltételei

Egy fejlesztési feladat akkor tekinthető késznek, ha:

- A meghatározott követelmények teljesülnek.
- A módosítás nem sérti a GAME_RULES.md szabályait.
- A kapcsolódó automatizált tesztek sikeresek,
  amennyiben rendelkezésre állnak.
- A szükséges manuális ellenőrzések megtörténtek.
- Az ismert fennmaradó problémák dokumentálva vannak.
- A projekt tulajdonosa elfogadta a módosítást.

A statikus forráskód-ellenőrzés önmagában nem
helyettesíti a tényleges tesztfuttatást.

## 13. Az ütemterv karbantartása

Az elvégzett feladatokat be kell jelölni.

Új feladatok a projekt tulajdonosának
jóváhagyásával adhatók hozzá.

A Codex nem kezdheti meg automatikusan
a következő fejlesztési feladatot.
