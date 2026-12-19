# Munții de Sticlă · povestea

Lane-ul de poveste al regiunii `glass`: `../story.gd` plus acest folder. Textul jocului e în română; comentariile din cod sunt în engleză, ca în restul proiectului.

## Arcul

Al treilea clopot a șters-o pe Mărioara, fata Sandei, din toate amintirile, inclusiv din a lui Luca. Pe munte, sticla ia ce nu ține minte nimeni. Nu poate lua însă o amintire pe care o păstrează alt om viu. Ilinca ține minte în locul eroului ce alege acesta. Așa se leagă tema capitolului: cineva își amintește ce eroul nu mai știe.

1. **Bolnița Sfântului Ilie**
   - `shelter`: drumul prin pâclă.
   - `ruxandra`: călăuza cu oglinda de semn, pe care eroul o poate lua cu el sau nu.
   - `ilinca`: Ilinca lângă paturile bolniței.
   - `hospice`: lampa de veghe, pe tabla Light a lane-ului de interacțiuni.
   - `dobra` și `ledger`: condica, o deducție în 4 pași. Ea dezvăluie numele Vetei, a șaptea îngrijitoare, al cărei nume l-a luat clopotul acum paisprezece ani. Cheia leagă condica de pomelnicul Târgului.
   - `veta`: ce îi duce eroul Dobrei (condica, numele citit tare sau tăcerea).
   - `keepsake`: noaptea la vatră. Ilinca alege să păstreze drumul spre casă, fața lui Luca sau legătura lor (nunta, dacă au fost cununați).
   - `reflection`: luciul stâncii, cu ecourile din Copper.
2. **Urcușul**, de la `ascent` la podul cu șipci roșii. Eroul urcă pe tabla Ascent, unde alunecarea îl întoarce la loc sigur, fără moarte. Ieșirea aleasă hotărăște ruta.
   - **Cornul**:
     - `pass_guard`: Gavril pe poliță. Se rezolvă prin luptă, frânghie sau lumina Ruxandrei, dacă e călăuză.
     - `cairn`: momâia din vânt.
     - `guardian`: paznicul din cioburi. Se trece prin luptă, lumină întoarsă sau numele Vetei, dacă e cunoscut.
   - **Ocna**:
     - `nistor`: ocna rămâne închisă sau se lucrează în schimburi plătite.
     - `mine_guard`: troliul, prin luptă, pană sau Nistor.
     - `shift`: tabla schimburilor. E o deducție în 4 pași, iar la capăt Zmeul cel Bătrân spune câți au fost: doisprezece.
3. **Oglinzile**
   - `luca`: Luca iese din oglindă numai dacă alege singur.
   - `costea`: ce lasă Costea în oglindă. Pe orice rută, el își păstrează amintirea a ce i-a făcut lui Luca, de care are nevoie în capitolul Beyond.
   - `brothers`: mărturiile Fârtatului și ale Nefârtatului, cu răspunsurile 0 și 1 neschimbate.

Opționale:
- `gavril`: povestea lui Gavril la vatră.
- `petru`: Petru sub streașină, dacă a apărut `copper.petru`.
- `signal`: oglinda de semn întoarsă spre bolniță.
- `tally`: tabla schimburilor, pentru cine a urcat pe corn.
- `lamp`: întoarcerea la Dobra după frați.

Ruta pe care nu a mers eroul rămâne vizibilă ca ecou, nu ca sarcină obligatorie.

## Reguli

- Cele patru ID-uri livrate (`shelter`, `reflection`, `luca`, `brothers`) își păstrează `needs`, `kind` și valorile răspunsurilor. Ritmul nou stă doar în `after`, `route` și `either`, pe care le citește numai `Story.allows()`.
- **Salvări vechi.** O înregistrare care are un pas livrat de după `shelter`, dar nu are `glass.ruxandra` (`MARKER`), e capitol vechi. Ea rămâne pe drumul vechi în patru pași, iar scenele noi nu i se mai deschid. O salvare oprită la `shelter` continuă cu capitolul nou.
- Răspunsurile câștigate se arată numai când sunt posibile (`Facts.allows_answer`):
  - lupta, doar dacă lane-ul de lupte are `make_bout`;
  - lumina Ruxandrei, doar cu călăuză;
  - numele Vetei, după citirea condicii, chiar dacă Dobra a rămas în tăcere.
- Fiecare arenă permite ieșirea prin manevră (`counterplay_answers`), inclusiv când primești ajutor.
- Prompturile sunt doar dinamice, prin `page().prompts`, pentru că `catalog.page` nu suprascrie câmpurile statice.

## API

| Cine | Ce |
|---|---|
| `story.gd` | `TITLE`, `MARKER`, `EVENTS`, `allows(record,id)`, `added(id)`, `ready(data,id)`, `allows_answer(record,id,answer)`, `valid(data)`, `page(id,data)`, `reaction(id,answer,data)`, `echoes(data)` |
| `facts.gd` | `legacy(record)`, `bouts_ready()`, `route`, `guided`, `veta_known`, `keepsake`, `gavril`, `married`, `copper()`, `court()`, `echoes(data)`: chei pentru capitolele următoare (`route`, `veta`, `keepsake`, `guardian`, `mine`, `nistor`, `costea`, `signal`, `guide`, `rope`, `gavril`, `shift_read` etc.) |
| `scenes.gd` | tot textul în română: `page`, `prompts`, `lead_in`, `reaction` |
| `canon.gd` | `CAST` (mizele personajelor), `SITES` (repere de poveste), `PROPS` (decor suplimentar), `FACTS`. Stațiile folosite de joc vin din `world.gd`, iar distribuția din `people.gd::cast(data)`. |
| `ledger.gd`, `shift.gd` | deducții pe motorul `copper/story/steps.gd` |
| `puzzles.gd` | `BOARDS`, `try_start(game,id)`, pe `copper/story/board_view.gd` |
| `tests/fixture.gd` | `save(opts)`: o salvare chiar după Copper, construită prin Catalog; `prefix(data,id,answers)`: rezolvă evenimentele cerute de dinaintea lui `id` |

## Integrare

`Catalog` folosește `Story.ready/page/valid` și recompensele din `encounters.gd`. `Journey.resolve_bell` aplică `Story.allows_answer`. `Campaign` deschide planșele și luptele înaintea confirmării și arată reacțiile după salvare. `RegionSpace` montează decorul suplimentar și actorii din `People.cast/create_actor`; dialogul repetabil consultă aceeași distribuție. Tărâmul citește ecourile pentru mărturia lui Costea și pentru învoiala Zmeului. `beyond.veta` și `beyond.sima` păstrează întâlnirile și dau replici noi la întoarcere.

## Teste

```
godot --headless -s regions/glass/story/tests/story_test.gd [-- bank.json]
godot --headless -s regions/glass/story/tests/walk_test.gd -- <0..4>
```

- `story_test` e un test de graf. Pe 7 trasee de campanie anterioare, parcurge exhaustiv răspunsurile oferite, cu și fără opționale, apoi face 1500 de plimbări aleatorii. Verifică și salvările vechi, tablele, suprapunerea distribuției, încadrarea textului în dialog și pe butoane, și `prefix`. Cu argument, scrie banca de replici pentru voce.
- `walk_test` joacă în campania reală, de la tastatură. Cele cinci rute acoperă:
  - corn și ocnă, victorie cu arme, manevră și toate cele trei intrări asistate;
  - un Copper vechi;
  - reîncărcarea la mijloc de capitol;
  - scrieri eșuate și reîncercate, mărturiile Vetei și ale lui Sima și pragul spre Tărâmul Celălalt în ambele sensuri.
- Nu trebuie modificat codul pentru teste. Rulează-le într-o copie privată, cu `XDG_DATA_HOME` dedicat. Pentru capturi, setează `GLASS_CAPTURES` la un director existent și rulează `walk_test` cu randare Compatibility în loc de `--headless`.
