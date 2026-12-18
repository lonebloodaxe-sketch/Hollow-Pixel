-- Hollow Pixel: opening intro.
-- Lives in ReplicatedFirst so it shows before the rest of the game loads.
-- Beat sheet (follows the reference trailer's rhythm):
--   1. Black screen, a pair of hollow eyes snaps open.
--   2. Montage of pixel scenes with captions (soul, story, training, hunt, battles).
--   3. Climax: spirit-pressure streaks and a giant crescent slash.
--   4. Title card, "press any key" to continue.
-- When it finishes it sets the player attribute "IntroFinished" and fires
-- ReplicatedFirst.IntroFinished so menus can wait for it.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(script:WaitForChild("Config"))
local Pixel = require(script:WaitForChild("Pixel"))

local P = Config.Palette
local C = Config.SpriteColors
local T = Config.Timing

local finishedEvent = Instance.new("BindableEvent")
finishedEvent.Name = "IntroFinished"
finishedEvent.Parent = ReplicatedFirst

local player = Players.LocalPlayer

if not Config.Enabled then
	player:SetAttribute("IntroFinished", true)
	finishedEvent:Fire()
	return
end

ReplicatedFirst:RemoveDefaultLoadingScreen()

local playerGui = player:WaitForChild("PlayerGui")

local function setCoreGui(enabled: boolean)
	-- SetCoreGuiEnabled can fail very early in startup; retry a few times.
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, enabled) then
				return
			end
			task.wait(0.2)
		end
	end)
end
setCoreGui(false)

---------------------------------------------------------------------------
-- Root GUI
---------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "HollowIntro"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local stage = Instance.new("Frame")
stage.Name = "Stage"
stage.Size = UDim2.fromScale(1, 1)
stage.BackgroundColor3 = P.Black
stage.BorderSizePixel = 0
stage.ClipsDescendants = true
stage.Parent = gui

local sceneLayer = Instance.new("Frame")
sceneLayer.Name = "Scene"
sceneLayer.Size = UDim2.fromScale(1, 1)
sceneLayer.BackgroundTransparency = 1
sceneLayer.ZIndex = 1
sceneLayer.Parent = stage

-- Cinematic letterbox bars.
for _, anchorY in { 0, 1 } do
	local bar = Instance.new("Frame")
	bar.Name = "Letterbox"
	bar.AnchorPoint = Vector2.new(0, anchorY)
	bar.Position = UDim2.fromScale(0, anchorY)
	bar.Size = UDim2.fromScale(1, 0.07)
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.ZIndex = 20
	bar.Parent = stage
end

-- CRT scanlines sell the pixel look.
local scanlines = Instance.new("Frame")
scanlines.Name = "Scanlines"
scanlines.Size = UDim2.fromScale(1, 1)
scanlines.BackgroundTransparency = 1
scanlines.ZIndex = 30
scanlines.Parent = gui
for i = 0, 119 do
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Color3.new(0, 0, 0)
	line.BackgroundTransparency = 0.82
	line.Position = UDim2.fromScale(0, i / 120)
	line.Size = UDim2.new(1, 0, 0, 1)
	line.ZIndex = 30
	line.Parent = scanlines
end

-- Vignette.
local vignette = Instance.new("Frame")
vignette.Name = "Vignette"
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundColor3 = Color3.new(0, 0, 0)
vignette.BorderSizePixel = 0
vignette.ZIndex = 29
vignette.Parent = gui
local vignetteGradient = Instance.new("UIGradient")
vignetteGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.35),
	NumberSequenceKeypoint.new(0.18, 1),
	NumberSequenceKeypoint.new(0.82, 1),
	NumberSequenceKeypoint.new(1, 0.35),
})
vignetteGradient.Parent = vignette

local flashFrame = Instance.new("Frame")
flashFrame.Name = "Flash"
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundColor3 = P.White
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.ZIndex = 25
flashFrame.Parent = gui

local captionLabel = Instance.new("TextLabel")
captionLabel.Name = "Caption"
captionLabel.AnchorPoint = Vector2.new(0.5, 0.5)
captionLabel.Position = UDim2.fromScale(0.5, 0.88)
captionLabel.Size = UDim2.fromScale(0.9, 0.05)
captionLabel.BackgroundTransparency = 1
captionLabel.FontFace = Config.Font
captionLabel.TextColor3 = P.White
captionLabel.TextScaled = true
captionLabel.Text = ""
captionLabel.ZIndex = 22
captionLabel.Parent = gui
local captionStroke = Instance.new("UIStroke")
captionStroke.Thickness = 2
captionStroke.Color = Color3.new(0, 0, 0)
captionStroke.Parent = captionLabel
local captionSize = Instance.new("UITextSizeConstraint")
captionSize.MaxTextSize = 28
captionSize.Parent = captionLabel

local skipButton = Instance.new("TextButton")
skipButton.Name = "Skip"
skipButton.AnchorPoint = Vector2.new(1, 0)
skipButton.Position = UDim2.new(1, -16, 0.015, 0)
skipButton.Size = UDim2.fromOffset(110, 30)
skipButton.BackgroundColor3 = P.Black
skipButton.BackgroundTransparency = 0.3
skipButton.BorderSizePixel = 0
skipButton.FontFace = Config.Font
skipButton.TextColor3 = P.White
skipButton.TextSize = 12
skipButton.Text = "SKIP >"
skipButton.AutoButtonColor = true
skipButton.ZIndex = 40
skipButton.Parent = gui
local skipStroke = Instance.new("UIStroke")
skipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
skipStroke.Color = P.White
skipStroke.Thickness = 2
skipStroke.Parent = skipButton

gui.Parent = playerGui

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

local function alive(inst: Instance): boolean
	return inst:IsDescendantOf(gui)
end

local music: Sound? = nil

local function playSound(id: string, volume: number?, looped: boolean?): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.Looped = looped or false
	sound.Parent = SoundService
	sound:Play()
	if not sound.Looped then
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
	return sound
end

local function newScene(color: Color3): Frame
	sceneLayer:ClearAllChildren()
	local scene = Instance.new("Frame")
	scene.Name = "Shot"
	scene.Size = UDim2.fromScale(1, 1)
	scene.BackgroundColor3 = color
	scene.BorderSizePixel = 0
	scene.Parent = sceneLayer
	return scene
end

local function gradient(frame: GuiObject, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = frame
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
end

local function place(sprite: GuiObject, anchor: Vector2, pos: UDim2, size: UDim2, z: number?)
	sprite.AnchorPoint = anchor
	sprite.Position = pos
	sprite.Size = size
	sprite.ZIndex = z or 2
	for _, child in sprite:GetChildren() do
		if child:IsA("GuiObject") then
			child.ZIndex = z or 2
		end
	end
end

local function caption(text: string)
	captionLabel.Text = text
	captionLabel.MaxVisibleGraphemes = 0
	captionLabel.TextTransparency = 0
	captionStroke.Transparency = 0
	-- Typewriter, one character at a time like an old RPG text box.
	task.spawn(function()
		for i = 1, #text do
			if captionLabel.Text ~= text then
				return
			end
			captionLabel.MaxVisibleGraphemes = i
			task.wait(0.03)
		end
	end)
end

local function hideCaption()
	Pixel.tween(captionLabel, 0.2, { TextTransparency = 1 })
	Pixel.tween(captionStroke, 0.2, { Transparency = 1 })
end

local function flash(color: Color3, inTime: number, hold: number, outTime: number)
	flashFrame.BackgroundColor3 = color
	Pixel.tween(flashFrame, inTime, { BackgroundTransparency = 0 })
	task.delay(inTime + hold, function()
		Pixel.tween(flashFrame, outTime, { BackgroundTransparency = 1 })
	end)
end

local shakeConnection: RBXScriptConnection? = nil
local function shake(duration: number, intensity: number)
	if shakeConnection then
		shakeConnection:Disconnect()
	end
	local started = os.clock()
	local rng = Random.new()
	shakeConnection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t >= duration then
			stage.Position = UDim2.new()
			if shakeConnection then
				shakeConnection:Disconnect()
				shakeConnection = nil
			end
			return
		end
		local power = intensity * (1 - t / duration)
		-- Snap to whole pixels so the shake feels chunky.
		stage.Position = UDim2.fromOffset(
			math.round(rng:NextNumber(-power, power) / 4) * 4,
			math.round(rng:NextNumber(-power, power) / 4) * 4
		)
	end)
end

-- Square "spirit particles" that drift upward and fade.
local function particles(parent: GuiObject, duration: number, color: Color3, rate: number, z: number?)
	task.spawn(function()
		local rng = Random.new()
		local stopAt = os.clock() + duration
		while os.clock() < stopAt and alive(parent) do
			local size = rng:NextInteger(1, 3) * 4
			local p = Instance.new("Frame")
			p.BorderSizePixel = 0
			p.BackgroundColor3 = color
			p.Size = UDim2.fromOffset(size, size)
			p.Position = UDim2.new(rng:NextNumber(0, 1), 0, 1.02, 0)
			p.ZIndex = z or 3
			p.Parent = parent
			local life = rng:NextNumber(1.2, 2.4)
			Pixel.tween(p, life, {
				Position = UDim2.new(p.Position.X.Scale + rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(0.2, 0.7), 0),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Linear)
			task.delay(life, function()
				p:Destroy()
			end)
			task.wait(1 / rate)
		end
	end)
end

-- Horizontal speed streaks racing left (spirit pressure).
local function streaks(parent: GuiObject, colors: { Color3 }, duration: number, rate: number)
	task.spawn(function()
		local rng = Random.new()
		local stopAt = os.clock() + duration
		while os.clock() < stopAt and alive(parent) do
			local s = Instance.new("Frame")
			s.BorderSizePixel = 0
			s.BackgroundColor3 = colors[rng:NextInteger(1, #colors)]
			s.BackgroundTransparency = rng:NextNumber(0, 0.5)
			s.Size = UDim2.new(rng:NextNumber(0.2, 0.6), 0, 0, rng:NextInteger(1, 3) * 4)
			s.Position = UDim2.fromScale(1.05, rng:NextNumber(0.05, 0.95))
			s.ZIndex = 2
			s.Parent = parent
			local life = rng:NextNumber(0.25, 0.6)
			Pixel.tween(s, life, { Position = UDim2.fromScale(-0.7, s.Position.Y.Scale) }, Enum.EasingStyle.Linear)
			task.delay(life, function()
				s:Destroy()
			end)
			task.wait(1 / rate)
		end
	end)
end

local function label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, z: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = Config.Font
	l.Text = text
	l.TextColor3 = color or P.White
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Position = pos
	l.Size = size
	l.ZIndex = z or 4
	l.Parent = parent
	return l
end

local function panel(parent: Instance, pos: UDim2, size: UDim2, z: number?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = P.Black
	f.BackgroundTransparency = 0.1
	f.BorderSizePixel = 0
	f.Position = pos
	f.Size = size
	f.ZIndex = z or 3
	f.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = P.White
	stroke.Thickness = 2
	stroke.Parent = f
	return f
end

---------------------------------------------------------------------------
-- Shots
---------------------------------------------------------------------------

local function shotEyes()
	local scene = newScene(P.Black)
	local eyes = {}
	for i, x in { 0.3, 0.7 } do
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(x, 0.42)
		holder.Size = UDim2.fromScale(0.3, 0.3)
		holder.ZIndex = 5
		holder.Parent = scene
		local states = {}
		for _, name in { "EyeClosed", "EyeHalf", "EyeOpen" } do
			-- Mirror the right eye so the pair faces inward.
			local rows = Config.Sprites[name]
			if i == 2 then
				local mirrored = {}
				for r, row in rows do
					mirrored[r] = string.reverse(row)
				end
				rows = mirrored
			end
			local s = Pixel.sprite(rows, C, holder)
			place(s, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), 5)
			s.Visible = name == "EyeClosed"
			states[name] = s
		end
		eyes[i] = { holder = holder, states = states }
	end

	local function show(state: string)
		for _, eye in eyes do
			for name, s in eye.states do
				s.Visible = name == state
			end
		end
	end

	task.wait(T.EyesClosed)
	show("EyeHalf")
	task.wait(T.EyesHalf)
	show("EyeOpen")
	playSound(Config.Sounds.EyeOpen, 0.8)
	flash(P.Gold, 0.05, 0.05, 0.4)
	shake(0.6, 14)

	-- The air turns red with spiritual pressure.
	local mist = Instance.new("Frame")
	mist.Size = UDim2.fromScale(1, 1)
	mist.BorderSizePixel = 0
	mist.BackgroundTransparency = 1
	mist.ZIndex = 1
	mist.Parent = scene
	gradient(mist, P.Black, P.DeepRed)
	Pixel.tween(mist, 1.2, { BackgroundTransparency = 0 })
	particles(scene, T.EyesOpen, P.Blood, 30, 2)
	particles(scene, T.EyesOpen, P.Ember, 10, 2)

	-- Slow push-in on the eyes.
	for _, eye in eyes do
		Pixel.tween(eye.holder, T.EyesOpen, { Size = UDim2.fromScale(0.38, 0.38) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	end
	task.wait(T.EyesOpen - 0.3)
	flash(P.White, 0.15, 0.1, 0.35)
	task.wait(0.25)
end

local Shots = {}

function Shots.Rooftop(scene: Frame)
	gradient(scene, P.Night, P.SpiritDeep)
	local moon = Pixel.sprite(Pixel.circle(24, "W", "b"), C, scene)
	place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.74, 0.3), UDim2.fromScale(0.3, 0.3), 2)

	local skyline = Pixel.sprite(Pixel.skyline(96, 22, 7), C, scene)
	place(skyline, Vector2.new(0.5, 1), UDim2.fromScale(0.52, 1.02), UDim2.fromScale(1.1, 0.55), 3)
	Pixel.tween(skyline, T.Caption, { Position = UDim2.fromScale(0.48, 1.02) }, Enum.EasingStyle.Linear)

	local reaper = Pixel.sprite(Config.Sprites.Reaper, C, scene)
	place(reaper, Vector2.new(0.5, 1), UDim2.fromScale(0.36, 0.8), UDim2.fromScale(0.16, 0.34), 4)
	particles(scene, T.Caption, P.Spirit, 14, 3)
end

function Shots.Chapters(scene: Frame)
	scene.BackgroundColor3 = P.Ink
	local count = #Config.Chapters
	for i, chapter in Config.Chapters do
		local x = 0.06 + (i - 1) * (0.88 / count)
		local card = panel(scene, UDim2.fromScale(x, 1.1), UDim2.fromScale(0.88 / count - 0.02, 0.62), 3)
		gradient(card, P.SpiritDeep, P.Black)

		local thumb = Pixel.sprite(Pixel.skyline(40, 16, 20 + i), C, card)
		place(thumb, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.7), UDim2.fromScale(1, 0.5), 4)

		label(card, chapter.Number, UDim2.fromScale(0.08, 0.05), UDim2.fromScale(0.4, 0.09), P.Gold, 5)
		label(card, chapter.Name, UDim2.fromScale(0.08, 0.76), UDim2.fromScale(0.86, 0.07), P.White, 5)
		label(card, chapter.Missions, UDim2.fromScale(0.08, 0.88), UDim2.fromScale(0.6, 0.05), P.Bone, 5)

		task.delay((i - 1) * 0.15, function()
			Pixel.tween(card, 0.45, { Position = UDim2.fromScale(x, 0.17) }, Enum.EasingStyle.Back)
		end)
	end
end

function Shots.Training(scene: Frame)
	gradient(scene, P.SpiritDeep, P.Night)
	local reaper = Pixel.sprite(Config.Sprites.Reaper, C, scene)
	place(reaper, Vector2.new(0.5, 1), UDim2.fromScale(0.24, 0.84), UDim2.fromScale(0.2, 0.5), 4)
	particles(scene, T.Caption, P.Spirit, 40, 3)

	local box = panel(scene, UDim2.fromScale(0.46, 0.18), UDim2.fromScale(0.46, 0.6), 3)
	label(box, "TRAINING", UDim2.fromScale(0.06, 0.06), UDim2.fromScale(0.5, 0.08), P.White, 5)
	local level = label(box, "LV 13", UDim2.fromScale(0.7, 0.06), UDim2.fromScale(0.26, 0.08), P.Gold, 5)
	level.TextXAlignment = Enum.TextXAlignment.Right

	for i, stat in Config.Stats do
		local y = 0.24 + (i - 1) * 0.18
		label(box, stat.Name, UDim2.fromScale(0.06, y), UDim2.fromScale(0.3, 0.06), P.Bone, 5)
		local track = Instance.new("Frame")
		track.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
		track.BorderSizePixel = 0
		track.Position = UDim2.fromScale(0.06, y + 0.08)
		track.Size = UDim2.fromScale(0.88, 0.05)
		track.ZIndex = 5
		track.Parent = box
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = stat.Color
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(0, 1)
		fill.ZIndex = 6
		fill.Parent = track
		task.delay(0.2 + i * 0.15, function()
			Pixel.tween(fill, 1.1, { Size = UDim2.fromScale(stat.Value, 1) }, Enum.EasingStyle.Quart)
		end)
	end
	task.delay(1.6, function()
		if alive(level) then
			level.Text = "LV 14"
			flash(P.Spirit, 0.05, 0, 0.3)
		end
	end)
end

function Shots.Hunt(scene: Frame)
	gradient(scene, P.DeepRed, P.Black)
	local moon = Pixel.sprite(Pixel.circle(20, "R"), C, scene)
	place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.32), UDim2.fromScale(0.34, 0.34), 2)

	local ground = Instance.new("Frame")
	ground.BackgroundColor3 = P.Black
	ground.BorderSizePixel = 0
	ground.Position = UDim2.fromScale(0, 0.8)
	ground.Size = UDim2.fromScale(1, 0.2)
	ground.ZIndex = 3
	ground.Parent = scene

	local reaper = Pixel.sprite(Config.Sprites.Reaper, C, scene)
	place(reaper, Vector2.new(0.5, 1), UDim2.fromScale(0.24, 0.82), UDim2.fromScale(0.15, 0.32), 4)

	local hollow = Pixel.sprite(Config.Sprites.Hollow, C, scene)
	place(hollow, Vector2.new(0.5, 1), UDim2.fromScale(0.74, 0.82), UDim2.fromScale(0.36, 0.46), 4)
	-- Menacing bob, in whole steps.
	task.spawn(function()
		local up = false
		while alive(hollow) do
			up = not up
			hollow.Position = UDim2.new(0.74, 0, 0.82, up and -8 or 0)
			task.wait(0.3)
		end
	end)
	particles(scene, T.Caption, P.Ember, 18, 3)
end

function Shots.Split(scene: Frame)
	scene.BackgroundTransparency = 1

	local left = Instance.new("Frame")
	left.BorderSizePixel = 0
	left.Size = UDim2.fromScale(1, 1)
	left.ZIndex = 1
	left.Parent = scene
	gradient(left, P.Ember, P.DeepRed)

	local right = Instance.new("Frame")
	right.BorderSizePixel = 0
	right.Size = UDim2.fromScale(1, 1)
	right.ZIndex = 2
	right.Parent = scene
	local rg = Instance.new("UIGradient")
	rg.Color = ColorSequence.new(P.Night, P.SpiritDeep)
	rg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.58, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	rg.Parent = right
	right.BackgroundColor3 = Color3.new(1, 1, 1)

	local hollow = Pixel.sprite(Config.Sprites.Hollow, C, scene)
	place(hollow, Vector2.new(0.5, 1), UDim2.fromScale(0.2, 0.84), UDim2.fromScale(0.24, 0.32), 4)
	local reaper = Pixel.sprite(Config.Sprites.Reaper, C, scene)
	place(reaper, Vector2.new(0.5, 1), UDim2.fromScale(0.8, 0.84), UDim2.fromScale(0.14, 0.32), 4)

	task.delay(1.1, function()
		if not alive(scene) then
			return
		end
		playSound(Config.Sounds.Whoosh)
		Pixel.tween(hollow, 0.35, { Position = UDim2.fromScale(0.44, 0.84) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Pixel.tween(reaper, 0.35, { Position = UDim2.fromScale(0.56, 0.84) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.35)
		flash(P.White, 0.03, 0.08, 0.4)
		shake(0.5, 18)
	end)
end

local function shotClash()
	local scene = newScene(P.Black)
	streaks(scene, { P.Blood, P.White, Color3.fromRGB(120, 60, 200), P.Steel }, T.Clash, 45)

	local reaper = Pixel.sprite(Config.Sprites.Reaper, C, scene)
	place(reaper, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.86), UDim2.fromScale(0.2, 0.5), 4)
	particles(scene, T.Clash, P.Blood, 50, 3)
	particles(scene, T.Clash, P.Black, 30, 3)

	task.wait(T.Clash * 0.45)

	-- The big crescent slash sweeps across the screen.
	playSound(Config.Sounds.Slash, 0.9)
	local slash = Pixel.sprite(Pixel.crescent(44, "k", "R"), C, scene)
	place(slash, Vector2.new(0.5, 0.5), UDim2.fromScale(-0.4, 0.5), UDim2.fromScale(1.1, 1.1), 6)
	slash.Rotation = -20
	Pixel.tween(slash, 0.45, { Position = UDim2.fromScale(1.5, 0.45), Rotation = 10 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.3)
	shake(0.9, 26)
	flash(P.Blood, 0.02, 0.05, 0.15)
	task.wait(0.25)
	flash(P.White, 0.05, 0.25, 0.6)
	task.wait(T.Clash * 0.55 - 0.55)
end

---------------------------------------------------------------------------
-- Title card and finish
---------------------------------------------------------------------------

local titleShown = false
local finished = false

local function finish()
	if finished then
		return
	end
	finished = true
	if shakeConnection then
		shakeConnection:Disconnect()
		shakeConnection = nil
	end
	local fade = Instance.new("Frame")
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 50
	fade.Parent = gui
	Pixel.tween(fade, 0.6, { BackgroundTransparency = 0 })
	if music then
		Pixel.tween(music, 0.8, { Volume = 0 })
	end
	task.wait(0.7)
	-- Reveal the world underneath, then drop the cover.
	scanlines.Visible = false
	vignette.Visible = false
	stage.Visible = false
	captionLabel.Visible = false
	skipButton.Visible = false
	Pixel.tween(fade, 0.6, { BackgroundTransparency = 1 })
	task.wait(0.6)
	gui:Destroy()
	if music then
		music:Destroy()
	end
	setCoreGui(true)
	player:SetAttribute("IntroFinished", true)
	finishedEvent:Fire()
end

local function showTitle()
	if titleShown then
		return
	end
	titleShown = true
	skipButton.Visible = false
	hideCaption()
	stage.Position = UDim2.new()
	local scene = newScene(P.Black)
	flashFrame.BackgroundTransparency = 1

	-- Pixel drop shadow: a gold copy offset down-right behind the title.
	local function titleText(color: Color3, offset: number, z: number): TextLabel
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.new(0.5, offset, 0.44, offset)
		t.Size = UDim2.fromScale(0.8, 0.12)
		t.BackgroundTransparency = 1
		t.FontFace = Config.Font
		t.Text = Config.Title
		t.TextColor3 = color
		t.TextScaled = true
		t.MaxVisibleGraphemes = 0
		t.ZIndex = z
		t.Parent = scene
		return t
	end
	local shadow = titleText(P.Blood, 6, 3)
	local title = titleText(P.White, 0, 4)

	local subtitle = Instance.new("TextLabel")
	subtitle.AnchorPoint = Vector2.new(0.5, 0.5)
	subtitle.Position = UDim2.fromScale(0.5, 0.55)
	subtitle.Size = UDim2.fromScale(0.5, 0.03)
	subtitle.BackgroundTransparency = 1
	subtitle.FontFace = Config.Font
	subtitle.Text = Config.Subtitle
	subtitle.TextColor3 = P.Bone
	subtitle.TextScaled = true
	subtitle.TextTransparency = 1
	subtitle.ZIndex = 4
	subtitle.Parent = scene

	local prompt = subtitle:Clone()
	prompt.Position = UDim2.fromScale(0.5, 0.78)
	prompt.Text = Config.PressPrompt
	prompt.TextColor3 = P.White
	prompt.Parent = scene

	particles(scene, 1e6, P.Blood, 6, 2)
	playSound(Config.Sounds.Title, 0.8)

	-- Letters stamp in one by one.
	local letters = utf8.len(Config.Title) or #Config.Title
	for i = 1, letters do
		title.MaxVisibleGraphemes = i
		shadow.MaxVisibleGraphemes = i
		task.wait(T.TitleFadeIn / letters)
	end
	shake(0.3, 8)
	Pixel.tween(subtitle, 0.6, { TextTransparency = 0 })
	task.wait(0.6)

	-- Blink the prompt and wait for any input.
	task.spawn(function()
		while alive(prompt) do
			prompt.TextTransparency = 0
			task.wait(0.55)
			if not alive(prompt) then
				break
			end
			prompt.TextTransparency = 1
			task.wait(0.35)
		end
	end)

	local connection: RBXScriptConnection
	connection = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if
			t == Enum.UserInputType.Keyboard
			or t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or t == Enum.UserInputType.Gamepad1
		then
			connection:Disconnect()
			task.spawn(finish)
		end
	end)
end

---------------------------------------------------------------------------
-- Run
---------------------------------------------------------------------------

local function run()
	music = playSound(Config.Sounds.Music, 0.5, true)
	shotEyes()
	for _, shot in Config.Montage do
		local build = Shots[shot.Scene]
		if build then
			local scene = newScene(P.Black)
			build(scene)
			playSound(Config.Sounds.Whoosh, 0.4)
			caption(shot.Caption)
			task.wait(T.Caption)
		end
	end
	hideCaption()
	shotClash()
	showTitle()
end

local sequence = task.spawn(run)

skipButton.Activated:Connect(function()
	if titleShown then
		return
	end
	task.cancel(sequence)
	showTitle()
end)
