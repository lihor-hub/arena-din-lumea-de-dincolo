# Gavril

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.png`, `dovezi/cap.png`, `dovezi/piept.png`, `dovezi/explorare.png`, `dovezi/oferta.png`, `dovezi/alegere-0.png`, `dovezi/alegere-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

[Dosarul de montaj](role.json) pune trei straturi pe actorul uman al Munților (`glass/Gavril`, bază `market`, unealtă `rescue_rope`). Gavril este negustor din Târg și fratele lui Sima din Tărâm. Stă pe poliță până la salvare, apoi la vatra bolniței. Oferta personală rămâne cea canonică: apare doar după ce `Facts.gavril` nu mai e gol. „Omul de pe poliță” rămâne etichetă narativă, nu alias. Gavril nu are urmă: e om viu, cu actor propriu. Repere: `regions/glass/people/{profiles,actor}.gd`, `regions/glass/people.gd`, `regions/glass/story/{canon,facts,scenes}.gd`, `atelier/portraits/{regions,encounters}.gd`.

## Formă și lucru

- **Silueta, `gluga.glb` (head).** Un tiv gros de lână, întors și rulat, urmează deschiderea glugii de la falcă peste frunte. Acoperă marginea și clapele vechi, cu un contur mai greu, de drum de iarnă. Ochii, pleoapele, gura, barba și părul de pe frunte rămân libere.
- **Semnul mic.** Partea −X (indicele 0) a stat lipită de stâncă. Acolo rigul are deja înfășurările de la genunchiul stâng. Pe aceeași parte, clapa glugii are un loc ros, cârpit cu fir de in țesut în pătrat. Cotul are un petic oval de lână nevopsită (`cot.glb`, elbow_l). Tivul hainei are o bandă nouă, surfilată (`piept.glb`, torso).
- **Gestul de meserie, `piept.glb`.** Două broaște de șnur cu nasture de corn închid haina de târg peste ie. E stofa bună de prăvălie, sub lâna de drum. De brâu atârnă o funie scurtă de cânepă cu două noduri inegale: unul mic, care marchează lățimea poliței, și unul mare, de apucat, cu capătul destrămat. Funia de salvare din mâna dreaptă rămâne obiectul canonic al rigului.
- **Rima cu Sima.** Ața de in (`c3aa82`) are naturalul cămășii lui Sima. Șnurul și firul (`46585a`, `4d5c5c`) stau lângă cusătura lui verde-cenușie (`5b7272`). Fețele și croiul fraților rămân diferite.
- Încercate și scoase: o cocoașă a nasului pe plasă proiectată, care lăsa o margine de lumină diferită de materialul feței, și un colț de glugă pe spate, care se citea ca un corn. Imaginile sunt în scratch, nu în pachet.

## Întâlnire

Titlul din portret devine „Nodul mare de apucat și nodul mic de măsură”. După alegerea 0 (capătul înnodat pentru următorul), Gavril strânge nodul mare cât să-l simtă prin mănușă, ca în replica lui ambientală. După alegerea 1 (funia întinsă pe locul unde a stat), măsoară pe podeaua bolniței cât loc a avut. Numele, replicile rostite, indiciile răspunsurilor, vocile, cheia `gavril` din salvare și ecoul lui Sima rămân canonice.

## Izvoare și limite

- Croiul drept, întăritura la locul solicitat și economia cusăturii sunt analogii constructive. [ASTRA, cămașa 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F) e o piesă de la sfârșitul secolului XIX. [Dragnea, AMET 2013](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66) arată variația târgoveață în secolele XVII–XVIII și ține locul reperului 1650–1700. Broaștele, tivul glugii și nodurile sunt interpretări artistice. Încrederea e scăzută pentru ansamblul exact, mare pentru text, rol și traseu. [Fișa istorică](../../history/gavril.md).
- Proveniență: toată geometria e generată de [modele.py](modele.py) (Blender 4.5, bpy), cu materiale proprii. [rigla.gd](rigla.gd) exportă actorul canonic în spațiul articulațiilor doar pentru potrivire. Nicio rigla nu intră în GLB. Nu sunt folosite scanări, imagini sau modele străine.

## Probe (Godot 4.5.1, copie privată, XDG izolat)

- `cast_house.py check gavril`: 3 modele, 1 identitate. A fost generat `preview.png`. Montajul neutru este în `montaj.png`, cu canonic, față, ¾ pe ambele părți, profil și spate. Primplanurile sunt cap și piept.
- [proba_joc.gd](proba_joc.gd): 0 erori. Verifică titlul și rândul canonic, lipsa aliasului, vocile, straturile pe poliță fără ofertă și toate cele patru coborâri (arms, rope, light, locals) cu montaj la vatră. Verifică și că straturile nu ajung la alți actori, clipitul, privirea și gura, gluga și peticul în rotație și îndoire, funia din mână, oferta prin proximitate și vedere, Esc fără scriere, alegerile 0 și 1 cu observația, persistența, salvarea veche și cea invalidă, răspunsul unic și ecoul lui Sima. Pe copia de control fără pachet pică, cum era de așteptat. Capturile din joc: explorare, ofertă, alegere 0, alegere 1.
- Au trecut, în copia asamblată `build-gavril`, fără mostre: `portraits_test` (71 de întâlniri), `campaign_test`, `bells_test`, Glass `test_people` (80385 de verificări), `story_test`, `walk_test`, `encounters/test_campaign`, `test_bout` și Beyond `story_test`. `voice_test` are 5 eșecuri (Mihai, Petru tăietorul). Beyond `test_people` are 46. Ambele sunt identice linie cu linie pe copia de control cu registrul gol, deci nu vin de la Gavril.
- Rămân neverificate: audiția manuală, toate animațiile cu verificarea exhaustivă a intersecțiilor și exportul Web.

Reproducere, din copia asamblată: `godot --headless --script res://tests/gavril_rigla.gd -- RIGLA`, apoi `python modele.py RIGLA [ținta]` cu Python bpy. Rulează `proba_studio.gd -- imagine.png [aproape]` și `proba_joc.gd [-- capturi]` copiate în `godot/tests/`.
