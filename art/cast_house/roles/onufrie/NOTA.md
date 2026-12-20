# Pustnicul Onufrie

Onufrie locuiește la chilia de munte din Vale. În *Fagul despicat* transmite o poveste auzită de la cel dinaintea lui. În întâlnirea personală vrea ca un rătăcit să găsească pragul fără să vadă lumina din odaie. Rangul clerical, averea și vârsta exactă rămân neprecizate. Am păstrat statura, barba căruntă, crucea și salutul cumpănit ale actorului `hermit`. Sava folosește aceeași bază de rig în Târg, cu identitate și port proprii. Rolul este documentat în `valley.gd`, `folk.gd`, `visage.gd`, `tailor.gd`, `mountain_tale.gd` și `atelier/portraits/valley.gd`.

## Croi și portret

Gluga de postav acoperă ceafa și tâmplele. Cusătura din creștet unește cele două foi, iar tivul întors are șase puncte de întărire lângă tâmplă. Forma urmează obrajii și lasă nasul în profil. Perciunii cărunți au lungimi ușor diferite, iar șuvițele sub bărbie prelungesc asimetric vârful bărbii. Plasele noi se prind pe cap și pe trunchi, peste obrazul sculptat și haina de lână cu cordon. Ochii, gura, nuanțarea rigului, încheieturile și încălțările rămân cele din joc.

Ținuta e cea de la chilie, pe potecă de munte. Lâna deasă are rost în vânt și în iarna amintită de Onufrie. Postavul tocit la deschidere și pânza peticită arată întreținerea obiectelor de uz, cu o cusătură sobră potrivită retragerii lui. Săculețul cusut pe dos e prins sus pe piept, lângă cruce, cu gură întoarsă și șnur de cânepă. Trei pietricele se văd în portret. Croiul glugii, tivul, săculețul și perciunii sunt alegeri artistice pentru lumea jocului.

- Context subcarpatic și reper muntean de sfârșit de secol XVII. Ansamblul Hurezi documentează cadrul monahal al epocii. [INP, Mănăstirea Horezu](https://www.patrimoniu.ro/ro/profiles/manastirea-horezu)
- Epitrahilul de la Bistrița, 1520–1521, documentează materiale și lucru de altar. El fixează diferența de funcție față de haina de zi a pustnicului. [Inventarul MNAR, p. 5](https://clasate.cimec.ro/omc/OMC-2532-2003-02-25.PDF#page=5)
- Cămașa ASTRA 232 P documentează îmbinarea manuală a foilor, clinii și tivul la o piesă mult mai târzie. Am folosit analogia constructivă pentru foi și margini cusute. [INP, fișa de clasare ASTRA](https://clasate.cimec.ro/Detaliu.asp?k=A68C3A164A0143C7A8A29AC8B8F2409F)

## Întâlnire

`role.json` pune săculețul în indiciul de portret. Alegerea 0 păstrează șirul până la prag. Onufrie caută încă o piatră pentru golul de la cot și își închide ușa când lumina cade pe șir. Alegerea 1 lasă piatra la cot și poteca deschisă trecătorilor. Săculețul rămâne greu, iar urmele merg pe ambele direcții. Consecințele se citesc în observația mută de după răspuns și reapar la revenire prin cheia existentă `personal_encounters.onufrie`. Pietrele mișcate și urmele după alegere apar în text. Scena 3D păstrează chilia, poteca și inventarul existente.

## Probe

- Blender 4.5.3 LTS a exportat cele două GLB-uri din `modele.py`. Godot 4.5.1 a trecut validarea pachetului și importul în copia privată.
- `proba_onufrie.gd` a trecut montajul prin scena normală, proximitatea, ieșirea cu Esc, ambele alegeri pe tastatură și buton, salvarea veche și valoarea greșită, revenirea cu răspunsul salvat și canalele de expresie. `mountain_test` a trecut ambele trasee din *Fagul despicat*. `portraits_test` a trecut 71 de întâlniri.
- `montaj.png` arată frontal, trei sferturi și profil, baza sus și pachetul montat jos. `chilie-explorare.png` arată distanța de joc. `chilie-portret-baza.png` și `chilie-portret.png` arată același cadru de dialog înainte și după montaj. `alegerea-0.png` și `alegerea-1.png` arată consecințele în joc. Cadrele provin din Godot 4.5.1, cu randare Compatibility în copia privată.
- Banca din instantaneul atelierului conține replica din *Fagul despicat* și are trei intrări personale lipsă. Rezultatul cu banca din checkout este în `validare.txt`. Audiția și o probă video integrală a gesturilor rămân de revizuit la integrare.
