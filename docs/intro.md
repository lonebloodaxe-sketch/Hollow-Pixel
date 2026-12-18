# Intro, race select and the universal avatar

All of this lives in `src/ReplicatedFirst/HollowIntro`. It is a LocalScript in ReplicatedFirst,
so it shows before the rest of the game loads.

| File | Role |
| ---- | ---- |
| `init.client.luau` | Runs the flow, skip, the error fallback and the completion signal. |
| `Config.luau` | All tunable data: text, timing, clash meeting points, palette, image ids, races, avatar options and colours, animation id slots, sounds, hints. |
| `Pixel.luau` | Pixel-art toolkit: sprites from strings, palette swaps, silhouettes and procedural shapes. |
| `Stage.luau` | The ScreenGui and shared effects: scenes, flash, shake, particles, shockwaves, rain with freeze holes, labels, panels, buttons, input actions, image characters and attack FX. |
| `Battle.luau` | The title and KAZEA's opening with the CLASH button. `buildRuins` is also used by combat. |
| `RaceSelect.luau` | Emblem race cards, race environments and the select/confirm/back flow. |
| `Customize.luau` | Universal avatar customization, themed by the chosen race. |
| `Avatar.luau` | Composes and animates the universal avatar (idle and slash frames). Also holds the animation-id integration point. |
| `AvatarArt.luau` | Pixel data for the avatar: body poses, hair styles, coat and scarf overlays. |

## Flow

1. Title over the illustrated map.
2. KAZEA's opening on the illustrated rainy sky, with the CLASH button.
3. Race select: Shinigami, Hollow or Arrancar.
4. Universal avatar customization. You can go back to race select from here.
5. Finish: the overlay fades out, CoreGui comes back, and `IntroFinished` is set.

SKIP (top-right button, Tab or gamepad Y) jumps from 1 or 2 straight to race select. Race select
and customization can't be skipped. Every timed wait has a ceiling, and any script error closes the
overlay, so the player can never get stuck.

## 1. Title

The title is kept restrained.
- The illustrated map (`Config.Images.Ruins`) rises out of black and stays half-veiled under light rain.
- Two hairlines draw out from the centre and HOLLOW PIXEL fades in. The subtitle follows.
- PRESS ANY KEY breathes slowly. Any key moves on. If nobody presses, it moves on by itself after `TitlePromptMax`.
- There is no shake or stamping. The fade back to black is quiet.

Timing: `TitleFade`, `TitleHold`, `TitlePromptMax`.

## 2. KAZEA's opening

The opening is about KAZEA. The cast, staging and UI are original. The reference recordings were
used only for mood (a lone swordsman, a ruler who doesn't move, rain over ruins). No shots,
choreography, text or layouts were copied.

| # | Beat | Config |
| - | ---- | ------ |
| 1 | The illustrated **rainy sky** (`Images.SkyRain`) opens out of black and drifts slowly. Heavy rain, embers below, lightning. | `SkyReveal` |
| 2 | **KAZEA flash-steps in** mid-air above the ruins. Speed lines, a hole frozen in the rain, crimson afterimages. Then a hover bob. | `HeroArrive` |
| 3 | **Name card**: a hairline draws out, KAZEA types in, then the epithet. | `NameCard`, `HeroName`, `HeroEpithet` |
| 4 | **THE SOVEREIGN** is simply there after the next lightning strike, with his own name card. | `RivalArrives`, `RivalName`, `RivalEpithet` |
| 5 | **The CLASH button.** See below. | `ClashPromptAuto`, `ClashButton`, `ClashLabel`, `ClashHint` |
| 6 | **Flash-step exchanges** above the ruins. Both fighters vanish (afterimages, rain holes, speed lines) and appear blade-to-blade at each meeting point: sparks, a slash arc, a shockwave, a brief flash. | `Exchange`, `Config.Clash.Exchanges` |
| 7 | **Release.** The sky sinks to black, KAZEA burns crimson, RELEASE types in, and the released form appears. | `Release` |
| 8 | **Final collision.** A crimson crescent meets the Sovereign's pale blade. Then a one-frame impact (white world, black silhouettes), the rain cleared, and a big shockwave. | `FinalClash` |
| 9 | **White-out**, then one closing line on white, then race select. | `WhiteOut`, `Closing`, `ClosingLine` |

**The CLASH button** is the only input in the opening.
- **Appearance:** a dark panel with a crimson border scales in. Corner brackets close in on it, and a soft glow pulses behind it.
- **Press:** click, tap, Enter, Space or gamepad A.
- **Its own animation:** the button pops, a white blade-cut runs through it, the brackets fly out, and the panel collapses into a hairline that runs across the whole screen with a flash.
- **Auto-press:** if nobody presses it, it presses itself after `ClashPromptAuto` seconds.

**Non-loss by design.** After CLASH the sequence is fully scripted. There is no HP, no turn state,
no win or lose result and nothing to answer. It always ends in the white-out. The turn-based
combat prototype is a separate script (`docs/combat.md`) that only starts after the intro finishes.

## 3. Race select

The three races are exactly **Shinigami, Hollow and Arrancar**. The screen shows **no characters or
portraits**. Each race is represented only by an original illustrated emblem, its environment,
light, fog and particles.

| Race | Emblem (`Config.Images`) | Environment | Accent |
| ---- | ------ | ----------- | ------ |
| Shinigami | `EmblemShinigami`: blade through a crescent moon in a spirit-blue ring | moonlit ruined city | spirit blue |
| Hollow | `EmblemHollow`: cracked bone mask with a void hole | night desert, crescent moon | crimson |
| Arrancar | `EmblemArrancar`: half mask fused to a curved blade, fang crown | ivory palace | pale green-gold |

- **Focus** (hover, arrows, A/D, D-pad):
  - the race's environment fades in full-screen and the under-light changes to its colour;
  - the card lifts and gets an accent border;
  - its emblem shows in full colour with a glow and floats;
  - the other cards' emblems go grey and dim.
- **Select** (click, tap, Enter, Space, gamepad A): a SELECTED tag and accent corner brackets appear on the card, with a shockwave. A bar appears with **< BACK** and **CONFIRM [RACE] >**, and the hint line changes to match.
- **Confirm** (the button, Enter or A again, or clicking the selected card again) moves on.
- **Back** (the button, Backspace or gamepad B) undoes the selection. Moving focus to another card also clears it.
- On touch, the first tap on a card focuses it.

## 4. The universal avatar

**Every race uses the same avatar.** Picking a race never swaps the body. The race only themes the
screen: its environment behind everything, the under-light, a faint emblem behind the pedestal,
the race name and tagline under the avatar, and a RACE badge in the panel.

**How it is built** (`AvatarArt` and `Avatar`). The avatar is a detailed pixel character with a dark
outline, shaded skin and cloth, and a sword. It is made of layers:

| Layer | Choices |
| ----- | ------- |
| Body pose | Idle, Windup and Strike (shared by everyone) |
| Outfit | JACKET (base), LONG COAT (coat skirt over the legs, per pose), WAR SCARF (scarf over the neck) |
| Hair | SPIKED, SWEPT, TIED, SHORT. Each is placed from the pose's head anchor, so it follows every frame. |

Colours come from `Config.Avatar`:
- `HairColors`, `OutfitColors` and `AccentColors` are each a main colour and a shade;
- the rest is fixed in `BaseColors`.

**Animation**:
- **Idle:** two frames, a breathing frame where the upper body sinks one pixel, switched every `IdleFrameTime`.
- **Slash:** `Config.Avatar.Slash`, Windup then Strike, each held for its `Time`. In customization a slash arc effect plays with it.
- All frames are built once and only shown or hidden, so animating costs nothing extra.

**Rigged animation.** There is no rigged 3D character in the project, and ForgeGUI's animation
tools were not available, so no Animation assets exist. The integration point is ready:
1. Put Animation ids in `Config.Avatar.AnimationIds` (`Idle`, `Slash`).
2. Call `Avatar.playRigAnimation(animator, "Idle" | "Slash")` on a rigged character's Animator.

With no id or no animator it does nothing.

**Customization screen.**
- The avatar stands on a lit pedestal and is always visible. It idles, slashes on its own every
  `PreviewSlashEvery` seconds, and slashes when clicked or tapped.
- The left panel has these rows: HAIR, HAIR COLOR, OUTFIT, CLOTH COLOR, ACCENT. Each shows `<` `>`, its value name, a swatch for colours and a count.
- Under the rows are **< CHANGE RACE** and **CONFIRM AVATAR**.
- **Controls:** Up/Down (W/S, D-pad) pick a row, Left/Right (A/D) change it, or click the arrows. Enter or A confirms (on an option row it jumps to CONFIRM). Backspace or B goes back to race select.
- The look is kept when you go back and change race.

## Completion and integration points

On CONFIRM AVATAR, the overlay fades out, CoreGui is restored, and:

- The player attribute `IntroFinished` is set to `true`. This signal is unchanged.
- `ReplicatedFirst.IntroFinished` (BindableEvent) fires with the payload below, or with `nil` if the intro is disabled or failed:
  ```lua
  {
    race = "Shinigami" | "Hollow" | "Arrancar",
    look = { hair = 1, hairColor = 1, outfit = 1, outfitColor = 1, accent = 1 }, -- indices
    appearance = { hair = "SPIKED", outfit = "JACKET", hairColor = "#RRGGBB", outfitColor = "#RRGGBB", accentColor = "#RRGGBB" },
  }
  ```
- The player attributes `Race` and `Customization` (that payload as JSON) are set **on the client only**.

**Nothing is saved.** The project has no server scripts, RemoteEvents or DataStores, and the intro
never claims otherwise. To make the choice persist:

1. Create a RemoteEvent named `SubmitCharacter` in ReplicatedStorage (`Config.SubmitRemoteName`). The intro already fires it with the payload if it exists.
2. In a server script, check that `race` is one of the three, and run the look through the same range checks as `Avatar.sanitize`.
3. Save it with DataStoreService and set server-side attributes.

## Illustrated art

All illustrations are original images generated with ForgeGUI and uploaded to the owner's Roblox account. Their ids are in `Config.Images`.

| Key | Use |
| --- | --- |
| `Ruins` | the illustrated map: the title, and the combat background |
| `SkyRain` | the rainy sky over the ruins: KAZEA's opening |
| `Reaper`, `ReaperReleased`, `Sovereign` | the opening's two characters (KAZEA and released KAZEA, THE SOVEREIGN) |
| `EmblemShinigami`, `EmblemHollow`, `EmblemArrancar` | the race emblems |
| `FxSlash`, `FxCrescent`, `FxPaleBlade`, `FxClaw`, `FxImpact` (`FxArrow` unused now) | attack effects animated by `Stage:slashFx` / `projectileFx` / `impactFx` |

Any image entry set to `""` falls back to pixel drawing. The universal avatar is pure pixel data
(`AvatarArt`), so hair, outfit and colours really change it; painted images can't be palette-swapped.

## Limits

- All sound slots in `Config.Sounds` are empty, so the intro is silent until ids are added.
- The avatar is a 2D GUI character. There is no 3D avatar or character model in the place yet (see the animation integration point above).
- The race selection and look are client-side only and are not saved.
