# Iovan, turnătorul Clopotului Morții

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `dovezi/targ-joc.jpg`, `dovezi/targ-portret.jpg`, `dovezi/targ-alegere-0.jpg`, `dovezi/targ-slove-alegere-1.jpg`, `dovezi/taram-joc.jpg`, `dovezi/taram-portret.jpg`, `dovezi/lupta-joc.jpg`, `dovezi/lupta-aproape.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Stare: predat, verificat în copie privată.** Pachetul `iovan` acoperă toate cele trei ipostaze ale identității: străjerul fără chip din clopotnița Târgului (`court`), Straja clopotului din lupta „bell” (`court_bout`) și meșterul cu capul descoperit de la piatra turnătorului din Tărâm (`beyond`). Iovan nu are urmă (`trace`): în toate ipostazele e om, nu obiect lăsat în urmă. Numele, replicile, vocile, alegerile, cheia `personal_encounters.iovan`, vârsta nedeclarată și ramurile rămân canonice. Surse în joc: `atelier/portraits/regions.gd` (`iovan`), `regions/court/people.gd` (`court.bell_guardian`), `regions/court/people/{profiles,actor}.gd`, `regions/court/encounters/{bout,stage}.gd` (`bell`), `regions/beyond/people.gd` și `regions/beyond/people/{profiles,actor}.gd`.

## Siluetă, gest și semn

Semnul comun e **manșeta de piele cu semiluna arsă**, pe încheietura fără unealtă (`elbow_l`, indicele 0). Aceeași manșetă e croită separat pe brațul fiecărui rig: `manseta.glb` în Târg, `manseta-taram.glb` în Tărâm și `manseta-lupta.glb` pe brățara Fighter-ului. Răbojul, limba de clopot și sabia își păstrează priza.

- **Târg, cu mască.** Masca canonică și chipul ascuns rămân neatinse. `gluga.glb` e o glugă de dimie peste mască, cu deschizătura tivită și cusătura de la spate. Poala ei coboară peste gât. `guler.glb` e un guler-pelerină peste haină și mantie, cu cep de corn și un petec de piele unde roade funia. `umar.glb`, montat pe ambele brațe, acoperă capul umărului fără să taie gestul. Silueta e glugă și umeri grei, deci străjer la clopot. Nu are rang de strajă.
- **Luptă.** `coif.glb` adaugă buza turnată a coifului-clopot, cu brâu și semilună. Dedesubt, o glugă de dimie urmează masca și lasă fața liberă spre +X. `umeri.glb` e funia clopotului în bandulieră, de pe umăr până la colacul de la șold, cu mâner de lemn. Volumul de lovire și animația sunt neschimbate.
- **Tărâm, cu capul descoperit.** Chipul canonic, mustața și arsura din sprânceană rămân vizibile. `legatoare.glb` e o fâșie de cânepă care ține părul la vatră, înnodată la ceafă și pârlită la tâmpla cu arsura, cu fire de păr încrețite. `sort.glb` e un șorț de piele groasă peste cel de pânză, cu baiere, pârlituri, stropi de bronz și un petec în semilună peste o gaură arsă. Contrastul cu Toma vine din legătoare, șorțul scurt de piele și limba de clopot, față de barbă, șorțul lung și ciocan. Contrastul cu Lazăr și cu Paznicul din cioburi vine din munca la vatră, față de post și urmă.

## Povestea

Titlul devine „Semiluna arsă pe manșeta de piele”. După alegerea 0, Iovan își arată încheietura cu semiluna deasupra degetului mare, unde mâna apucă mânerul. După alegerea 1, își oprește mâna liberă la o palmă de lucru, cât ar aștepta semnul ucenicului. Textele numesc „mâna liberă”, nu partea, pentru că indicele 0 al rigului Folk este fizic mâna dreaptă. Observațiile se potrivesc și în Târg, și în Tărâm, unde același vorbitor oferă întâlnirea.

## Proveniență și izvoare

Toată geometria e originală și generată de `modele.py` (Blender 4.5.3, determinist). Riglele de montaj sunt corpurile canonice exportate de `rigla.gd` în spațiul fiecărei articulații, plus `art/atelier/heads/watch.glb`. Riglele servesc doar la proiecție și nu intră în GLB-uri. Reperele sunt documentare, după fișa `history/iovan.md`: izvoarele vizuale ale atelierelor din Revista muzeelor și monumentelor 9–10/1979 (p. 112) și cămașa ASTRA 232 P pentru logica pânzei dese. Gluga, gulerul, legătoarea, șorțul și manșeta sunt alegeri artistice de atelier, cu încredere istorică scăzută pentru ansamblul exact. Nu s-a folosit material scanat, împrumutat sau nelicențiat.

## Probe (Godot 4.5.1, date XDG private)

- `check iovan`: 10 modele, 1 identitate. `preview --software`: `preview.png`.
- `proba.gd` a rulat în build-ul asamblat, cu 0 erori, și cu banca vocală curentă (3/3 replici încărcate). A probat clopotnița pe toate stările `court.belfry`: Iovan apare înainte de luptă (-1) și după slove (1), lipsește la 0 și 2. Au mai trecut montajul pe articulații în gest, masca păstrată, H deschide portretul, Esc nu scrie, alegerea prin tastă și prin clic, observația încape și alegerea se scrie o dată. Alegerea revine din JSON, fără efecte asupra pricinilor. În Tărâm au trecut chipul, Blink, Gaze, Jaw și priza limbii. În lupta „bell”, volumul de lovire e identic cu și fără straturi, viața e 138, iar ceilalți străjeri rămân curați.
- Au trecut și `cast_house_test` (cu mostrele), `portraits_test` (71 de întâlniri), testele `court/encounters` `test_bout` și `test_campaign`, `beyond/people/test_motion` și `voice_test` (0 eșecuri).
- Două teste pică la fel pe baza fără pachete. `beyond/people/test_people` are aceleași 46 de eșecuri, cu `ShotFixture.get_tree`. `duel_test` pică la verificarea U pentru arc.
- Imaginile sunt în `dovezi/`: comparația neutră față, trei sferturi și profil (înainte și după, plus Toma și Lazăr), Târgul în joc, portretul, alegerea 0, ramura după slove, Tărâmul, portretul din Tărâm, lupta și detaliul ei.

## Limite

Contactul a fost văzut în pozele de repaus, de vorbire și de duel din studio. Nu s-a făcut o verificare exhaustivă a intersecțiilor în toate animațiile. Cele mai expuse sunt căpăcelele de umăr la ridicări mari ale brațului și funia la răsuciri de luptă. Clipurile canonice de voce lipsesc din banca instantaneului (0/3), dar există în banca curentă (3/3).

## Reproducere

```sh
godot --headless --path <proiect> --script res://rigla.gd -- <rigle>          # rigle din actorii canonici
python modele.py <rigle> <proiect>/art/atelier/heads/watch.glb                # reexportă GLB-urile aici
python3 tools/cast_house.py assemble build-iovan && cp proba.gd build-iovan/godot/proba_iovan.gd
godot --headless --path build-iovan/godot --script res://proba_iovan.gd [-- <cadre>]
godot --rendering-method gl_compatibility --path build-iovan/godot --script res://studio.gd -- <cadre>
```
