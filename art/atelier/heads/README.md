# Folk heads

Regenerate the meshes with Blender 4.5.3's Python and `bpy`.

```sh
python art/atelier/heads.py --fetch-child-source
```

Regenerate only the Valley Mărioara, Mihai, and Tărâm Mărioara files by adding `child mihai marioara`. Use `--child-source /path/to/cache` to select a different source cache. The acquisition script checks the exact pinned file digests and can reuse a previously populated cache offline.

The three child assets are adaptations of the MakeHuman/MPFB hm08 body topology. Blender retains the connected cheeks, eyelids, lips and ear loops. The original character sculpting, hair, braids, woven ties, eyes and paint are authored in `children.py`. The two Mărioara variants share the same underlying sculpt and use their scene-specific palettes. Mihai has his own facial planes, hair shape, and paint.

The child cages use the studio handoff's 8-year female and 9-year male blends of the pinned age targets. The historical MPFB component names identify source morph files. Each component contributes equally within its age stage. The age stages and the [longitudinal facial growth reference](https://pubmed.ncbi.nlm.nih.gov/34930071/) guide the younger orbital and jaw shape. Dimensions in the shipped meshes also reflect the current Folk head rig and the game's stylization.

**Source credit.** MakeHuman/MPFB hm08 base, core age targets, and expression targets from [MPFB commit 232321450cb8f1090efb30dd70465c6749dc94d6](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6), released under [CC0 1.0](MPFB-CC0.md). The base OBJ credits Data Collection AB, Joel Palmius and Jonas Hauquier at release. The generator adapts the original vertex-indexed data, trims at the neck, fits the NPC coordinates, and bakes the face morphs and new geometry. The export contains neither upstream software nor source photographs.

The adult heads use the original section topology and [atelier references](../references.md). Both pipelines export the existing jaw index and named blink, gaze, brow and vowel morphs.
