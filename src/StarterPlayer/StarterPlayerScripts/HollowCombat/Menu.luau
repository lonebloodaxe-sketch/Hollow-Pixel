-- Hollow Pixel: KAZEA's dialogue box and the main menu (with the SHOP and
-- CHARACTER screens). Fights are started by the caller (init.client.luau):
-- Menu.run returns the chosen mode id.
-- Everything shown here is this session's progress (Session); nothing is
-- saved.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")

local CombatConfig = require(script.Parent:WaitForChild("CombatConfig"))

local introFolder = ReplicatedFirst:WaitForChild("HollowIntro")
local Config = require(introFolder:WaitForChild("Config"))
local Pixel = require(introFolder:WaitForChild("Pixel"))
local Stage = require(introFolder:WaitForChild("Stage"))
local Battle = require(introFolder:WaitForChild("Battle"))
local Character = require(introFolder:WaitForChild("Character"))
local Lineage = require(introFolder:WaitForChild("Lineage"))
local Session = require(introFolder:WaitForChild("Session"))

local P = Config.Palette
local GREY = Color3.fromRGB(90, 90, 100)
local GOOD = Color3.fromRGB(120, 230, 140)

local Menu = {}

local function setCoreGui(enabled: boolean)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, enabled)
end

local function centered(l: TextLabel): TextLabel
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.TextXAlignment = Enum.TextXAlignment.Center
	return l
end

local function outline(l: TextLabel, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 2
	s.Parent = l
end

local function backdrop(stage: any): Frame
	local scene = stage:newScene(P.Black)
	Battle.buildRuins(scene)
	local veil = Instance.new("Frame")
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 0.35
	veil.BorderSizePixel = 0
	veil.ZIndex = 3
	veil.Parent = scene
	return scene
end

-- Keyboard / gamepad focus over a list of buttons.
type Item = { button: TextButton, stroke: UIStroke, enabled: () -> boolean, act: () -> () }

local function focusList(stage: any, items: { Item }, accent: Color3, onBack: (() -> ())?): () -> ()
	local focused = 1
	local function draw()
		for i, item in items do
			local on = i == focused
			item.stroke.Color = if on then accent elseif item.enabled() then Color3.fromRGB(120, 120, 132) else Color3.fromRGB(50, 50, 58)
			item.stroke.Thickness = if on then 3 else 2
		end
	end
	for i, item in items do
		item.button.MouseEnter:Connect(function()
			focused = i
			draw()
		end)
		item.button.Activated:Connect(function()
			if item.enabled() then
				item.act()
			end
		end)
	end
	stage:onAction(function(action)
		if #items == 0 then
			return
		end
		if action == "up" or action == "left" then
			focused = if focused <= 1 then #items else focused - 1
			stage:playSound(Config.Sounds.UiMove, 0.3)
		elseif action == "down" or action == "right" then
			focused = if focused >= #items then 1 else focused + 1
			stage:playSound(Config.Sounds.UiMove, 0.3)
		elseif action == "confirm" then
			local item = items[focused]
			if item and item.enabled() then
				item.act()
			end
		elseif action == "back" and onBack then
			onBack()
		end
		draw()
	end)
	draw()
	return draw
end

---------------------------------------------------------------------------
-- KAZEA's dialogue
---------------------------------------------------------------------------

-- Shows KAZEA and his lines one at a time. Enter / A / click: finish the
-- line, then go to the next.
function Menu.dialogue(lines: { string })
	setCoreGui(false)
	local stage = Stage.new("HollowDialogue", 970)
	stage.skipButton.Visible = false
	stage:setCinematic(false)
	local scene = backdrop(stage)

	local kazea = Stage.character("Reaper", { face = "right" })
	Stage.placeCharacter(kazea, scene, Vector2.new(0.5, 1), UDim2.fromScale(0.22, 0.98), 0.62, 5)

	local box, boxStroke = Stage.panel(scene, UDim2.fromScale(0.08, 0.7), UDim2.fromScale(0.84, 0.24), 8)
	box.BackgroundTransparency = 0.08
	boxStroke.Color = P.Crimson
	local nameTag, nameStroke = Stage.panel(scene, UDim2.fromScale(0.1, 0.645), UDim2.fromScale(0.16, 0.05), 9)
	nameStroke.Color = P.Crimson
	centered(Stage.label(nameTag, Config.HeroName, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.5), P.Crimson, 10))
	local text = Stage.label(box, "", UDim2.fromScale(0.04, 0.16), UDim2.fromScale(0.92, 0.5), P.White, 9)
	text.TextScaled = false
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.TextSize = 22
	local more = Stage.label(box, "", UDim2.fromScale(0.96, 0.82), UDim2.fromScale(0.5, 0.1), P.Bone, 9)
	more.AnchorPoint = Vector2.new(1, 0)
	more.TextXAlignment = Enum.TextXAlignment.Right
	more.Text = Config.Hints.Dialogue

	local index = 0
	local typing = false
	local finished = false
	local function show(i: number)
		index = i
		local line = lines[i]
		text.Text = line
		text.MaxVisibleGraphemes = 0
		typing = true
		task.spawn(function()
			for n = 1, #line do
				if not typing or index ~= i or not stage:alive(text) then
					return
				end
				text.MaxVisibleGraphemes = n
				task.wait(0.022)
			end
			typing = false
		end)
	end
	local function advance()
		if typing then
			typing = false
			text.MaxVisibleGraphemes = -1
			return
		end
		if index >= #lines then
			finished = true
		else
			stage:playSound(Config.Sounds.UiMove, 0.3)
			show(index + 1)
		end
	end
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 20
	hit.Parent = scene
	hit.Activated:Connect(advance)
	stage:onAction(function(action)
		-- Clicks arrive through the hit button, so only keys here.
		if action == "confirm" then
			advance()
		end
	end)
	show(1)
	while not finished do
		task.wait(0.05)
	end
	stage:onAction(nil)
	stage:destroy()
	setCoreGui(true)
end

---------------------------------------------------------------------------
-- Rolls (CHARACTER screen)
---------------------------------------------------------------------------

-- One reroll card: title, name in its rarity colour, effect, REROLL.
local function rollCard(stage: any, parent: Instance, y: number, h: number, title: string, accent: Color3, get: () -> any?, describe: (any) -> string, left: () -> number, spend: () -> (), roll: () -> any, list: { any }): Item
	local card, cardStroke = Stage.panel(parent, UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h), 12)
	card.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
	Stage.label(card, title, UDim2.fromScale(0.03, 0.08), UDim2.fromScale(0.5, 0.14), P.Bone, 13)
	local name = Stage.label(card, "", UDim2.fromScale(0.03, 0.28), UDim2.fromScale(0.6, 0.22), P.White, 13)
	outline(name)
	local rarity = Stage.label(card, "", UDim2.fromScale(0.03, 0.56), UDim2.fromScale(0.5, 0.13), P.Bone, 13)
	local effect = Stage.label(card, "", UDim2.fromScale(0.03, 0.76), UDim2.fromScale(0.45, 0.13), GOOD, 13)
	local button, stroke = Stage.button(card, "", UDim2.fromScale(0.68, 0.22), UDim2.fromScale(0.29, 0.4), 13)
	-- This roll's own odds, under its button.
	local total, by = 0, {}
	for _, entry in list do
		total += entry.Weight
		by[entry.Rarity] = (by[entry.Rarity] or 0) + entry.Weight
	end
	local parts = {}
	for _, key in { "Common", "Rare", "Epic", "Legendary" } do
		if by[key] then
			table.insert(parts, string.format("%s %d%%", string.upper(key), math.floor(by[key] / total * 100 + 0.5)))
		end
	end
	local odds = Stage.label(card, table.concat(parts, "  "), UDim2.fromScale(0.5, 0.72), UDim2.fromScale(0.47, 0.1), P.Bone, 13)
	odds.TextXAlignment = Enum.TextXAlignment.Right
	local rolling = false

	local function show(entry: any?)
		local n = left()
		button.Text = if n > 0 then string.format("REROLL (%d)", n) else "NO REROLLS"
		button.TextColor3 = if n > 0 then accent else GREY
		if not entry then
			name.Text = "-"
			rarity.Text = ""
			effect.Text = ""
			return
		end
		local r = Lineage.rarity(entry)
		name.Text = entry.Name
		name.TextColor3 = r.Color
		rarity.Text = r.Name
		rarity.TextColor3 = r.Color
		cardStroke.Color = r.Color
		effect.Text = describe(entry)
	end
	show(get())

	return {
		button = button,
		stroke = stroke,
		enabled = function()
			return not rolling and left() > 0 and get() ~= nil
		end,
		act = function()
			rolling = true
			spend()
			stage:playSound(Config.Sounds.UiSelect, 0.5)
			local t = 0
			while t < Config.Lineage.RollTime and stage:alive(card) do
				show(list[math.random(1, #list)])
				t += task.wait(0.06)
			end
			local result = roll()
			if stage:alive(card) then
				show(result)
				stage:flash(Lineage.rarity(result).Color, 0.03, 0.03, 0.3)
			end
			rolling = false
		end,
	}
end

local function characterScreen(stage: any, ctx: any)
	local race = ctx.race()
	local accent: Color3 = race.Accent
	local scene = backdrop(stage)
	local panel, panelStroke = Stage.panel(scene, UDim2.fromScale(0.2, 0.1), UDim2.fromScale(0.6, 0.84), 10)
	panel.BackgroundTransparency = 0.1
	panelStroke.Color = accent
	local heading = centered(Stage.label(panel, "CHARACTER", UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.8, 0.045), P.White, 12))
	outline(heading)
	centered(Stage.label(panel, "REROLLS ARE FOR THIS SESSION ONLY. MORE IN THE SHOP.", UDim2.fromScale(0.5, 0.1), UDim2.fromScale(0.9, 0.022), P.Bone, 12))

	local done = false
	local items: { Item } = {}
	local look = ctx.look()
	-- Cards share the space between the heading and the odds line.
	local cardCount = if race.Id == "Quincy" then 3 else 2
	local cardH = 0.68 / cardCount - 0.03
	local function cardY(i: number): number
		return 0.14 + (i - 1) * (cardH + 0.03)
	end
	table.insert(items, rollCard(stage, panel, cardY(1), cardH, "CLAN LINEAGE", accent, function()
		return Lineage.find("clan", look.clan)
	end, function(e)
		return e.Text
	end, function()
		return Session.clanRerolls
	end, function()
		Session.clanRerolls -= 1
	end, function()
		local r = Lineage.roll("clan", math.random)
		look.clan = r.Id
		ctx.saveAttributes()
		return r
	end, Lineage.list("clan")))
	table.insert(items, rollCard(stage, panel, cardY(2), cardH, "WEAPON RELEASE", accent, function()
		return Lineage.find("release", look.release)
	end, function(e)
		return Lineage.releaseText(e)
	end, function()
		return Session.releaseRerolls
	end, function()
		Session.releaseRerolls -= 1
	end, function()
		local r = Lineage.roll("release", math.random)
		look.release = r.Id
		ctx.saveAttributes()
		return r
	end, Lineage.list("release")))
	if race.Id == "Quincy" then
		table.insert(items, rollCard(stage, panel, cardY(3), cardH, "STAR SIGIL (THIRD FORM)", accent, function()
			return ctx.sigil()
		end, function(e)
			return e.Text .. ", " .. e.Finisher.Name
		end, function()
			return Session.sigilRerolls
		end, function()
			Session.sigilRerolls -= 1
		end, function()
			return ctx.rollSigil()
		end, CombatConfig.Mastery.Sigils))
	end
	if race.Id == "Hollow" and not ctx.evolved() then
		centered(Stage.label(panel, "A HOLLOW USES ITS WEAPON RELEASE ONCE IT EVOLVES", UDim2.fromScale(0.5, 0.825), UDim2.fromScale(0.9, 0.02), P.Bone, 12))
	end

	local back, backStroke = Stage.button(panel, "< BACK", UDim2.fromScale(0.3, 0.89), UDim2.fromScale(0.4, 0.07), 12)
	table.insert(items, {
		button = back,
		stroke = backStroke,
		enabled = function()
			return true
		end,
		act = function()
			done = true
		end,
	})
	focusList(stage, items, accent, function()
		done = true
	end)
	while not done do
		task.wait(0.05)
	end
	stage:onAction(nil)
end

---------------------------------------------------------------------------
-- Shop
---------------------------------------------------------------------------

local function owned(item: any): number
	if item.Id == "ClanReroll" then
		return Session.clanRerolls
	elseif item.Id == "ReleaseReroll" then
		return Session.releaseRerolls
	elseif item.Id == "SigilReroll" then
		return Session.sigilRerolls
	end
	return Session.charms[item.Id] or 0
end

local function shopScreen(stage: any, ctx: any)
	local race = ctx.race()
	local _accent: Color3 = race.Accent
	local scene = backdrop(stage)
	local panel, panelStroke = Stage.panel(scene, UDim2.fromScale(0.18, 0.1), UDim2.fromScale(0.64, 0.84), 10)
	panel.BackgroundTransparency = 0.1
	panelStroke.Color = P.Gold
	local heading = centered(Stage.label(panel, "SHOP", UDim2.fromScale(0.5, 0.05), UDim2.fromScale(0.8, 0.045), P.Gold, 12))
	outline(heading)
	local wallet = centered(Stage.label(panel, "", UDim2.fromScale(0.5, 0.1), UDim2.fromScale(0.8, 0.026), P.White, 12))

	local done = false
	local items: { Item } = {}
	local refreshers: { () -> () } = {}
	local function refreshAll()
		wallet.Text = string.format("SOUL SHARDS: %d", Session.shards)
		for _, f in refreshers do
			f()
		end
	end

	local shown = {}
	for _, item in CombatConfig.Shop do
		if item.Id ~= "SigilReroll" or race.Id == "Quincy" then
			table.insert(shown, item)
		end
	end
	local rowH = 0.72 / math.max(#shown, 1)
	for i, item in shown do
		local y = 0.14 + (i - 1) * rowH
		local row, rowStroke = Stage.panel(panel, UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, rowH - 0.012), 12)
		row.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
		rowStroke.Color = Color3.fromRGB(60, 60, 70)
		Stage.label(row, item.Name, UDim2.fromScale(0.03, 0.14), UDim2.fromScale(0.5, 0.32), P.White, 13)
		Stage.label(row, item.Text, UDim2.fromScale(0.03, 0.56), UDim2.fromScale(0.5, 0.26), GOOD, 13)
		local count = Stage.label(row, "", UDim2.fromScale(0.5, 0.32), UDim2.fromScale(0.18, 0.32), P.Bone, 13)
		local buy, buyStroke = Stage.button(row, "", UDim2.fromScale(0.7, 0.15), UDim2.fromScale(0.27, 0.7), 13)
		local function canBuy(): boolean
			return Session.shards >= item.Price and (item.Max == nil or owned(item) < item.Max)
		end
		table.insert(refreshers, function()
			local n = owned(item)
			count.Text = if item.Max then string.format("OWNED %d/%d", n, item.Max) else string.format("OWNED %d", n)
			buy.Text = if item.Max and n >= item.Max then "MAXED" else string.format("BUY %d", item.Price)
			buy.TextColor3 = if canBuy() then P.Gold else GREY
		end)
		table.insert(items, {
			button = buy,
			stroke = buyStroke,
			enabled = canBuy,
			act = function()
				Session.shards -= item.Price
				if item.Id == "ClanReroll" then
					Session.clanRerolls += 1
				elseif item.Id == "ReleaseReroll" then
					Session.releaseRerolls += 1
				elseif item.Id == "SigilReroll" then
					Session.sigilRerolls += 1
				else
					Session.charms[item.Id] = (Session.charms[item.Id] or 0) + 1
				end
				stage:playSound(Config.Sounds.UiSelect, 0.6)
				stage:flash(P.Gold, 0.02, 0.02, 0.2)
				refreshAll()
			end,
		})
	end

	local back, backStroke = Stage.button(panel, "< BACK", UDim2.fromScale(0.3, 0.89), UDim2.fromScale(0.4, 0.07), 12)
	table.insert(items, {
		button = back,
		stroke = backStroke,
		enabled = function()
			return true
		end,
		act = function()
			done = true
		end,
	})
	refreshAll()
	focusList(stage, items, P.Gold, function()
		done = true
	end)
	while not done do
		task.wait(0.05)
	end
	stage:onAction(nil)
end

---------------------------------------------------------------------------
-- Main menu
---------------------------------------------------------------------------

type Entry = { id: string, title: string, text: string, enabled: boolean }

local function entries(ctx: any): { Entry }
	local form = ctx.form()
	local evolved = ctx.evolved()
	local tower = CombatConfig.Modes.Tower
	local list: { Entry } = {
		{ id = "training", title = "TRAINING", text = "SPAR WITH A WEAK HOLLOW", enabled = true },
		{ id = "arena", title = "ARENA", text = string.format("BOUT AFTER BOUT. BEST STREAK %d", Session.arenaBest), enabled = true },
		{
			id = "tower",
			title = "THE TOWER",
			text = if Session.towerFloor > tower.Floors then "ALL 100 FLOORS CLEARED" else string.format("NEXT: FLOOR %d / %d", Session.towerFloor, tower.Floors),
			enabled = Session.towerFloor <= tower.Floors,
		},
	}
	if form and not evolved then
		local need = CombatConfig.Evolution.WinsNeeded
		local ready = Session.wildWins >= need
		table.insert(list, {
			id = "evolution",
			title = "EVOLUTION",
			text = if ready then "TRIAL READY: FACE THE ALPHA" else string.format("HOLLOWS DEVOURED %d/%d", Session.wildWins, need),
			enabled = ready,
		})
	end
	local key = ctx.masteryKey()
	local mastery = CombatConfig.Mastery
	local forms = mastery.Forms :: any
	local m = key and forms[key]
	local mText, mOk
	if not m then
		mText, mOk = "EVOLVE INTO AN ARRANCAR FIRST", false
	elseif Session.masteryUnlocked then
		mText, mOk = m.Title .. ": UNLOCKED", false
	elseif Session.towerFloor > mastery.RequireFloor then
		mText, mOk = m.Title .. ": FACE KAZEA", true
	else
		mText, mOk = string.format("%s: TOWER FLOOR %d", m.Title, mastery.RequireFloor), false
	end
	table.insert(list, { id = "mastery", title = "MASTERY", text = mText, enabled = mOk })
	table.insert(list, { id = "shop", title = "SHOP", text = "REROLLS AND CHARMS", enabled = true })
	table.insert(list, { id = "character", title = "CHARACTER", text = "CLAN, RELEASE, REROLLS", enabled = true })
	return list
end

-- Left card: the character and what it carries.
local function playerCard(scene: Frame, ctx: any)
	local race = ctx.race()
	local look = ctx.look()
	local form = ctx.form()
	local evolved = ctx.evolved()
	local accent: Color3 = race.Accent

	local card, cardStroke = Stage.panel(scene, UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.34, 0.84), 6)
	card.BackgroundTransparency = 0.2
	cardStroke.Color = accent

	local char: Character.Controller
	if form and not evolved then
		char = Character.beast(form.Image, "right")
		Stage.place(char.root, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.58), UDim2.fromScale(1, 0.4), 7)
	else
		char = Character.new(look, race.Id)
		Stage.place(char.root, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.6), UDim2.fromScale(1, 0.56), 7)
	end
	char.root.Parent = card

	local name = if form and evolved then (race.Evolution or "ARRANCAR") .. " - " .. form.Name elseif form then race.Name .. " - " .. form.Name else race.Name
	local title = centered(Stage.label(card, name, UDim2.fromScale(0.5, 0.645), UDim2.fromScale(0.9, 0.035), accent, 8))
	outline(title)

	local y = 0.7
	local function line(label: string, value: string, color: Color3)
		Stage.label(card, label, UDim2.fromScale(0.06, y), UDim2.fromScale(0.4, 0.022), P.Bone, 8)
		local v = Stage.label(card, value, UDim2.fromScale(0.42, y), UDim2.fromScale(0.54, 0.022), color, 8)
		v.TextXAlignment = Enum.TextXAlignment.Right
		y += 0.045
	end
	local clan = Lineage.find("clan", look.clan)
	local release = Lineage.find("release", look.release)
	if clan then
		line("CLAN", clan.Name, Lineage.rarity(clan).Color)
	end
	if release then
		line("RELEASE", release.Name, Lineage.rarity(release).Color)
	end
	local sigil = ctx.sigil()
	if sigil then
		line("SIGIL", sigil.Name, Lineage.rarity(sigil).Color)
	end
	line("LEVEL", string.format("%d  (%d/%d XP)", Session.level, Session.xp, CombatConfig.Levels.XpPerLevel), P.White)
	line("SOUL SHARDS", tostring(Session.shards), P.Gold)
end

-- Returns the mode to play: "training", "arena", "tower", "evolution" or
-- "mastery". SHOP and CHARACTER are handled here.
function Menu.run(ctx: any): string
	setCoreGui(false)
	local stage = Stage.new("HollowMenu", 940)
	stage.skipButton.Visible = false
	stage:setCinematic(false)
	local accent: Color3 = ctx.race().Accent

	while true do
		local scene = backdrop(stage)
		playerCard(scene, ctx)

		local title = Stage.label(scene, Config.Title, UDim2.fromScale(0.43, 0.1), UDim2.fromScale(0.5, 0.045), P.White, 6)
		outline(title, 3)
		Stage.label(scene, "CHOOSE WHERE TO GO", UDim2.fromScale(0.43, 0.155), UDim2.fromScale(0.5, 0.02), P.Bone, 6)

		local list = entries(ctx)
		local chosen: string? = nil
		local items: { Item } = {}
		local rowH = 0.74 / #list
		for i, entry in list do
			local b, stroke = Stage.button(scene, "", UDim2.fromScale(0.43, 0.19 + (i - 1) * rowH), UDim2.fromScale(0.53, rowH - 0.01), 7)
			b.TextTransparency = 1
			local t = Stage.label(b, entry.title, UDim2.fromScale(0.03, 0.1), UDim2.fromScale(0.6, 0.36), if entry.enabled then P.White else GREY, 8)
			outline(t)
			Stage.label(b, entry.text, UDim2.fromScale(0.03, 0.56), UDim2.fromScale(0.94, 0.32), if entry.enabled then P.Bone else GREY, 8)
			table.insert(items, {
				button = b,
				stroke = stroke,
				enabled = function()
					return entry.enabled
				end,
				act = function()
					stage:playSound(Config.Sounds.UiSelect, 0.6)
					chosen = entry.id
				end,
			})
		end
		centered(Stage.label(scene, Config.Hints.Menu, UDim2.fromScale(0.5, 0.968), UDim2.fromScale(0.8, 0.016), P.Bone, 8))
		focusList(stage, items, accent, nil)
		while chosen == nil do
			task.wait(0.05)
		end
		stage:onAction(nil)
		if chosen == "shop" then
			shopScreen(stage, ctx)
		elseif chosen == "character" then
			characterScreen(stage, ctx)
		else
			Pixel.tween(scene, 0.2, { BackgroundTransparency = 0 })
			stage:destroy()
			setCoreGui(true)
			return chosen :: string
		end
	end
end

return Menu
