-- Hollow Pixel: the intro's screen and shared effects.
-- Builds the ScreenGui (stage, letterbox, scanlines, vignette, flash,
-- caption, skip button) and exposes the helpers every shot and menu uses:
-- scenes, flashes, shake, particles, bursts, rain, labels, panels, input.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))

local P = Config.Palette

export type Action = "left" | "right" | "up" | "down" | "confirm" | "back" | "skip" | "any"

local Stage = {}
Stage.__index = Stage

-- name/displayOrder let other screens (the combat prototype) reuse this.
function Stage.new(name: string?, displayOrder: number?)
	local self = setmetatable({}, Stage)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = name or "HollowIntro"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = displayOrder or 1000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.gui = gui

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.Size = UDim2.fromScale(1, 1)
	stage.BackgroundColor3 = P.Black
	stage.BorderSizePixel = 0
	stage.ClipsDescendants = true
	stage.Parent = gui
	self.stage = stage

	local sceneLayer = Instance.new("Frame")
	sceneLayer.Name = "Scene"
	sceneLayer.Size = UDim2.fromScale(1, 1)
	sceneLayer.BackgroundTransparency = 1
	sceneLayer.ZIndex = 1
	sceneLayer.Parent = stage
	self.sceneLayer = sceneLayer

	-- Cinematic letterbox bars (hidden in menus).
	self.letterbox = {}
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
		table.insert(self.letterbox, bar)
	end

	-- CRT scanlines sell the pixel look.
	local scanlines = Instance.new("Frame")
	scanlines.Name = "Scanlines"
	scanlines.Size = UDim2.fromScale(1, 1)
	scanlines.BackgroundTransparency = 1
	scanlines.ZIndex = 30
	scanlines.Active = false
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
	self.scanlines = scanlines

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
	self.vignette = vignette

	local flashFrame = Instance.new("Frame")
	flashFrame.Name = "Flash"
	flashFrame.Size = UDim2.fromScale(1, 1)
	flashFrame.BackgroundColor3 = P.White
	flashFrame.BackgroundTransparency = 1
	flashFrame.BorderSizePixel = 0
	flashFrame.ZIndex = 25
	flashFrame.Parent = gui
	self.flashFrame = flashFrame

	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.Position = UDim2.fromScale(0.5, 0.88)
	caption.Size = UDim2.fromScale(0.9, 0.05)
	caption.BackgroundTransparency = 1
	caption.FontFace = Config.Font
	caption.TextColor3 = P.White
	caption.TextScaled = true
	caption.Text = ""
	caption.ZIndex = 22
	caption.Parent = gui
	local captionStroke = Instance.new("UIStroke")
	captionStroke.Thickness = 2
	captionStroke.Color = Color3.new(0, 0, 0)
	captionStroke.Parent = caption
	local captionSize = Instance.new("UITextSizeConstraint")
	captionSize.MaxTextSize = 28
	captionSize.Parent = caption
	self.caption = caption
	self.captionStroke = captionStroke

	local skip = Instance.new("TextButton")
	skip.Name = "Skip"
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -16, 0.015, 0)
	skip.Size = UDim2.fromOffset(110, 30)
	skip.BackgroundColor3 = P.Black
	skip.BackgroundTransparency = 0.3
	skip.BorderSizePixel = 0
	skip.FontFace = Config.Font
	skip.TextColor3 = P.White
	skip.TextSize = 12
	skip.Text = "SKIP >"
	skip.ZIndex = 40
	skip.Parent = gui
	local skipStroke = Instance.new("UIStroke")
	skipStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	skipStroke.Color = P.White
	skipStroke.Thickness = 2
	skipStroke.Parent = skip
	self.skipButton = skip

	self.shakeConnection = nil :: RBXScriptConnection?
	self.actionHandler = nil :: ((Action) -> ())?
	self.loops = {} :: { Sound }

	self.inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
		local action = Stage.toAction(input)
		if action == nil then
			return
		end
		-- Let typing in other text boxes through; menus here have none.
		if processed and input.UserInputType == Enum.UserInputType.Keyboard and UserInputService:GetFocusedTextBox() then
			return
		end
		local handler = self.actionHandler
		if handler then
			handler(action)
		end
	end)

	gui.Parent = playerGui
	return self
end

-- Keyboard, gamepad, mouse and touch mapped to a few menu actions.
local KEY_ACTIONS: { [Enum.KeyCode]: Action } = {
	[Enum.KeyCode.Left] = "left",
	[Enum.KeyCode.A] = "left",
	[Enum.KeyCode.DPadLeft] = "left",
	[Enum.KeyCode.Right] = "right",
	[Enum.KeyCode.D] = "right",
	[Enum.KeyCode.DPadRight] = "right",
	[Enum.KeyCode.Up] = "up",
	[Enum.KeyCode.W] = "up",
	[Enum.KeyCode.DPadUp] = "up",
	[Enum.KeyCode.Down] = "down",
	[Enum.KeyCode.S] = "down",
	[Enum.KeyCode.DPadDown] = "down",
	[Enum.KeyCode.Return] = "confirm",
	[Enum.KeyCode.KeypadEnter] = "confirm",
	[Enum.KeyCode.Space] = "confirm",
	[Enum.KeyCode.ButtonA] = "confirm",
	[Enum.KeyCode.Backspace] = "back",
	[Enum.KeyCode.ButtonB] = "back",
	[Enum.KeyCode.Tab] = "skip",
	[Enum.KeyCode.ButtonY] = "skip",
}

function Stage.toAction(input: InputObject): Action?
	local mapped = KEY_ACTIONS[input.KeyCode]
	if mapped then
		return mapped
	end
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		return "any"
	end
	return nil
end

function Stage:onAction(handler: ((Action) -> ())?)
	self.actionHandler = handler
end

function Stage:alive(inst: Instance): boolean
	return inst:IsDescendantOf(self.gui)
end

function Stage:setCinematic(on: boolean)
	for _, bar in self.letterbox do
		bar.Visible = on
	end
end

function Stage:playSound(id: string, volume: number?, looped: boolean?): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.Looped = looped or false
	sound.Parent = SoundService
	sound:Play()
	if sound.Looped then
		table.insert(self.loops, sound)
	else
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
	return sound
end

function Stage:stopLoops(fadeTime: number)
	for _, sound in self.loops do
		Pixel.tween(sound, fadeTime, { Volume = 0 })
		task.delay(fadeTime, function()
			sound:Destroy()
		end)
	end
	self.loops = {}
end

function Stage:newScene(color: Color3): Frame
	self.sceneLayer:ClearAllChildren()
	local scene = Instance.new("Frame")
	scene.Name = "Shot"
	scene.Size = UDim2.fromScale(1, 1)
	scene.BackgroundColor3 = color
	scene.BorderSizePixel = 0
	scene.Parent = self.sceneLayer
	return scene
end

function Stage.gradient(frame: GuiObject, top: Color3, bottom: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = frame
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	return g
end

function Stage.place(sprite: GuiObject, anchor: Vector2, pos: UDim2, size: UDim2, z: number?)
	sprite.AnchorPoint = anchor
	sprite.Position = pos
	sprite.Size = size
	Stage.setZ(sprite, z or 2)
end

function Stage.setZ(sprite: GuiObject, z: number)
	sprite.ZIndex = z
	for _, child in sprite:GetChildren() do
		if child:IsA("GuiObject") then
			child.ZIndex = z
		end
	end
end

function Stage:showCaption(text: string)
	local caption = self.caption
	caption.Text = text
	caption.MaxVisibleGraphemes = 0
	caption.TextTransparency = 0
	self.captionStroke.Transparency = 0
	task.spawn(function()
		for i = 1, #text do
			if caption.Text ~= text then
				return
			end
			caption.MaxVisibleGraphemes = i
			task.wait(0.03)
		end
	end)
end

function Stage:hideCaption()
	Pixel.tween(self.caption, 0.2, { TextTransparency = 1 })
	Pixel.tween(self.captionStroke, 0.2, { Transparency = 1 })
end

function Stage:flash(color: Color3, inTime: number, hold: number, outTime: number)
	local frame = self.flashFrame
	frame.BackgroundColor3 = color
	Pixel.tween(frame, inTime, { BackgroundTransparency = 0 })
	task.delay(inTime + hold, function()
		Pixel.tween(frame, outTime, { BackgroundTransparency = 1 })
	end)
end

function Stage:stopShake()
	if self.shakeConnection then
		self.shakeConnection:Disconnect()
		self.shakeConnection = nil
	end
	self.stage.Position = UDim2.new()
end

function Stage:shake(duration: number, intensity: number)
	self:stopShake()
	local started = os.clock()
	local rng = Random.new()
	self.shakeConnection = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t >= duration then
			self:stopShake()
			return
		end
		local power = intensity * (1 - t / duration)
		-- Snap to whole 4px steps so the shake feels chunky.
		self.stage.Position = UDim2.fromOffset(
			math.round(rng:NextNumber(-power, power) / 4) * 4,
			math.round(rng:NextNumber(-power, power) / 4) * 4
		)
	end)
end

-- Square spirit particles that drift upward and fade.
function Stage:particles(parent: GuiObject, duration: number, color: Color3, rate: number, z: number?, area: Rect?)
	task.spawn(function()
		local rng = Random.new()
		local stopAt = os.clock() + duration
		local minX = if area then area.Min.X else 0
		local maxX = if area then area.Max.X else 1
		local startY = if area then area.Max.Y else 1.02
		while os.clock() < stopAt and self:alive(parent) do
			local size = rng:NextInteger(1, 3) * 4
			local p = Instance.new("Frame")
			p.BorderSizePixel = 0
			p.BackgroundColor3 = color
			p.Size = UDim2.fromOffset(size, size)
			p.Position = UDim2.fromScale(rng:NextNumber(minX, maxX), startY)
			p.ZIndex = z or 3
			p.Parent = parent
			local life = rng:NextNumber(1.2, 2.4)
			Pixel.tween(p, life, {
				Position = UDim2.fromScale(p.Position.X.Scale + rng:NextNumber(-0.05, 0.05), startY - rng:NextNumber(0.3, 0.8)),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Linear)
			task.delay(life, function()
				p:Destroy()
			end)
			task.wait(1 / rate)
		end
	end)
end

-- A radial burst of square sparks from a point (scale coordinates).
function Stage:burst(parent: GuiObject, at: Vector2, color: Color3, count: number, z: number?)
	local rng = Random.new()
	for _ = 1, count do
		local size = rng:NextInteger(1, 2) * 4
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.BackgroundColor3 = color
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Size = UDim2.fromOffset(size, size)
		p.Position = UDim2.fromScale(at.X, at.Y)
		p.ZIndex = z or 8
		p.Parent = parent
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(0.05, 0.18)
		local life = rng:NextNumber(0.25, 0.5)
		Pixel.tween(p, life, {
			Position = UDim2.fromScale(at.X + math.cos(angle) * dist * 0.56, at.Y + math.sin(angle) * dist),
			BackgroundTransparency = 1,
		})
		task.delay(life, function()
			p:Destroy()
		end)
	end
end

-- An expanding one-pixel ring (shockwave). at/size in scale of the height.
function Stage:shockwave(parent: GuiObject, at: Vector2, color: Color3, fromSize: number, toSize: number, time: number, z: number?)
	local ring = Pixel.sprite(Pixel.ring(32, "W"), { W = color }, parent)
	Stage.place(ring, Vector2.new(0.5, 0.5), UDim2.fromScale(at.X, at.Y), UDim2.fromScale(fromSize, fromSize), z or 9)
	Pixel.tween(ring, time, { Size = UDim2.fromScale(toSize, toSize) }, Enum.EasingStyle.Quad)
	Pixel.fadeSprite(ring, time, 1)
	task.delay(time, function()
		ring:Destroy()
	end)
end

export type Rain = {
	stop: (Rain) -> (),
	freeze: (Rain, at: Vector2, radius: number, holeTime: number) -> (),
	clearAll: (Rain, holeTime: number) -> (),
	setRate: (Rain, rate: number) -> (),
}

-- Heavy diagonal rain. Returns a controller that can freeze drops near a
-- point and keep a hole open there (the flash-step effect).
function Stage:rain(parent: GuiObject, z: number?): Rain
	local cfg = Config.Rain
	local drops: { [Frame]: Tween } = {}
	local running = true
	local rate = cfg.Rate
	local hole: { at: Vector2, radius: number, untilTime: number }? = nil
	local slope = math.tan(math.rad(cfg.Angle))
	local rng = Random.new()

	local function inHole(x: number, y: number): boolean
		if hole == nil or os.clock() > hole.untilTime then
			return false
		end
		local aspect = parent.AbsoluteSize.Y / math.max(parent.AbsoluteSize.X, 1)
		local dx = (x - hole.at.X)
		local dy = (y - hole.at.Y) * aspect
		return dx * dx + dy * dy < hole.radius * hole.radius
	end

	task.spawn(function()
		while running and self:alive(parent) do
			local x = rng:NextNumber(-0.2, 1.05)
			local drop = Instance.new("Frame")
			drop.BorderSizePixel = 0
			drop.BackgroundColor3 = Config.Palette.Rain
			drop.BackgroundTransparency = rng:NextNumber(0.15, 0.55)
			drop.AnchorPoint = Vector2.new(0.5, 0.5)
			drop.Size = UDim2.fromOffset(2, rng:NextInteger(3, 6) * 4)
			drop.Rotation = -cfg.Angle
			drop.Position = UDim2.fromScale(x, -0.05)
			drop.ZIndex = z or 6
			drop.Parent = parent
			local fall = cfg.FallTime * rng:NextNumber(0.85, 1.2)
			local tween = Pixel.tween(drop, fall, { Position = UDim2.fromScale(x + slope * 0.6, 1.05) }, Enum.EasingStyle.Linear)
			drops[drop] = tween
			-- Hide drops while they pass through an open hole.
			task.spawn(function()
				while drops[drop] and drop.Parent do
					local pos = drop.Position
					drop.Visible = not inHole(pos.X.Scale, pos.Y.Scale)
					task.wait(0.03)
				end
			end)
			task.delay(fall, function()
				drops[drop] = nil
				drop:Destroy()
			end)
			task.wait(1 / rate)
		end
	end)

	local controller = {}

	function controller.stop(_self: Rain)
		running = false
	end

	function controller.setRate(_self: Rain, newRate: number)
		rate = math.max(newRate, 1)
	end

	-- Drops inside the radius stop dead, flash pale, then blink out; the
	-- hole stays empty for holeTime, as if the space there was cut away.
	function controller.freeze(_self: Rain, at: Vector2, radius: number, holeTime: number)
		local aspect = parent.AbsoluteSize.Y / math.max(parent.AbsoluteSize.X, 1)
		for drop, tween in drops do
			local pos = drop.Position
			local dx = pos.X.Scale - at.X
			local dy = (pos.Y.Scale - at.Y) * aspect
			if dx * dx + dy * dy < radius * radius then
				tween:Cancel()
				drops[drop] = nil
				drop.Visible = true
				drop.BackgroundColor3 = Config.Palette.White
				drop.BackgroundTransparency = 0
				task.delay(0.12, function()
					Pixel.tween(drop, 0.12, { Size = UDim2.fromOffset(2, 0), BackgroundTransparency = 1 })
					task.delay(0.12, function()
						drop:Destroy()
					end)
				end)
			end
		end
		hole = { at = at, radius = radius, untilTime = os.clock() + holeTime }
	end

	function controller.clearAll(self2: Rain, holeTime: number)
		self2:freeze(Vector2.new(0.5, 0.5), 2, holeTime)
	end

	return (controller :: any) :: Rain
end

function Stage.label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3?, z: number?): TextLabel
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

function Stage.panel(parent: Instance, pos: UDim2, size: UDim2, z: number?): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = P.Black
	f.BackgroundTransparency = 0.1
	f.BorderSizePixel = 0
	f.Position = pos
	f.Size = size
	f.ZIndex = z or 3
	f.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = P.White
	stroke.Thickness = 2
	stroke.Parent = f
	return f, stroke
end

function Stage.button(parent: Instance, text: string, pos: UDim2, size: UDim2, z: number?): (TextButton, UIStroke)
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = P.Black
	b.BackgroundTransparency = 0.1
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.FontFace = Config.Font
	b.Text = text
	b.TextColor3 = P.White
	b.TextScaled = true
	b.Position = pos
	b.Size = size
	b.ZIndex = z or 5
	b.Parent = parent
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.25, 0)
	pad.PaddingBottom = UDim.new(0.25, 0)
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = P.White
	stroke.Thickness = 2
	stroke.Parent = b
	return b, stroke
end

---------------------------------------------------------------------------
-- Characters: illustrated image when Config.Images has one, else the
-- pixel-block sprite. Both keep their aspect and are sized by height.
---------------------------------------------------------------------------

local function imageFor(name: string): (string?, string)
	local id = Config.Images[name]
	if id and id ~= "" then
		return id, name
	end
	local alias = Config.ImageAliases[name]
	if alias then
		local aliasId = Config.Images[alias]
		if aliasId and aliasId ~= "" then
			return aliasId, alias
		end
	end
	return nil, name
end

function Stage.hasImage(name: string): boolean
	return (imageFor(name)) ~= nil
end

-- name: key in Config.Sprites / Config.Images. face: "right" or "left".
-- tint: for images, ImageColor3 (silhouettes); for sprites, every key
-- painted that colour. colors: palette overrides (sprites only).
function Stage.character(name: string, opts: { colors: { [string]: Color3 }?, face: string?, tint: Color3? }?): GuiObject
	local o = opts or {}
	local id, imageName = imageFor(name)
	if id then
		local img = Instance.new("ImageLabel")
		img.Name = "Character"
		img.BackgroundTransparency = 1
		img.Image = id
		img.ScaleType = Enum.ScaleType.Fit
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		if o.tint then
			img.ImageColor3 = o.tint
		end
		local native = Config.ImageFacing[imageName] or "right"
		if o.face and o.face ~= native then
			-- Negative rect size mirrors the image horizontally.
			img.ImageRectOffset = Vector2.new(1024, 0)
			img.ImageRectSize = Vector2.new(-1024, 1024)
		end
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = img
		return img
	end
	local rows = Config.Sprites[name]
	if o.face == "left" then
		local mirrored = {}
		for i, row in rows do
			mirrored[i] = string.reverse(row)
		end
		rows = mirrored
	end
	local colors = if o.tint then Pixel.silhouetteColors(rows, o.tint) else Pixel.colorsWith(Config.SpriteColors, o.colors)
	return Pixel.sprite(rows, colors)
end

-- Places a character by height (share of the parent's height).
function Stage.placeCharacter(obj: GuiObject, parent: Instance, anchor: Vector2, pos: UDim2, height: number, z: number?)
	obj.Parent = parent
	-- Images include some empty margin around the figure, so draw them taller.
	local h = if obj:IsA("ImageLabel") then height * 1.25 else height
	Stage.place(obj, anchor, pos, UDim2.fromScale(1, h), z)
end

function Stage.setTransparency(obj: GuiObject, t: number)
	if obj:IsA("ImageLabel") then
		obj.ImageTransparency = t
	else
		Pixel.setSpriteTransparency(obj, t)
	end
end

function Stage.fade(obj: GuiObject, time: number, t: number)
	if obj:IsA("ImageLabel") then
		Pixel.tween(obj, time, { ImageTransparency = t })
	else
		Pixel.fadeSprite(obj, time, t)
	end
end

---------------------------------------------------------------------------
-- Attack effects: illustrated images from Config.Images (Fx*), animated
-- with tweens. Each falls back to a pixel-block effect when no image is set.
---------------------------------------------------------------------------

local function fxImage(name: string, parent: Instance, at: Vector2, height: number, z: number, flip: boolean?): ImageLabel?
	local id = Config.Images[name]
	if not id or id == "" then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = id
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(at.X, at.Y)
	img.Size = UDim2.fromScale(1, height)
	img.ZIndex = z
	local size = Config.ImageSizes[name] or Vector2.new(1024, 1024)
	if flip then
		img.ImageRectOffset = Vector2.new(size.X, 0)
		img.ImageRectSize = Vector2.new(-size.X, size.Y)
	end
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = size.X / size.Y
	aspect.Parent = img
	img.Parent = parent
	return img
end

-- A melee effect that snaps in, sweeps a little and fades at a point.
function Stage:slashFx(parent: GuiObject, name: string, at: Vector2, height: number, color: Color3, flip: boolean?)
	local img = fxImage(name, parent, at, height * 0.6, 9, flip)
	if img then
		img.Rotation = if flip then 25 else -25
		Pixel.tween(img, 0.16, { Size = UDim2.fromScale(1, height), Rotation = 0 }, Enum.EasingStyle.Quad)
		task.delay(0.16, function()
			Pixel.tween(img, 0.22, { ImageTransparency = 1, Size = UDim2.fromScale(1, height * 1.1) })
			task.delay(0.22, function()
				img:Destroy()
			end)
		end)
	else
		self:burst(parent, at, color, 14)
	end
end

-- A projectile that flies from one point to another, then bursts.
function Stage:projectileFx(parent: GuiObject, name: string, from: Vector2, to: Vector2, height: number, time: number, color: Color3, flip: boolean?)
	local img = fxImage(name, parent, from, height, 9, flip)
	if img then
		Pixel.tween(img, time, { Position = UDim2.fromScale(to.X, to.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(time, function()
			Pixel.tween(img, 0.15, { ImageTransparency = 1, Size = UDim2.fromScale(1, height * 1.4) })
			task.delay(0.15, function()
				img:Destroy()
			end)
		end)
	else
		local wave = Pixel.sprite(Pixel.crescent(24, "k", "C"), Pixel.colorsWith(Config.SpriteColors, { k = color, C = Config.Palette.White }), parent)
		if flip then
			wave.Rotation = 180
		end
		Stage.place(wave, Vector2.new(0.5, 0.5), UDim2.fromScale(from.X, from.Y), UDim2.fromScale(height, height), 9)
		Pixel.tween(wave, time, { Position = UDim2.fromScale(to.X, to.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(time, function()
			wave:Destroy()
		end)
	end
	task.delay(time, function()
		self:impactFx(parent, to, height * 0.8, color)
	end)
end

-- A hit burst.
function Stage:impactFx(parent: GuiObject, at: Vector2, height: number, color: Color3)
	local img = fxImage("FxImpact", parent, at, height * 0.5, 10)
	if img then
		Pixel.tween(img, 0.12, { Size = UDim2.fromScale(1, height) }, Enum.EasingStyle.Back)
		task.delay(0.12, function()
			Pixel.tween(img, 0.25, { ImageTransparency = 1 })
			task.delay(0.25, function()
				img:Destroy()
			end)
		end)
	end
	self:burst(parent, at, color, 12)
end

-- Waits up to `seconds`, returning early if `isDone()` becomes true.
function Stage.waitUntil(seconds: number, isDone: () -> boolean)
	local stopAt = os.clock() + seconds
	while os.clock() < stopAt and not isDone() do
		task.wait()
	end
end

function Stage:destroy()
	self:stopShake()
	self:stopLoops(0.3)
	if self.inputConnection then
		self.inputConnection:Disconnect()
	end
	self.gui:Destroy()
end

return Stage
