# Muchia oglinzilor

De la coborârea spre turnătorie, cărarea se desparte la bolniță și la pod. Bolnița se străbate prin tindă, pe lângă vatră, masă și cele șapte paturi; din dosul ei se intră în ocnă. Podul cu șipci roșii taie drumul. Cornul urmărește buza despicăturii, pe lângă belciug și momâia de pietre. Toate trei ies deasupra râpei, spre oglinda lui Luca, Piatra celor doi și prag.

- [`../world.gd`](../world.gd) păstrează etajul `ridge` și ancorele `glass.entry` ↔ `copper.glass`, `glass.beyond` ↔ `beyond.entry`. Planul are 17 repere de apropiere, dintre care nouă la începutul legendei.
- [`layout.gd`](layout.gd) ține amprentele care blochează mersul și camera. Primele patru sunt tăieturile de sub poteci; planul comun le colorează separat. Terenul circulabil rămâne la cota comună Y=0. Stâncile urcă, iar fundul râpei coboară sub ea; nu există cădere sau pantă simulată în deplasarea liberă.
- [`ridge.tscn`](ridge.tscn) montează decorul original în câteva suprafețe comune: stâncă și clădiri, lămpi, oglinzi, pâclă și pânză. Oglinzile arată siluete desenate și, la Luca, războiul de țesut; nu randează o a doua cameră. Pânza din dosul bolniței se mișcă mai puțin decât cea de pe corn. Vântul și pâcla din decor nu opresc mersul și nu lovesc eroul.
- `glass.hospice` aprinde lampa de la paturi, `glass.ascent=0/1` lasă funia sau urma de cretă, iar `glass.luca` lasă lumină lângă suveică. Decorul se reface din evenimentele existente, fără chei noi în salvare. Panourile și luptele rămân în modulele lor.

Într-o copie privată a proiectului, cu `XDG_DATA_HOME` izolat:

```sh
godot --headless --editor --import
for stil in 0 1 2; do
  godot --headless -s regions/glass/world/tests/ridge_test.gd -- '' "$stil"
done
# Opțional, cu un ecran de test: capturi din camera jocului și din plan.
godot --rendering-method gl_compatibility -s regions/glass/world/tests/ridge_test.gd -- /cale/absolută/capturi
```

Proba folosește mersul și camera jocului; verifică atingerea reperelor, fiecare trecere cu celelalte două barate, obstacolele și reluarea la ambele ancore. Încearcă harta, prim-planurile, orbita și revenirea camerei de lângă zid. Stările de poveste sunt pregătite pentru probe, nu parcurse ca de un jucător. Distanțele A* măsoară traseele, nu durata capitolului.
