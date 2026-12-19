# Integrare · Câmpia de Aramă

În `Campaign._interact_bells`, `Bells.REGIONS.copper.inspect.try_start(self,id)` preia planșele, după `Bells.at_site` și înainte de dialog. Nicio dependență de clasă, panoramă sau actor. Funcția deschide `bell_activity`; nu răspunde dacă ID-ul nu e la locul lui, evenimentul nu e disponibil ori nu are două rezultate. Închide prin `_walk`; confirmă numai prin `_resolve_bell(id,answer)`. `bell_resolved` și remontarea etajului rămân cele existente.

| Eveniment | Rezultat 0 | Rezultat 1 |
| --- | --- | --- |
| `copper.convoy` | Convoi și oameni la adăpost, arama recuperată în aceeași trecere. | Oamenii la adăpost; arama rămâne legată la țăruș, de ridicat la ape mici. |
| `copper.sluice` | Ferecă stăvilarul cu aramă și păstrează stufărișul. Dacă a scos carul, taie pentru prag placa purtată de Achim; altfel placa rămâne întreagă. | Păstrează arama la obște; deschide ieșirea prin stuf și îl inundă controlat. |
| `copper.forge` (existent) | Scoate foaia cu nume din foc. | Păstrează turnătura lui Luca. |

ID-urile noi se pot înregistra ca `kind: 'inspect'` sau `kind: 'encounter'`, cu două `choices` în exact ordinea de mai sus. Locul din `at` și etajul sunt luate din catalog (nu sunt codificate în planșe). Folosește `copper.convoy` și `copper.sluice` în această ordine pentru un parcurs nou; nu adăuga retroactiv `needs` noi la `copper.forge` sau `copper.trail`. Pentru un prag sau decor nou, citește rezultatul din `bells.events`. La stăvilar 0 înseamnă stuf cu cărări uscate și feronerie de aramă montată, 1 stuf sub apă, curs mutat și aramă păstrată pentru adunarea oamenilor. Ramura 1 nu predă arama unui clopot în numele lucrătorilor. Fără eveniment nu inventa o hotărâre. Planșa stăvilarului tratează convoiul absent ca rută veche: lucrătorii pun două scoabe deoparte, fără a considera vreo căruță salvată. Dacă arama a rămas prinsă la țăruș, cooperativa poate desface două scoabe din vechiul pod, cu cost explicit; ambele planuri rămân jucabile.

Planșele nu au timer și nu depind de sunet. `Esc` lasă nemodificat registrul, `R` reia proba curentă, `H` dă indicii. Încheierea activității e punct de salvare. `convoy` și `sluice` au stări separate; nu se pierde primul rezultat la întreruperea celeilalte. Scenariile vechi cu ambele hotărâri absente rămân valabile.

Într-o copie privată cu importul făcut: `godot --headless -s regions/copper/interactions/test_models.gd`, `godot --headless -s regions/copper/interactions/test_views.gd` și `godot --headless -s regions/copper/interactions/test_campaign.gd -- <0|1|2>`. Proba de campanie pregătește condițiile de intrare și apoi folosește comenzile planșelor. `story/tests/walk_test.gd` joacă și scenele care le deblochează. `tests/bells_test.gd` verifică în schimb că rezultatul din vechea vatră se păstrează. Exporturile exclud scripturile de probă.
