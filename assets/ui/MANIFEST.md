# Spudpocalypse UI final parts, MANIFEST (round 3, after Critic r2)
RGBA PNGs at **2x**. Ink #150801. Strokes: 6 px outer and glyph, 4 px inner rims, 18 px logo text only. Radii: 32 buttons and pills, 24 panels, 16 inner panels and controls. Light comes from the upper right, with 3-tone cel shading. Font: Lilita One (OFL 1.1). All-caps labels use +6% tracking (`theme_override_constants/outline_size` 6; set letter spacing via FontVariation `spacing_glyph` = 0.06 × size). Smallest label size is 22 px @1x. Rebuild with `python3 build.py`, then `python3 sheet.py`. Contrast figures are in `contrast.txt`.

| File | Size | Godot use / 9-slice margins (2x) |
|---|---|---|
| `bars/bar_fill_growth.png` | 496×40 | TextureProgressBar texture_progress, margins 16 L/R, 16 T/B (offset 8,8) |
| `bars/bar_fill_health.png` | 496×40 | TextureProgressBar texture_progress, margins 16 L/R, 16 T/B (offset 8,8) |
| `bars/bar_fill_xp.png` | 496×40 | TextureProgressBar texture_progress, margins 16 L/R, 16 T/B (offset 8,8) |
| `bars/bar_frame.png` | 512×56 | TextureProgressBar texture_over, margins 24 |
| `bars/bar_track.png` | 512×56 | TextureProgressBar texture_under, stretch margins 24 L/R, 24 T/B |
| `buttons/btn_battle_disabled.png` | 480×128 | BATTLE button variation, red fist baked at left (content_margin_left 112) |
| `buttons/btn_battle_hover.png` | 480×128 | BATTLE button variation, red fist baked at left (content_margin_left 112) |
| `buttons/btn_battle_normal.png` | 480×128 | BATTLE button variation, red fist baked at left (content_margin_left 112) |
| `buttons/btn_battle_pressed.png` | 480×128 | BATTLE button variation, red fist baked at left (content_margin_left 112) |
| `buttons/btn_danger_disabled.png` | 480×128 | Quit / destructive only |
| `buttons/btn_danger_hover.png` | 480×128 | Quit / destructive only |
| `buttons/btn_danger_normal.png` | 480×128 | Quit / destructive only |
| `buttons/btn_danger_pressed.png` | 480×128 | Quit / destructive only |
| `buttons/btn_green_disabled.png` | 480×128 | Primary Button only (HARVEST, RESUME, MUTATE). StyleBoxTexture normal/hover/pressed/disabled |
| `buttons/btn_green_hover.png` | 480×128 | Primary Button only (HARVEST, RESUME, MUTATE). StyleBoxTexture normal/hover/pressed/disabled |
| `buttons/btn_green_normal.png` | 480×128 | Primary Button only (HARVEST, RESUME, MUTATE). StyleBoxTexture normal/hover/pressed/disabled |
| `buttons/btn_green_pressed.png` | 480×128 | Primary Button only (HARVEST, RESUME, MUTATE). StyleBoxTexture normal/hover/pressed/disabled |
| `buttons/btn_soil_disabled.png` | 480×128 | Secondary Button (PLANT, SETTINGS) |
| `buttons/btn_soil_hover.png` | 480×128 | Secondary Button (PLANT, SETTINGS) |
| `buttons/btn_soil_normal.png` | 480×128 | Secondary Button (PLANT, SETTINGS) |
| `buttons/btn_soil_pressed.png` | 480×128 | Secondary Button (PLANT, SETTINGS) |
| `coin/coin_potato.png` | 256×256 | Currency coin, large |
| `controls/arrow_left.png` | 96×96 | UI Scale selector Button icon |
| `controls/arrow_right.png` | 96×96 | UI Scale selector Button icon |
| `controls/cooldown_overlay.png` | 128×128 | ability slot cooldown (TextureProgressBar radial) |
| `controls/resource_pill.png` | 256×80 | HUD counter backing, margins 36 L/R |
| `controls/slider_knob.png` | 64×64 | HSlider grabber / grabber_highlight |
| `controls/toggle_off.png` | 192×96 | CheckButton checked/unchecked (96×48 @1x) |
| `controls/toggle_on.png` | 192×96 | CheckButton checked/unchecked (96×48 @1x) |
| `icons/glyph_brain.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_coin.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_crew.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_fist.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_fist_battle.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_flask.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_gear.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_map_pin.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_seed.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_shield.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/glyph_sprout.png` | 128×128 | bare glyph for counters and inline icons |
| `icons/icon_brain.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_coin.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_crew.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_fist.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_flask.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_gear.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_map_pin.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_seed.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_shield.png` | 128×128 | TextureButton / HUD round button |
| `icons/icon_sprout.png` | 128×128 | TextureButton / HUD round button |
| `logo/spudle-wordmark.png` | 1116×436 | Title wordmark 1x |
| `logo/spudle-wordmark-2x.png` | 2232×872 | Title wordmark 2x |
| `title/title_bg.png` | 2520×1080 | Title background plate |
| `panels/card_common.png` | 192×192 | RarityCard_* variation, margins 40 |
| `panels/card_epic.png` | 192×192 | RarityCard_* variation, margins 40 |
| `panels/card_legendary.png` | 192×192 | RarityCard_* variation, margins 40 |
| `panels/card_rare.png` | 192×192 | RarityCard_* variation, margins 40 |
| `panels/card_uncommon.png` | 192×192 | RarityCard_* variation, margins 40 |
| `panels/panel_frame.png` | 192×192 | Panel `panel` StyleBoxTexture, margins 48 all |
| `panels/panel_plain.png` | 192×192 | inner Panel / HUD backing, margins 32 |
| `panels/tooltip.png` | 128×128 | TooltipPanel `panel`, margins 32 |
| `panels/tooltip_pointer.png` | 64×32 | TextureRect under tooltip |

Total: 61 parts.

## Button roles
- Green is the primary action and appears once per screen. Soil is secondary. Battle is soil plus the red fist. Danger is for Quit only.

## Theme plan: `res://ui/spud_theme.tres`
```
default_font LilitaOne + FontVariation(spacing_glyph=+6% for caps), default_font_size 28 (min 22)
Label: font_color #f8efda, outline #150801, outline_size 6
Button: StyleBoxTexture btn_green_*; variations SecondaryButton(btn_soil_*), BattleButton(btn_battle_*), DangerButton(btn_danger_*)
Panel/PanelContainer: panel_frame (48), content_margin 40
TooltipPanel: StyleBoxFlat cream #f8efda, border #150801 width 2, corner 16; TooltipLabel font_color #150801, outline 0
HSlider: slider=bar_track, grabber_area=bar_fill_growth, grabber=slider_knob
CheckButton: toggle_on / toggle_off
HealthBar/GrowthBar/XPBar: TextureProgressBar scenes
RarityCard_{common..legendary}: card_*
```
Import: Filter on, Mipmaps on, Lossless. Stretch canvas_items, base 1920×1080, assets at 0.5 scale.

## Contrast (cream #f8efda label)
```
btn_green_normal	#426e20	5.27:1 vs #f8efda
btn_green_hover	#477524	4.78:1 vs #f8efda
btn_green_pressed	#355a1a	6.98:1 vs #f8efda
btn_green_disabled	#8a7f6c	3.44:1 vs #f8efda
btn_soil_normal	#8a5a2b	5.13:1 vs #f8efda
btn_soil_hover	#946231	4.53:1 vs #f8efda
btn_soil_pressed	#6e4520	7.24:1 vs #f8efda
btn_soil_disabled	#8a7f6c	3.44:1 vs #f8efda
btn_battle_normal	#8a5a2b	5.13:1 vs #f8efda
btn_battle_hover	#946231	4.53:1 vs #f8efda
btn_battle_pressed	#6e4520	7.24:1 vs #f8efda
btn_battle_disabled	#8a7f6c	3.44:1 vs #f8efda
btn_danger_normal	#a04a3a	5.19:1 vs #f8efda
btn_danger_hover	#a85040	4.72:1 vs #f8efda
btn_danger_pressed	#7a3a2e	7.42:1 vs #f8efda
btn_danger_disabled	#8a7f6c	3.44:1 vs #f8efda
primary green #426e20 vs uncommon #7fc24a: 2.79:1
```
The disabled state (3.44:1) is exempt under WCAG for inactive controls.

## Open issues
- Critic r2 fixes: logo canvas is 1400×340 with the art shifted +40 and the sprout rooted in the 'o' of 'po' (x 658); green buttons have a 4 px #a6dd78 inner rim; the gear is one merged silhouette with a single 6 px outline; btn_battle has a 4 px #b23a40 lip.
- The farm check still shows the leftover title blob in the mockup background (not a kit part).