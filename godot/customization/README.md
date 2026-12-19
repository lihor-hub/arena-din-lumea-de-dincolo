# Creatorul și garderoba

„Creează-ți eroul” permite alegerea numelui și a meșteșugului, apoi a chipului,
tenului, tunsorii, culorii părului, bărbii, căciulii, mantiei și vopselei.
„Echipament → Garderobă” editează aspectul eroului din locul de salvare
curent. Săgețile de lângă fiecare opțiune o schimbă imediat pe manechin.
Trage direct pe portret pentru rotire, folosește rotița pentru zoom sau
butoanele de sub portret. „Chip” și „Ținută” schimbă încadrarea.

Garderoba lucrează pe o copie până la „Salvează aspectul”. „Renunță” și Esc
aruncă previzualizarea. După o eroare de scriere, aspectul aplicat și datele
de joc revin la starea anterioară, iar copia din garderobă rămâne editabilă.
Vopselele câștigate în poveste apar doar dacă locul de salvare le-a deblocat.

`Outfit.dress` este punctul comun pentru țesături, echipament și
`Face.customize`. Câmpurile vechi `hair`, `skin` și `coat` rămân indecși.
`face_shape`, `hair_shape` și `beard_shape` folosesc ID-urile din
`hero_face/appearance.gd`. `cap_visible` și `mantle_visible` sunt opționale,
cu valoarea implicită `true`. Un ID necunoscut folosește aspectul implicit
la afișare și rămâne în salvare până când jucătorul alege altceva.
`Journey.save_appearance` acceptă numai cheile cosmetice și verifică
deblocarea vopselei. Mantia păstrează croiala pentru tolba Arcașului.

## Surse tehnice

- [Godot 4.5 SubViewport](https://docs.godotengine.org/en/4.5/classes/class_subviewport.html)
  documentează randarea separată într-un `ViewportTexture`. Garderoba îl
  afișează într-un `TextureRect` și tratează inputul în interfața principală.
- [Godot 4.5 Viewport](https://docs.godotengine.org/en/4.5/classes/class_viewport.html)
  documentează `world_3d` și fundalul transparent. Manechinul are lumini și
  cameră proprii, iar decorul interfeței se vede prin zonele transparente.
- [InputEventMagnifyGesture](https://docs.godotengine.org/en/4.5/classes/class_inputeventmagnifygesture.html)
  și [InputEventPanGesture](https://docs.godotengine.org/en/4.5/classes/class_inputeventpangesture.html)
  documentează factorul de mărire și deplasarea. Gesturile primite pe portret
  ajustează aceeași distanță ca rotița. Butoanele de zoom rămân disponibile.

## Reproducerea verificărilor

Rulează în copia privată a directorului `godot` fără `.godot`, cu directoare
XDG dedicate. Testul creează trei locuri de probă în `user://customization-test`.

```sh
godot --headless --editor --import --path "$copie_privata"
godot --headless --path "$copie_privata" --script res://tests/customization_test.gd
# Pentru captură, rulează în sesiunea grafică de test.
godot --path "$copie_privata" --rendering-method gl_compatibility \
  --resolution 1280x720 --script res://tests/customization_test.gd -- "$capturi"
```

Repetă la 960×540 pentru verificarea interfeței micșorate. Testul trimite
evenimente mouse către fereastra Godot și verifică aspectul la încărcare,
în garderobă, în vale, în interior, în dialog, la sabie și în duel cu arc.
Gestul de apropiere este sintetic. Trackpadul și Retina trebuie verificate
pe un Mac fizic.
