# Regional Score & Feedback Synthesis (`art/score/`)

Offline procedural Romanian folklore sound and music generator for *Jurământul celor Trei Clopote*.

## Regeneration

From the repository root, using only the Python 3 standard library (no third-party packages or Blender required):

```sh
python3 art/score/build_score.py
```

Outputs 24 deterministic 22.05 kHz 16-bit mono PCM WAV files into `godot/score/assets/`. All 12 looping assets are built with circularly wrapped synthesis and equal-power noise crossfades plus standard WAV `smpl` loop chunks.

## Musical & Acoustic Palette

| Region / Group | Mode & Voices | Assets |
| --- | --- | --- |
| **Court** (*Târgul cu ziduri*) | E Phrygian; muted țambal (double-course cimbalom), dry cobză, fluier, maple toacă, stone courtyard air & eaves rain drips | `court_music.wav` (12.80 s), `court_ambience.wav` (8.00 s), `court_clash.wav` (7.68 s) |
| **Copper** (*Câmpia de Aramă*) | D Dorian / Carpathian Hijaz; buhai/bronze drone, warm low caval, damped copper plate pulse, tobă, sluice floodwater & reeds | `copper_music.wav` (12.00 s), `copper_ambience.wav` (8.00 s), `copper_clash.wav` (7.68 s) |
| **Glass** (*Munții de Sticlă*) | A Frost-Dorian / 5-beat ridge clash; bowed glass pads, crystalline drops, solitary tilincă overtone flute, wide eerie silences, high ridge wind | `glass_music.wav` (13.60 s), `glass_ambience.wav` (8.40 s), `glass_clash.wav` (7.80 s) |
| **Beyond** (*Tărâmul Celălalt*) | C# Dorian (half-step shadow of the Valley's D Dorian) / C# Hijaz; hushed doină vocal hum, fragmented caval echo, maple toacă, inverted well air | `beyond_music.wav` (14.40 s), `beyond_ambience.wav` (8.80 s), `beyond_clash.wav` (8.00 s) |
| **Feedback Cues** (12 one-shots) | Three Bells + absent third toll (`bell_life`, `bell_death`, `bell_covenant`, `bell_absent`), discovery (`clue_found`), seal (`seal_stamp`), board step/warning (`board_step`, `board_warn`), threshold (`portal_step`), copper (`copper_forge`), glass (`glass_chime`), loom (`loom_shuttle`) | `godot/score/assets/*.wav` (0.20–2.20 s each) |
