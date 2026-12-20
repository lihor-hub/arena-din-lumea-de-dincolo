# Logofătul conacului

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `conac.png`, `portret.png`, `preview.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Cheia `logofat` montează două piese statice pe rigul Folk `steward` din sala boierească. Dosarul de montaj și textul jucabil sunt în [role.json](role.json). [Sursa Blender](modelare.py) generează ambele GLB cu `bpy` 4.5, în metri, în raport cu originea fiecărei articulații.

## Rang și construcție

Logofătul rămâne omul fără nume care ține socotelile conacului lui Radu. La masa de ospăț cunoaște jumătatea de răboj cu douăsprezece crestături. Accesul la socoteli și la actele casei e canonic. Rangul juridic, averea și vârsta exactă rămân nedeterminate. Căruntețea rigului sugerează un om trecut de prima tinerețe. La conac îl disting de Radu închiderea petrecută cu o singură piesă de alamă și de Costea finisajul îngrijit al unei haine purtate la lucru în sală. [Fișa istorică](../../history/logofat.md) · [Inventarul rolului](../../canon/roles.json) · [Șăineanu, sensurile titlului](https://dexonline.ro/definitie/logof%C4%83t/802252)

Croiul extrapolează prudent din reperul muntean de la sfârșitul secolului al XVII-lea și din studiul croiurilor aflate în circulație. Postavul mediu încheiat peste cămașă este o alegere pentru o sală răcoroasă din vremea socotelii recoltei. Jocul poate păstra același ansamblu la reveniri. Boneta cu clini culcați, gulerul de postav, cheotoarea întărită și tighelele fac vizibile îmbinările. Pomeții au relief discret și ușor asimetric, iar perciunii pieptănați se subțiază înaintea urechii. Fruntea, pleoapele, gura, barba animată, mâinile și actele folosesc rigul existent. Croiul și pieptănătura sunt interpretări originale, cu încredere istorică mică pentru forma lor exactă. [INP, curtea de la Potlogi](https://www.patrimoniu.ro/ro/profiles/curtea-de-la-potlogi-db) · [Mihai Dragnea, pp. 66–72 ale PDF-ului](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66)

## Nasturele și urmările

Talgerul de alamă are buza bătută, o zonă lustruită de deget și o cumpănă cu două tipsii în relief. Nasturele e canonic în poveste. Ștanța, uzura și felul prinderii sunt invenții de atelier. Piesa materializează ezitarea din replica existentă. Omul obișnuit să citească primul își amintește că și mâna lui poate greși.

- **Întoarce socoteala spre musafir.** La revenire, logofătul ridică brațul de pe fila întoarsă și lasă musafirul să arate rândul.
- **Lasă o a doua măsură pe masă.** La revenire, o pană de fag proptește piciorul care juca, iar musafirul poate încerca măsura.

Urmările sunt observații mute în portret, după replica rostită, și reapar în funcție de alegerea deja salvată. Fila și pana de fag fac parte din text. Montajul mecanic cuprinde boneta, chipul și haina cu talger. Răbojul rindeluit își păstrează traseul propriu.

## Dovezi

- Montaj neutru cu rigul inițial în stânga și pachetul în dreapta. Vederi din față, trei sferturi și profil.
- Conacul la distanța de explorare cu 0/3 indicii la răboj și oferta H. Cadrul efectiv de dialog arată costumul și cele două răspunsuri.
- Piesele izolate. Validarea Godot 4.5.1 a importat două GLB cu 13.444 de triunghiuri în total. Montajul și conacul au fost randate cu OpenGL pe afișajul dedicat.
- [Proba jucabilă](probe/proba_logofat.gd) verifică montajul pe `steward`, apropierea, H, tastatura și clicul, Esc și revenirea camerei, ambele alegeri, salvarea veche, o valoare veche greșită și reîncărcarea ambelor urmări. Verifică și încărcarea celor trei replici din banca actuală, precum și răspunsul feței și orientarea pieselor. `portraits_test` a trecut 71 de întâlniri. `secrets_test` și `houses_test` au trecut.
- Banca instantaneului are un index anterior, fără cele trei replici. Proba de voce a citit banca din checkout-ul activ prin legături locale în copia de test. Am verificat încărcarea fluxurilor, fără audiție manuală. Proba de montaj a acoperit postura neutră, salutul și dialogul din conac. Cadrele la alte sezoane sau o rulare în ansamblul complet al distribuției rămân de revizuit la integrarea regizorală.

Scripturile de probă se copiază în `godot/tests/` dintr-o asamblare privată cu rolul activ. Se rulează cu `--script res://tests/proba_logofat.gd` și, pentru imagini, `--script res://tests/randare_logofat.gd -- DOSAR_IEȘIRE`. [Contractul atelierului](../../CONTRACT.md)
