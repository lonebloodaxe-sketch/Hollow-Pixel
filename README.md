# Hollow Pixel

A pixel-art, turn-based Roblox game about soul reapers and masked hollows.

## Layout

| Path | What it is |
| --- | --- |
| `src/ReplicatedFirst/HollowIntro/init.client.luau` | The opening intro (LocalScript). Choreography only. |
| `src/ReplicatedFirst/HollowIntro/Config.luau` | Intro data: text, timing, palette, pixel sprites, sound ids, chapters, stats. |
| `src/ReplicatedFirst/HollowIntro/Pixel.luau` | Tiny pixel-art toolkit that draws sprites out of GUI Frames. |
| `build/HollowIntro.rbxmx` | Prebuilt model of the intro. Drag into Studio. |
| `docs/intro.md` | Beat sheet for the intro and how it maps to the reference video. |
| `reference/` | Stills pulled from the reference recording. |
| `default.project.json` | Rojo project for syncing the whole game. |
| `intro.project.json` | Rojo project that builds just the intro model. |

## Adding the intro to Roblox Studio

**Quickest:** drag `build/HollowIntro.rbxmx` into Studio's Explorer onto **ReplicatedFirst**. Press Play.

**With Rojo:** `rojo serve` in this folder, then connect from the Rojo Studio plugin.

**Rebuild the model after edits:** `rojo build intro.project.json -o build/HollowIntro.rbxmx`

## Hooking into the intro

Other client scripts can wait for it to end:

```lua
local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player:GetAttribute("IntroFinished") then
	player:GetAttributeChangedSignal("IntroFinished"):Wait()
end
-- show the main menu here
```
