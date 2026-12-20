# Sandu, păzitorul convoiului

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `detalii.png`, `scena.png`, `portret.png`, `preview.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Sandu păzește convoiul și frâna timp de trei zile. Apare în Câmpia de Aramă, întâi la `copper.convoy`, apoi la `copper.watch`, după ce convoiul a fost descărcat. Are autoritate de drum, fără rang domnesc. Averea și vârsta lui nu sunt precizate în joc. E un om viu cu actor propriu (`copper/Sandu, păzitorul convoiului`, bază `market`, unealta `hook`), deci nu o urmă și nici un adversar. În lupta convoiului are doar glas. Corpul de luptă al omului cu ciocanul aparține altui rol. Reperele canonice sunt `regions/copper/people/{profiles,actor}.gd`, `regions/copper/people.gd`, `regions/copper/story/{canon,scenes}.gd`, `regions/copper/encounters/cases.gd` și `atelier/portraits/regions.gd:64`.

## Siluetă, gest, semn

Baza negustorului îi dă pălăria cu pană și haina lungă. Fișa istorică cere un semn de muncă, ca Sandu să nu fie luat pe drum drept negustor. Toate piesele sunt montate pe forma `copper`, singura în care apare actorul.

- **Cap** (`palarie-si-snur.glb`): pe calotă e înnodată o cârpă de semnal, roșu spălat. Colțul vârât sub nod acoperă pana de negustor, iar coada cade peste bor. Un șnur de cânepă coboară de sub bor pe lângă obraji și se leagă sub bărbie, ca pălăria să nu cadă când Sandu urcă pe car. Pe pometele stâng are o cicatrice palidă, lăsată de o curea ruptă. Ochii, pleoapele, gura, barba și expresiile rămân ale rigului.
- **Haină** (`haina-de-convoi.glb`): haina are fante laterale pentru urcatul pe car, cu opritoare rotunde de piele cusute la capăt. Buzunarul peticit stă la îndemâna mâinii libere, iar din el iese capul bătut al penei de fag pe care Pavel o pune sub roată. Pe șoldul dinspre cârlig atârnă un colac de funie de tei prins în gaica de la brâu, cu capătul liber înnodat. Tivul are urme de mâl uscat pe laturi, unde mantia nu-l acoperă.
- **Cot stâng** (`cot-de-frana.glb`): o întăritură de piele tivită și cusută, mai roasă la mijloc, pe cotul pe care Sandu îl sprijină pe frână.
- **Încheietura dreaptă** (`curea-de-carlig.glb`): o curea trece prin coada cârligului și urcă sub manșetă, iar o legătură de sfoară cerată e răsucită pe coadă, înainte de fier. Cârligul lui Achim are același model de bază, dar nu are aceste legături.

Bandajul rigului de pe brațul cu cârlig și etuiul de piele de la brâu rămân la locul lor. Fișa propunea aceeași haină, curățată, la straja vadului. Forma `copper` acoperă însă ambele stații cu un singur montaj, așa că piesele nu au două stări.

## Întâlnire

Titlul din portret, „Cârligul tocit și cârpa înnodată pe pălărie”, numește două obiecte care se văd pe model. Fiecare alegere primește o observație mută în cadru, afișată după replica originală:

- **0, două bătăi:** capul carului răspunde cu două bătăi, iar Sandu își sprijină iar pe frână cotul peticit.
- **1, cârpa la roată:** Sandu rupe o fâșie din cârpa de pe pălărie și o leagă de spița din urmă. Restul rămâne pe calotă, așa că modelul fără două stări nu contrazice observația.

Numele, replicile, alegerile, vocile, cheia `sandu` din salvare și evenimentele de quest sunt cele canonice.

## Izvoare și limite

- Portretul zidarului, tabla tăbăcarilor și lada rotarilor (Băjești 1669, Făgăraș 1643, Agnita 1653) sunt reperul pentru diferențierea prin muncă. Nu documentează portul unui păzitor de convoi. [Revista muzeelor și monumentelor 9–10/1979, p. 112](https://biblioteca-digitala.ro/reviste/revista-muzeelor-si-monumentelor-muzee/dl.asp?filename=revista-muzeelor-si-monumentelor-muzee-09-10-1979.pdf#page=112)
- Croiul drept, clinii și întăriturile cusute de la cămașa ASTRA 232 P sunt o analogie constructivă târzie, de la sfârșitul secolului XIX sau începutul secolului XX. [ASTRA 232 P, Fântâna-Hoghiz](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)
- Gospodăria Fundu Moldovei arată că straiele de lucru se țin separat de cele de sărbătoare. [Muzeul Național al Satului](https://muzeul-satului.ro/despre-noi/patrimoniul-muzeului/expozitia-permanenta-in-aer-liber/gospodaria-fundu-moldovei/)
- Încrederea istorică e scăzută pentru ansamblul exact. Fantele, cârpa, șnurul, pana și colacul de funie sunt alegeri artistice de lizibilitate, potrivite reperului 1650–1700 al atelierului. Geometria, materialele și textul sunt originale. `modele.py` folosește geometria actorului canonic doar ca riglă, pentru a așeza piesele pe suprafață. Rigla e extrasă cu `rigla.gd` din copia asamblată fără pachet. Nu am copiat în GLB nicio plasă a jocului.

## Probe

- Înainte și după: rândul de sus arată actorul canonic, rândul de jos actorul cu pachet, în față, trei sferturi, profil și spate. Studio neutru, aceeași scară.
- Detalii: capul înainte și după, apoi cotul și fanta. În scenă: `copper.convoy`, apoi `copper.watch` după descărcare, în lumina regiunii. Portretul jucabil e un cadru din proba narativă. Piesele izolate vin din `cast_house.py preview`.
- `proba_narativa.gd` (în `tests/` al copiei asamblate) verifică numele și cheia canonice, titlul nou cu replicile neschimbate și textele cerute băncii de voci. Pentru convoi, convoi cu taxa plătită, straja după `copper.convoy` 0 și straja după `copper.convoy` 1 verifică ruta, cele patru piese, ierarhia cârligului și a prizei, oferta de proximitate și canalele feței. Verifică apoi clipitul, privirea și gura sub pălărie, piesele fixe pe articulații în ciclul de lucru și cârligul nemișcat în priză. Pentru ambele alegeri verifică Esc fără scriere, tasta și clicul, replica și observația, încăperea în casetă, revenirea din salvare, refuzul suprascrierii și pragurile de quest neatinse.
- `proba_vizuala.gd` produce cadrele. Pentru refacere: `rigla.gd` → `rigle.json`, apoi `python modele.py rigle.json` cu Python din mediul Blender 4.5. Rezultatele rulării sunt în [probe.txt](probe.txt).
