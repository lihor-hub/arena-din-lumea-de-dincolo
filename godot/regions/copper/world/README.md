# Câmpia de Aramă · regional scene

`../world.gd` is the route and landmark sheet. `foundry` remains the floor key. Keep the existing landings `copper.entry`, `copper.well` and `copper.glass`: the two ways in end on the same bank. The Ox Bridge in the west and the narrow planks in the east are always available. The sluice crosswalk in the centre opens only after a sluice decision, not on a timer. The floor is flat **for navigation** at Y=0, with authored road surfaces, ford banks, roofs, reeds and terrain silhouettes rendered around that datum. Walls, furniture, banks and low roofs are approximated by footprints and camera boxes in `layout.gd`. There are no vertical portals inside these buildings: enter their open bays on foot.

## State and layout

- `copper.convoy`: no answer = grounded cart with a solid footprint. `0` clears the road and stacks its recovered load by the levee. `1` clears the cart and leaves the load roped to a stake. This changes neither event availability nor a route key.
- `copper.sluice`: no answer = crosswalk barred, standing water among the reeds. `0` raises the crosswalk bar, fits copper and exposes the garden walks. `1` also raises the bar, but water covers the plots and a spill channel takes a piece of towpath. Both leave the south-bank destinations reachable.
- `copper.forge`, `copper.obste`, `copper.sheet`: portable objects and fittings reflect the recorded results. The world does not decide which answers are legal.

`RegionSpace.restore()` filters `FLOORS.foundry.props` and publishes that list in `layout_state[0]` before instancing `floodplain.tscn`. The scene reads those visible rows, then appends any stateful solids before the walk grid is built. Keep the conditional fitting/cargo rows in `world.gd`, or pass equivalent state explicitly if the shared floor mount contract changes. Static terrain and buildings are generated from the original mesh recipes once per process; no generator, imported model or texture download is required at runtime. Water, furnace haze, river mist and non-shadowed practical lights use Compatibility-safe materials; the mist is decorative, not a visibility gate.

## Geometry regression and images

From the root of a private Godot copy:

```sh
godot --headless -s regions/copper/world/test_floodplain.gd
# Optional render fixture, use a designated display and a clean output folder:
godot --rendering-method gl_compatibility --resolution 1280x720 \
  -s regions/copper/world/test_floodplain.gd -- /absolute/output/folder
```

The fixture checks that the authored ground hides all placeholder pads, every story interaction is placed, paths from all three landings before and after each water outcome, actual Valley walking, interior camera orbits and recovery, cargo collision, the shortcut, cast clearance, and reconstruction on re-entry. It bypasses quest dialogue, combat, and disk saving; the captured views are staged, not a human route or performance measurement.
