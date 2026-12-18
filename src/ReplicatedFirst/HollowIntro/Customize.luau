-- Hollow Pixel: avatar customization.
-- One universal avatar for every race (Avatar.luau). The race does not
-- change the body: it only themes this screen (environment, light, colour,
-- emblem and label). The avatar stays on screen the whole time, idling,
-- and slashes on its own every few seconds or when clicked.
-- Controls: Up/Down (W/S, D-pad) pick a row, Left/Right (A/D) change it,
-- Enter/Space/gamepad A confirm, Backspace/gamepad B change race; or click.
-- Nothing here is saved; see docs/intro.md.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local RaceSelect = require(script.Parent:WaitForChild("RaceSelect"))
local Avatar = require(script.Parent:WaitForChild("Avatar"))
local AvatarArt = require(script.Parent:WaitForChild("AvatarArt"))

local P = Config.Palette
local A = Config.Avatar

local Customize = {}

export type Result = {
	action: "confirm" | "back",
	race: string?,
	look: Avatar.Look?,
}

type Option = {
	name: string,
	field: string, -- key in Avatar.Look
	count: number,
	label: (number) -> string,
	swatch: ((number) -> Color3)?,
}

local OPTIONS: { Option } = {
	{
		name = "HAIR",
		field = "hair",
		count = #AvatarArt.Hair,
		label = function(i)
			return AvatarArt.Hair[i].Name
		end,
	},
	{
		name = "HAIR COLOR",
		field = "hairColor",
		count = #A.HairColors,
		label = function(i)
			return A.HairColors[i].Name
		end,
		swatch = function(i)
			return A.HairColors[i].Main
		end,
	},
	{
		name = "OUTFIT",
		field = "outfit",
		count = #A.Outfits,
		label = function(i)
			return A.Outfits[i].Name
		end,
	},
	{
		name = "CLOTH COLOR",
		field = "outfitColor",
		count = #A.OutfitColors,
		label = function(i)
			return A.OutfitColors[i].Name
		end,
		swatch = function(i)
			return A.OutfitColors[i].Main
		end,
	},
	{
		name = "ACCENT",
		field = "accent",
		count = #A.AccentColors,
		label = function(i)
			return A.AccentColors[i].Name
		end,
		swatch = function(i)
			return A.AccentColors[i].Main
		end,
	},
}

function Customize.run(stage: any, raceIndex: number, startLook: Avatar.Look?): Result
	stage:setCinematic(false)
	local race = Config.Races[raceIndex]
	local accent: Color3 = race.Accent
	local look: Avatar.Look = table.clone(startLook or Avatar.defaultLook())

	local scene = stage:newScene(P.Black)

	---------------------------------------------------------------- theme
	-- The race's environment behind everything, veiled, lit from below.
	RaceSelect.backdrop(scene, race.Backdrop, 1)
	local veil = Instance.new("Frame")
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0.4
	veil.BorderSizePixel = 0
	veil.ZIndex = 2
	veil.Parent = scene
	local under = Instance.new("Frame")
	under.Size = UDim2.fromScale(1, 1)
	under.BackgroundColor3 = accent
	under.BackgroundTransparency = 0.6
	under.BorderSizePixel = 0
	under.ZIndex = 2
	under.Parent = scene
	local underGradient = Instance.new("UIGradient")
	underGradient.Rotation = 90
	underGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.65, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	underGradient.Parent = under

	---------------------------------------------------------------- preview
	-- Right side: the avatar on a lit pedestal, with the race's emblem
	-- faint behind it (a theme mark, not a character).
	local stageCenter = 0.7
	local ghostEmblem = RaceSelect.emblem(race, scene, UDim2.fromScale(stageCenter, 0.42), 0.6, 3)
	if ghostEmblem:IsA("ImageLabel") then
		ghostEmblem.ImageTransparency = 0.86
	else
		ghostEmblem.BackgroundTransparency = 0.86
	end

	local pedestal = Instance.new("Frame")
	pedestal.AnchorPoint = Vector2.new(0.5, 0.5)
	pedestal.Position = UDim2.fromScale(stageCenter, 0.82)
	pedestal.Size = UDim2.fromScale(0.26, 0.06)
	pedestal.BackgroundColor3 = accent
	pedestal.BackgroundTransparency = 0.55
	pedestal.BorderSizePixel = 0
	pedestal.ZIndex = 4
	pedestal.Parent = scene
	local pedestalCorner = Instance.new("UICorner")
	pedestalCorner.CornerRadius = UDim.new(0.5, 0)
	pedestalCorner.Parent = pedestal
	local pedestalStroke = Instance.new("UIStroke")
	pedestalStroke.Color = accent
	pedestalStroke.Thickness = 2
	pedestalStroke.Parent = pedestal

	local raceLabel = Stage.label(scene, race.Name, UDim2.fromScale(stageCenter, 0.875), UDim2.fromScale(0.3, 0.03), accent, 6)
	raceLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	raceLabel.TextXAlignment = Enum.TextXAlignment.Center
	local raceStroke = Instance.new("UIStroke")
	raceStroke.Thickness = 2
	raceStroke.Parent = raceLabel
	local raceTag = Stage.label(scene, race.Tagline, UDim2.fromScale(stageCenter, 0.91), UDim2.fromScale(0.34, 0.016), P.Bone, 6)
	raceTag.AnchorPoint = Vector2.new(0.5, 0.5)
	raceTag.TextXAlignment = Enum.TextXAlignment.Center

	local avatar: Avatar.Controller? = nil
	local avatarHeight = 0.6
	local avatarPos = UDim2.fromScale(stageCenter, 0.83)
	local function rebuildAvatar()
		if avatar then
			avatar:destroy()
		end
		local a = Avatar.new(look)
		a.root.Parent = scene
		Stage.place(a.root, Vector2.new(0.5, 1), avatarPos, UDim2.fromScale(1, avatarHeight), 5)
		avatar = a
	end
	rebuildAvatar()

	local function slash()
		local a = avatar
		if not a then
			return
		end
		a:slash()
		task.delay(A.Slash[1].Time, function()
			if stage:alive(scene) then
				stage:playSound(Config.Sounds.Clang, 0.4)
				stage:slashFx(scene, "FxSlash", Vector2.new(stageCenter + 0.12, 0.5), 0.28, accent)
			end
		end)
	end

	-- Click / tap the avatar to see the slash.
	local avatarHit = Instance.new("TextButton")
	avatarHit.Text = ""
	avatarHit.BackgroundTransparency = 1
	avatarHit.AnchorPoint = Vector2.new(0.5, 1)
	avatarHit.Position = avatarPos
	avatarHit.Size = UDim2.fromScale(0.3, avatarHeight)
	avatarHit.ZIndex = 12
	avatarHit.Parent = scene
	avatarHit.Activated:Connect(slash)

	-- Aura motes in the race colour rising around the avatar.
	task.spawn(function()
		local rng = Random.new()
		while stage:alive(scene) do
			local size = rng:NextInteger(1, 2) * 4
			local p = Instance.new("Frame")
			p.BorderSizePixel = 0
			p.BackgroundColor3 = accent
			p.Size = UDim2.fromOffset(size, size)
			p.Position = UDim2.fromScale(stageCenter + rng:NextNumber(-0.13, 0.13), 0.84)
			p.ZIndex = 4
			p.Parent = scene
			local life = rng:NextNumber(1.2, 2.2)
			Pixel.tween(p, life, {
				Position = UDim2.fromScale(p.Position.X.Scale + rng:NextNumber(-0.03, 0.03), rng:NextNumber(0.25, 0.55)),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Linear)
			task.delay(life, function()
				p:Destroy()
			end)
			task.wait(0.08)
		end
	end)

	-- Slash on its own every so often so the animation is always visible.
	if A.PreviewSlashEvery > 0 then
		task.spawn(function()
			while stage:alive(scene) do
				task.wait(A.PreviewSlashEvery)
				if stage:alive(scene) then
					slash()
				end
			end
		end)
	end

	---------------------------------------------------------------- options
	local menu, menuStroke = Stage.panel(scene, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.4, 0.78), 6)
	menu.BackgroundTransparency = 0.2
	menuStroke.Color = Color3.fromRGB(90, 90, 102)
	local heading = Stage.label(menu, "YOUR AVATAR", UDim2.fromScale(0.06, 0.04), UDim2.fromScale(0.7, 0.05), P.White, 7)
	local headingStroke = Instance.new("UIStroke")
	headingStroke.Thickness = 2
	headingStroke.Parent = heading

	local badgeEmblem = RaceSelect.emblem(race, menu, UDim2.fromScale(0.1, 0.135), 0.065, 7)
	badgeEmblem.ZIndex = 7
	local badge = Stage.label(menu, "RACE: " .. race.Name, UDim2.fromScale(0.17, 0.12), UDim2.fromScale(0.75, 0.032), accent, 7)
	badge.TextXAlignment = Enum.TextXAlignment.Left

	local divider = Instance.new("Frame")
	divider.Position = UDim2.fromScale(0.06, 0.185)
	divider.Size = UDim2.new(0.88, 0, 0, 2)
	divider.BackgroundColor3 = accent
	divider.BackgroundTransparency = 0.4
	divider.BorderSizePixel = 0
	divider.ZIndex = 7
	divider.Parent = menu

	type Row = {
		frame: Frame,
		stroke: UIStroke,
		value: TextLabel?,
		swatch: Frame?,
		count: TextLabel?,
		hit: TextButton,
	}
	local rows: { Row } = {}
	local rowHeight = 0.095
	local top = 0.215

	local focusedRow = 1
	local done: Result? = nil

	local function refreshRow(i: number)
		local row = rows[i]
		local option = OPTIONS[i]
		if not row or not option then
			return
		end
		local index = (look :: any)[option.field] :: number
		if row.value then
			row.value.Text = option.label(index)
		end
		if row.swatch then
			row.swatch.BackgroundColor3 = if option.swatch then option.swatch(index) else P.Black
		end
		if row.count then
			row.count.Text = string.format("%d/%d", index, option.count)
		end
	end

	local backIndex = #OPTIONS + 1
	local confirmIndex = #OPTIONS + 2

	local function setFocus(i: number)
		focusedRow = math.clamp(i, 1, confirmIndex)
		for r, row in rows do
			local on = r == focusedRow
			row.stroke.Color = if on then accent else Color3.fromRGB(60, 60, 70)
			row.stroke.Thickness = if on then 3 else 1
			row.frame.BackgroundTransparency = if on then 0 else 0.35
		end
	end

	local function change(i: number, delta: number)
		local option = OPTIONS[i]
		if not option or done then
			return
		end
		local current = (look :: any)[option.field] :: number
		;(look :: any)[option.field] = ((current - 1 + delta) % option.count) + 1
		stage:playSound(Config.Sounds.UiMove, 0.4)
		refreshRow(i)
		rebuildAvatar()
	end

	local function confirm()
		if done then
			return
		end
		stage:playSound(Config.Sounds.UiSelect, 0.7)
		stage:flash(accent, 0.05, 0.05, 0.4)
		done = { action = "confirm", race = race.Id, look = table.clone(look) }
	end

	local function back()
		if done then
			return
		end
		stage:playSound(Config.Sounds.UiMove, 0.4)
		-- Keep the look so returning from race select does not reset it.
		done = { action = "back", look = table.clone(look) }
	end

	local function makeRow(i: number, y: number): Row
		local frame, stroke = Stage.panel(menu, UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, rowHeight - 0.014), 8)
		frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 9
		hit.Parent = frame
		hit.MouseEnter:Connect(function()
			setFocus(i)
		end)
		return { frame = frame, stroke = stroke, hit = hit }
	end

	for i, option in OPTIONS do
		local row = makeRow(i, top + (i - 1) * rowHeight)
		Stage.label(row.frame, option.name, UDim2.fromScale(0.04, 0.32), UDim2.fromScale(0.3, 0.36), P.White, 10)

		local left = Stage.button(row.frame, "<", UDim2.fromScale(0.35, 0.15), UDim2.fromScale(0.08, 0.7), 11)
		local valueX = 0.45
		if option.swatch then
			local swatch = Instance.new("Frame")
			swatch.BorderSizePixel = 0
			swatch.AnchorPoint = Vector2.new(0, 0.5)
			swatch.Position = UDim2.fromScale(0.45, 0.5)
			swatch.Size = UDim2.fromScale(0.06, 0.5)
			swatch.ZIndex = 10
			swatch.Parent = row.frame
			local swatchStroke = Instance.new("UIStroke")
			swatchStroke.Color = P.White
			swatchStroke.Thickness = 1
			swatchStroke.Parent = swatch
			row.swatch = swatch
			valueX = 0.53
		end
		local value = Stage.label(row.frame, "", UDim2.fromScale(valueX, 0.34), UDim2.fromScale(0.8 - valueX, 0.32), accent:Lerp(P.White, 0.5), 10)
		value.TextXAlignment = Enum.TextXAlignment.Left
		row.value = value
		local right = Stage.button(row.frame, ">", UDim2.fromScale(0.81, 0.15), UDim2.fromScale(0.08, 0.7), 11)
		local count = Stage.label(row.frame, "", UDim2.fromScale(0.9, 0.36), UDim2.fromScale(0.09, 0.28), Color3.fromRGB(150, 150, 160), 10)
		row.count = count

		left.Activated:Connect(function()
			setFocus(i)
			change(i, -1)
		end)
		right.Activated:Connect(function()
			setFocus(i)
			change(i, 1)
		end)
		left.MouseEnter:Connect(function()
			setFocus(i)
		end)
		right.MouseEnter:Connect(function()
			setFocus(i)
		end)
		rows[i] = row
		refreshRow(i)
	end

	-- Two action rows under the options.
	local actionsTop = top + #OPTIONS * rowHeight + 0.03

	local backRow = makeRow(backIndex, actionsTop)
	local backLabel = Stage.label(backRow.frame, "< CHANGE RACE", UDim2.fromScale(0.05, 0.32), UDim2.fromScale(0.9, 0.36), P.Bone, 10)
	backLabel.TextXAlignment = Enum.TextXAlignment.Center
	backRow.hit.Activated:Connect(back)
	rows[backIndex] = backRow

	local confirmRow = makeRow(confirmIndex, actionsTop + rowHeight)
	local confirmLabel = Stage.label(confirmRow.frame, "CONFIRM AVATAR", UDim2.fromScale(0.05, 0.3), UDim2.fromScale(0.9, 0.4), accent, 10)
	confirmLabel.TextXAlignment = Enum.TextXAlignment.Center
	confirmRow.hit.Activated:Connect(confirm)
	rows[confirmIndex] = confirmRow

	local hint = Stage.label(scene, Config.Hints.Customize, UDim2.fromScale(0.5, 0.968), UDim2.fromScale(0.86, 0.016), P.Bone, 10)
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	stage:onAction(function(action)
		if action == "up" then
			setFocus(if focusedRow <= 1 then confirmIndex else focusedRow - 1)
		elseif action == "down" then
			setFocus(if focusedRow >= confirmIndex then 1 else focusedRow + 1)
		elseif action == "left" then
			change(focusedRow, -1)
		elseif action == "right" then
			change(focusedRow, 1)
		elseif action == "back" then
			back()
		elseif action == "confirm" then
			if focusedRow == backIndex then
				back()
			elseif focusedRow == confirmIndex then
				confirm()
			else
				setFocus(confirmIndex)
			end
		end
	end)

	setFocus(1)
	while done == nil do
		task.wait()
	end
	stage:onAction(nil)
	task.wait(0.3)
	return done :: Result
end

return Customize
