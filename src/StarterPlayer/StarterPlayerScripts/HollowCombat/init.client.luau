-- Hollow Pixel: the game after the intro.
-- KAZEA's tutorial (dialogue and a guided fight), then the main menu:
-- TRAINING, ARENA, TOWER (100 floors), MASTERY (third forms), SHOP,
-- CHARACTER (lineage rerolls) and, for a Hollow, EVOLUTION.
-- A Hollow player fights as its beast form; after enough wins it can take
-- the EVOLUTION TRIAL, and winning it makes it an Arrancar for good and
-- opens the human customizer (Customize in "evolve" mode).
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
local Lineage = require(introFolder:WaitForChild("Lineage"))
local Session = require(introFolder:WaitForChild("Session"))
local Modes = require(script:WaitForChild("Modes"))
local Menu = require(script:WaitForChild("Menu"))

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
local evolved = form ~= nil and Session.evolved
local function rulesId(): string
	return if evolved then "Arrancar" else race.Id
end
local raceRules = CombatConfig.Races[rulesId()]
local Evolution = CombatConfig.Evolution

-- Everything that shapes the player in a fight: Hollow form, clan and
-- shop charm bonuses, the rolled weapon release and the unlocked mastery.
local function charmBonus(): { [string]: number }
	local out: { [string]: number } = {}
	for _, item in CombatConfig.Shop do
		local n = Session.charms[item.Id] or 0
		if item.Bonus and n > 0 then
			for k, v in item.Bonus do
				out[k] = (out[k] or 0) + v * n
			end
		end
	end
	return out
end

local function levelBonus(): { [string]: number }
	local out: { [string]: number } = {}
	for k, v in CombatConfig.Levels.PerLevel do
		out[k] = v * (Session.level - 1)
	end
	return out
end

local function fighterBonus(): any
	local clan = Lineage.find("clan", look.clan)
	return Lineage.mergeBonus(form and form.Bonus, clan and clan.Bonus, charmBonus(), levelBonus())
end

-- A Hollow beast keeps FRENZY; the rolled release is its Arrancar blade's.
local function releaseForm(): any?
	if form and not evolved then
		return nil
	end
	local r = Lineage.find("release", look.release)
	if not r then
		return nil
	end
	return { Name = r.Name, Multiplier = r.Multiplier, Turns = r.Turns, Finisher = r.Finisher }
end

local function sigilById(id: string?): any?
	for _, sg in CombatConfig.Mastery.Sigils do
		if sg.Id == id then
			return sg
		end
	end
	return nil
end

-- Which third form this character has: nil for an unevolved Hollow.
local function masteryKey(): string?
	if race.Id == "Hollow" then
		return if evolved then "Arrancar" else nil
	end
	return race.Id
end

local function masteryForm(): any?
	local key = masteryKey()
	if not Session.masteryUnlocked or not key then
		return nil
	end
	local m = (CombatConfig.Mastery.Forms :: any)[key]
	local f = { Name = m.Name, Multiplier = m.Multiplier, Turns = m.Turns, Sp = m.Sp, Bonus = m.Bonus, Finisher = m.Finisher }
	local sigil = sigilById(Session.sigil)
	if race.Id == "Quincy" and sigil then
		f.Bonus = sigil.Bonus
		f.Finisher = sigil.Finisher
	end
	return f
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

local function outlineLabel(l: TextLabel, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 2
	s.Parent = l
	return s
end

type EncounterOptions = {
	title: string?,
	tutorial: boolean?, -- KAZEA's tips during the fight
	win: { { string } }, -- end card buttons: { label, id }
	lose: { { string } },
	winText: string?,
	-- Called once the fight is decided; returns lines for the end card
	-- (rewards, progress).
	onResult: ((string) -> { string })?,
}

local function runEncounter(enemy: any, opts: EncounterOptions): (string, string)
	local isBoss = (enemy.Source or enemy) == CombatConfig.Boss
	setCoreGui(false)
	local stage = Stage.new("HollowCombat", 900)
	stage.skipButton.Visible = false
	stage:setCinematic(false)
	local state = Engine.new(CombatConfig, rulesId(), function(a, b)
		return math.random(a, b)
	end, { enemy = enemy, bonus = fighterBonus(), release = releaseForm(), mastery = masteryForm() })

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
		boss = Stage.character("Sovereign", { face = "left", tint = enemy.Tint })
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

	local log = Stage.label(scene, opts.title or "WILD HOLLOW", UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.7, 0.035), P.White, 14)
	log.AnchorPoint = Vector2.new(0.5, 0)
	log.TextXAlignment = Enum.TextXAlignment.Center
	local logStroke = Instance.new("UIStroke")
	logStroke.Thickness = 2
	logStroke.Parent = log

	-- The mode stays on screen above the log.
	local modeTag = Stage.label(scene, opts.title or "", UDim2.fromScale(0.5, 0.145), UDim2.fromScale(0.3, 0.022), P.Gold, 14)
	modeTag.AnchorPoint = Vector2.new(0.5, 0)
	modeTag.TextXAlignment = Enum.TextXAlignment.Center
	outlineLabel(modeTag)

	-- A big line in the middle of the screen that fades (third forms).
	local function banner(text: string, color: Color3)
		local b = Stage.label(scene, text, UDim2.fromScale(0.5, 0.34), UDim2.fromScale(0.8, 0.06), color, 18)
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.TextXAlignment = Enum.TextXAlignment.Center
		local stroke = outlineLabel(b, 3)
		task.delay(1.6, function()
			Pixel.tween(b, 0.6, { TextTransparency = 1 })
			Pixel.tween(stroke, 0.6, { Transparency = 1 })
			task.wait(0.6)
			b:Destroy()
		end)
	end

	-- Tutorial: KAZEA's tip for the current situation, under the log.
	local tip = Stage.label(scene, "", UDim2.fromScale(0.5, 0.225), UDim2.fromScale(0.8, 0.026), P.Gold, 14)
	tip.AnchorPoint = Vector2.new(0.5, 0)
	tip.TextXAlignment = Enum.TextXAlignment.Center
	local tipStroke = Instance.new("UIStroke")
	tipStroke.Thickness = 2
	tipStroke.Parent = tip
	tip.Visible = opts.tutorial == true

	-- Bottom command panel.
	local command = Stage.panel(scene, UDim2.fromScale(0.03, 0.72), UDim2.fromScale(0.94, 0.24), 12)
	local fighterName = if form and evolved then (race.Evolution or "ARRANCAR") .. " - " .. form.Name elseif form then race.Name .. " - " .. form.Name else race.Name
	Stage.label(command, fighterName, UDim2.fromScale(0.02, 0.06), UDim2.fromScale(0.34, 0.12), race.Accent, 13)
	Stage.label(command, "HP", UDim2.fromScale(0.02, 0.26), UDim2.fromScale(0.05, 0.1), P.Bone, 13)
	local hpBar = bar(command, UDim2.fromScale(0.08, 0.27), UDim2.fromScale(0.26, 0.08), P.Blood, 13)
	Stage.label(command, "SP", UDim2.fromScale(0.02, 0.42), UDim2.fromScale(0.05, 0.1), P.Bone, 13)
	local spBar = bar(command, UDim2.fromScale(0.08, 0.43), UDim2.fromScale(0.26, 0.08), P.Spirit, 13)
	local gaugeLabel = Stage.label(command, state.release.Name, UDim2.fromScale(0.02, 0.58), UDim2.fromScale(0.3, 0.1), P.Crimson, 13)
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
		local active = state.active or state.release
		setBar(gaugeBar, if state:isReleased() then p.releasedTurns else p.gauge, if state:isReleased() then active.Turns else CombatConfig.Player.GaugeMax)
		gaugeLabel.Text = if state:isReleased() then active.Name .. " " .. p.releasedTurns .. " TURNS" else "RELEASE GAUGE"
		numbers.Text = string.format("HP %d/%d  SP %d/%d", p.hp, p.maxHp, p.sp, p.maxSp)
		setBar(bossHp, state.boss.hp, state.boss.maxHp)
		if opts.tutorial then
			local move = state.enemy.Moves[state.boss.nextMove]
			local text
			if state:isReleased() then
				text = "RELEASED. FINISH IT WITH " .. (state.active or state.release).Finisher.Name .. "!"
			elseif p.gauge >= CombatConfig.Player.GaugeMax then
				text = "YOUR GAUGE IS FULL. USE " .. state.release.Name .. "!"
			elseif move.Damage and move.Damage[1] >= 12 and p.sp >= CombatConfig.Actions.SpeedStep.Sp then
				text = "IT'S WINDING UP. SPEED STEP TO DODGE AND COUNTER."
			elseif p.sp < raceRules.Skill.Sp then
				text = "LOW ON SP? GUARD TO RECOVER IT."
			elseif state.turn == 1 then
				text = "STRIKE IT. EVERY HIT FILLS YOUR GAUGE."
			else
				text = "YOUR SKILL HITS HARDER. IT COSTS " .. raceRules.Skill.Sp .. " SP."
			end
			tip.Text = "KAZEA: " .. text
		end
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
				slot.button.TextColor3 = if a.enabled then (if a.id == "Mastery" then P.Gold elseif a.id == "Release" or a.id == "Finisher" then P.Crimson else P.White) else Color3.fromRGB(90, 90, 100)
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
	local lastForm = state.release.Name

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
				lastForm = e.text or lastForm
				local color = if e.mastery then P.Gold else P.Crimson
				stage:playSound(Config.Sounds.Release, 0.9)
				stage:flash(if e.mastery then P.White else P.Crimson, 0.03, 0.08, if e.mastery then 0.7 else 0.4)
				stage:shake(if e.mastery then 0.9 else 0.6, if e.mastery then 20 else 14)
				buildPlayerSprite(true)
				stage:shockwave(scene, playerHit, color, 0.05, if e.mastery then 1.4 else 0.9, 0.5)
				stage:particles(scene, 1.5, color, if e.mastery then 70 else 40, 6, Rect.new(0.2, 0.4, 0.32, 0.66))
				if e.mastery then
					local key = masteryKey()
					local m = key and (CombatConfig.Mastery.Forms :: any)[key]
					if m then
						banner("THIRD FORM: " .. m.Title, P.Gold)
					end
				end
			elseif e.kind == "releaseEnd" then
				buildPlayerSprite(false)
				log.Text = lastForm .. " FADES"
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
	local headline = Stage.label(scene, if result == "win" then (opts.winText or enemy.DefeatText or enemy.Name .. " FALLS") else "YOU FALL IN THE RAIN", UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.8, 0.07), if result == "win" then P.Gold else P.Crimson, 21)
	headline.AnchorPoint = Vector2.new(0.5, 0.5)
	headline.TextXAlignment = Enum.TextXAlignment.Center
	local notes = if opts.onResult then opts.onResult(result :: string) else {}
	for i, line in notes do
		local l = Stage.label(scene, line, UDim2.fromScale(0.5, 0.42 + (i - 1) * 0.04), UDim2.fromScale(0.7, 0.026), P.Bone, 21)
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.TextXAlignment = Enum.TextXAlignment.Center
	end

	local choice: string? = nil
	local buttons: { { b: TextButton, s: UIStroke, id: string } } = {}
	local labels = if result == "win" then opts.win else opts.lose
	for i, item in labels do
		local x = 0.5 + (i - (#labels + 1) / 2) * 0.22
		local b, s = Stage.button(scene, item[1], UDim2.fromScale(x, 0.62), UDim2.fromScale(0.2, 0.07), 21)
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
	return result :: string, choice :: string
end

---------------------------------------------------------------------------
-- The game: tutorial, then the main menu
---------------------------------------------------------------------------

local function saveAttributes()
	-- Client-side only, like the rest of the selection. Nothing is saved.
	player:SetAttribute("Evolved", evolved)
	player:SetAttribute("Customization", HttpService:JSONEncode({
		race = race.Id,
		evolved = evolved,
		look = look,
		appearance = Character.describe(look, race.Id),
	}))
end

-- Wins as an unevolved Hollow count toward its evolution trial.
local function countWin(enemy: any)
	local source = enemy.Source or enemy
	if form and not evolved and source ~= Evolution.Boss and source ~= CombatConfig.Mastery.Trial then
		Session.wildWins += 1
	end
end

local function rewardLines(amount: number, bonusXp: number?, hideProgress: boolean?): { string }
	Session.shards += amount
	local lines = { string.format("+%d SOUL SHARDS  (%d)", amount, Session.shards) }
	local L = CombatConfig.Levels
	local gained = L.XpPerWin + (bonusXp or 0)
	Session.xp += gained
	local before = Session.level
	while Session.xp >= L.XpPerLevel and Session.level < L.Max do
		Session.xp -= L.XpPerLevel
		Session.level += 1
	end
	if Session.level > before then
		table.insert(lines, string.format("+%d XP. LEVEL UP: %d", gained, Session.level))
	else
		table.insert(lines, string.format("+%d XP  (LEVEL %d, %d/%d)", gained, Session.level, Session.xp, L.XpPerLevel))
	end
	if form and not evolved and not hideProgress then
		local need = Evolution.WinsNeeded
		table.insert(lines, if Session.wildWins >= need then "THE ALPHA CAN SMELL YOU NOW" else string.format("HOLLOWS DEVOURED %d/%d", Session.wildWins, need))
	end
	return lines
end

local function fight(enemy: any, title: string, reward: number, win: { { string } }, lose: { { string } }, tutorial: boolean?, bonusXp: number?): (string, string)
	return runEncounter(enemy, {
		title = title,
		tutorial = tutorial,
		win = win,
		lose = lose,
		onResult = function(result)
			if result ~= "win" then
				return {}
			end
			countWin(enemy)
			return rewardLines(reward, bonusXp, (enemy.Source or enemy) == Evolution.Boss)
		end,
	})
end

local function playTraining()
	while true do
		local _, choice = fight(Modes.training(), "TRAINING", CombatConfig.Modes.Training.Reward, { { "AGAIN", "again" }, { "MENU", "menu" } }, { { "AGAIN", "again" }, { "MENU", "menu" } })
		if choice ~= "again" then
			return
		end
	end
end

local function playArena()
	local streak = 0
	while true do
		local result, choice = fight(Modes.arena(streak), "ARENA", Modes.arenaReward(streak), { { "NEXT BOUT", "next" }, { "LEAVE", "menu" } }, { { "MENU", "menu" } })
		if result == "win" then
			streak += 1
			Session.arenaBest = math.max(Session.arenaBest, streak)
		end
		if choice ~= "next" then
			return
		end
	end
end

local function playTower()
	while Session.towerFloor <= CombatConfig.Modes.Tower.Floors do
		local floor = Session.towerFloor
		local result, choice = fight(Modes.tower(floor), "THE TOWER", Modes.towerReward(floor), { { "NEXT FLOOR", "next" }, { "MENU", "menu" } }, { { "RETRY", "next" }, { "MENU", "menu" } }, nil, floor)
		if result == "win" then
			Session.towerFloor = floor + 1
		end
		if choice ~= "next" or Session.towerFloor > CombatConfig.Modes.Tower.Floors then
			return
		end
	end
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
		local keep = look
		look = Character.sanitize(result.look, race.Id)
		look.form, look.clan, look.release = keep.form, keep.clan, keep.release
	elseif not ok then
		warn("[HollowCombat] evolution customizer failed:", result)
	end
	evolved = true
	Session.evolved = true
	raceRules = CombatConfig.Races[rulesId()]
	saveAttributes()
end

local function playEvolution()
	local result = fight(Evolution.Boss, "EVOLUTION TRIAL", CombatConfig.Modes.TrialReward, { { "CONTINUE", "evolve" } }, { { "MENU", "menu" } })
	if result == "win" then
		evolve()
	end
end

local function rollSigil(): any
	local total = 0
	for _, sg in CombatConfig.Mastery.Sigils do
		total += sg.Weight
	end
	local r = math.random() * total
	for _, sg in CombatConfig.Mastery.Sigils do
		r -= sg.Weight
		if r < 0 then
			return sg
		end
	end
	return CombatConfig.Mastery.Sigils[1]
end

local function playMasteryTrial()
	local result = fight(CombatConfig.Mastery.Trial, "MASTERY TRIAL", CombatConfig.Modes.TrialReward, { { "CONTINUE", "menu" } }, { { "MENU", "menu" } })
	if result == "win" then
		Session.masteryUnlocked = true
		if race.Id == "Quincy" and not Session.sigil then
			Session.sigil = rollSigil().Id
		end
		local key = masteryKey()
		local m = key and (CombatConfig.Mastery.Forms :: any)[key]
		if m then
			local sigil = sigilById(Session.sigil)
			Menu.dialogue({
				"YOU'VE EARNED IT.",
				"YOUR THIRD FORM: " .. m.Title .. ".",
				if race.Id == "Quincy" and sigil then "THE STARS CHOSE YOUR SIGIL: " .. sigil.Name .. "." else m.Text .. ".",
				"USE IT WHEN YOUR GAUGE IS FULL. IT COSTS " .. m.Sp .. " SP.",
			})
		end
	end
end

local function playTutorial()
	local t = CombatConfig.Tutorial
	Menu.dialogue(t.Intro)
	while true do
		local result = runEncounter(Modes.tutorial(), {
			title = "TUTORIAL",
			tutorial = true,
			win = { { "CONTINUE", "done" } },
			lose = { { "TRY AGAIN", "retry" } },
			onResult = function(r)
				if r == "win" then
					return rewardLines(t.Reward)
				end
				return { "KAZEA: GET UP. AGAIN." }
			end,
		})
		if result == "win" then
			break
		end
	end
	Menu.dialogue(t.Outro)
	Session.tutorialDone = true
end

-- What the menu needs to draw and do.
local ctx = {
	race = function()
		return race
	end,
	look = function()
		return look
	end,
	form = function()
		return form
	end,
	evolved = function()
		return evolved
	end,
	masteryKey = masteryKey,
	sigil = function()
		return sigilById(Session.sigil)
	end,
	rollSigil = function()
		Session.sigil = rollSigil().Id
		return sigilById(Session.sigil)
	end,
	saveAttributes = saveAttributes,
}

-- Any error closes the screen so the player is never stuck.
task.spawn(function()
	local ok, err = pcall(function()
		if not Session.tutorialDone then
			playTutorial()
		end
		while true do
			local choice = Menu.run(ctx)
			if choice == "training" then
				playTraining()
			elseif choice == "arena" then
				playArena()
			elseif choice == "tower" then
				playTower()
			elseif choice == "evolution" then
				playEvolution()
			elseif choice == "mastery" then
				playMasteryTrial()
			end
		end
	end)
	if not ok then
		warn("[HollowCombat] closing after an error:", err)
		for _, name in { "HollowCombat", "HollowMenu", "HollowEvolve" } do
			local gui = player.PlayerGui:FindFirstChild(name)
			if gui then
				gui:Destroy()
			end
		end
		setCoreGui(true)
	end
end)
