# Tărâmul Celălalt · story lane

The Beyond chapter of *Jurământul celor Trei Clopote*. The story owns `regions/beyond/story.gd`
and this folder. Every scene, choice, reaction, staging row and homecoming line lives here. Peers keep
their lanes: the loom and crossing boards (`interactions`), bouts (`encounters`), actors (`people`)
and the village floor (`world`).

## Arc

The hero arrives in a mirror of the valley. Here the people the bell erased are alive and busy.
The bell has taken a name every seven years:

| years ago | toll | sign |
|---|---|---|
| 49 | Ignat, the bell-ringer | the rope |
| 42 | Lazăr, the watchman | the spear |
| 35 | Smaranda | the jug |
| 28 | Floarea, Tudosia's sister in Court | the spindle |
| 21 | Toma the smith; his father knocks at the walled door in Court | the hammer |
| 14 | Veta | the key |
| 7 | Sânziana | the year without a name |
| now | Mărioara | at Sânziene |

Maica and Iovan were paid before the series. The Old Zmeu once held the rope of the twelve lost miners.

1. **Pragul** (the threshold). `threshold` leads to `well`, the mirror board. Then come `table`, the loom (interactions lane), `name` and `promise`. Mărioara will not leave without Sânziana.
2. **Cei uitați** (the forgotten). Two strands, in either order:
   - Water: `sluice`. Fârtatul nailed the sluice shut so that nobody leaves. This is bout 1, the warden, with a word path through Lazăr. Then `life`, the first bell decision.
   - Names: `pages`. The Zmeu's two guards hold the two pages. This is bout 2, the ledger, with a reading path. Then `wall`, the names board, and `death`, the second bell decision.
3. **Clopotul Învoielii** (the Covenant bell). `bell`: the Zmeu at the rope, bout 3, with a counting path. Then `vigil`: Costea at dawn. The path home opens.
4. **Acasă** (home). These valley events belong to return_home.gd: reunion, Luca, the oath, the morning after. The homecoming stops come from `homecoming.gd`. After the oath, `dawn` and `brothers` change the forgotten village.

Each confrontation has one arena entry. An armed win records `0`, counterplay records `1`, and an earned word path records `2` without entering the arena.

| confrontation | answer 2 needs |
|---|---|
| sluice | Floarea's spindle (`beyond.spindle`) |
| pages | mirrored reading (`court.habits` or `glass.ledger`) |
| bell | the twelve counted (`glass` shift read, or `wall` and `nefartatul`) |

| bell | 0 | 1 | 2 (earned) |
|---|---|---|---|
| Life `beyond.life` | close the threshold | threshold at Sânziene (`yearly`) | Sânziana comes home (needs `cradle` 0/1, which needs her mother's voice from Court) |
| Death `beyond.death` | both pages to the assembly | the Tărâm page stays | names cast in the bell (needs `iovan`) |
| Covenant `beyond.bell` | disarmed | unburdened | let go: Fârtatul takes the watch |

Endings (`Homecoming.ending`):
- `table`: oath 1 (Death).
- `hands`: oath 2 (Covenant), with a sealed Zmeu parley or the Copper watch tongue.
- For oath 0, Life answer 2 yields `sanziana`, answer 1 yields `threshold` and answer 0 yields `watch`.
- Life still contributes its own stop and props under either of the other oaths.

Each ending sets 5–7 valley stops (mill, hamlet, forge, toader, grave, plus `ruts`, `manor` or `bridge` by route). It also changes the closing line, the valley props and who stands where in the forgotten village after the oath.

## Rules

- Shipped ids keep their `needs`, kinds and answer values.
- New pacing uses `after`, `route` and `either`, which only `allows()` reads.
- A record with a shipped step past the threshold but without `beyond.well` is a **legacy** chapter. It keeps its old path, and new events never show for it (`Facts.legacy`).
- Availability also applies these rules in `story.ready`:
  - the catalog's special cases for parley, lucaafter and achim;
  - `beyond.ignat` closes at the vigil;
  - the brothers' testaments close after the oath.
- Pages show earned prompts. Journey refuses unearned Beyond answers through `allows_answer` and new oath answers through `Home.allows_oath`. Previously sworn oaths keep their saved outcome.
- Reactions play after the save. Leaving them never changes the record.
- `canon.gd` staging rows overwrite `People.cast`; an empty site hides someone. Each station keeps an open approach; the walk test checks reachability after every event. The `pages` strip is one person wide.
- Text checks: diacritics ș/ț only (no cedilla), dialogue no taller than 131 px, buttons and board options fit.

## API

- **`story.gd`**: `TITLE`, `EVENTS`, `MARKER`, `allows`, `added`, `ready`, `allows_answer`, `valid`, `page`, `reaction`, `echoes`, `ending`.
- **`facts.gd`**: derived facts, `allows_answer`, `echoes(data)`. Keys: `costea`, `parley`, `name`, `companion`, `sluice`, `lazar_free`, `pages`, `toma_named`, `toma_message`, `life`, `sanziana_home`, `threshold_yearly`, `death`, `names_cast`, `zmeu`, `ignat`, `ignat_read`, `floarea`, `cradle`, `witnesses`. Legacy records give `{legacy, costea, parley}`.
- **`scenes.gd`**: all Romanian text: `page`, `prompts`, `lead_in`, `reaction`.
- **`homecoming.gd`**: `ENDINGS`, `ending`, `stops`, `stop`, `closing`, `props`.
- **`canon.gd`**:
  - `CAST` (what each person wants), `SITES` (fallback coordinates, which match world.gd), `PROPS` (`[centre, size, colour, event, answer?]`, all low), `FACTS`;
  - `cast(data)`, `COMPANION`.
- **`puzzles.gd`**: `BOARDS` (well, wall), `sim`, `try_start(game,id)`. Boards reuse the Copper board view. The well flips a schematic across the centre bridge and marks the blue-thread house. The wall swaps register slips over fixed seven-year slots. Both commit answer 0 only after a correct arrangement.

## Campaign integration

- `Catalog` delegates availability, pages, validation and rewards. `Journey.resolve_bell` checks earned answers. Old chapter records keep the dialogue-only parley; new ones must complete its playable board.
- `Campaign._open_bell_event` opens the story and interaction boards after any lead-in. `Campaign._advance` routes the three combat entries through `encounters.try_start`. Both use the shared save-and-retry flow, then play reactions before restaging. The parley lead-in includes the Zmeu's account when Glass recorded the necessary evidence.
- `RegionSpace` mounts `People.staged_cast` and `Canon.PROPS`. Greetings use the mounted cast, not the base roster. `Valley` restores homecoming props, speakers and stops after `valley.after`. The journal lists them with walking routes.

## Tests

Run these in a private, imported copy (`XDG_DATA_HOME` private):

```
godot --headless -s regions/beyond/story/tests/story_test.gd [-- bank.json]   # graph, legacy, boards, sites, bank
godot --headless -s regions/beyond/story/tests/memory_test.gd                  # first-year callbacks in Court, Tărâm and the homecoming
godot --headless -s regions/beyond/story/tests/walk_test.gd -- <0..5>         # real campaign, viewport input
```

**`story_test`** walks DFS over the required answers for 6 prior campaigns, with and without optionals, plus 1,500 random walks. Each finished chapter continues through:
- going home, the reunion and Luca, then every allowed oath and its aftermath;
- every homecoming stop: nothing may shadow it, and its text must fit;
- the way back, plus legacy saves, boards and site spacing.

With an argument it writes the voice bank: every distinct `{id, speaker, words}`.

**`walk_test`** plays six routes across the five homecomings and all three classes. The sixth uses the Copper watch tongue without a later bargain and takes Sânziana home under Covenant. Each route covers:
- the crossing from Glass;
- the tracker;
- every lead-in, board (wrong move, hint, retry and solution), bout (`encounters/test_bout.gd` drivers) and reaction;
- reload at the portal, including a finished chapter;
- one route that completes the names strand before the water strand;
- a blocked write and retry at the names board and the Life bell, and a lost bout with R to retry (route 0);
- unearned answers refused;
- scenery, staging and both the eastern sluice approach and an occupied position after Lazăr moves;
- the valley homecoming and the return after the oath.

## Continuity flags

- Ilinca and Luca go home after Glass. The forge reunion is the lead-in to `valley.lucahome`. Costea joins it if he took a seat at the assembly; otherwise he remains with Smaranda. Ilinca’s echo of choice 19 plays at the oath on the expanded path. The exception is Luca after a Death oath that takes his name; Achim's older payment can avert that. Petru appears at the home path before the vigil if met in Copper or Glass. His offer to keep watch preserves his choice at the lake.
- Lazăr has one rig with two display names (watchman, then Lazăr). Floarea, Toma and Șoimu have separate profiles. The optional specializations borrow the generic rig's shapes and do not add new tool meshes.
- The Life bell decides who may cross, the Death bell who is remembered, and the final oath what keeps the village safe. Keep all three distinctions when adding a scene.
- Primul an se citește numai prin `Tale.memory(data)` (`tale.gd`), care nu scrie nimic în salvare. Mărioara își amintește cununa din prolog după ce își spune numele (`vow` 0 sau 1). Clopotarul aude perii dacă sângele eroului ține stejarul. Sânziana aude cântecul dat ielelor sau primit înapoi. La moară, Mărioara pomenește cununa, iar Safta pe Ionuț. După ce se încheie codrul și jurământul, oprirea de la colibă îi arată pe Petru și Mihai. O salvare fără acel fapt își păstrează textul.
