# Fârtatul

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `portret-canon.png`, `portret-montat.png`, `atelier-montat.png`, `schimb-montat.png`, `glass-scena.png`, `beyond-scena.png`, `stejar-scena.png`, `trace-montat.png`, `preview.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Pachetul `fartatul` cuprinde două piese pe articulațiile Folk și un semn de lucru la Stejarul legământului. `role.json` le montează în Munții de Sticlă, în Tărâmul Celălalt și la urma din Codru. Aceleași piese îl însoțesc când își mută postul. Pâcla, mărturia pictată, piatra din Câmpie și foaia de pe scaun rămân cele din joc.

## Croi și chip

Fratele fabulos a ridicat digul, a bătut cuiele stăvilarului și vrea satele întregi peste iarnă. Mijloacele și rangul lui social sunt nedeterminate. Silueta de adult matur are coamă căruntă pieptănată dintr-o parte, o margine scurtată oblic sub mandibulă și un lat de dimie închis cu trei bride de corn. Latul se petrece peste portul civil existent, cu marginea întoarsă și întăritură cusută deasupra genunchiului acolo unde se apleacă la lemn. Stratul de lână face parte din haina de lucru de vreme rece, purtată și la mărturie. Brâul, mantia mobilă, opincile, insigna, uneltele, pielea și piesele de expresie rămân cele montate de joc.

Construcția hainei e o interpretare de atelier. Reperul muntenesc 1650–1700 din `history/guide.md` și fișa `history/fartatul.md` orientează pânza, colțurile întoarse și diferența dintre meșter și curte. Portretul lui Dragomir de la Băjești atestă un meșter reprezentat în pictura munteană. Broderia, tăietura și închizătoarea acestui pachet sunt ale ficțiunii. Culegerea lui Tudor Pamfile e un reper târziu pentru perechea cosmogonică. Vârsta aparentă, croiul și cârligul cu fir de in sunt alegeri artistice. [Consiliul Județean Argeș, Băjești](https://www.cjarges.ro/en/curtea-lui-mares-bajescu-cu-biserica-adormirea-maicii-domnului) · [BCU, Tudor Pamfile, 1913](https://restitutio.bcub.ro/items/povestea-lumii-de-demult)

## Pragul și schimbul

La stejar, greutatea atârnă de un cui înfipt în jugul unei probe de dulgherie. Pe talpă stă un cui drept. Standul este un obiect inventat pentru urma deja oferită la `forest ≥ 7`. În cele două întrupări, firul existent atârnă din mâna Fârtatului și arată gestul care a lăsat urma.

Textul pornește din întâlnirea personală `atelier/portraits/valley.gd`, cu același Fârtatul, aceeași teamă pentru lemnul care se strânge și aceleași două alegeri. Observația mută de după răspuns arată ce poate face următorul om la schimb. Două crestături îi dau distanța pe care o poate măsura singur. O singură crestătură îl îndrumă direct la capătul slăbit. Niciuna nu adaugă un eveniment de quest. Alegerea se ține în `personal_encounters.fartatul` și observația reapare când este reluată întâlnirea.

Sursele canonice sunt `regions/copper/story/scenes.gd` pentru dig, `regions/glass/story/canon.gd` și `regions/glass/people/profiles.gd` pentru mărturie și pâclă, `regions/beyond/story/canon.gd` și `regions/beyond/people/profiles.gd` pentru stăvilar, strajă și sculptura regională. `atelier/portraits/encounters.gd` stabilește condiția urmei și cheia comună.

## Probe

| Fișier | Cadru |
| --- | --- |
| `portret-canon.png`, `portret-montat.png` | Aceeași lumină de atelier și aceleași unghiuri. Munți în stânga, Tărâm din profil în centru, Nefârtatul în dreapta ca reper. |
| `atelier-montat.png`, `schimb-montat.png` | Corp întreg, în repaus și la ridicarea firului. Același ordin al actorilor. |
| `glass-scena.png`, `beyond-scena.png` | Lumina celor două decoruri, la Piatra celor doi cu `glass.brothers=0` și la Scaunul de stejar cu `glass.brothers=1`. Cadre de probă din decor, în gestul de lucru. |
| `stejar-scena.png`, `trace-montat.png` | Urma fără actor în Codru, la `forest=7`, și obiectul văzut de aproape în atelier. |
| `preview.png` | Controlul de import al pieselor GLB separate, cu Godot 4.5.1. |

`model.py` reproduce geometria GLB cu Blender Python 4.5.3. Verificarea de joc a folosit Godot 4.5.1 și o copie privată a instantaneului, cu un catalog care conținea numai acest pachet. `verificare.gd` se copiază la rădăcina acelei copii pentru rularea `godot --headless --path <copie> --script res://verificare.gd`. Proba a verificat pragul urmei, ambele alegeri cu Enter pentru continuare, salvarea veche și răspunsul invalid, revenirea cu Esc, reîncărcarea, recunoașterea aceleiași alegeri la ambii actori, încadrarea, clipitul, privirea, priza și tălpile. Prima alegere a pornit de la tastă, a doua prin semnalul butonului. Probele `portraits_test` (71 întâlniri), `forest_test`, `oath_test` și `test_motion` au trecut.

Banca capturată are zero clipuri pentru cele trei perechi canonice ale întâlnirii personale, deși perechile sunt încă în exportul de text. Proba confirmă subtitrările și observațiile. Redarea vocală a celor trei replici rămâne neacoperită. Revizia artistică a folosit cadre de lucru și portrete fixe. Probele nu acoperă întreaga campanie de la început la sfârșit.

Suita generală `regions/beyond/people/tests/test_people.gd` a dat 46 de eșecuri atât cu pachetul, cât și cu registrul gol. În ambele cazuri, `ShotFixture` extinde `RefCounted`, iar camera de dialog încearcă `get_tree()` pe acea instanță. Proba de rol a verificat cadrajul și revenirea cu Esc pe nodul real al Văii, în ambele regiuni.
