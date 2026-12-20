# Vochița · `vochita`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.png`, `gest-si-silueta.png`, `bolnita-explorare.png`, `bolnita-alegerea-0.png`, `bolnita-alegerea-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**În joc:** mama Sânzianei și soția străjerului Dinu, pacientă la paturile bolniței din Târg (`court.beds`, actor `court/Vochița`, bază `hamlet`). Nu este Iana și nu are meserie, avere sau vârstă exactă atestată. Mărturia și întoarcerea acasă sunt scene de poveste; nu există un al doilea actor al Vochiței de costumat. Surse de joc: `regions/court/people.gd`, `regions/court/people/profiles.gd`, `regions/court/story/{canon,scenes}.gd` și `regions/beyond/story/homecoming.gd`.

## Croi și gest

- `basma.glb` — pânză moale tivită, ridicată deasupra cărării și coborâtă oblic spre o tâmplă; se continuă cu pânza de pe ceafa modelului existent. Șuvițele strânse încadrează fruntea, tâmplele înguste și maxilarul matur, fără să modifice pielea sau să treacă peste sprâncene, pleoape ori gură.
- `sal-cu-scutec.glb` — șal scurt de lână petrecut peste cămașa existentă, cu dos, margini întoarse și tiv cusut; nu e mantie de rang sau uniformă de bolniță. Culorile stinse și stratul ușor sunt pentru repaus în interior răcoros, nu o datare a acțiunii iarna. Urma folosirii stă în locul îndoit și în firul ieșit, nu în zdrențe sau pete inventate pentru a semnala lipsuri. Un colț dintr-o pânză de familie iese de sub pliu: trei flori mici cusute, un tiv îndoit, o ultimă împunsătură cu fir lăsat liber. Florile nu scriu un nume. Fașa generică din mâna actorului rămâne în priza canonică, distinctă de colțul personal.
- Formele sunt statice și se mișcă odată cu `head` și `torso`. Straturile nu schimbă suportul tălpilor, proporțiile, materialele feței, nuanțarea existentă, expresiile sau gestul canonic în care ridică recuzita din mână. Geometria și țesăturile noi sunt originale; `modele.py` reexportă piesele cu Blender Python 4.5.3, fără fișiere externe.

## Rolul pânzei în întâlnirea personală

Varianta se montează peste `atelier/portraits/regions.gd#vochita`. Vochița vrea să țină pânza la vedere fără să fie silită să spună pentru cine a cusut-o. Alegerea 0 îi dă răgaz să primească pe cineva în tăcere; alegerea 1 îi dă un punct concret de unde să înceapă să împartă amintirea. La următoarea vizită a lui Dinu, palma rămâne deschisă în prima ramură; în a doua urmăresc împreună cusătura. Aceste consecințe sunt observații mute în interfața existentă, nu animații noi și nu o altă mărturie. Alegerea rămâne în `personal_encounters.vochita`; nu înlocuiește alegerea de quest `court.vochita` și nu anticipează rostirea numelui la Sfat. Cuvintele rostite și indicii alegerilor rămân canonici.

## Documentare și libertăți

- [Constantin Mănescu, *Bolnița Mănăstirii Hurezi*](https://biblioteca-digitala.ro/reviste/Acta-Moldaviae-Meridionalis/39_Acta-Moldaviae-Meridionalis_XXXIX_1_2018_098.pdf#page=4) și [pisania Hurezilor din 1696, transcrisă în BCMI](https://www.biblioteca-digitala.ro/reviste/Buletinul-Comisiunii-Monumentelor-Istorice/Buletinul-Comisiunii-Monumentelor-Istorice-1910-anul-III.pdf#page=80): încadrează instituția, nu prescriu îmbrăcămintea pacientei.
- [MNȚR, ie T123 din Vâlcea](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439): analogie târzie pentru pânza de in și marginile lucrate. Nu am mutat ornamentul, firul metalic sau croiul piesei în secolul al XVII-lea.
- Reperul 1650–1700 este unul de producție. Croiul exact al șalului, culorile, cărarea și aspectul cusăturii sunt ipoteze artistice, nu reconstituiri. Motivul florilor vine din scutecul deja canonic. Nicio imagine de patrimoniu în model.

## Probe în Godot 4.5.1

- `cast_house.py check vochita` și `preview vochita --software`: două modele importate; piese separate.
- Montaj înainte/după: față, trei sferturi, profil și spate pe actorul cu profilul real, fără modificarea rigului. Gest și siluetă: corp întreg, ridicarea fașei, privire către interlocutor și comparația în gri cu Iana.
- Bolnița în explorare și în dialog, alegerea 0 și alegerea 1: cadre din scena `court.beds`, înainte de rezolvarea `court.vochita`. Proba pornește de la intrarea în Târg, deschide întâlnirea cu H, închide cu Esc fără scriere, verifică cele două observații după răspunsul rostit, reluarea lor după încărcare și separarea de evenimentele de quest.
- `proba_joc.gd`: zero erori, inclusiv cheie, controlul pleoapelor/privirii, recuzită, perechile de voce și salvare. `portraits_test.gd`: 71 întâlniri, zero eșecuri. Testul de poveste pentru Târg: 46.656 combinații de traseu, zero eșecuri.

Pentru reproducere, copiază `proba_montata.gd` și `proba_joc.gd` în copia privată asamblată cu pachetul. Rulează `godot --path <copie> --script res://proba_joc.gd --headless`, cu XDG izolat. Pentru capturi, folosește afișajul dedicat, rendererul Compatibility și un director de ieșire existent după `--`; `proba_montata.gd` cere acel argument. Probele vizuale au folosit Mesa llvmpipe. Nu s-au audiat înregistrările, nu s-a parcurs fiecare cadru al animației și nu s-a importat în checkout-ul activ.
