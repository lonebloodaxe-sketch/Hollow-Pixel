# Intro, race select and character customization

All of this lives in `src/ReplicatedFirst/HollowIntro`. It is a LocalScript in ReplicatedFirst,
so it shows before the rest of the game loads.

| File | Role |
| ---- | ---- |
| `init.client.luau` | Runs the flow, skip, the error fallback and the completion signal. |
| `Config.luau` | All tunable data: text, timing, clash meeting points, palette, image ids, races, character layers (hair, hair colours, clothing per race), Hollow beast forms and their stat bonuses, sounds, hints. |
| `Pixel.luau` | Pixel-art toolkit: sprites from strings, palette swaps, silhouettes and procedural shapes. |
| `Stage.luau` | The ScreenGui and shared effects: scenes, flash, shake, particles, shockwaves, rain with freeze holes, labels, panels, buttons, input actions, image characters and attack FX. |
| `Battle.luau` | The title and KAZEA's opening with the CLASH button. `buildRuins` is also used by combat. |
| `RaceSelect.luau` | Emblem race cards, race environments and the select/confirm/back flow. |
| `Customize.luau` | Character customization: tabs and picture grids, themed by the chosen race. |
| `Character.luau` | Builds and animates the illustrated character (stacked image layers) and Hollow beasts. Used by customization and combat. |

## Flow

1. Title over the illustrated map.
2. KAZEA's opening on the illustrated rainy sky, with the CLASH button.
3. Race select: Shinigami, Hollow or Quincy.
4. Character customization. You can go back to race select from here.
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

The three races are exactly **Shinigami, Hollow and Quincy**. Arrancar is not a race of its own:
a Hollow **evolves** into an Arrancar in battle. The screen shows **no characters or portraits**.
Each race is represented only by an original illustrated emblem, its environment, light, fog and
particles.

| Race | Emblem (`Config.Images`) | Environment | Accent |
| ---- | ------ | ----------- | ------ |
| Shinigami | `EmblemShinigami`: blade through a crescent moon in a spirit-blue ring | moonlit ruined city | spirit blue |
| Hollow | `EmblemHollow`: cracked bone mask with a void hole | night desert, crescent moon | crimson |
| Quincy | `EmblemQuincy`: a bow of light in a silver ring | starlit spires | pale silver-blue |

- **Focus** (hover, arrows, A/D, D-pad):
  - the race's environment fades in full-screen and the under-light changes to its colour;
  - the card lifts and gets an accent border;
  - its emblem shows in full colour with a glow and floats;
  - the other cards' emblems go grey and dim.
- **Select** (click, tap, Enter, Space, gamepad A): a SELECTED tag and accent corner brackets appear on the card, with a shockwave. A bar appears with **< BACK** and **CONFIRM [RACE] >**, and the hint line changes to match.
- **Confirm** (the button, Enter or A again, or clicking the selected card again) moves on.
- **Back** (the button, Backspace or gamepad B) undoes the selection. Moving focus to another card also clears it.
- On touch, the first tap on a card focuses it.

## 4. Character customization

**The character** (`Character.luau`) is an illustrated figure in KAZEA's style, built from
transparent layers that all share one 532 x 1024 canvas, so they stack exactly:

| Layer | Choices (`Config.Character`) |
| ----- | ------- |
| Body | one base body for everyone |
| Clothing | **each race has its own set**. Shinigami: DUTY ROBE, GUARD COAT, WANDERER. Hollow: ARRANCAR WHITE, BONE CLOAK, HUNTER, VOID WRAP. Quincy: LIGHT COAT, SCOUT, UNIFORM. |
| Hair | 9 original styles: SPIKED, WILD, CROP, CURTAIN, LONG, PONYTAIL, SLICKED, UNDERCUT, WOLF CUT |
| Hair colour | 10 colours. The hair art is light silver and `ImageColor3` tints it. |

**Hollow beast forms** (`Config.HollowForms`). A Hollow starts with **only a beast form**: its
customizer has just the FORM tab. It has no human look until it evolves. It evolves by beating the
EVOLUTION TRIAL in combat (see `docs/combat.md`). Evolution is for good, and only then does
the human customizer open (HAIR, COLOR and the Hollow clothing set). The form's bonus stays.

| Form | Bonus |
| ---- | ----- |
| SCORPION | +20% crit chance, +5% damage |
| GORILLA | +40 max HP, +15% damage |
| SERPENT | +20 max SP, +3 SP a turn, heals 15% of damage dealt |
| RAVEN | +20% chance to slip an enemy attack, +10% crit chance |

**Animation** is code-driven: a slow breathing bob (`BreathTime`, `BreathLift`) and a quick lunge
on attacks (`LungeTime`, `LungeDistance`). The art has no separate animation frames.

**Customization screen.**
- Right: the character (a Hollow's beast) on a lit pedestal, always visible. It breathes, attacks on
  its own every `PreviewSlashEvery` seconds, and attacks when clicked or tapped.
- Left: tabs **HAIR, COLOR, CLOTHING** (a Hollow gets only **FORM**), each a grid of picture
  icons cut from the real layers. Under the grid: the pick's name, and for a form its bonus.
- After a Hollow's evolution, combat opens the same screen in "evolve" mode: YOUR ARRANCAR FORM,
  no FORM tab and no way back to race select.
- **< RACE** and **CONFIRM** at the bottom.
- **Controls:** Up/Down (W/S, D-pad) change tab, Left/Right (A/D) step through the grid, or click
  tabs and icons. Enter or A confirms. Backspace or B goes back to race select.
- The look is kept when you go back and change race (the clothing index is clamped to the new race's set).

## Completion and integration points

On CONFIRM, the overlay fades out, CoreGui is restored, and:

- The player attribute `IntroFinished` is set to `true`. This signal is unchanged.
- `ReplicatedFirst.IntroFinished` (BindableEvent) fires with the payload below, or with `nil` if the intro is disabled or failed:
  ```lua
  {
    race = "Shinigami" | "Hollow" | "Quincy",
    look = { hair = 1, hairColor = 1, outfit = 1, form = 1 }, -- indices (form is used by Hollows)
    appearance = { Hair = "SPIKED", HairColor = "SILVER", Outfit = "DUTY ROBE", HollowForm = "Scorpion" }, -- HollowForm only for Hollows
  }
  ```
- The player attributes `Race` and `Customization` (that payload as JSON) are set **on the client only**.

**Nothing is saved.** The project has no server scripts, RemoteEvents or DataStores, and the intro
never claims otherwise. To make the choice persist:

1. Create a RemoteEvent named `SubmitCharacter` in ReplicatedStorage (`Config.SubmitRemoteName`). The intro already fires it with the payload if it exists.
2. In a server script, check that `race` is one of the three, and run the look through the same range checks as `Character.sanitize`.
3. Save it with DataStoreService and set server-side attributes.

## Illustrated art

All illustrations are original images generated with ForgeGUI and uploaded to the owner's Roblox account. Their ids are in `Config.Images`.

| Key | Use |
| --- | --- |
| `Ruins` | the illustrated map: the title, and the combat background |
| `SkyRain` | the rainy sky over the ruins: KAZEA's opening |
| `Reaper`, `ReaperReleased`, `Sovereign` | the opening's two characters (KAZEA and released KAZEA, THE SOVEREIGN) |
| `EmblemShinigami`, `EmblemHollow`, `EmblemQuincy` | the race emblems |
| `FxSlash`, `FxCrescent`, `FxArrow`, `FxPaleBlade`, `FxClaw`, `FxImpact` | attack effects animated by `Stage:slashFx` / `projectileFx` / `impactFx` |
| `HollowScorpion` ... `HollowBat` | Hollow beasts (forms and enemies). Entries still `""` have no art yet. |

The character layers (body, 10 outfits, 9 hairstyles) are listed in `Config.Character`.
Any image entry set to `""` falls back to pixel drawing (the opening) or is skipped (Hollow enemies).

## Limits

- All sound slots in `Config.Sounds` are empty, so the intro is silent until ids are added.
- The character is a 2D GUI figure. It has no animation frames, only the code-driven bob and lunge.
- The race selection and look are client-side only and are not saved.
