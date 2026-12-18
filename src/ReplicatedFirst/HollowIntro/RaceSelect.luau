-- Hollow Pixel: race selection (Shinigami, Hollow, Quincy).
-- Three illustrated cards. The focused card's background lights up in the
-- race's accent colour; selecting it flashes and hands the race back.
-- Controls: mouse hover/click, tap (tap again to choose), arrow keys / A D /
-- D-pad to move, Enter / Space / gamepad A to choose.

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
		Stage.place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.72, 0.22), UDim2.fromScale(0.4, 0.22), z)
		local ruins = Pixel.sprite(Pixel.ruins(40, 14, 3), Pixel.colorsWith(C, {
			G = Color3.fromRGB(120, 124, 140),
			x = Color3.fromRGB(80, 84, 100),
		}), bg)
		Stage.place(ruins, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), UDim2.fromScale(1.05, 0.5), z)
	elseif kind == "Desert" then
		Stage.gradient(bg, Color3.fromRGB(6, 4, 10), Color3.fromRGB(50, 10, 30))
		local moon = Pixel.sprite(Pixel.crescent(16, "W", "b"), C, bg)
		Stage.place(moon, Vector2.new(0.5, 0.5), UDim2.fromScale(0.3, 0.2), UDim2.fromScale(0.35, 0.2), z)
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
		Stage.place(dome, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.55), UDim2.fromScale(0.9, 0.4), z)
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

-- The race's character sprite with its colours applied.
function RaceSelect.characterSprite(race: any, overrides: { [string]: Color3 }?): GuiObject
	local colors = Pixel.colorsWith(race.Colors, overrides)
	return Stage.character(race.Sprite, { colors = colors, face = "right" })
end

-- Shows the race cards and yields until the player picks one.
-- Returns the index into Config.Races.
function RaceSelect.run(stage: any, startIndex: number?): number
	stage:setCinematic(false)
	local scene = stage:newScene(P.Black)
	local races = Config.Races

	-- Whole-screen tint that follows the focused race.
	local tint = Instance.new("Frame")
	tint.Size = UDim2.fromScale(1, 1)
	tint.BorderSizePixel = 0
	tint.BackgroundTransparency = 0.85
	tint.ZIndex = 1
	tint.Parent = scene
	local tintGradient = Stage.gradient(tint, P.Black, P.Black)
	tintGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0),
	})

	local heading = Stage.label(scene, "CHOOSE YOUR RACE", UDim2.fromScale(0.5, 0.08), UDim2.fromScale(0.6, 0.05), P.White, 10)
	heading.AnchorPoint = Vector2.new(0.5, 0)
	heading.TextXAlignment = Enum.TextXAlignment.Center

	local hint = Stage.label(scene, Config.Hints.Race, UDim2.fromScale(0.5, 0.92), UDim2.fromScale(0.7, 0.025), P.Bone, 10)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	type Card = {
		root: Frame,
		glow: Frame,
		dim: Frame,
		stroke: UIStroke,
		sprite: GuiObject,
		button: TextButton,
		basePos: UDim2,
	}
	local cards: { Card } = {}
	local count = #races
	local width = 0.26
	local gap = (1 - width * count) / (count + 1)

	for i, race in races do
		local x = gap + (i - 1) * (width + gap)
		local basePos = UDim2.fromScale(x, 0.18)

		-- Light that blooms behind the card when it is focused.
		local glow = Instance.new("Frame")
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(x + width / 2, 0.5)
		glow.Size = UDim2.fromScale(width + 0.08, 0.78)
		glow.BackgroundColor3 = race.Accent
		glow.BackgroundTransparency = 1
		glow.BorderSizePixel = 0
		glow.ZIndex = 2
		glow.Parent = scene
		local glowShape = Instance.new("UIGradient")
		glowShape.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		glowShape.Parent = glow

		local root, stroke = Stage.panel(scene, basePos, UDim2.fromScale(width, 0.68), 3)
		root.ClipsDescendants = true
		stroke.Color = Color3.fromRGB(110, 110, 120)
		RaceSelect.backdrop(root, race.Backdrop, 3)

		local sprite = RaceSelect.characterSprite(race)
		sprite.Parent = root
		Stage.place(sprite, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.78), UDim2.fromScale(if sprite:IsA("ImageLabel") then 1 else 0.7, if sprite:IsA("ImageLabel") then 0.66 else 0.5), 4)

		local band = Instance.new("Frame")
		band.BackgroundColor3 = P.Black
		band.BackgroundTransparency = 0.15
		band.BorderSizePixel = 0
		band.Position = UDim2.fromScale(0, 0.76)
		band.Size = UDim2.fromScale(1, 0.24)
		band.ZIndex = 5
		band.Parent = root
		local name = Stage.label(band, race.Name, UDim2.fromScale(0.06, 0.14), UDim2.fromScale(0.88, 0.3), race.Accent, 6)
		name.TextXAlignment = Enum.TextXAlignment.Center
		local tag = Stage.label(band, race.Tagline, UDim2.fromScale(0.06, 0.56), UDim2.fromScale(0.88, 0.2), P.Bone, 6)
		tag.TextXAlignment = Enum.TextXAlignment.Center

		-- Dims unfocused cards.
		local dim = Instance.new("Frame")
		dim.Size = UDim2.fromScale(1, 1)
		dim.BackgroundColor3 = Color3.new(0, 0, 0)
		dim.BackgroundTransparency = 0.5
		dim.BorderSizePixel = 0
		dim.ZIndex = 7
		dim.Parent = root

		local button = Instance.new("TextButton")
		button.Text = ""
		button.BackgroundTransparency = 1
		button.Size = UDim2.fromScale(1, 1)
		button.ZIndex = 8
		button.Parent = root

		cards[i] = { root = root, glow = glow, dim = dim, stroke = stroke, sprite = sprite, button = button, basePos = basePos }
	end

	local focused = 0
	local chosen: number? = nil

	local function focus(index: number)
		if chosen or index == focused then
			return
		end
		focused = index
		stage:playSound(Config.Sounds.UiMove, 0.4)
		for i, card in cards do
			local on = i == index
			local race = races[i]
			Pixel.tween(card.glow, T.MenuTween, { BackgroundTransparency = on and 0.25 or 1 })
			Pixel.tween(card.dim, T.MenuTween, { BackgroundTransparency = on and 1 or 0.5 })
			Pixel.tween(card.root, T.MenuTween, { Position = card.basePos + UDim2.fromScale(0, on and -0.02 or 0) })
			card.stroke.Color = on and race.Accent or Color3.fromRGB(110, 110, 120)
			card.stroke.Thickness = on and 4 or 2
		end
		local accent = races[index].Accent
		tintGradient.Color = ColorSequence.new(P.Black, accent)
		heading.TextColor3 = accent
	end

	local function choose(index: number)
		if chosen then
			return
		end
		focus(index)
		chosen = index
		stage:playSound(Config.Sounds.UiSelect, 0.7)
		local card = cards[index]
		stage:flash(races[index].Accent, 0.05, 0.05, 0.35)
		Pixel.tween(card.glow, 0.15, { BackgroundTransparency = 0 })
		stage:particles(scene, 1, races[index].Accent, 40, 9, Rect.new(card.basePos.X.Scale, 0.2, card.basePos.X.Scale + width, 0.86))
	end

	for i, card in cards do
		card.button.MouseEnter:Connect(function()
			focus(i)
		end)
		card.button.Activated:Connect(function(input)
			-- Touch: first tap focuses, second chooses. Mouse hover already focused.
			if focused == i or input.UserInputType ~= Enum.UserInputType.Touch then
				choose(i)
			else
				focus(i)
			end
		end)
	end

	stage:onAction(function(action)
		if action == "left" then
			focus(if focused <= 1 then count else focused - 1)
		elseif action == "right" then
			focus(if focused >= count then 1 else focused + 1)
		elseif action == "confirm" then
			choose(focused)
		end
	end)

	focus(math.clamp(startIndex or 1, 1, count))
	while chosen == nil do
		task.wait()
	end
	stage:onAction(nil)
	task.wait(0.7)
	return chosen :: number
end

return RaceSelect
