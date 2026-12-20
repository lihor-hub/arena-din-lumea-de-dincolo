# Sima din Tărâm · `sima`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.png`, `dovezi/cap.png`, `dovezi/silueta.png`, `dovezi/explorare.png`, `dovezi/oferta.png`, `dovezi/alegere-0.png`, `dovezi/alegere-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

[Dosarul de montaj](role.json) pune două straturi pe actorul uman din Tărâm (`beyond/Sima`, bază `market`, unealtă `pretzels`), numai în forma `beyond`, pe `head` și `torso`. Sima e fratele lui Gavril, cel cu care socotea. Negustoria și averea lui nu sunt confirmate. Apare la „Taraba cu pere” (`beyond.sima`) doar după `glass.gavril`, cum cere `regions/beyond/people.gd`. Nu e Sima negustorul din vale (`sima_negustor`, marfă de Dunăre, năframă albăstrită) și nu are alias nou. E om viu, cu actor propriu, deci nu are urmă (`trace`). Repere: `atelier/portraits/{regions,encounters}.gd`, `regions/beyond/{people,story,world}.gd`, `regions/beyond/people/{profiles,actor,voices}.gd`, `regions/glass/story/{canon,scenes}.gd`, [fișa istorică](../../history/sima.md).

## Formă și lucru

- **Silueta, `palarie.glb` (head).** Peste banda pălăriei canonice e legat un șnur de lână răsucit din două fire: verde-cenușiu `5b7272` și in nevopsit `c3aa82`. Nodul și cele două capete stau pe partea −X. Tot acolo, prins cu ață de in, stă covrigul strâmb, pus deoparte pentru Gavril, cum spune replica lui: „Am pus deoparte covrigul strâmb pentru Gavril”. Covrigul e făcut din două vițe răsucite. Are o latură turtită, o cocoașă și sare mai multă pe o parte. Inelul depășește calapodul în față, în trei sferturi și din spate. Sub bor, la ceafă, ies șapte bucle castanii (`50312d`) din părul rigului. Ochii, pleoapele, gura, barba și pana de pe +X rămân libere.
- **Gestul de meserie, `camasa.glb` (torso).** Pe vestă, pe partea −X, atârnă un șnur de socotit cu cinci covrigei uscați: trei deasupra unui nod de in („de dat”) și doi dedesubt („de luat”). Ecoul vine din coloanele lui Gavril, scrise „cu cifre rotunde, ca niște covrigi”, și din datoriile în covrigi de care vorbește Sânziana. Covrigii din mâini și cele patru cusături canonice de pe +X rămân ale rigului.
- **Semnul mic.** Cămașa de fiecare zi e încheiată până sus. Sub barbă sunt patru bumbi de os cu bride de in. Gulerul drept urcă pe laturi și pe spate, cu doi bumbi sub falcă. Pe muchia lui trece o cusătură în zigzag verde-cenușie, din același fir ca șnurul și ca firul lui Gavril (`5b7272`, lângă `46585a` și `4d5c5c` la el). Pe spatele vestei, deasupra brâului, pe partea +X, e un petic de lână mai închisă. E prins cu împunsături de in și are în colț o cruce verde-cenușie, ca margine de uzură. N-am folosit croi de brutar, halat de vopsitor sau năframă albastră.
- **Contrast cu Sima negustorul.** Acela are borul dublat, favoriți cărunți și năframa albastră la vestă. Sima din Tărâm are un inel peste calapod, bucle închise la ceafă, guler încheiat și șnur de socotit. Fețele, statura și culorile rigului nu au fost schimbate.

## Întâlnire

Titlul din portret devine „Covrigul strâmb legat de pălărie”. După alegerea 0 („Rupe covrigul cu ochii închiși”), Sima leagă jumătatea fără sare lângă covrigul strâmb. Nu mută niciun covrigel pe șnur, fiindcă „socoteala poate să aștepte”. După alegerea 1 („Așază covrigul întreg între voi”), lasă covrigul pe scândura tarabei. Degetul îi ajunge la șnur și apoi îi dă drumul, ca răspuns la „o să văd dacă mă mai mănâncă degetele să adun”. Observațiile apar după răspuns și după ecoul lui Gavril, dacă acesta există. Numele, replicile rostite, indiciile răspunsurilor, vocile, cele două ecouri ale lui Gavril și cheia `personal_encounters.sima` cu valorile 0/1 rămân canonice. Vârsta nu e fixată și nu adaug una.

## Izvoare și limite

- Cămașa încheiată și gulerul drept sunt analogii constructive. [ASTRA, cămașa bărbătească 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F) e o piesă de la sfârșitul secolului XIX. [Dragnea, AMET 2013, pp. 66–72](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66) susține prudența față de un singur croi regional pentru 1650–1700. Șnurul, covrigul legat, șirul de covrigei și peticul sunt alegeri artistice deduse din textul jocului, nu reconstituiri. Încrederea e mare pentru text, rol și traseu, scăzută pentru portul exact.
- **Proveniență.** Toată geometria e generată de [modele.py](modele.py) (Blender 4.5, bpy), cu materiale proprii și culori luate din rigul lui Sima și din rima cu Gavril. [rigla.gd](rigla.gd) exportă actorul canonic în spațiul articulațiilor numai pentru așezarea prin raze. Nimic din rigla nu intră în GLB. N-am folosit scanări, imagini, fonturi sau modele străine.

## Stare și dovezi (Godot 4.5.1, copie privată, XDG izolat)

**Stare: predat, gata de integrare.** Pachetul are 3,6 MiB. Exportul din `modele.py` se reproduce identic: SHA-256 `f9463d7b…` pentru `palarie.glb` și `c91b3996…` pentru `camasa.glb`.

- `cast_house.py routes sima` dă `beyond` și `folk`. Pachetul folosește numai `beyond`. `cast_house.py check sima` validează 2 modele și 1 identitate. A fost generat `preview.png`.
- `montaj.png` arată canonicul față de montat în studio neutru: față, ¾ pe ambele părți, profil și spate. Mai sunt primplanul capului și silueta monocromă, unde inelul de pe calapod și buclele de la ceafă se citesc fără culoare.
- [proba_joc.gd](proba_joc.gd) are 0 erori headless în copia asamblată `build-sima`, fără mostre. Verifică următoarele:
  - titlul nou și rândul canonic;
  - separarea de `sima_negustor`;
  - catalogul de voci, inclusiv cele două ecouri;
  - lipsa lui Sima și a ofertei fără `glass.gavril`;
  - prezența la taraba cu pere după `glass.gavril`, cu straturile montate numai pe el;
  - rigul `beyond/Sima`, covrigii din mână, clipitul, privirea și gura;
  - straturile care urmează capul rotit și torsul;
  - oferta prin proximitate;
  - Esc fără scriere;
  - salvarea veche și cea invalidă;
  - alegerea 0 prin tastă și alegerea 1 prin buton, fiecare fără ecou și cu ambele ecouri ale lui Gavril;
  - observația după ecou;
  - persistența, răspunsul unic și răspunsul lui Gavril neatins.

  Pe copia de control cu registrul gol, proba pică, cum era de așteptat. Capturile sunt randate cu Mesa llvmpipe, fiindcă lacătul GPU era ocupat: explorare, ofertă, alegere 0, alegere 1.
- Teste trecute în `build-sima`: `portraits_test` (71 de întâlniri, 0 eșecuri), `campaign_test`, `bells_test`, Beyond `test_motion`, `story_test` și `memory_test` (2907 verificări). `voice_test` are 5 eșecuri (Mihai, Petru tăietorul). Beyond `test_people` are 46 de eșecuri din 62757 de verificări. Ambele sunt identice linie cu linie pe copia de control `build-baza`, cu registrul gol, deci nu vin de la Sima.
- Rămân neverificate: audiția manuală, intersecțiile exhaustive în toate animațiile și posturile, randarea Forward+ și exportul Web. Comparația alăturată cu Sima negustorul s-a făcut din surse și randări separate, nu într-o fișă comună.

Reproducere, din copia asamblată: `godot --headless --path godot --script res://tests/sima_rigla.gd -- RIGLA`, apoi `python modele.py -- RIGLA [ținta]` cu Python bpy. Copiază `proba_studio.gd` și `proba_joc.gd` în `godot/tests/`. Rulează `proba_studio.gd -- imagine.png [1=aproape] [1=siluetă]`, apoi `proba_joc.gd [-- DOSAR_CAPTURI]`.
