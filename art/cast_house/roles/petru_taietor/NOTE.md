# Petru, tăietorul · Cobelița de la bolniță

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `probe/bolnita-joc.jpg`, `probe/bolnita-martor.jpg`, `probe/plan.jpg`, `probe/urma-aproape.jpg`, `probe/scobitura.jpg`, `probe/oferta.jpg`, `probe/observatia-0.jpg`, `probe/observatia-1.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Cheie** `petru_taietor` · **Formă** `trace.ground` · **Loc** Târgul cu ziduri, ancora `court.iana`, în bolniță. Petru a fost tăietor al lui Radu și a avut friguri. Acum cară apă la bolniță și doarme unde apucă. Nu este Vânătorul Petru și nu este tatăl lui Mihai. Întâlnirea personală e o urmă fără actor. Pachetul nu adaugă om, față sau costum. Vocea, cele trei replici, opțiunile, cheia de salvare și ramurile `healed`/`fir` ale deciziei 6 rămân canonice. Iana își păstrează actorul și oferta separată la aceeași stație.

## Obiectul

`cobelita.glb` arată ce rămâne lăsat jos între două drumuri. Cobelița de tei e întoarsă cu scobitura în sus. Se sprijină pe mijloc, iar capetele arcuite se ridică de pe dușumea. Scobitura e mai închisă și lustruită, puțin în afara mijlocului, fiindcă Petru cară mai mult pe umărul drept. Are crestături de funie la capete și două semne de cuțit pentru echilibru. Pânza de cânepă nealbită e îndoită în două și tivită cu împunsături. Are o dungă de sudoare și e legată cu o fâșie înnodată o singură dată. A alunecat lângă scobitură, așa că urma umărului rămâne la vedere. Spre perete, găleata de doage cu cercuri de alun și toartă de nuia mai stă în cârlig, plină cu apă. La celălalt capăt funia zace pe dușumea cu cârligul gol, fiindcă a doua găleată e „în mâna altuia”.

Silueta joasă și arcuită, cu găleata la un capăt, se citește și fără culoare. Gestul de meserie e căratul cu cobelița, iar semnul mic e nodul de pe pânză. Cobelița se deosebește de arcul vânătorului, de feșele albe ale Ianei și de orice bonetă de îngrijitor. Nu am pus cana, fiindcă ea aparține alegerii a doua. Cobelița stă culcată, nu proptită, pentru că sprijinirea de tăblie este alegerea întâi. Locul este de-a lungul tăbliei de la picioarele patului dinspre apus. E la 2,4 m de ancoră și rămâne în afara potecii spre ușa din spate, a locului `court.beds`, a Ianei și a Vochiței. Obiectul nu are coliziune și are o singură stare vizuală pentru toate ramurile.

## Povestea montată

- Titlul „Cobelița culcată, cu pânza lângă urma umărului” numește obiectul din cadru.
- După alegerea 0, seara cobelița stă proptită de tăblie. Când e culcată, cine vine cu apă lasă găleata încet lângă căpătâi.
- După alegerea 1, cana stă cu gura în jos, iar Iana n-o întoarce. Petru doarme cu pânza sub obraz.

Observațiile sunt mute și apar după răspunsul rostit original. Nu contrazic nici vindecarea cu apă vie, nici zăcutul până la Crăciun.

## Izvoare și libertăți

Canonul vine din `godot/atelier/portraits/regions.gd` (intrarea `petru_taietor`), `godot/atelier/portraits/encounters.gd#_trace_points`, `godot/regions/court/story/{canon,scenes}.gd`, `godot/threads.gd` și `godot/tale.gd#memory`, alături de [fișa istorică](../../history/petru_taietor.md) și [ghidul](../../history/guide.md). Pentru bolniță ca instituție de obște în Țara Românească, la sfârșitul veacului al XVII-lea, reperul este [Mănescu, Bolnița Hurezi](https://biblioteca-digitala.ro/reviste/Acta-Moldaviae-Meridionalis/39_Acta-Moldaviae-Meridionalis_XXXIX_1_2018_098.pdf). Cobelița cu cârlige, găleata de doage și pânza de cânepă sunt unelte rurale comune. Forma exactă a uneltelor lui Petru nu este documentată, iar teiul, alunul și croiul pânzei sunt alegeri de atelier. Geometria e generată integral de `modelare.py`, fără scanări, imagini de muzeu sau resurse externe. Textul este original.

## Probe

Rezultatele sunt în [probe/rezultate.txt](probe/rezultate.txt). `check` a validat pachetul în Godot 4.5.1. `preview.png` e randat cu llvmpipe. Proba de joc [proba.gd](proba.gd) a trecut 105 verificări headless și 113 cu capturi. Ea verifică:

- lipsa urmei în vale și prezența ei în Târg, ancora, lipsa coliziunii și aceeași plasă pentru ramurile fără decizie, `healed` și `fir`;
- restaurarea fără dublare și faptul că Iana pomenește urma în fiecare ramură;
- contactul la nivel de vârf cu paturile, zidurile și oamenii, plus distanțele față de Iana, Vochița și `court.beds`;
- ofertele separate pentru urmă și pentru Iana, apariția la apropiere și dispariția la depărtare;
- H, Esc fără scriere, alegerea 0 din tastatură și alegerea 1 cu clic;
- răspunsul original, observația mută care încape în subtitlu, salvarea veche, o valoare greșită, reîncărcarea, blocarea rescrierii și revenirea;
- perechile canonice de voce.

`portraits_test` a trecut 71 de întâlniri. `voice_test` are aceleași 5 eșecuri și într-o rulare de control fără pachet, deoarece banca de voci capturate nu indexează replicile lui Petru. Capturile în joc, martor, plan, aproape, scobitura, oferta și observațiile 0 și 1 folosesc Compatibility pe Intel. Forward+, mersul animat al celorlalți actori peste poalele pânzei și exportul Web rămân neprobate.

Pentru refacere, rulează `modelare.py` cu Python-ul Blender care are `bpy`. Apoi rulează `tools/cast_house.py check petru_taietor`, montează pachetul într-o copie privată și copiază `proba.gd` ca `tests/petru_taietor_test.gd`. Argumentul `-- <dosar>` salvează capturile.
