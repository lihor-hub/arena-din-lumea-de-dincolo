# Grăjdarul conacului — `grajdar`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `atelier.png`, `la-conac.jpg`, `dialog-la-conac.jpg`, `urma-la-conac.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Angajatul fără nume al conacului lui Radu, nu logofătul, nu stăpânul și nu clopotarul din piață. În `godot/threads.gd`, sarcina „Cercetează lefurile de la conac” îl arată primind leafă prin Vătaful Costea; nu stabilește suma, averea, statutul juridic sau o vârstă exactă. În `godot/valley.gd`, numai sarcina cu acest vorbitor mută actorul `villager` la conac. Altminteri, dacă `q ≥ 6` și Radu este vizibil, întâlnirea are o urmă la conac (`godot/atelier/portraits/encounters.gd`).

## Port de lucru

- Adult de vârstă mijlocie ca propunere vizuală, nu biografie nouă: punte nazală convexă, ușor deviată, păr tuns inegal la tâmple și ceafă. Ochii, pleoapele, gura, mustața animată și baza căciulii sunt cele canonice. Calota modestă, asimetrică, are clini și tiv întors, fără podoabe de rang.
- Foaie îngustă de piele unsă, nu șorțul lat al unui fierar: își ia frecarea când sprijină curelele la piept. Bretea pe un umăr, buzunar plat de pânză pentru ață, petec la piept, margini cusute. Mâneca cu acul are o întăritură și o bridă care acoperă vârful; cealaltă are o manșetă mai scurtă. Se vede că le păstrează în stare bună, nu că ar fi sărac. Straturi ușoare peste cămașa canonică, potrivite muncii în vale în apropierea Sânzienelor; nu primește mantie de iarnă, uniformă sau ținută inventată pentru o paradă nevăzută.
- Urma este o curea încolăcită cu o cataramă de fier, pe o scândură joasă lângă prag. Nu repetă acul aflat în mânecă și nu adaugă un om la ofertă. Atât dosul curelei, cât și dosul urechii acului rămân neexpuse: contractul montează aceleași obiecte înainte și după alegere, fără să prezinte dinainte vreun semn drept fapt.

## Miza acului

Întâlnirea existentă „Ac de ham trecut prin mânecă” rămâne singura poveste personală. Un om căutat numai când se rupe ceva vrea să i se cunoască mâna, dar nu să imite stema conacului. Cusătura pe dedesubt îi lasă semnul pe lucrare, de citit doar la desfacerea curelei; punctul bătut pe dosul urechii acului îi păstrează semnul pe unealta lui, fără să marcheze lucrul predat. Observațiile mute fixează unde rămâne semnul. Numele, întrebarea despre lefuri, replicile, ordinea răspunsurilor, vocile, cheia și progresul nu sunt înlocuite.

## Izvoare și libertăți

Urmează fișele [`history/grajdar.md`](../../history/grajdar.md) și [`history/guide.md`](../../history/guide.md). [Ateliere și oameni la lucru: Băjești 1669, Făgăraș 1643, Agnita 1653](https://biblioteca-digitala.ro/reviste/revista-muzeelor-si-monumentelor-muzee/dl.asp?filename=revista-muzeelor-si-monumentelor-muzee-09-10-1979.pdf#page=112) oferă, prin fișă, repere de diferențiere prin muncă, nu port de grăjdar. [ASTRA 232 P, Fântâna-Hoghiz](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F) este analogie târzie și din altă zonă: folosesc construcția din foi și întărituri, nu pretind că piesa atestă portul de conac în 1650–1700. Puntea nasului, freza, șorțul, brida acului și pregătirea curelei sunt interpretări originale pentru Vale; nicio fotografie sau textură de referință nu a fost inclusă. `modele.py` folosește adâncimea, normalele și tonul capului canonic numai la îmbinarea punții; nu exportă capul sursă sau blend-shape-urile lui.

## Probe în Godot 4.5.1

- `atelier.png`: clopotarul cu mostra atelierului, apoi grăjdarul frontal, trei sferturi și profil. Aceeași bază Folk, aceeași lumină neutră. Se văd adaosul pe puntea nasului, căderea asimetrică a calotei, croiul îngust și poziția acului pe cotul îndoit.
- `la-conac.jpg` și `dialog-la-conac.jpg`: Vale, `q=6`, `arc=1`, de la distanța de apropiere și în camera canonică de dialog. `urma-la-conac.jpg`: Vale, `q=7`, detaliu al urmei la picioarele boierului; unghi de inspecție, nu cameră nouă de joc. Randări GL Compatibility (Mesa CPU).
- `cast_house.py check grajdar`: 5/5 GLB-uri acceptate și importate. `portraits_test.gd`: 71 întâlniri, 0 erori. `proba.gd`: 0 erori; actorul comun și urma se exclud, scena se deschide din tastatură și cu clic, Esc nu înregistrează o alegere, ambele observații încap, iar răspunsul salvat se recitește și din urmă. Proba verifică și canalele `Blink`/`Gaze`, identitatea feței și replica/sarcina canonică. Rulează `proba.gd` numai după montarea pachetului într-o copie privată importată, cu salvări XDG izolate. `cadru.gd` și `cadru-conac.gd` refac capturile în aceeași copie, cu mostra clopotarului opțională pentru comparație.
- Nu am ascultat vocile și nici nu am parcurs toate cadrele de animație, toate iluminările sau rendererul Forward+. La distanța de explorare se citește plastronul, nu acul; acul este reper de aproape. Nu există o ramură de port ceremonial pentru această cheie.
