# Satul uitat · decor și trasee

Din Muchia de sticlă vezi clopotnița, cu buza clopotului întoarsă în sus. Fântâna arată celălalt sat. Gârla desparte livezile și prispele de război, roata olarului, priveghi și atelierul lui Iovan. Podul din mijloc este scurtătura; podul de scânduri ține ulița clopotarului aproape de olărie, iar vadul cu făgașe leagă roțile lui Achim de turnătorie. Cele șase case au câte două uși practicabile și mobilier în jurul căruia se poate umbla. Masa celor două hotare și poteca spre piață încheie traseul.

## Contract

- `../world.gd::FLOORS.village` rămâne singurul etaj. `beyond.entry` și `beyond.home` păstrează ID-urile de prag; perechile și condițiile de trecere aparțin `Catalog`. Nu sunt câmpuri de salvare noi.
- `layout.gd` este sursa amprentelor: maluri, lățimi, goluri de ușă, planșee, prispă și mobilier. Primele patru amprente sunt apa din planul `BellsUI`. Toate punctele sunt pe cota de mers Y=0. Vizual albia coboară sub cota de mers; apa nu este vad în afara celor trei treceri.
- `village.tscn` și `village.gd` construiesc decorul original, din sursă, fără modele externe. `rooms.gd` folosește dimensiunile acelorași încăperi. Mesh-urile statice se grupează și se refolosesc în sesiune. `RegionSpace` păstrează grila, mersul, camera, personajele și marcajul; scena își ascunde numai geometriile de rezervă ale gazdei.
- Locurile pentru capitolul extins sunt `beyond.well`, `beyond.spindle`, `beyond.sluice`, `beyond.pages`, `beyond.wall` și `beyond.belfry`. Cele trei poduri au repere de hartă separate. `world.gd` nu hotărăște când se deschide un eveniment.
- Rândurile condiționate `props` transmit scenei doar rezultatele înscrise în registru, prin `layout_state`, la fel ca în Munți. La refacerea scenei revin starea zăvorului și a albiei, filele, funia, luminile, urmele celor trei clopote și recuzita jurământului. Pentru Moarte, prezența lui Luca în distribuția restaurată de `people.gd` deosebește masa lui de locul căruțașului. Nu pornește niciun dialog și nu se schimbă vreo alegere la încărcare.

## Probă

Într-o copie privată importată cu Godot 4.5.1 și `XDG_DATA_HOME` izolat:

```sh
godot --headless -s regions/beyond/world/tests/world_test.gd -- '' 0
```

Ultimul argument este meșteșugul (`0–2`). Într-o sesiune grafică, pune calea dosarului de capturi în locul șirului gol. Proba montează registre de test, trece prin ancorele originale, folosește `Valley.plot` și mersul fizic, verifică încăperile și cadrul de conversație, isolează fiecare pod, încearcă rotații de cameră la praguri și alege un reper din hartă. Nu este o parcurgere a poveștii și nu măsoară durata de joc uman.
