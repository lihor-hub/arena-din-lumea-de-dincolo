# Contractul Casei distribuției

Cheia din [canon/roles.json](canon/roles.json) este unitatea de autorat. Același autor predă forma și povestea pentru toate ipostazele identității. Citește [direcția comună](canon/director.md), [ghidul istoric](history/guide.md) și fișa `history/<cheie>.md`. Anii 1650–1700 sunt un reper pentru croi și rang. Cronologia și identitățile rămân cele ale jocului.

## Predarea autorului

Scrie numai în `roles/<cheie>/`, sub 12 MiB în total. Predă `role.json`, modele GLB originale și o notă scurtă cu sursa de inspirație, alegerile de design, probele și ipostazele verificate. Poți include sursa Blender și randări în același buget. Lucrează local, cu română și diacritice. Materialul de referință rămâne documentar. În cazul copiilor, păstrează rigul, proporțiile, opacitatea straturilor, cadrajul și comportamentul lor canonic.

Exemplu de dosar pentru Bătrânul clopotar. Mostra are geometria petecului, a cusăturii și a întăriturii de pe umăr. Încearc-o înainte să pregătești propriul pachet.

```json
{
  "schema": 1,
  "id": "clopotar_vale",
  "story": {
    "title": "Petecul prins cu ață răsucită",
    "after": [
      "Pe laviță rămân două fire de pâslă.",
      "Bătrânul își ține căciula cu petecul în palmă."
    ]
  },
  "visual": {"vale": {"head": "petec.glb", "torso": "umara.glb"}}
}
```

- `story.title` schimbă indiciul din portret. `story.after` adaugă câte o observație mută după răspunsul original și eventualul ecou. Ordinea este alegerea 0, apoi 1. Câmpurile sunt opționale individual, cu cel puțin unul prezent. Limitele sunt 58 de caractere pentru titlu și 180 pentru o observație, pe un singur rând NFC. Scrie o consecință concretă în cadru. Numele, cuvintele rostite, vocile, indicii răspunsurilor, callbackurile și cheia din salvare rămân canonice.
- `visual` cere cel puțin o plasă nouă de modelator, cu formă lizibilă. Fiecare îmbinare citește un GLB 2.0 static cu materiale și imagini încorporate. Exportă numai geometriile piesei, cu transformările față de originea articulației. Folosește metri și Y în sus în Godot. În Blender, pentru poziția Godot `(x,y,z)`, folosește `(x,-z,y)` la export glTF cu +Y Up. Numele GLB sunt locale, cu litere mici ASCII, cifre, cratimă sau subliniere.
- Folosește `routes CHEIE` pentru formele și articulațiile cablate. `folk` este stratul implicit pe acel actor în toate scenele sale; o piesă de același socket în `vale`, `interior`, `court`, `copper`, `glass` sau `beyond` are prioritate. Stilul și culorile de bază aparțin rigului. Materialele noi vin din GLB. Croiește glugă, profil de obraz, păr, panouri de fustă ori alt detaliu lângă corpul existent. Lasă libere ochii, pleoapele, gura, priza uneltei și tălpile. `head` pentru Folk privește spre +Z, centrul ochilor este la aproximativ Y .13 și Z .11. Sufixele `_l` și `_r` corespund indicilor 0 și 1 ai perechii.
- Adversarii folosesc `duel` sau forma regională `*_bout` și articulațiile Fighter. Capul Fighter privește spre +X în spațiul local, iar pivotul este deasupra pieptului. Păstrează corpul, animația, priza și volumul de lovire. Pentru o urmă, `trace.ground` montează un obiect diegetic cu originea la ancoră. Aceeași stare care deschide oferta condiționează obiectul. Glasul Apei Umbrelor are doar această formă. Trupul și urma unui zmeu se predau separat sub cheia lui.
- Pentru forme mai mari, împarte costumul pe îmbinări care se mișcă deja. Verifică dacă piesele rămân în loc când se schimbă privirea și postura. Arhitectura montează straturi de randare. Geometria originală, shaderul, nuanțarea existentă, animația feței și sistemul de vorbire își păstrează propriile resurse. O înlocuire a skinului sau a blend-shapes ar necesita o integrare regizorală separată.

## Verificare fără importul jocului

Din rădăcina atelierului:

```sh
python3 tools/cast_house.py routes clopotar_vale
python3 tools/cast_house.py check clopotar_vale
python3 tools/cast_house.py preview clopotar_vale
# Pentru randare Mesa pe CPU când GPU-ul este ocupat:
python3 tools/cast_house.py preview clopotar_vale --software
```

`check` verifică dosarul, rutele canonice, dimensiunea, textul, integritatea GLB și triunghiurile importate în Godot. `preview` produce `preview.png` în dosarul pachetului, dacă numele e liber. Vederea prezintă piesele separat, normalizate pentru citire. Proporția pe actor, ocluzia, silueta, contactele și mișcarea cer o probă montată. Ambele comenzi creează câte un proiect mic temporar și îl curăță la ieșire. Randarea folosește afișajul dedicat. Modul accelerat ia lacătul GPU; `--software` rulează cu Mesa llvmpipe pe CPU. `CAST_GODOT`, `CAST_DISPLAY`, `CAST_XAUTHORITY` și `CAST_GPU_LOCK` permit mutarea atelierului pe o altă mașină.

## Asamblare și probă de joc

Instantaneul privat `src/`, comanda `assemble` și mostrele din predarea inițială nu mai fac parte din atelier. [`tools/build.py`](tools/build.py) reconstruiește catalogul din `roles/` direct în `godot/atelier/cast_house/`, cu încărcare la cerere (fără `preload`). Pașii, intrările și verificările sunt descrise în [README.md](README.md). Rezultatele probelor fiecărui autor rămân în nota din dosarul rolului.
