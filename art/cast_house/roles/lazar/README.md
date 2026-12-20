# Lazăr, paznicul stăvilarului

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `dovezi/dupa-trei-sferturi.jpg`, `preview.png`, `dovezi/inainte-fata.jpg`, `dovezi/dupa-fata.jpg`, `dovezi/dupa-spate.jpg`, `dovezi/taram-cap-fata.jpg`, `dovezi/taram-cap-ceafa.jpg`, `dovezi/taram-pelerina-spate.jpg`, `dovezi/taram-manseta-nasture.jpg`, `dovezi/lupta-fata.jpg`, `dovezi/lupta-spate.jpg`, `dovezi/lupta-manseta.jpg`, `dovezi/joc-paznic.jpg`, `dovezi/joc-paznic-portret.jpg`, `dovezi/joc-paznic-alegere-0.jpg`, `dovezi/joc-lazar-alegere-1.jpg`, `dovezi/joc-lupta.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Stare: predat, verificat în copie privată.** Pachetul `lazar` acoperă ambele ipostaze ale identității. Prima este actorul din Tărâm (`beyond`, rig Folk, bază `watch`, sculpt `toader`), care apare la stăvilar ca „Paznicul stăvilarului” înainte de deschidere și ca „Lazăr” după aceea. A doua este Paznicul din lupta „sluice” (`beyond_bout`, rolul `warden`). Lazăr nu are urmă (`trace`) și nu figurează în `TRACE`: în ambele ipostaze e om viu, la post. Nu e o urmă la ușă, cum e Paznicul din cioburi. Numele, aliasul, replicile, vocile, indiciile alegerilor, cheia `personal_encounters.lazar`, vârsta nedeclarată, cei 42 de ani de la plată și ramurile `beyond.sluice` (arms / wave / word) rămân canonice. Surse în joc: `atelier/portraits/regions.gd` (`lazar`), `regions/beyond/story/{canon,scenes}.gd`, `regions/beyond/people.gd`, `regions/beyond/people/profiles.gd` (`Lazăr`), `regions/beyond/encounters/{cases,stage,bout}.gd`.

## Siluetă, gest și semn

Silueta e pelerina scurtă de dimie peste umeri. Gestul este postul la apă: haina e de lucru, udă la tiv, fără uniformă nouă. Semnul este **un singur nasture de corn ros printre nasturii de cositor ai manșetei de strajă**. Fișa cere ca la stăvilar să păstreze o manșetă strânsă și să înlocuiască doar un nasture de strajă, cu pânză de lână purtată de umezeală și margini fără aur.

- **Tărâm (`beyond`).** `legatura.glb` este o fâșie de dimie înfășurată de două ori peste banda căciulii canonice. Acoperă dunga și insigna aurie și are nod la ceafă, cu două capete destrămate. Linia de jos e mai închisă, udată de apă. `pelerina.glb` este o pelerină scurtă, deschisă în față, cu guler răsfrânt, cep de corn și buclă de șnur, tiv îmbibat de apă și un petec mai nou pe umărul din spate. `manseta-nasture.glb` (`elbow_l`, indicele 0) este o manșetă strânsă cu clapă. Are doi nasturi de cositor tociți și, cel mai aproape de încheietură, nasturele de corn ros, plat, cu muchia mușcată și fir prin găuri. `manseta.glb` (`elbow_r`) are aceeași manșetă, cu trei nasturi de cositor. Ochii, pleoapele, gura, mâinile, șoldul și tălpile rămân libere.
- **Lupta (`beyond_bout`).** Fighter-ul canonic are capul de voinic. `caciula-lupta.glb` acoperă căciula și pana voinicului cu o căciulă înaltă de pâslă veche, al cărei vârf se lasă spre ceafă. Apărătoarea de ceafă coboară peste păr, lasă fața liberă spre +X și poartă aceeași fâșie înnodată. `pelerina-lupta.glb` e pelerina de dimie peste umerii dubletului, deasupra celor trei plăci stilizate, care rămân la vedere. `manseta-lupta.glb` (`elbow_l`, antebrațul scalat pe Y cu 0,392) repetă manșeta cu nasturele de corn. Arma, priza, eșarfa verde-albăstruie, animația și volumul de lovire sunt neschimbate.
- **Contrast.** Față de Dinu (felinar, mâner cu crestături) și Oprea, Nae și Sandu, Lazăr are pelerina udă și nasturele unic. Față de Clopotarul (Ignat) din același sat, pelerina și căciula înaltă stau față de cânepa de la prag. Față de Iovan și Toma, postul stă față de vatră și nicovală (vezi comparația).

## Povestea

Titlul devine „Un nasture de corn între nasturii de cositor”. După alegerea 0 („Ține-i locul cât numără”), paznicul merge până la capătul stâlpului și înapoi, lasă urme pe mal și își ține degetul mare pe nasturele de corn fără să-l mai frece. După alegerea 1 („Așază nasturele în locul lui”), trece nasturele ros prin butoniera manșetei, iar în crăpătura stâlpului rămâne o adâncitură rotundă. Observațiile spun „Paznicul”, nu „Lazăr”, pentru că portretul se deschide și sub alias, înainte ca jucătorul să-i afle numele. Nu pomenesc nici apa curgând, nici albia seacă, ca să rămână adevărate înainte și după deschiderea stăvilarului.

## Proveniență și izvoare

Toată geometria e originală, generată determinist de [modele.py](modele.py) (Blender 4.5, `$CAST_BPY_PYTHON`). Riglele de montaj sunt corpurile canonice exportate de [rigla.gd](rigla.gd) în spațiul fiecărei articulații, plus `art/voinic.glb`, capul Fighter-ului. Ele servesc doar la eșantionarea suprafeței și nu intră în GLB-uri. Reperele sunt documentare, după fișa `history/lazar.md` din atelier: cămașa ASTRA 232 P pentru croiul drept din pânză de casă și studiul lui M. Dragnea (AMET 2013) pentru variația portului în secolele XVII–XVIII. Pelerina, fâșia, manșeta și nasturele de corn sunt alegeri de atelier. Încrederea e ridicată pentru text și traseu, medie pentru cadrul social și scăzută pentru ansamblul exact. Nu s-a folosit material scanat, împrumutat sau nelicențiat.

## Probe (Godot 4.5.1, date XDG private, copii asamblate în `.scratch-lazar/ws`)

- `routes`: `beyond_bout`, `beyond`, `folk`. `check lazar`: 7 modele, 1 identitate. `preview --software`: `preview.png`. Pachetul are 2,4 MiB.
- [proba.gd](proba.gd) a rulat în build-ul de producție și cu mostrele, cu 0 erori. A probat:
  - titlul nou, replicile și alegerile canonice;
  - Paznicul înaintea stăvilarului (alegerea 0, tastă), Lazăr după `beyond.sluice`=0 (alegerea 1, clic) și după `beyond.sluice`=1 (alegerea 0), fără dublură de actor;
  - aliasul și numele pe aceeași cheie: o alegere făcută sub alias nu se rescrie sub nume;
  - H, Esc fără scriere, observația care încape, scrierea unică și revenirea din JSON fără efecte asupra pricinilor;
  - chipul, Jaw, Blink și Gaze, plus piesele care urmăresc articulațiile în gest;
  - în lupta „sluice”, căciula, pelerina și manșeta pe `warden`, cu volumul de lovire identic cu și fără straturi și viața 72; „pages” și „bell” rămân curate.
- Cu banca vocală curentă au ieșit 3/3 replici ale lui Lazăr și `voice_test` cu 0 eșecuri. Banca instantaneului are 0/3.
- Au trecut `cast_house_test` (cu mostrele), `portraits_test` (71 de întâlniri) și, din `beyond`, `test_bout` (143), `test_campaign` (56), `test_motion`, `story_test` și `walk_test` (652 de verificări, 0 eșecuri).
- Trei teste pică identic pe baza fără pachete (`build-gol`), deci nu vin din acest pachet. `beyond/people/test_people` are 46 de eșecuri, aceleași erori. `voice_test` cu banca instantaneului are 5 eșecuri. `duel_test` pică la „U raises the bow”.
- Imaginile sunt în `dovezi/`:
  - studio neutru înainte și după, trei sferturi și spate;
  - capul, ceafa cu nodul, pelerina și nasturele de corn;
  - lupta din față și din spate, plus manșeta;
  - în joc, Paznicul, portretul, alegerea 0, Lazăr, alegerea 1 și lupta.

## Limite

- Contactul a fost văzut în repaus, în vorbire și în garda de duel. Nu s-a verificat exhaustiv intersecția în toate animațiile. Cele mai expuse sunt pelerina la ridicări mari ale brațului, pelerina de luptă la loviturile peste umăr și eșarfa animată a Fighter-ului lângă apărătoarea de ceafă.
- Fața Fighter-ului rămâne capul canonic de voinic. Vârsta se citește doar din pâslă, apărătoare și pelerină.
- „Aceeași haină desfăcută după schimb” ar cere un strat condiționat de stare. Formatul `role.json` nu-l are, așa că pelerina e mereu deschisă în față.

## Reproducere

```sh
godot --headless --path <proiect> --script res://rigla_lazar.gd -- <rigle>              # rigle din actorii canonici
python modele.py <rigle> <proiect>/art/voinic.glb                                     # reexportă GLB-urile aici
python3 tools/cast_house.py check lazar && python3 tools/cast_house.py assemble build-lazar
cp proba.gd build-lazar/godot/proba_lazar.gd && godot --headless --path build-lazar/godot --script res://proba_lazar.gd [-- <cadre>]
godot --rendering-method gl_compatibility --path build-lazar/godot --script res://studio_lazar.gd -- <cadre>
```
