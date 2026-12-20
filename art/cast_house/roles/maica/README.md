# Maica de Aramă — `maica`

**Stare: predat, verificat în copie privată.** Pachetul acoperă cele două ipostaze ale identității. Prima e martora de la roata stăvilarului (`copper`, actor `shrine`). Ea apare după `copper.guardian` 0 sau 1 și până la `copper.sheet`. A doua e Maica de sub stăvilar din lupta `guardian` (`copper_bout`, Fighter `mother`). Maica nu are urmă (`trace`). Locul gol de la masă și placa rămân text: n-au trup și nu primesc model. Numele necunoscut, replicile, vocile, alegerile, indiciul canonic „Mărgică de aramă în năframă”, cheia `personal_encounters.maica` și vârsta nedeclarată rămân canonice. „Maica” e un epitet: n-am pus pe ea niciun semn monahal și nimic din veșmintele Irinei.

Surse în joc: `atelier/portraits/regions.gd` (`maica`), `regions/copper/people/profiles.gd` (`WITNESSES`), `regions/copper/story/{canon,scenes,facts}.gd`, `regions/copper/story.gd` (`copper.guardian`, `copper.maica`), `regions/copper/encounters/{cases,stage,bout}.gd`.

## Siluetă, gest și semn

Semnul comun este **mărgica de aramă**. E vie în ambele forme: o aramă fațetată cu un brâu adâncit și o licărire caldă abia simțită, singurul lucru fantastic de pe om.

- **Martora (`copper`).** `naframa.glb`: colțul năframei e strâns într-un nod la tâmplă, cu două cozi scurte de pânză. Mărgica stă în nod și se vede doar ca o semilună de aramă între falduri. Din nod iese capătul verde al aței. Același nod se potrivește cu ambele alegeri, „învelește în pânză” și „mută în nodul năframei”, deci nu contrazice nicio observație. Pe marginea de jos a năframei e un tiv ud, cu împunsături de mână și pete de cocleală. `piept.glb`: locul plăcii e gol. Pânza a rămas deschisă la culoare acolo unde a stat placa, într-un dreptunghi tivit de cocleală, cu cele două găuri de sfoară. Sfoara de la gât e tăiată și destrămată deasupra lui. În ambele deznodăminte placa ajunge la erou. `poala.glb`: poala e grea de apă, cu un tiv ud și neregulat, mâl și cocleală, iar pe față are falduri calme. Ochii, gura, mâinile și tălpile rămân libere.
- **Lupta (`copper_bout`).** `tipar.glb`: bavura matriței trece din frunte peste creștet, cu ciotul de turnare. Marginea năframei e turnată în aramă: o bandă cu tiv vălurit deasupra ochilor, cu nod și cozi la ceafă. Sub cap a rămas neturnat un colț de in, de care atârnă mărgica pe ață („bate de lemn când mă plec”). `camasa.glb`: sfoara plăcii întoarse e culcată pe piept. Pe flanc e o crăpătură în cămașa de aramă, prin care se vede inul, cu o cusătură veche. Sub guler sunt dâre de cocleală, pe unde a curs apa din răsuflare.
- Silueta martorei se deosebește de Lina, Tudora și Oana fără culoare, prin trei lucruri: nodul de la tâmplă, golul de pe piept și poala udă. Contrastul de om față de tipar vine din in, ață și nod, față de aramă turnată.

## Povestea

Titlul devine „Mărgica de aramă, cu ața înverzită de apă”. După alegerea 0, pânza cu mărgica atinge spița fără sunet și primul lucru care se aude este glasul ei. După alegerea 1, nodul de la tâmplă rămâne mut și din el iese doar capătul verde al aței. Ambele observații descriu nodul montat.

## Proveniență și izvoare

Toată geometria e originală și generată determinist de `modele.py` (Blender 4.5, bpy). Riglele de montaj sunt corpurile canonice exportate de `rigla.gd` în spațiul fiecărei articulații. Ele servesc doar la proiecție și nu intră în GLB-uri. Reperele sunt documentare, după `history/maica.md`. Logica cusăturii și a inului vine de la ia T123 MNȚR. Motivul fantastic pornește de la Pamfile, *Mitologie românească I* (1916). Ansamblul exact e o alegere artistică de atelier, cu încredere istorică scăzută. Nu s-a folosit material scanat, împrumutat sau nelicențiat.

## Probe (Godot 4.5.1, date XDG private)

Toate trecute: `check` (5 modele), `preview --software`, `proba.gd` (103 verificări; 106 cu banca vocală curentă, 3/3 replici), `cast_house_test` cu mostrele, `portraits_test` (71), testele Copper (`test_bout` 149, `test_campaign` 81, `test_people`, `story_test`, `walk_test` 0–3), `voice_test` și `campaign_test` (0 eșecuri). `test_campaign` a emis o singură dată, la ieșire, mesajul „4 resources still in use”. Mesajul nu s-a reprodus la rularea repetată și nu apare pe bază. Contoarele sunt în [rezultate.txt](dovezi/rezultate.txt). `proba.gd` acoperă:

- prezența la roată pentru deznodămintele 0, 1 și 2 și după foaie;
- straturile pe articulații în gest și chipul cu Jaw, Blink și Gaze;
- tasta H, ieșirea cu Esc fără scriere, alegerea prin tastă și prin clic, observația care încape și scrierea o singură dată;
- revenirea din JSON, fără efect asupra pricinilor, cu `copper.maica` încă disponibil;
- volumul de lovire și viața 128 în luptă, identice cu și fără straturi;
- ceilalți adversari și actori, care rămân curați.

Imagini în [dovezi](dovezi/): studio înainte și după, alături de vecine (față, trei sferturi, profil, detaliu), roata în joc, portretul, ambele alegeri și lupta.

## Limite

Contactul a fost văzut în repaus, în gest și în poza de duel. Nu s-a făcut o verificare exhaustivă a intersecțiilor în toate animațiile. Cel mai expus e nodul năframei la întoarceri mari ale capului, cu cel mai jos punct la 4 cm sub umăr, pe marginea năframei canonice. Banca de voce din instantaneu nu are clipurile Maicii (0/3), banca curentă le are (3/3).

## Reproducere

```sh
godot --headless --path <proiect> --script res://rigla.gd -- <rigle>
python modele.py <rigle>                       # reexportă GLB-urile aici
python3 tools/cast_house.py assemble build-maica && cp proba.gd build-maica/godot/proba_maica.gd
godot --headless --path build-maica/godot --script res://proba_maica.gd [-- <cadre>]
godot --rendering-method gl_compatibility --path build-maica/godot --script res://studio_maica.gd -- <cadre>
```
