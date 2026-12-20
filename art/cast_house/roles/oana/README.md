# Oana din stuf · `oana`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `naframa.glb`, `pieptar.glb`, `preview.png`, `dovezi/`. GLB-urile livrate se identifică prin `formă/soclu` din [`role.json`](role.json); numele din `godot/atelier/cast_house/generated/` se schimbă la regenerare. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Bătrâna din odaia de stuf primește oamenii scoși din apă și este mama lui Achim. Actorul este `copper/Oana din stuf`, cu baza `sheep`, capul sculptat `sheep` și cana în priza dreaptă (`regions/copper/people/profiles.gd#OANA`, `regions/copper/people/actor.gd`). Apare numai în Câmpia de Aramă, la `copper.shelter` sau la locul adunării (`regions/copper/people.gd:35–38`). Nu are corp în Munții de Sticlă sau în Tărâm. Starea: **predare de producție, verificată în copia privată**.

## Croi și chip

- **Silueta: năframă de pânză legată la ceafă** (`naframa.glb`, `copper/head`). Pânza nealbită acoperă creștetul, tâmplele și vălul canonic până la tiv. Pe frunte se întinde peste banda canonică cu romburi, fără să o arate. Marginea răsucită stă deasupra sprâncenelor și se subțiază spre obraji. Ochii, pleoapele, gura și fața rămân libere. Nodul din stânga și cele două cozi învelesc nodul canonic, ca să nu iasă la vedere culorile lui de sărbătoare. Fiecare coadă are capătul tocit și o dungă de ață.
- **Semnul mic:** nouă împunsături albăstrui deasupra marginii, un petic cusut pe tâmpla dreaptă și câteva fire sure scăpate la tâmple.
- **Gestul de meserie: pieptarul de cânepă spălabil** (`pieptar.glb`, `copper/torso`). Pânza se spală des pentru că Oana ține la piept oamenii uzi. Are tivul întunecat de apă și e prins în brâu. Stă pe două bretele de lână care trec printre cele trei rozete canonice, lăsate la vedere. Pe dreapta are **buzunarul cănii**, cu urma rotundă a fundului ei cusută. E cana pe care o ascunde „sub șorț”. În stânga brâului e vârât un ștergar de in pentru cei scoși din apă, cu două dungi de roibă, ciucuri de urzeală și un colț cârpit. Cana, mâna, privirea, clipitul și animația rămân cele canonice.
- Fără schimbări de statură, vârstă sau rig. Culorile de bază, fusta, catrința, cămașa și mantia sunt cele ale rigului.

## Poveste

`story.title`: „Cana și buzunarul de pe pieptar” (indiciul portretului). Observațiile mute de după răspunsul canonic sunt următoarele. La 0, Oana își șterge palma de pieptar și ține cana cu toarta spre ușă, iar buzunarul rămâne gol. La 1, scoate din buzunar o cană mai mică, o șterge cu ștergarul și o așază lângă cea veche. Numele, replica, opțiunile, vocile, callbackurile și cheia `personal_encounters.oana` rămân canonice. Nu există replici noi de voce.

## Izvoare și limite

Am pornit de la fișa istorică `history/oana.md` și de la propunerea ei: „panou textil spălabil și năframă de pânză”. Ia T123 din Vâlcea (MNȚR) și gospodăria Fundu Moldovei (Muzeul Satului) servesc doar ca analogii târzii pentru croi, prinderi și separarea portului de lucru de cel de sărbătoare. Nu certifică portul de la 1650–1700. Geometria e procedurală și originală, fără imagini, scanări sau texturi externe.

Limite: pliul de pe frunte iese cu aproximativ 2 cm, pentru că acoperă banda canonică. Sub umeri se vede puțin din poala vălului canonic. Exportul Web și audiția manuală nu au fost rulate.

## Proveniență și reproducere

- [modele.py](modele.py) generează ambele GLB-uri cu modulul Python Blender 4.5.3 și e determinist. SHA-256 parțial: `naframa 7190b9a690e4383d`, `pieptar 28039651d0f40ad8`.
- [masuri.json](masuri.json) conține măsurile rigului canonic, extrase cu [rigla.gd](rigla.gd) (Godot 4.5.1), [plic.py](plic.py) și [masura.py](masura.py), reproduse identic.
- Probe: [proba.gd](proba.gd) (copiază ca `tests/oana_test.gd`) și [scena.gd](scena.gd) (cadre de joc, Compatibility).

## Probe rulate (copie privată asamblată, XDG izolat)

- `cast_house.py routes oana` → copper, folk. `check oana` → „Validat în Godot: 2 modele, 1 identități.” `preview --software` → `preview.png`.
- `proba.gd`: **321 verificări, 1800 poziții la 120 Hz, 0 erori**, cu și fără mostre. A verificat:
  - montajul pe actorul real și cana în priză;
  - capul, trunchiul și priza identice cu actorul nemontat, cu gest, clipit, privire și gură;
  - oferta la adăpost și la adunare (`copper.sluice`), plus starea după plată fără Achim;
  - Esc fără scriere și salvarea fără întâlniri;
  - alegerile 0 și 1, reîncărcarea, amintirea în alt loc și urmarea mută;
  - titlul, replicile, inventarul vocal exact și absența din Munți și din Tărâm.
- Rezultate: `portraits_test` 71 de întâlniri, 0 eșecuri. `copper/people/test_people` 61.731 de verificări, 0. `copper/story/tests/story_test` și `walk_test` 37 de evenimente, 0. `copper/interactions/test_campaign` 89, 0. `copper/encounters/test_campaign` 81, 0. `cast_house_test` cu mostrele, 0 erori. `voice_test` cu băncile din `src/assembled`, 0 eșecuri.
- Avertismentul intermitent „4 resources still in use at exit” din `copper/encounters/test_campaign` apare și pe baza fără pachete.
- Randări în `dovezi/`:
  - montaj canonic–montat lângă Tudora, Rada și Lina, din față, trei sferturi, spate și monocrom;
  - portret canonic și montat, față, profil, nod și cozi, gestul cănii;
  - odaia din stuf cu întrebarea și cele două urmări.
