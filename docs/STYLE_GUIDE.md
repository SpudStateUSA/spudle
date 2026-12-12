# Spudle art style guide (F1c, locked)

Locked by Spud on Oct 31, 7:16 PM PT ("This is the art style"). Critic owns it. Every generated asset gets checked against §12.
All measurements were taken at source size: poses 1280×720 and tile 1024×1024. Anything marked **[proposed]** is not from the art. Anything marked **[guess]** is unmeasured.

## 1. Locked reference files
- `style-options/F1c_poses.png`: idle, walk, cheer, startled. This is the character master.
- `style-options/F1c_tile.png`: the iso plot master.
- `style-options/prompts.md` (the F1c section): the generation prompts. Reuse them verbatim, with F1c_poses as the image reference.
- Helpers: `style-guide/swatches.png` (palette and accents), `style-guide/bite-eye-gap.png` (§11).

## 2. Outline
- Color: core `#150801`, anti-aliased into `#2d1202`. It's warm near-black, never pure `#000` and never gray.
- Weight: measured on 48 cross-sections of body edges. Median **3 px**, clean-edge range 2–4 px. Character height is 364 px, so that's **0.8% of character height** (0.55–1.1%).
- The weight is uniform: no taper and no line-weight drama. Interior lines (stitches, mouth, brow) use the same ink and the same weight or thinner.
- One closed outline around the whole silhouette. No sketchy double lines.

## 3. Shading
- Flat cel shading: one base, one shadow and one small highlight per material, which is 3 tones. Speckle spots `#633e14` sit on top.
- No gradients, no dithering, no specular or wet gloss, no rim light.
- The shadow is one soft-edged crescent on the lower and left side of the body. The highlight is a broad, lighter area toward the upper right (§8).

## 4. Palette
k-means on the foreground pixels only (16 clusters). "% fg" is the share of non-background pixels.

| Role | Hex | % fg poses | % fg tile |
|---|---|---|---|
| Skin light | `#b5772f` | 28.1 | 12.6 (`#ae712c`) |
| Skin mid | `#a96d28` | 16.9 | n/a |
| Skin mid-dark | `#915b22` | 7.2 | 3.2 (`#9b6326`) |
| Skin shadow | `#814e17` | 12.0 | n/a |
| Skin spots | `#633e14` | 2.6 | n/a |
| Outline core | `#150801` | 4.9 | 1.6 (`#1e0f02`) |
| Outline AA / dark ink | `#2d1202` | 6.8 | 2.7 (`#321b05`) |
| Eye white / teeth | `#f8efda` | 3.2 | 1.3 |
| Under-eye (zombie bag) | `#625c2e` | 2.9 | n/a |
| Patch / sprout green | `#6e802f` | 1.7 | n/a |
| Bite flesh (cream) | `#e9d3ab` | 2.7 | 1.0 (`#efd5a6`) |
| Fertilizer brown (base / highlight / shade) | `#c08850` / `#e2b57f` / `#a06e40` | 6.06 / 4.50 / 5.78 vs HUD `#1a120b` | 4.23 / 3.14 / 4.03 vs badge `#3a2a1c` |
| Soil light | `#805529` | n/a | 15.1 |
| Soil mid | `#734d25` | n/a | 20.5 |
| Soil dark / furrow | `#61411f` / `#53381a` | n/a | 17.9 / 11.9 |
| Grass tufts | `#6e762c` | n/a | 3.8 |
| Generator bg (removed on export) | `#f1f1f1` | 77.6% of frame | 68.5% of frame |

Palette tolerance **[proposed]**: an asset's dominant skin cluster should land within ΔE2000 ≤ 8 of `#b5772f`.

**Rarity accents [proposed, not from the art].** They're for UI frames, glows and labels, never for character skin. The dark UI bg `#1a120b` is also [proposed]: it's the outline brown, lifted.

| Rarity | Hex | vs UI bg `#1a120b` | vs skin `#a96d28` |
|---|---|---|---|
| Common (bone) | `#b8b2a6` | 8.77:1 AAA | 2.03:1 fail |
| Uncommon (fresh green) | `#7fc24a` | 8.56:1 AAA | 1.98:1 fail |
| Rare (cold blue) | `#4aa3df` | 6.69:1 AA | 1.55:1 fail |
| Epic (violet) | `#b77be6` | 6.16:1 AA | 1.42:1 fail |
| Legendary (lemon gold) | `#ffe14d` | 14.21:1 AAA | 3.29:1 UI-AA only |

All five pass AA on the dark UI. Four fail against skin, which is expected for a mid-tone. **Rule: an accent never touches skin directly.** Always separate them with the 3 px `#150801` outline or the UI bg. Uncommon is brighter and yellower than patch green `#6e802f` so the two don't read as the same color. Legendary is pushed to lemon rather than orange so it doesn't merge with the russet.


**Approved UI accents (Nov 1, 2026, Critic r1).** These are for UI only, never character skin.

| Role | Hex | Cream #f8efda label contrast |
|---|---|---|
| Primary button green | `#426e20` (hover `#477524`, pressed `#355a1a`, lip `#2c4a15`) | 5.27:1 / 4.78 / 6.98 |
| UI red (health, battle fist) | `#e0545a` (shadow `#b23a40`, hl `#f08a8e`) | n/a (not a label bg) |
| Danger/Quit button | `#a04a3a` (pressed `#7a3a2e`) | 5.19:1 |
| Gold (coin, XP) | `#ffe14d` / shade `#d9a521` | n/a |

## 5. Proportions and silhouette
Measured with arms clear of the body (cheer and startled), at source px:
- **Body** (no sprout or legs): about 193 w × 275 h, so **H:W ≈ 1.43**. It's a pear or egg shape, widest at 70–75% of the body height. The top is narrower: 52 px wide at 4% down and 116 px at 15% down.
- **Full figure** with sprout and legs: 359–364 px tall. Body = 76% of it. Legs and feet ≈ 13% (49 px). Sprout ≈ 11% (40 px), and it's always a single 2-leaf sprout.
- **Eyes:** sclera width 31–38 px, which is **16–20% of body width**. The wide startled eye is 42 px (22%). Center-to-center spacing is 62–65 px, or **32–34% of body width**. The eye centerline sits **≈36% down the body** from the top (cy 294–309).
- **Limbs** are thin noodles, about 10% of body width [guess, unmeasured], with mitten hands. Arm span reaches up to **1.63× body width** (startled bbox 317 vs body 193). Raised arms in cheer reach the top of the head and stay level with it.
- **Asymmetry is the character:** the viewer-left eye droops with a heavy olive bag, the viewer-right eye is round, the stitches are on the viewer-left cheek, the patch is on the lower viewer-right, and the bite is upper right.
- **Silhouette test:** fill the alpha solid black and scale to 64 px tall. It has to read as a pear plus sprout plus two limbs. Fail it if it reads as a blob, a ball or a humanoid.

## 6. Face and zombie vocabulary (goofy, not gory)
- **Eyes:** one droopy half-lid eye with an `#625c2e` bag, and one round eye with a small dot pupil. Expressions come from the lids, never from bloodshot veins.
- **Mouth:** a wide D-shaped grin. The interior is dark `#2d1202` with a pink tongue, and there are **2 square teeth with a gap**. Never more than 2 teeth on screen. No crooked fangs and no drool.
- **Stitches:** one short cross-stitch line of 3–4 Xs, in outline ink.
- **Patch:** one square `#6e802f` patch with stitch ticks, on the lower right.
- **Bite:** a notch in the head outline with rounded tooth scallops, a cream `#e9d3ab` rim, and a pink fertilizer nested inside, sitting below the original outline. It is not a fertilizer sitting on top like a hat (that was F1b).
- **Banned:** blood, pools, drips, exposed guts or bone, realistic wounds, veins, warts, ooze, slime, eyeballs on stalks, and extra eyes.

## 7. View angles
- **Characters:** 3/4 front, turned slightly to the viewer's right, feet on one ground line.
- **Plots:** iso diamond. Measured edge slopes are 0.62–0.69, so **≈32–35°. That's not 2:1 iso (26.57°).** The diamond spans 976 px wide and ≈642 px high (W:H ≈ 1.52:1), with a visible soil thickness on the two front faces. The furrows run parallel to the upper-left/lower-right edges. The border is rounded soil edging with grass tufts and pebbles, and **no stone border.**
- **Decision needed:** if tiles have to snap to a Godot TileMap, regenerate or warp them to a true 2:1 diamond **[proposed]**. Otherwise lock 1.52:1 and build the TileSet to it.
- **LOCKED (Lil Spud call, Oct 31, 7:27 PM PT): true 2:1 isometric** (26.57°, tile width = 2× height, Godot TileSet standard). Plot masters: `style-options/plot_empty.png`, `style-options/F1d_tile.png`. Generated plots get warped with `tools/iso_warp.py` and checked with `tools/measure_diamond.py`. The §12.12 target slope is now 0.5 ±0.03.

## 8. Lighting
- The key light is **upper right**. Skin luminance is right > left by 7–17% (idle 297 vs 322, walk 288 vs 336) and top > bottom by 29–38% (cheer 386 vs 300, startled 395 vs 286).
- There are no cast shadows on the characters, and there is no colored or rim light.

## 9. Background and export (Godot 4)
- The masters have **no alpha** (RGB) and sit on a flat `#f1f1f1`, with corners measured at 239–251.
- Export: **RGBA PNG, transparent background, sRGB**, with no light-gray fringe left on the outline. Generate on a flat bg, then key it out. The fringe check is in §12.
- **[proposed] sizes:** character sprite 512×512 canvas with the figure at 80–85% of canvas height and ≥16 px transparent padding; icons 128 and 64 (downscaled from 512, Lanczos); plot tile 512 wide, trimmed to the diamond. Godot import: Filter Linear with mipmaps on (this is not pixel art), and Fix Alpha Border on.
- Anchor characters bottom-center, at the feet, for the ground line.
- **Masters keyed via `tools/key_bg.py`** (Oct 31): flood-fill bg key from the edges, a 2 px unmixed soft edge, speck removal, trim/pad, blob-based pose split, and `--canvas 512`. Output goes to `export/`.

## 10. Off-model (from the rejected options)
- **Pixel-art rendering, nearest-neighbor or dithered:** A, B, D, E1, E2, F2.
- **Bulky green or green-mottled body:** F1_shambler (shows in contact_sheet_F).
- **Ooze, slime or drips:** A, B, C, E1, and F1 (the green drool).
- **Warts, veins, gross-out close-up:** C.
- **Eye-stalks, extra eyes, bone stalks:** A, B, C, E1.
- **Purple bruise skin:** B, E1.
- **Stone plot border or square plot:** F2_tile, D_tile. Square or blocky plots: A, B, C tiles.
- **Dark, moody bg or rim light:** D, E1, E2.
- **Monster or humanoid body** (hulking torso, clawed hands, toothy maw): A, B, C, D, E1.
- **Fertilizer sitting on top like a hat:** F1b [per prompts.md; not re-viewed].

## 11. Bite-to-right-eye gap: call
The gap is measured edge-to-edge, from the cream or pink bite region to the sclera of the viewer-right eye:

| Pose | Gap px | % of body width (193) |
|---|---|---|
| Idle | 24.1 | 12.5% |
| Walk | 26.3 | 13.6% |
| Cheer | **10.8** | **5.6%** |
| Startled | **11.2** | **5.8%** |
| Tile (at tile scale) | 16.8 | ≈5.8% (scale ×1.5, [guess] via eye spacing) |

The cause: in cheer and startled the round eye opens taller (sclera 30 px high vs 16 px), and its top climbs into the bite.

**Call: nudge it.** In cheer, startled and the tile, move the bite **≈13 px (7% of body width) up and right along the head outline**, and don't shrink the eye. The rule: **bite-to-eye gap ≥ 12% of body width** in every pose. Idle and walk already pass. See `style-guide/bite-eye-gap.png`.

## 12. Batch checklist (any fail = reject or regen)
1. RGBA PNG with a transparent bg, and no pixel with alpha > 0 and RGB within 10 of `#f1f1f1` touching the outline.
2. Outline is warm near-black (R ≤ 0x30, B ≤ 0x0a) and 0.55–1.1% of character height.
3. Cel shading at ≤ 3 tones per material. No gradient bands, dithering or gloss.
4. Dominant skin within ΔE ≤ 8 of `#b5772f` [proposed tolerance]. There is no green skin.
5. Body H:W is 1.3–1.6 (master 1.43) [proposed band].
6. Eye sclera width is 16–22% of body width, and spacing is 30–36%.
7. Asymmetry is intact: droop eye with a bag on the viewer-left, round eye on the right, stitches on the left, patch on the right, bite upper right with the fertilizer inside.
8. Teeth ≤ 2. No blood, gore, ooze, warts, veins or extra eyes.
9. Bite-to-eye gap ≥ 12% of body width.
10. Silhouette at 64 px reads as pear + sprout + limbs.
11. Light comes from the upper right: right half luminance ≥ left half, and top ≥ bottom.
12. Plot tiles: diamond edge slope matches the locked angle (≈0.62–0.69, or 0.5 if 2:1 is adopted) ±0.03, there's no stone border, and the soil hexes are within the §4 soil set.
13. Padding ≥ 16 px. The canvas matches the §9 size, anchored bottom-center.
