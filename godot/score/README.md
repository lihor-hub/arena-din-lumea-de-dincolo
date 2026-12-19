# Regional score and feedback

`RegionScore` plays the offline score for Court, Copper, Glass and Beyond. It uses pre-synthesized audio from `assets/` with no network or runtime synthesis. Regenerate those files with `python art/score/build_score.py` from the repository root.

`Campaign` binds the controller to `floor_entered` and `bell_resolved`. A saved crossing plays the threshold cue; a saved decision plays its result cue. Failed writes and abandoned boards do neither. Regional exploration, combat, boards, menus and conversations crossfade or set mix levels without restarting an unchanged loop. Outside those four regions, the valley's original soundscape and feast are still in control.

`sync_state(region, mode, score_page, muted, voice_playing)` runs once per campaign frame. `score_page` is the event across its lead-in, board intro and reaction; it is separate from `bell_page`, which may commit an answer. Speech ducks the music and ambience. Stillness events silence the music bed and leave quiet regional ambience. F2 mutes the controller immediately along with the other campaign audio.

`catalog.gd` defines every region mix, stillness event and cue. An interaction can call `region_score.feedback('forge')`, for example, for immediate feedback unrelated to a saved decision. Do not also play a confirmation sound for a decision already handled by `bell_resolved`.

Verify in a private Godot 4.5.1 import with an isolated `XDG_DATA_HOME`:

```sh
godot --headless -s score/tests/score_test.gd
godot --headless -s tests/voice_test.gd -- /tmp/replici.json
```
