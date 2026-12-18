# Turn-based combat prototype: First Encounter

`src/StarterPlayer/StarterPlayerScripts/HollowCombat` (a LocalScript and two ModuleScripts).
It starts automatically once the player attribute `IntroFinished` is true. Turn this off with
`CombatConfig.AutoStartAfterIntro`. It uses the race and the universal avatar look picked in the intro, and
reuses the intro's `Config`, `Pixel`, `Stage`, `Avatar` and `Battle.buildRuins` from
`ReplicatedFirst.HollowIntro`.

| File | Role |
| ---- | ---- |
| `CombatConfig.luau` | Numbers, names, race skills, Release flavours, boss moves and patterns. |
| `CombatEngine.luau` | Pure rules with no Roblox APIs, so they can be unit-tested outside Studio. |
| `init.client.luau` | Battle screen, input and event playback. |

The fight is original: the player's own universal avatar against THE SOVEREIGN, in rain over the illustrated map. Every race uses the same avatar. It plays its slash frames on each attack.

## Rules

Each turn the player acts, then the boss performs the move it **telegraphed last turn**. The
NEXT panel (top-right) shows that move. Then SP regenerates, the release timer ticks, and the
boss telegraphs its next move.

| Action | Effect |
| ------ | ------ |
| STRIKE | 10–14 damage. Fills the gauge. |
| Race skill (15 SP) | Shinigami: SPIRIT SLASH, 18–24. Hollow: RAVAGE, 14–18 and heals 10. Arrancar: VOID LANCE, 18–24, and 35% of it gets through the guard. |
| SPEED STEP (10 SP) | If the boss attacks this turn, you vanish (the rain around you freezes out), take nothing, and counter for 8–12. Wasted if he doesn't attack. |
| GUARD | Halves damage taken, +12 SP, and some gauge. |
| RELEASE | Needs a full gauge. Shinigami call it RELEASE, Hollows EVOLVE and Arrancar AWAKEN. While released, the avatar's outline burns in the race colour. For 3 turns your attacks do ×1.5 and FINISHER replaces it in the menu. |
| FINISHER | Only while released. CRESCENT WAVE, CRIMSON ROAR or HOLLOW FLARE, for 40–54 damage. **It breaks the Sovereign's guard for good** and ends the release. |

The gauge fills when you hit (even blocked hits), when you're hurt, and when you guard.

**THE SOVEREIGN** has 260 HP.
- **While his guard holds**, ordinary attacks do 0 ("HE DOESN'T EVEN FLINCH") and released attacks get half through. His pattern is: watch, edge, edge, gather light, then JUDGEMENT. Judgement is heavy and powered up by the gather, and it's the move to Speed Step.
- **Once his guard is broken**, he takes full damage and switches to a faster pattern that adds WIDE ARC.

At 0 HP he retreats (a win). If you reach 0 HP you lose, and you can RETRY or CLOSE.

A balance check of 200 simulated fights per race, with a simple "play the mechanics" bot, came out at
**90–99% wins** (Shinigami 193/200, Hollow 181/200, Arrancar 197/200). Mashing STRIKE wins **0%**, because the fight is built so that Release, the finisher
and Speed Step matter.

## Controls

- Mouse: hover and click the action buttons.
- Keyboard: arrows or WASD move, Enter or Space act.
- Gamepad: D-pad moves, A acts.
- The end card works the same way (RETRY or CLOSE, or CONTINUE).

## Limits and integration points

- This is a single client-side encounter. There's no server authority, rewards or saving.
  A real version should run `CombatEngine` on the server: it's pure Luau and can move to
  ServerScriptService unchanged, with the client sending only the chosen action id.
- The released look is an outline colour change on the universal avatar, not a new body.
- Sounds use the intro's `Config.Sounds` slots, which are empty for now.
