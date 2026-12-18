# Intro, race select and customization

All of this lives in `src/ReplicatedFirst/HollowIntro` (a LocalScript in ReplicatedFirst,
so it shows before the rest of the game loads).

| File | Role |
| ---- | ---- |
| `init.client.luau` | Orchestrates the flow, skip, error fallback and completion signal. |
| `Config.luau` | All data: text, timing, palette, sprites, rain, races, customization options, sounds, hints. |
| `Pixel.luau` | Pixel-art toolkit: sprites from strings, palette swaps, silhouettes, circles, crescents, rings, ruins, dunes, skyline. |
| `Stage.luau` | The ScreenGui and shared effects: scenes, flash, shake, particles, bursts, shockwaves, rain, labels, panels, buttons, input actions. |
| `Battle.luau` | Title card and the opening fight. |
| `RaceSelect.luau` | Race cards (Shinigami, Hollow, Quincy), card backdrops, race sprites. |
| `Customize.luau` | Customization for the chosen race. |

## Sequence

The cast and staging are original. KAZE is the player-side swordsman and THE SOVEREIGN is an
ivory-and-gold crowned emperor. The mood is a lone swordsman facing an untouchable ruler in
rain over a freshly ruined city. No shots, choreography or text are taken from the reference
recordings.

| # | Beat | Config.Timing |
| - | ---- | ------------- |
| 1 | **Title card.** HOLLOW PIXEL stamps in over light rain, then the subtitle appears. Any key shortens the hold. | `TitleStamp`, `TitleHold` |
| 2 | **Cut to black.** | `CutToBlack` |
| 3 | **Reveal.** A storm sky over two parallax layers of broken white walls with dark roof caps, plus smoke, embers and heavy diagonal rain. KAZE hovers mid-air and lightning flashes. | `Reveal` |
| 4 | **The rival.** After the next lightning flash, THE SOVEREIGN is simply standing on the ruins, pale-blue blade glowing, name tag shown. | `RivalArrives` |
| 5 | **Blocked strike.** KAZE lunges. Sparks and a shockwave, but the Sovereign doesn't move, and KAZE is knocked back. | `BlockedStrike` |
| 6 | **Release.** The screen sinks to black, KAZE turns into a white silhouette, RELEASE stamps in, and he reappears in his released form (white hair, crimson-lined half-cape, burning blade). The rain around him is pushed away. | `Release` |
| 7 | **Flash step.** KAZE vanishes, leaving crimson afterimages. The rain in a ring around him freezes pale and blinks out, and the hole stays empty. He reappears in front of the Sovereign and clears another hole. | `FlashStep`, `Config.Rain.FreezeRadius` |
| 8 | **Final clash.** A crimson crescent hits the pale blade, followed by a one-frame impact (white world, black silhouettes), all rain cleared, a big shockwave and shake. | `FinalClash` |
| 9 | **White-out**, fading into race select. | `WhiteOut` |

SKIP (top-right button, Tab, or gamepad Y) jumps from steps 1 to 9 straight to race select.

## Race select

Arrancar is not a starting race. It is the Hollow's evolved form (`Config.Races` Hollow `Evolution = "Arrancar"`). In the combat prototype, the Hollow's Release (EVOLVE) turns it into the arrancar. A future progression system can make that evolution permanent.

There are three cards, each with its own backdrop, sprite and accent colour:

| Race | Backdrop | Accent |
| ---- | -------- | ------ |
| Shinigami | moonlit ruined city | spirit blue |
| Hollow | night desert, crescent moon | crimson |
| Quincy | night city under pale-blue light columns | sky blue |

- **Focus:** the card lifts, loses its dim overlay and gets a thick accent border. A glow blooms behind it, and the whole screen and the heading tint to that race.
- **Select:** an accent-coloured flash, the glow goes full, and particles rise. Then it moves on to customization.
- **Controls:** mouse hover to focus and click to choose. Arrows, A/D or the D-pad move the focus. Enter, Space or gamepad A choose. On touch, the first tap focuses and the second chooses.

## Customization

- **Layout:** the left panel has CUSTOMIZE, the race badge, the option rows, CHANGE RACE and CONFIRM. On the right is a preview of the race's backdrop and sprite, with an aura glow and particles.
- **Options** are per race, in `Config.Races[n].Options`. Each is a palette swap on a sprite colour key:
  - Shinigami: hair, eyes, sash, aura
  - Hollow: markings, eyes, body, aura
  - Quincy: hair, trim, bow, aura
  - `aura` is special: it colours the preview glow and particles.
- **Controls:** Up/Down (W/S, D-pad) pick a row and Left/Right (A/D) change it, or click the `<` `>` buttons. Enter, Space or gamepad A confirm (on an option row this jumps to CONFIRM). Backspace or gamepad B goes back to race select, or click CHANGE RACE.
- Going back keeps the previously chosen race focused.

## Completion and integration points

On CONFIRM, the overlay fades out, CoreGui is restored, and:

- The player attribute `IntroFinished` is set to `true`. This is the same signal as before.
- `ReplicatedFirst.IntroFinished` (BindableEvent) fires with
  `{ race = "Shinigami" | "Hollow" | "Quincy", choices = { [optionName] = index }, colors = { [key] = "#RRGGBB" } }`.
  It fires with `nil` if the intro is disabled or crashed.
- The player attributes `Race` and `Customization` (JSON) are set **on the client only**.

**Nothing is saved.** The project has no server scripts, RemoteEvents or DataStores. To make the
choice stick:

1. Create a RemoteEvent named `SubmitCharacter` in ReplicatedStorage. The name is set in `Config.SubmitRemoteName`.
2. The intro already fires it with the payload above if it exists.
3. In a server script, validate the payload: the race must be one of the three, and each choice index must be within range for that race's options in Config. Then save it with DataStoreService and set server-side attributes.

If any script error happens anywhere in the flow, it's caught, logged with `warn`, and `finish(nil)`
closes the overlay so the player is never stuck behind it.

## Illustrated art

The characters, battle background and attack effects are original images generated with ForgeGUI and uploaded to the owner's Roblox account. Their IDs are in `Config.Images`.
- **Fallback:** any entry left as `""` falls back to the pixel-block sprite of the same name.
- **Mirroring:** images are flipped through a negative `ImageRectSize` so the player side faces right and the rival faces left (`Config.ImageFacing`).
- **Effects:** `FxSlash`, `FxCrescent`, `FxArrow`, `FxPaleBlade`, `FxClaw` and `FxImpact` are animated with tweens by `Stage:slashFx`, `Stage:projectileFx` and `Stage:impactFx`. Slashes snap in, sweep and fade. Projectiles fly to the target and end in an impact burst.
- **Customization:** illustrated races only offer AURA for now, because a painted image can't have per-part palette swaps. Real hair and outfit choices need one image per variant.

## Limits

- There are no image assets. Everything is drawn with GUI Frames (merged horizontal runs) and
  gradients, so the backgrounds are procedural pixel scenes rather than painted illustrations.
  For painted backdrops, upload images and swap the `RaceSelect.backdrop` / ruins layers for ImageLabels.
- Customization is limited to palette swaps on the pixel sprites. There's no 3D avatar or
  character-model system in the place yet.
- All sound slots in `Config.Sounds` are empty, so the intro is silent until IDs are added.
