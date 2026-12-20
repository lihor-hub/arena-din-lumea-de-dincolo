# Oprea, străjerul

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `portrete.jpg`, `croi.jpg`, `straji.jpg`, `preview.png`, `detalii.jpg`, `curtea.jpg`, `portret-in-joc.jpg`, `urmari.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Oprea ia schimbul de seară în Curtea străjerilor din Vale. În joc e cunoscut de cei de la poartă și oferă vopseaua străjii. Am păstrat funcția de străjer, fără însemne noi de rang. Slujba îi justifică echipamentul îngrijit și refolosit. Averea și vârsta exactă rămân necunoscute. Perciunii ușor suri sugerează un adult matur. Oprea din condica bolniței rămâne un omonim cu legătură nedovedită. [Fișa istorică](../../history/oprea.md) · [Registrul](../../canon/roles.json)

## Port și poveste

- Calota din fier mat are margine fălțuită, nituri și o apărătoare îngustă peste nas. În profil se citesc pavilionul urechii, perciunii tunși după coif, unghiul bărbii și ochii rigului canonic. Calota rotunjită și haina petrecută îl deosebesc de coiful conic al lui Mircea și de căciula lui Dinu.
- Peste tunică stau două foi de postav încrucișate la piept, ținute de bumbi mici și gulerul dublat. O curea de piele unsă le apasă peste piept. Tivul de la manșetă are întăritură cusută și o muchie de pânză deschisă pe dosul îndoiturii. Firul cruțat de vopsea iese puțin lângă guler. Postavul și mantia se potrivesc unei seri răcoroase la zid în preajma Sânzienelor. Mâneca dreaptă rămâne liberă pentru suliță.
- Cele două alegeri canonice sunt feluri diferite de a fi recunoscut după schimb, cu manșeta răsfrântă sau cu firul scos de sub guler. După răspuns, o observație mută duce mai departe gestul câinelui ori al copilului. Jocul păstrează răspunsul sub cheia `oprea`. Dosarul montează costumul de strajă; amintirile de după schimb apar în caseta portretului.
- Muntenia de la sfârșitul secolului al XVII-lea oferă contextul de croi și rang. Studiul lui Dragnea susține diferențierea după loc și rang. Croiul petrecut, profilul coifului, materialele exacte și întăritura sunt soluții originale pentru joc. Vopsirea cu soc aparține ficțiunii. [Mihai Dragnea, pp. 65–80](https://biblioteca-digitala.ro/reviste/anuar-MET/Anuar-Muzeul-Etnografic-Transilvaniei_2013.pdf#page=66)

## Dosar

- [role.json](role.json) montează cele trei GLB statice în forma `vale`, la cap, trunchi și cotul stâng al lui `bailey`. [modelare.py](modelare.py) generează piesele de la zero cu modulul Blender `bpy`. Materialele și geometriile sunt încorporate în GLB.
- Portrete și croi, în lumină neutră, înainte sus și după jos. Ordinea este frontal, trei sferturi și profil. Străji, monocrom, Dinu–Oprea–Mircea. Rândul de jos arată unghiul trei sferturi, cu montaj numai la Oprea. Piesele izolate sunt normalizate pentru citire.
- Detalii, manșeta, firul sub guler și profilul urechii la aceeași scară înainte și după. Curtea, portretul în joc și urmările sunt cadre din actorul `bailey` montat în Vale, după prolog, la începutul campaniei. Răspunsurile sunt în ordinea manșetă, apoi fir.

## Probe și limite

Am importat trei modele cu `check oprea` și am inspectat randările Godot 4.5.1 pe Mesa, inclusiv postura de strajă și un gest în portret. Am verificat oferta la apropiere prin tastatură și clic cu cursor liber, Esc, salvarea veche fără răspuns, datele opționale invalide, ambele alegeri și revenirea din fișier. Codul a exercitat clipitul, privirea, mișcarea gurii și cotul. Echiparea culorii străjii și replica sa au funcționat după întâlnire. `portraits_test` a trecut 71 de întâlniri. [Rezultate](proba.txt)

Instantaneul inițial al atelierului are replica de vopsea, dar îi lipsesc cele trei clipuri personale. Pentru proba finală am folosit în copia privată cele două fișiere ale băncii active care conțin replicile lui Oprea. Godot a decodat toate cele trei clipuri personale și le-a citit anvelopele. Proba vizuală a rulat cu sunetul oprit. Montajul a fost probat pe Valea din atelier cu scriptul Folk curent, iar transferul în proiectul activ rămâne la regie.
