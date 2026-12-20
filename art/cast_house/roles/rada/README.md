# Rada, păstrătoarea răbojurilor

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `imagini/inainte.png`, `imagini/dupa.png`, `imagini/vama.png`, `imagini/portret.png`, `imagini/urmare-1.png`, `imagini/urmare-2.png`, `imagini/stavilar.png`, `imagini/obste.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Rada ține socoteala arămarilor la vamă, stăvilar sau obște. La obște ridică lemnul și lasă oamenii să vorbească pe rând. Pavel are banul vămii și haina lungă, Rada are răbojul pipăit cu două mâini și o vestă scurtă, strânsă la brâu. Funcția ei vine din ce știe să țină minte și din încrederea obștii. Sursele lasă averea și vârsta exactă deschise. Am citit părul cărunt și portul trupului ca semne ale maturității. Repere în joc: `regions/copper/people.gd`, `regions/copper/people/{profiles,actor}.gd` și `regions/copper/story/{canon,scenes}.gd`.

## Croi și chip

Basma de in are tiv pieziș, pensă, nod jos și câteva șuvițe cărunte scăpate la tâmple. Adaosurile discrete de sub orbite dau pomeților plane ușor inegale. Gura, nasul și arcadele rămân cele ale sculptului `steward` cu privirea, vorbirea și clipitul lui. Vesta are foi de lână, clini laterali, deschidere oblică cu bride și nasturi mici de os, un buzunar cu gură întoarsă și împunsături la locul tocit. La apă și la masa arămarilor poartă aceeași piesă îngrijită peste cămașa, brâul, șorțul și fusta actorului. Pânza din buzunar apără lemnul și îi șterge pilitura. Texturile sunt generate în Blender, iar modelele sunt grupate pe material.

Ghidul fixează o analogie muntenească de la 1650–1700. Fișa ASTRA 232 P arată foi, clini și tivuri la o cămașă din altă regiune și de la sfârșitul secolului XIX sau începutul secolului XX. Am luat principiul de construcție. Vesta femeii, plasarea buzunarului, cusătura și materiile sunt alegeri de atelier pentru lunca umedă și lucrul în umbră la vamă. Poziția Radei în obște vine din canon. [Fișa ASTRA 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)

Răbojul de lemn crestat pentru socoteli are analogii documentare în Muscel și în evidența fiscală muntenească. Lemnul despicat de Rada, slovele arse peste tăietură și legătura cu omul căutat urmează scena jocului. [Revista de istorie a Muscelului, p. 469](https://biblioteca-digitala.ro/reviste/revista-istorie-muscelului-campulung-muscel/11_revista-istorie-muscelului-campulung-muscel_2011.pdf#page=474) · [Louis Roman, p. 94](https://biblioteca-digitala.ro/reviste/Studii-si-articole-de-Istorie/059-studii-si-articole-de-istorie-LIX_1991_095.pdf#page=2)

## Întâlnirea

La același răboj, Rada are de ales cum se vede locul celui care încă n-a pus mâna pe lemn. Fie arată muchia lăsată albă, fie ține a doua jumătate la vedere pentru omul care va potrivi bucățile. Cheia `personal_encounters.rada` reține alegerea 0 sau 1. Manifestul schimbă indiciul și adaugă după replica existentă o observație mută în fiecare ramură. Cele două observații apar și la revenirea din salvare. Numele, cuvintele rostite și povestea răbojului despicat vin din joc.

## Probe

- [Fișierul de autorat](role.json) montează cele două GLB-uri numai pe forma `copper`. Previzualizare piese.
- Înainte și după în lumină neutră, cu același actor și același cadru din față, la trei sferturi în gestul de numărare și din profil la clipit. La vamă, portret, muchia albă și jumătatea pusă deoparte din jocul privat. Portretele de la stăvilar și de la obște folosesc stări de probă pentru mutarea actorului.
- Godot 4.5.1 a importat ambele piese. Proba Rada a trecut 64 de verificări headless și 75 cu randare. A verificat vama înainte și după eveniment, stăvilarul și pridvorul obștii, montarea, contactul cu răbojul, clipitul, privirea, forma gurii, tastatura și clicul, Esc, salvarea veche, datele opționale stricate, cele două alegeri și revenirea. Perechile de text pentru voce au fost verificate în export. Randarea a rulat cu sunetul oprit.
- Au trecut `portraits_test` (71 de întâlniri), `test_people` (61.731 de verificări), `test_floodplain` (458 de verificări) și rutele 0 și 1 din `walk_test` (37 și 38 de evenimente). Suita exhaustivă `story_test` s-a oprit înainte de raport.
- Pentru refacere, rulează `tools/cast_house.py check rada` și `preview rada` din atelier. Într-o copie asamblată cu Rada, pune `probe/rada_test.gd` și `probe/rada_studio.gd` în `godot/tests/`. Rulează primul script headless pentru verificări sau în fereastră cu un dosar de imagini existent după `--`. Al doilea script primește calea PNG după `--` și cuvântul `layer` pentru piesele montate. Sursa [modele.py](modele.py) lucrează în Blender 4.5 și scrie GLB-urile lângă ea.
