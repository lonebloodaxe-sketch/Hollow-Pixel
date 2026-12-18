-- Hollow Pixel: title card and the Kazea opening.
--
--   Battle.title  A quiet title over the illustrated map in light rain.
--   Battle.fight  The rainy sky above the ruins. KAZEA arrives, THE
--                 SOVEREIGN answers. One CLASH button (it also presses
--                 itself after Config.Timing.ClashPromptAuto) starts a
--                 scripted, non-interactive sequence: flash-step exchanges
--                 above the ruins, KAZEA's release, a final collision and a
--                 white-out. Nothing here can be won or lost and there is no
--                 combat state to get stuck in.
--
-- Original staging; the reference videos were used for mood only.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))

local P = Config.Palette
local C = Config.SpriteColors
local T = Config.Timing
local K = Config.Clash

local Battle = {}

---------------------------------------------------------------------------
-- Backgrounds
---------------------------------------------------------------------------

local function backgroundImage(scene: Frame, name: string, z: number): ImageLabel
	local bg = Instance.new("ImageLabel")
	bg.Name = name
	bg.BackgroundTransparency = 1
	bg.Image = Config.Images[name]
	bg.ScaleType = Enum.ScaleType.Crop
	bg.ResampleMode = Enum.ResamplerMode.Pixelated
	bg.AnchorPoint = Vector2.new(0.5, 1)
	bg.Position = UDim2.fromScale(0.5, 1.02)
	bg.Size = UDim2.fromScale(1.08, 1.06)
	bg.ZIndex = z
	bg.Parent = scene
	return bg
end

-- The ruined city under a storm (title and the combat screen). Uses the
-- illustrated map when Config.Images.Ruins is set, else two pixel layers.
-- Returns the two layers to drift (the same image twice when illustrated).
function Battle.buildRuins(scene: Frame): (GuiObject, GuiObject)
	Stage.gradient(scene, P.StormTop, P.StormLow)

	if Config.Images.Ruins ~= "" then
		local bg = backgroundImage(scene, "Ruins", 2)
		return bg, bg
	end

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

-- The rainy sky above the ruins (the opening). Falls back to the map.
function Battle.buildSky(scene: Frame): GuiObject
	if Config.Images.SkyRain ~= "" then
		Stage.gradient(scene, P.StormTop, P.StormLow)
		local bg = backgroundImage(scene, "SkyRain", 2)
		bg.Size = UDim2.fromScale(1.14, 1.1)
		return bg
	end
	local far = Battle.buildRuins(scene)
	return far
end

---------------------------------------------------------------------------
-- Small pieces
---------------------------------------------------------------------------

local function text(parent: Instance, value: string, color: Color3, pos: UDim2, size: UDim2, z: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = Config.Font
	t.Text = value
	t.TextColor3 = color
	t.TextScaled = true
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = pos
	t.Size = size
	t.ZIndex = z
	t.Parent = parent
	return t
end

local function outline(label: TextLabel, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness
	s.Color = Color3.new(0, 0, 0)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = label
	return s
end

local function fill(parent: Instance, color: Color3, transparency: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transparency
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function bar(parent: Instance, color: Color3, anchor: Vector2, pos: UDim2, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = anchor
	f.Position = pos
	f.Size = UDim2.new(0, 0, 0, 2)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- A character (image or sprite) placed by height.
local function char(scene: Frame, name: string, pos: UDim2, height: number, z: number, face: string?): GuiObject
	local c = Stage.character(name, { face = face or "right" })
	Stage.placeCharacter(c, scene, Vector2.new(0.5, 1), pos, height, z)
	return c
end

-- A flat-colour copy of a character laid over it (impact frames).
local function silhouetteOf(scene: Frame, name: string, original: GuiObject, color: Color3, face: string?): GuiObject
	local s = Stage.character(name, { tint = color, face = face or "right" })
	s.Parent = scene
	Stage.place(s, original.AnchorPoint, original.Position, original.Size, original.ZIndex + 1)
	s.Visible = false
	return s
end

local function lightning(stage: any)
	stage:playSound(Config.Sounds.Thunder, 0.7)
	stage:flash(P.White, 0.02, 0.04, 0.25)
end

-- Fading copies left where a fighter was (flash step).
local function afterimages(scene: Frame, name: string, from: GuiObject, count: number, color: Color3, face: string?, dir: number?)
	for i = 1, count do
		local ghost = Stage.character(name, { tint = color, face = face or "right" })
		ghost.Parent = scene
		local step = (dir or 1) * (i - 1) * 0.025
		Stage.place(ghost, from.AnchorPoint, from.Position + UDim2.fromScale(step, 0), from.Size, from.ZIndex - 1)
		Stage.setTransparency(ghost, 0.3 + i * 0.15)
		Stage.fade(ghost, 0.3 + i * 0.05, 1)
		task.delay(0.45, function()
			ghost:Destroy()
		end)
	end
end

-- Thin streaks across the screen that sell speed.
local function speedLines(scene: Frame, y: number, count: number, color: Color3)
	local rng = Random.new()
	for _ = 1, count do
		local line = Instance.new("Frame")
		line.BorderSizePixel = 0
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0.2
		line.AnchorPoint = Vector2.new(0, 0.5)
		local fromLeft = rng:NextNumber() < 0.5
		line.Position = UDim2.fromScale(if fromLeft then -0.3 else 1, y + rng:NextNumber(-0.12, 0.12))
		line.Size = UDim2.new(rng:NextNumber(0.15, 0.35), 0, 0, rng:NextInteger(1, 2) * 2)
		line.ZIndex = 6
		line.Parent = scene
		local life = rng:NextNumber(0.12, 0.2)
		Pixel.tween(line, life, {
			Position = UDim2.fromScale(if fromLeft then 1 else -0.3, line.Position.Y.Scale),
			BackgroundTransparency = 0.7,
		}, Enum.EasingStyle.Linear)
		task.delay(life, function()
			line:Destroy()
		end)
	end
end

-- Name card: a hairline that draws out, the name typing in, an epithet.
-- Returns a function that fades it away.
local function nameCard(scene: Frame, name: string, epithet: string, side: string, accent: Color3): () -> ()
	local left = side == "left"
	local card = Instance.new("Frame")
	card.BackgroundTransparency = 1
	card.AnchorPoint = Vector2.new(if left then 0 else 1, 0)
	card.Position = UDim2.fromScale(if left then 0.05 else 0.95, 0.13)
	card.Size = UDim2.fromScale(0.34, 0.12)
	card.ZIndex = 14
	card.Parent = scene

	local line = bar(card, accent, Vector2.new(if left then 0 else 1, 0), UDim2.fromScale(if left then 0 else 1, 0.62), 14)
	Pixel.tween(line, 0.45, { Size = UDim2.new(1, 0, 0, 2) })

	local title = text(card, name, P.White, UDim2.fromScale(0.5, 0.3), UDim2.fromScale(1, 0.46), 15)
	title.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
	title.MaxVisibleGraphemes = 0
	local titleStroke = outline(title, 2)

	local sub = text(card, epithet, accent:Lerp(P.Bone, 0.4), UDim2.fromScale(0.5, 0.84), UDim2.fromScale(1, 0.2), 15)
	sub.TextXAlignment = title.TextXAlignment
	sub.TextTransparency = 1
	local subStroke = outline(sub, 1)
	subStroke.Transparency = 1

	task.spawn(function()
		local n = utf8.len(name) or #name
		for i = 1, n do
			title.MaxVisibleGraphemes = i
			task.wait(0.05)
		end
		Pixel.tween(sub, 0.5, { TextTransparency = 0 })
		Pixel.tween(subStroke, 0.5, { Transparency = 0 })
	end)

	return function()
		Pixel.tween(title, 0.35, { TextTransparency = 1 })
		Pixel.tween(titleStroke, 0.35, { Transparency = 1 })
		Pixel.tween(sub, 0.35, { TextTransparency = 1 })
		Pixel.tween(subStroke, 0.35, { Transparency = 1 })
		Pixel.tween(line, 0.35, { BackgroundTransparency = 1 })
		task.delay(0.4, function()
			card:Destroy()
		end)
	end
end

---------------------------------------------------------------------------
-- 1. Title
---------------------------------------------------------------------------

-- A restrained title: the map surfaces from black under light rain, two
-- hairlines draw out, the name fades in. Any key moves on.
function Battle.title(stage: any)
	stage:setCinematic(false)
	local scene = stage:newScene(P.Black)
	local far = Battle.buildRuins(scene)
	Pixel.tween(far, T.TitleFade + T.TitleHold + 2, { Position = far.Position + UDim2.fromScale(-0.02, 0) }, Enum.EasingStyle.Linear)

	local shade = fill(scene, Color3.new(0, 0, 0), 0, 5)
	Pixel.tween(shade, T.TitleFade, { BackgroundTransparency = 0.5 })
	local floor = fill(scene, Color3.new(0, 0, 0), 0, 5)
	local floorGradient = Instance.new("UIGradient")
	floorGradient.Rotation = 90
	floorGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.55, 0.6),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	floorGradient.Parent = floor

	local rain = stage:rain(scene, 6)
	rain:setRate(Config.Rain.Rate * 0.3)

	local leftLine = bar(scene, P.Bone, Vector2.new(1, 0.5), UDim2.fromScale(0.5, 0.52), 8)
	local rightLine = bar(scene, P.Bone, Vector2.new(0, 0.5), UDim2.fromScale(0.5, 0.52), 8)
	leftLine.BackgroundTransparency = 0.3
	rightLine.BackgroundTransparency = 0.3

	local title = text(scene, Config.Title, P.White, UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.62, 0.075), 9)
	title.TextTransparency = 1
	local titleStroke = outline(title, 3)
	titleStroke.Transparency = 1
	local subtitle = text(scene, Config.Subtitle, P.Bone, UDim2.fromScale(0.5, 0.57), UDim2.fromScale(0.4, 0.024), 9)
	subtitle.TextTransparency = 1
	local prompt = text(scene, Config.TitlePrompt, P.Bone, UDim2.fromScale(0.5, 0.8), UDim2.fromScale(0.3, 0.02), 9)
	prompt.TextTransparency = 1

	local pressed = false
	stage:onAction(function(action)
		if action ~= "skip" then
			pressed = true
		end
	end)

	task.wait(T.TitleFade * 0.35)
	Pixel.tween(title, T.TitleFade, { TextTransparency = 0, Position = UDim2.fromScale(0.5, 0.44) })
	Pixel.tween(titleStroke, T.TitleFade, { Transparency = 0 })
	Pixel.tween(leftLine, T.TitleFade, { Size = UDim2.new(0.3, 0, 0, 2) })
	Pixel.tween(rightLine, T.TitleFade, { Size = UDim2.new(0.3, 0, 0, 2) })
	Stage.waitUntil(T.TitleFade * 0.6, function()
		return pressed
	end)
	Pixel.tween(subtitle, 0.8, { TextTransparency = 0.1 })

	Stage.waitUntil(T.TitleHold, function()
		return pressed
	end)
	-- A slow breathing prompt until a key, or until it moves on alone.
	local deadline = os.clock() + T.TitlePromptMax
	local bright = false
	while not pressed and os.clock() < deadline do
		bright = not bright
		Pixel.tween(prompt, 0.9, { TextTransparency = if bright then 0.15 else 0.75 }, Enum.EasingStyle.Sine)
		Stage.waitUntil(0.9, function()
			return pressed
		end)
	end
	stage:onAction(nil)
	stage:playSound(Config.Sounds.UiSelect, 0.5)

	Pixel.tween(prompt, 0.2, { TextTransparency = 1 })
	Pixel.tween(shade, 0.7, { BackgroundTransparency = 0 })
	Pixel.tween(title, 0.6, { TextTransparency = 1 })
	Pixel.tween(titleStroke, 0.6, { Transparency = 1 })
	Pixel.tween(subtitle, 0.5, { TextTransparency = 1 })
	Pixel.tween(leftLine, 0.6, { Size = UDim2.new(0, 0, 0, 2) })
	Pixel.tween(rightLine, 0.6, { Size = UDim2.new(0, 0, 0, 2) })
	task.wait(0.75)
	rain:stop()
end

---------------------------------------------------------------------------
-- 2. The CLASH button
---------------------------------------------------------------------------

-- Shows the single CLASH button and yields until it is pressed (click,
-- tap, Enter / Space / gamepad A) or presses itself. Then plays the
-- button's own cut animation.
local function clashButton(stage: any, scene: Frame)
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.8)
	holder.Size = UDim2.fromScale(0.2, 0.085)
	holder.BackgroundColor3 = P.Black
	holder.BackgroundTransparency = 0.25
	holder.BorderSizePixel = 0
	holder.ZIndex = 16
	holder.Parent = scene
	local scale = Instance.new("UIScale")
	scale.Scale = 0.7
	scale.Parent = holder
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = P.Crimson
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = holder

	-- Soft glow behind the button.
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.8)
	glow.Size = UDim2.fromScale(0.42, 0.2)
	glow.BackgroundColor3 = P.Crimson
	glow.BackgroundTransparency = 1
	glow.BorderSizePixel = 0
	glow.ZIndex = 15
	glow.Parent = scene
	local glowShape = Instance.new("UIGradient")
	glowShape.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowShape.Parent = glow

	-- Corner brackets that close in on the button.
	local brackets = {}
	for i, corner in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local b = Instance.new("Frame")
		b.BackgroundTransparency = 1
		b.AnchorPoint = corner
		b.Position = UDim2.new(corner.X, (corner.X * 2 - 1) * 26, corner.Y, (corner.Y * 2 - 1) * 18)
		b.Size = UDim2.fromOffset(14, 14)
		b.ZIndex = 17
		b.Parent = holder
		local h = Instance.new("Frame")
		h.BorderSizePixel = 0
		h.BackgroundColor3 = P.White
		h.AnchorPoint = corner
		h.Position = UDim2.fromScale(corner.X, corner.Y)
		h.Size = UDim2.new(1, 0, 0, 2)
		h.ZIndex = 17
		h.Parent = b
		local v = h:Clone()
		v.Size = UDim2.new(0, 2, 1, 0)
		v.Parent = b
		brackets[i] = { frame = b, corner = corner }
	end

	local label = text(holder, Config.ClashLabel, P.White, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.5), 18)
	label.TextTransparency = 1
	local hint = text(scene, Config.ClashHint, P.Bone, UDim2.fromScale(0.5, 0.88), UDim2.fromScale(0.24, 0.018), 16)
	hint.TextTransparency = 1

	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 19
	hit.Parent = holder

	-- Appear.
	stage:playSound(Config.Sounds.UiMove, 0.5)
	Pixel.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	Pixel.tween(stroke, 0.35, { Transparency = 0 })
	Pixel.tween(label, 0.35, { TextTransparency = 0 })
	Pixel.tween(hint, 0.6, { TextTransparency = 0.2 })
	for _, b in brackets do
		Pixel.tween(b.frame, 0.4, { Position = UDim2.new(b.corner.X, (b.corner.X * 2 - 1) * 6, b.corner.Y, (b.corner.Y * 2 - 1) * 6) }, Enum.EasingStyle.Quad)
	end

	local pressed = false
	local function press()
		pressed = true
	end
	hit.Activated:Connect(press)
	hit.MouseEnter:Connect(function()
		Pixel.tween(holder, 0.12, { BackgroundTransparency = 0.05 })
	end)
	hit.MouseLeave:Connect(function()
		Pixel.tween(holder, 0.12, { BackgroundTransparency = 0.25 })
	end)
	stage:onAction(function(action)
		if action == "confirm" then
			press()
		end
	end)

	-- Pulse while waiting. Presses itself after ClashPromptAuto seconds.
	local deadline = os.clock() + T.ClashPromptAuto
	local up = false
	while not pressed and os.clock() < deadline and stage:alive(holder) do
		up = not up
		Pixel.tween(glow, 0.7, { BackgroundTransparency = if up then 0.35 else 0.75 }, Enum.EasingStyle.Sine)
		Pixel.tween(stroke, 0.7, { Thickness = if up then 3 else 2 }, Enum.EasingStyle.Sine)
		Stage.waitUntil(0.7, function()
			return pressed
		end)
	end
	stage:onAction(nil)
	hit.Active = false

	-- The button's own animation: pop, a blade-cut through it, the panel
	-- collapses into a hairline that runs across the whole screen.
	stage:playSound(Config.Sounds.UiSelect, 0.8)
	label.TextColor3 = P.Crimson
	Pixel.tween(scale, 0.08, { Scale = 1.12 })
	Pixel.tween(glow, 0.08, { BackgroundTransparency = 0 })
	task.wait(0.08)
	local cut = Instance.new("Frame")
	cut.AnchorPoint = Vector2.new(0, 0.5)
	cut.Position = UDim2.fromScale(-0.1, 0.5)
	cut.Size = UDim2.new(0, 0, 0, 3)
	cut.Rotation = -8
	cut.BackgroundColor3 = P.White
	cut.BorderSizePixel = 0
	cut.ZIndex = 20
	cut.Parent = holder
	Pixel.tween(cut, 0.12, { Size = UDim2.new(1.2, 0, 0, 3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.12)
	stage:shake(0.2, 6)
	for _, b in brackets do
		Pixel.tween(b.frame, 0.2, { Position = UDim2.new(b.corner.X, (b.corner.X * 2 - 1) * 40, b.corner.Y, (b.corner.Y * 2 - 1) * 30) })
	end
	Pixel.tween(label, 0.15, { TextTransparency = 1 })
	Pixel.tween(hint, 0.15, { TextTransparency = 1 })
	Pixel.tween(holder, 0.2, { Size = UDim2.new(0.2, 0, 0, 2), BackgroundTransparency = 0, BackgroundColor3 = P.White }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Pixel.tween(glow, 0.25, { BackgroundTransparency = 1 })
	task.wait(0.2)
	stroke.Enabled = false
	Pixel.tween(holder, math.max(0.05, T.ClashButton - 0.4), { Size = UDim2.new(1.2, 0, 0, 2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	stage:flash(P.White, 0.03, 0.02, 0.2)
	task.wait(math.max(0.05, T.ClashButton - 0.4))
	Pixel.tween(holder, 0.2, { BackgroundTransparency = 1 })
	task.delay(0.25, function()
		holder:Destroy()
		glow:Destroy()
		hint:Destroy()
	end)
end

---------------------------------------------------------------------------
-- 3. The opening
---------------------------------------------------------------------------

function Battle.fight(stage: any)
	stage:setCinematic(true)

	-- The rainy sky opens out of black.
	local scene = stage:newScene(P.Black)
	local sky = Battle.buildSky(scene)
	stage:particles(scene, 60, P.Ember, 3, 3, Rect.new(0, 0.75, 1, 0.98))
	local rain = stage:rain(scene, 6)
	stage:playSound(Config.Sounds.Rain, 0.4, true)
	Pixel.tween(sky, 40, { Position = sky.Position + UDim2.fromScale(-0.05, 0.01) }, Enum.EasingStyle.Linear)

	local cover = fill(scene, Color3.new(0, 0, 0), 0, 15)
	Pixel.tween(cover, T.SkyReveal, { BackgroundTransparency = 1 })
	task.wait(T.SkyReveal * 0.8)
	lightning(stage)
	task.wait(0.3)

	-- KAZEA flash-steps into the air above the ruins.
	local heroHome = K.HeroHome
	local hero = char(scene, "Reaper", heroHome, K.HeroHeight, 7)
	hero.Visible = false
	local heroAt = Vector2.new(heroHome.X.Scale, heroHome.Y.Scale - K.HeroHeight * 0.5)
	stage:playSound(Config.Sounds.FlashStep, 0.8)
	speedLines(scene, heroAt.Y, 5, P.White)
	rain:freeze(heroAt, Config.Rain.FreezeRadius * 0.7, T.HeroArrive)
	stage:shockwave(scene, heroAt, P.White, 0.02, 0.4, 0.3, 9)
	task.wait(0.12)
	hero.Visible = true
	afterimages(scene, "Reaper", hero, 3, P.Crimson, "right", -1)

	local hovering = true
	task.spawn(function()
		local up = false
		while hovering and stage:alive(hero) do
			up = not up
			hero.Position = heroHome + UDim2.fromOffset(0, up and -6 or 0)
			task.wait(0.45)
		end
	end)
	task.wait(T.HeroArrive * 0.5)

	local hideHeroCard = nameCard(scene, Config.HeroName, Config.HeroEpithet, "left", P.Crimson)
	task.wait(T.NameCard)
	hideHeroCard()

	-- THE SOVEREIGN is simply there after the next lightning strike.
	local rivalHome = K.RivalHome
	local rival = char(scene, "Sovereign", rivalHome, K.RivalHeight, 7, "left")
	rival.Visible = false
	lightning(stage)
	task.wait(0.06)
	rival.Visible = true
	stage:particles(scene, 20, P.RivalBlade, 6, 6, Rect.new(rivalHome.X.Scale - 0.06, 0.2, rivalHome.X.Scale + 0.06, rivalHome.Y.Scale))
	local hideRivalCard = nameCard(scene, Config.RivalName, Config.RivalEpithet, "right", P.Gold)
	task.wait(T.RivalArrives)
	hideRivalCard()

	-- One clear action. Waits for the player (or presses itself).
	clashButton(stage, scene)
	hovering = false

	-- Flash-step exchanges above the ruins.
	for i, at in K.Exchanges do
		stage:playSound(Config.Sounds.FlashStep, 0.7)
		afterimages(scene, "Reaper", hero, 2, P.Crimson, "right")
		afterimages(scene, "Sovereign", rival, 2, P.RivalBlade, "left", -1)
		local heroFrom = Vector2.new(hero.Position.X.Scale, hero.Position.Y.Scale - K.HeroHeight * 0.5)
		rain:freeze(heroFrom, Config.Rain.FreezeRadius * 0.6, T.Exchange * 2)
		hero.Visible = false
		rival.Visible = false
		speedLines(scene, at.Y, 6, if i % 2 == 0 then P.RivalBlade else P.White)
		task.wait(0.1)

		-- Both appear at the meeting point, blades locked.
		hero.Position = UDim2.fromScale(at.X - 0.07, at.Y + K.HeroHeight * 0.5)
		rival.Position = UDim2.fromScale(at.X + 0.07, at.Y + K.RivalHeight * 0.45)
		hero.Visible = true
		rival.Visible = true
		stage:playSound(Config.Sounds.Clang, 0.8)
		stage:slashFx(scene, "FxSlash", at, 0.3, P.Gold, i % 2 == 0)
		stage:burst(scene, at, P.Gold, 16)
		stage:burst(scene, at, P.White, 8)
		stage:shockwave(scene, at, P.White, 0.04, 0.35, 0.3, 9)
		rain:freeze(at, Config.Rain.FreezeRadius * 0.5, T.Exchange)
		stage:shake(0.25, 8 + i * 3)
		stage:flash(P.White, 0.02, 0.01, 0.12)
		task.wait(T.Exchange)
	end

	-- They break apart to their own sides of the sky.
	Pixel.tween(hero, 0.25, { Position = heroHome }, Enum.EasingStyle.Quad)
	Pixel.tween(rival, 0.25, { Position = rivalHome }, Enum.EasingStyle.Quad)
	task.wait(0.35)

	-- Release: the sky sinks to black, crimson pressure, KAZEA's new form.
	local dark = fill(scene, Color3.new(0, 0, 0), 1, 10)
	Pixel.tween(dark, 0.3, { BackgroundTransparency = 0.2 })
	local glowSil = Stage.character("Reaper", { tint = P.Crimson, face = "right" })
	glowSil.Parent = scene
	Stage.place(glowSil, hero.AnchorPoint, hero.Position, hero.Size, 11)
	hero:Destroy()
	local releaseAt = Vector2.new(heroHome.X.Scale, heroHome.Y.Scale - K.HeroHeight * 0.5)
	rain:freeze(releaseAt, 0.16, T.Release)
	task.wait(0.35)

	stage:playSound(Config.Sounds.Release, 0.9)
	local word = text(scene, Config.ReleaseWord, P.Crimson, UDim2.fromScale(0.5, 0.2), UDim2.fromScale(0.6, 0.08), 13)
	outline(word, 3)
	word.MaxVisibleGraphemes = 0
	local wordLen = #Config.ReleaseWord
	for i = 1, wordLen do
		word.MaxVisibleGraphemes = i
		task.wait(0.04)
	end
	stage:flash(P.Crimson, 0.03, 0.05, 0.3)
	stage:shake(0.6, 14)
	glowSil:Destroy()
	local released = char(scene, "ReaperReleased", heroHome, K.HeroHeight * 1.05, 11)
	stage:particles(scene, T.Release + T.FinalClash, P.Crimson, 40, 10, Rect.new(releaseAt.X - 0.07, 0.1, releaseAt.X + 0.07, heroHome.Y.Scale))
	stage:shockwave(scene, releaseAt, P.Crimson, 0.05, 0.9, 0.5, 12)
	task.wait(math.max(0.2, T.Release - 0.35 - wordLen * 0.04))
	Pixel.tween(word, 0.2, { TextTransparency = 1 })
	Pixel.tween(dark, 0.25, { BackgroundTransparency = 1 })
	Stage.setZ(released, 7)

	-- Final collision: KAZEA flash-steps in, crimson crescent meets pale blade.
	stage:playSound(Config.Sounds.FlashStep, 0.8)
	afterimages(scene, "ReaperReleased", released, 3, P.Crimson, "right")
	released.Visible = false
	rain:freeze(releaseAt, Config.Rain.FreezeRadius, T.FinalClash)
	speedLines(scene, 0.45, 8, P.Crimson)
	task.wait(0.16)
	released.Position = UDim2.fromScale(0.56, rivalHome.Y.Scale + 0.02)
	released.Visible = true
	local meet = Vector2.new(0.66, rivalHome.Y.Scale - K.RivalHeight * 0.5)
	stage:projectileFx(scene, "FxCrescent", Vector2.new(0.52, meet.Y), meet, 0.42, 0.18, P.Crimson)
	stage:projectileFx(scene, "FxPaleBlade", Vector2.new(0.9, meet.Y), meet, 0.28, 0.18, P.RivalBlade)
	task.wait(0.18)

	-- Impact frame: white world, black silhouettes.
	local heroSil = silhouetteOf(scene, "ReaperReleased", released, Color3.new(0, 0, 0))
	local rivalSil = silhouetteOf(scene, "Sovereign", rival, Color3.new(0, 0, 0), "left")
	stage:playSound(Config.Sounds.Impact, 1)
	local white = fill(scene, P.White, 0, 7)
	heroSil.Visible = true
	rivalSil.Visible = true
	Stage.setZ(heroSil, 8)
	Stage.setZ(rivalSil, 8)
	rain:clearAll(0.6)
	stage:shake(1.1, 26)
	task.wait(0.14)
	white:Destroy()
	heroSil:Destroy()
	rivalSil:Destroy()
	stage:burst(scene, meet, P.Crimson, 30)
	stage:burst(scene, meet, P.RivalBlade, 30)
	stage:shockwave(scene, meet, P.White, 0.05, 1.6, 0.7)
	task.wait(math.max(0.2, T.FinalClash - 0.5))

	-- White-out, one closing line, then on to race select.
	rain:stop()
	stage:stopLoops(T.WhiteOut)
	stage.flashFrame.BackgroundColor3 = P.White
	Pixel.tween(stage.flashFrame, T.WhiteOut, { BackgroundTransparency = 0 })
	task.wait(T.WhiteOut)
	local closing = text(stage.flashFrame, Config.ClosingLine, P.Ink, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.026), 26)
	closing.TextTransparency = 1
	Pixel.tween(closing, 0.6, { TextTransparency = 0 })
	task.wait(T.Closing)
	Pixel.tween(closing, 0.4, { TextTransparency = 1 })
	task.wait(0.4)
	closing:Destroy()
end

return Battle
