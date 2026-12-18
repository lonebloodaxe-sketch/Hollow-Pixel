-- Hollow Pixel: title card and the opening fight.
-- An original scene: KAZE hangs above a rain-soaked, freshly ruined
-- white-walled city. THE SOVEREIGN blocks his first strike without moving,
-- KAZE releases his power, flash-steps (the rain around him freezes and
-- vanishes), and the two collide. Ends on a white-out.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))

local P = Config.Palette
local C = Config.SpriteColors
local T = Config.Timing
local S = Config.Sprites

local Battle = {}

local function titleText(scene: Frame, text: string, color: Color3, offset: number, y: number, height: number, z: number): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.new(0.5, offset, y, offset)
	t.Size = UDim2.fromScale(0.8, height)
	t.BackgroundTransparency = 1
	t.FontFace = Config.Font
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.MaxVisibleGraphemes = 0
	t.ZIndex = z
	t.Parent = scene
	return t
end

-- 1. Title card. Any key cuts the hold short.
function Battle.title(stage: any)
	stage:setCinematic(false)
	local scene = stage:newScene(P.Black)
	local rain = stage:rain(scene, 2)
	rain:setRate(Config.Rain.Rate * 0.35)

	local shadow = titleText(scene, Config.Title, P.Blood, 6, 0.44, 0.12, 3)
	local title = titleText(scene, Config.Title, P.White, 0, 0.44, 0.12, 4)
	local subtitle = titleText(scene, Config.Subtitle, P.Bone, 0, 0.56, 0.03, 4)
	subtitle.Size = UDim2.fromScale(0.5, 0.03)
	subtitle.MaxVisibleGraphemes = -1
	subtitle.TextTransparency = 1

	local letters = utf8.len(Config.Title) or #Config.Title
	for i = 1, letters do
		title.MaxVisibleGraphemes = i
		shadow.MaxVisibleGraphemes = i
		task.wait(T.TitleStamp / letters)
	end
	stage:shake(0.3, 8)
	Pixel.tween(subtitle, 0.5, { TextTransparency = 0 })

	local pressed = false
	stage:onAction(function(action)
		if action ~= "skip" then
			pressed = true
		end
	end)
	Stage.waitUntil(T.TitleHold, function()
		return pressed
	end)
	stage:onAction(nil)
	rain:stop()
end

-- Builds the ruined city under a storm: two parallax layers of broken walls.
function Battle.buildRuins(scene: Frame): (Frame, Frame)
	Stage.gradient(scene, P.StormTop, P.StormLow)

	local farColors = Pixel.colorsWith(C, {
		G = Color3.fromRGB(70, 76, 92),
		x = Color3.fromRGB(52, 56, 70),
		D = Color3.fromRGB(30, 32, 44),
	})
	local far = Pixel.sprite(Pixel.ruins(120, 26, 11), farColors, scene)
	Stage.place(far, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.86), UDim2.fromScale(1.15, 0.42), 2)

	local nearColors = Pixel.colorsWith(C, {
		G = Color3.fromRGB(150, 150, 158),
		x = Color3.fromRGB(96, 98, 110),
		D = P.Roof,
	})
	local near = Pixel.sprite(Pixel.ruins(90, 20, 4), nearColors, scene)
	Stage.place(near, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1.02), UDim2.fromScale(1.2, 0.36), 4)

	return far, near
end

local function sprite(scene: Frame, rows: { string }, anchor: Vector2, pos: UDim2, size: UDim2, z: number): Frame
	local s = Pixel.sprite(rows, C, scene)
	Stage.place(s, anchor, pos, size, z)
	return s
end

-- A black copy of a sprite laid over it, shown for impact frames.
local function silhouetteOf(scene: Frame, rows: { string }, original: Frame): Frame
	local s = Pixel.sprite(rows, Pixel.silhouetteColors(rows, Color3.new(0, 0, 0)), scene)
	Stage.place(s, original.AnchorPoint, original.Position, original.Size, original.ZIndex + 1)
	s.Visible = false
	return s
end

local function lightning(stage: any)
	stage:playSound(Config.Sounds.Thunder, 0.7)
	stage:flash(P.White, 0.02, 0.04, 0.25)
end

-- Afterimages left behind by a flash step.
local function afterimages(scene: Frame, rows: { string }, from: Frame, count: number)
	for i = 1, count do
		local ghost = Pixel.sprite(rows, Pixel.silhouetteColors(rows, P.Crimson), scene)
		Stage.place(ghost, from.AnchorPoint, from.Position + UDim2.fromScale((i - 1) * 0.025, 0), from.Size, from.ZIndex - 1)
		Pixel.setSpriteTransparency(ghost, 0.3 + i * 0.15)
		Pixel.fadeSprite(ghost, 0.35 + i * 0.05, 1)
		task.delay(0.5, function()
			ghost:Destroy()
		end)
	end
end

-- 2-6. The fight.
function Battle.fight(stage: any)
	stage:setCinematic(true)

	-- Cut to black.
	stage:newScene(P.Black)
	task.wait(T.CutToBlack)

	-- Reveal: the hero hangs in the air above the ruins in heavy rain.
	local scene = stage:newScene(P.Black)
	local far, near = Battle.buildRuins(scene)
	stage:particles(scene, 60, Color3.fromRGB(60, 62, 72), 6, 3, Rect.new(0, 0.6, 1, 0.9))
	stage:particles(scene, 60, P.Ember, 3, 3, Rect.new(0, 0.75, 1, 0.95))
	local rain = stage:rain(scene, 6)
	stage:playSound(Config.Sounds.Rain, 0.4, true)

	local cover = Instance.new("Frame")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BorderSizePixel = 0
	cover.ZIndex = 15
	cover.Parent = scene
	Pixel.tween(cover, 1.2, { BackgroundTransparency = 1 })

	local heroPos = UDim2.fromScale(0.3, 0.52)
	local heroSize = UDim2.fromScale(0.14, 0.3)
	local hero = sprite(scene, S.Reaper, Vector2.new(0.5, 1), heroPos, heroSize, 7)

	-- Hover bob in whole pixel steps.
	local hovering = true
	task.spawn(function()
		local up = false
		while hovering and stage:alive(hero) do
			up = not up
			hero.Position = heroPos + UDim2.fromOffset(0, up and -6 or 0)
			task.wait(0.45)
		end
	end)

	-- Slow parallax drift.
	Pixel.tween(far, T.Reveal + T.RivalArrives, { Position = UDim2.fromScale(0.47, 0.86) }, Enum.EasingStyle.Linear)
	Pixel.tween(near, T.Reveal + T.RivalArrives, { Position = UDim2.fromScale(0.44, 1.02) }, Enum.EasingStyle.Linear)

	task.wait(T.Reveal * 0.55)
	lightning(stage)
	task.wait(T.Reveal * 0.45)

	-- The rival is simply there after the next lightning strike.
	local rivalPos = UDim2.fromScale(0.78, 0.8)
	local rival = sprite(scene, S.Sovereign, Vector2.new(0.5, 1), rivalPos, UDim2.fromScale(0.2, 0.44), 7)
	rival.Visible = false
	lightning(stage)
	task.wait(0.06)
	rival.Visible = true
	stage:particles(scene, 30, P.RivalBlade, 8, 6, Rect.new(0.8, 0.4, 0.9, 0.8))
	local nameTag = Stage.label(scene, Config.RivalName, UDim2.fromScale(0.64, 0.24), UDim2.fromScale(0.3, 0.035), P.Gold, 12)
	nameTag.TextXAlignment = Enum.TextXAlignment.Center
	nameTag.TextTransparency = 1
	Pixel.tween(nameTag, 0.6, { TextTransparency = 0 })
	task.wait(T.RivalArrives)
	Pixel.tween(nameTag, 0.3, { TextTransparency = 1 })

	-- Blocked strike: KAZE lunges, the Sovereign does not even move.
	hovering = false
	hero:Destroy()
	local strike = sprite(scene, S.ReaperStrike, Vector2.new(0.5, 1), heroPos, UDim2.fromScale(0.18, 0.3), 7)
	Pixel.tween(strike, 0.18, { Position = UDim2.fromScale(0.62, 0.66) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.18)
	stage:playSound(Config.Sounds.Clang, 0.8)
	stage:burst(scene, Vector2.new(0.7, 0.52), P.Gold, 18)
	stage:burst(scene, Vector2.new(0.7, 0.52), P.White, 10)
	stage:shockwave(scene, Vector2.new(0.7, 0.52), P.White, 0.05, 0.3, 0.3)
	stage:shake(0.35, 10)
	task.wait(0.25)
	Pixel.tween(strike, 0.35, { Position = UDim2.fromScale(0.36, 0.56) }, Enum.EasingStyle.Quad)
	task.wait(T.BlockedStrike - 0.43)

	-- Release: the screen sinks to black, crimson pressure, new form.
	local dark = Instance.new("Frame")
	dark.Size = UDim2.fromScale(1, 1)
	dark.BackgroundColor3 = Color3.new(0, 0, 0)
	dark.BackgroundTransparency = 1
	dark.BorderSizePixel = 0
	dark.ZIndex = 10
	dark.Parent = scene
	Pixel.tween(dark, 0.4, { BackgroundTransparency = 0.15 })
	local heroAt = strike.Position
	local glowSil = Pixel.sprite(S.ReaperStrike, Pixel.silhouetteColors(S.ReaperStrike, P.White), scene)
	Stage.place(glowSil, strike.AnchorPoint, heroAt, strike.Size, 11)
	strike:Destroy()
	rain:freeze(Vector2.new(heroAt.X.Scale, heroAt.Y.Scale - 0.15), 0.16, T.Release)
	task.wait(0.5)

	stage:playSound(Config.Sounds.Release, 0.9)
	local word = titleText(scene, Config.ReleaseWord, P.Crimson, 0, 0.2, 0.09, 13)
	local wordLen = #Config.ReleaseWord
	for i = 1, wordLen do
		word.MaxVisibleGraphemes = i
		task.wait(0.05)
	end
	stage:flash(P.Crimson, 0.03, 0.05, 0.3)
	stage:shake(0.8, 16)
	glowSil:Destroy()
	local released = sprite(scene, S.ReaperReleased, Vector2.new(0.5, 1), heroAt, UDim2.fromScale(0.15, 0.32), 11)
	stage:particles(scene, T.Release + T.FlashStep, P.Crimson, 45, 10, Rect.new(heroAt.X.Scale - 0.08, 0, heroAt.X.Scale + 0.08, heroAt.Y.Scale))
	stage:shockwave(scene, Vector2.new(heroAt.X.Scale, heroAt.Y.Scale - 0.15), P.Crimson, 0.05, 0.9, 0.6, 12)
	task.wait(T.Release - 0.5 - wordLen * 0.05)
	Pixel.tween(word, 0.25, { TextTransparency = 1 })
	Pixel.tween(dark, 0.3, { BackgroundTransparency = 1 })
	Stage.setZ(released, 7)

	-- Flash step: KAZE is gone; rain around him freezes and vanishes.
	stage:playSound(Config.Sounds.FlashStep, 0.8)
	afterimages(scene, S.ReaperReleased, released, 3)
	local vanishAt = Vector2.new(released.Position.X.Scale, released.Position.Y.Scale - 0.15)
	released.Visible = false
	rain:freeze(vanishAt, Config.Rain.FreezeRadius, T.FlashStep)
	stage:shockwave(scene, vanishAt, P.White, 0.02, 0.5, 0.25, 9)
	task.wait(T.FlashStep * 0.55)

	-- Reappears in the air right in front of the Sovereign.
	released.Position = UDim2.fromScale(0.6, 0.6)
	released.Visible = true
	afterimages(scene, S.ReaperReleased, released, 2)
	rain:freeze(Vector2.new(0.6, 0.45), Config.Rain.FreezeRadius * 0.6, T.FlashStep)
	task.wait(T.FlashStep * 0.45)

	-- Final clash: a crimson crescent meets the pale blade.
	local wave = Pixel.sprite(Pixel.crescent(36, "k", "C"), C, scene)
	Stage.place(wave, Vector2.new(0.5, 0.5), UDim2.fromScale(0.55, 0.5), UDim2.fromScale(0.3, 0.3), 8)
	Pixel.tween(wave, 0.22, { Position = UDim2.fromScale(0.74, 0.5), Size = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.22)

	local heroSil = silhouetteOf(scene, S.ReaperReleased, released)
	local rivalSil = silhouetteOf(scene, S.Sovereign, rival)
	stage:playSound(Config.Sounds.Impact, 1)
	-- Impact frame: white world, black silhouettes.
	local white = Instance.new("Frame")
	white.Size = UDim2.fromScale(1, 1)
	white.BackgroundColor3 = P.White
	white.BorderSizePixel = 0
	white.ZIndex = 7
	white.Parent = scene
	heroSil.Visible = true
	rivalSil.Visible = true
	Stage.setZ(heroSil, 8)
	Stage.setZ(rivalSil, 8)
	wave.Visible = false
	rain:clearAll(0.6)
	stage:shake(1.2, 28)
	task.wait(0.14)
	white:Destroy()
	heroSil:Destroy()
	rivalSil:Destroy()
	wave:Destroy()
	stage:burst(scene, Vector2.new(0.74, 0.5), P.Crimson, 30)
	stage:burst(scene, Vector2.new(0.74, 0.5), P.RivalBlade, 30)
	stage:shockwave(scene, Vector2.new(0.74, 0.5), P.White, 0.05, 1.6, 0.7)
	task.wait(T.FinalClash - 0.36)

	-- White-out.
	rain:stop()
	stage:stopLoops(T.WhiteOut)
	stage.flashFrame.BackgroundColor3 = P.White
	Pixel.tween(stage.flashFrame, T.WhiteOut, { BackgroundTransparency = 0 })
	task.wait(T.WhiteOut)
end

return Battle
