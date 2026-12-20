# Mărioara — `marioara`

## Identitate, îndeletnicire și mijloace

Copila Sandei, în piață, la țesut acasă și în Tărâm. Învață să coasă și ajută la pânza dusă breslei. Resursele vin din gospodărie, averea rămâne neprecizată. Locul din registru este piață, apoi Tărâm și locurile întoarcerii. Vorbitorul întâlnirii este **Mărioara**, cu indiciul „Un M strâmb, cusut cu roșu”.

## Portul găsit în joc

`child` și `beyond/Mărioara` aleg același tipar Marioara, cu cămășuță de in, brâu de lână și poale de in cu două panouri de șorț, față și spate, opinci. Palete diferite și tiv articulat.

## Nepotriviri și limite

Inițiala este deja geometrie cusută în tivul GLB, în ambele variante. Rombul albastru și cusătura albă din Tărâm sunt detalii suplimentare, montate pe tors. Documentația mai veche descrie și un pieptar scurt, dar MarioaraBlouse nu are slot de vestă în fișierul verificat. Apelul la `dress_children` pentru cele două puncte roșii exterioare nu apare în sursele Godot auditate.

## Port propus

Păstrează croiul și cele două palete. Dacă M-ul nu se citește la cameră, ajustează lizibilitatea inițialei deja cusute pe tivul mobil. La sărbătoare ajunge un șnur îngrijit. Păstrează acoperirea și proporțiile copilului.

## Dovezi din joc

- Întâlnirea personală este în `godot/atelier/portraits/valley.gd:5`.
- `godot/atelier/costume/children.gd:7–73`
- `godot/regions/beyond/people/actor.gd:105–108`
- `art/atelier/costume.py, funcțiile `child_torso() și marioara_skirt()`.
- `godot/regions/court/story/canon.gd:14`

Pentru alegerea croiului după ID, vezi [ghidul](guide.md).

## Izvoare și analogii

- Piesă primară etnografică, sfârșit de sec. XIX–început de sec. XX. Croi drept din foi, clini și broaște sub brațe, bumbac și căptușeală din pânză de casă de cânepă cu bumbac. Reper constructiv târziu. [ASTRA, cămașa bărbătească 232 P, Fântâna-Hoghiz](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)
- Piesă primară etnografică, sfârșit de sec. XIX. In, șireturi la gât și mâneci, altiță, încreț și fir metalic. Densitatea decorului servește drept analogie pentru o piesă bună, nu bază pentru munca zilnică. [Muzeul Național al Țăranului Român, ie T123, Vâlcea](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439)
- Intrări pentru piese primare cu nojițe și gurgui, în colecții diferite. Completează mărturia din 1652, care atestă categoria încălțării. Forma fiecărui exemplar se citește la data lui. [INP, fișele de opinci din colecțiile muzeale](https://clasate.cimec.ro/Lista_en.asp?tip=3257-opinci)

**Încredere.** Ridicată pentru textul întâlnirii, rol și traseul costumului în surse. Încrederea istorică este scăzută pentru croiul și portul ocupațional exact la 1650–1700. Piesele și practicile citate susțin numai analogiile precizate. Croiul propus este o alegere artistică, cu lizibilitate și contact la articulații încă neprobate în joc.
