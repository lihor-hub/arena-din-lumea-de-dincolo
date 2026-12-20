# Zmeul cel Tânăr · `zmeu_tanar`

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.jpg`, `contrast.jpg`, `duel.jpg`, `pod.jpg`, `raspuns.jpg`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

**Predare pentru integrare:** `role.json`, trei GLB 2.0 originale, [generatorul Blender 4.5](modele.py), [proba montată](proba.gd) și capturi. Nu înlocuiește modelul canonic și nu adaugă cod jocului.

## Identitate, chip, port

Zmeul cel Tânăr ține Podul de Piatră și îl ține pe Luca înainte de eliberare (`tale.gd`, `duel.gd`: adversarul 0). După duel rămâne oferta la urmă, nu un actor nou (`atelier/portraits/encounters.gd`, `q >= 2`). Coiful ferecat, eșarfa, dubletul și sabia vin din Fighter; nu dovedesc rang nobiliar sau sărăcie. Șoimu e nepotul Zmeului cel Bătrân în Tărâm; codul citit nu-i atribuie Tânărului acea rudenie. Nu i-am dat titlu, stemă, breaslă sau vârstă în ani.

- **`duel.head` · `falca.glb` (240 triunghiuri):** două lame de corn pe ramul fălcii, mai înguste spre gură, și un pieptene scurt, pieptănat înapoi, din solzi de ceafă. Un vârf e mai scurt pe o parte. Profilul animal rămâne suplu, cu privirea și colții originali liberi. Coiful cu coarne nu e țesut viu și rămâne cel existent. Nu am adăugat păr uman ori o a doua mască.
- **`duel.chest` · `pieptar.glb` (5.392 triunghiuri):** strat scurt de lucru peste dublet, din doi clini petrecuți. Dos de in la muchia liberă, tiv îndoit, trei cheotori și nasturi mici de corn, petec de frecare cusut la coaste. Pânza deasă ține vântul umed de pe pod fără poale libere în gardă. E port de pază la pod în jurul Sânzienelor, nu straie de horă, port de iarnă sau uniformă de străjer. Stofa e întreținută și peticită local, nu zdrențuită; nu spune cât pământ ori bani are.
- **`trace.ground` · `solz_la_pod.glb` (476 triunghiuri):** bucata de lemn de bătaie, două scoabe, două urme lustruite și un solz cu două jumătăți zimțate. Lemnul e prins pe coronamentul de piatră: justifică de ce degetele bat în lemn, deși podul e de piatră. Ancora rămâne în axul podului; geometria merge până la parapetul existent, fără coliziune și fără a muta oferta.

Croiul face o analogie funcțională cu suprapunerea foilor, închiderile și reparația descrise în [ghidul atelierului](../../history/guide.md) și [fișa rolului](../../history/zmeu_tanar.md). Reperul 1650–1700 este unul de producție; exemplele târzii de croi nu datează pieptarul unei ființe fabuloase. *Prâslea* (Ispirescu, ediția 1882) și Pamfile (1916), citate în fișă, documentează motivul zmeului, nu anatomia, costumul sau filiația acestuia. Solzii de corn, lemnul de bătaie și combinația de echipament sunt libertăți ale ficțiunii. Geometria, materialele și observațiile sunt originale; nu există materiale muzeale, imagini sau scanări importate.

## Aceeași poveste, urme diferite

Solzul din `atelier/portraits/valley.gd` rămâne indiciul. Zmeul strigă ca să nu se simtă singur, dar ar vrea un salut fără a umple podul cu ecoul. Cele două bătăi lasă un loc pipăibil, pe care îl poate găsi și următorul trecător. Salutul pe nume primește un singur răspuns peste apă, apoi lasă loc râului. Sunt observații mute după replicile originale; nu sunt o a doua poveste despre Luca și nu animă sau mută urma. Alegerea se ține minte sub cheia existentă și nu schimbă deznodământul luptei, questul ori economia.

## Dovezi și limite

- Godot **4.5.1**: `cast_house.py check zmeu_tanar` (3/3), proba-mostră `clopotar_vale` (2/2), previzualizare normalizată pe Mesa. Probă în copia privată a jocului: `proba.gd` **0 erori**, `portraits_test` **71 întâlniri, 0 erori**. Pragul `q=1/2`, o singură ofertă fără actor, Esc fără scriere, ambele opțiuni cu observația corectă și recitire din salvare. Testul compară contactele și priza în gardă, avânt și tăietură, montează peste chip/eșarfă și exclude transferul pieselor la Strigoi.
- Montaj înainte/după în lumină neutră, contrast cu Zmeul cel Bătrân, duel în lumina arenei, urma în vale și observația alegerii 0, din Godot pe Mesa. Valea e montată pentru probă la `q=3`; capturile de detaliu folosesc o cameră apropiată, nu schimbă camera jocului.
- Replicile și variantele sunt identice în instantaneu și în checkout-ul citit. Indexul de voci din checkout conține cheile celor trei replici personale; instantaneul de atelier nu le conține. Nu am audiat replicile și nu am schimbat resursele audio. Straturile nu ating ochii, animația sau materialele existente; nu introduc clipit nou pe Fighter. Nu am parcurs duelul complet cu intrare umană și nu am verificat toate cadrele de animație sau un export final. Proba vizuală de contrast e cu Bătrânul, nu cu Șoimu ori Balaurul.
