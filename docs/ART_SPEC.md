# Potato sprite sheets

The look is a clean cartoon. Bold dark outlines, flat color with one soft highlight, and a muted autumn graveyard palette. The potatoes are goofy. They are not gory and they are not pixel art.

Placeholder strips and the final generated art use the same sheet. A type that misses a state, a frame count, or the pivot will fail `AnimLibrary.validate`.

## Sheet

Each state is one horizontal strip. Frames sit edge to edge. There is no padding and no second row.

- Draw each frame at 2x the size it appears on the 1920x1080 layout. A frame is 256 to 512 pixels square. The placeholders use 256.
- Transparent PNG.
- The pivot is the bottom center, the feet. For a 256 frame that point is `(128, 256)`.
- The project filters textures with linear sampling and mipmaps, so the picture stays smooth at 4K and when the window is 1280x720.
- Keep the outline weight and the feet pivot the same on every frame, or the bob and the harvest pop will slide.

File name: `assets/placeholders/anim/<type_id>_<state>.png`. The path, the frame size, and the pivot are also stored on the type in `data/zombie_types.json`.

## States

| State | Frames | FPS | Loop | What it shows |
| --- | --- | --- | --- | --- |
| idle | 6 | 6 | yes | A small squash and sway. Plots start on different frames so the field does not move together. |
| grow | 6 | 8 | no | The spud sprouts from the diamond tile. The game scrubs this strip from the plot timer. |
| ready | 6 | 8 | yes | A soft bounce once the plot can be scooped. |
| harvest | 6 | 12 | no | The spud pops off the tile. |
| walk | 6 | 8 | yes | A lean. The farm does not play this strip. |
| attack | 6 | 10 | no | A lunge. The farm does not play this strip. |
| hit | 6 | 10 | no | A recoil. The farm does not play this strip. |
| death | 6 | 6 | no | The spud sinks. The farm does not play this strip. |

Walk, attack, hit, and death stay in the strip data. The farm plays grow, ready, and harvest. Reduced flashing turns off the extra hit flash. Screen shake stays its own toggle.

The farm grid is isometric. Each plot sits on a diamond tile. The sprite's feet meet the middle of that diamond.

## Motion settings

Reduced flashing turns off the harvest squash, the dirt particles, the hit flash, and the ready bob. Screen shake is a separate toggle. Both live in the video settings and are stored in `user://settings.cfg`.
