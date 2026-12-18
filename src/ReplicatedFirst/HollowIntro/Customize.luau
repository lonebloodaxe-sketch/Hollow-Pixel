-- Hollow Pixel: character customization.
-- Left: tabs (HAIR, HAIR COLOR, CLOTHING, and FORM for a Hollow) over a
-- grid of picture icons. Right: the full illustrated character, idling,
-- attacking on its own every few seconds or when clicked.
-- Clothing is the chosen race's own set. A Hollow starts with only a beast
-- form (with its own stat bonuses). Once it beats its evolution boss it
-- becomes an Arrancar for good, and combat opens this screen in "evolve"
-- mode to create its human look (hair, colour, Hollow clothing).
-- Controls: Up/Down (W/S, D-pad) change tab, Left/Right (A/D) pick,
-- Enter/Space/gamepad A confirm, Backspace/gamepad B change race; or click.
-- Nothing here is saved; see docs/intro.md.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local RaceSelect = require(script.Parent:WaitForChild("RaceSelect"))
local Character = require(script.Parent:WaitForChild("Character"))
local Lineage = require(script.Parent:WaitForChild("Lineage"))
local Session = require(script.Parent:WaitForChild("Session"))

local P = Config.Palette
local C = Config.Character

local Customize = {}

export type Result = {
	action: "confirm" | "back",
	race: string?,
	look: Character.Look?,
}

type Tab = {
	name: string,
	field: string, -- key in Character.Look
	count: number,
	columns: number,
	label: (number) -> string,
	icon: (Instance, number, Character.Look, number) -> (), -- (cell, index, look, z)
}

export type Mode = "start" | "evolve"

local function tabsFor(raceId: string, mode: Mode): { Tab }
	local outfits = Character.outfits(raceId)
	local tabs: { Tab } = {
		{
			name = "HAIR",
			field = "hair",
			count = #C.Hair,
			columns = 3,
			label = function(i)
				return C.Hair[i].Name
			end,
			icon = function(cell, i, look, z)
				Character.icon(cell, {
					{ image = C.Body },
					{ image = C.Hair[i].Image, color = C.HairColors[look.hairColor].Color },
				}, C.HairIcon, z)
			end,
		},
		{
			name = "COLOR",
			field = "hairColor",
			count = #C.HairColors,
			columns = 5,
			label = function(i)
				return C.HairColors[i].Name
			end,
			icon = function(cell, i, look, z)
				Character.icon(cell, {
					{ image = C.Body },
					{ image = C.Hair[look.hair].Image, color = C.HairColors[i].Color },
				}, C.HairIcon, z)
			end,
		},
		{
			name = "CLOTHING",
			field = "outfit",
			count = #outfits,
			columns = 4,
			label = function(i)
				return outfits[i].Name
			end,
			icon = function(cell, i, _look, z)
				Character.icon(cell, { { image = C.Body }, { image = outfits[i].Image } }, C.ClothIcon, z)
			end,
		},
	}
	local lineageTab: Tab = {
		name = "LINEAGE",
		field = "lineage", -- built by buildLineage, not as a grid
		count = 0,
		columns = 1,
		label = function()
			return ""
		end,
		icon = function() end,
	}
	if mode == "start" then
		table.insert(tabs, lineageTab)
	end
	if raceId == "Hollow" and mode == "start" then
		-- A Hollow has no human look until it evolves.
		tabs = { lineageTab }
		table.insert(tabs, 1, {
			name = "FORM",
			field = "form",
			count = #Config.HollowForms,
			columns = 2,
			label = function(i)
				return Config.HollowForms[i].Name
			end,
			icon = function(cell, i, _look, z)
				local img = Stage.character(Config.HollowForms[i].Image, { face = "right" })
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(0.95, 0.95)
				img.ZIndex = z + 1
				img.Parent = cell
			end,
		})
	end
	return tabs
end

function Customize.run(stage: any, raceIndex: number, startLook: Character.Look?, mode: Mode?): Result
	local screenMode: Mode = mode or "start"
	local evolving = screenMode == "evolve"
	stage:setCinematic(false)
	local race = Config.Races[raceIndex]
	local accent: Color3 = race.Accent
	local isHollow = race.Id == "Hollow"
	local look: Character.Look = Character.sanitize(startLook, race.Id)
	-- Everyone starts with a clan and a release; the first roll is free.
	local random = Random.new()
	local function rand(): number
		return random:NextNumber()
	end
	look.clan = look.clan or Lineage.roll("clan", rand).Id
	look.release = look.release or Lineage.roll("release", rand).Id
	local tabs = tabsFor(race.Id, screenMode)

	local scene = stage:newScene(P.Black)

	---------------------------------------------------------------- theme
	local bg = RaceSelect.backdrop(scene, race.Backdrop, 1)
	-- The options panel covers the left; keep the moon on the right.
	local moon = bg:FindFirstChild("Moon")
	if moon and moon:IsA("GuiObject") then
		moon.Position = UDim2.fromScale(0.9, moon.Position.Y.Scale)
	end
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
	local stageCenter = 0.7
	local ghostEmblem = RaceSelect.emblem(race, scene, UDim2.fromScale(stageCenter, 0.42), 0.6, 3)
	if ghostEmblem:IsA("ImageLabel") then
		ghostEmblem.ImageTransparency = 0.86
	else
		ghostEmblem.BackgroundTransparency = 0.86
	end

	local pedestal = Instance.new("Frame")
	pedestal.AnchorPoint = Vector2.new(0.5, 0.5)
	pedestal.Position = UDim2.fromScale(stageCenter, 0.86)
	pedestal.Size = UDim2.fromScale(0.26, 0.05)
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

	local raceLabel = Stage.label(scene, race.Name, UDim2.fromScale(stageCenter, 0.905), UDim2.fromScale(0.3, 0.03), accent, 6)
	raceLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	raceLabel.TextXAlignment = Enum.TextXAlignment.Center
	local raceStroke = Instance.new("UIStroke")
	raceStroke.Thickness = 2
	raceStroke.Parent = raceLabel
	-- For a Hollow, says which of its two shapes is on show.
	local formCaption = Stage.label(scene, "", UDim2.fromScale(stageCenter, 0.94), UDim2.fromScale(0.34, 0.016), P.Bone, 6)
	formCaption.AnchorPoint = Vector2.new(0.5, 0.5)
	formCaption.TextXAlignment = Enum.TextXAlignment.Center

	local avatar: Character.Controller? = nil
	local showingBeast = false
	local avatarPos = UDim2.fromScale(stageCenter, 0.87)
	local tabIndex = 1

	local function rebuildAvatar()
		if avatar then
			avatar:destroy()
		end
		showingBeast = isHollow and not evolving
		local a: Character.Controller
		if showingBeast then
			a = Character.beast(Character.form(look).Image, "right")
			Stage.place(a.root, Vector2.new(0.5, 1), avatarPos, UDim2.fromScale(1, 0.56), 5)
			formCaption.Text = "HOLLOW FORM"
		else
			a = Character.new(look, race.Id)
			Stage.place(a.root, Vector2.new(0.5, 1), avatarPos, UDim2.fromScale(1, 0.74), 5)
			formCaption.Text = if isHollow then (race.Evolution or "ARRANCAR") else race.Tagline
		end
		a.root.Parent = scene
		avatar = a
	end

	local function slash()
		local a = avatar
		if not a then
			return
		end
		a:slash()
		task.delay(C.LungeTime, function()
			if stage:alive(scene) then
				stage:playSound(Config.Sounds.Clang, 0.4)
				stage:slashFx(scene, if showingBeast then "FxClaw" else "FxSlash", Vector2.new(stageCenter + 0.12, 0.5), 0.28, accent)
			end
		end)
	end

	local avatarHit = Instance.new("TextButton")
	avatarHit.Text = ""
	avatarHit.BackgroundTransparency = 1
	avatarHit.AnchorPoint = Vector2.new(0.5, 1)
	avatarHit.Position = avatarPos
	avatarHit.Size = UDim2.fromScale(0.3, 0.72)
	avatarHit.ZIndex = 12
	avatarHit.Parent = scene
	avatarHit.Activated:Connect(slash)

	-- Aura motes in the race colour rising around the character.
	task.spawn(function()
		local rng = Random.new()
		while stage:alive(scene) do
			local size = rng:NextInteger(1, 2) * 4
			local p = Instance.new("Frame")
			p.BorderSizePixel = 0
			p.BackgroundColor3 = accent
			p.Size = UDim2.fromOffset(size, size)
			p.Position = UDim2.fromScale(stageCenter + rng:NextNumber(-0.13, 0.13), 0.87)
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

	if C.PreviewSlashEvery > 0 then
		task.spawn(function()
			while stage:alive(scene) do
				task.wait(C.PreviewSlashEvery)
				if stage:alive(scene) then
					slash()
				end
			end
		end)
	end

	---------------------------------------------------------------- panel
	local menu, menuStroke = Stage.panel(scene, UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.42, 0.82), 6)
	menu.BackgroundTransparency = 0.15
	menuStroke.Color = Color3.fromRGB(90, 90, 102)
	local heading = Stage.label(menu, if evolving then "YOUR " .. (race.Evolution or "ARRANCAR") .. " FORM" elseif isHollow then "CHOOSE YOUR BEAST" else "CREATE YOUR CHARACTER", UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.04), P.White, 7)
	local headingStroke = Instance.new("UIStroke")
	headingStroke.Thickness = 2
	headingStroke.Parent = heading

	RaceSelect.emblem(race, menu, UDim2.fromScale(0.09, 0.11), 0.06, 7)
	local badge = Stage.label(menu, "RACE: " .. race.Name, UDim2.fromScale(0.16, 0.095), UDim2.fromScale(0.78, 0.03), accent, 7)
	badge.TextXAlignment = Enum.TextXAlignment.Left

	-- Tabs.
	type TabButton = { button: TextButton, stroke: UIStroke }
	local tabButtons: { TabButton } = {}
	local tabWidth = 0.9 / #tabs
	for i, tab in tabs do
		local b, s = Stage.button(menu, tab.name, UDim2.fromScale(0.05 + (i - 1) * tabWidth, 0.16), UDim2.fromScale(tabWidth - 0.012, 0.06), 8)
		tabButtons[i] = { button = b, stroke = s }
	end

	local divider = Instance.new("Frame")
	divider.Position = UDim2.fromScale(0.05, 0.235)
	divider.Size = UDim2.new(0.9, 0, 0, 2)
	divider.BackgroundColor3 = accent
	divider.BackgroundTransparency = 0.4
	divider.BorderSizePixel = 0
	divider.ZIndex = 7
	divider.Parent = menu

	-- Icon grid for the current tab.
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromScale(0.05, 0.26)
	grid.Size = UDim2.fromScale(0.9, 0.46)
	grid.ZIndex = 7
	grid.Parent = menu

	-- Name and details of the current pick.
	local pickName = Stage.label(menu, "", UDim2.fromScale(0.05, 0.735), UDim2.fromScale(0.9, 0.032), accent:Lerp(P.White, 0.4), 8)
	local pickLine1 = Stage.label(menu, "", UDim2.fromScale(0.05, 0.78), UDim2.fromScale(0.9, 0.02), P.Bone, 8)
	local pickLine2 = Stage.label(menu, "", UDim2.fromScale(0.05, 0.81), UDim2.fromScale(0.9, 0.02), P.Bone, 8)

	local backButton, backStroke = Stage.button(menu, "< RACE", UDim2.fromScale(0.05, 0.86), UDim2.fromScale(0.42, 0.08), 8)
	local confirmButton, confirmStroke = Stage.button(menu, "CONFIRM", UDim2.fromScale(0.53, 0.86), UDim2.fromScale(0.42, 0.08), 8)
	confirmButton.TextColor3 = accent
	confirmStroke.Color = accent

	type Cell = { button: TextButton, stroke: UIStroke }
	local cells: { Cell } = {}
	local done: Result? = nil

	local function drawSelection()
		local tab = tabs[tabIndex]
		if tab.field == "lineage" then
			return
		end
		local current = (look :: any)[tab.field] :: number
		for i, cell in cells do
			local on = i == current
			cell.stroke.Color = if on then accent else Color3.fromRGB(60, 60, 70)
			cell.stroke.Thickness = if on then 3 else 1
			cell.button.BackgroundColor3 = if on then accent:Lerp(Color3.new(0, 0, 0), 0.75) else Color3.fromRGB(16, 16, 22)
		end
		pickName.Text = tab.label(current) .. string.format("  %d/%d", current, tab.count)
		if tab.field == "form" then
			local form = Config.HollowForms[current]
			pickLine1.Text = form.BonusText[1] or ""
			pickLine2.Text = form.BonusText[2] or ""
			pickLine1.TextColor3 = Color3.fromRGB(120, 230, 140)
			pickLine2.TextColor3 = Color3.fromRGB(120, 230, 140)
		else
			pickLine1.Text = ""
			pickLine2.Text = ""
			pickLine1.TextColor3 = P.Bone
		end
	end

	-- LINEAGE tab: the rolled clan and weapon release, each with REROLL.
	local rolling = false
	local function buildLineage()
		local rows: { { kind: Lineage.Kind, title: string } } = {
			{ kind = "clan", title = "CLAN LINEAGE" },
			{ kind = "release", title = "WEAPON RELEASE" },
		}
		for i, row in rows do
			local card, cardStroke = Stage.panel(grid, UDim2.fromScale(0, (i - 1) * 0.5), UDim2.fromScale(1, 0.46), 8)
			card.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
			Stage.label(card, row.title, UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.11), P.Bone, 9)
			local name = Stage.label(card, "", UDim2.fromScale(0.05, 0.25), UDim2.fromScale(0.9, 0.18), P.White, 9)
			local nameStroke = Instance.new("UIStroke")
			nameStroke.Thickness = 2
			nameStroke.Parent = name
			local rarity = Stage.label(card, "", UDim2.fromScale(0.05, 0.47), UDim2.fromScale(0.9, 0.1), P.Bone, 9)
			local effect = Stage.label(card, "", UDim2.fromScale(0.05, 0.6), UDim2.fromScale(0.9, 0.09), Color3.fromRGB(120, 230, 140), 9)
			local reroll, rerollStroke = Stage.button(card, "", UDim2.fromScale(0.05, 0.74), UDim2.fromScale(0.9, 0.2), 9)

			local function left(): number
				return if row.kind == "clan" then Session.clanRerolls else Session.releaseRerolls
			end
			local function show(entry: any)
				local r = Lineage.rarity(entry)
				name.Text = entry.Name
				name.TextColor3 = r.Color
				rarity.Text = r.Name
				rarity.TextColor3 = r.Color
				cardStroke.Color = r.Color
				effect.Text = if row.kind == "clan" then entry.Text else Lineage.releaseText(entry)
				local n = left()
				reroll.Text = if n > 0 then string.format("REROLL (%d LEFT)", n) else "NO REROLLS LEFT"
				reroll.TextColor3 = if n > 0 then accent else Color3.fromRGB(90, 90, 100)
				rerollStroke.Color = if n > 0 then accent else Color3.fromRGB(60, 60, 70)
			end
			local field = if row.kind == "clan" then "clan" else "release"
			show(Lineage.find(row.kind, (look :: any)[field]))

			reroll.Activated:Connect(function()
				if rolling or done or left() <= 0 then
					return
				end
				rolling = true
				if row.kind == "clan" then
					Session.clanRerolls -= 1
				else
					Session.releaseRerolls -= 1
				end
				stage:playSound(Config.Sounds.UiSelect, 0.5)
				-- Cycle names, then land on the real roll.
				local list = Lineage.list(row.kind)
				local t = 0
				while t < Config.Lineage.RollTime and stage:alive(card) do
					show(list[random:NextInteger(1, #list)])
					t += task.wait(0.06)
				end
				local result = Lineage.roll(row.kind, rand)
				;(look :: any)[field] = result.Id
				if stage:alive(card) then
					show(result)
					stage:flash(Lineage.rarity(result).Color, 0.03, 0.03, 0.3)
				end
				rolling = false
			end)
		end
	end

	local function buildGrid()
		grid:ClearAllChildren()
		table.clear(cells)
		local tab = tabs[tabIndex]
		if tab.field == "lineage" then
			buildLineage()
			pickName.Text = ""
			pickLine1.Text = "REROLLS ARE FOR THIS SESSION ONLY"
			pickLine1.TextColor3 = P.Bone
			pickLine2.Text = ""
			return
		end
		local layout = Instance.new("UIGridLayout")
		layout.CellPadding = UDim2.fromScale(0.03, 0.03)
		-- Cells fit both the grid's width and its height, so every row stays
		-- inside the grid area.
		local rows = math.ceil(tab.count / tab.columns)
		layout.CellSize = UDim2.fromScale(1 / tab.columns - 0.03, 1 / rows - 0.03)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Parent = grid
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.AspectType = Enum.AspectType.FitWithinMaxSize
		square.Parent = layout
		for i = 1, tab.count do
			local cell = Instance.new("TextButton")
			cell.Text = ""
			cell.AutoButtonColor = false
			cell.LayoutOrder = i
			cell.BorderSizePixel = 0
			cell.ClipsDescendants = true
			cell.ZIndex = 8
			cell.Parent = grid
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = cell
			tab.icon(cell, i, look, 8)
			cell.Activated:Connect(function()
				if done then
					return
				end
				;(look :: any)[tab.field] = i
				stage:playSound(Config.Sounds.UiMove, 0.4)
				drawSelection()
				rebuildAvatar()
			end)
			cells[i] = { button = cell, stroke = stroke }
		end
		drawSelection()
	end

	local function setTab(i: number)
		tabIndex = ((i - 1) % #tabs) + 1
		for t, tb in tabButtons do
			local on = t == tabIndex
			tb.stroke.Color = if on then accent else Color3.fromRGB(90, 90, 100)
			tb.stroke.Thickness = if on then 3 else 2
			tb.button.TextColor3 = if on then accent else P.Bone
		end
		buildGrid()
		rebuildAvatar()
	end

	local function step(delta: number)
		if done then
			return
		end
		local tab = tabs[tabIndex]
		if tab.count == 0 then
			return
		end
		local current = (look :: any)[tab.field] :: number
		;(look :: any)[tab.field] = ((current - 1 + delta) % tab.count) + 1
		stage:playSound(Config.Sounds.UiMove, 0.4)
		drawSelection()
		rebuildAvatar()
	end

	local function confirm()
		if done or rolling then
			return
		end
		stage:playSound(Config.Sounds.UiSelect, 0.7)
		stage:flash(accent, 0.05, 0.05, 0.4)
		done = { action = "confirm", race = race.Id, look = table.clone(look) }
	end

	local function back()
		if done or evolving then
			return
		end
		stage:playSound(Config.Sounds.UiMove, 0.4)
		-- Keep the look so returning from race select does not reset it.
		done = { action = "back", look = table.clone(look) }
	end

	for i, tb in tabButtons do
		tb.button.Activated:Connect(function()
			stage:playSound(Config.Sounds.UiMove, 0.4)
			setTab(i)
		end)
	end
	backButton.Activated:Connect(back)
	if evolving then
		-- Evolution is for good: there is no going back to race select.
		backButton.Visible = false
		confirmButton.Position = UDim2.fromScale(0.05, 0.86)
		confirmButton.Size = UDim2.fromScale(0.9, 0.08)
	end
	confirmButton.Activated:Connect(confirm)
	backStroke.Color = Color3.fromRGB(90, 90, 100)

	local hint = Stage.label(scene, if evolving then Config.Hints.Evolve else Config.Hints.Customize, UDim2.fromScale(0.5, 0.968), UDim2.fromScale(0.86, 0.016), P.Bone, 10)
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	stage:onAction(function(action)
		if done then
			return
		end
		if action == "up" then
			stage:playSound(Config.Sounds.UiMove, 0.4)
			setTab(tabIndex - 1)
		elseif action == "down" then
			stage:playSound(Config.Sounds.UiMove, 0.4)
			setTab(tabIndex + 1)
		elseif action == "left" then
			step(-1)
		elseif action == "right" then
			step(1)
		elseif action == "back" then
			back()
		elseif action == "confirm" then
			confirm()
		end
	end)

	setTab(1)
	while done == nil do
		task.wait()
	end
	stage:onAction(nil)
	task.wait(0.3)
	return done :: Result
end

return Customize
