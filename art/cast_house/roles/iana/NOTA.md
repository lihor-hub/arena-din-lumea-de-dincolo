# Iana, de la bolniță

Cheia acestui dosar este `iana`. Iana îngrijește oamenii din Târgul cu ziduri și trece între intrarea bolniței, paturi și rufe. Accesul la pânză și apă vine din munca ei. Averea, statutul clerical și vârsta exactă rămân deschise. Părul încărunțit și postura profilului susțin lectura unei femei mature. Croiala este de lucru, pentru interior și prag, cu mâneca lungă pe care Iana o numește în joc. Straturile acoperă trecerea din odaie în aer răcoros. Dosarul conține ipostaza din Târg, fără o stare vestimentară separată de sărbătoare.

## Croială și montaj

- `head` · Basma de in tăiată pe bie, cu foaie coborâtă la ceafă, tiv pliat, nod și două capete la stânga. Șuvițele încărunțite se strâng spre tâmple. Deschiderea urmărește arcadele, lasă pomeții și mandibula să se citească și păstrează profilul nasului. Pielea articulată, privirea, clipitul și gura vin din sculptura existentă.
- `torso` · Partea cu piept și bretele a șorțului, brâul de lucru și rezerva de feși la stânga. Modelul dă patru foi, o muchie cusută cu ață cărămizie și o legătură strânsă la mijloc. Feșele de la brâu stau la îndemână și lasă mâna liberă pentru teancul pe care Iana îl ridică deja.
- `hips` · Panou de in separat, cu falduri prinse în talie, margini întoarse și întăritură cusută la colțul apucat la spălat. Fusta de lână și încălțările vin din ansamblul canonic.
- `elbow_l`, `elbow_r` · Manșete răsfrânte cu tiv pe îmbinările existente. Cămașa lungă și partea superioară a mânecii rămân vizibile. Mâinile și feșele din gestul canonic își păstrează montajul.

Piesele din `role.json` sunt plase statice originale, cu materiale încorporate și măsuri relative la articulații. `modele.py` le regenerează cu Python și modulul `bpy` din Blender 4.5. Paleta straturilor noi reflectă pânza spălată și culorile de fond ale personajului.

## Fașa și scaunul

Întâlnirea existentă pornește de la oameni care cer pansament când vor de fapt să stea lângă un pat. Fașa de schimb de la brâu face vizibil obiceiul Ianei de a păstra pânza pregătită. Când scaunul este pus la fereastră, vizitatorul îl aduce singur la pat și Iana îl pune iar la loc. Când fașa marchează spătarul, vizitatorul o lasă acolo și Iana păstrează semnul pentru următorul om. Cele două observații mute apar la capătul răspunsurilor existente și reapar la revenirea după încărcare. Patul al patrulea, planșa pomelnicului și traseul prin spălătorie își păstrează funcțiile din poveste. Scaunul și fașa de pe spătar sunt consecințe narative în pagina de dialog.

## Surse și limite

- Numele, îndeletnicirea, modelul de bază `sheep` și gestul feșelor vin din `godot/regions/court/people.gd`, `people/profiles.gd`, `people/actor.gd` și `story/canon.gd`. Alegerile și textele rostite rămân în `godot/atelier/portraits/regions.gd`.
- Bolnița de la Hurezi, ctitorită în 1696 de doamna Maria Brâncoveanu, oferă un reper instituțional oltenesc. Croiul și asocierea dintre fașă și scaun sunt decizii artistice ale jocului. [Comisia Națională a României pentru UNESCO, Mănăstirea Hurezi](https://www.cnr-unesco.ro/uploads/media/f1551_patrimoniu-material-ro-site.pdf#page=11)
- Fișa atelierului citează ia T123 din Vâlcea, mult mai târzie, pentru pânza de in și închiderea la mânecă. Am folosit analogia pentru întreținerea pânzei și construcția manșetei. Basma, faldurile, cusătura și peticul au fost desenate pentru Iana. [MNȚR, fișa T123 citată în istoricul atelierului](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439)

## Probe

`canon.png` și `portret.png` compară capul și pieptul actorului din Târg la repaus și în trei unghiuri, în lumină neutră. `gest.png` arată actorul montat la ridicarea feșelor. Pentru repetare, copiază `proba_vizuala.gd` în proiectul privat și rulează cu argumentele descrise în fișier. Modelul actorului și poziția articulațiilor vin din codul Târgului. Cadrele neutre folosesc o cameră ortografică de probă.

`proba_iana.gd` verifică montajul prin scena Târgului, apropierea, tastatura, clicul, Esc, subtitrările, salvarea veche, încărcarea ambelor opțiuni și canalele de expresie. Copiază fișierul în proiectul privat și rulează `--headless --script res://proba_iana.gd` cu un XDG separat și numai pachetul Ianei instalat. Clipitul și privirea sunt verificate prin ponderile rigului. Perechile vorbitor–replică sunt verificate la colectare, fără probă auditivă.

`targ.png` arată Iana lângă paturile bolniței, în centrul imaginii, cu lumina scenei și cu Vochița în prim-plan. Camera este de probă. `preview.png` arată piesele separate, normalizate de utilitarul atelierului.

Rulare în Godot 4.5.1, pe instantaneul privat al atelierului:

- `cast_house.py check iana` · patru modele validate, cinci îmbinări la montaj.
- `proba_iana.gd` · 54 verificări, zero erori.
- `tests/portraits_test.gd` · 71 de întâlniri, zero erori.
- `regions/court/story/tests/signs_test.gd` · zero erori la planșa bolniței.

Randările acoperă repausul și ridicarea feșelor. Ipostazele de sărbătoare și comparația randată cu Dobra și Irina rămân în afara probei. Pachetul se asamblează prin contractul atelierului și a fost testat în copia privată.
