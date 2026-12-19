# Aspectul și expresia eroului

Capul Toma rămâne sub `Fighter.head`, orientat spre +X. `Outfit.dress` atașează automat expresiile și păstrează vopselele/finisajele Atelier. Actorii inamici, NPC-urile, corpul și prinderile armelor folosesc căile existente.

## Integrare în garderobă și salvare

Apelul repetabil de mai jos nu înlocuiește mesh-ul feței și nu modifică dicționarul. Apelează-l cu întregul aspect după `Outfit.dress`, inclusiv după încărcare sau la schimbarea portretului. Piesele alternative sunt deja importate și împart resursele de mesh; schimbarea este locală actorului. UI și salvarea trebuie să transmită câmpurile, nu să reimporte fișiere. `appearance.gd` oferă ID-urile și etichetele de opțiuni.

```gdscript
const Face = preload('res://expression.gd')
# După Outfit.dress(hero, data):
var motion := Face.customize(hero, data)
```

| Etichetă | Câmp opțional | ID-uri stabile (implicit primul) |
| --- | --- | --- |
| Chip | `face_shape` | `oval`, `lat`, `ascutit` |
| Tunsoare | `hair_shape` | `suvite`, `scurt`, `prins` |
| Barbă | `beard_shape` | `scurta`, `deasa`, `cioc`, `rasa` |
| Căciulă | `cap_visible` | `true`, `false` |

Câmpurile lipsă și ID-urile necunoscute revin la implicit. `hair` rămâne indexul culorii părului; `skin`, `coat`, `style`, `dyes` și inventarul nu se schimbă. UI-ul trebuie să scrie câmpurile direct în `Journey.data`; `Journey.save` serializează deja dicționarul întreg, fără schimbare de schemă. Verifică aceeași configurație în portret, explorare, vânătoare și duel de campanie. Căciula se poate purta cu orice tunsoare.

Pentru conversații, `motion.set_gaze(-1.0 … 1.0)` conduce privirea orizontal; `release_gaze()` revine la animația normală. `motion.set_speech(jaw, roundness, seal)` primește trei greutăți 0…1; închiderea buzelor reduce deschiderea mandibulei și barba urmează mandibula. Trimite `(0.0, 0.0, 0.0)` la final. Driverul nu citește și nu înlocuiește vocile, nu sincronizează automat foneme și nu rotește capul către interlocutor.

## Verificare în copie privată

Pornește din copia Godot fără `.godot`, cu directoare XDG independente. Păstrează și configurația sesiunii de afișare private. Testul expresiilor rulează headless; o rulare cu renderer verifică și vectorii exportați pe fiecare canal.

```sh
godot --headless --editor --import --path "$copie_privata"
godot --headless --path "$copie_privata" --script res://expression/test_expression.gd
godot --headless --path "$copie_privata" --script res://tests/skin_test.gd
# Pentru captură, rulează în sesiunea grafică de test.
godot --path "$copie_privata" --rendering-method forward_plus \
  --resolution 1280x720 --script res://hero_face/capture.gd -- "$director_capturi"
```

Pentru comparație folosește `gl_compatibility` cu un director separat. Cadrele `detail_day`, `valley_*`, `portrait_*` și `duel_*_ready` reproduc camerele din `art/atelier/hero-direction.md`. `blink_*` și `viseme_*` reprezintă pași simulați ai expresiei, nu măsurători la 60 fps. Exportul păstrează mesh-ul unic și sloturile originale de material; piesele implicite ascunse se retrag în interiorul craniului prin morph și încă ocupă geometrie. Nu există un LOD nou sau probă pe Mac fizic.
