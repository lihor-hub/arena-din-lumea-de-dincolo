# Jupâneasa Stanca

Stanca este starostea breslelor și vorbește pentru cei doisprezece pârgari. Breasla cumpără pânza Sandei, la care a lucrat și Mărioara. Dosarul de față urmărește actorul de la `court.stanca` și mutarea lui la Banca Sfatului după `court.pen`. Titulatura și mijloacele breslelor sunt sigure în canon. Averea personală, originea, vârsta exactă și statutul juridic rămân nespecificate. Reperele de joc sunt `regions/court/story/canon.gd`, `regions/court/people.gd`, `regions/court/people/profiles.gd` și `atelier/portraits/regions.gd`.

## Croi și chip

Haina publică de postav, cu rever petrecut și șnur de talie, are greutatea potrivită unei zile umede în Târg. Poalele se deschid în clini, cu tiv întors și pas regulat de cusătură. Pânza opacă de pe cap are lizieră, îndoitură și un fald întors la ceafă. Șuvițele cărunte, pieptănate la tâmple, și volumele malare ușor inegale dau un chip matur. Pomeții noi sunt foarte locali. Mandibula, pleoapele, gura, nuanțarea rigului de bază și tăblița care se ridică la mână folosesc resursele și controalele canonice.

Broșa are corp de alamă, ac ușor îndoit și o lipitură de cositor la ureche. Nitul pilit și metalul lustruit acolo unde intră degetele arată folosirea repetată. Bumbul de sub ea duce mai departe a doua prindere din actorul canonic. În comparația de rang, marama îndoită și tăblița în ceară o disting de susținătorii puterii și de omul vămii. Materialele și geometria sunt originale. Bumbi, maramă și haina de sală sunt interpretări pentru personaj. Reperul 1650–1700, rotunjimea chipului, anotimpul umed al ținutei și detaliul lipiturii sunt alegeri de atelier.

- Relatările lui Franco Sivori și Marco Bandini, discutate de Igor Sava, oferă repere separate pentru acoperirea capului și linia hainei lungi. Sivori descrie năframe albe de bumbac în Muntenia într-o perioadă mai timpurie. Bandini descrie haina boierească din Moldova. Pentru Stanca am ales in dens, postav și o închidere modestă de alamă. [Igor Sava, p. 34](https://www.academia.edu/145266862/Femeia_rom%C3%A2n%C4%83_%C3%AEn_reprezent%C4%83rile_c%C4%83l%C4%83torilor_str%C4%83ini_din_secolele_XVI_XVIII_The_Romanian_Woman_in_the_Representations_of_Foreign_Travelers_from_the_XVI_XVIII_Centuries)
- Hurezi oferă un reper de reprezentare publică datat în proximitatea ferestrei. Rangurile ctitorilor și convenția imaginii de biserică limitează comparația. Croiul, podoabele și figura unui personaj de breaslă rămân decizii proprii. [Litua XVII, pp. 195–196](https://biblioteca-digitala.ro/reviste/Litua/17-LITUA-studii-si-cercetari-2015-XVII.pdf#page=196)

## Întâlnirea

Pânza cumpărată și pricina judecății rămân la locul lor. În întâlnirea personală, Stanca caută să audă martorul de lângă ușă înainte să plece. Alegerea 0 îi dă martorului primul cuvânt. Stanca prinde broșa la loc, păstrează prețul lemnului pe tăbliță și reia precedența la următoarea masă. Alegerea 1 folosește broșa ca obiect care dă cuvântul pe rând. La următoarea adunare ea lasă obiectul la îndemână și un pârgar îl întinde celui de lângă ușă. Observațiile se citesc în pagina canonică, inclusiv după încărcarea răspunsului `personal_encounters.stanca`. Ele sunt tăcute. Reluarea verbală folosește aceleași cuvinte și aceeași cheie.

## Fișiere

- `role.json` și cele trei GLB statice formează pachetul de asamblare `court`.
- `croi.py` regenerează piesele cu Blender Python 4.5 și `bpy`. Pentru calibrarea pomeților, citește numai capul canonic `steward.glb`, localizat relativ în atelier. Poate primi calea acestui fișier ca argument. GLB-urile rezultate au resurse încorporate.
- `proba_joc.gd` și `proba_portret.gd` sunt probe pentru un proiect privat. Se copiază în `godot/tests/`. Prima rulează fără fereastră sau primește după `--` un prefix de ieșire pentru două cadre din Târg. A doua primește după `--` un prefix de ieșire și opțional `context` pentru comparația monocromă.

## Verificare

- Godot 4.5.1 a importat toate cele trei GLB-uri. În total au 55.616 triunghiuri și 18 suprafețe de material. Probele au rulat pe o copie privată a atelierului, cu date XDG izolate.
- Proba Stanca verifică stația din Târg, mutarea la Banca Sfatului, accesul, cele două răspunsuri, Esc, deschiderea cu tastatura și clicul, trecerea la observație, integritatea progresului, un fișier fără cheie personală și reîncărcarea ambelor alegeri. Verifică și faptul că tăblița rămâne pe prinderea canonică, iar clipitul, privirea și maxilarul funcționează pe sculptura existentă.
- Banca din instantaneul atelierului este mai veche. Indexul din checkout-ul activ conține întrebarea și ambele răspunsuri. Proba cu un exemplar privat al băncii actuale a decodat cele trei fluxuri Ogg, cu sunetul oprit în joc.
- `portraits_test.gd` a trecut toate cele 71 de întâlniri. Proba narativă a Târgului a parcurs 46.656 de combinații și 18 finaluri cu zero eșecuri. `regions/court/people/test_people.gd` raportează aceleași 30 de verificări eșuate cu rolul montat și cu registrul de autorat gol. Printre ele apar verificarea varietății actorilor și apelul `get_tree()` pe `ShotFixture`.
- În `probe/`, cadrele neutre arată înainte și după, frontal, profil, trei sferturi, corp întreg și spate. Comparația monocromă folosește bazele din instantaneu, în ordinea Radu, Mircea, Stroe, Stanca, Pavel. Capturile din Târg folosesc iluminarea și personajele etapei de la Banca Sfatului. Camera probei de explorare a fost așezată la distanță de joc, iar eroul a fost ascuns pentru acel cadru. Pagina de dialog folosește camera întâlnirii.
- Pachetul rămâne în atelier pentru asamblarea regiei. Exportul final și montajul în checkout-ul activ fac parte din integrarea ulterioară.
- În proba accelerată de Târg, Mesa a raportat două texturi neeliberate la închiderea Godot. Cadrele s-au salvat și proba de joc a terminat cu zero erori de verificare. GLB-urile montate folosesc materiale încorporate fără imagini externe.
