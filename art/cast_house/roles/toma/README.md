# Toma, fierarul din Târg — Fâșia albă

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `dovezi/comparatie-neutra.jpg`, `dovezi/detalii.jpg`, `dovezi/taram-usi.jpg`, `dovezi/taram-nicovala.jpg`, `dovezi/portret.jpg`, `dovezi/urmare-0.jpg`, `dovezi/urmare-1.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Stare: predat, verificat în copie privată.** Pachetul `toma` montează trei GLB-uri originale pe actorul `forge` din Tărâm (`beyond`), singura formă cablată pentru această cheie, la ușile străjii și la nicovala lui Iovan. Toma e om viu în Tărâm. Nu are urmă (`trace`), iar lupta filelor folosește rolurile generice de strajă, deci nu primește formă de luptă. Numele, replicile, vocile, cele două alegeri, cheia `personal_encounters.toma`, vârsta nedeclarată și scena `beyond.toma` rămân canonice. Surse de joc: `atelier/portraits/regions.gd` (`toma`), `regions/beyond/people/profiles.gd` (`Toma`), `regions/beyond/story/{canon,scenes}.gd`, `regions/beyond/story.gd` (`beyond.pages`, `beyond.toma`) și `tailor.gd`.

## Siluetă, gest și semn

- **Silueta:** `scufie.glb`, o scufie de pâslă afumată, împinsă spre ceafă, cu marginea răsfrântă. Pe creștet are un petec cârpit cu cânepă, iar deasupra tâmplei, două pârlituri de scântei. Lasă libere fruntea, sprâncenele, ochii, pleoapele și gura. Barba și părul canonic se văd sub margine. Contrastul față de Iovan, care are legătoare de cânepă și capul descoperit, e o coroană rotundă, joasă.
- **Gestul de meserie:** `sort_mostenit.glb` adaugă la șorțul procedural moștenit de la tată niște baiere de piele care urcă din colțuri și ocolesc ceafa. Mai adaugă un tiv de sus răsucit și cusut și un petec cu **semnul ciocanului** ars în piele, același semn după care fila Tărâmului îi dă numele. Jos sunt arsuri mărunte. Pe șold, cârpa de cânepă afumată e vârâtă sub brâu, adică cârpa din alegerea a doua. Șorțul rămâne lung, iar al lui Iovan e scurt și dublat. Manea are baveta lui GLB, Luca are șorț de talie, iar Șerban nu e pe această scenă. Nu s-au preluat vârsta sau rangul de maestru ale lui Manea.
- **Semnul mic:** `fasie_alba.glb` e o fâșie de in alb, înfășurată de două ori deasupra încheieturii (`elbow_r`, indicele 1, mâna care ține fierul). Are nodul pe partea dinafară și două capete scurte. Ea transformă „dâra albă” din indiciu într-un lucru modelat. Se oprește înainte de încheietură, ca mâna să rămână liberă. Manșeta lui Iovan e de piele, pe celălalt braț.

## Povestea

Titlul portretului devine „Fâșie albă înnodată deasupra încheieturii”. Observațiile nu numesc locul, ca să fie adevărate și la uși, și la nicovală:

- **0, „Bate de două ori cu degetele în lemn”:** Toma bate rar, cu două degete, și ține palma pe scândură până se stinge a doua bătaie. E bătaia mică pe care o căuta.
- **1, „Așază fierul pe o cârpă”:** Toma scoate cârpa de sub brâu, lasă fierul pe ea fără zgomot și strânge nodul fâșiei albe.

Modelele statice arată starea dinaintea gestului. Urmarea apare numai în text.

## Proveniență și izvoare

Toată geometria e originală și e generată determinist de `modele.py` (Blender 4.5, `bpy`). Rularea a doua a dat aceleași sume SHA-256. Riglele de montaj sunt corpul canonic, exportat de `rigla.gd` în spațiul fiecărei articulații, plus `art/atelier/heads/forge.glb` din instantaneu. Ele servesc numai la proiecție și nu intră în GLB-uri. Reperele sunt doar textuale, după `history/toma.md`. Izvoarele vizuale ale atelierelor (Revista muzeelor și monumentelor 9–10/1979, p. 112: Băjești 1669, Făgăraș 1643, Agnita 1653) dau diferențierea prin unealtă și muncă. Cămașa ASTRA 232 P dă logica pânzei de casă pentru fâșia de in. Scufia de pâslă, baierele și cârpa sunt alegeri de atelier. Încrederea istorică pentru croiul exact la 1650–1700 e scăzută. Nu s-a folosit nicio imagine, scanare sau material nelicențiat.

## Probe (Godot 4.5.1, date XDG private, copii asamblate sub `.scratch-toma`)

- `routes toma` → `beyond`/`folk`. `check toma`: 3 modele, 1 identitate. `preview --software`: `preview.png`.
- `proba.gd`: 90 de verificări și 0 erori pe pachetul singur și pe cel cu mostre. Cu banca vocală curentă au fost 93 de verificări și 0 erori, cu 3/3 replici canonice. Proba acoperă punerea în scenă la `beyond.pages` și la `beyond.iovan` pe ramurile 0 și 1, montajul pe cap, trunchi și antebraț fără scurgeri pe vecini și chipul cu Blink, Gaze și Jaw. Mai verifică ochii liberi, încheietura liberă, piesele care rămân în loc la privire și postură, tălpile și gura. Pe partea de interfață verifică H, Esc fără scriere, alegerea prin tastă și prin clic, observația, salvarea, citirea înapoi, refuzul rescrierii și revenirea.
- Au trecut și: `cast_house_test` (cu mostre, 0 erori), `portraits_test` (71/0), `beyond/people/test_motion`, `beyond/story/walk_test -- 0` (652 de verificări, 0 eșecuri), `beyond/story/story_test`, `voice_test` (0) și `child_costume_test`.
- `beyond/people/test_people` are 46 de eșecuri, identice cu baza fără pachete (`ShotFixture.get_tree`). Randarea cu fereastră emite 3 erori `square` de la `_position_marker`, tot identice în bază. Ele vin din saltul de etaj al probei.
- Imaginile sunt randate în Compatibility pe llvmpipe, pentru că lacătul GPU a fost ocupat la fiecare încercare de 30 s. Sunt în `dovezi/`: comparația neutră, cu Toma înainte și după, Iovan canonic și Lazăr, din față, trei sferturi și profil, plus silueta. Mai sunt detaliile, ușile, nicovala, portretul, urmarea 0 și urmarea 1.

## Limite

H este oferit și la uși, înainte de file, în instantaneul `src/godot`. Predarea regiei amână oferta până după `beyond.pages`, iar observațiile se potrivesc ambelor variante. Au rămas neverificate: audiția manuală, intersecțiile în toate animațiile de mers și exportul Web. În studio, Iovan apare fără pachetul lui, pentru că build-ul conține numai pachetul `toma`.

## Reproducere

```sh
python-cu-bpy modele.py <rigle> <src/godot/art/atelier/heads/forge.glb>   # rigle: rigla.gd -- <dosar>
cp proba.gd <copie>/godot/proba_toma.gd; godot --headless --path <copie>/godot --script res://proba_toma.gd [-- <cadre>]
cp studio.gd <copie>/godot/studio_toma.gd; godot --rendering-method gl_compatibility --path <copie>/godot --script res://studio_toma.gd -- <dosar>
```
