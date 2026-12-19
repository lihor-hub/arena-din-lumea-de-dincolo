# NPC atelier — sculpt, costume, and asset clearance

**Start with one adult, one older adult and one child; keep the cast’s silhouettes and signature props.** Use the cleared OBJ to block in anatomy, then make original faces and garments. The museum pieces below are dated regional references for construction and materials, not evidence that the game’s fictional cast wore an exact historical ensemble. [Cast notes](cast.md) · [Earlier rig and motion audit](../anatomy-research.md)

## Reusable mesh: what is cleared

| Source / exact asset | License, provenance and use |
|---|---|
| **MakeHuman/MPFB `base.obj` (`hm08`) — fetched** | [Pinned upstream OBJ][obj] · [same-commit licensing policy][mpfb] · [CC0 legal text in repo][mpfbcc]. The OBJ header itself says CC0 since September 2020 and names Data Collection AB, Joel Palmius and Jonas Hauquier as the holders at release. The project explicitly covers the base geometry, not just exported renders. This file is static geometry with no external material or script references. Modify and redistribute under [CC0 1.0][cc0]; keep the source record for provenance. |
| **Blender Studio, Julien Kaspar’s *Base Meshes* lesson — alternate, not fetched** | The [specific studio release page][studio] labels [its `.blend`][studioblend] **CC-0** and describes it as full base meshes made for the bundle. This is not a blanket license for nearby lessons, their clothing files, Rain/Snow, or other Studio characters. The [official Human Base Meshes bundle][bundle] has a [first-party SVN inventory][svn] and [CC0-only contribution policy][bundlepolicy]; verify per-object metadata before bringing objects from any other package into production. |
| **MakeHuman/MPFB tools and clothes — not fetched** | MPFB program code is **GPLv3 or later** ([extension listing][extension]); MakeHuman program code is **AGPLv3 or later** ([upstream license][makehuman]). Both projects separately dedicate bundled core graphical data to CC0. The [official optional-pack catalog][packs] explicitly separates CC0 and CC BY meshes; its [system clothes materials pack][clothmaterials] is marked CC0 but is extra **materials**, not museum clothing or a garment-mesh clearance. No third-party clothing, textures, scans, or scripts are approved by this note. |

**Source file:** upstream `base.obj` (not vendored) (1,749,303 bytes; SHA-256 `8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c`). The untouched OBJ has **19,158 vertices / 18,486 faces**, but the `body` group uses **13,380 vertices / 13,378 faces**. The rest includes helper tights, skirt, eyes, teeth, tongue and joint markers; isolate `body`, then retain only separately chosen anatomy helpers. Set the import axes for Y-up source geometry, confirm nose/toes face forward, then set the mesh’s barefoot sole-to-crown height explicitly. Use it as a sculpt cage, not a game LOD or premade skeleton. [Pinned geometry][obj] · [Blender OBJ importer][blenderobj]

## Sculptor: measure the shape before detailing it

- **Head blockout:** In a neutral orthographic front, profile and three-quarter, mark nasion (nose root), inner/outer canthi, alare (widest points on the nasal wings), subnasale, stomion and cheilion (lip seam and corners), gnathion (inferior chin) and tragion at the ear. Record canthus spacing, nose width/height and nasion-to-chin height; from profile check brow/orbit, cheekbone, jaw angle and chin depth. Shape lids over a globe and pivot the jaw at the mandibular condyles, not the mouth corner. Set these landmarks before wrinkles, brows or hair; vary their spacing instead of scaling one face or treating a facial profile as a regional identity. [Weinberg et al., landmark diagram and measurement table][face] · [OpenStax skull and mandible][skull] · [Richer, original artistic anatomy][richer]
- **Adult body gauges:** The [ANSUR II](https://www.openlab.psu.edu/datasets/ansur2/) military sample gives combined envelopes across its female/male 5th–95th percentile ranges of **20.8–25.3% of stature across acromia**, **25.3–28.3% for tibial landmark height**, **10.3–11.9% for hand length** and **14.3–16.3% for bare foot length** (see [calculations and separate bands](../anatomy-research.md#p1--place-joints-on-the-body-not-on-the-costume)). Measure the body without hat, soles or shoulder padding. Use the bands to catch outliers, not to tie every dimension to one percentile or to claim historical Romanian norms. Measure the hand wrist-to-middle fingertip with the fingers extended; validate a second shape with the thumb wrapped around the actual prop.
- **Child, about age seven:** WHO age 7:0 medians are **120.8 cm girls / 121.7 cm boys**, making a **1.22 m** design credible. In the US NHANES III age-seven reference, subgroup means are **64.1–64.6 cm sitting height** and **57.3–60.6 cm leg length** (stature minus sitting height, not hip-pivot height). Resculpt from these reference proportions, not a scaled adult. In Kesterke et al.’s US sample of self-identified European ancestry, mean **7–12-year** measures reached **94–97% of adult cranial size**, but **88–92% of facial size** and **83–88% of nasal size** (rounded across the two sex groups, relative to their 22–25-year means). Keep more cranial mass relative to face and nose; these are grouped study measures, not per-axis Blender scale factors. [WHO 5–19 tables][who] · [NHANES III sitting and leg lengths, Tables 1–2][child] · [Kesterke et al., Table 4][age]
- **Older adult:** Change orbital support and jaw silhouette before adding crease maps. Shaw et al.’s cross-sectional CT cohort (120 dentate adults, three age groups from 20–40 to 65+) found larger bony orbital apertures, smaller mandibular height/length and a larger mandibular angle with age. Use the direction of change as a sculpt prompt, not a numerical soft-tissue prescription; build any stoop as a separate pose, and keep the eye globes independent of orbit shape. [Shaw et al., original study abstract][elder]

Use the published numerical summaries and landmark vocabulary only. FaceBase identifies individual-level facial data as controlled access; no photos, scans or likenesses were scraped or acquired. [FaceBase study, access and use][face]

## Costume artist: make regional cuts first, original ornament second

These named museum records display **CC BY-SA 4.0**, not CC0, for their listed media unless otherwise specified. The plan is **reference only**: use documented cut, fabric and panel dimensions, but build original meshes, ornament and textures. Do not copy catalog photos into textures, trace distinctive embroidery, or ship museum images. If someone proposes reusing listed media, confirm the specific file’s rights; retain item/holder/source credit, license and changes, and meet ShareAlike for distributed adaptations. [CC BY-SA 4.0 terms][ccby]

| Reference and provenance | Take into the sculpt/pattern |
|---|---|
| **Poiana Sibiului (Mărginimea Sibiului):** ASTRA men’s closed [pieptar, 4756 P, 1941][vestClosed]; ASTRA [Achim Tănase’s open women’s pieptar, 2665 P, 1926][vestOpen]. | Contrast the **two-skin, sleeveless, left-underarm-closing** men’s vest with the women’s **two fronts + back**, open and deeply cut at neck/armholes. The latter is listed **32 cm long × 76 cm wide** as an object, not a body measurement. Keep dyed leather piping and a dark velvet edge readable; use new embroidery rather than the accession’s arrangement. |
| **Sibiu County wool trousers / footwear construction:** Brașov Ethnographic Museum [cioareci, 8136/T, first half of 20th c.][trousers]; ASTRA [opinci, 1728-P, first half of 20th c.][shoes] (catalog location Romania only). | Put the folded white fulled-wool shape and crotch insert on the trousers, not generic embroidery. The documented pair of thick-leather opinci is **29.5 × 15 × 5 cm** with a centered turned-up point. Read this as a shoe silhouette, not a bare foot or proof of a specifically Poiana shoe. |
| **Bucovina, Suceava:** Muzeul Național al Bucovinei [Arbore blouse, 2734, late 19th c.][arbore]; Complexul Muzeal Național „Moldova” [Paraschiva Nacu’s Hutsul blouse from Stulpicani, 7520, late 19th c.][nacu]. | Block a separately readable **altiță** (upper-sleeve embroidered panel), **încreț** below and **râuri** further down. Arbore has four horizontal shoulder registers with diagonal sleeve rows. The separate Stulpicani example measures **20 × 22.5 cm** for the shoulder panel, **6.5 cm** for the încreț; it is a useful scale comparison, not a pattern to silently merge into the Arbore outfit. [Suceava museum’s regional context][bucmuseum] |
| **Fundu Moldovei / Bucovina:** “Dimitrie Gusti” National Village Museum [catrință/prişitoare, MS 01656, catalog date `3/4 XIX`][wrap]; same museum’s [Bucovina suman, MS 44356][coat]. | Make the catrință a **95 × 150 cm rectangular woven wrap**, using the overlap and edge to show how it hangs instead of modeling a cone. For an outerwear variant, cut the suman as dark fulled wool with real front and side gores: the record gives a **200 × 54 cm source panel**, **90 × 20 cm front insert** and **66 cm sleeve**. Treat these as individual object measurements, not uniform sizing. |

**First approval pass:** Compare front/side silhouettes in flat light before texturing (plain base, workwear, outerwear). Then check an elbow bend with the shoulder panel, a deep knee bend with the wrap, hand-to-prop contact, and soles in both the gameplay and dialogue cameras. Keep original wear details tied to [the cast](cast.md), e.g. Safta’s repaired sieve or Toader’s notched staff. No museum media or Blender Studio files were downloaded; the general Blender demo page was blocked here, but the specific Studio release, official bundle documentation and SVN index were accessible. The catrință provider’s Culturalia app did not render here; its museum-supplied Europeana accession and rights record did.

[obj]: https://raw.githubusercontent.com/makehumancommunity/mpfb2/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data/3dobjs/base.obj
[mpfb]: https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md
[mpfbcc]: https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.ASSETS.md
[cc0]: https://creativecommons.org/publicdomain/zero/1.0/
[studio]: https://studio.blender.org/training/stylized-character-workflow/base-meshes/
[studioblend]: https://studio.blender.org/download-source/files/f1/f119e6ba7aff3329628df042e26ea500/f119e6ba7aff3329628df042e26ea500.blend
[bundle]: https://developer.blender.org/docs/features/asset_system/asset_bundles/human_base_meshes/
[svn]: https://svn.blender.org/svnroot/bf-blender/trunk/lib/asset_bundles/human_base_meshes/
[bundlepolicy]: https://developer.blender.org/docs/features/asset_system/asset_bundles/guidelines/
[extension]: https://extensions.blender.org/add-ons/mpfb/
[makehuman]: https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.md
[packs]: https://static.makehumancommunity.org/assets/assetpacks.html
[clothmaterials]: https://static.makehumancommunity.org/assets/assetpacks/system_clothes_materials01.html
[blenderobj]: https://docs.blender.org/manual/en/4.5/files/import_export/obj.html
[face]: https://pmc.ncbi.nlm.nih.gov/articles/PMC4841760/
[skull]: https://openstax.org/books/anatomy-and-physiology-2e/pages/7-2-the-skull
[richer]: https://archive.org/details/AnatomieArtistiqueDescriptionDesFormesExtrieuresDuCorpsHumain
[who]: https://www.who.int/tools/growth-reference-data-for-5to19-years/indicators/height-for-age
[child]: https://pmc.ncbi.nlm.nih.gov/articles/PMC7452688/
[age]: https://pmc.ncbi.nlm.nih.gov/articles/PMC4841054/
[elder]: https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=EXT_ID:20871486&resultType=core&format=json
[ccby]: https://creativecommons.org/licenses/by-sa/4.0/
[vestClosed]: https://clasate.cimec.ro/Detaliu.asp?k=19611bd4584449ac99b0b7278d6087b8
[vestOpen]: https://www.europeana.eu/en/item/2048047/Clasate_235e7c5d7b8540088af5c8a69d0b8bf0
[trousers]: https://www.europeana.eu/en/item/2048047/Clasate_79b2519b11a14e8db2fa04dfdcd07c76
[shoes]: https://www.europeana.eu/en/item/2048047/Clasate_706b0f05c28040bdaf9bf05fc948f7a8
[arbore]: https://clasate.cimec.ro/Detaliu.asp?k=00da5690b9f24168870fa88be48bd48c
[nacu]: https://clasate.cimec.ro/Detaliu.asp?k=ebdcd59d4775453a9ba74f7e6e7f7265
[bucmuseum]: https://muzeulbucovinei.ro/mnb/obiective-culturale/muzeul-etnografic-hanul-domnesc
[wrap]: https://www.europeana.eu/en/item/951/Culturalia_93f1f343_6fd4_46f2_827f_e0f26da88d07
[coat]: https://www.europeana.eu/en/item/951/Culturalia_aaefd652_bc01_40e1_8f69_b32bb7e88d6a
