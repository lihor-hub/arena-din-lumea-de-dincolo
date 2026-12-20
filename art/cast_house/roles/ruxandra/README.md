# Ruxandra · Șaua Spartă

Ruxandra e călăuza care cere un nod bun ca plată pentru drumul de întoarcere. Urcă și când eroul refuză ajutorul ei. Averea, vârsta exactă și rangul nu sunt precizate. Am lucrat pentru o femeie matură, cu echipament întreținut și suficient pentru munca ei, la trecerea dintre bolniță și creastă. Profilul tehnic `scribe` dă baza feței și a corpului. Meseria vine din `regions/glass/story/canon.gd` și din montajul din `regions/glass/people.gd`.

## Piese și întâlnire

- `pieptanatura.glb` urmează calota și împletiturile existente. O bandă de lână se ridică peste frunte și coboară la tâmplă, cu o petrecere la ceafă și trei împunsături vizibile acolo unde marginea s-a ros. Rama asimetrică lasă vizibile arcada, pomeții, nasul și bărbia sculptului canonic, inclusiv din profil. Orbitele, buzele și formele de expresie aparțin actorului existent.
- `haina.glb` adaugă foaia scurtă de postav peste deschiderea hainei. La gât are guler ridicat pe o parte, la margini tiv rulat, iar la brâu intră sub legătură. Chinga funiei urmează foaia, iar o punte îngustă ține peticul de lână îndoit, cât să-l scoată dintr-o singură mână. Țesătura mai deschisă la muchie și cusătura rară arată uzura. Stratul merge și în bolniță, în aceeași ținută de lucru. Două GLB-uri statice, cu materiale încorporate, pe articulațiile `head` și `torso` ale formei `glass`. Oglinda, priza și ținuta de sub strat sunt cele ale jocului.
- `role.json` aduce peticul în întâlnirea personală existentă. Ruxandra vrea să poată deosebi cererea de ajutor de o licărire întâmplătoare. În alegerea 0, peticul acoperă lumina între cele două sclipiri și lasă timp de răspuns. În alegerea 1 rămâne sub punte, iar colțul mat servește probei scurte de la piciorul potecii. Ambele consecințe sunt observații mute, redate și la revenirea cu răspuns salvat. Sunt o probă locală între călăuză și drumeț. Semnalul de mai târziu dintre creastă și bolniță are în continuare trei licăriri și încă una.

## Izvoare și libertăți

- Analogie constructivă pentru foi, îmbinări și margine întoarsă. Piesa ASTRA este o cămașă bărbătească mult mai târzie, de la Fântâna-Hoghiz. Am preluat ideea de croi economic, cu piese de pânză îmbinate. [Institutul Național al Patrimoniului, fișa 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)
- Gospodăria din Bucovina leagă materialele textile de o economie montană și arată locul hainelor de sărbătoare în casă. Am ales o haină de lucru ținută strâns pe corp, cu singurul accent pe peticul din mâna călăuzei. Analogie târzie, de context. [Muzeul Național al Satului, Gospodăria Fundu Moldovei](https://muzeul-satului.ro/despre-noi/patrimoniul-muzeului/expozitia-permanenta-in-aer-liber/gospodaria-fundu-moldovei/)
- Intervalul 1650–1700 rămâne reperul atelierului. Croiul exact al apărătorii, felul de prindere al bentiței, pantalonii, oglinda cu semnal și clima rece a crestei țin de joc și de decizia artistică. Mijloacele Ruxandrei se citesc din grija pentru unelte și materialele folosite. Modelele sunt originale, construite în `modelare.py` cu Blender, pe baza măsurilor de montaj ale rigului existent.

## Probe

- `preview.png` arată piesele separat, normalizate de utilitarul atelierului.
- `portrete.png` arată rigul de bază sus și montajul jos, din față, la trei sferturi și din profil, în lumină neutră.
- `tinuta.png` arată de la stânga la dreapta Ruxandra de bază, Ruxandra cu piesele noi în repaus, Ruxandra cu oglinda ridicată și Dobra, în lumină neutră. `siluete.png` folosește aceeași ordine și reduce cadrele la contur.
- `munte.png` arată montajul în decorul și lumina jocului. Sus, lângă paturile bolniței înainte de întâlnire. Jos, lângă oglinda de peste spintecătură, pe ruta de corn fără călăuză tocmită. Cadrele sunt din Godot 4.5.1, pe copia privată a atelierului, cu Mesa pe CPU. `randare.gd` primește ca argument directorul de ieșire în care scrie cadrele sursă.
- Verificatorul atelierului a importat ambele modele. `verificare.gd` a verificat montajul, oferta din proximitate, priza și controalele feței. Stări montate din date de test: paturi, adăpost, luciul stâncii în capitolul vechi, corn cu ghid, semnal fără ghid, ramura ocnei și momâia după Luca. În campanie a verificat cele două alegeri prin tastă și buton, Esc, salvarea veche, răspunsul memorat și reapariția observației după citirea salvării. Scriptul se rulează ca `--script res://ruxandra_test.gd` după copierea lui cu acest nume în proiectul privat deja asamblat cu pachetul.

`portraits_test.gd` a trecut 71 de întâlniri. Testul poveștii Munților de Sticlă a acoperit 24 de evenimente și 21.912 parcurgeri fără erori. Ambele au rulat în instantaneul privat cu pachetul montat.

Probele vizuale acoperă repausul și punctul de sus al gestului. Pantalonul traversează pe alocuri poala modelului de bază; defectul se vede și în cadrul anterior montajului. Audiția vocilor și o parcurgere vizuală continuă a animației rămân pentru integrarea regizorală. Colțul mat și mânuirea peticului rămân detalii narative. Modelul arată peticul în repaus, prins la piept.

`haina.glb` are 27.412 triunghiuri. `pieptanatura.glb` are 15.472 triunghiuri.
