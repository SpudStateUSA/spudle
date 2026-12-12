# Spudle UI kit, direction A (draft, Nov 1 2026)
Status: concept mockups only. Final cut-out assets wait for Spud's pick, then Critic review.

## Look
Chunky rounded cartoon UI that matches F1c. Panels are dark soil-brown with a 3 px warm-ink outline and a wood/soil bevel frame with rivets. Buttons are zombie green with flat cel shading. Text is a bold rounded display font, and lemon gold is the pop accent for currency and XP.

## Palette
| Role | Hex |
|---|---|
| Outline ink | #150801 (AA #2d1202) |
| Panel bg | #1a120b |
| Panel frame / soil | #734d25 / #805529 / #53381a |
| Primary button (zombie green) | #7fc24a, hover #9bd85f, pressed #5a8f2e, disabled #8a7f6c |
| Secondary button (soil) | #8a5a2b |
| Danger/quit (muted red-brown) | #7a3a2e |
| Text light / bone | #f8efda |
| Health bar | #e0545a |
| Growth bar | #7fc24a |
| XP / coin / legendary | #ffe14d (coin shade #d9a521) |
| Rarity frames | bone #b8b2a6, green #7fc24a, blue #4aa3df, violet #b77be6, gold #ffe14d |
| Fertilizer brown (icon base / highlight / shade) | #c08850 / #e2b57f / #a06e40 |

## Font
**Lilita One** (Google Fonts, SIL Open Font License 1.1, free to embed in a commercial game). File: `ui/LilitaOne-Regular.ttf`. Use it for titles and buttons with a #150801 outline (Godot: Label `outline_size` 4–6 at 1080p). For small body text, pair it with **Nunito** (OFL) if Lilita feels cramped below about 16 px.

## Parts (ui_kit_sheet.png)
- Button: normal / hover / pressed (+2 px down, darker) / disabled
- Panel: dark center, beveled frame, corner rivets (9-slice)
- Tooltip: cream #f8efda box with a pointer and ink outline
- Bars: health, growth, XP (outlined dark track plus fill)
- 8 round icons: gear, sprout, fertilizer, flask, shield, fist, crew, map pin
- Coin: gold potato-shaped token with a sprout emblem
- Mockup extras: resource pills (coin/fertilizer/seed), rarity cards, slider, toggle, arrow selector, ability slot with cooldown overlay, title banner

## Path to Godot (later)
1. Redraw or clean up each part as a flat vector (SVG/Inkscape). Export at 4K-base scale (2x of 1080p) as PNG and let `canvas_items` stretch handle 1080p/1440p/4K.
2. Panel → `StyleBoxTexture`, with texture margins about 24 px at 1080p (corner and rivet zone) and `axis_stretch` = tile_fit for the frame.
3. Buttons → 4 `StyleBoxTexture`s (normal/hover/pressed/disabled) on Button; pressed uses `content_margin_top` +2.
4. Bars → `TextureProgressBar` (under = track, progress = fill, over = outline), using 9-patch stretch.
5. Everything goes in one `res://ui/spud_theme.tres` Theme (default font Lilita One plus outline color #150801, colors, styleboxes) set on the root Control.
6. Icons are 64 px (128 px @4K) on a shared round badge, so one atlas.

## Self-review (one pass)
- Fixed: farm title misspelled (old name with a z) (re-lettered in Lilita One); stray "16:9" text on a battle ability slot (replaced with a 3s cooldown).
- OK: warm-ink outlines on panels, buttons, icons. Accents never touch skin directly. Big labels are readable at phone size.
- Known mismatches for the cut-out stage: the pause mockup background is a semi-painterly farm (it's only a blurred backdrop, but the real one should be our F1c farm). Several in-panel outlines are thinner than 3 px. The farm mockup's plot spuds are squat, not slim; that's character art, not UI. The weed enemy is a bit gross-leaning (rough roots, open mouth), so tone it down in the sprite batch. The pause title uses a different green shade than the buttons, so lock it to #7fc24a.
