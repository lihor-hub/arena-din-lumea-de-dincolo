# Fierarul Manea

> **Notă de arhivă (21.12.2026).** Fișierele locale citate aici la predare nu au fost păstrate odată cu sursele, așa că trimiterile spre ele au fost scoase; restul textului rămâne cel predat. Nepăstrate: `preview.png`, `montaj.png`, `vale-urmare.png`, `interior-urmare.png`. `tools/cast_house.py preview <cheie>` face o randare nouă, nu imaginea originală. Vezi [PROVENANCE.md](../../PROVENANCE.md).

Cheia este `manea`. În fierărie apare ca **Fierarul Manea**. În Vale, după deschiderea poveștii clopotelor, e **Manea**. Are atelier, unelte, clienți și ucenic. Venitul, rangul juridic, apartenența la o breaslă și vârsta exactă rămân necunoscute. Chipul sugerează un adult trecut de prima tinerețe, în acord cu mâna obosită din întâlnire. [Întâlnirea canonică](../../../../godot/atelier/portraits/valley.gd) · [Fișa istorică](../../history/manea.md)

## Formă și port

Părul pieptănat într-o parte, creștetul ușor deplasat și firele cărunte de la tâmple schimbă conturul capului. Urechile au relief discret. Arcadele, ochii, obrajii, buzele și barba articulată folosesc în continuare rigul canonic.

Baveta are o foaie lată de piele groasă, cu marginea îndoită și tighel des, un buzunar cu gura răsfrântă și o întăritură cusută pe prinderea din stânga imaginii. Uzura e concentrată unde se apleacă peste fier și unde atinge buzunarul. Inul suflecat, cizmele și chimirul din rig susțin portul de lucru la vatră și în curtea atelierului. Contrastul față de șorțul de talie al lui Luca vine din baveta lungă și din ridicarea ciocanului. În preajma Sânzienelor, Manea își primește vizitatorii tot la lucru. Iarna din replică e un termen pe care meșterul și-l dă. Montajul acoperă formele `vale` și `interior` prin stratul `folk`.

Reperul de croi e Muntenia subcarpatică, aproximativ 1650–1700, în geografia și cronologia fictivă a Văii. Scenele atelierelor din Făgăraș și Agnita și portretul zidarului din Băjești susțin diferențierea meșterilor prin lucru și recuzită. Datele, locurile și meseriile lor limitează inferențele despre fierarul Văii. Cămașa ASTRA 232 P arată asamblarea din foi, clini și broaște, cu tivuri la mânecă și poale. Este un reper târziu din Fântâna-Hoghiz. Baveta, prinderea cârpită și patina lemnului sunt libertăți de atelier. [Revista muzeelor și monumentelor 9–10/1979, p. 112 din PDF](https://biblioteca-digitala.ro/reviste/revista-muzeelor-si-monumentelor-muzee/revista-muzeelor-si-monumentelor-muzee-09-10-1979.pdf#page=112) · [Fișa ASTRA 232 P](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)

## Întâlnirea jucabilă

Lemnul ciocanului e profilat de-a lungul prizei și mai lustruit sub palmă. Manea încă vrea să lucreze, deși mâna îl lasă la lovitura mică. Alegerea 0 îl face să predea lovitura și să lase semnul pentru ucenic. Alegerea 1 îl lasă să-și adapteze unealta și ritmul. Bucata scurtată rămâne lângă nicovală. Urmările mute apar după replica originală și reapar la revenirea din salvare. Noua observație folosește doar „ucenic”, conform textului existent. Jocul păstrează o singură alegere pe `personal_encounters.manea`, inclusiv pe alias. Contractul montează GLB-uri statice, iar scurtarea cozii și semnul alb sunt consemnate în text.

## Probe

- Godot 4.5.1 a importat cele trei GLB-uri. Testul atelierului a acceptat geometria și textele, inclusiv în aceeași probă cu mostra clopotarului. Piese separate
- Montaj cu Folk și Tailor înainte și după, de sus în jos. De la stânga se văd fața, trei sferturi, profilul, postura de lucru, baveta și priza. Montaj
- În copia jocului, `manea_test` a trecut cu 0 erori. Am verificat intrarea cu H și clic, ieșirea cu Esc, ambele urmări, revenirea din fișier, numele din Vale și din interior, articulațiile, clipitul, cele șase canale de expresie și prinderea ciocanului pe durata gestului. `portraits_test` a trecut 71 de întâlniri, cu 0 erori.
- În cadrele din joc, alegerea 0 se vede în Vale după activarea clopotelor, iar alegerea 1 în fierărie înainte de clopote. Am capturat aceste cadre înainte de a prelungi stratul de lemn peste restul cozii. Montajul neutru arată piesa finală. Vale, alegerea 0 · Interior, alegerea 1
- Cele trei replici personale canonice figurează în exportul de voci, însă lipsesc din banca audio a instantaneului. Verificarea lor a fost textuală. Comparația vizuală directă a fost cu Luca. Pentru Șerban, Toma, Iovan și Nistor am consultat gesturile și recuzita din surse. Probele grafice au folosit Godot Compatibility.

`model.py` regenerează cele trei fișiere cu Python și modulul Blender `bpy`. Pentru reprobare, copiază `manea_test.gd` și `montaj.gd` în proiectul privat asamblat și rulează-le ca scripturi SceneTree. Pentru montaj, transmite calea PNG de ieșire. Pentru test, transmite un dosar de ieșire existent numai când rulezi cu randare și dorești cadrele celor două urmări.
