# Boierul Radu

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `probe/studio-chip.png`, `probe/studio-port.png`, `probe/rang.png`, `probe/rang-monocrom.png`, `probe/vale-joc-inainte.png`, `probe/vale-joc.png`, `probe/vale-portret-inainte.png`, `probe/vale-portret.png`, `probe/vale-alegere.png`, `probe/sala-joc-inainte.png`, `probe/sala-joc.png`, `probe/sala-portret-inainte.png`, `probe/sala-portret.png`, `probe/sala-alegere.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Pachetul [role.json](role.json) montează același chip pe `head` în curtea conacului și în sală. Haina petrecută se montează pe `torso`, cu un guler de blană tunsă afară și margine întoarsă din mătase la audiență. Cele trei GLB-uri se refac cu [modelare.py](modelare.py) și Python cu Blender 4.5. Geometria originală e statică, în metri. Mânecile, opincile, sulul ținut în mână, expresiile și materialele actorului rămân ale rigului canonic.

## Identitate și croi

Radu este boierul care stăpânește conacul și primește oameni în sală. Costea îi ține socotelile și ar primi conacul în urma trădării. Radu dă porunci și își pecetluiește mărturia. La întoarcere folosește din nou deosebirea dintre a aștepta un om și a-l chema. Sursele de joc sunt `valley.gd` (`manor` și `_host`), `folk.gd`, `visage.gd`, `tailor.gd`, `tale.gd` (etapele 6 și 9), `threads.gd` și `regions/beyond/story/homecoming.gd` (`_manor`).

- Căciula din clini are o calotă aplecată, bordură joasă de blană și cinci puncte de întărire care leagă locul unde se petrece marginea. Perciunii înguști urmează tâmpla, iar barba despicată scurt îmbracă bărbia și dă maxilarului un contur vizibil din profil. Câteva fire cărunte sugerează un adult matur. Vârsta exactă și felul în care s-ar fi tuns nu sunt date în joc.
- Haina aduce în față un clin petrecut, bride prinse de bumbi de alamă, poale cu deschidere pentru pas și cusătură strânsă unde clinul trage. Postavul des de moșie și marginea de blană sunt potrivite pentru răcoarea de afară în preajma Sânzienelor. În sală țesătura este mai netedă și căptușeala se vede la guler. Pe amândouă, pecetea ovală atârnă la stânga pieptului, la îndemână și deasupra sulului. Toartă, șnur răsucit și semnul porții sunt modelate în relief. Metalul este tocit pe muchie, iar țesătura e îngrijită.
- Silueta închisă, pălăria moale în clini și pecetea la piept îl separă de Mircea cu bandulieră, de Stroe cu pecete ținută în mână, de tăblița Stancăi și de pălăria cu boruri a lui Pavel. Vederea comparată folosește profilele canonice ale celor patru din instantaneu.

Portul de elită din secolul al XVII-lea oferă analogii pentru haina lungă, bumbi și blană. Sava citează descrierea Moldovei de la mijlocul veacului, iar studiul din *Revista istorică* pune în context caftanele din picturile votive muntene. Textilele funerare din Moldova susțin alegerea mătăsii ca material de elită. Croiul precis, culoarea postavului, semnul de poartă al conacului și prinderea pe șnur sunt decizii pentru joc. [Igor Sava, p. 34](https://biblioteca-digitala.ro/reviste/Analele-ugal-istorie-galati/19_Analele-ugal-Seria-19-ISTORIE_Tom-XIX_2020.pdf#page=34) · [Revista istorică, picturi votive muntene](https://revistaistorica.com/wp-content/uploads/2024/02/2018_1-2.pdf#page=49) · [Muzeul Național al Bucovinei, textile arheologice](https://muzeulbucovinei.ro/pagina/20282)

## Întâlnirea

Pecetea rămâne la piept pe ambele căi. Scrisoarea fără pecete îi dă omului răgaz să aleagă ziua. Foaia de la poartă îi dă celui care trece dreptul să răspundă și să ceară încă un loc. Observațiile mute se văd după răspunsul rostit, inclusiv la revenire. Alegerea se salvează în `personal_encounters.radu`. Schimbul rămâne cel din `atelier/portraits/valley.gd`, separat de mărturia despre hotar din misiunea principală. Străchinile, biletul și scaunul sunt descrise în portret prin observații, conform câmpului `after`.

## Probe

- Godot 4.5.1 a validat cele trei GLB-uri cu `tools/cast_house.py check radu`. Regenerarea din sursa Python a produs cele trei fișiere identice octet cu octet. Pachetul-mostră al clopotarului a trecut prin același validator.
- `proba_radu.gd` în proiect privat acoperă înlocuirea în curte cu grăjdarul și cu Costea, revenirea lui Radu, montajul în ambele forme, deschiderea cu tastatura și cu clic, Esc, ambele răspunsuri, observațiile, salvarea veche și reîncărcarea în sală. Testează și circulația valorilor de deschidere a gurii, privire și clipit către plasa canonică.
- `portraits_test.gd` a verificat registrul celor 71 de întâlniri. Cele trei perechi de cuvinte ale lui Radu apar neschimbate în exportul de text pentru voce. Banca instantaneului are 0 din 3 replici personale ale lui Radu. Banca proiectului activ le are pe toate. Un extras temporar al celor trei înregistrări a fost decodificat în proiectul privat, prin `Voice.prepare`, fără a fi inclus în predare. Proba trece 47 de verificări cu banca instantaneului și 51 cu extrasul.
- Montajul și capturile provin din instantaneul atelierului, în Godot Compatibility. În curte: capitolul 6, arcul pașilor de conac încheiat, Radu prezent. În sală: același prag de misiune. Cadrele cu rigul inițial folosesc aceeași așezare și ascund cele două piese ale pachetului. `proba_scene.gd` reproduce cadrele folosind camera jocului, iar `proba_studio.gd` folosește lumină neutră și dă și planșa de comparație.
- Verificările de animare sunt pe actorul Folk în repaus, în postura portretului și în testul comenzilor faciale. Secvențele târzii de întoarcere au fost citite în sursă. Redarea Forward+ și comportamentul în jocul complet după integrarea întregii distribuții rămân de probat.

| Probă | Cadre |
| --- | --- |
| Studiou, stânga bază, centru Vale, dreapta sală | Chip · Port întreg |
| Radu, Mircea, Stroe, Stanca, Pavel | Lumină neutră · Material gri comun |
| Curtea conacului | Joc înainte · Joc cu pachet · Portret înainte · Portret cu pachet · Alegerea hârtiei îndoite |
| Sala conacului | Joc înainte · Joc cu pachet · Portret înainte · Portret cu pachet · Alegerea foii de la poartă |
