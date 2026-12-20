# Anica, brutăreasa

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `probe/față.png`, `probe/trei-sferturi.png`, `probe/profil.png`, `probe/spate.png`, `probe/meserii.png`, `probe/gest.png`, `probe/târg.png`, `probe/portret.png`, `probe/alegerea-0.png`, `probe/alegerea-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

În piața Târgului, Anica coace dimineața și duce pâine Ianei de la bolniță. Are tarabă, coș și unelte. Este nașa Sânzianei. Averea și vârsta exactă rămân nedeterminate. Am reprezentat o femeie matură în straie de lucru de vară, cu pânză spălată și întreținută. Repere canonice în `regions/court/{people.gd,people/profiles.gd,story/canon.gd,story/scenes.gd}` și `atelier/portraits/regions.gd`.

## Formă și lucru

- Basma de in cu margine întoarsă și nod scund, cu capete de pânză suprapuse și păr pieptănat la tâmplă. Făina stă pe un singur fald deasupra frunții. Puntea ușor asimetrică și vârful nasului schimbă profilul în zona rigidă, deasupra buzelor. Ochii, sprâncenele și mandibula lucrează pe rigul Folk.
- Șorț de lucru detașabil, dintr-o foaie încrețită sub brâu, cu tiv întors și legătură la spate. Manșetele se strâng cu șnur deasupra mâinii. Piesa de schimb e ștergarul împăturit, cu margine țesută și un petec prins cu două rânduri vizibile de ață. La umbra tarabei se citesc ștergarul prins sub brâu, gestul existent de a ține coșul drept și basmaua trasă peste tâmple. În secvențele existente de târg se poartă același ansamblu de lucru.
- Safta are sita dusă cu două mâini, Smaranda ține vasul de lut, Anica cumpănește coșul și păstrează ștergarul pe șold. Comparația montată folosește actorii de bază pentru Safta și Smaranda, în stadiul instantaneului atelierului.

## Ștergarul și plăcinta

Povestea personală existentă pune în cumpănă bucata bună pusă deoparte și bucățile egale lăsate tuturor. Același ștergar servește drept capac pentru farfuria deoparte la alegerea 0 și drept pânză desfăcută pe tejghea la 1. Observația mută revine în portret din alegerea salvată. Montura ștergarului rămâne sub brâu când jucătorul o întâlnește pe Anica la lucru. Desfăcutul se întâmplă în observație. Plăcinta de vișine, cruciulița și amintirea imposibilă despre fina Anicăi țin de evenimentele distincte `court.pie` și `court.godchild`. Dialogul personal poate avea loc înaintea dezvăluirii numelui. Am păstrat întrebarea, vocile, cele două răspunsuri și cheia `personal_encounters.anica`.

## Repere istorice

Târgul e ficțional. Încadrarea munteană târzie ține de direcția 1650–1700, cu Hurezi ca reper de loc și epocă. Croiul basmalei și al șorțului, culorile de lucru, purtarea ștergarului și chipul sunt alegeri de atelier. [Institutul Național al Patrimoniului, Hurezi](https://www.patrimoniu.ro/ro/profiles/manastirea-horezu)

Fișa cămășii T123 din Vâlcea atestă un exemplu târziu din in cu mâneci prinse cu șiret. Am folosit doar ideea prinderii cu fir răsucit. Datarea la sfârșitul secolului XIX lasă deschis croiul cotidian al brutăreselor din secolul XVII. Portretul zidarului Dragomir de la Băjești oferă un reper muntean pentru reprezentarea unui meșter, într-o altă meserie. Sursele au servit documentării în text. [INP, ie T123](https://clasate.cimec.ro/Redirect.asp?k=FD1BE68E2BED4D32A209677DF73B8439) · [Argesis, Dragomir la Băjești](https://biblioteca-digitala.ro/reviste/Argesis/Argesis-12-Studii-si-comunicari-Muzeul-Judetean-Arges-2003_209.pdf#page=6)

## Montare și probe

`role.json` montează patru GLB-uri statice în forma `court`. `modele.py` le regenerează local cu Python din mediul Blender 4.5. Geometriile sunt în metri, în coordonatele articulațiilor. Proba `proba_anica.gd` se poate rula din rădăcina copiei asamblate și importate, cu date XDG izolate. Probele nu cer credențiale sau resurse externe.

- Godot 4.5.1 a importat toate cele patru GLB-uri. Proba Anicăi a trecut 61 de verificări, inclusiv taraba, intrarea cu H, ieșirea cu Esc fără scriere, alegerea 0 prin tastatură, 1 prin semnalul butonului, textul mut după replica inițială și revenirea fiecărui răspuns din fișier. Setul acoperă câmpul absent și valori opționale greșite.
- Proba a confirmat perechile neschimbate de vorbitor și replică, nuanțarea nativă, clipitul, privirea, mișcarea mandibulei, tălpile și priza coșului. Cele trei replici personale canonice lipsesc deja din indexul băncii `sounds/ro.bank` a instantaneului. În această copie, ele se afișează ca subtitrări.
- `portraits_test` a trecut 71 de întâlniri. `walk_test -- 2` a parcurs Târgul cu `court.pie` și `court.godchild`, 29 întâlniri și zero erori. Nu există un al doilea corp pentru Anica în amintirea Sânzianei. Stațiile de rezervă din cod nu au fost forțate.
- `test_people -- --factory` a raportat 30 de eșecuri atât cu pachetul montat, cât și cu registrul gol din instantaneu. Aserțiunea de varietate a distribuției eșuează, iar dublura `ShotFixture` nu are metoda `get_tree()` cerută de cameră.
- Randări pe rig în lumină neutră, înainte în stânga și cu pachetul în dreapta. Față · Trei sferturi · Profil · Spate
- Comparația de meserie arată de la stânga Anica inițială, Safta, Anica echipată și Smaranda. Comparația · Ridicarea coșului
- Cadre la tarabă și în camera portretului. În plan foarte apropiat, marginea volumului nazal se distinge sub lumină laterală. Ștergarul se vede cel mai bine în cadrul întreg, deoarece panoul de dialog acoperă talia. Târg · Portret · Alegerea 0 · Alegerea 1
