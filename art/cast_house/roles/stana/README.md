# Ciobănița Stana · `stana`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `probe/montaj.png`, `probe/stana.png`, `probe/portret.png`, `probe/ramura-0.png`, `probe/ramura-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Predare pentru montaj:** `vale/head` → `basma.glb`; `vale/torso` → `haina.glb`. Cheia există numai la stâna din plai (`OUTDOORS.sheep`), nu pe celelalte folosiri ale profilului Folk `sheep`. [Manifest](role.json) · [Sursă Blender/bpy](modele.py) · [Probă de joc](proba.gd).

## Alegerea de port

Stana ține turma și a învățat câinii ani la rând. Bunicul și adăpostul de vânt sunt în *Fagul despicat*; nici proprietatea asupra turmei, nici venitul sau rangul juridic nu sunt atestate. Am păstrat chipul matur de lucru, cu pomeți tari, bărbie lată și nasul ieșit în profil. Noile tâmple pieptănate, cu fire cărunte, și colțurile inegale ale basmalei îi schimbă conturul fără altă mască peste fața expresivă din joc. Spre deosebire de cununa și împletiturile Anei, Stana are părul strâns în basma și acoperiș de pânză peste ceafă. Fără vârstă numerică sau statut dedus din păr.

La lucru pe plai, în preajma Sânzienelor, o învelitoare de lână îndesată, scurtă și fără brațe, oprește vântul pe piept și lasă brațul bâtei liber. Are față petrecută, tiv gros și găitane care se prind de căluși de lemn. Poalele, mânecile și încălțările existente rămân dedesubt; ornamentul canonic de mânecă nu a fost eliminat. Pe basmaua roșie rămâne un petic oblic prins în fir deschis, lângă nod, nu o podoabă de sărbătoare. Peticul, tivurile și legăturile sunt geometrie. Costumul nu implică lipsuri: ața diferită arată întreținere, nu avere.

**Izvoare și limite.** Cod: `godot/folk.gd` (`sheep`, `kerchief`, `crook`), `godot/tailor.gd` (`_fit_torso`), `godot/valley.gd` (`_add_person`), `godot/atelier/portraits/{encounters,valley}.gd` și `godot/mountain_tale.gd`. [Fișa istorică](../../history/stana.md) și [ghidul](../../history/guide.md) oferă analogiile: [gospodăria Fundu Moldovei, Muzeul Național al Satului](https://muzeul-satului.ro/despre-noi/patrimoniul-muzeului/expozitia-permanenta-in-aer-liber/gospodaria-fundu-moldovei/) pentru deosebirea muncă–sărbătoare, [cămașa ASTRA 232 P, Fântâna-Hoghiz](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F) pentru logica foilor și îmbinărilor. Sunt mărturii etnografice târzii din alte locuri, nu un tipar de ciobăniță munteană din secolul al XVII-lea. Croiul, culorile, închiderea și peticul sunt alegeri de ficțiune, nu o reconstituire. Nicio imagine de patrimoniu în modele.

## Același pui, două feluri de a învăța

Nu apare o a doua poveste. În portretul cu puiul care nu vine la fluierat, colțul prins sub nod nu mai flutură când Stana îi dă vreme să se apropie. La strungă, alegerea **0** se vede în așteptarea lângă bâtă înainte de deschiderea trecerii, iar **1** în semnul din palmă pentru pui, separat de fluieratul câinilor mari. Sunt observații mute după replicile neschimbate; se revăd la revenirea în portret, prin alegerea păstrată sub `personal_encounters.stana`. Nu sunt animații suplimentare, scene cu câine nou sau efecte asupra turmei ori fagului.

## Probe

- `routes`, `check` și `preview` ale atelierului; Godot 4.5.1 a importat ambele GLB statice (36.336 triunghiuri în export). Exportate cu Blender 4.5.3/bpy. Piese separate.
- Montaj înainte–după: frontal, trei sferturi, profil, clipit și gest de vorbire pe rigul Folk cu croitorie, vedere întreagă și contrast cu Ana fără culoare. Ochii, gura, priza și tălpile sunt cele ale rigului canonic.
- Capturi în copia privată a jocului, după prolog: stâna, oferta la portret, urmarea 0, urmarea 1.
- `proba.gd` trecută fără erori: montaj pe Stana, oferta din proximitate, controale de expresie existente, ieșirea cu Esc fără decizie, ambele alegeri și revenirea din fișierul de salvare, fără schimbarea unui răspuns scris. `portraits_test` (71 de întâlniri) și `mountain_test` (ambele finale) fără eșecuri. Proba se copiază în `tests/` din copia asamblată și se rulează `--headless --script res://tests/proba.gd`, cu date XDG izolate.
- Nu am făcut audiție (băncile audio mari au fost omise din copia de test) sau un tur exhaustiv al tuturor posturilor și luminilor. Chipul și animația rămân ale jocului; pachetul nu include un sculpt de înlocuire. Nicio modificare în instantaneul comun.
