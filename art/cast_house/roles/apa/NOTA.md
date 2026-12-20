# Glasul Apei Umbrelor

Cheie `apa`. La `q ≥ 16`, `trace.ground` apare la ancora `ford` odată cu întâlnirea personală. Canonul îi dă glas și stăpânire asupra vadului. Vârsta, rangul omenesc, averea și meseria rămân nedeterminate.

Am așezat piatra albă lângă șirul lespezilor de trecere. Creasta joasă, lată și tocită se citește în siluetă, iar o ciupitură rupe muchia care prinde lumina. Nuanțele pe vârfuri încălzesc piatra uscată și întunecă brâul umed. Două dâre inegale o ocolesc. Dâra frântă se vede lângă muchie, iar spațiul neted dintre ele se deschide spre mal. Piatra și dârele sunt geometrii originale, modelate în metri. Dârele sunt statice și stau deasupra luciului animat din scenă.

Baza este întâlnirea din `atelier/portraits/valley.gd` și proba de învoire din `tale.gd`. Poziția vine din `journey.gd`, montura din `atelier/portraits/encounters.gd`, iar înălțimea luciului și șirul lespezilor din `landscape.gd`. Cuarțitul este o interpretare vizuală a pietrei albe rămase uscate. Puterea apei are analogii folclorice consemnate de Tudor Pamfile în 1916. Data culegerii lasă deschise vechimea motivelor și localizarea precisă a vadului. [Tudor Pamfile, Mitologie românească I, BCU București](https://restitutio.bcub.ro/items/mitologie-romaneasca-vol-1) · [Virgil Cosma, despre capitolul „Apa”](https://biblioteca-digitala.ro/reviste/carte/iigbaritiu-cluj/COSMA_Ideea-intemeiere-cultura-populara-romaneasca_2000.pdf#page=52)

## Întâlnirea

Oamenii aruncă pietre ca să măsoare adâncimea. Glasul vrea să fie ascultat fără să i se ceară ceva. În prima ramură, atingerea păstrează reperul lângă care jucătorul poate asculta din nou. În a doua, răgazul de pe mal rămâne pentru următorul om. Cele două observații mute încheie răspunsurile existente și reapar la revenire prin alegerea salvată în `personal_encounters.apa`. Aceeași piatră rămâne montată după ambele răspunsuri.

## Probe

- Godot 4.5.1 a importat GLB-ul. `preview.png` arată modelul izolat. În `dovezi/`, cadrele de la `q = 16` arată vadul de la aceeași cameră cu urma ascunsă și apoi vizibilă, detaliul, profilul și ambele observații în interfața jocului. Randare Compatibility cu Mesa llvmpipe. Forward+ a rămas neprobat.
- `apa_test` a trecut la vad și `portraits_test` a trecut 71 de întâlniri. Proba Apa a acoperit pragul q15/q16, tastatura și clicul, Esc, ambele ramuri și reîncărcarea, mersul și vizibilitatea la montarea urmei, refuzul și învoirea de trecere.
- Banca din instantaneu conține înregistrarea probei de trecere și omite cele trei replici personale. Înregistrarea găsită a fost decodată. Aceste trei replici rămân disponibile ca subtitrări. Textele rostite și cheile audio au fost verificate față de canon.

Pentru regenerare, rulează `modeleaza.py` cu Python care are modulul `bpy`. Pentru probă, copiază `dovezi/apa_test.gd` în `tests/` doar în proiectul privat asamblat și rulează `--headless --script res://tests/apa_test.gd` cu un director XDG de date izolat.
