# Smaranda, olărița din Tărâm

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `dovezi/studio-trei-sferturi.jpg`, `dovezi/silueta-monocrom.jpg`, `preview.png`, `dovezi/studio-fata.jpg`, `dovezi/studio-profil.jpg`, `dovezi/studio-spate.jpg`, `dovezi/cap-inainte-fata.jpg`, `dovezi/cap-dupa-fata.jpg`, `dovezi/cap-dupa-trei-sferturi.jpg`, `dovezi/cap-dupa-ceafa.jpg`, `dovezi/sort-inainte.jpg`, `dovezi/sort-dupa.jpg`, `dovezi/sort-dupa-lateral.jpg`, `dovezi/sort-dupa-spate.jpg`, `dovezi/manecar-stang.jpg`, `dovezi/manecar-drept.jpg`, `dovezi/gest-strachina-0.jpg`, `dovezi/gest-strachina-1.jpg`, `dovezi/gest-strachina-2.jpg`, `dovezi/joc-roata-intrebare.jpg`, `dovezi/joc-roata-alegerea-0.jpg`, `dovezi/joc-roata-alegerea-1.jpg`, `dovezi/joc-priveghi.jpg`, `dovezi/joc-clopotnita.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Stare: predat, verificat într-o copie privată.** Pachetul `smaranda` acoperă singura ipostază a identității: actorul Folk din Tărâm (`beyond`, bază `mill`, unealtă `bowl`). Ea apare în trei locuri: la roată (`beyond.smaranda`), la priveghi lângă Costea (după roată și înainte de `beyond.vigil`) și la clopotniță (după `beyond.wall` și înainte de `beyond.death`). Smaranda e om viu, adus de clopot. Nu are urmă (`trace`) sau formă de luptă. Pachetul nu atinge următoarele elemente canonice: numele, vorbitorul, replicile, cele trei voci, indiciile alegerilor, cheia `personal_encounters.smaranda`, cei 35 de ani de la plată, condiția ca numele să-l recunoască ea însăși și ramurile `beyond.smaranda`, `beyond.vigil`, `court.bargain` și `glass.costea`. Smaranda nu are ecou de replică (`CALLBACKS`). Surse în joc: `atelier/portraits/regions.gd` (`smaranda`), `regions/beyond/{people.gd,people/profiles.gd,people/actor.gd,people/voices.gd}`, `regions/beyond/story/{canon,scenes,facts,homecoming}.gd`, `regions/court/story/{canon,scenes}.gd`.

## Siluetă, gest și semn

- **Silueta.** Pe cap poartă o bandă de cânepă legată strâns peste basma, cu nod plat la ceafă care strânge pânza lungă. Șorțul de cânepă groasă e purtat aproape de corp, până sub genunchi. Fișa cere ca șorțul să rămână aproape de corp. Banda acoperă podoaba de sărbătoare cu romburi, iar bârnețul de lână acoperă brâul cu romburi. Fișa cere să nu se presupună podoabe de soție sau de văduvă, iar o podoabă de sărbătoare la roată ar contrazice munca.
- **Gestul.** Lucrul cu lutul se vede pe mânecare. Mânecarele de cânepă stau peste mânecile Sunday, de sub cot până deasupra încheieturii. Sus sunt suflecate într-un sul legat cu sfoară, iar jos sunt strânse pe un șnur. Lutul ud și cel uscat se adună spre încheietură, mai mult pe dreapta. Pe poală sunt stropi și scurgeri de la roată, iar pe coapsa dreaptă sunt patru dâre de degete șterse, cu încă trei pe stânga. Mâinile, priza strachinei, ochii, pleoapele, gura și tălpile rămân libere.
- **Semnul.** Pielița de netezit, o fâșie de piele udă, e petrecută peste bârneț în dreapta. E unealta cu care s-ar fi netezit și cealaltă jumătate a toartei. Pe stânga atârnă o coastă de lemn de olar, legată cu sfoară.
- **Contrast.** Safta are sita, făina și baveta. Anica are aluatul și ștergarul. Smaranda are lutul, pielița și coasta, iar banda de cap și mânecarele îi schimbă silueta. Lângă Floarea și Veta din același sat, Smaranda e singura cu mâneci acoperite și bandă de lucru (studio, siluetă monocromă). Părul închis rămâne cel din profil, fără fire cărunte adăugate. Vârsta nu e precizată de canon.

| Fișier | Articulație | Conținut |
| --- | --- | --- |
| `basma.glb` | `head` | bandă cu muchii întoarse, nod la ceafă, două capete scurte, lut șters la tâmpla dreaptă, două șuvițe la tâmpla stângă |
| `sort.glb` | `hips` | șorț cu tiv dublu ud, bârneț cu nod și capete la spate, stropi, scurgeri și dâre de degete, pielița, coasta pe sfoară |
| `manecar_stang.glb` | `elbow_l` (0) | mânecar, sul suflecat, sfoară cu nod spre exterior, șnur la încheietură, puțin lut |
| `manecar_drept.glb` | `elbow_r` (1) | la fel, cu mai mult lut (mâna care lucrează) |

## Povestea (`story`)

- Titlul devine „Pielița udă cu care n-a netezit toarta”. Leagă semnul modelat de toarta din replică și nu îi conferă numele prin portret.
- Alegerea 0 („Întoarce vasul cu urma la vedere”): „Olărița își șterge palmele de șorț până nu mai rămâne lut pe ele. Nu mai trece cu degetul peste toartă; urma mică rămâne cum a lăsat-o.”
- Alegerea 1 („Fă-i loc lângă un vas nou”): „Olărița rupe în două pielița de netezit de la brâu. O bucată o ține în palmă, pe cealaltă o lasă udă pe marginea șorțului, pentru cine vine.”

Observațiile spun „Olărița”, nu „Smaranda”. Ele nu pomenesc roata, priveghiul sau Costea, ca să rămână adevărate în toate cele trei locuri. Nu afirmă că strachina canonică ar avea toartă. Titlul are 38 de caractere, iar observațiile 135 și 140, pe un singur rând NFC.

## Proveniență și izvoare

- **Geometria.** Este originală și generată determinist de [modele.py](modele.py), cu Blender 4.5 (`$CAST_BPY_PYTHON`) și `Random` cu sămânță fixă. Riglele de montaj sunt plasele actorului canonic exportate de [rigla.gd](rigla.gd) în spațiul fiecărei articulații. Servesc doar la eșantionare și nu intră în GLB-uri. Culorile din vârfuri sunt amestecate liniar și scrise în sRGB.
- **Reperele.** Sunt documentare, după `history/smaranda.md` și `history/guide.md`: izvoarele de atelier din RMM 9–10/1979 (Băjești 1669, Făgăraș 1643, Agnita 1653) pentru diferențierea prin muncă, ia T123 din Vâlcea pentru pânză și margini și gospodăria Fundu Moldovei pentru distincția dintre lucru și sărbătoare. Mânecarul, banda, pielița și coasta sunt alegeri de atelier.
- **Încrederea.** E ridicată pentru text și traseu și scăzută pentru portul exact la 1650–1700. Nu s-a folosit material scanat, împrumutat sau nelicențiat și nu s-a inclus nicio imagine de patrimoniu.

## Probe (Godot 4.5.1, date XDG private, `.scratch-smaranda/ws`)

- `routes smaranda`: `beyond` și `folk`. `check smaranda`: 4 modele, 1 identitate, 45 119 triunghiuri în Blender. `preview --software`: `preview.png`. Pachetul are sub 3 MiB.
- [proba.gd](proba.gd) a trecut cu 0 erori în `build-smaranda` (producție), în `build-mostre` (cu mostre) și, cu capturi, în Compatibility. A verificat:
  - salvarea veche fără portrete și reîncărcarea ei;
  - straturile numai pe cap, șold și coate, cu strachina în priza canonică și fără straturi pe Costea;
  - canalele Blink, Gaze, LookUp, Brow și Jaw, plus transmiterea privirii și a clipitului;
  - titlul nou cu replicile și opțiunile intacte, cele trei perechi vorbitor–replică și absența ecoului;
  - H, Esc fără scriere, alegerea 0 cu clicul și alegerea 1 cu tasta 2, peste date vechi invalide;
  - observația mută, salvarea, scrierea unică, revederea după încărcare, questurile și aurul neschimbate;
  - același port la priveghi (după `resolve_bell("beyond.smaranda")`) și la clopotniță.
- Au trecut și `cast_house_test` (0 erori), `portraits_test` (71 de întâlniri, 0 eșecuri), `test_motion`, `story_test`, `walk_test` (652 de verificări, 0 eșecuri) și `test_campaign` (56).
- Două teste pică identic și pe baza fără pachete (`build-baza`, aceleași mesaje):
  - `beyond/people/test_people` are 46 de eșecuri, între care camera de conversație la roată și la priveghi;
  - `voice_test` are 5 eșecuri cu banca instantaneului.
- Cu băncile curente ale jocului, copiate doar în copia privată și apoi restaurate, `voice_test` are 0 eșecuri, iar proba găsește 3/3 replici ale Smarandei. Instantaneul are 0/3.
- Imaginile sunt în `dovezi/`:
  - studio neutru, cu Smaranda înainte și după, apoi Floarea, Veta și Costea: față, trei sferturi, profil, spate;
  - capul înainte, după, din trei sferturi și dinspre ceafă;
  - șorțul înainte, după, din lateral și din spate;
  - mânecarele stâng și drept, apoi gestul cu strachina în trei faze ale ciclului;
  - în joc: roata, alegerea 0, alegerea 1, priveghiul și clopotnița.

## Limite

- Fișa sugerează că la priveghi șorțul poate fi lăsat deoparte. Formatul `role.json` nu are straturi pe stare, așa că șorțul și mânecarele rămân și acolo.
- În faza de lucru, strachina coboară la brâu și atinge bârnețul, la fel cum atingea brâul canonic. Sub mânecar se vede manșeta brodată a cămășii. Privită de foarte sus și de aproape, muchia benzii poate lăsa să se vadă o fâșie din podoaba canonică.
- Contactul a fost văzut în repaus, în vorbire și în ciclul strachinei, nu exhaustiv în toate animațiile. Audiția a rămas neverificată, pentru că probele au rulat fără sunet.

## Reproducere

```sh
godot --headless --path <proiect> --script res://rigla_smaranda.gd -- <rigle>   # rigle din actorul canonic
python modele.py <rigle> [țintă]                                                # reexportă cele patru GLB-uri
python3 tools/cast_house.py check smaranda && python3 tools/cast_house.py assemble build-smaranda
cp proba.gd build-smaranda/godot/tests/smaranda_test.gd
godot --headless --path build-smaranda/godot --script res://tests/smaranda_test.gd [-- <cadre>]
godot --rendering-method gl_compatibility --path build-smaranda/godot --script res://studio_smaranda.gd -- <cadre>
```
