# Fier: animație și contact

`Fighter.update(dt, …)` propune deplasarea și memorează geometria din ticul precedent. După separare sau coliziunea cu decorul, `pose(dt)` trebuie chemat **o singură dată**, cu poziția finală. Mâinile, tălpile, capsulele corpului și markerii de metal sunt în aceeași poză. Tăieturile normale transferă greutatea în interiorul bazei de sprijin; nu mută luptătorul către țintă. Pasul are o distanță de 0,7905 m pe teren liber și zero deplasare comandată în recuperare. Nu acordă invulnerabilitate. `Arsenal.dress()` păstrează ID-urile și markerii; la paloș a doua palmă urmărește mânerul, nu vârful.

## De cablat în Duel și Skirmish

- **Ordine:** calculează intențiile ambilor luptători, execută `update`, aplică separarea/terenul, apoi `pose` pentru toți. Înlocuiește implementarea comună `Duel.contact` cu `SteelContact.contact(a,b,BLADE_RADIUS)`, **fără** filtrul `live()` la finalul ticului. `steel_interval` delimitează intervalul activ din ticul parcurs, inclusiv fracțiunea dinaintea recuperării; `live()` rămâne util pentru semnale și HUD. `SteelContact` nu produce daune și nu consumă lovitura.
- **Rezolvare:** păstrează toate perechile înainte de a scrie `spent`, `hp` sau a chema `begin()`; astfel rămân posibile schimburile simultane. Pentru Skirmish, nu rezolva în bucla care mișcă fiecare Moroi. Pentru un atacator cu mai multe ținte, selectează primul contact după `fraction`, cu departajare după ID stabil. Verifică și obstacolele (ideal din originea lamei la acea fracțiune); nu aplica o lovitură din spatele unui zid. Păstrează riposta, garda ruptă, pavăza, feedbackul și regulile de înfrângere din controlere. Pilotul trebuie să includă Court și Copper, care apelează același `Duel.contact`; nu copia solverul în probele regionale.
- **Arc:** `bow.release_origin()` este chiar vârful săgeții vizibile la tragere completă. Pentru primul tic de zbor, calculează `r = (DRAW_TIME - clock_before) / dt`, lansează pe direcția locală +X a arcului și deplasează numai `speed * dt * (1-r)`, limitat de distanța rămasă. Dă lui `SteelContact.flight()` segmentele coadă–vârf la începutul și sfârșitul zborului din tic și intervalul `Vector2(r,1)` (scurtează și capătul dacă săgeata expiră mai devreme). Nu retrodata o lovitură înainte de eliberare. Pentru proiectilele deja în zbor, pornește de la fracțiunea zero.
- **AI:** păstrează tiparul, pauzele, ferestrele de ripostă și limitele de întoarcere. Nu corecta direcția în vânt/atac/recuperare. Alege distanța de angajare pe armă **și** tăietură; în proba cu țintă nemișcată, tăietura angajată lovește la 1,73 / 1,52 / 1,39 / 1,24 / 1,94 m (ID-uri 0…4), nu sunt raze maxime. Folosește o marjă dacă ținta se retrage, nu apropiere automată în tăietură. Contraatacul trebuie să citească `cut_recovering()` și garda reală, nu doar distanța. Mutarea înceată de final rămâne permisă numai în contractul existent, pentru o lovitură consumată.

Limită: sprijinul este exact pe axa deplasării duelului, inclusiv când peretele oprește pasul. În lume, controlerele existente furnizează deplasarea proiectată/semnată prin `previous_x`; pentru sol înclinat, rotire și pas lateral fără alunecare este necesar un contract 3D cu ancorele tălpilor în lume. Sweep-ul interpolează coarda dintre pozițiile de prindere și arcul segmentului, nu reevaluează toată animația sub-tic; contactul tangențial rămâne aproximat la pasul spațial de 2,5 cm. Helperul nou e testat, dar **nu este încă sursa de rezolvare** a jocului.

## Reproducere (copie privată, Godot 4.5.1)

```sh
godot --headless --path "$copy" --editor --import
godot --headless --path "$copy" -s res://tests/steel_test.gd
# For capture, run in the test machine's graphical session.
godot --path "$copy" --rendering-method gl_compatibility \
  --resolution 960x540 -s res://physics/steel_capture.gd -- "$out"
```

Folosește `XDG_DATA_HOME`, `XDG_CONFIG_HOME` și `XDG_CACHE_HOME` private; `$copy` nu trebuie să conțină `.godot` copiat din checkout. Pentru cadrele inițiale, copiază numai `steel_capture.gd` în copia anterioară. Scriptul capturează cadre la aceleași momente din simulare (nu măsoară performanța); urmărește și erorile din jurnal.
