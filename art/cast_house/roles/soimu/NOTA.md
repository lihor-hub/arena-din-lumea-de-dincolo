# Șoimu

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `probe/portrete-comparate.png`, `probe/port-comparat.png`, `probe/straja.png`, `probe/portret.png`, `probe/urmare-1.png`, `probe/urmare-2.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Nepotul Zmeului cel Bătrân stă de strajă la cele două file, apoi la clopotniță și la Masa celor două hotare. Își caută locul lângă bunic și vrea să fie luat în seamă. „Băiatul” din epilog lasă vârsta deschisă. Profilul de joc este cel înalt, articulat ca la adulți. Straja ține de slujba lui în familie. Rangul, averea și locul de baștină rămân neprecizate. Surse de joc în instantaneul atelierului — `godot/regions/beyond/story/{canon,scenes,homecoming}.gd`, `godot/regions/beyond/people/{profiles,actor}.gd` și `godot/atelier/portraits/regions.gd`.

## Formă

- **Tâmple.** Coarne scurte, apropiate de tâmple și curbate spre ceafă. Profilul cu nas drept, barba și mușchii feței vin din sculptura existentă. Părul e strâns la ceafă cu un fir simplu. Coroana joasă și conturul pieptului se citesc alături de coarnele înalte, inegale, și umerii masivi ai bunicului.
- **Haină.** Strat scurt de postav peste haina deja purtată. Dos de stofă, tiv întors, cheotori, nasturi mați și o întăritură cusută pe manșetă. Marginile lustruite marchează frecarea. Stratul de lână și poalele vechi se potrivesc cu straja în umezeala rece și lumina stinsă din satul uitat. Vremea exactă a acestor scene rămâne neprecizată. Costumul reprezintă port de strajă și de drum; Șoimu ajunge la masă în straiele în care a venit de la clopot.
- **Teacă.** Piele tocită, două prinderi, pânză răsucită la capăt și sfoară de cânepă. Manșeta urmărește cotul, iar teaca stă pe articulația trunchiului, lângă brâu. Este recuzită vizuală fără coliziune.

Foile cu clini, șnurul de lână și tivul întărit au o analogie în descrierea sumanului bărbătesc de la Beliu. Piesa din 1939 justifică tehnici de lucru, cu distanță de epocă și de regiune față de reperul muntean din secolul al XVII-lea. Croiul scurt și cheotorile sunt alegeri de atelier. [Fișa INP, suman bărbătesc, nr. 3692](https://clasate.cimec.ro/Detaliu.asp?k=8a3865ac03864c15860ed85422a26b96)

Teaca de piele peste lemn are analogie în exemplarul englez din secolele XV–XVI. Forma, prinderile la brâu și înfășurarea din joc sunt desenate pentru povestea lui Șoimu. [London Museum, scabbard 22341](https://www.londonmuseum.org.uk/collections/v/object-32491/scabbard/)

Trecerea pe tărâmul celălalt și prezența zmeilor au precedent în culegerea lui Ispirescu. Anatomia coarnelor, îngrijirea părului și portul lui Șoimu aparțin ficțiunii jocului. Modelarea este originală și folosește referințele muzeale numai ca text. [Petre Ispirescu, Prâslea cel voinic și merele de aur](https://ro.wikisource.org/wiki/Pr%C3%A2slea_cel_voinic_%C8%99i_merele_de_aur)

## Întâlnirea personală

Când îi bate teaca de genunchi, Șoimu știe că i se aude pasul. Vrea să fie ascultat și vrea, în același timp, să audă ce are bunicul să-i spună. În alegerea 0, strânge pânza și își oprește pasul când aude răsuflarea. În alegerea 1, se obișnuiește să lase teaca lângă stâlp și să aștepte până la capătul răspunsului. Observația tăcută se citește după replica canonică și revine la reîntâlnire din alegerea salvată pe cheia `soimu`. Cuvintele rostite rămân cele din registrul existent. Teaca statică arată portul obișnuit, iar mișcarea de a o propti este redată prin text.

## Montare și probe

- `role.json` montează modelele GLB pe `beyond.head`, `beyond.torso` și `beyond.elbow_r`. `modele.py` le regenerează cu modulul Blender `bpy`. Originea fiecărei piese coincide cu originea articulației.
- Instantaneul de atelier are traseu Folk pentru cele trei locuri. Montarea din lupta filelor rămâne o limită a contractului: adversarul `ledger/runner` folosește aspectul generic și nu are rută `soimu`. Straja de după jurământ există ca mărturie în epilog.
- `proba.gd` se poate rula din rădăcina copiei private importate, după includerea pachetului. Primește opțional după `--` un dosar pentru cadre, într-o sesiune cu afișaj. Folosește o salvare proprie; geometriile și personajele învecinate vin din instantaneul atelierului.

Godot 4.5.1 a importat toate cele trei modele. Plasele au 1.496 triunghiuri la cap, 7.282 pe trunchi și 1.006 la manșetă. Proba rolului a trecut în instantaneul izolat cu 54 verificări și în randarea Forward+ cu 58, inclusiv montaj la cele trei stații, apropiere cu linie de vedere, Esc, tasta de alegere și semnalul butonului, reluare din salvare și refuzul rescrierii. Un ciclu simulat de 22 de secunde a verificat priza, tălpile, privirea, clipitul și mișcarea gurii. Observațiile ies pe același ecran la care revine jucătorul după încărcare.

Instantaneului îi lipsesc înregistrările celor trei replici personale. Copierea temporară a băncii actuale din checkout în proiectul de probă a confirmat încărcarea celor trei înregistrări canonice, cu sunetul oprit în probă (57 verificări, zero erori).

`portraits_test` a trecut 71 de întâlniri. `story_test` din Tărâm a trecut 3.084.426 verificări. `test_bout` și `test_campaign` din Tărâm au trecut 143 și 56. Testul general de personaje din Tărâm a raportat aceleași 46 de eșecuri de cameră cu și fără pachet, din cauza apelului `get_tree()` pe fixture-ul `ShotFixture`.

- Piesele importate
- Capul frontal, la trei sferturi și din profil, cu referința înainte de montare și bunicul
- Siluetă și port, la lumină neutră și în tonuri de gri
- Ușile străjii, în explorare
- Portretul și cele două opțiuni
- Urmarea înfășurării
- Urmarea rezemării
