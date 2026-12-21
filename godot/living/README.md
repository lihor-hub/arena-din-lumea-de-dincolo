# Munca de zi cu zi în Vale

- Lângă ulița judelui, doi săteni potrivesc surcelele și le lasă pe poliță. În dosul tarabelor, o vânzătoare îndreaptă sulurile de pânză înainte ca ajutorul ei să le ducă la lada de marfă. Aceeași tavă trece din mână în mână și se întoarce goală; marfa rămâne acolo. După o rundă, perechea se odihnește lângă banc, fără să tot care aceeași marfă în fața jucătorului.
- Sătenii sunt decor, nu apar în lista de personaje cu dialog și nu au coliziuni. Recuzita joasă și traseele de 1,5 m sunt plasate în afara drumului, a punctelor de misiune și a horei. Sătenii ridică privirea la apropiere și își termină pasul înainte să aștepte; reiau lucrul dacă drumul le e liber.
- Sărbătoarea, tăcerea și căutarea din **Trei clopote** lasă curțile fără lucrători, dar cu uneltele la locul lor. După deznodământ se redeschide târgul; satul rămâne liniștit în finalul de pomenire. O vizită începe în raza de 18 m și se încheie dincolo de 22 m. Pauza, interioarele, portretul, dialogul apropiat, vânătoarea și celelalte regiuni nu avansează lucrul. Nimic nu se scrie în salvare.

`yard.gd` interpretează faza din `Valley.set_task` și primește pozițiile eroului și camerei din `Valley._process`. `work.gd` folosește `Folk` și `Tailor.fit`, inclusiv încheieturile, tălpile și hainele Atelier. Prop-urile folosesc două forme primitive și o paletă partajate. Lucrătorii nu au callback de proces propriu: perechea trează se pozează împreună pentru predare, iar cea adormită nu e evaluată. Hora originală nu este modificată.

## Meșterii de la locul lor

- **Manea, la fierărie.** Lucrează la o nicovală mică pe butuc, lângă locul lui obișnuit: patru lovituri pe față, trage vergeaua spre corn, mută palma spre capătul scurt al cozii și îndoaie vârful din două lovituri ușoare, ridică la ochi cârligul, îl agață, mătură pilitura cu dosul palmei și ia altă vergea din găleată. Al cincilea cârlig umple șina: în loc să măture, strânge tot mănunchiul în pumn și îl lasă în cutia adâncă de sub ea. Niciun cârlig nu dispare la vedere. Nicovala din pridvor și ciocanul de pe ea nu sunt atinse.
- **Grigore, grăjdarul** (nu Grigore scribul). Mătură pleava. Când murgul stă într-adevăr lângă grajd, fără călăreț și oprit la mai puțin de 12 m, umple o dată traista cu ovăz și o atârnă în cui. O pregătește; nu hrănește și nu țesală prin perete. Butoiul stă în față, puțin la stânga, iar stâlpul cu cuiul în spatele umărului drept, ca gesturile să se vadă dinspre ușă. O traistă plină rămâne plină: runda se reia abia după ce eroul a trecut de 22 m.
- Amândoi își păstrează locul, vocea și misiunile. Când eroul se apropie ori începe un dialog, se întorc spre el în cel mult o treime de secundă, cu ceasul oprit la gestul curent, apoi continuă de acolo. Ce au în mână rămâne în mână: traista plină atârnă dreaptă lângă șold, cupa stă orizontal, mătura se sprijină lângă picior, cârligul coboară lângă coapsă. O lovitură întreruptă nu sună. Sunetele sunt pozițional 3D, discrete, și ascultă de comutatorul de sunet. Nimic nu intră în salvare și nicio misiune nu așteaptă după ei.

`craft.gd` ține ceasul, amestecul cu postura obișnuită, contactele și sunetele sintetizate; `smithy.gd` și `stable_chores.gd` descriu gesturile. Mâna și unealta sunt rezolvate dinspre punctul de contact, deci fața ciocanului ajunge pe vergea prin construcție. `Folk` nu rescrie fiecare articulație, așa că `unwork()` îi înapoiază postura proprie înaintea fiecărui cadru.

Nimic din ce se desenează nu are voie să sară. Fiecare drum al mâinii începe unde s-a încheiat cel dinainte, iar măturatul și hrana au aceeași poză la capete. Trunchiul se întoarce în `BLEND`; brațele, cu unealta în ele, ajung în `ARMS`, și ceasul pornește abia când au ajuns. Salturile din postura obișnuită a lui `Folk` sunt parcurse cu viteză mărginită (`EASE`). La o schimbare de capitol, runda reîncepe printr-o trecere (`FADE`), nu printr-o tăietură. Dincolo de 22 m Manea doar se oprește și continuă de acolo.

Grigore lucrează înăuntru, la locul lui: se vede prin ușa deschisă, venind dinspre murg, nu prin pereți.

## Verificare

Într-o copie privată a `godot/`, fără `.godot`, cu directoare XDG private, pe Godot 4.5.1:

```sh
godot --headless --editor --import --path "$PROJECT"
godot --headless --path "$PROJECT" -s tests/living_test.gd
godot --headless --path "$PROJECT" -s tests/settlement_test.gd
godot --headless --path "$PROJECT" -s tests/settlement_motion_test.gd
```

Pentru capturi reale, rulați același script în fereastră la `--resolution 1280x720`, cu `-- --captures "$OUT"` (`$OUT` trebuie să existe). Generează comparații din camera jocului și cadre apropiate ale fiecărui gest. `-- --timing "$OUT"` produce `timing.csv`: blocuri încălzite, în ordine alternativă, cu trecere activă, pauză și simulare în afara razei, în același cadru. `living_us` măsoară actualizarea curților pe CPU; `frame_us` include întregul cadru randat, nu doar curțile. Pentru măsurători folosiți un display privat și lock-ul GPU.

Probă la 1280×720, Forward+ pe Linux / Intel RPL-S, 360 cadre pe scenă și stare: actualizarea curților a luat **0,182–0,187 ms median activ**, **0,012 ms în afara razei** și **0,005 ms în pauză**. Mediana cadrului complet a fost 25,36/25,22 ms în sat și 20,32/19,99 ms la târg (activ/pauză). Este o probă locală cu cameră fixă, nu o garanție de FPS sau o măsurătoare pe Mac.

Dacă se mută tarabele sau se schimbă ulițele, rulați din nou verificările de degajare și cadrele din camera jocului. Testul verifică tălpile în mers drept; întoarcerile scurte folosesc pivotare, nu un planificator de pași.

`settlement_test.gd` pornește campania reală cu călărie și verifică pozițiile, contactele pe tot balansul de repaus, întreruperea și reluarea, H, E și T în mijlocul gestului, pauza, sunetul oprit, reîncărcarea, prezența murgului și urcarea în șa. Cu `-- --timing "$OUT"`, în fereastră, scrie `settlement-timing.csv`. Aceeași mașină, 600 de cadre pe stare: **0,094 ms median** pentru Manea, **0,106 ms** pentru Grigore, sub **0,02 ms** în afara razei.

`settlement_motion_test.gd` măsoară ce se vede: drumul din cadru în cadru, în lume, al palmelor, încheieturilor, coatelor, capului și uneltelor, la 30, 60 și 120 Hz. Nu compară mâna cu ținta ei, fiindcă o țintă care sare lasă diferența la zero. Trece prin șapte runde la nicovală, prin măturat și hrană în ambele sensuri, prin plecarea și întoarcerea murgului, prin întreruperi la fiecare 0,4 s (cu și fără dialog) și prin reluare. Verifică și că traista stă dreaptă, că mătura are o mână pe ea și că niciun cârlig nu apare ori dispare la vedere. `-- --metrics FILE.csv` scrie vârfurile, iar un al treilea argument alege o singură frecvență.
