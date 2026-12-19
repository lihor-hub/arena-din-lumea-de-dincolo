# Lucrările din Munții de Sticlă

| Eveniment | Loc potrivit pe `glass/ridge` | Rezultat durabil |
| --- | --- | --- |
| `glass.hospice` · inspect | `glass.infirmary` | `0`: lampa rămâne aprinsă și oblonul deschis. Cerdacul devine popas uscat în urcare, iar oblonul oglinzii lui Luca pornește deschis. |
| `glass.ascent` · inspect | `glass.bridge` | `0`: funie legată sub corn; `1`: ieșire marcată prin ocnă. Fiecare rută pregătește altă ramă a oglinzii lui Luca. |
| `glass.luca` · encounter existent | `glass.luca` | `0`: Luca a ieșit. Același ID și același sens ca în salvările vechi. Nu se acordă recompensă și nu se schimbă soarta lui Luca de după jurământ. |

`Campaign._open_bell_event` cheamă `Bells.REGIONS.glass.inspect.try_start(self,id)` înaintea vechii oglinzi. Hook-ul consultă locul, regiunea, disponibilitatea și numărul de răspunsuri. `glass.ascent` cere două `choices` în ordinea `EXIT_CHOICES`; celelalte două nu declară `choices`. Un registru vechi cu `glass.reflection` și fără `glass.ruxandra` păstrează vechea oglindă, fără planșele noi. Un Luca deja salvat nu se reia.

Totul intră în același registru, prin `Campaign._resolve_bell(id,answer)`. Interfața nu mută eroul prin geometria crestei; planșa urcării consemnează pe unde s-a asigurat trecerea. Nu introduce poziții intermediare, câmpuri de salvare sau o taxă. La **Esc** te întorci la locul interacțiunii. La reîncărcare te întorci la palier, ca în celelalte regiuni. Planșele nu cer asset-uri externe, ceas sau sunet.

- **Funia peste muchie.** Mișcă-te cu **WASD / săgeți** sau cu clic pe pasul vecin. Vezi costul și riscul înainte să calci, plus vântul de acum și cel care vine. **E** fixează funia la un inel sau îți redă răsuflarea. O alunecare te întoarce la ultimul loc sigur, nu la ecranul de moarte. La ramificație alegi cu **1–3** sau cu clic urma amintirii. Ruxandra îți arată un adăpost și cere un nod la piatră. Funia Vetei prinde mai bine vreme de un pas. **C** consemnează numai ieșirea la care ai ajuns.
- **Lumina din bolniță / Oglinda lui Luca.** Mută selecția cu **WASD / săgeți** și lucrează cu **Spațiu**, ori fă clic pe o ramă / pe un oblon. Raza plină a lămpii și raza întreruptă a geamului se mișcă pe planșă după fiecare gest. Când folosești **E**, ai nevoie de urmele corecte, nu de chipul fals. La final, **E** pecetluiește. **R** reia camera de acum, **H** arată un indiciu, **Esc** lasă lucrarea nepecetluită. În urcare, **R** reia poteca de la prag.

## Probe în copie privată

După importul Godot 4.5.1:

```sh
godot --headless -s regions/glass/interactions/tests/activity_test.gd
for ruta in 0 1 2; do
  godot --headless -s regions/glass/interactions/tests/journey_test.gd -- "$ruta"
done
```

Prima probă folosește planșele și taste/clic în viewport, fără campanie. A doua folosește `Fixture.prefix` pentru a porni cu un registru valid aflat la intrarea în Munți. Proba parcurge drumul regional normal, forțează un pas greșit, părăsește planșa și reîncarcă din slot, verifică alegerea din pâclă și rezolvă cele două ieșiri pe clase diferite și verifică un Luca vechi. Fișierul de salvare este dedicat acestei probe, nu unui slot de jucător. Timpii din probă sunt mișcare simulată, nu durată de joc uman.
