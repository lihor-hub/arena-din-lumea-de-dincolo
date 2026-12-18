# Anatomy pass: Voinic and village NPCs

**Release follow-up — Fier și sânge.** The notes below are the initial audit against `aa88e88` and in-progress code, **not** the final rig. A fresh export now binds 22 joints including pelvis, ribcage, neck and both clavicles. The new stride clock measured 172 steps/min at 3.85 m/s and 184 at 4.5 m/s at 120 Hz. Both knees and wrists now articulate on each NPC. A separate mesh-bound check of the watch and mill idles found less than 5 mm of sole error after hip compensation. [The regression test](../godot/tests/anatomy_test.gd) checks skin attachment, cadence and sole markers (not full mesh geometry).

## Initial research snapshot

**Priority: verify that the hero skin binds, then measure foot contact and retune cadence.** This is a static audit of the worktree and checked-in hero GLB, not a rendered-motion review. Dimensions below are code units (metres in the hero generator); garment dimensions and anatomical landmarks are not interchangeable. [Hero generator][hero] · [Godot driver][rig] · [Traveler][travel] · [NPC body][folk] · [NPC clothes][tailor]

## P0 — Verify the bind, then measure gait

- **Check the export first.** The in-progress generator and driver add five support bones (`Pelvis`, `Ribcage`, `NeckTop`, `ClavicleNear/Far`). The checked-in GLB has none of them. With that asset, the current driver returns early and leaves the old pieces visible; confirm `TailoredBody` actually attaches with a matching export before judging the new deformation. [Generator][hero] · [Driver][rig] · [Checked-in GLB][glb]
- **Keep the world-space plants.** The current traveler already has heel/toe rockers, terrain pitch, push-off and a double-support timer. The `.113 m` half-width gives a nominal `.226 m` rest stance; fore/aft rocker offsets are `−.142/+ .176 m` (heel/toe). Treat these as boot/pose controls, not anatomical targets. Track the *visible* sole at heel, ball and toe, not only the cached foot anchor. One fore/aft terrain sample cannot establish cross-slope contact. [Traveler: `_ground_pitch`, `_advance_feet`, `_pose_boot`][travel]
- **Retune cadence before adding more lift.** The fast branch still alternates a single swinging foot with positive double support, so it has no flight phase. At `4.5 m/s` the timers imply roughly `315 steps/min` before frame quantization, assuming steady straight travel (`60 / (swing + double support)`); measure actual footfalls before changing values. Fukuchi et al. measured **~184 steps/min and 2.96 m per same-foot stride** at `4.5 m/s` in 28 treadmill runners. Use their force curves for flight and strike timing if this animation is meant to read as a run; otherwise keep it deliberately grounded and tune it as a stylized fast walk. For walking, compare pelvis/knee/ankle curves at slow, comfortable and fast speeds, not one copied pose. Keep the existing opposite arm/leg swing in free travel; carrying a prop can change it. [Traveler timers][travel] · [Running, Table 4 and Fig. 5][run] · [Walking, Figs. 3 and 8][walk] · [Arm-swing experiment][swing]

## P1 — Place joints on the body, not on the costume

| Landmark check | ANSUR II adult P5–P95, % of each participant’s stature (female / male samples) |
|---|---|
| Acromion height; biacromial breadth | 80.5–83.4 / 80.4–83.6; 20.8–24.0 / 22.1–25.3 |
| Greater trochanter landmark height; tibial landmark height | 49.6–54.3 / 48.9–54.0; 25.5–28.3 / 25.3–28.0 |
| Hand length; bare foot length | 10.4–11.9 / 10.3–11.7; 14.3–16.0 / 14.6–16.3 |

Calculated from the [ANSUR II public tables][ansur] (1,986 female and 4,082 male US military personnel). These are separate, per-dimension sample ranges, not a historical Romanian population, child norms, or a single body template. Measure barefoot sole-to-crown before normalizing; vary shoulder breadth, limb lengths and head/hand size independently. Surface markers locate the silhouette; they are not joint centers. [NASA handbook, §4.3][nasa] · [Richer’s original artistic anatomy][richer] · [Joint anatomy][joints]

- **Hero:** In the export, thigh/shin and sleeve/bracer origins are *segment centers*, not anatomical pivots; dedicated knee/elbow helpers sit at `.530/1.090 m` in rest. Preserve that binding contract. Overlay actual hip (femoral head inside pelvis), knee (between femoral condyles, behind the patella), ankle (between malleoli at the talus), shoulder (humeral head at glenoid), elbow (epicondylar axis) and wrist (carpal line). Mark the forefoot roll at the metatarsal heads, separately from the ankle. Traveler’s solve uses `.432/.437 m` legs and `.333/.323 m` arms; `_joint` floors the bend square root but does not clamp the target distance or handle a parallel pole. Log segment errors and pole flips on stairs, abrupt turns and close hand targets before changing geometry. [Generator][hero] · [Driver][rig] · [Traveler solve][travel] · [Joint anatomy][joints] · [Upper limb][upper] · [Lower limb][lower]
- **NPCs:** Nominal hip-node height is `.88–.93` on the `1.86` adult basis and `.55` on the `1.52` child basis; upper/forearm lengths are `.30/.28` vs `.22/.20` before actor scaling. These are rig inputs, not measured stature or bone landmarks. The legs have no knee/ankle articulation and tailored trousers/shoes are rigid on each leg node; keep that for background idles, but add those pivots before showing a close-up walking NPC. The sleeves are separate joint-mounted meshes with overlap/bridge geometry: inspect when shoulders lift and elbows fold before proposing full NPC skinning. [Folk][folk] · [Tailor][tailor]

## P2 — Preserve deformation; refine face and hand poses where visible

- **Weights:** The checked-in hero GLB has 17 sibling skin joints and 17,464 exported vertex entries (including splits): 10,808 with one active influence, 6,512 with two, 144 with three; weight sums are within `3 × 10⁻⁸` of 1. Keep the authored gradients: the central knee/elbow rings already assign 90%/92% to the respective hinge. First fix localized pinching, collapsing creases or floating trim in posed views; keep rigid hardware on one segment and blend soft fabric only where it crosses a joint. Compare the imported Godot pose with Blender, not just Blender’s Preserve Volume preview; Godot’s bone “global” pose is skeleton-relative, not world-space. [GLB][glb] · [Generator][hero] · [Driver][rig] · [Blender weights][weights] · [Blender Armature modifier][modifier] · [Godot Skeleton3D][skeleton] · [glTF skinning][gltf]
- **Useful stress poses:** CDC’s study reported ages 20–44 group means (female/male) of **142°/138° knee flexion, 150°/145° elbow flexion, 14°/13° ankle dorsiflexion and 172°/169° shoulder flexion** (rounded). Use these to inform a pose sweep, not as gait angles or hard limits. Keep forearm twist distinct from elbow bend when inspecting a grip. [CDC measured ROM][rom] · [Joint anatomy][joints]
- **Face and hands:** The hero head is a separate chest child; its glove has fixed finger pads and a thumb on one bone. NPCs scale the eye meshes and hide pupils for blinks, and move lip/beard pieces around a scaled mouth opening; hands are baked with the forearm, with distinct grip/free finger shapes but no independent wrist. For close shots, check brow ridge/orbits, cheekbone, jaw angle and chin in front/profile/three-quarter views; rotate a jaw from the condyles by the ears if mouth motion needs more depth, and close lids over the eye before adding expressions. Give a visible free hand a relaxed/open shape and a prop hand thumb opposition with a staggered knuckle arc; check the contact against the actual handle through the gesture. Add wrist or finger articulation only where these poses do not hold up. [Hero head][fighter] · [Hero glove][hero] · [NPC face][folk] · [NPC hands][tailor] · [Skull][skull] · [Thumb opposition][thumb] · [Loomis, *Drawing the Head and Hands*][loomis]

## Motion acceptance before another art pass

Capture front, side and three-quarter views at play speed and frame-step: level walk, stop/start, 90° turn, climb/descent and fast travel; then hero deep bend/reach and NPC adult/elder/child idle, greeting, speech and one tool gesture. Compare three consecutive steady strides at 30 and 60 fps. Log **actual** sole contact drift/penetration (start with ≤2 cm planted drift and ≤1 cm penetration on flat ground), stance/flight %, step rate and joint-to-joint lengths (start with ≤1 cm off nominal). Flag knee flips, cuff gaps, scarf/hem intersections, lip/teeth pops and grip separation; check both the gameplay and dialogue camera. The tolerances are proposed project checks, not literature norms. Existing [folk smoke test][test] checks appearance/prop response, not deformation. [Walking reference][walk] · [Running reference][run] · [Godot pose API][skeleton]

**Access and scope:** The [Army report URL][army] returned HTTP 403; the measurements above use the original Army survey tables served by Penn State. PeerJ’s direct pages returned HTTP 403; the papers were read via PubMed Central. Loomis’s listing/description was accessible, not its full plates. No assets were added, and no animation or runtime test was run.

[hero]: rig.py
[rig]: ../godot/rig.gd
[travel]: ../godot/traveler.gd
[folk]: ../godot/folk.gd
[tailor]: ../godot/tailor.gd
[fighter]: ../godot/fighter.gd
[glb]: ../godot/art/rig/voinic.glb
[test]: ../godot/folk/test_folk.gd
[ansur]: https://www.openlab.psu.edu/datasets/ansur2/
[army]: https://apps.dtic.mil/sti/pdfs/ADA611869.pdf
[nasa]: https://www.nasa.gov/wp-content/uploads/2015/03/human_integration_design_handbook_revision_1.pdf
[richer]: https://archive.org/details/AnatomieArtistiqueDescriptionDesFormesExtrieuresDuCorpsHumain
[loomis]: https://books.google.com/books?vid=ISBN9780857680976
[joints]: https://openstax.org/books/anatomy-and-physiology-2e/pages/9-6-anatomy-of-selected-synovial-joints
[upper]: https://openstax.org/books/anatomy-and-physiology-2e/pages/8-2-bones-of-the-upper-limb
[lower]: https://openstax.org/books/anatomy-and-physiology-2e/pages/8-4-bones-of-the-lower-limb
[skull]: https://openstax.org/books/anatomy-and-physiology-2e/pages/7-2-the-skull
[thumb]: https://openstax.org/books/anatomy-and-physiology-2e/pages/9-5-types-of-body-movements
[rom]: https://archive.cdc.gov/www_cdc_gov/ncbddd/jointrom/index.html
[walk]: https://pmc.ncbi.nlm.nih.gov/articles/PMC5922232/
[run]: https://pmc.ncbi.nlm.nih.gov/articles/PMC5426356/
[swing]: https://pmc.ncbi.nlm.nih.gov/articles/PMC2817299/
[weights]: https://docs.blender.org/manual/en/4.5/sculpt_paint/weight_paint/editing.html
[modifier]: https://docs.blender.org/manual/en/4.5/modeling/modifiers/deform/armature.html
[skeleton]: https://docs.godotengine.org/en/4.5/classes/class_skeleton3d.html#class-skeleton3d-method-set-bone-global-pose
[gltf]: https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html#skinned-mesh-attributes
