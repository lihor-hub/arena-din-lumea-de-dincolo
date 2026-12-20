# Zgripțuroaica

Cheia este `zgrip`. Cuibul din Nori este arena duelului 4. La Cuibul de pe stânci, de la q13, rămâne urma fără actor. Zgripțuroaica îngrijește ouăle pe ger și apără cuibul. Vârsta exactă și specia rămân nedeterminate. Rangul, averea și portul omenesc nu se aplică. Am păstrat schimbul limbii de bronz pe mantia Ilincăi.

## Model și poveste

- `cap.glb` pleacă de la orbitele, ciocul cârlig și gâtul existente. Creștetul se curbează spre ceafă într-o coamă suprapusă peste penele deschise, cu sprâncene deasupra orbitei și pene scurte pe tâmplă. Penele obrazului se lățesc spre gât. Bucățile de lângă ochi și gură lasă libere formele canonice.
- `aripi.glb` adaugă remige pliate și acoperitoare în două rânduri. Steagurile asimetrice, muchia îngustă, nervura convexă și crestăturile mici dau conturul. O singură remigă aurie are vârful despicat, înnegrit, cu lipsuri în steag. În rest, penele apărate de stratul superior păstrează marginea întreagă. Corpul, ghearele și mișcarea rămân cele ale luptei.
- `pana.glb` folosește același profil de remigă, cu vârful ros și ars, înfiptă între lespezi lângă cuib. Este o urmă statică la ancoră. Mișcarea penei și trecerea umbrei din urmări sunt sugerate de text.
- Pentru coborârea spre ouă, jucătorul poate lăsa pana să arate vântul sau o poate pune lângă ieșitura joasă. Prima urmare arată cum se citește vântul înainte de sosirea păsării. A doua fixează pragul de la care aripa poate coborî. Cele două observații tăcute se citesc după răspunsul original și reapar pe alegerea păstrată în salvare.

## Documentare

Sarcina, schimbul și pragul apar în `godot/tale.gd`; forma de duel și ochii în `godot/duel.gd` și `godot/enemies/looks.gd`; alegerile și oferta în `godot/atelier/portraits/{valley,encounters}.gd`. Intervalul de referință din ghid rămâne un reper pentru lumea oamenilor. Cuibul păzit și legătura cu puii au o paralelă de motiv la Ispirescu. [Petre Ispirescu, Prâslea cel voinic și merele de aur](https://ro.wikisource.org/wiki/Pr%C3%A2slea_cel_voinic_%C8%99i_merele_de_aur)

Asimetria remigei și distincția dintre cotor, nervură și steaguri urmează anatomia generală a penelor. Am luat poziția ochilor și profilul cârligului ca repere de răpitoare. Coama înaltă, mărimea păsării, remiga aurie și ritmul modelat al crestăturilor sunt licențe fantastice. Cauza arsurii rămâne deschisă. Toate formele și materialele sunt originale. [Cornell Lab, Feather Anatomy](https://academy.allaboutbirds.org/feathers-article/) · [LafeberVet, Raptor Anatomy Fundamentals](https://lafeber.com/vet/raptor-anatomy-fundamentals/)

## Probă

- `modele.py` reproduce cele trei GLB-uri cu Python și modulul Blender 4.5.3 `bpy`. `role.json` montează piesele pe articulațiile capului și pieptului, respectiv la sol la ancoră.
- Godot 4.5.1 a verificat schema, importul și triunghiurile în `cast_house.py check zgrip`. `preview.png` arată piesele separat. Proba montată în lumină neutră arată capul din față, trei sferturi și profil, cu stratul capului ascuns sus și vizibil jos.
- Proba headless în copia privată a verificat semnalul de retragere și cel de victorie, apariția la q13 și dispariția la q12, oferta prin H, Esc fără scriere, alegerile distincte, salvările vechi și revenirea din salvare. Un Fighter martor fără straturi a dat aceleași puncte de contact și de lamă la 95 de pași ai tăieturii angajate. `portraits_test` a trecut 71 de întâlniri.
- Replica duelului a fost decodată din banca existentă. Cele trei replici personale canonice nu au intrări în banca instantaneului. Au fost probate ca subtitrări. Textul nou este observație mută.
- `duel-montat.jpg` arată arena la distanță de joc. De sus în jos: ținuta canonică, straturile montate și tăietura angajată. `urma-montata.jpg` arată aceeași vedere lângă Ilinca, cu urma ascunsă în stânga și montată în dreapta. Comparațiile folosesc vizibilitatea straturilor în același cadru. Randările au folosit Godot Compatibility pe Mesa llvmpipe. Proba vizuală a duelului a raportat resurse reziduale la închiderea procesului de randare. Proba headless a trecut fără aceste erori.
- Textele celor două urmări au trecut proba de afișare headless. Randarea în Vale a ajuns la perechea de cadre lângă cuib înainte de expirarea timpului. Portretul cu fiecare urmare și randarea Forward+ nu au fost capturate.
