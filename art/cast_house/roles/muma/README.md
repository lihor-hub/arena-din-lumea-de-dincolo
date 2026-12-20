# Muma Pădurii — `muma`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `chip-proba.jpg`, `duel-proba.jpg`, `car-proba.jpg`, `alegeri-proba.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Apărătoarea codrului, nu săteancă și nu rivală de rang a lui Radu. În `tale.gd` (q=7–8) a sădit brazii, oprește securea și cere întoarcerea hotarului; nu oprește pâinea din car. Vârsta omenească, averea, ierarhia, croiul de sat și portul de sărbătoare nu i se aplică. Alegerea veche a apei vii rămâne așa cum este, fie la Petru, fie la bradul tăiat (`threads.gd`, cheia `6`).

## Formă și materie

- **Pază la car (q=7) și duel 2, Codrul Întunecat.** `chip.glb`: arc pomeți–mandibulă, bărbie despicată, sprâncene din fibră și șuvițe de rădăcină pieptănate la ceafă. Profilul e mai plin în spatele obrazului, fără să adauge altă coroană ori să acopere ochii, nasul și gura originale. Vârsta se citește în fibra uzată și în ridul pometelui, nu ca indiciu de răutate.
- **La piept.** `scoarta.glb`: foi de scoarță suprapuse sub umeri, cu un petec despicat de-a lungul fibrei, rășină și trei legături scurte de rădăcină. Marginile se suprapun în direcția ploii. Straturile scurte lasă mâna și sabia să treacă; nu unesc pivoturile. Petecul și coaja din făgaș au aceeași muchie deschisă: material cules, păstrat și folosit, nu podoabă de rang. Placarea de lemn și legăturile fac parte din ficțiune, nu sunt reconstituirea unui veșmânt de epocă.
- **Urma de la car (q≥8).** `urma.glb`: coajă curbată, cu fibră sculptată, pe o piatră mică, nescrisă, lângă doi puieți de înălțimi diferite. Piatra nu este cea cu slove din obiectiv. Nu există humanoid, coliziune sau interacțiune separată. Originea rămâne ancora `cart`.

**Repere.** [Pamfile, *Mitologie românească I*](https://dspace.bcu-iasi.ro/handle/123456789/71320), citat în fișa atelierului, documentează consemnarea motivului ființei codrului, nu acest chip sau gest. [EUFORGEN, *Abies alba*](https://www.euforgen.org/species/abies-alba/) este reperul botanic pentru brazi; acele turtite și creșterile etajate sunt stilizate. Locul, făgașul și anotimpul de lucru sunt sugerate de umezeala terenului și de lemn, nu datate după un costum sau o domnie. Niciun model, scan sau material vizual preluat.

## Scena personală

Am păstrat „Coajă de brad rămasă pe piatră” și textul din `atelier/portraits/valley.gd`. Miza rămâne unde trece următorul car când oamenii văd noroi, nu puieți:

- **0 — Așază coaja lângă puieți:** avertismentul e chiar lângă ei; căruțașul schimbă linia roții târziu.
- **1 — Urmează ocolul și lasă urme:** urma și frunzele dau un traseu pe care următorul car îl poate urma de la început.

După răspunsul rostit, jocul arată observația mută din `story.after`. Ea revine sub aceeași cheie `personal_encounters.muma`; niciun dialog nou nu intră în banca de voci. Plasa urmei este comună celor două ramuri, conform montajului atelierului; schimbarea făgașelor este relatată, nu animată fizic. Îngrijirea bradului tăiat nu decide alegerea puieților.

## Probe

| Probă | Rezultat |
| --- | --- |
| Export Blender 4.5.3 LTS și `cast_house.py check/preview muma` cu Godot 4.5.1 | 3 GLB importate; 1.636 / 948 / 6.616 triunghiuri (`chip` / `scoarta` / `urma`). Piese în lumină neutră. |
| Montaj pe Fighter nativ, lumină de arenă | Față, profil și trei sferturi înainte/după; distanță de joc, gardă și tăietură înaltă. Testul verifică pivoții, priza și geometria de contact înainte/după îmbrăcare, plus scoaterea pieselor la schimbarea identității. |
| Campanie, la car | Paza înainte de duel și urma după duel. Proba deschide oferta reală fără actor la q=8, verifică Esc fără scriere, ambele alegeri cu tastă și buton, salvarea veche, reîncărcarea, fișa de replici și independența față de cele două stări ale apei vii: **0 erori**. Cele două observații în interfață. |

Reexport din `model.py` cu Python care are `bpy`. Pentru reproducere, copiază `proba.gd` și `proba_duel.gd` în `godot/tests/` din ansamblul privat. Rulează cu Godot 4.5.1 și XDG izolat, prin `--script res://tests/proba.gd` sau `--script res://tests/proba_duel.gd`; pentru capturi, adaugă `-- director-imagini` (director existent). Planșele sunt din Godot, Mesa Compatibility, nu randări desenate peste joc. Proba de campanie a folosit o copie redusă, fără băncile audio. Audiția, Forward+ și toate cadrele intermediare de luptă sunt în afara probelor efectuate.
