# Arena din Lumea de Dincolo — Podul de Piatră

Prototip 3D de duel în timp real: **Voinicul împotriva Zmeului cel Tânăr**. Un singur pod, un singur adversar. Proiectul e separat de jocul HTML și nu îi citește salvările.

## Pornire

- **Windows x86-64:** dezarhivează tot dosarul și pornește `Arena.exe`. Păstrează `Arena.pck` lângă executabil.
- **Linux x86-64:** dezarhivează, apoi rulează `chmod +x Arena` și `./Arena` din dosarul extras.
- **Din surse:** în Godot **4.5.1 stable**, ediția standard, importă `project.godot` din acest dosar. Așteaptă importul imaginii și apasă **F5**. Proiectul folosește GDScript și modul **Compatibility**. Nu are nevoie de extensii.
- **Web:** dezarhivează versiunea Web, rulează `python3 -m http.server 8000 --bind 127.0.0.1` în dosarul cu `index.html` și deschide `http://127.0.0.1:8000/`. Dă clic în joc pentru tastatură. Este necesar WebGL 2; deschiderea directă prin `file://` nu este suficientă. Exportul Web nu folosește fire de execuție suplimentare.

## Comenzi

| Tastă | Acțiune |
| --- | --- |
| A / D sau ← / → | Faci pași spre stânga sau spre dreapta. |
| J | Tăietură rapidă. O lovitură reușită ia un romb. |
| K | Lovitură grea de sus. Ia două romburi, dar te lasă descoperit mai mult timp. |
| L, ținută apăsată | Ridici sabia în gardă. Te poți mișca mai încet. |
| R | Reiei lupta după încheierea duelului. |

Duelul începe imediat. Pentru a încerca eschiva, așteaptă să se apropie zmeul. Când ridică sabia deasupra capului, ține **A** cam o treime de secundă. Lasă tăișul să treacă, apropie-te cu **D** și apasă **J** înainte să-și revină. Dacă rămâi pe loc fără gardă, aceeași lovitură îți poate încheia duelul.

## Ce este provizoriu

Ambele **modele sunt provizorii**: piese 3D originale articulate prin cod, fără schelet importat. Pozițiile mâinii, lamei și corpului sunt animate în GDScript, nu prin simularea fizică a armelor. Fundalul este o ilustrație SVG originală. Nu sunt incluse muzică, hartă, campanie, salvări sau magazin.

Simularea rulează la 120 de pași pe secundă. În faza activă, jocul verifică traseul lamei între pozițiile succesive față de sabia ridicată în gardă și segmentele corpului. O mișcare poate atinge adversarul o singură dată. Ambii luptători pot fi răniți în același pas. Zmeul își alege acțiunile după distanță, propriul ritm și starea sa, nu după tastele jucătorului.

## Verificare și export

Din dosarul proiectului, cu Godot 4.5.1 în `PATH`:

```sh
godot --headless --editor --import
godot --headless -s tests/duel_test.gd
```

Pentru export instalează șabloanele oficiale 4.5.1, apoi alege `Linux`, `Windows` sau `Web` din meniul de export. Pe Linux, de exemplu:

```sh
mkdir -p build/linux build/windows build/web
godot --headless --export-release Linux build/linux/Arena
godot --headless --export-release Windows build/windows/Arena.exe
godot --headless --export-release Web build/web/index.html
```

Versiunea Linux a fost jucată cu tastatura pe un ecran virtual. Exportul Web a fost rulat în Chromium cu WebGL 2; au fost verificate afișarea, garda și lovitura grea. Versiunea Windows a fost exportată, dar nu a fost rulată pe Windows.
