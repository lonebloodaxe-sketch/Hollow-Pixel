-- Hollow Pixel: race selection (Shinigami, Hollow, Quincy).
-- No characters or portraits: each race is an original illustrated emblem
-- with its own light, fog, particles and environment. The whole screen
-- takes on the focused race's environment and colour.
--
-- Two steps so the choice is never accidental:
--   1. Focus a card (hover, arrows / A D / D-pad) and SELECT it (click,
--      tap, Enter / Space / gamepad A). The card is marked SELECTED.
--   2. CONFIRM (button, Enter / A, or click the selected card again), or
--      BACK (button, Backspace / gamepad B) to undo the selection.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))

local P = Config.Palette
local C = Config.SpriteColors
local T = Config.Timing

local RaceSelect = {}

-- Small illustrated scene for a race (cards and the customization preview).
function RaceSelect.backdrop(parent: GuiObject, kind: string, z: number): Frame
	local bg = Instance.new("Frame")
	bg.Name = "Backdrop"
	bg.Size = UDim2.fromScale(1, 1)
	bg.BorderSizePixel = 0
	bg.ZIndex = z
	bg.ClipsDescendants = true
	bg.Parent = parent

	if kind == "City" then
		Stage.gradient(bg, P.Night, P.SpiritDeep)
		local moon = Pixel.sprite(Pixel.circle(16, "W", "b"), C, bg)
		moon.Name = "Moon"
		Stage.place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.88, 0.12), UDim2.fromScale(0.4, 0.16), z)
		local ruins = Pixel.sprite(Pixel.ruins(40, 14, 3), Pixel.colorsWith(C, {
			G = Color3.fromRGB(120, 124, 140),
			x = Color3.fromRGB(80, 84, 100),
		}), bg)
		Stage.place(ruins, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.fromScale(1.05, 0.5), z)
	elseif kind == "Desert" then
		Stage.gradient(bg, Color3.fromRGB(6, 4, 10), Color3.fromRGB(50, 10, 30))
		local moon = Pixel.sprite(Pixel.crescent(16, "W", "b"), C, bg)
		moon.Name = "Moon"
		Stage.place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.1, 0.12), UDim2.fromScale(0.35, 0.15), z)
		local dunes = Pixel.sprite(Pixel.dunes(40, 14, 5), C, bg)
		Stage.place(dunes, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.fromScale(1.05, 0.5), z)
	elseif kind == "Spire" then
		Stage.gradient(bg, Color3.fromRGB(6, 10, 28), Color3.fromRGB(30, 50, 100))
		local rng = Random.new(9)
		for _ = 1, 18 do
			local star = Instance.new("Frame")
			star.BorderSizePixel = 0
			star.BackgroundColor3 = P.White
			star.Size = UDim2.fromOffset(4, 4)
			star.Position = UDim2.fromScale(rng:NextNumber(0, 1), rng:NextNumber(0, 0.5))
			star.ZIndex = z
			star.Parent = bg
		end
		for i = 0, 2 do
			local column = Instance.new("Frame")
			column.BorderSizePixel = 0
			column.AnchorPoint = Vector2.new(0.5, 1)
			column.Position = UDim2.fromScale(0.2 + i * 0.3, 1)
			column.Size = UDim2.fromScale(0.08, 0.9)
			column.ZIndex = z
			column.Parent = bg
			local g = Stage.gradient(column, Color3.fromRGB(170, 230, 255), Color3.fromRGB(60, 120, 230))
			g.Transparency = NumberSequence.new(1, 0.2)
		end
		local spireColors = Pixel.colorsWith(C, { G = Color3.fromRGB(200, 210, 230), x = Color3.fromRGB(130, 140, 170) })
		local city = Pixel.sprite(Pixel.ruins(40, 12, 17), spireColors, bg)
		Stage.place(city, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.fromScale(1.05, 0.4), z)
	else -- "Palace"
		Stage.gradient(bg, Color3.fromRGB(20, 20, 30), Color3.fromRGB(80, 78, 74))
		local dome = Pixel.sprite(Pixel.circle(20, "V", "v"), C, bg)
		Stage.place(dome, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.92), UDim2.fromScale(0.9, 0.3), z)
		for i = 0, 4 do
			local pillar = Instance.new("Frame")
			pillar.BorderSizePixel = 0
			pillar.BackgroundColor3 = if i % 2 == 0 then P.Ivory else P.IvoryShade
			pillar.AnchorPoint = Vector2.new(0.5, 1)
			pillar.Position = UDim2.fromScale(0.1 + i * 0.2, 1)
			pillar.Size = UDim2.fromScale(0.07, 0.45)
			pillar.ZIndex = z
			pillar.Parent = bg
		end
		local floor = Instance.new("Frame")
		floor.BorderSizePixel = 0
		floor.BackgroundColor3 = P.IvoryShade
		floor.AnchorPoint = Vector2.new(0, 1)
		floor.Position = UDim2.fromScale(0, 1)
		floor.Size = UDim2.fromScale(1, 0.08)
		floor.ZIndex = z
		floor.Parent = bg
	end
	return bg
end

local GREY = Color3.fromRGB(120, 120, 132)

-- Concentric soft discs: a pixel-friendly radial glow.
local function radialGlow(parent: Instance, color: Color3, pos: UDim2, size: number, z: number): { Frame }
	local discs = {}
	for i, t in { 0.82, 0.7, 0.55 } do
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = pos
		local s = size * (1 - (i - 1) * 0.25)
		d.Size = UDim2.fromScale(s, s)
		d.BackgroundColor3 = color
		d.BackgroundTransparency = t
		d.BorderSizePixel = 0
		d.ZIndex = z
		d.Parent = parent
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = d
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = d
		discs[i] = d
	end
	return discs
end

-- A race emblem image (or a plain disc when no image is set).
function RaceSelect.emblem(race: any, parent: Instance, pos: UDim2, height: number, z: number): GuiObject
	local id = Config.Images[race.Emblem]
	local e: GuiObject
	if id and id ~= "" then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = id
		img.ScaleType = Enum.ScaleType.Fit
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		e = img
	else
		local f = Instance.new("Frame")
		f.BackgroundColor3 = race.Accent
		f.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		e = f
	end
	e.Name = "Emblem"
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.Position = pos
	e.Size = UDim2.fromScale(1, height)
	e.ZIndex = z
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1
	aspect.Parent = e
	e.Parent = parent
	return e
end

local function tintEmblem(e: GuiObject, color: Color3, transparency: number)
	if e:IsA("ImageLabel") then
		Pixel.tween(e, T.MenuTween, { ImageColor3 = color, ImageTransparency = transparency })
	else
		Pixel.tween(e, T.MenuTween, { BackgroundTransparency = transparency })
	end
end

-- Drifting fog band.
local function fog(parent: Instance, y: number, z: number, speed: number)
	local band = Instance.new("Frame")
	band.AnchorPoint = Vector2.new(0, 0.5)
	band.Position = UDim2.fromScale(-0.5, y)
	band.Size = UDim2.fromScale(2, 0.22)
	band.BackgroundColor3 = Color3.fromRGB(200, 205, 220)
	band.BackgroundTransparency = 0.88
	band.BorderSizePixel = 0
	band.ZIndex = z
	band.Parent = parent
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = band
	Pixel.tween(band, speed, { Position = UDim2.fromScale(0, y) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	return band
end

-- Shows the race cards and yields until the player confirms one.
-- Returns the index into Config.Races.
function RaceSelect.run(stage: any, startIndex: number?): number
	stage:setCinematic(false)
	local scene = stage:newScene(P.Black)
	local races = Config.Races
	local count = #races

	-- Each race's environment fills the screen; the focused one shows.
	local worlds: { CanvasGroup } = {}
	for i, race in races do
		local world = Instance.new("CanvasGroup")
		world.Size = UDim2.fromScale(1, 1)
		world.BackgroundTransparency = 1
		world.GroupTransparency = 1
		world.ZIndex = 1
		world.Parent = scene
		RaceSelect.backdrop(world, race.Backdrop, 1)
		worlds[i] = world
	end
	local veil = Instance.new("Frame")
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0.45
	veil.BorderSizePixel = 0
	veil.ZIndex = 2
	veil.Parent = scene
	local veilGradient = Instance.new("UIGradient")
	veilGradient.Rotation = 90
	veilGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	veilGradient.Parent = veil
	fog(scene, 0.72, 2, 14)
	fog(scene, 0.86, 2, 10)

	-- Light from below in the focused race's colour.
	local underlight = Instance.new("Frame")
	underlight.Size = UDim2.fromScale(1, 1)
	underlight.BackgroundColor3 = races[1].Accent
	underlight.BackgroundTransparency = 0.7
	underlight.BorderSizePixel = 0
	underlight.ZIndex = 2
	underlight.Parent = scene
	local underGradient = Instance.new("UIGradient")
	underGradient.Rotation = 90
	underGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	underGradient.Parent = underlight

	-- Heading with hairlines.
	local heading = Stage.label(scene, "CHOOSE YOUR RACE", UDim2.fromScale(0.5, 0.075), UDim2.fromScale(0.42, 0.04), P.White, 10)
	heading.AnchorPoint = Vector2.new(0.5, 0.5)
	heading.TextXAlignment = Enum.TextXAlignment.Center
	local headingStroke = Instance.new("UIStroke")
	headingStroke.Thickness = 2
	headingStroke.Parent = heading
	local sub = Stage.label(scene, "YOUR AVATAR STAYS THE SAME. YOUR RACE SHAPES YOUR POWER.", UDim2.fromScale(0.5, 0.125), UDim2.fromScale(0.6, 0.018), P.Bone, 10)
	sub.AnchorPoint = Vector2.new(0.5, 0.5)
	sub.TextXAlignment = Enum.TextXAlignment.Center
	for _, side in { -1, 1 } do
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
		line.Position = UDim2.fromScale(0.5 + side * 0.23, 0.075)
		line.Size = UDim2.new(0.16, 0, 0, 2)
		line.BackgroundColor3 = P.Bone
		line.BackgroundTransparency = 0.4
		line.BorderSizePixel = 0
		line.ZIndex = 10
		line.Parent = scene
	end

	local hint = Stage.label(scene, Config.Hints.Race, UDim2.fromScale(0.5, 0.955), UDim2.fromScale(0.6, 0.02), P.Bone, 10)
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	type Card = {
		root: Frame,
		stroke: UIStroke,
		dim: Frame,
		emblem: GuiObject,
		discs: { Frame },
		tag: TextLabel,
		brackets: { Frame },
		basePos: UDim2,
	}
	local cards: { Card } = {}
	local width = 0.25
	local gap = (1 - width * count) / (count + 1)

	for i, race in races do
		local x = gap + (i - 1) * (width + gap)
		local basePos = UDim2.fromScale(x, 0.2)
		local root, stroke = Stage.panel(scene, basePos, UDim2.fromScale(width, 0.62), 4)
		root.BackgroundTransparency = 0.12 -- solid enough that the environment never shows through
		root.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
		root.ClipsDescendants = true
		stroke.Color = Color3.fromRGB(80, 80, 92)

		local discs = radialGlow(root, race.Accent, UDim2.fromScale(0.5, 0.36), 0.78, 5)
		for _, d in discs do
			d.Visible = false
		end
		local emblem = RaceSelect.emblem(race, root, UDim2.fromScale(0.5, 0.36), 0.5, 6)

		local name = Stage.label(root, race.Name, UDim2.fromScale(0.08, 0.66), UDim2.fromScale(0.84, 0.065), race.Accent, 7)
		name.TextXAlignment = Enum.TextXAlignment.Center
		local nameStroke = Instance.new("UIStroke")
		nameStroke.Thickness = 2
		nameStroke.Parent = name
		local tagline = Stage.label(root, race.Tagline, UDim2.fromScale(0.08, 0.755), UDim2.fromScale(0.84, 0.03), P.Bone, 7)
		tagline.TextXAlignment = Enum.TextXAlignment.Center
		for l, lineText in race.Lines or {} do
			local line = Stage.label(root, "- " .. lineText .. " -", UDim2.fromScale(0.1, 0.81 + l * 0.045), UDim2.fromScale(0.8, 0.024), Color3.fromRGB(170, 170, 182), 7)
			line.TextXAlignment = Enum.TextXAlignment.Center
		end

		-- SELECTED tag and corner brackets (shown once selected).
		local tag = Stage.label(scene, "SELECTED", UDim2.fromScale(x + width / 2, 0.172), UDim2.fromScale(width * 0.5, 0.028), P.Black, 9)
		tag.AnchorPoint = Vector2.new(0.5, 1)
		tag.TextXAlignment = Enum.TextXAlignment.Center
		tag.BackgroundColor3 = race.Accent
		tag.BackgroundTransparency = 0
		tag.Visible = false
		local tagPad = Instance.new("UIPadding")
		tagPad.PaddingTop = UDim.new(0.2, 0)
		tagPad.PaddingBottom = UDim.new(0.2, 0)
		tagPad.Parent = tag

		local brackets = {}
		for _, corner in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
			local b = Instance.new("Frame")
			b.BackgroundTransparency = 1
			b.AnchorPoint = corner
			b.Position = UDim2.new(x + corner.X * width, (corner.X * 2 - 1) * 8, 0.18 + corner.Y * 0.62, (corner.Y * 2 - 1) * 8) -- around the lifted card
			b.Size = UDim2.fromOffset(18, 18)
			b.ZIndex = 9
			b.Visible = false
			b.Parent = scene
			for _, size in { UDim2.new(1, 0, 0, 3), UDim2.new(0, 3, 1, 0) } do
				local arm = Instance.new("Frame")
				arm.BorderSizePixel = 0
				arm.BackgroundColor3 = race.Accent
				arm.AnchorPoint = corner
				arm.Position = UDim2.fromScale(corner.X, corner.Y)
				arm.Size = size
				arm.ZIndex = 9
				arm.Parent = b
			end
			table.insert(brackets, b)
		end

		local dim = Instance.new("Frame")
		dim.Size = UDim2.fromScale(1, 1)
		dim.BackgroundColor3 = Color3.new(0, 0, 0)
		dim.BackgroundTransparency = 0.45
		dim.BorderSizePixel = 0
		dim.ZIndex = 8
		dim.Parent = root

		cards[i] = {
			root = root,
			stroke = stroke,
			dim = dim,
			emblem = emblem,
			discs = discs,
			tag = tag,
			brackets = brackets,
			basePos = basePos,
		}
	end

	-- Confirm bar (shown once a card is selected).
	local barFrame = Instance.new("Frame")
	barFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	barFrame.Position = UDim2.fromScale(0.5, 0.88)
	barFrame.Size = UDim2.fromScale(0.5, 0.07)
	barFrame.BackgroundTransparency = 1
	barFrame.ZIndex = 10
	barFrame.Visible = false
	barFrame.Parent = scene
	local backButton, backStroke = Stage.button(barFrame, "< BACK", UDim2.fromScale(0, 0), UDim2.fromScale(0.3, 1), 11)
	backButton.TextColor3 = P.Bone
	backStroke.Color = Color3.fromRGB(110, 110, 120)
	local confirmButton, confirmStroke = Stage.button(barFrame, "CONFIRM", UDim2.fromScale(0.34, 0), UDim2.fromScale(0.66, 1), 11)
	confirmStroke.Thickness = 3

	local focused = 0
	local selected: number? = nil
	local chosen: number? = nil
	local floatToken = 0

	local function refresh()
		for i, card in cards do
			local race = races[i]
			local isFocus = i == focused
			local isSelected = i == selected
			local lit = isFocus or isSelected
			Pixel.tween(card.dim, T.MenuTween, { BackgroundTransparency = if lit then 1 elseif selected then 0.3 else 0.45 })
			Pixel.tween(card.root, T.MenuTween, { Position = card.basePos + UDim2.fromScale(0, if lit then -0.02 else 0) })
			card.stroke.Color = if lit then race.Accent else Color3.fromRGB(80, 80, 92)
			card.stroke.Thickness = if isSelected then 4 elseif isFocus then 3 else 2
			tintEmblem(card.emblem, if lit then Color3.new(1, 1, 1) else GREY, if lit then 0 else 0.35)
			for _, d in card.discs do
				d.Visible = lit
			end
			card.tag.Visible = isSelected
			for _, b in card.brackets do
				b.Visible = isSelected
			end
		end
		local accent = races[if selected then selected else focused].Accent
		heading.TextColor3 = accent
		Pixel.tween(underlight, T.MenuTween * 2, { BackgroundColor3 = accent })
		for i, world in worlds do
			Pixel.tween(world, T.ScreenFade, { GroupTransparency = if i == focused then 0 else 1 })
		end
		barFrame.Visible = selected ~= nil
		if selected then
			confirmButton.Text = "CONFIRM " .. races[selected].Name .. " >"
			confirmButton.TextColor3 = races[selected].Accent
			confirmStroke.Color = races[selected].Accent
			hint.Text = Config.Hints.RaceSelected
		else
			hint.Text = Config.Hints.Race
		end
	end

	-- The lit emblem floats gently.
	local function float(index: number)
		floatToken += 1
		local token = floatToken
		task.spawn(function()
			local up = false
			local card = cards[index]
			while token == floatToken and stage:alive(card.emblem) do
				up = not up
				Pixel.tween(card.emblem, 1.1, { Position = UDim2.fromScale(0.5, if up then 0.34 else 0.37) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(1.1)
			end
		end)
	end

	local function focus(index: number)
		if chosen or index == focused then
			return
		end
		if selected and selected ~= index then
			selected = nil
		end
		focused = index
		stage:playSound(Config.Sounds.UiMove, 0.4)
		refresh()
		float(index)
	end

	local function select(index: number)
		if chosen then
			return
		end
		if selected == index then
			return
		end
		focused = 0
		focus(index)
		selected = index
		stage:playSound(Config.Sounds.UiSelect, 0.5)
		local card = cards[index]
		stage:shockwave(scene, Vector2.new(card.basePos.X.Scale + width / 2, 0.4), races[index].Accent, 0.05, 0.45, 0.35, 9)
		refresh()
	end

	local function back()
		if chosen or not selected then
			return
		end
		selected = nil
		stage:playSound(Config.Sounds.UiMove, 0.4)
		refresh()
	end

	local function confirm()
		if chosen or not selected then
			return
		end
		local index = selected :: number
		chosen = index
		stage:playSound(Config.Sounds.UiSelect, 0.8)
		local card = cards[index]
		stage:flash(races[index].Accent, 0.05, 0.05, 0.35)
		Pixel.tween(card.emblem, 0.4, { Size = UDim2.fromScale(1, 0.62) }, Enum.EasingStyle.Back)
		stage:particles(scene, 1, races[index].Accent, 40, 9, Rect.new(card.basePos.X.Scale, 0.2, card.basePos.X.Scale + width, 0.8))
		barFrame.Visible = false
	end

	for i, card in cards do
		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 12
		hit.Parent = card.root
		hit.MouseEnter:Connect(function()
			if not selected then
				focus(i)
			end
		end)
		hit.Activated:Connect(function(input)
			-- Touch: the first tap only focuses.
			if input.UserInputType == Enum.UserInputType.Touch and focused ~= i then
				focus(i)
			elseif selected == i then
				confirm()
			else
				select(i)
			end
		end)
	end
	backButton.Activated:Connect(back)
	confirmButton.Activated:Connect(confirm)

	stage:onAction(function(action)
		if action == "left" then
			focus(if focused <= 1 then count else focused - 1)
		elseif action == "right" then
			focus(if focused >= count then 1 else focused + 1)
		elseif action == "confirm" then
			if selected then
				confirm()
			else
				select(focused)
			end
		elseif action == "back" then
			back()
		end
	end)

	focus(math.clamp(startIndex or 1, 1, count))
	while chosen == nil do
		task.wait()
	end
	stage:onAction(nil)
	floatToken += 1
	task.wait(0.7)
	return chosen :: number
end

return RaceSelect
