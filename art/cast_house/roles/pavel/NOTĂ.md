# Pavel, omul vămii

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `inainte.png`, `dupa.png`, `straja-vadului.png`, `siluete.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Pavel ține vama de la Poarta de Sus, știe frâna convoiului și are familie sub zidul Târgului. În Câmpia de Aramă apare ca martor după `copper.convoy_guard`. Cronica îl leagă de Omul cu ciocanul din convoi. Forma de luptă are propriul rig și contractul nu oferă pentru Pavel o îmbinare la acel actor. Portul de martor pornește din profilul `fort`. Atribuția de la vamă este atestată în canon, iar rangul și mijloacele gospodăriei rămân nedeterminate.

## Port și chip

- Borul ușor răsfrânt și calota ovală din pâslă adăpostesc fruntea, iar perciunii tunși, cărunți pe alocuri, urmăresc tâmpla și obrazul. Relieful discret al punții nasului se sprijină pe repere măsurate local pe capul de bază. Maturitatea este sugerată prin aceste detalii. Vârsta exactă rămâne deschisă.
- Haina de lucru are două foi petrecute în față, clini, guler jos dublat, bumbi de os cu bucle și manșeta brațului care ridică banul întărită la îndoitură. Clinii lasă faldul să se deschidă sub brâu. Postavul mediu și pâsla sunt potrivite pentru vântul umed al luncii și lucrul la vamă. Cusătura de cant îngrijită poate fi purtată și la obște. Scena nu fixează anotimpul exact al întâlnirii.
- Punga atârnă în gaica scurtă, la mâna liberă. La gură are șnur, iar întăritura deschisă la culoare urmărește partea frecată de muchia tejghelei. Brâul nou, bumbii, postavul și petecul se citesc în relief. Banul, opincile și capul cu expresii folosesc rigul jocului.

## Întâlnire

`role.json` adaugă titlul și două observații mute la întâlnirea personală `pavel`. Pavel vede că banul pe muchie poate fi înțeles drept măsură a răgazului. Culcat lângă cântar, banul îi lasă omului timp și copilului loc pe laviță. Pus în punga peticită, el eliberează tejgheaua chiar lângă cântar. Consecința se recitește după revenire pe cheia canonică, prin observația atașată alegerii memorate. Observația descrie gestul la vamă prin text. Modelul pungii rămâne decor al actorului, iar banul urmează mișcarea existentă a mâinii.

## Izvoare și libertăți

Vama de sare de la Telega documentează o instituție munteană legată de circulația mărfii. Câmpia rămâne regiunea fictivă a jocului. [Sarea, timpul și omul, catalog muzeal, p. 124](https://biblioteca-digitala.ro/reviste/carte/MJIAM/catalog-expozitie_sarea-timpul-si_omul_2006.pdf#page=124)

Studiul lui Mihai Dragnea distinge moda curții și influențele regionale din secolele XVII–XVIII. Folosesc acest contrast pentru a citi funcția prin croi, prinderi și uzură. Pălăria, lungimea hainei, osul bumbilor, poziția pungii și cusătura sunt alegeri artistice pentru acest personaj. Nu cunoaștem croiul unui vameș anume din lunca secolului al XVII-lea. Geometria și materialele sunt originale. [Anuarul Muzeului Etnografic al Transilvaniei, pp. 66–72 ale PDF-ului](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66)

## Probe

- Actorul de bază și actorul cu pachet au aceeași scară și trei unghiuri. Din stânga, frontal cu banul la brâu, trei sferturi în ridicarea mâinii, profil.
- Câmpia de Aramă, Straja vadului, după deblocarea convoiului. Actorul folosește lumina scenei. Camera de probă și orientarea actorului sunt alese pentru a vedea punga și mâna.
- Comparația în gri arată de la stânga la dreapta Radu, Mircea, Stroe, Stanca și Pavel. Profilurile de referință sunt din instantaneul atelierului. Borul, faldul hainei și punga se disting fără culoare.
- Verificările au rulat cu Blender 4.5.3 și Godot 4.5.1 în copia privată a atelierului. Proba de joc a pornit din salvarea de la Târg și a folosit intrările normale în Câmpie. A verificat absența dinaintea convoiului, montarea la apariție și după mutările scenice întâlnite, oferta de proximitate, Esc fără scriere, alegerea prin tastă și acționarea butonului, continuarea la observație, redeschiderea și reîncărcarea din salvare. Testul verifică exact textele vocii și existența canalelor de privire și clipire. Sunetul a fost oprit în test.
- `modele.py` regenerează cele trei fișiere GLB cu modulul Blender `bpy`. Fișierele GLB și manifestul sunt suficiente pentru asamblare. Vezi [rezultatele](probe.txt).
