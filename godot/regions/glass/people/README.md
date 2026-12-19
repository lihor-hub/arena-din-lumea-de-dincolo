# Oamenii din Munții de Sticlă

Ruxandra verifică luciul cu o oglindă de mână și lasă semn pentru coborâre. Dobra usucă și întinde feșele. După salvarea de pe poliță trece de lângă vatră la paturi, iar Gavril îi ia locul ca să verifice nodul pe care-l va lăsa la belciug. Nistor ascultă vântul lângă gura ocnei, apoi iese pe partea cealaltă după ce se eliberează troliul.

Luca urcă palma în dreptul sticlei. După ieșire cercetează o balama și păstrează răspunsul de la turnătorie. Ilinca își ține foile aproape și își schimbă vorba după relația din vale și soarta copiilor din târg. Petru păzește streașina și-și amintește de Mihai. În capitolul extins, Costea așteaptă la oglindă, apoi la prag; mărturia lui păstrează ispășirea sau chezășia din Târg. Fârtatul măsoară cu firul cu plumb. Nefârtatul ține tăblița cu două mâini. Fiecare își spune partea înaintea răspunsului jucătorului.

Distribuția folosește punctele din `world.gd` și citește registrul deja salvat.

- `cast(data)` întoarce `speaker: [folk_id, site_id, Vector3]`. Numele din stânga este și numele folosit la prim-plan.
- `create_actor(speaker, data)` întoarce un actor croit, cu articulațiile Folk și fără părinte. Întoarce `null` pentru nume necunoscute. Montarea se face din `RegionSpace.restore`.
- `page("glass.brothers", data)` întoarce pagina pentru capitolul vechi și două pagini `lead_in`, câte una pentru fiecare frate; capitolul extins folosește textul din `story/scenes.gd`.
- `ambient_page(site, data)` întoarce o pagină repetabilă sau un dicționar gol. Campania trebuie să dea prioritate activităților și pragurilor. Ascultarea localnicilor nu scrie în registru.
- După `glass.pass_guard`, Dobra merge la paturi și Gavril la vatră. Pe ruta `glass.mine_guard` localnicii îl aduc pe Gavril, iar Nistor merge la tablă. Luca își schimbă postura după salvare; Costea pleacă de la oglindă după `glass.costea`. Valorile de la `glass.brothers` păstrează foile (0) sau plecarea fraților (1).

Recuzita rigidă are originea în priza mâinii drepte. Pentru fașă, funie, tăbliță și dosar, `actor.gd` așază și palma liberă în timpul lucrului. Proporțiile, cotul, încheietura, genunchiul, tălpile și expresiile folosesc articulațiile existente. Materialele recuzitei sunt opace, fără texturi exterioare. Arcul și tolba lui Petru păstrează modelul lui din codru.

Refacerea celor nouă modele cu Blender 4.5 / bpy se face din rădăcina depozitului.

```sh
python art/glass/people/tools.py
```

După importul într-o copie privată, cu `XDG_DATA_HOME` separat de salvările jucătorilor, rulează proba din rădăcina copiei.

```sh
godot --headless -s regions/glass/people/test_people.gd
godot --headless -s regions/glass/people/test_people.gd -- --factory
```

Proba de bază verifică articulațiile, expresiile, tălpile, recuzita, materialele, traseele până la stații, prim-planurile, subtitrările și distribuția după alegeri. Opțiunea `--factory` cere ca `RegionSpace` și `Campaign` să folosească fabrica și dialogul repetabil din Munți și parcurge interacțiunea **E** pentru toate cele trei meșteșuguri.
