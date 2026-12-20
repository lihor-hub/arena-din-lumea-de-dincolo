# Sânziana · Para, pietrele și buzunarul peticit

## Chip și port

Sânziana este fiica străjerului Dinu și a Vochiței, fina brutăresei Anica. Clopotul a luat-o la trei zile după botez, cu șapte ani înainte. Poartă haine de copil dintr-o gospodărie obișnuită, potrivite pentru prispă și drum, iar repararea unei piese bune ține de folosire. Sursele jocului stabilesc familia și vârsta. Venitul gospodăriei și țesătura exactă rămân necunoscute. Vezi `history/sanziana.md` și `src/godot/regions/{court,beyond}/story/canon.gd` din atelier.

Fruntea deschisă, tâmpla mai joasă pe o parte, urechea de sub șuviță și coada scurtă, strânsă la ceafă, îi dau un profil propriu. Pistruii urmează volumul pomeților, cu poziții măsurate separat pe sculptura din Vale și pe cea din Tărâm. Buza, mandibula și ochii păstrează sculptura articulată. Trei mărgele mici, mate, prind nodul împletiturii și duc motivul din Tărâm în ambele ipostaze. Mărioara își păstrează cele două cozi lungi și Mihai părul scurt.

Vesta are o față petrecută, croită să urmeze răscroiala umerilor și adunată într-o cheotoare cu prindere de lemn. Buzunarul are burduf scurt, buză întoarsă și petec cu trei împunsături vizibile. Pânza opacă și postavul se potrivesc jocului în jurul Sânzienelor și răcorii de la prispă. Broderia și brâul de pe haina de bază rămân la vedere, potrivite și pentru masa de întoarcere. Para din Tărâm e în mâna animată, unde o pune jocul.

Am folosit descrierea iei T123 pentru distincția dintre pânza țesută, marginea întărită și ornamentul dens al unei piese de păstrat. Obiectul e din Vâlcea, de la sfârșitul secolului XIX. Intervalul 1650–1700 din ghid rămâne un reper artistic pentru Muntenia jocului. Buzunarul peticit, felul în care cade coada și prinderea celor trei mărgele sunt soluții originale ale acestei lumi, cu încredere istorică scăzută pentru croiul exact. [Fișa INP a iei T123](https://clasate.cimec.ro/Redirect.asp?k=FD1BE68E2BED4D32A209677DF73B8439)

## Întâlnirea

Întâlnirea personală rămâne cea despre cum să-i facă loc unui musafir fără să dea jos pietrele. Cercul lasă mijlocul pentru para împărțită și deschide un loc alături de ea. Șirul arată drumul până la locul pregătit și păstrează pentru oaspete jumătatea cu codiță. Sânziana mângâie petecul în cerc sau îi urmărește cele trei împunsături până la palma întinsă. Gesturile sunt observații mute în portret, după replica originală. Alegerea stă în `personal_encounters.sanziana` și se recitește și după întoarcere, prin `bells_sanziana`. Condiția glasului Vochiței și pietrele rămase la prispă țin de firul canonic al Clopotelor.

## Predare și probe

- `role.json` montează `carare-vale.glb` și `carare-taram.glb` pe cap și `vesta.glb` pe trunchiul Folk. Geometria și materialele sunt originale. `modele.py` le regenerează cu biblioteca bpy 4.5.
- `preview.png` este proba pieselor individuale. `proba-vale.jpg` și `proba-beyond.jpg` arată actorii canonici și aceiași actori cu piesele montate. `proba-distributie.jpg` pune Sânziana între Mărioara și Mihai. `cadre.gd` produce cadrele neutre.
- `proba-in-joc.jpg` arată fiecare ramură în camera de dialog și fiecare actor la 3,8 m, în decorul și lumina scenei. Pentru cadrele la distanță, proba mută camera și ascunde temporar eroul ca să lase actorul la vedere. Cadrul din Vale folosește poziția de la răscruce.
- `proba.gd` trece în copia privată Godot 4.5.1. Verifică oferta H la prispă, clopotnița, dispariția din Tărâm, apariția la moară și răscruce, tastatura și clicul, Esc, cele două alegeri, salvarea veche fără cheie și intrarea deteriorată, recitirea din fișier și ecoul după schimbarea regiunii. Testează clipitul, privirea, mișcarea gurii, nuanța, priza perei și montarea pe rigurile de copil.
- Trec `cast_house.py check`, `portraits_test` (71 de întâlniri), `child_costume_test`, `mihai_face_test`, `anatomy_test`, `textiles_test`, `test_motion`, `world_test` (11.922 de verificări) și `walk_test` rutele 0 și 4 (652 și 574 de verificări). Ruta 4 joacă întoarcerea Sânzianei după glasul mamei.
- Cele trei perechi canonice vorbitor–text intră intacte în indexarea întâlnirilor. Instantaneul băncii de voci are 0 din 3 clipuri de portret pentru Sânziana. `voice_test` raportează cinci eșecuri cunoscute la Mihai și Petru tăietorul. Materialele de aici nu adaugă audio. Proba vizuală și de joc folosește instantaneul atelierului.
- `test_people` raportează aceleași 46 de eșecuri cu pachetul montat și cu registrul gol. Sonda camerei apelează `get_tree()` pe `ShotFixture`, care este `RefCounted`. `story_test` a depășit limita de 70 s a rulării. Godot GL a semnalat două texturi nedezalocate la închiderea capturii, după salvarea imaginilor și trecerea aserțiunilor.

Pentru repetare, pune `cadre.gd` și `proba.gd` în rădăcina copiei private asamblate. Rulează `--headless --script res://proba.gd` pentru alegeri și montaj. Pentru capturi în scenă, rulează același script cu renderer și cu `-- <dosar-capturi>`. Scriptul `cadre.gd` primește `-- original <dosar-capturi>`, `-- mounted <dosar-capturi>` sau `-- lineup <dosar-capturi>`.
