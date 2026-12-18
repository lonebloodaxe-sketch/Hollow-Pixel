# Turn-based combat prototype

`src/StarterPlayer/StarterPlayerScripts/HollowCombat` (a LocalScript and two ModuleScripts).
It starts automatically once the player attribute `IntroFinished` is true. Turn this off with
`CombatConfig.AutoStartAfterIntro`. It uses the race, the character and (for a Hollow) the beast form
picked in the intro, and reuses the intro's `Config`, `Pixel`, `Stage`, `Character` and `Battle.buildRuins` from
`ReplicatedFirst.HollowIntro`.

| File | Role |
| ---- | ---- |
| `CombatConfig.luau` | Numbers, names, race skills, Release flavours, THE SOVEREIGN, and the wild Hollow roster. |
| `CombatEngine.luau` | Pure rules with no Roblox APIs, so they can be unit-tested outside Studio. |
| `init.client.luau` | Battle screen, input and event playback. |

The first fight is the player's character against THE SOVEREIGN, in rain over the illustrated map.
After a win, **NEXT HOLLOW** starts a fight with a random wild Hollow from `CombatConfig.Hollows`.

## Rules

Each turn the player acts, then the boss performs the move it **telegraphed last turn**. The
NEXT panel (top-right) shows that move. Then SP regenerates, the release timer ticks, and the
boss telegraphs its next move.

| Action | Effect |
| ------ | ------ |
| STRIKE | 10–14 damage. Fills the gauge. |
| Race skill (15 SP) | Shinigami: SPIRIT SLASH, 18–24. Hollow: RAVAGE, 14–18 and heals 10. Quincy: LIGHT ARROW, 18–24, and 35% of it gets through the guard. |
| SPEED STEP (10 SP) | If the boss attacks this turn, you vanish (the rain around you freezes out), take nothing, and counter for 8–12. Wasted if he doesn't attack. |
| GUARD | Halves damage taken, +12 SP, and some gauge. |
| RELEASE | Needs a full gauge. Shinigami call it RELEASE, Quincy ASCEND, a Hollow beast FRENZY, and an Arrancar AWAKEN. Released characters glow in the race colour. For 3 turns your attacks do ×1.5 and FINISHER replaces it in the menu. |
| FINISHER | Only while released. CRESCENT WAVE, STAR VOLLEY, CRIMSON ROAR (beast) or HOLLOW FLARE (Arrancar), for 40–54 damage. **It breaks the Sovereign's guard for good** and ends the release. |

The gauge fills when you hit (even blocked hits), when you're hurt, and when you guard.

**THE SOVEREIGN** has 260 HP.
- **While his guard holds**, ordinary attacks do 0 ("HE DOESN'T EVEN FLINCH") and released attacks get half through. His pattern is: watch, edge, edge, gather light, then JUDGEMENT. Judgement is heavy and powered up by the gather, and it's the move to Speed Step.
- **Once his guard is broken**, he takes full damage and switches to a faster pattern that adds WIDE ARC.

At 0 HP he retreats (a win). If you reach 0 HP you lose, and you can RETRY or CLOSE.

**Hollow beast form bonuses** (`Config.HollowForms`, applied by the engine): extra max HP or SP,
extra SP a turn, extra damage, crit chance (crits do ×1.5, shown in gold with "!"), a chance to slip
an enemy attack, and healing from damage dealt.

**Evolution** (`CombatConfig.Evolution`). A Hollow beast that beats `WinsNeeded` (5) wild Hollows
sees EVOLUTION TRIAL on the end card. That fight is THE HOLLOW ALPHA (260 HP, no guard; its art for
now is the gorilla beast, tinted and drawn larger). Winning it evolves the Hollow into an Arrancar
for good. The human customizer opens, and from then on it fights as that character with the
Arrancar kit (VOID LANCE, AWAKEN, HOLLOW FLARE), keeping its form's bonus. Simulated: playing the
mechanics wins it 75–100% depending on the form; mashing STRIKE never does. Progress and evolution
are client-side and reset on rejoin.

**Wild Hollows** (`CombatConfig.Hollows`): 20 entries, the four beast forms plus 16 others, each with
its own name, HP (120–230), a light attack, a charge and a telegraphed heavy attack. They have no
guard. Only Hollows whose image is set in `Config.Images` are picked; right now that is 8
(scorpion, gorilla, serpent, raven, mantis, spider, wolf, boar). A simulated check over all 20 at
the current numbers: mashing STRIKE wins about 7%, playing the mechanics wins about 95% with about
half HP left.

A balance check of 200 simulated fights per race, with a simple "play the mechanics" bot, came out at
**90–99% wins** (Shinigami 193/200, Hollow 181/200 with no form bonus, Quincy 197/200). Mashing STRIKE wins **0%**, because the fight is built so that Release, the finisher
and Speed Step matter.

## Controls

- Mouse: hover and click the action buttons.
- Keyboard: arrows or WASD move, Enter or Space act.
- Gamepad: D-pad moves, A acts.
- The end card works the same way (NEXT HOLLOW or CLOSE after a win, RETRY or CLOSE after a loss).

## Limits and integration points

- Every fight is client-side. There's no server authority, rewards or saving.
  A real version should run `CombatEngine` on the server: it's pure Luau and can move to
  ServerScriptService unchanged, with the client sending only the chosen action id.
- Evolution and the wild-win count are client-side and reset when the player leaves.
- One enemy at a time; there are no multi-enemy fights or party members yet.
- Sounds use the intro's `Config.Sounds` slots, which are empty for now.

## Tutorial, main menu and progression

After the intro, **KAZEA's tutorial** runs once. It has a dialogue box with his portrait, then a
guided fight against a weakened Hollow. A gold KAZEA tip under the log reacts to the situation:
strike, speed step a wind-up, guard for SP, release on a full gauge, then finish. The text is in
`CombatConfig.Tutorial`.

Then the **main menu** (`Menu.luau`) shows a character card on the left: the character or beast,
clan, release, sigil, level and SOUL SHARDS. The modes are on the right:

| Mode | What it does |
| ---- | ------------ |
| TRAINING | A random Hollow at 70% strength. |
| ARENA | Back-to-back bouts, each 10% stronger; rewards grow with the streak. |
| THE TOWER | 100 floors. Enemies gain 4% HP and 2% damage a floor. Every 10th floor is THE HOLLOW ALPHA; floor 100 is THE SOVEREIGN. |
| EVOLUTION | Hollow beasts only, after 5 wins: the trial that makes it an Arrancar. |
| MASTERY | The third form (below). Opens at Tower floor 20 with a trial against KAZEA. |
| SHOP | Rerolls and charms (+HP, +SP, +damage) for SOUL SHARDS. |
| CHARACTER | Clan, weapon release and sigil, each with REROLL. The roll odds are shown. |

`Modes.luau` builds each mode's enemy as a scaled copy.

**Levels.** Each win gives XP, plus the floor number in the Tower. Every 50 XP is a level, and each
level gives +6 HP, +3% damage and +1 SP (`CombatConfig.Levels`).

**Clan lineage and weapon release** are in `Config.Lineage` and `Lineage.luau`. Both are rolled at
character creation in the customizer's LINEAGE tab, with 3 free rerolls each, and can be rerolled
later from CHARACTER. The odds are: Common 60%, Rare 30%, Epic 9%, Legendary 1%.
- A clan gives a stat bonus.
- A weapon release replaces the race's Release in combat. It has its own multiplier, number of
  turns and finisher.
- A Hollow beast keeps FRENZY, and its rolled release becomes its Arrancar blade.

**Third forms (MASTERY)** are in `CombatConfig.Mastery`. They are original designs:

| Race | Third form | Notes |
| ---- | ---------- | ----- |
| Shinigami | BLADE ASCENSION | ×1.8, +10% crit, finisher SKYFALL EDGE |
| Quincy | STAR SIGILS | A sigil is rolled when it unlocks: AEGIS, COMETS, TIDES, EMBERS, GALES or ZENITH. Each has its own bonus and finisher. |
| Arrancar (an evolved Hollow) | UNSEALED FORM | ×1.8, heals 10% of damage, finisher VOID MAW |

In battle, MASTERY is its own action next to RELEASE. It needs a full gauge and 40 SP.

**All of this is client-side and is not saved.** Shards, levels, rerolls, Tower floor, evolution and
mastery reset when the player leaves. Saving needs a server script with DataStoreService. If
rerolls are ever sold for Robux, Roblox also requires PolicyService checks for paid random items,
on top of showing the odds.
