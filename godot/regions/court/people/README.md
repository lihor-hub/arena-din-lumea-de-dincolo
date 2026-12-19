# Locuitorii târgului

`people.gd` păstrează formatul `cast(data)` și răspunsul `page(id, data)`. Cheia din dicționarul de distribuție trebuie să fie identică cu `speaker` ca regia conversației să găsească personajul. Stațiile din târg sunt ancorate la punctele din `world.gd`. Deplasarea față de punct lasă loc pentru erou și pentru prim-plan. Varianta veche a pieței folosește punctele de rezervă.

`create_actor(speaker, data)` oferă un actor deja construit și croit, încă nemontat. `RegionSpace.restore` îl adaugă pe etaj înainte să-i aplice `point(row[1])+row[2]` și să înscrie amprenta existentă. Dacă funcția întoarce `null`, rămâne construcția cu cheia Folk din rând. Actorul folosește aceleași articulații și interfață ca sătenii. `Tailor.fit` se apelează din constructor înainte de adăugarea accesoriilor, ca accesoriile să rămână vizibile.

`ambient_page(site, data)` oferă replici repetabile pentru stațiile cu locuitori. `Campaign._interact_bells` le prezintă prin `_dialogue(exchange, false)`. Replicile noi sunt subtitrate; banca de voci rămâne pentru scenele vechi. Evenimentele și pragurile au întâietate. Conversația repetabilă nu rezolvă un eveniment. Paginile personajelor nu adaugă câmpuri salvării.

| Personaj | Ce urmărește |
| --- | --- |
| Mircea | Își păstrează straja și își vede pusă la îndoială puterea de a porunci. Cântărește pecetea înainte să o folosească. |
| Costea | Vrea să-și recunoască mama și să spună ce a făcut. Întoarce banul cu solzi spre lumină. Arestul și ispășirea schimbă relatarea, straiele și felul în care ține mâna liberă. |
| Ilinca | Își recunoaște tatăl după scris și își pregătește propria mărturie. Își ține dosarul aproape de piept și își schimbă vorba după relația aleasă și locul unde ajung filele copiate. |
| Stanca | Aduce grâul breslelor și cere socoteală străjii. Întoarce tăblița de ceară și răspunde diferit la fiecare hotărâre a judecății. |
| Dinu | Își ține rânduiala străjii, deși îi lipsește cineva din socoteală. Își trece cheile prin palmă. |
| Iana și Sava | Își păzesc fiecare dovada. Ea strânge sulurile de pânză și păstrează patul liber, el verifică crestăturile care lipsesc din pomenire. |
| Anica, Ilie și Marin | Ea numără pâinile, unul cârpește pantofi, celălalt ține socoteala trecătorilor. Fiecare își amintește un gest acolo unde i-a scăpat un nume. |
| Femeia cu fusul | Desface din nou un fir întrerupt. Își mai spune povestea cât timp poate număra firele. |
| Stroe, Vochița, Nae și Iovan | Banul își duce pricina la Sfat, Vochița caută glas pentru numele copilei, Nae păzește cheile, iar Iovan păzește ultimul prag. Au modele articulate, ținute și stații proprii. |

Uneltele din `models/` sunt modele GLB originale, fără texturi exterioare. Din rădăcina depozitului, rulează `python art/court/people/tools.py` într-un mediu cu Blender 4.5 / bpy. Originea uneltei coincide cu priza mâinii. Actorii își schimbă stația odată cu mărturiile și verdictul. Nu merg prin amprentele de navigare în timpul gesturilor.

După importul într-o copie privată, cu `XDG_DATA_HOME` privat, se poate rula `godot --headless -s regions/court/people/test_people.gd`. Proba eșantionează un ciclu complet de lucru și o conversație, verifică materialele, priza și tălpile și caută trasee către stațiile personajelor. Adaugă `-- --factory --ambient` pentru a verifica montarea și dialogul repetabil din joc. Opțiunea `--all-sites` verifică accesul la toate punctele declarate de etaj.
