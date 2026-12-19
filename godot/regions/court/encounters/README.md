# Încercările din Târg

| Cheie și eveniment | Locul | Încercarea |
| --- | --- | --- |
| `postern` · `court.postern` | Poarta mică | Un străjer cu zale apără intrarea, iar paznicul cu hanger caută flancul. Fă straja să lase armele sau agață cele două chei lângă ea cât își revine după lovitură. |
| `ledger` · `court.ledger_guard` | Odaia copiștilor | Omul cu bardă își încarcă lovitura, iar paznicul se poate muta spre ușă când iei foile. Apără copiile cu arma sau strânge-le și dă-i-le Ilincăi. |
| `bell` · `court.belfry` | Clopotul Morții | Unda merge pe banda vestită dinainte. Primul zăvor spart sau coborârea la jumătate din viață schimbă pasul și grăbește unda. Ferește-te din calea undei și las-o să spargă ambele zăvoare, apoi ajungi la funie. O poți învinge și cu arma. |

**WASD** mută eroul în planul camerei. **Tab** schimbă ținta. **J / K** taie scurt sau greu, **U / O** sus sau jos. La Arcaș, **U** trage și **Y** taie de sus. **L** ține garda, **I** ridică pavăza, **Q** folosește darul meșteșugului. **Shift** în mers schimbă pasul. **E** lucrează la semnul apropiat. **Esc** deschide pauza. După înfrângere poți reîncepe cu toate resursele sau reveni la târg. La clopotniță, dacă ieși după o înfrângere, Ilinca urcă singură; retragerea înainte de rezultat lasă evenimentul disponibil.

## Legarea la campanie

`CourtEncounters.try_start` pornește scena din `Campaign._advance`, prin legătura `combat` din eveniment. `prompts` arată acțiunile de intrare și nu schimbă indicii rezultați. `counterplay_answers` păstrează deosebirea dintre reușita cu arma și cea fără a doborî adversarul. La ieșire, `_resolve_bell` aplică rezultatul o singură dată. `make_bout(id, data, override)` construiește scena de luptă fără a scrie în salvare.

`Journey` calculează și validează plata din `reward_for(id, event, answer)`. Sumele `bout_rewards` sunt identice pentru ambele reușite, pe ID-uri noi. Aurul și rezultatul se scriu în aceeași salvare; vechile solduri nu primesc retroactiv nimic.

## Probe

După import într-o copie privată cu Godot 4.5.1 și `XDG_DATA_HOME` privat:

```sh
godot --headless -s regions/court/encounters/test_bout.gd
godot --headless -s regions/court/encounters/test_campaign.gd
```

Proba mecanică simulează contactele la 120 Hz, inclusiv garda, eschiva, pavăza, săgețile, unda și zăvoarele. Proba de campanie merge la odaia dinspre zid, intră prin dialog, se retrage, apoi reîncearcă fără a lovi straja și verifică plata unică după reîncărcare. `../story/tests/walk_test.gd` leagă toate cele trei încercări de parcursul capitolului. Pașii automatizați nu măsoară ritmul unui om.
