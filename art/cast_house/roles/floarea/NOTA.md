# Floarea — Nodul de lângă tiv

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `montaj.png`, `detaliu.png`, `contrast.png`, `prispa-intrebare.png`, `prispa-alegerea-0.png`, `prispa-alegerea-1.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Floarea este torcătoarea de pe prispa din satul uitat, la `beyond.spindle`, și sora Tudosiei, femeia cu fusul din Târg. Clopotul a luat-o cu 28 de ani în urmă. Canonul nu îi fixează vârsta, averea sau rangul juridic. Statura, aplecarea și părul cărunt din profil susțin imaginea unei femei mature, deprinse cu lucrul de gospodărie. Torcătoarea își pregătește firul pentru iarna care aici nu vine. Pânza simplă, ușor de descheiat și de spălat, și lâna de șorț țin de o zi de lucru pe prispă. Reparația arată ce alege să păstreze dintr-o haină folosită. Surse de joc: `regions/beyond/{people/profiles.gd,story/canon.gd,story/scenes.gd}` și `atelier/portraits/{regions,encounters}.gd`.

Basmaua cenușie coboară oblic pe lângă maxilar, cu o margine întoarsă și un capăt prins la ceafă. Șuvițele cărunte urmează o cărare deplasată. Relieful discret al mandibulei întărește conturul lateral al feței; plasa nouă se pierde la margini ca să lase obrajii, ochii și gura să lucreze pe rigul existent. Un panou de pânză cu tiv la gât acoperă pieptul. Manșetele se mișcă odată cu antebrațele, deasupra încheieturii; șorțul are foi cu greutate, o vargă ștearsă și un petic tivit în colțul de care se apucă la ridicare. Banda de tiv și felul reparației trimit la aceeași deprindere de gospodărie ca portul Tudosiei, cu semne proprii fiecărei surori. Mâinile Floarei rămân libere în gestul canonic. Motivația se vede în mostra de pe pieptar, unde firul are un nod aproape de margine, cu un capăt mai lung.

### Alegerile de la prispă

- **„Leagă firul de marginea pânzei”** folosește un semn pe care Tudosia îl putea pipăi după apus. Floarea caută nodul cu degetul și lasă marginea la vedere.
- **„Lasă capătul liber sub nod”** îi încredințează Tudosiei următoarea folosire a firului. Floarea împăturește pânza cu firul lung afară, pregătit de apucat.

Cele două observații mute apar după replica originală și ecoul Tudosiei, când ecoul este disponibil. La revedere apare observația alegerii memorate de `personal_encounters.floarea`. Titlul și observațiile sunt singurele adaosuri de text. Modelul static arată mostra dinaintea gestului. Jocul redă urmările în text, fără schimb de plasă. Nodul rămâne un semn de recunoaștere între surori. Trimiterea pentru tivul fetei de la război, firul de la scrisoare și rolul lui Lazăr rămân în questurile lor.

### Izvoare și libertăți

- Ia T123 din Vâlcea, de la sfârșitul secolului XIX, documentează pânza de in și bentițele cu închidere din fire răsucite. În costum am folosit prinderea simplă și marginea strânsă la mânecă. [MNȚR / INP, ia T123](https://clasate.cimec.ro/Detaliu.asp?k=FD1BE68E2BED4D32A209677DF73B8439&tit=)
- Catrința 19443, din primul sfert al sec. XX, justifică analogia panoului de lână, tivului și prinderii la talie. Piesa jocului are o singură vargă discretă și o reparație utilitară, desenată pentru personaj. [Muzeul Satului / INP, catrința 19443](https://clasate.cimec.ro/Detaliu.asp?k=fb993da934e5462bb6276c3f00d77fc8&tit=catrinta)
- Fusul din Zlatna este o mărturie târzie pentru forma simplă și urmele firelor pe unealta de lucru. Nodul, răsucirea și mostra Floarei sunt modelate după dialogul jocului. Modelul respectă profilul cu mâna liberă. [INP, fusul 19354](https://clasate.cimec.ro/Detaliu.asp?k=4ED4701BF369455FAE2FA27CFA02813D&tit=fus-de-tors--anonim)

Ghidul atelierului propune Subcarpații Munteniei și Olteniei și cca 1650–1700 ca repere de proiectare. Izvoarele de port sunt mult mai târzii. Încrederea în statutul și gesturile din canon este ridicată; datarea croiului exact, felul de a prinde basmaua și întrebuințarea mostrei la piept sunt interpretări. Nicio imagine de patrimoniu în fișiere. Proporțiile individuale, peticul și nodul sunt geometrie originală.

### Predare și probe

`role.json` montează patru GLB-uri pe cinci articulații ale actorului din Tărâm. `modelare.py` le regenerează cu Python și modulul `bpy`. Într-o copie privată de joc cu pachetul montat, copiază `proba.gd` ca `tests/floarea_test.gd` și `montaj.gd` ca `tests/floarea_montaj.gd`. Proba pornește dintr-o salvare validă fără portrete. Montajul primește fișierul PNG de ieșire după `--` și, opțional, modul `contrast` sau `detaliu`.

- Godot 4.5.1 a importat toate cele patru GLB-uri cu `cast_house.py check floarea`. Proba Floarei a trecut în mod headless și în Compatibility, cu tastatură și clic, ieșire fără scriere, cele două replici originale, cele două ecouri, salvare și revedere. A verificat și canalele de expresie, transmiterea clipitului și a privirii, priza liberă și atașarea hainelor.
- `portraits_test` a trecut 71 de întâlniri. `test_motion` a trecut verificările de mișcare și contact ale jocului. `walk_test -- 0` a parcurs 29 de evenimente și 652 de verificări fără eșec, inclusiv întâlnirea de quest cu Floarea și întoarcerea din Tărâm. Aceste trei suite au rulat înainte de ultima ajustare a manșetelor; validarea GLB și proba jucabilă cu capturi au fost repetate pe predare.
- Montaj neutru, înainte sus și după jos. Față, trei sferturi, profil și siluetă la scară comună. Detaliu, legătura, țesătura și încheietura în două faze ale gestului. Firul este îngroșat față de firul uzual pentru a rămâne lizibil în camera jocului.
- Contrast, de la stânga Dochia, Tudora, Tudosia, Floarea și Tecla. Tudosia poartă pachetul ei de atelier în această fotografie comparativă. Sanda are ofertă la urmă, fără corp distinct în distribuție.
- La prispa din joc, în lumina satului uitat: întrebarea, alegerea 0, alegerea 1. Randările Compatibility au fost revizuite pentru lizibilitate și suprapuneri în pozițiile fotografiate. Disponibilitatea perechilor de voce a fost verificată în catalog, iar probele au rulat cu sunetul oprit. Audiția, toate unghiurile în mișcare și exportul final rămân de verificat.
