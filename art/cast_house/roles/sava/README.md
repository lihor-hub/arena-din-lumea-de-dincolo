# Dascălul Sava · `sava` · Târgul cu ziduri

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `targ.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**La strană, o răsuflare în locul unui nume.** Sava citește și ține crestăturile pomenirii la biserica de lemn. `hermit` este baza tehnică, nu rangul și nici un alias pentru Pustnicul Onufrie. Starea de avere, hirotonia și vârsta exactă nu sunt stabilite. Portul arată un om cărunt, obișnuit cu lucrul la strană: stofă îngrijită, cumpătată, reparată la piept și la tiv, fără să sugereze nici rang înalt, nici lipsuri.

## Croi și chip

- Căciula de postav bătut are patru foi, calotă rotunjită și margine întoarsă. Șuvițele cărunte sunt pieptănate spre ceafă și nu trec peste ochi sau peste gură. Obrazul tras, nasul și barba ascuțită sunt cele ale feței canonice; plasa nouă schimbă conturul de la tâmplă și de la creștet, fără să dubleze pielea, barba mobilă, privirea sau clipitul.
- Haina lungă are închidere îngustă petrecută, cheotori, nasturi mici de corn, guler jos, clin la poale și manșetă întoarsă. Tivul, mânecile și corsajul au plase separate, pe articulațiile inițiale. Rămân mantia de pe spate, tăblița originală în mână, încălțările și gestul original în care o ridică. Ținută de strană și de pridvor răcoros, nu veșmânt de altar și nici indiciu despre o lună sau o sărbătoare anume.
- Peticul brun de pe închidere e prins cu ață de in mai deschisă: reparație utilă când își caută locul cu degetul, nu însemn de rang. Se citește la dialog, pe când căciula, poalele fără șorț aparent și gestul cu tăblița îl definesc de la distanță.

## Un singur portret, două alegeri

Sava încearcă să țină locul celui rămas fără nume, fără ca oamenii să creadă că au sărit rândul. Păstrează titlul de întâlnire, vorbele, butoanele și ordinea lor. După alegerea **0**, Sava ține pauza cu mâna pe petic; grupul se ține după respirație, fără reper vizual. După **1**, dă tăblița spre vecinul de strană; vecinul preia semnalul cu degetul la rândul următor. Nicio ramură nu recuperează numele. Textul este observație mută, nu animație adăugată sau promisiune de quest. E afișat din alegerea canonică `personal_encounters.sava`; nu adaugă un al doilea fir sau o cheie de salvare.

## Izvoare și limite

- Identitate, stație, voce și obiect: `regions/court/{people.gd,people/profiles.gd,people/actor.gd,story/canon.gd,story/scenes.gd}`, `atelier/portraits/regions.gd`; fișa [istorică](../../history/sava.md) și [ghidul](../../history/guide.md).
- Reper de atelier: Târg subcarpatic muntean, 1650–1700, nu datarea aventurii. [Analiza lui Mihai Dragnea, pp. 66–72 ale PDF-ului](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66) motivează precauția față de un port unic de rang și epocă. Clinii sunt o analogie constructivă târzie, nu o copie de port de secol XVII: [cămașa ASTRA 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F). În [inventarul MNAR](https://clasate.cimec.ro/omc/OMC-2532-2003-02-25.PDF#page=5), epitrahilul de la Bistrița (1520–1521) este un contrast de funcție, nu un motiv de preluat.
- Croiul exact, paleta, materialul nasturilor, cusăturile și legătura peticului cu pauza sunt alegeri artistice. Crestătura care ține loc de nume aparține regulii fantastice deja existente; nu este un obicei istoric atribuit stranei. Geometria și materialele sunt originale; nu s-au folosit fotografii, scanări sau motive de muzeu ca resurse.

## Probe

`model.py` regenerează cele cinci GLB-uri statice cu Blender Python 4.5.3. `role.json` le declară în șapte articulații ale formei `court`. Testele și capturile au rulat în copie privată Godot 4.5.1. Din rădăcina atelierului: `python3 tools/cast_house.py check sava`. Într-o copie asamblată cu pachetul, se pot copia `proba.gd` și `montaj.gd` în rădăcina proiectului Godot: primul rulează `--headless --script res://proba.gd`, al doilea `--script res://montaj.gd -- <dosar de ieșire>`, pe afișajul dedicat cu lacătul GPU. `proba.gd` acceptă opțional și calea unei capturi în rularea cu afișaj.

- `check sava`: 5 modele importate; `portraits_test.gd`: 71 întâlniri, 0 erori; `regions/court/story/tests/walk_test.gd -- 0`: traseul Târgului, inclusiv pomenirea opțională, 0 erori.
- `proba.gd`: actorul real de la stația `court.sava`, oferta de proximitate, montajul și canalele `Blink`, `Gaze`, `Jaw`, Esc fără scriere, o alegere cu tastatura și cealaltă cu butonul, textul mut după răspuns, reîncărcarea din salvare și conservarea evenimentelor.
- Montajul înainte/după arată același actor și același gest în lumină neutră, iar portretul în Târg arată observația mută a alegerii 1 în proba jucată, înaintea verdictului. Capturi revăzute în Godot Compatibility pe Mesa llvmpipe. În profil se poate vedea puțin din stratul vechi la dosul cotului; nu s-au verificat toate unghiurile în mișcare.
- Banca atelierului nu conține cele trei replici personale. În banca din jocul activ, toate cele trei chei canonice există, cu intervale și antete Ogg valide. Nu s-au modificat sau livrat voci și nu s-a verificat auditiv mixajul ori sincronizarea lor.
