# Settings

Settings is a full-window card with five tabs. Video changes the window size. Controls lists the spare keys and can rebind them.

## Sub-features

- `settings-open` opens the card from the Settings button and from Esc.
- `settings-resolution` picks listed sizes (1280×720 through native) without changing the chosen window mode; Video labels **Windowed**, **Borderless fullscreen**, and **Exclusive fullscreen** separately. `SettingsApply.apply_display` sets mode first, window size/position in windowed, borderless fills the current screen; `content_scale_size` stays at the 1920×1080 base in all modes. `user://logs/display.log` gets apply+settle lines (main window only; deduped). `settings_tests.gd` covers mode×resolution, borderless position, and UI `item_selected`.
- `settings-fps-cap` sets **30 / 60 / 120 / 144** only. Legacy `fps_cap` **0** (old Unlimited) in `settings.cfg` is migrated to **60** on load. Finite caps set `Engine.max_fps` to the chosen value (when the cap is below monitor refresh, VSync is turned off so the cap can stick on GL Compatibility). FPS caps are covered in `settings_tests.gd` and the settings tab chrome in `run_tests.gd`.
- `settings-controls` shows Skip ahead, Huddle, and Cheer.
- `settings-close` returns to the farm.
- `save-transfer` opens from the farm **Save data** button (not the Video tab). Copy exports a checksummed base64 string; Import pastes a string after backing up the on-disk save. Away welcome copy uses `Farm.offline_cap_label` (same cap as offline sim).
- `settings-esc-farm` On the farm with no other overlay open, **Esc** toggles this menu open and closed (second Esc or **Resume** returns to play; Quit is only from the title or explicit Quit control). Dismiss an open card first. Otherwise Esc closes that card instead.

## How to get to it (user POV)

- Click `Settings`.
- Press `Esc` when no other card is open.
- Click `Video`, `Controls`, or another tab.
- Click `Close`.

## Driving it with drive.sh

Preconditions:

- The window was started by this drive.
- The virtual screen is 3840x2160, so both resolutions are in the list.

- **Open.** Click `SettingsButton`. `SettingsMenu` is visible.
- **Choose the size.** Click `Tab_video`. On `Resolution`, choose `1280 x 720` or `3840 x 2160` to match the journey argument. The next screenshot is exactly that many pixels.
- **Read the spare keys.** Click `Tab_controls`. The labels `Skip ahead`, `Huddle`, and `Cheer` are visible, with `Bind_start_or_skip_battle`, `Bind_ability_1`, and `Bind_ability_2`.
- **Close.** Click `SettingsClose`. `SettingsMenu` is hidden and the field is usable.
- **Proof.** `settings-controls-<width>x<height>.png` shows the Controls tab at the requested size.

## Gotchas

- Esc opens settings when no collection, lab, or rebirth card is open.
- A resolution the screen cannot fit is absent from the list. That is a failed precondition, not a pass.
- Rebinding is listed so a later run can press a key and cancel with Esc. The milestone journey checks that the rows are present. It does not change the bindings.
- The Audio sliders drive Master, Music, SFX, UI, and Ambience. Music, SFX, UI, and Ambience each have a cue. The field starts the music bed and the ambience bed. The Settings button eases the card and plays the panel sound. Esc opens the same card without that ease. Reduced flashing is off in a fresh file. When it is on, it blocks that ease, the hover and press scale, the harvest motion, the hit flash, and screen shake even if Screen shake stays checked. This journey does not flip that checkbox.
