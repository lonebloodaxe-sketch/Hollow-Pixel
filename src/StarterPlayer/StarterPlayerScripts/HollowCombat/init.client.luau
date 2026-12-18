-- Hollow Pixel: turn-based combat prototype.
-- "First Encounter" against THE SOVEREIGN, then wild Hollows (NEXT HOLLOW).
-- A Hollow player fights as its beast form; after enough wild wins it can
-- take the EVOLUTION TRIAL, and winning it makes it an Arrancar for good
-- and opens the human customizer (Customize in "evolve" mode).
-- Starts after the intro (player attribute IntroFinished) and uses the race
-- and the character (or Hollow beast form) picked there. The rules live in CombatEngine (pure Luau),
-- numbers in CombatConfig; this script is only the screen and playback.
-- Client-side only: no server validation, nothing is saved.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local CombatConfig = require(script:WaitForChild("CombatConfig"))
local Engine = require(script:WaitForChild("CombatEngine"))

local introFolder = ReplicatedFirst:WaitForChild("HollowIntro")
local Config = require(introFolder:WaitForChild("Config"))
local Pixel = require(introFolder:WaitForChild("Pixel"))
local Stage = require(introFolder:WaitForChild("Stage"))
local Battle = require(introFolder:WaitForChild("Battle"))
local Character = require(introFolder:WaitForChild("Character"))
local Customize = require(introFolder:WaitForChild("Customize"))

local P = Config.Palette
local C = Config.SpriteColors

local player = Players.LocalPlayer

if not CombatConfig.AutoStartAfterIntro then
	return
end
if not player:GetAttribute("IntroFinished") then
	player:GetAttributeChangedSignal("IntroFinished"):Wait()
end

---------------------------------------------------------------------------
-- The player's look from the intro's (client-side) selection
---------------------------------------------------------------------------

local function raceById(id: string?): any
	for _, race in Config.Races do
		if race.Id == id then
			return race
		end
	end
	return Config.Races[1]
end

local race = raceById(player:GetAttribute("Race"))
local look = Character.defaultLook()
local custom = player:GetAttribute("Customization")
if typeof(custom) == "string" then
	local ok, data = pcall(HttpService.JSONDecode, HttpService, custom)
	if ok and type(data) == "table" then
		look = Character.sanitize(data.look, race.Id)
	end
end
local aura: Color3 = race.Accent
-- A Hollow fights as its beast form until it evolves; the form's bonus
-- stays after. Evolution and wild wins are client-side for this session.
local form = if race.Id == "Hollow" then Character.form(look) else nil
local evolved = form ~= nil and player:GetAttribute("Evolved") == true
local wildWins = 0
local function rulesId(): string
	return if evolved then "Arrancar" else race.Id
end
local raceRules = CombatConfig.Races[rulesId()]
local Evolution = CombatConfig.Evolution

-- Wild Hollows that have art (the rest wait for theirs).
local function drawnHollows(): { any }
	local list = {}
	for _, h in CombatConfig.Hollows do
		local id = Config.Images[h.Image]
		if id and id ~= "" then
			table.insert(list, h)
		end
	end
	return list
end

local function setCoreGui(enabled: boolean)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, enabled)
end

---------------------------------------------------------------------------
-- Screen
---------------------------------------------------------------------------

local function bar(parent: Instance, pos: UDim2, size: UDim2, color: Color3, z: number): Frame
	local track = Instance.new("Frame")
	track.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	track.BorderSizePixel = 0
	track.Position = pos
	track.Size = size
	track.ZIndex = z
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = z + 1
	fill.Parent = track
	return track
end

local function setBar(track: Frame, value: number, max: number)
	local fill = track:FindFirstChild("Fill") :: Frame
	Pixel.tween(fill, 0.3, { Size = UDim2.fromScale(math.clamp(value / max, 0, 1), 1) })
end

local function runEncounter(enemy: any): string
	local isBoss = enemy == CombatConfig.Boss
	local isTrial = enemy == Evolution.Boss
	local isWild = not isBoss and not isTrial
	setCoreGui(false)
	local stage = Stage.new("HollowCombat", 900)
	stage.skipButton.Visible = false
	stage:setCinematic(false)
	local state = Engine.new(CombatConfig, rulesId(), function(a, b)
		return math.random(a, b)
	end, { enemy = enemy, bonus = if form then form.Bonus else nil })

	local scene = stage:newScene(P.Black)
	Battle.buildRuins(scene)
	local rain = stage:rain(scene, 6)
	rain:setRate(Config.Rain.Rate * 0.6)
	stage:playSound(Config.Sounds.Rain, 0.3, true)

	-- Fighters.
	local playerPos = UDim2.fromScale(0.26, 0.66)
	local bossPos = UDim2.fromScale(0.76, 0.66)
	local playerChar: Character.Controller
	local playerSprite: GuiObject

	-- The customized character (a Hollow's beast until it has evolved).
	-- Released, it glows in the race colour.
	local function buildPlayerSprite(released: boolean)
		if playerChar then
			playerChar:destroy()
		end
		local height
		if form and not evolved then
			playerChar = Character.beast(form.Image, "right")
			height = 0.36
		else
			playerChar = Character.new(look, race.Id)
			height = 0.44
		end
		if released then
			playerChar:setGlow(aura)
		end
		playerSprite = playerChar.root
		playerSprite.Parent = scene
		Stage.place(playerSprite, Vector2.new(0.5, 1), playerPos, UDim2.fromScale(1, height), 7)
	end
	buildPlayerSprite(false)

	local boss: GuiObject
	if isBoss then
		boss = Stage.character("Sovereign", { face = "left" })
		Stage.placeCharacter(boss, scene, Vector2.new(0.5, 1), bossPos, 0.42, 7)
	else
		local beast = Character.beast(enemy.Image, "left", enemy.Tint)
		boss = beast.root
		boss.Parent = scene
		Stage.place(boss, Vector2.new(0.5, 1), bossPos + UDim2.fromScale(0, 0.02), UDim2.fromScale(1, 0.4 * (enemy.Scale or 1)), 7)
	end

	-- Guard shimmer around the boss while his guard holds.
	local guardRing = Pixel.sprite(Pixel.ring(28, "S"), C, scene)
	Stage.place(guardRing, Vector2.new(0.5, 0.5), UDim2.fromScale(0.76, 0.46), UDim2.fromScale(0.5, 0.5), 8)
	task.spawn(function()
		local t = 0
		while stage:alive(guardRing) do
			t += 1
			Pixel.setSpriteTransparency(guardRing, if t % 2 == 0 then 0.35 else 0.6)
			task.wait(0.4)
		end
	end)

	-- Boss panel (top-left) and intent (top-right).
	-- Kept clear of Roblox's own buttons in the top-left corner.
	local bossPanel = Stage.panel(scene, UDim2.fromScale(0.12, 0.04), UDim2.fromScale(0.34, 0.1), 12)
	Stage.label(bossPanel, enemy.Name, UDim2.fromScale(0.04, 0.12), UDim2.fromScale(0.6, 0.28), P.Gold, 13)
	local guardTag = Stage.label(bossPanel, "GUARD", UDim2.fromScale(0.7, 0.12), UDim2.fromScale(0.26, 0.28), P.RivalBlade, 13)
	guardTag.TextXAlignment = Enum.TextXAlignment.Right
	local bossHp = bar(bossPanel, UDim2.fromScale(0.04, 0.58), UDim2.fromScale(0.92, 0.22), P.Blood, 13)

	local intentPanel = Stage.panel(scene, UDim2.fromScale(0.6, 0.04), UDim2.fromScale(0.37, 0.1), 12)
	Stage.label(intentPanel, "NEXT", UDim2.fromScale(0.04, 0.12), UDim2.fromScale(0.3, 0.26), P.Bone, 13)
	local intentText = Stage.label(intentPanel, "", UDim2.fromScale(0.04, 0.52), UDim2.fromScale(0.92, 0.3), P.White, 13)

	local log = Stage.label(scene, if isBoss then CombatConfig.EncounterTitle elseif isTrial then "EVOLUTION TRIAL" else "WILD HOLLOW", UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.7, 0.035), P.White, 14)
	log.AnchorPoint = Vector2.new(0.5, 0)
	log.TextXAlignment = Enum.TextXAlignment.Center
	local logStroke = Instance.new("UIStroke")
	logStroke.Thickness = 2
	logStroke.Parent = log

	-- Bottom command panel.
	local command = Stage.panel(scene, UDim2.fromScale(0.03, 0.72), UDim2.fromScale(0.94, 0.24), 12)
	local fighterName = if form and evolved then (race.Evolution or "ARRANCAR") .. " - " .. form.Name elseif form then race.Name .. " - " .. form.Name else race.Name
	Stage.label(command, fighterName, UDim2.fromScale(0.02, 0.06), UDim2.fromScale(0.34, 0.12), race.Accent, 13)
	Stage.label(command, "HP", UDim2.fromScale(0.02, 0.26), UDim2.fromScale(0.05, 0.1), P.Bone, 13)
	local hpBar = bar(command, UDim2.fromScale(0.08, 0.27), UDim2.fromScale(0.26, 0.08), P.Blood, 13)
	Stage.label(command, "SP", UDim2.fromScale(0.02, 0.42), UDim2.fromScale(0.05, 0.1), P.Bone, 13)
	local spBar = bar(command, UDim2.fromScale(0.08, 0.43), UDim2.fromScale(0.26, 0.08), P.Spirit, 13)
	local gaugeLabel = Stage.label(command, raceRules.ReleaseName, UDim2.fromScale(0.02, 0.58), UDim2.fromScale(0.3, 0.1), P.Crimson, 13)
	local gaugeBar = bar(command, UDim2.fromScale(0.02, 0.72), UDim2.fromScale(0.32, 0.1), P.Crimson, 13)
	local numbers = Stage.label(command, "", UDim2.fromScale(0.02, 0.86), UDim2.fromScale(0.32, 0.08), P.Bone, 13)

	local hint = Stage.label(command, "ARROWS CHOOSE   ENTER/A ACT", UDim2.fromScale(0.38, 0.86), UDim2.fromScale(0.6, 0.08), P.Bone, 13)
	hint.TextXAlignment = Enum.TextXAlignment.Right

	type Slot = { button: TextButton, stroke: UIStroke, id: string?, enabled: boolean }
	local slots: { Slot } = {}
	for i = 1, 6 do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local b, stroke = Stage.button(command, "", UDim2.fromScale(0.38 + col * 0.205, 0.06 + row * 0.38), UDim2.fromScale(0.19, 0.32), 13)
		slots[i] = { button = b, stroke = stroke, id = nil, enabled = false }
	end

	local focused = 1
	local busy = false
	local result: string? = nil

	local function refresh()
		local p = state.player
		setBar(hpBar, p.hp, p.maxHp)
		setBar(spBar, p.sp, p.maxSp)
		setBar(gaugeBar, if state:isReleased() then p.releasedTurns else p.gauge, if state:isReleased() then CombatConfig.Player.ReleasedTurns else CombatConfig.Player.GaugeMax)
		gaugeLabel.Text = if state:isReleased() then raceRules.ReleaseName .. " " .. p.releasedTurns .. " TURNS" else raceRules.ReleaseName .. " GAUGE"
		numbers.Text = string.format("HP %d/%d  SP %d/%d", p.hp, p.maxHp, p.sp, p.maxSp)
		setBar(bossHp, state.boss.hp, state.boss.maxHp)
		guardTag.Visible = state.boss.guarded
		guardRing.Visible = state.boss.guarded
		intentText.Text = state:intent()

		local actions = state:actions()
		for i, slot in slots do
			local a = actions[i]
			if a then
				slot.id = a.id
				slot.enabled = a.enabled
				slot.button.Visible = true
				slot.button.Text = if a.sp > 0 then a.name .. " " .. a.sp else a.name
				slot.button.TextColor3 = if a.enabled then (if a.id == "Release" or a.id == "Finisher" then P.Crimson else P.White) else Color3.fromRGB(90, 90, 100)
			else
				slot.id = nil
				slot.enabled = false
				slot.button.Visible = false
			end
		end
		for i, slot in slots do
			local on = i == focused
			slot.stroke.Color = if on then aura else Color3.fromRGB(90, 90, 100)
			slot.stroke.Thickness = if on then 4 else 2
		end
	end

	local function popNumber(at: Vector2, text: string, color: Color3)
		local l = Stage.label(scene, text, UDim2.fromScale(at.X, at.Y), UDim2.fromScale(0.12, 0.05), color, 16)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.TextXAlignment = Enum.TextXAlignment.Center
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Parent = l
		Pixel.tween(l, 0.8, { Position = UDim2.fromScale(at.X, at.Y - 0.08), TextTransparency = 1 })
		Pixel.tween(stroke, 0.8, { Transparency = 1 })
		task.delay(0.8, function()
			l:Destroy()
		end)
	end

	local function lunge(sprite: GuiObject, home: UDim2, toward: UDim2)
		Pixel.tween(sprite, 0.12, { Position = toward }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.12)
		task.delay(0.1, function()
			Pixel.tween(sprite, 0.2, { Position = home })
		end)
	end

	local bossHit = Vector2.new(0.76, 0.46)
	local playerHit = Vector2.new(0.26, 0.52)

	-- Plays the effect for one attack (from CombatConfig Fx entries).
	local function attackFx(fx: any, from: Vector2, to: Vector2, color: Color3, flip: boolean?)
		if not fx then
			stage:burst(scene, to, color, 14)
			return
		end
		local count = fx.count or 1
		for i = 1, count do
			local jitter = Vector2.new(0, (i - (count + 1) / 2) * 0.05)
			if fx.kind == "slash" then
				stage:slashFx(scene, fx.image, to + jitter, fx.size or 0.32, color, flip)
			else
				stage:projectileFx(scene, fx.image, from + jitter, to + jitter, fx.size or 0.25, 0.28, color, flip)
			end
			if count > 1 then
				task.wait(0.08)
			end
		end
	end

	local currentAction: string? = nil

	-- The effect for the action being played.
	local function playerFx(): any
		local action = currentAction or "Strike"
		local fx = raceRules.Fx
		return fx and (fx[action] or fx.Strike)
	end

	local function play(events: { any })
		for _, e in events do
			if e.text then
				log.Text = e.text
			end
			if e.kind == "damage" and e.target == "boss" then
				local fx = playerFx()
				if not fx or fx.kind == "slash" then
					lunge(playerSprite, playerPos, UDim2.fromScale(0.6, 0.66))
				else
					playerChar:slash()
				end
				stage:playSound(Config.Sounds.Clang, 0.7)
				attackFx(fx, playerHit, bossHit, aura)
				if e.crit then
					popNumber(bossHit, e.amount .. "!", P.Gold)
					stage:shake(0.35, 14)
				else
					popNumber(bossHit, tostring(e.amount), P.White)
					stage:shake(0.25, 8)
				end
			elseif e.kind == "blocked" then
				local fx = playerFx()
				if not fx or fx.kind == "slash" then
					lunge(playerSprite, playerPos, UDim2.fromScale(0.6, 0.66))
				else
					playerChar:slash()
				end
				stage:playSound(Config.Sounds.Clang, 0.7)
				attackFx(fx, playerHit, bossHit, P.Gold)
				popNumber(bossHit, "0", P.RivalBlade)
			elseif e.kind == "damage" and e.target == "player" then
				lunge(boss, bossPos, UDim2.fromScale(0.68, 0.66))
				attackFx(enemy.Fx, bossHit, playerHit, P.RivalBlade)
				popNumber(playerHit, tostring(e.amount), P.Crimson)
				stage:flash(P.Blood, 0.03, 0.02, 0.2)
				stage:shake(0.3, 10)
			elseif e.kind == "heal" then
				popNumber(playerHit, "+" .. e.amount, Color3.fromRGB(90, 230, 120))
			elseif e.kind == "dodge" then
				lunge(boss, bossPos, UDim2.fromScale(0.68, 0.66))
				attackFx(enemy.Fx, bossHit, playerHit - Vector2.new(0.1, 0), P.RivalBlade)
				playerSprite.Visible = false
				stage:playSound(Config.Sounds.FlashStep, 0.8)
				rain:freeze(Vector2.new(playerHit.X, playerHit.Y), Config.Rain.FreezeRadius * 0.8, 0.7)
				stage:shockwave(scene, playerHit, P.White, 0.02, 0.4, 0.25)
				task.wait(0.35)
				playerSprite.Visible = true
			elseif e.kind == "release" then
				stage:playSound(Config.Sounds.Release, 0.9)
				stage:flash(P.Crimson, 0.03, 0.08, 0.4)
				stage:shake(0.6, 14)
				buildPlayerSprite(true)
				stage:shockwave(scene, playerHit, P.Crimson, 0.05, 0.9, 0.5)
				stage:particles(scene, 1.5, P.Crimson, 40, 6, Rect.new(0.2, 0.4, 0.32, 0.66))
			elseif e.kind == "releaseEnd" then
				buildPlayerSprite(false)
				log.Text = raceRules.ReleaseName .. " FADES"
			elseif e.kind == "guardBroken" then
				stage:playSound(Config.Sounds.Impact, 1)
				stage:flash(P.White, 0.02, 0.1, 0.5)
				stage:shockwave(scene, bossHit, P.RivalBlade, 0.1, 1.4, 0.6)
				stage:burst(scene, bossHit, P.RivalBlade, 30)
				stage:shake(0.8, 20)
			elseif e.kind == "charge" then
				stage:particles(scene, 1, P.RivalBlade, 30, 8, Rect.new(0.7, 0.3, 0.82, 0.66))
			elseif e.kind == "win" or e.kind == "lose" then
				result = e.kind
			end
			refresh()
			task.wait(0.55)
		end
	end

	local function act(index: number)
		local slot = slots[index]
		if busy or result or not slot or not slot.id then
			return
		end
		focused = index
		if not slot.enabled then
			refresh()
			for _, a in state:actions() do
				if a.id == slot.id and a.reason then
					log.Text = a.reason
				end
			end
			return
		end
		busy = true
		stage:playSound(Config.Sounds.UiSelect, 0.5)
		-- A speed-step counter is a plain strike; everything else uses its own effect.
		currentAction = if slot.id == "SpeedStep" then "Strike" else slot.id
		play(state:act(slot.id))
		busy = false
	end

	for i, slot in slots do
		slot.button.MouseEnter:Connect(function()
			if not busy then
				focused = i
				refresh()
			end
		end)
		slot.button.Activated:Connect(function()
			task.spawn(act, i)
		end)
	end

	local function visibleCount(): number
		local n = 0
		for _, slot in slots do
			if slot.id then
				n += 1
			end
		end
		return n
	end

	stage:onAction(function(action)
		if busy or result then
			return
		end
		local n = visibleCount()
		if action == "left" then
			focused = if focused <= 1 then n else focused - 1
		elseif action == "right" then
			focused = if focused >= n then 1 else focused + 1
		elseif action == "up" then
			focused = math.max(1, focused - 3)
		elseif action == "down" then
			focused = math.min(n, focused + 3)
		elseif action == "confirm" then
			task.spawn(act, focused)
			return
		end
		stage:playSound(Config.Sounds.UiMove, 0.3)
		refresh()
	end)

	refresh()
	task.wait(1.2)
	log.Text = if state.boss.guarded then "HIS GUARD WON'T BREAK TO ORDINARY BLADES" else enemy.Name .. " BLOCKS YOUR PATH"

	while result == nil do
		task.wait(0.1)
	end
	stage:onAction(nil)
	rain:stop()

	-- End card.
	local veil = Instance.new("Frame")
	veil.Size = UDim2.fromScale(1, 1)
	veil.BackgroundColor3 = Color3.new(0, 0, 0)
	veil.BackgroundTransparency = 1
	veil.BorderSizePixel = 0
	veil.ZIndex = 20
	veil.Parent = scene
	Pixel.tween(veil, 0.6, { BackgroundTransparency = 0.25 })
	local headline = Stage.label(scene, if result == "win" then (enemy.DefeatText or enemy.Name .. " FALLS") else "YOU FALL IN THE RAIN", UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.8, 0.07), if result == "win" then P.Gold else P.Crimson, 21)
	headline.AnchorPoint = Vector2.new(0.5, 0.5)
	headline.TextXAlignment = Enum.TextXAlignment.Center

	local choice: string? = nil
	local buttons: { { b: TextButton, s: UIStroke, id: string } } = {}
	local labels: { { string } }
	if result ~= "win" then
		labels = { { "RETRY", "retry" }, { "CLOSE", "close" } }
	elseif isTrial then
		headline.Text = "YOU EVOLVE INTO AN " .. (race.Evolution or "ARRANCAR")
		labels = { { "CONTINUE", "evolve" } }
	else
		labels = {}
		if form and not evolved and isWild then
			wildWins += 1
		end
		if form and not evolved then
			-- Progress toward the evolution trial.
			local ready = wildWins >= Evolution.WinsNeeded
			local progress = Stage.label(scene, if ready then "THE ALPHA CAN SMELL YOU NOW" else string.format("HOLLOWS DEVOURED %d/%d", wildWins, Evolution.WinsNeeded), UDim2.fromScale(0.5, 0.47), UDim2.fromScale(0.6, 0.03), P.Crimson, 21)
			progress.AnchorPoint = Vector2.new(0.5, 0.5)
			progress.TextXAlignment = Enum.TextXAlignment.Center
			if ready then
				table.insert(labels, { "EVOLUTION TRIAL", "trial" })
			end
		end
		if #drawnHollows() > 0 then
			table.insert(labels, { "NEXT HOLLOW", "next" })
		end
		table.insert(labels, { "CLOSE", "close" })
	end
	for i, item in labels do
		local x = 0.5 + (i - (#labels + 1) / 2) * 0.22
		local b, s = Stage.button(scene, item[1], UDim2.fromScale(x, 0.56), UDim2.fromScale(0.18, 0.07), 21)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Activated:Connect(function()
			choice = item[2]
		end)
		table.insert(buttons, { b = b, s = s, id = item[2] })
	end
	local endFocus = 1
	local function drawEnd()
		for i, entry in buttons do
			entry.s.Color = if i == endFocus then aura else Color3.fromRGB(90, 90, 100)
			entry.s.Thickness = if i == endFocus then 4 else 2
		end
	end
	drawEnd()
	stage:onAction(function(action)
		if action == "left" or action == "right" then
			local delta = if action == "left" then -1 else 1
			endFocus = ((endFocus - 1 + delta) % #buttons) + 1
			drawEnd()
		elseif action == "confirm" then
			choice = buttons[endFocus].id
		end
	end)
	while choice == nil do
		task.wait(0.1)
	end
	stage:destroy()
	setCoreGui(true)
	return choice :: string
end

-- A Hollow that beat its trial becomes an Arrancar for good: create its
-- human look (hair, colour, Hollow clothing), then fight on with that look
-- and the Arrancar kit.
local function evolve()
	local hollowIndex = 1
	for i, r in Config.Races do
		if r.Id == race.Id then
			hollowIndex = i
		end
	end
	setCoreGui(false)
	local stage = Stage.new("HollowEvolve", 950)
	stage.skipButton.Visible = false
	local ok, result = pcall(Customize.run, stage, hollowIndex, look, "evolve")
	stage:destroy()
	setCoreGui(true)
	if ok and result and result.look then
		local formIndex = look.form
		look = Character.sanitize(result.look, race.Id)
		look.form = formIndex
	elseif not ok then
		warn("[HollowCombat] evolution customizer failed:", result)
	end
	evolved = true
	raceRules = CombatConfig.Races[rulesId()]
	-- Client-side only, like the rest of the selection. Nothing is saved.
	player:SetAttribute("Evolved", true)
	player:SetAttribute("Customization", HttpService:JSONEncode({
		race = race.Id,
		evolved = true,
		look = look,
		appearance = Character.describe(look, race.Id),
	}))
end

-- Retry, next-Hollow and evolution loops; any error closes the screen so the player
-- is never stuck.
task.spawn(function()
	local enemy = CombatConfig.Boss
	while true do
		local ok, choice = pcall(runEncounter, enemy)
		if not ok then
			warn("[HollowCombat] encounter failed, closing:", choice)
			local gui = player.PlayerGui:FindFirstChild("HollowCombat")
			if gui then
				gui:Destroy()
			end
			setCoreGui(true)
			return
		end
		if choice == "trial" then
			enemy = Evolution.Boss
		elseif choice == "evolve" then
			local evolvedOk = pcall(evolve)
			if not evolvedOk then
				return
			end
			enemy = CombatConfig.Boss
			local pool = drawnHollows()
			if #pool > 0 then
				enemy = pool[math.random(1, #pool)]
			end
		elseif choice == "next" then
			local pool = drawnHollows()
			local pick = pool[math.random(1, #pool)]
			if pick == enemy and #pool > 1 then
				pick = pool[(table.find(pool, pick) :: number) % #pool + 1]
			end
			enemy = pick
		elseif choice ~= "retry" then
			return
		end
	end
end)
