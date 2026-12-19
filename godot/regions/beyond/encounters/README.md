# Luptele din Tărâmul Celălalt

| Cheie `combat` | Eveniment | Manevră | Galbeni |
| --- | --- | --- | ---: |
| `ledger` | `beyond.pages` | Ia filele de la ambele uși și du-le la ieșire în timp ce străjile atacă pe rând. | 14 |
| `sluice` | `beyond.sluice` | Atrage unda pe fiecare cui, ieși din dâră și rotește manivela. | 16 |
| `zmeu` | `beyond.bell` | Ferește-te de cele trei bătăi și treci greutatea de la pană la cumpănă, apoi în funia de siguranță. | 22 |

În prima luptă, straja cu paloș poate reacționa cu gardă, iar cea cu sabie scurtă atacă și de jos. Poți schimba ținta cu Tab și le poți ocoli. La stăvilar, dâra rămâne pe loc din clipa când se luminează. Unda poate scoate un cui chiar dacă te prinde. După ambele cuie, paznicul lasă loc la manivelă. Zmeul schimbă forma de la o cruce la un inel, apoi la dâre. Ocolirea fiecărei lovituri deschide piesa pentru manevră. Deschiderea persistă în faza curentă și poți lucra între bătăi. Cu arma, fiecare fază cere un răspuns în fața bătăii proprii. Poți schimba tactica pe parcurs; ultima manevră înregistrează soluția. Zmeul își lasă arma în ambele finaluri.

## Legarea la campanie

- Un eveniment `kind: 'encounter'` declară intrarea cu `combat: {0: 'ledger'}`, de pildă. `counterplay_answers: {0: 1}` mapează victoria prin manevră. Povestea ascunde rezultatul manevrei la intrare și afișează `2` numai dacă ai aflat mărturia necesară.
- `Campaign._advance` consumă comanda când `combat` conține răspunsul. `try_start(game,id,answer)` verifică locul și disponibilitatea înainte să monteze lupta. `make_bout(id,data,override)` primește ID-ul livrat sau cheia de arenă explicită.
- La confirmare, `Catalog.reward` deleagă plata la `reward_for(id,event,answer)`. `Campaign._resolve_bell` păstrează commitul și plata atomică. După retragere sau înfrângere nu se scrie niciun rezultat. Mărturia fără intrare în arenă nu plătește.
- `beyond.name` și `beyond.parley` păstrează valorile vechi. Acordul opțional nu este o a patra luptă.

## Probe

Din proiectul importat într-o copie privată, cu `XDG_DATA_HOME` izolat:

```sh
godot --headless -s regions/beyond/encounters/test_bout.gd
godot --headless -s regions/beyond/encounters/test_campaign.gd
```

Prima probă exercită mișcare, lovituri, manevre, gardă, pavăză și împărțirea atacurilor pentru trei clase și cinci arme. A doua pornește dintr-un registru Glass vechi cu pânza deja terminată. Testează confruntările reale ale campaniei, inclusiv renunțarea, înfrângerea, eșecul salvării, plata unică și reîncărcarea. Pentru progresul complet vezi `../story/tests/walk_test.gd`. Preseturile exclud probele din pachetele de distribuție.
