# Nae, temnicerul

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `dovezi/inainte.png`, `dovezi/dupa.png`, `dovezi/comparatie.png`, `dovezi/targ.png`, `dovezi/portret.png`, `dovezi/alegere-0.png`, `dovezi/alegere-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Pachetul `nae` se montează pe actorul `court/Nae, temnicerul` la `court.keys`, în Târgul cu ziduri. Nae păzește cheile temniței și răspunde Banului Stroe. Simbria i-a întârziat, după cum spune în târguiala pentru acces la Costea. Slujba îi stabilește locul în Târg. Vârsta exactă și mijloacele familiei rămân necunoscute. Rolul și întâlnirea se văd în `regions/court/people.gd`, `regions/court/people/profiles.gd`, `regions/court/story/scenes.gd` și `atelier/portraits/regions.gd`.

## Formă și lucru

- `carare.glb` urmează capul descoperit, cu păr pieptănat oblic, volum asimetric deasupra frunții și câteva fire cenușii la tâmple. Obrajii lați, nasul, mustața și expresiile aparțin feței existente. Stratul urmărește pivotul capului și lasă libere ochii și gura.
- `vesta.glb` adaugă un strat scurt de lână pentru schimbul la masa de chei, peste haina și mânecile existente. Foile au răscroieli, muchii îndoite, tighele, bumbi de corn și bride din șnur. Buza buzunarului lasă să se vadă adâncitura. Petecul din pânză deasă întărește colțul ros de coada cheii. Contrastul cu Dinu se citește în capul descoperit și în vesta scurtă cu buzunar, față de căciulă și diagonala din piele. Nae păstrează gestul care ridică și întoarce cheile.
- Am ales un adult matur și un strat de lucru pentru răcoarea încăperii de piatră, potrivit Târgului de după Sânziene. Târgul și temnița sunt ale poveștii. Potlogi, datat 1698–1699, oferă analogia distincției dintre serviciu, gardă și primire la curte. [Institutul Național al Patrimoniului](https://www.patrimoniu.ro/ro/profiles/curtea-de-la-potlogi-db)
- Am folosit cămașa ASTRA 232 P pentru logica foilor, a tivitului și a inserțiilor, ca analogie de construcție de la sfârșitul secolului XIX și începutul secolului XX. Vesta, buzunarul peticit și nasturii sunt alegeri de atelier, cu încredere istorică scăzută pentru croiul exact. Modelele și materialele sunt originale. Scriptul de Blender folosește capetele jocului drept rigle de montaj. [Fișa ASTRA–INP](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)

## Întâlnirea

Cheia tocită a primei case se amestecă în mănunchiul de lucru. Buzunarul reparat este locul pe care Nae îl poate pipăi când alege s-o poarte la piept. Când o lasă pe șnurul de la ușă, mâna trece peste buzunarul gol și ia mănunchiul de lucru dintr-o singură mișcare. `role.json` adaugă titlul și câte o observație mută după fiecare replică originală. Alegerea veche `personal_encounters.nae` conduce și observația. Pachetul static redă același buzunar în ambele stări. Mutarea cheii și atingerea petecului sunt în text, iar mâna joacă gestul canonic cu mănunchiul.

## Probe

- Godot 4.5.1 a acceptat cele două GLB-uri atât la `check nae`, cât și la `preview nae --software`. Piesele izolate
- `proba.gd` a trecut în instantaneul privat și apoi cu fața curentă `court_nae` și banca vocală curentă. Am deschis întâlnirea la actor prin H, am ieșit prin Esc fără a scrie, am ales prin tastă și clic și am regăsit ambele urmări după încărcare. Proba include câmp opțional absent sau greșit, rolul lui Dinu distinct, prețul de cinci galbeni o singură dată, plăcinta Anicăi, transmiterea clipitului și a privirii, nuanța feței și priza în gest. Toate cele trei înregistrări ale portretului s-au încărcat din banca curentă cu sunetul oprit. Banca instantaneului are 0 din 3.
- `portraits_test.gd` a trecut 71 de întâlniri. Proba narativă a Târgului a trecut 46.656 de combinații și 18 finaluri. Capturile de studio folosesc aceeași postură și lumină înainte și după montaj, cu fața curentă. Înainte · După
- Comparația neutră prezintă din stânga pe Dinu, Oprea, Nae, Sandu și Lazăr, cu profilurile canonice ale celorlalți. În Târg se vede și Dinu. Diferența față de Paznicul din cioburi a fost verificată în surse pentru ipostaza de urmă. Comparație
- Capturile din joc vin de la masa cheilor, în explorare și în dialog, înaintea târguielii și după alegerea ocolului prin spălătorie. Explorare · Portret · Buzunar · Ușă

- La ieșirea din proba grafică, Godot Compatibility pe llvmpipe a raportat două texturi de 349.524 octeți rămase alocate. Aceleași două mesaje apar la repetarea aceleiași probe cu povestea activă și ambele modele noi scoase din catalog. Capturile și verificările de joc s-au încheiat cu succes.

Pentru repetarea probei, asamblează pachetul în proiectul privat și copiază `proba.gd` la rădăcina proiectului. Pornește Godot cu `--headless --script res://proba.gd`. Pentru cadre, rulează cu afișajul dedicat și adaugă după `--` un director existent pentru capturi. `modele.py` poate reexporta GLB-urile cu Blender prin primirea căilor către `watch.glb` și `court_nae.glb` ca argumente.
