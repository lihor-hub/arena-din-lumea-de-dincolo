# Câmpia de Aramă · povestea

`../story.gd` deține `TITLE`, `EVENTS`, regulile de ritm, `page`, `valid` și `echoes`. Textul scenelor e în `scenes.gd`. Faptele derivate sunt în `facts.gd`. Distribuția, locurile, decorul care se schimbă și faptele stabilite sunt în `canon.gd`. Catalogul de subtitrări este în `voices.gd`. Planșele poveștii sunt `tracks.gd` (urmele convoiului), `tally.gd` (răbojul întreg) și `cast.gd` (vatra după obște), toate pe motorul `steps.gd` și afișate de `board_view.gd`. Intrarea în planșe e în `puzzles.gd`.

## Arcul · Morții pe care îi pot numi

A treia bătaie de la Sânziene n-a căzut în vale, ci în luncă. Clopotul Învoielii a chemat numele din cea mai nouă aramă: placa de clopot pe care căruțașul Achim a încărcat-o cu mâinile goale. Vameșii Banului Stroe au oprit convoiul la Digul Rupt, așa că placa n-a ajuns la clopot. Bătaia a rămas neîntreagă, Achim a rămas pe jumătate aici, fără nume, iar apa de dincolo de hotar urcă noaptea. Aceeași aramă trebuie să țină stăvilarul și să întregească clopotul.

1. **Foile și răbojul.** Foile minerilor. Ilinca a numărat copiile și știe că bătaia n-a luat pe nimeni din vale. Rada și birul Zmeului, apoi răbojul despicat: lipsește o întoarcere și celălalt om. Șerban spune ce placă a plecat. Lina măsoară apa care crește fără ploaie.
2. **Convoiul.** Planșa *Urmele convoiului* (făgașe, copite, drumul vechi). La frână: lupta `convoy`, pândarul pus la roată sau loc la obște pentru vameși, fără luptă. Planșa de pe grind (`copper.convoy`, a culoarului de interacțiuni). La Oana, omul fără nume. Placa ține palma lui și glasul care strigă boii, Joian și Plăvan. Numele boilor îl opresc din ticăit și îi dă jumătatea lui de răboj. Planșa *Răbojul întreg* arată ACHIM. Omul își recunoaște numele de pe răboj sau prin cana mamei; dacă i-l citești tu, îl poartă împrumutat. Ilinca hotărăște singură dacă îl scrie în copii.
3. **Stăvilarul.** Cearta pentru aramă, apoi planșa stăvilarului (culoarul de interacțiuni). Recuperarea carului dă două soluții pentru prag. Scoabele păstrează placa. Dacă și-a recunoscut numele, Achim poate da placa la prag și păstra scoabele pentru gospodării. Votul `copper.braces` precede proba apei. Dacă carul a rămas la țăruș, Tudora oferă fier din podul vechi. Fără aramă, stuful merge sub apă și placa rămâne la obște. Maica de Aramă se ridică de sub roată: lupta `guardian`, plăcuța dată de bunăvoie sau roata legată de Lina. Pe ramura cu stuful sub apă urmează roțile digului (lupta `levee`) sau oamenii pe acoperișuri.
4. **Obștea și focul.** Foaia sau turnătura lui Luca (`copper.forge`, neschimbat). Dacă placa e întreagă, Pavel, Oana și Tudora își spun cuvântul la `copper.assembly`. Cine i-a ascultat pe Petru și pe frați aduce și mărturiile lor. La `copper.obste`, placa merge **la clopot**, **la case** ori în **limba de strajă**. Ultima cere consimțământul lui Achim, solzul și metal suplimentar. `copper.cast` cere două operații cu același foc și sprijin. După ele, oamenii răspund hotărârii. Dacă placa a intrat în prag, Oana își recunoaște fiul la vatră. La final, foaia cea nouă a minerilor și dalta lui Luca spre creastă.

Opțional: șorțul lui Luca, cana Oanei, Pavel (omul vămii), Tudora, solzul Zmeului, piatra Fârtatului și a Nefârtatului, însemnarea și glasul lui Petru. Opționalele stau după scenele cerute în `EVENTS`: la un loc comun, **E** deschide întâi scena cerută.

## Reguli în evenimente

- `after`, `route`, `either` ca în Târg. `when` numește un predicat din `facts.gd`: `plate_whole`, `plate_melted`.
- `needs` rămân minime, ca salvările să se valideze. Ordinea poveștii stă în `after`, verificată numai de `Story.allows`.
- ID-urile livrate (`names`, `petru`, `petruvoice`, `toll`, `forge`, `trail`) își păstrează `needs`, felul și răspunsurile. `copper.forge` primește `after: copper.guardian`, iar `copper.trail` primește `after: copper.sheet`.
- O salvare care a terminat `copper.trail` fără `copper.ilinca` (`MARKER`) e un capitol vechi încheiat. Drumul spre creastă rămâne deschis în salvarea originală. Din meniul Salvări se poate crea o copie într-un loc liber, cu alegerea de la vatră păstrată. O salvare veche oprită la jumătate continuă cu scenele noi. Un rezultat la stăvilar fără `copper.braces` păstrează costul vechi.
- `combat` și `counterplay_answers` sunt citite de `copper/encounters.gd`. Fiecare luptă are un răspuns fără luptă în `prompts`: `copper.convoy_guard=2`, `copper.guardian=2`, `copper.levee_guard=2`.
- Răspunsurile câștigate: `copper.achim=2` cere `copper.cup`; `copper.obste=2` cere `Facts.tongue_possible`. `Story.page` le oferă doar atunci; `Story.valid` le respinge în salvări.

## API

- `Story.ready(data,id)`, `Story.allows(record,id)`, `Story.allows_answer(record,id,answer)`, `Story.valid(data)`, `Story.page(id,data) -> {speaker, words, prompts?, lead_in?}`. Pentru planșele și luptele culoarelor vecine, `page` folosește pagina culoarului (`people`, `interactions`, `encounters`), apoi `Scenes.BACKUP`.
- `Story.echoes(data)` e gol până la `copper.sheet`. Apoi întoarce `plate` (`sluice`, `bell`, `melted`, `tongue`), `achim_taken`, `achim_named_self`, `mother_remembers`, `border_paid`, `watch_tongue`, `toll_men` (`beaten`, `working`, `seated`), `copper_recovered`, `sluice_fitted`, `reeds_flooded`, `roofs_flooded`, `maica` (`torn`, `given`, `bound`), `zmeu_heard`, `brothers_read`, `luca_design_seen`, `ilinca_copied`, `toll_man_heard`.
- `Canon.cast(data)` adaugă la distribuția montată de `RegionSpace` omul fără nume, Achim, Maica după probă și Pavel. Achim dispare numai după ce obștea îl trimite la clopot și jucătorul încheie turnarea. `Canon.PROPS` sunt rânduri de decor la sol, în formatul `RegionSpace`, legate de evenimente. `Canon.CAST`, `Canon.SITES` și `Canon.FACTS` sunt pentru celelalte culoare.
- `Story.reaction(id, answer, data)` oferă pagini după confirmare. `lead_in` oferă pagini înainte de alegere sau planșă. Numai evenimentul confirmat intră în salvare. `Voices.bank()` exportă variantele de text din aceste scene și din paginile evenimentelor pentru înregistrare.
- `Puzzles.try_start(game,id)` deschide `copper.tracks`, `copper.join` și `copper.cast`. Planșa nu salvează nimic până la **E** final, care trece prin `Campaign._resolve_bell(id,0)`.

## Legare în joc

`Catalog` folosește `Story` pentru pagini, urmărire și validare. `Campaign` încearcă planșele și luptele înaintea confirmării generice. `Journey` verifică răspunsurile câștigate și calculează plata cu aceeași funcție la acordare și la citirea salvării. `RegionSpace` adaugă distribuția și decorul din `Canon`. Cana și solzul au puncte proprii, ca să le poți cerceta înaintea alegerii pe care o pot schimba. `tests/bells_test.gd` verifică separat registrele vechi terminate și parțiale.

## Probe

Rulează într-o copie privată importată, cu `XDG_DATA_HOME` privat.

```sh
godot --headless -s regions/copper/story/tests/story_test.gd [-- bank.json]
for r in 0 1 2 3; do godot --headless -s regions/copper/story/tests/walk_test.gd -- $r; done
```

- `story_test` joacă toate combinațiile de hotărâri de hotărâri, cu și fără opționale, plus 4.000 de parcursuri aleatoare cu stări de Târg diferite. Verifică dacă toate ajung la creastă fără fundături și dacă **E** deschide scena urmărită. Verifică dacă textele încap în caseta de dialog și planșele în butoane, dacă banca acoperă tot ce se întâlnește în joc, dacă ID-urile livrate și salvările vechi își păstrează sensul și dacă fiecare pas greșit de planșă își spune motivul.
- `walk_test` pornește dintr-o salvare a Târgului, trece prin călăuză sau prin fântână, merge la obiective, deschide harta și jurnalul și joacă toate planșele traseului din taste. Pornește și confirmă luptele din taste; mișcarea și atacurile din lupte rulează prin simulatorul luptei, de la pozițiile de intrare. Reîncarcă la mijloc, verifică plata unică și trece prin Munții de Sticlă și Tărâm până la jurământ, apoi se întoarce în Câmpie. Nu injectează rezultatele planșelor sau ale luptelor.
