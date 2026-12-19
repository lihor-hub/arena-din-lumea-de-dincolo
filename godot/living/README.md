# Munca de zi cu zi în Vale

- Lângă ulița judelui, doi săteni potrivesc surcelele și le lasă pe poliță. În dosul tarabelor, o vânzătoare îndreaptă sulurile de pânză înainte ca ajutorul ei să le ducă la lada de marfă. Aceeași tavă trece din mână în mână și se întoarce goală; marfa rămâne acolo. După o rundă, perechea se odihnește lângă banc, fără să tot care aceeași marfă în fața jucătorului.
- Sătenii sunt decor, nu apar în lista de personaje cu dialog și nu au coliziuni. Recuzita joasă și traseele de 1,5 m sunt plasate în afara drumului, a punctelor de misiune și a horei. Sătenii ridică privirea la apropiere și își termină pasul înainte să aștepte; reiau lucrul dacă drumul le e liber.
- Sărbătoarea, tăcerea și căutarea din **Trei clopote** lasă curțile fără lucrători, dar cu uneltele la locul lor. După deznodământ se redeschide târgul; satul rămâne liniștit în finalul de pomenire. O vizită începe în raza de 18 m și se încheie dincolo de 22 m. Pauza, interioarele, portretul, dialogul apropiat, vânătoarea și celelalte regiuni nu avansează lucrul. Nimic nu se scrie în salvare.

`yard.gd` interpretează faza din `Valley.set_task` și primește pozițiile eroului și camerei din `Valley._process`. `work.gd` folosește `Folk` și `Tailor.fit`, inclusiv încheieturile, tălpile și hainele Atelier. Prop-urile folosesc două forme primitive și o paletă partajate. Lucrătorii nu au callback de proces propriu: perechea trează se pozează împreună pentru predare, iar cea adormită nu e evaluată. Hora originală nu este modificată.

## Verificare

Într-o copie privată a `godot/`, fără `.godot`, cu directoare XDG private, pe Godot 4.5.1:

```sh
godot --headless --editor --import --path "$PROJECT"
godot --headless --path "$PROJECT" -s tests/living_test.gd
```

Pentru capturi reale, rulați același script în fereastră la `--resolution 1280x720`, cu `-- --captures "$OUT"` (`$OUT` trebuie să existe). Generează comparații din camera jocului și cadre apropiate ale fiecărui gest. `-- --timing "$OUT"` produce `timing.csv`: blocuri încălzite, în ordine alternativă, cu trecere activă, pauză și simulare în afara razei, în același cadru. `living_us` măsoară actualizarea curților pe CPU; `frame_us` include întregul cadru randat, nu doar curțile. Pentru măsurători folosiți un display privat și lock-ul GPU.

Probă la 1280×720, Forward+ pe Linux / Intel RPL-S, 360 cadre pe scenă și stare: actualizarea curților a luat **0,182–0,187 ms median activ**, **0,012 ms în afara razei** și **0,005 ms în pauză**. Mediana cadrului complet a fost 25,36/25,22 ms în sat și 20,32/19,99 ms la târg (activ/pauză). Este o probă locală cu cameră fixă, nu o garanție de FPS sau o măsurătoare pe Mac.

Dacă se mută tarabele sau se schimbă ulițele, rulați din nou verificările de degajare și cadrele din camera jocului. Testul verifică tălpile în mers drept; întoarcerile scurte folosesc pivotare, nu un planificator de pași.
