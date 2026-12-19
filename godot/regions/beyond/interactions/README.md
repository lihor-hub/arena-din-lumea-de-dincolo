# Lucrări la hotar

**Războiul de la prag (`beyond.table`).** Întinzi pânza pe care Mărioara își va scrie singură numele. Prinde ochiurile păstrate, schimbă partea urzelii unde se leagă de bătaia precedentă și împarte locul liber fără bucle slabe. Cinci bătături țin pânza; o a șasea, opțională, prinde pânza de cui. Culorile sunt doar orientative: semnele și textul arată regulile. A/D sau ←/→ aleg firul, W/S sau ↑/↓ trec suveica deasupra/dedesubt. Se poate lucra și prin clic. E bate rândul, apoi lasă pânza fetei; U desface un ochi, R reia rândul, H arată un indiciu, F începe sau lasă cheotoarea. Cheotoarea e o urmă în planșă, nu încă un fapt salvat.

**Masa celor două hotare (`beyond.parley`).** Iovan probează puntea fără cuiul numelor. Apoi poți încerca arama cu leafă (greutate, două poduri cuplate, cântar, răboj vizibil) sau straja (mută pe rând doi oameni; sprijină grinda celuilalt până trece, aprinde ambele felinare). Dacă ai întâlnit căruțașul dincolo, poți întări scândura de lângă car înainte să treci cu greutatea. Zăvorul și schimbul nu redeschid poarta zidită. WASD, săgeți sau clic pe locul vecin mută; E lucrează la piesă, Q dă mutarea celuilalt, U întoarce o mutare, R reia proba, H arată un indiciu, N așază proba la loc pentru a încerca cealaltă. C trimite la obște numai o probă terminată. Încercarea e un model, nu o nouă plată. Esc lasă lucrarea fără rezultat; niciuna dintre planșe nu are cronometru.

## Legături

- În `Campaign._open_bell_event`, după prologul dialogat și înainte de deschiderea dialogului generic: `if Bells.REGIONS.beyond.inspect.try_start(self,id): return`.
- `try_start(game,id)` verifică locul, regiunea, urmărirea, disponibilitatea și numărul de răspunsuri. `page(id,data)` expune introducerea războiului și citește urma aleasă în Munți. Masa păstrează introducerea și replicile din `beyond/encounters.gd` prin `Catalog.page`.
- Confirmarea folosește `_resolve_bell(id,answer)` și reîncercarea atomică a campaniei: `table=0`; `parley=0` aramă și leafă, `parley=1` strajă și zăvor. Pânza terminată deschide `beyond.name`. Masa păstrează accesul la Legământ și ramurile existente. Nu se scrie starea planșei în salvare. Niciun rezultat livrat anterior nu se repetă.
- Într-o salvare veche care a trecut de război fără fântâna nouă, masa păstrează învoiala prin dialog. Preseturile exclud probele din pachetele de distribuție.

## Probă

Cu Godot 4.5.1, într-o copie privată importată și cu `XDG_DATA_HOME` izolat:

```sh
for stil in 0 1 2; do
  godot --headless -s regions/beyond/interactions/tests/boards_test.gd -- "$stil"
done
```

Proba verifică toate continuările de rând, ramura asistată de Achim, cele două probe ale Zmeului, refuzul mișcărilor nesigure, comenzile în viewport, ieșirea fără confirmare, reîncărcarea, o scriere eșuată și reîncercată, și reintrarea dintr-un jurământ vechi. Verificarea nu măsoară jocul uman.
