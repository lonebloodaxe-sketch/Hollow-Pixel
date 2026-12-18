# Hollow Pixel

A pixel-art, turn-based Roblox game about soul reapers and masked hollows.

## Layout

| Path | What it is |
| --- | --- |
| `src/ReplicatedFirst/HollowIntro/` | KAZEA's opening, race select (Shinigami, Hollow, Arrancar) and the universal avatar. See `docs/intro.md`. |
| `src/StarterPlayer/StarterPlayerScripts/HollowCombat/` | Turn-based combat prototype, First Encounter. See `docs/combat.md`. |
| `build/HollowCombat.rbxmx` | Prebuilt combat model. Drag onto StarterPlayer > StarterPlayerScripts. |
| `build/HollowIntro.rbxmx` | Prebuilt model of the intro. Drag into Studio onto ReplicatedFirst. |
| `docs/intro.md` | Sequence, controls, completion signal, integration points and limits. |
| `docs/combat.md` | Combat rules, controls and limits. |
| `reference/` | Stills pulled from the first reference recording. |
| `default.project.json` | Rojo project for syncing the whole game. |
| `intro.project.json` | Rojo project that builds just the intro model. |
| `combat.project.json` | Rojo project that builds just the combat model. |

## Adding the intro to Roblox Studio

**Quickest:** drag `build/HollowIntro.rbxmx` into Studio's Explorer onto **ReplicatedFirst** (replace the old `HollowIntro`). Press Play.

**With Rojo:** run `rojo serve` in this folder, then connect from the Rojo Studio plugin.

**Rebuild the model after edits:** `rojo build intro.project.json -o build/HollowIntro.rbxmx`

## Hooking into the intro

```lua
local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player:GetAttribute("IntroFinished") then
	player:GetAttributeChangedSignal("IntroFinished"):Wait()
end
print(player:GetAttribute("Race")) -- "Shinigami" | "Hollow" | "Arrancar"; client-side only, not saved
```
