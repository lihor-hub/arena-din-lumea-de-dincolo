# Ilie, cizmarul

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `dialog-targ.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

## Personaj și montaj

Ilie lucrează în Târgul cu ziduri. Profilul lui pornește din `spring`, are statură de 1,71 m, postură aplecată, păr cărunt, mustață și sulă. Portul sugerează un meșteșugar matur care își întreține hainele și uneltele. Vârsta exactă, venitul, proprietatea atelierului și apartenența la o breaslă rămân nedeterminate. Sfântul eponim al bolniței și Ilie Chiorul au identități distincte. Repere canonice în `godot/regions/court/people.gd`, `godot/regions/court/people/profiles.gd` și `godot/atelier/portraits/regions.gd`.

- `palarie-si-tample.glb` montează pe `head` o pălărie de fetru cu bor răsfrânt, calotă presată și panglică prinsă în câteva puncte. Perciunii scurți continuă căruntețea de la tâmple. Șaua ușor deviată a nasului și linia frântă a borului se citesc din profil. Ochii, fruntea din jurul sprâncenelor, mustața și gura folosesc în continuare plasa și expresiile actorului.
- `sort-si-calapod.glb` montează pe `torso` reverele din postav și o foaie îngustă de piele cu tiv întors, ață ceruită și petec la locul unde se sprijină lucrul. Ansamblul este pentru o zi umedă de lucru în Târg, cu pânza și postavul vizibile la piept. Încălțămintea, mantia și sula rămân cele ale actorului. Calapodul de copil stă în bucla șorțului cât Ilie are mâna ocupată. Vârful are lemnul mai deschis și fibrele tocite. Inelul de piele și locul petecului sunt alegeri de atelier.

## Întâlnirea personală

Ilie vrea să țină minte măsura fără să-i rămână copilului gheata mică. Creta păstrează măsura de acum și îi dă un motiv să o ia iar. Șablonul lasă o urmă pe care copilul o poate pune lângă măsura următoare. `role.json` adaugă indiciul și câte o observație mută la urmarea alegerii canonice. Observația se vede și când se redeschide întâlnirea după încărcare. Calapodul montat este același obiect în ambele ramuri. Urmele specifice ramurii se citesc în observația mută.

## Repere de documentare

- Fișa din atelier `history/ilie.md` și ghidul distribuției folosesc mărturii despre meșteșugari din secolul al XVII-lea pentru contextul de rang și lucru. Forma exactă a șorțului cizmarului din Târg este o interpretare pentru joc.
- Cămașa bărbătească ASTRA 232 P are foi drepte, clini și broaște sub brațe. Este un reper târziu pentru montajul pânzei și unde poate sta o margine întoarsă. [Fișa INP și ASTRA](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)
- Calapoadele din colecția Vasa oferă o analogie europeană din prima parte a secolului al XVII-lea pentru un volum de lemn pe care se formează și se repară încălțămintea. Lemnul de păr, dimensiunea pentru copil și toceala de la vârf sunt specificații artistice. [Muzeul Vasa, „Shoe lasts”](https://www.vasamuseet.se/en/explore/collections/find-in-focus/shoe-lasts)

`modele.py` regenerează ambele fișiere cu Blender 4.5 și folosește doar geometrie și materiale originale. Toate piesele sunt locale la articulațiile din manifest.

## Probe

- Montaj comparativ · actorul `court/Ilie, cizmarul`, rig Folk `spring`, lumină neutră. Rândul de sus arată actorul canonic. Rândul de jos arată montajul nou în portret, profil, costum și gestul de lucru cu sula ridicată.
- Captură din Târg · camera jocului, stația `court.ilie` din `court/market`, după alegerea cretei. Capturile sunt din Godot 4.5.1, Compatibility.
- `cast_house.py check ilie` a validat ambele GLB-uri. În copia privată cu pachetul montat prin registrul normal, Ilie a fost accesibil din stația canonică. Proba de joc a trecut intrarea cu tastatura și cu clic, Esc fără scriere, cele două replici și observații, salvarea veche și redeschiderea fiecărui rezultat din salvare. Numele, cheile, misiunile și câmpurile deciziilor au coincis. La 120 Hz, pe actorul montat, s-au activat clipitul, privirea și gestul cu sula. S-au verificat priza, reperele tălpilor și nuanța plasei canonice de față.
- `portraits_test.gd` a raportat 71 de întâlniri și zero eșecuri. Cele trei replici personale canonice ale lui Ilie apar în exportul de text pentru voce, dar cheile lor lipsesc din banca audio disponibilă în instantaneu. Proba de dialog a folosit subtitrările.
- Testul regional `people/test_people.gd` a raportat 30 de eșecuri și cu pachetul, și cu registrul gol. Printre ele apar verificarea varietății actorilor și apelul `get_tree()` pe un substitut de test `RefCounted`. Testul exhaustiv regional `story_test.gd` a ajuns la limita rulării de 60 s înainte de a raporta un rezultat.
