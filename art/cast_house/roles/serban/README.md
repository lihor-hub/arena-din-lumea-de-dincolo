# Șerban, turnătorul — `serban`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `scufie.glb`, `manecar.glb`, `carpa.glb`, `preview.png`, `imagini/inainte-dupa.jpg`, `imagini/chip-inainte-dupa.jpg`, `imagini/manecar-si-carpa.jpg`, `imagini/silueta-monocroma.jpg`, `imagini/la-vatra.jpg`, `imagini/portret.jpg`, `imagini/urmare-1.jpg`, `imagini/urmare-2.jpg`. GLB-urile livrate se identifică prin `formă/soclu` din [`role.json`](role.json); numele din `godot/atelier/cast_house/generated/` se schimbă la regenerare. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Stare: **predat, verificat în copie privată**. Formă unică `copper` (Șerban apare numai la vatra din Câmpie, `copper.forge`, pe planul `foundry`). Om viu, actor `forge` cu cleștele canonic în mâna dreaptă. Nu are urmă și nici formă de luptă.

## Siluetă, gest, semn

- **Silueta: scufia de pâslă** (`scufie.glb`, `head`). E o căciulă moale, trasă jos pe ceafă, cu marginea răsucită și creștetul lăsat pe spate. Dedesubt are o apărătoare de piele pentru ceafă, tăiată în două limbi și cusută cu ață cerată. Pe partea dinspre vatră, marginea are trei pete pârlite. La tâmple, părul scurt al rigului are câteva fire cărunte. Ochii, pleoapele, sprâncenele, gura și mustața rămân libere. Pe cap, piesele lui Manea sunt părul și barba, iar Luca are pălăria. Șerban este singurul dintre cei trei cu capul acoperit și ceafa apărată.
- **Gestul: mânecarul** (`manecar.glb`, `elbow_r`). E o manșetă de piele pe antebrațul cleștelui, deschisă pe interior și legată cu curea în zigzag. Se oprește deasupra încheieturii, ca priza să rămână liberă. **Dunga arsă** pieziș marchează locul în care a sărit falca strânsă prea tare. Mai jos se văd trei găuri de stropi, iar pe exterior un petec cusut peste o arsură veche. Pielea e o alegere artistică pentru meserie, nu o protecție atestată (vezi `history/serban.md`).
- **Semnul mic: cârpa udă** (`carpa.glb`, `torso`). E o cârpă de cânepă vârâtă sub brâu în stânga, cu faldul uscat peste brâu și ciucuri scămoșați. Cu ea apucă mânerele fierbinți. Baveta, bretelele și niturile actorului rămân neatinse. Uzura lor diferă deja de baveta lungă a lui Manea.

Am urmat `history/serban.md`: șorțul și cleștele îndoit rămân, tivurile decorative nu sunt îngroșate, iar Șerban nu primește semne de breaslă de fierari. Croiul exact pentru 1650–1700 are încredere istorică scăzută. Scufia, mânecarul și cârpa sunt decizii de atelier pentru lucrul la foc. Nu provin din vreo piesă de muzeu.

## Poveste (`story`)

- Titlu: „Falca îndoită și dunga arsă de pe mânecar”. Leagă indiciul canonic de semnul vizibil pe braț.
- Alegerea 0 („Așază cleștele cu falca în sus”): cleștele stă în fața celui bun, iar Șerban își așază antebrațul lângă el. Dunga arsă cade în dreptul fălcii.
- Alegerea 1 („Lasă-l la locul pentru unelte de probă”): cleștele atârnă în cuiul de probă, iar Șerban udă cârpa de la brâu și o lasă pe mânere.

Numele, replicile rostite, vocile, opțiunile, ID-urile, cheia de salvare `personal_encounters.serban` și scenele `copper.*` rămân canonice. Observațiile nu intră în lista de voce.

## Probe (Godot 4.5.1, copie privată, XDG izolat)

- `tools/cast_house.py check serban`: 3 modele validate. `preview.png` a fost randat pe Mesa software.
- [probe/serban_test.gd](probe/serban_test.gd) a trecut **119 verificări, 0 eșecuri**. Testul a acoperit cinci stări de quest: fără eveniment, după `copper.serban`, `copper.forge` 0 și 1, apoi obștea. A verificat trei piese pe actor și lipsa straturilor pe Rada, Lina și Oana sau pe mâna stângă. Piesele urmează articulația în trei gesturi, cu mânecarul deasupra încheieturii și cleștele în priză. Au mai trecut clipitul, Gaze și Round, H, clicul, tastele 1 și 2, Esc fără scriere, salvarea veche și cea stricată, reîncărcarea și o singură scriere a alegerii.
- Au trecut `portraits_test` (71 de întâlniri, 0 eșecuri), `regions/copper/people/test_people.gd` (61.731 de verificări, 0 eșecuri) și `walk_test` cu rutele 0 și 1 (37 și 38 de evenimente, 0 eșecuri).
- Imaginile sunt înainte și după, chipul, mânecarul și cârpa, silueta monocromă, la vatră, la distanță de joc, portretul, urmarea 0 și urmarea 1.

Pentru refacere, rulează `python modele.py` cu bpy din Blender 4.5. Apoi pune `probe/*.gd` într-o copie asamblată: `serban_test.gd` în `tests/`, iar `studio.gd` și `detaliu.gd` în `tests/serban/`. Rulează testul headless sau cu randare, cu un dosar existent după `--` și opțional yaw-ul camerei.

## Limite

- „La obște înlătură șorțul” nu se poate face printr-un strat, fiindcă șorțul aparține rigului. Ar cere o integrare regizorală separată.
- Nu am făcut o comparație montată cu Manea și Luca în același cadru. Contrastul de siluetă e argumentat din dosarele lor și din randarea monocromă proprie.
- Contactul a fost verificat static, în trei gesturi. Mersul nu a fost probat, fiindcă Șerban stă la vatră. Audiția manuală nu a fost făcută.
