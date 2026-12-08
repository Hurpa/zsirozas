# Zsírozás – fejlesztési útmutató

## Projekt

- Magyar Zsírozás kártyajáték.
- Játékmotor: Godot 4.7.
- Programozási nyelv: GDScript.
- Fejlesztői környezet: Linux Mint, VSCodium.
- Verziókezelés: Git és GitHub.

## Architektúra

- Őrizd meg a meglévő Model–View–Controller jellegű struktúrát.
- A játéklogika legyen elkülönítve a megjelenítéstől.
- A meglévő kódot részesítsd előnyben a teljes újraírással szemben.
- Kövesd a projekt meglévő elnevezési és formázási konvencióit.

## Kódminőség

- Használj Godot 4.7-tel kompatibilis GDScript kódot.
- Törekedj egyszerű, olvasható és karbantartható megoldásokra.
- Használj típusmegjelöléseket, ahol indokolt.
- Kerüld a szükségtelen függőségeket és absztrakciókat.
- Ne változtasd meg a játékszabályokat külön jóváhagyás nélkül.

## Fejlesztési munkamenet

- Csak az aktuális feladathoz szükséges fájlokat vizsgáld és módosítsd.
- Kerüld a teljes projekt ismételt elemzését.
- Kis, jól ellenőrizhető változtatásokat végezz.
- Összetett vagy több rendszert érintő módosítás előtt készíts rövid tervet, és várj jóváhagyásra.
- Ne módosíts a feladathoz nem kapcsolódó kódot.
- Bizonytalan követelmény esetén kérdezz, ne találj ki új követelményeket.

## Tesztelés

- Hibajavításnál lehetőség szerint készíts regressziós tesztet.
- Ellenőrizd a módosított kód működését.
- Különítsd el a ténylegesen lefuttatott teszteket a statikus ellenőrzésektől.
- Ne állítsd, hogy egy teszt sikeres, ha nem futtattad le.
- Ha nem lehetséges az automatizált ellenőrzés, adj rövid kézi tesztelési útmutatót.

## Git és biztonság

- A fejlesztés a development ágon történik.
- Ne módosítsd közvetlenül a main ágat.
- Ne válts Git-ágat, ne végezz commit, push vagy merge műveletet külön engedély nélkül.
- Ne törölj meglévő fájlokat külön engedély nélkül.
- Ne telepíts külső függőségeket jóváhagyás nélkül.
- Ne helyezz el jelszavakat, tokeneket vagy más titkos adatokat a repositoryban.

## Kommunikáció

- Magyar nyelven válaszolj.
- A válaszok legyenek tömörek és informatívak.
- A magyarázatok legyenek kezdő fejlesztő számára is érthetők.
- A feladat végén sorold fel a módosított fájlokat, a változtatások lényegét, a teszteredményeket és a fennmaradó problémákat.
- Ne kezdj automatikusan újabb fejlesztési feladatba.