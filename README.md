# Zsírozás (Godot 4.7, MVC)

Magyar Zsírozás / Zsír kártyajáték két emberi játékos számára, egy eszközön (hotseat, pass & play).

A projekt hivatalos szabályait a [GAME_RULES.md](GAME_RULES.md) tartalmazza. Eredeti szabályforrás: https://www.pagat.com/sedma/zsirozas.html.

## Futtatás

1. Importáld a `project.godot` fájlt a Godot 4.7 szerkesztőbe.
2. Indítsd el a játékot az F5 billentyűvel vagy a Play gombbal.
3. A főmenüben válaszd az Új játék lehetőséget.

Parancssorból a projekt gyökérkönyvtárában: `godot --path .`.

## Játékszabályok röviden

- Egy mérkőzés egyetlen leosztásból áll, 32 lapos magyar kártyával.
- Az osztó véletlenszerűen kerül kiválasztásra. Mindkét játékos négy lapot kap, a talonban 24 lap marad. Az osztó ellenfele kezd.
- A hívó bármelyik saját lapját kijátszhatja. A válaszoló köteles válaszolni, de nincs színkövetési vagy fogási kötelezettség.
- Az eredeti hívott ranggal egyező lap vagy hetes fog. Hetes hívásakor csak hetes fog. Az eredeti rang a párbaj alatt változatlan.
- Ha a válaszoló fog, a hívó folytathatja a párbajt fogó lappal, amennyiben rendelkezik ilyennel és a válaszolónak is maradt lapja. A folytatás nem kötelező. Minden folytatásra válaszolni kell.
- Ha a válaszoló nem fog, a hívó nyer. Ha a válaszoló fog és a hívó nem folytatja vagy nem folytathatja, a válaszoló nyer. A nyertes az ütés összes lapját elviszi.
- Lezárt ütés után a nyertessel kezdve, egyesével felváltva húznak négy lapig vagy a talon kiürüléséig. A nyertes lesz a következő hívó.
- Az ász és a tízes 10 pontot ér, minden más lap 0 pontot. A teljes pakli 80 pontot ér.
- A mérkőzés akkor ér véget, ha a talon és mindkét kéz üres, nincs nyitott ütés, és mind a 32 egyedi lap a vitt lapok között található. A megmaradt lapok automatikus jóváírása tilos.
- A több pontot szerző játékos nyer. 40–40 esetén az utolsó ütés nyertese győz.
- Kopasz: 80 pont, de az ellenfél is vitt lapot. Csupasz: mind a 32 lap megszerzése. A két minősítés kizárja egymást.

## Kezelőfelület

- Húzd a saját, alul látható lapodat az asztal közepére.
- Játékosváltáskor add át a gépet, majd a soron következő játékos nyomja meg a Felfedés gombot.
- A Folytatod? kérdésnél az Igen választás után fogásra alkalmas lapot kell kijátszani; a Nem átengedi az ütést.
- A talonból húzás automatikus.

## Architektúra (MVC)

```
scripts/
  model/          <- tiszta adat + szabálylogika, semmilyen Node-függés
    card_data.gd      Suit/Rank enum, érték, rang-egyezés (hetes = vad lap)
    deck.gd            32 lapos pakli / talon
    player_model.gd    kéz, megszerzett lapok, pontszám
    trick_state.gd      az éppen zajló (több körös) ütés állapota
    game_model.gd        teljes játékállapot, fázisok (enum Phase)

  controller/
    game_controller.gd  a játékmenet állapotgépe - EZ ismeri a szabályokat.
                         Publikus API: start_new_game(), try_play_card(),
                         decide_continue(). Signalokkal értesíti a View-t.

  view/           <- csak megjelenítés, sosem módosítja közvetlenül a Modelt
    card_view.gd        egy lap képe + drag&drop
    hand_view.gd         egy kéz sora (nyitva vagy hátlappal)
    trick_area_view.gd    az asztal közepe / drop-zone
    score_panel.gd        pontszám + talon kijelző
    handoff_overlay.gd    "add tovább a gépet" képernyő
    continue_prompt.gd    "Folytatod?" Igen/Nem
    game_view.gd           a Game.tscn gyökere - összeköti a fentieket
    main_menu_view.gd, result_view.gd

  autoload/
    scene_manager.gd     jelenetváltás (főmenü / játék / eredmény)

scenes/
  main_menu.tscn, game.tscn, result_screen.tscn
  (mindegyik csak egy gyökér Control + a hozzá tartozó script - a teljes
   UI-t a script építi fel _ready()-ben, hogy ne kelljen kézzel .tscn
   fájlokat szerkeszteni)

assets/cards/    <- 32 lap + hátlap, forrás:
  https://github.com/tomasdrus/hungarian-playing-cards (cards-medium,
  181x293px, átlátszó PNG). FONTOS: a repo-ban nincs feltüntetve
  explicit licenc az eredeti README szerint. A felhasználási
  és terjesztési jogosultságot tisztázni kell a szerzővel;
  a licenc jelen vizsgálat során nem lett ellenőrizve.
```

## Automatizált tesztelés

A natív GDScript tesztcsomag külső tesztkeretrendszer nélkül futtatható:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

A legutóbbi fejlesztői futtatás eredménye: T001–T011, 11/11 sikeres tesztcsoport, 0 kilépési kód. A tesztek többek között a paklit, a lapkijátszást, a párbajt, a húzást, a mérkőzés végét, a játékállapot-invariánsokat és a győzelmi minősítéseket ellenőrzik. Ez nem jelent minden lehetséges állapotot lefedő tesztelést.

A T005 az ütés lezárásakor a `trick_ended` és `scores_changed` jelzések pillanatában is ellenőrzi a 32 lap meglétét és egyediségét. A javítás után a célzott manuális ellenőrzések is sikeresek voltak (8/8).

A T009 az érvénytelen osztó- és játékosindexeket, a T010 a szinkron signalokból indított újrabelépés elutasítását és a szabályos folytatást, a T011 a sérült végpakli elutasítását ellenőrzi. A végső manuális ellenőrzés 10/10 sikeres volt. A 2. mérföldkő tervezett ellenőrzései teljesültek.

## Ismert korlátok

- Jelenleg csak helyi kétjátékos mód érhető el; AI és online mód tervezett.
- Nincs lapmozgási animáció vagy hang.
- Új mérkőzés indításakor egyes grafikus környezetekben pillanatnyi villódzás jelentkezhet. A kiváltó ok nem ismert. A tesztelt környezetben működő kerülőmegoldás: `godot --path . --disable-vsync --max-fps 60`.
- Hibás játékállapot esetén a vezérlő leállíthatja a játékmenetet külön felhasználói hibajelzés nélkül.
- Az ütést lezáró utolsó lapnak nincs garantáltan külön megjelenített képkockája; javítása a 3. mérföldkő feladata.
- A szinkron signalokból indított beágyazott vezérlési műveleteket a vezérlő elutasítja. A későbbi AI- és online műveleteket az aktuális művelet befejezése után kell indítani. A védelem nem helyettesíti a későbbi modellimport ellenőrzését.

## Fejlesztési ütemterv

A részletes feladatokat a [ROADMAP.md](ROADMAP.md) tartalmazza. A fejlesztési irányelveket az [AGENTS.md](AGENTS.md) rögzíti.

A következő fő célok: a helyi felhasználói felület javítása, számítógépes ellenfél, vizuális és hangélmény, online kétjátékos mód, stabil kiadás.

Négyszemélyes mód, több leosztásos mérkőzés és külön meccspontozási rendszer jelenleg nem tervezett.
