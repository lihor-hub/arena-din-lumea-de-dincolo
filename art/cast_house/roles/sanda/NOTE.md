# Sanda · Ghergheful din cătun

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `catun-martor.jpg`, `catun.jpg`, `urma-aproape.jpg`, `degetar.jpg`, `alegeri.jpg`, `pervaz.jpg`, `panza.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Sanda e mama Mărioarei. Coase la gherghef și aduce pânză breslei. Stanca recunoaște lucrul ei după tiv, iar reîntâlnirea de acasă leagă ghergheful mic de amintirea fiicei. Numele de dialog este **Sanda**. Ocupația arată pricepere și acces la schimb, fără să stabilească avere, rang nobiliar sau sărăcie. Grija ei din întâlnirea personală rămâne cum își ia o seară liberă fără să pună vecinele pe gânduri.

Pachetul folosește ruta `sanda/trace/ground` din cătun, în stânga axului de apropiere din uliță. Pentru ascultarea personală jocul deschide oferta fără actor. Actorul `hamlet` îl reprezintă pe Dochia în registrul personal și servește drept proxy al camerei în dialogurile vechi cu Sanda. Urma poartă întreaga identitate vizuală. Sursele de canon sunt `godot/atelier/portraits/{valley,encounters}.gd`, `godot/conversation.gd`, `godot/regions/court/story/{canon,scenes}.gd` și `godot/regions/{return_home,beyond/story/homecoming}.gd`.

## Lucrul lăsat jos

Ghergheful este o ramă mică înclinată pe o laviță. Rulourile țin lungimea pânzei, iar șireturile de pe laterale întind lățimea. Se văd penele, piciorul evazat și fibra lustruită la buza laviței. Pe inul deschis rămân un colț întărit cu altă pânză, un rând scurt de cusături de probă și acul înfipt cu firul în el. Degetarul stă la mâna dreaptă, la scara degetului. Are tablă cu gropițe bătute, buză frecată și patină în urme. Silueta mică, înclinată, și tivul lucrat disting locul cusutului de războiul de țesut și de mostrele de vopsea ale Dochiei. Pânza din ramă e lucru de zi în cătun, la vremea Sânzienelor. Inițiala Mărioarei aparține pânzei și scenelor ei canonice.

Titlul portretului numește obiectul vizibil. Alegerea pervazului schimbă felul în care vecina vine la ea. Alegerea pânzei scoase la aer mută lucrul cerut pe dimineața următoare. Cele două observații sunt consecințe narative mute, după ce jocul redă răspunsul original și, unde se aplică, ecoul Mărioarei. Ghergheful reprezintă lucrul din timpul zilei și are o singură stare vizuală. Alegerea rămâne în `personal_encounters.sanda`. Misiunea `valley.sanda` are în continuare poarta `valley.reunion`.

## Izvoare și libertăți

- Analogie pentru funcția gropițelor și familia de forme a degetarului. Piesa A3574 este din Anglia medievală. [London Museum, fișa degetarului](https://www.londonmuseum.org.uk/collections/v/object-36222/thimble/)
- Analogie de construcție pentru cadrul înclinat de lucru. Exemplarul profesional francez are reglaj și e ulterior reperului de epocă al jocului. Modelul Sandei simplifică ansamblul la o ramă mică pe laviță. [Textile Research Centre Leiden, ghergheful V 6144](https://trc-leiden.nl/trc-needles/tools/embroidery/french-embroidery-frame-18th-century)
- Proveniența sau forma exactă a uneltei în Muntenia între 1650 și 1700 rămâne incertă. Vârsta precisă, zestrea și materialul ramei nu sunt documentate pentru Sanda. Inul, reparația, lavița și croiul simplu al panoului sunt interpretări pentru atelier, coerente cu analogiile din ghid. Modelele, culorile și textul nou sunt originale. [Fișa istorică Sanda](../../history/sanda.md) · [Ghidul atelierului](../../history/guide.md)

Ascultarea unei urme fără corp este convenția narativă a jocului. Obiectele păstrează o construcție domestică și rămân montate la stație și între etapele poveștii.

## Probe

- Godot 4.5.1 a importat modelul și a validat manifestul cu `tools/cast_house.py check sanda`. GLB-ul static conține 18.310 triunghiuri și 13 suprafețe.
- În copia privată a jocului, proba [proba.gd](proba.gd) a trecut șase cazuri prin interfața jocului, inclusiv H, clic cu cursorul liber, Esc, ambele alegeri, salvarea veche și reîncărcarea, ecourile înainte și după reuniune și absența unei alegeri a Mărioarei. Urma și Dochia au oferte distincte la aceeași stație. `portraits_test.gd` a trecut 71 de întâlniri.
- Model izolat în lumină neutră. Cătun martor și urma la distanță de joc folosesc aceeași poziție și cameră, cu llvmpipe la martor și Intel la cadru montat. Rama și tivul și degetarul sunt cadre de detaliu din scenă. Oferta, pervazul și pânza sunt capturi ale interfeței. Randările au folosit Compatibility. Forward+ rămâne neprobat.
- Registrul pentru exportul vocilor are aceleași cinci replici canonice pentru întâlnirea personală. Indexul audio din instantaneu nu conține aceste cinci replici. Proba de joc a rulat fără voce, cu banca audio scoasă din copia privată pentru cota de spațiu. Dochia își păstrează actorul, costumul, clipitul și privirea.

Pentru refacerea modelului, rulează `modelare.py` cu Python din mediul Blender. Pentru proba de joc, montează rolul conform contractului și copiază `proba.gd` ca `godot/tests/sanda_test.gd` în copia privată cu date XDG izolate. Rulează scriptul cu Godot 4.5.1, în mod headless pentru verificări sau cu renderer Compatibility și `-- <dosar>` pentru capturi. Argumentul suplimentar `martor` captează aceeași vedere din copia fără rolul montat.
