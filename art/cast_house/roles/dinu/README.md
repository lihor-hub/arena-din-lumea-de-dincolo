# Străjerul Dinu

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `cap-fata.png`, `cap-profil.png`, `vale.png`, `targ.png`, `siluete.png`, `turn-joc.png`, `targ-joc.png`, `rascruce-joc.png`, `preview.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Pachetul [role.json](role.json) montează trei GLB-uri pe actorul Folk. Căciula se montează pe cap în toate ipostazele. Haina deschisă e comună turnului și răscrucii, iar în Târg fețele hainei se adună cu un găitan. Dinu rămâne același străjer în toate trei. La turn ține felinarul și-l ridică la apropiere. La Târg își cântărește cheile în palmă. La răscruce apare ca Dinu numai când Sânziana vine acasă.

## Formă și port

Calota aplecată spre ceafă și tivul rulat se citesc în profil. Perciunii pornesc de la tâmple către articulația mandibulei, cu lungimi ușor diferite și câteva fire cărunte. Pomeții, mustața, ochii și mandibula rămân cele ale sculptului animat din joc. Ochii și gura rămân libere în lumină frontală și laterală. Straturile noi se prind la articulațiile existente, peste costumele lor. Materialele din GLB au propria culoare și primesc lumina scenei. Paleta și nuanțarea originală continuă pe rig.

Fețele răsfrânte și cusute arată două margini de postav, cu dosul la vedere. Tăietura păstrează stratul de lână pentru vântul de la turn și turele de seară din jurul Sânzienelor. În Târg, găitanul strânge aceeași deschidere. Sub brâu, un petec surfilat acoperă locul frecat, pe partea neocupată de mâner. Cizmele, blana de la urechi, manșetele și mâinile se păstrează. Mânerul vechi de păr are patru tăieturi în volum, cu a patra mai adâncă, și atârnă de o baretă de piele. Lemnul lustruit de palmă și petecul cusut arată întreținere. Dinu este un om în serviciu, soțul Vochiței și tatăl Sânzianei. Gradul precis, solda, averea și vârsta rămân nedeterminate. Căruntețea discretă e o alegere de portret pentru un adult cu ani de strajă.

Cadrul muntean de la sfârșitul secolului al XVII-lea, analogia subcarpatică și distincția dintre lucru și audiență vin din [fișa Dinu](../../history/dinu.md), [ghidul istoric](../../history/guide.md) și [direcția distribuției](../../canon/director.md). Fișa indică portretul zidarului Dragomir de la Băjești și diferențele de îmbrăcăminte din studiul comparativ al lui Mihai Dragnea. Sunt repere documentare pentru diferențe de serviciu și întreținere. Tiparul, bumbul, mânerul detașabil, lemnul de păr și purtarea lui la brâu sunt interpretări pentru joc. Data calendaristică și locul exact rămân cele ale ficțiunii. Geometria și materialele sunt originale. [Izvoarele de la Băjești, Făgăraș și Agnita, indicate în fișă](https://biblioteca-digitala.ro/reviste/revista-muzeelor-si-monumentelor-muzee/dl.asp?filename=revista-muzeelor-si-monumentelor-muzee-09-10-1979.pdf#page=112) · [Dragnea, indicat în fișă](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-al-Transilvaniei_2013.pdf#page=66)

## Întâlnirea

Textul din `atelier/portraits/valley.gd` păstrează frământarea lui Dinu. Numără și când îi lipsește cineva și îl orbește, fără voie, pe cel de schimb. Crestătura se vede în mânerul vechi păstrat la brâu. Felinarul funcțional rămâne la turn și la răscruce, cheile la Târg.

- Dacă întoarce lumina spre treaptă, la schimbul următor rămâne o dungă de var drept reper de trecere. Dinu simte a patra crestătură cu unghia.
- Dacă așază felinarul între ei, inversează gestul când predă el cheia. Îi lasă celuilalt timp să deschidă palma.

Cele două urmări sunt observații mute în portret, accesibile după replica originală și la revenirea în întâlnire. Marcajul de var și gesturile din observații sunt fapte narate, fără obiect sau animație de quest suplimentară. Răspunsul se citește prin cheia `dinu` sub ambele nume. Epilogul de familie, misiunile din Târg și replicile rămân canonice.

## Probe

- Cap din față și profil. Modelul de control e la stânga. Pe mijloc se vede același unghi cu noul strat, iar la dreapta un unghi diferit.
- Croiala de Vale și croiala din Târg în lumină neutră. Stânga arată controlul, mijlocul arată pachetul în aceeași postură, dreapta arată gestul apropiat de schimb. Crestăturile se citesc în această probă de montaj.
- Siluete, în ordine Oprea, Dinu cu felinar, Dinu cu chei, Nae. Cu acești vecini, căciula, arma ori recuzita de serviciu și croiul fac diferența fără culoare.
- Turn, Târg, răscruce. Portrete din scenele normale în Godot 4.5.1 Compatibility. Observația 0 apare la turn, iar 1 apare la Târg și după întoarcere. Caseta de dialog acoperă în mare parte brâul.
- `cast_house.py check dinu` și `preview dinu --software` au importat toate cele trei modele. Previzualizare separată.
- [Proba de joc](proba_joc.gd) trece cu 0 erori. Verifică montarea, felinarul și cheile, mișcarea la articulații, canalele Blink și Gaze, cele trei decizii pentru Sânziana, tastele și clicul, Esc, salvarea veche și opțiunea memorată. Cele 71 de întâlniri din `portraits_test` și cele 2907 verificări din `memory_test` trec.
- Banca vocală a instantaneului are 0 din cele 3 replici personale ale lui Dinu și dă același rezultat cu registrul de autorat gol. Exportul păstrează textul pentru ambele nume. Proba generală `court/people/test_people` raportează aceleași 30 de eșecuri cu sau fără rol, inclusiv incompatibilitatea `ShotFixture.get_tree`. Conversația reală cu Dinu în Târg trece în proba proprie.

Generatorul [modele.py](modele.py) rulează local cu Blender 4.5 și bpy. Copiază scripturile de probă în rădăcina unei copii importate, cu pachetul asamblat prin contract și XDG izolat. Pentru capturi `proba_joc.gd` primește ca argument directorul de ieșire. Pentru lumină neutră, `proba_vizuala.gd` primește cadrul (`vale`, `targ`, `cap-fata`, `cap-profil` sau `siluete`) și fișierul PNG de ieșire.

Proba de mișcare acoperă gesturile actorului Folk, două poziții montate și portretul. Comparația vizuală montată acoperă Oprea și Nae. Rămân de revizuit alăturarea cu Sandu, Lazăr și urma Paznicului, celelalte randere și montajul cu distribuția completă.
