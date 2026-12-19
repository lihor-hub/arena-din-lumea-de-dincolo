# Târgul cu ziduri: Pe sub ferestre și Masa de judecată

**Pe sub ferestre** (`court.passage`) e o planșă de pătrundere în trei locuri, după ce alegi să-l ocolești pe Nae. Straja își face pasul când jucătorul se mișcă sau lucrează. Planșa arată unde calcă și până unde bate următorul felinar. În firide nu ajunge lumina, dar străjerul tot te prinde dacă îi ieși în cale. Ridici zăvorul, poți citi cererea lui Costea din curtea temniței și poți înveli veriga în pâslă înainte de a lua cheia. Cu cheia și fără pâslă, straja cercetează mai departe. Prinderea nu ia viață și nu schimbă niciun jurământ: reiei numai locul curent sau accepți să intri sub ochii străjii. Poți alege intrarea la vedere și înaintea primei mutări.

**Masa de judecată** (`court.testimony`) are trei capete de cercetare: existența Mărioarei, plata, răspunderea. Fiecare are două lanțuri de dovezi; trei foi legate nu ajung dacă nu răspund și unei împotriviri. Numărul cheii din condica străjii, obținut pe drumul nevăzut, schimbă prima verificare și poate fi depus din vreme. După mărturii, alegi ce ajunge întâi în fața Sfatului. Hotărârea despre cine ține pana (`court.verdict`) și alegerea despre copiile Ilincăi (`court.watch`) rămân separate.

Comenzile sunt și pe planșe. La pătrundere: WASD, săgeți sau clic pe locul alăturat; E sau clic la picioare pentru lucru. C acceptă intrarea la vedere atunci când apare butonul. La judecată: trage foaia în buzunar, ori alege cu 1–8 / clic și pune cu Z X C V / clic. E supune dovada cercetării sau o înmânează Sfatului. H arată un indiciu, R reia locul sau mărturia curentă, Esc părăsește planșa. Nu există cronometru. O planșă părăsită se reia de la început. Intrarea confirmată și mărturia înmânată sunt evenimente obișnuite de salvare; nu există fișiere laterale și nu se schimbă poziția de revenire.

## Legare la campanie

`Campaign._interact_bells()` apelează `CourtInteractions.try_start(self,id)` după căutarea evenimentului disponibil, înaintea dialogului generic. Modul `court_activity` folosește `_screen` ca să oprească mersul și să arate cursorul. La ieșire folosește `_walk`, iar la rezultat `_resolve_bell(id, answer)`. Nu trebuie legate separat tastele în campanie. `try_start` cere modul `walk`, locul și etajul corect, disponibilitatea și numărul corect de rezultate în catalog. Disponibilitatea din Catalog folosește `Story.ready`, inclusiv alegerea lui Nae.

| Eveniment existent în `court/story.gd` | Rezultate stabile |
| --- | --- |
| `court.passage` la `court.laundry` | `0` intrare necunoscută străjii; `1` intrare la vedere / acceptă să fie dus de strajă |
| `court.testimony` la `court.witness` | `0` cartea de botez; `1` anii răzuiți; `2` mărturia lui Costea |

Nu schimbă `court.register=0`, `court.watch`, `court.verdict` sau `needs` ale oricărui eveniment existent. `Story.echoes` și urmările narative citesc aceleași valori ca în capitol. `CourtInteractions.page('court.testimony', data)` poate descrie mărturia pusă în față după salvare; nu înlocuiește pagina narativă a hotărârii.

## Probe

După importul Godot 4.5.1 într-o copie privată cu `XDG_DATA_HOME` separat:

```sh
godot --headless -s regions/court/interactions/test_interactions.gd
godot --headless -s regions/court/interactions/test_interactions.gd -- --campaign
```

Prima probă folosește evenimente de tastatură, clic și tragere în viewport. A doua folosește campania, mersul, cele trei clase și salvarea reală din copie. Include prinderea și reluarea, intrarea la vedere, nepotrivirea dovezii, împotrivirea fără răspuns, părăsirea și toate cele trei mărturii. Numărul de mutări ale căutării automate nu este timp de joc uman.
