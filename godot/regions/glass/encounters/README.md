# Luptele din Munții de Sticlă

| ID | Cheia arenei | Luptă | Manevră |
| --- | --- | --- | --- |
| `glass.pass_guard` | `pass` | O umbră parează, cealaltă caută flancul. Își iau pe rând avântul. | Ridici frânghia de la poliță și o duci la belciug. |
| `glass.mine_guard` | `mine` | Urma cu ciocan își fixează direcția înaintea avântului. | Atragi ciocanul spre pana de bronz. Contactul cu pana eliberează maneta. Nistor poate face loc dacă îi ceri ajutorul. |
| `glass.guardian` | `guardian` | În cele trei rânduri pornesc una, două, apoi trei lame de lumină, fiecare vestită la sol. Poți răspunde cu arma după ultima. | În același răgaz poți întoarce ultima oglindă cu **E**. La fiecare treaptă poți decide din nou între armă și oglindă. |

`page(id, data)` oferă textul pentru ID-urile de mai sus. `page_for(key)` oferă același text după cheia arenei. `make_bout(id, data, override, assisted)` construiește scena de probă. Lupta folosește profilul, echipamentul și învățăturile eroului. Armele, săgețile, garda și pavăza folosesc contactul animat al duelului.

Pentru un eveniment de tip `encounter`:

```gdscript
'choices': ['Umbre înfrânte', 'Omul tras cu frânghia', 'Ruxandra ține lumina'],
'prompts': {0:'Intră la Șaua Spartă', 2:'Roag-o pe Ruxandra să țină lumina'},
'combat': {0:'pass',2:'pass'}, 'counterplay_answers': {0:1,2:2},
```

Campania cheamă `Bells.REGIONS.glass.encounter.try_start(self, bell_page, answer)` din `Campaign._advance`, înainte de rezolvarea obișnuită. `Catalog.reward` include regiunea `glass` pentru `reward_for(id, event, answer)`. Victoria cu armele scrie `0`. Manevra scrie `1` pe cont propriu și `2` cu ajutor. Intrarea asistată schimbă starea inițială a arenei. Recompensa pentru `2` rămâne zero galbeni. Retragerea păstrează întâlnirea deschisă. Reluarea cu **R** reface pozițiile, mecanismele, viața, mana și suflul. Oglinda lui Luca își păstrează planșa, cu ID-ul `glass.luca`.

## Probe într-o copie privată

```sh
godot --headless -s regions/glass/encounters/test_bout.gd
godot --headless -s regions/glass/encounters/test_campaign.gd
```

Prima probă parcurge toate trei arenele cu fiecare stil și armă, rezolvă cele trei manevre cu fiecare stil și verifică lovituri ratate, apărare, repetare și plată. A doua pornește dintr-un registru Copper vechi, merge la întâlnirea de la șa și cere evenimentul, trecerea din dialog și plata legate în campania comună. Blochează fișierul temporar la confirmare și verifică plata unică după reîncercare.
