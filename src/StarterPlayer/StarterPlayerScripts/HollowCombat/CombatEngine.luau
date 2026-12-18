--!strict
-- Hollow Pixel: turn-based combat rules (prototype).
-- Pure Luau with no Roblox APIs so it can be unit-tested outside Studio.
-- The UI asks for available actions, calls act(), and plays back the
-- returned events in order.
--
-- Turn: the player acts, then the enemy performs the move it telegraphed
-- last turn, then SP regenerates, the release timer ticks, and the enemy
-- picks (and telegraphs) its next move. The enemy ("boss" in the state)
-- is any entry shaped like CombatConfig.Boss or CombatConfig.Hollows[i].
-- An enemy with PatternGuarded starts behind a guard; others do not.

local Engine = {}
Engine.__index = Engine

export type Event = {
	kind: string, -- "say" | "damage" | "heal" | "blocked" | "dodge" | "release" | "guardBroken" | "releaseEnd" | "charge" | "win" | "lose"
	target: string?, -- "player" | "boss"
	amount: number?,
	text: string?,
	crit: boolean?,
	mastery: boolean?,
}

-- Stat bonus (a Hollow beast form's). See Config.HollowForms.
export type Bonus = {
	Hp: number?,
	Sp: number?,
	SpRegen: number?,
	Power: number?,
	Crit: number?,
	Evade: number?,
	Drain: number?,
}

-- A release form: the rolled weapon release (2nd form) or a mastery
-- (3rd form). Name is the menu action; Finisher replaces the race's.
export type Form = {
	Name: string,
	Multiplier: number,
	Turns: number,
	Finisher: { Name: string, Damage: { number }, Heal: number? },
	Sp: number?, -- mastery: SP cost on top of a full gauge
	Bonus: Bonus?, -- mastery: extra bonus while it lasts
}

export type Options = {
	enemy: any?, -- defaults to config.Boss
	bonus: Bonus?,
	release: Form?, -- defaults to the race's Release
	mastery: Form?, -- unlocked 3rd form, if any
}

export type ActionInfo = {
	id: string, -- "Strike" | "Skill" | "Guard" | "SpeedStep" | "Release" | "Mastery" | "Finisher"
	name: string,
	enabled: boolean,
	reason: string?,
	sp: number,
}

type Fighter = { hp: number, maxHp: number }

export type State = typeof(setmetatable(
	{} :: {
		config: any,
		enemy: any,
		bonus: Bonus,
		baseBonus: Bonus,
		release: Form,
		mastery: Form?,
		active: Form?, -- the form in use while released
		raceId: string,
		race: any,
		rng: (number, number) -> number,
		player: { hp: number, maxHp: number, sp: number, maxSp: number, gauge: number, releasedTurns: number },
		boss: { hp: number, maxHp: number, guarded: boolean, charged: boolean, patternIndex: number, nextMove: string },
		turn: number,
		over: string?,
	},
	Engine
))

local function patternOf(enemy: any, guarded: boolean): { string }
	if guarded and enemy.PatternGuarded then
		return enemy.PatternGuarded
	end
	return enemy.PatternBroken or enemy.Pattern
end

function Engine.new(config: any, raceId: string, rng: (number, number) -> number, options: Options?): State
	local race = config.Races[raceId] or config.Races.Shinigami
	local p = config.Player
	local enemy = (options and options.enemy) or config.Boss
	local bonus: Bonus = (options and options.bonus) or {}
	local release: Form = (options and options.release) or {
		Name = race.ReleaseName,
		Multiplier = p.ReleasedMultiplier,
		Turns = p.ReleasedTurns,
		Finisher = race.Finisher,
	}
	local maxHp = p.MaxHp + (bonus.Hp or 0)
	local maxSp = p.MaxSp + (bonus.Sp or 0)
	local guarded = enemy.PatternGuarded ~= nil
	local self = setmetatable({
		config = config,
		enemy = enemy,
		bonus = bonus,
		baseBonus = bonus,
		release = release,
		mastery = options and options.mastery,
		active = nil :: Form?,
		raceId = if config.Races[raceId] then raceId else "Shinigami",
		race = race,
		rng = rng,
		player = { hp = maxHp, maxHp = maxHp, sp = p.StartSp, maxSp = maxSp, gauge = 0, releasedTurns = 0 },
		boss = { hp = enemy.MaxHp, maxHp = enemy.MaxHp, guarded = guarded, charged = false, patternIndex = 1, nextMove = patternOf(enemy, guarded)[1] },
		turn = 1,
		over = nil :: string?,
	}, Engine)
	return self
end

function Engine.isReleased(self: State): boolean
	return self.player.releasedTurns > 0
end

function Engine.intent(self: State): string
	return self.enemy.Moves[self.boss.nextMove].Intent
end

function Engine.actions(self: State): { ActionInfo }
	local cfg = self.config
	local p = self.player
	local list: { ActionInfo } = {}

	local function add(id: string, name: string, sp: number, enabled: boolean, reason: string?)
		table.insert(list, { id = id, name = name, sp = sp, enabled = enabled and p.sp >= sp, reason = if p.sp < sp then "NOT ENOUGH SP" else reason })
	end

	add("Strike", cfg.Actions.Strike.Name, 0, true, nil)
	add("Skill", self.race.Skill.Name, self.race.Skill.Sp, true, nil)
	add("SpeedStep", cfg.Actions.SpeedStep.Name, cfg.Actions.SpeedStep.Sp, true, nil)
	add("Guard", cfg.Actions.Guard.Name, 0, true, nil)
	if self:isReleased() then
		local active = self.active or self.release
		add("Finisher", active.Finisher.Name, 0, true, nil)
	else
		local full = p.gauge >= cfg.Player.GaugeMax
		add("Release", self.release.Name, 0, full, if full then nil else "GAUGE NOT FULL")
		local mastery = self.mastery
		if mastery then
			add("Mastery", mastery.Name, mastery.Sp or 0, full, if full then nil else "GAUGE NOT FULL")
		end
	end
	return list
end

local function mergeBonus(a: Bonus, b: Bonus): Bonus
	local out = table.clone(a) :: any
	for k, v in b :: any do
		out[k] = (out[k] or 0) + v
	end
	return out
end

local function roll(self: State, range: { number }): number
	return self.rng(range[1], range[2])
end

-- True with probability chance (0-1).
local function chance(self: State, p: number?): boolean
	return p ~= nil and p > 0 and self.rng(1, 100) <= math.floor(p * 100 + 0.5)
end

local function addGauge(self: State, amount: number)
	if self:isReleased() then
		return
	end
	local p = self.player
	p.gauge = math.min(self.config.Player.GaugeMax, p.gauge + amount)
end

local function healPlayer(self: State, events: { Event }, amount: number)
	local p = self.player
	local before = p.hp
	p.hp = math.min(p.maxHp, p.hp + amount)
	if p.hp > before then
		table.insert(events, { kind = "heal", target = "player", amount = p.hp - before })
	end
end

-- Damage from the player to the boss, applying release and guard rules.
local function hitBoss(self: State, events: { Event }, base: number, opts: { finisher: boolean?, pierce: number? })
	local cfg = self.config
	local released = self:isReleased()
	local active = self.active or self.release
	local amount = base * (if released then active.Multiplier else 1) * (1 + (self.bonus.Power or 0))
	local boss = self.boss
	local crit = chance(self, self.bonus.Crit)
	if crit then
		amount *= cfg.CritMultiplier or 1.5
	end

	if boss.guarded and not opts.finisher then
		local through = if released then self.enemy.ReleasedThroughGuard else self.enemy.GuardedMultiplier
		through = math.max(through, opts.pierce or 0)
		amount *= through
	end
	amount = math.floor(amount + 0.5)

	if amount <= 0 then
		table.insert(events, { kind = "blocked", target = "boss", amount = 0, text = "HE DOESN'T EVEN FLINCH" })
	else
		boss.hp = math.max(0, boss.hp - amount)
		table.insert(events, { kind = "damage", target = "boss", amount = amount, crit = crit or nil })
		local drained = math.floor(amount * (self.bonus.Drain or 0))
		if drained > 0 then
			healPlayer(self, events, drained)
		end
	end

	if opts.finisher and boss.guarded then
		boss.guarded = false
		boss.patternIndex = 0
		table.insert(events, { kind = "guardBroken", target = "boss", text = "HIS GUARD SHATTERS" })
	end
	addGauge(self, cfg.Player.GaugeOnHit)
end

local function checkOver(self: State, events: { Event }): boolean
	if self.boss.hp <= 0 then
		self.over = "win"
		table.insert(events, { kind = "win", text = self.enemy.DefeatText or (self.enemy.Name .. " FALLS") })
		return true
	elseif self.player.hp <= 0 then
		self.over = "lose"
		table.insert(events, { kind = "lose", text = "YOU FALL IN THE RAIN" })
		return true
	end
	return false
end

local function pickNextMove(self: State)
	local boss = self.boss
	local pattern = patternOf(self.enemy, boss.guarded)
	boss.patternIndex = (boss.patternIndex % #pattern) + 1
	boss.nextMove = pattern[boss.patternIndex]
end

function Engine.act(self: State, actionId: string): { Event }
	local events: { Event } = {}
	if self.over then
		return events
	end
	local cfg = self.config
	local p = self.player

	local info: ActionInfo? = nil
	for _, a in self:actions() do
		if a.id == actionId then
			info = a
		end
	end
	if info == nil or not info.enabled then
		table.insert(events, { kind = "say", text = if info and info.reason then info.reason else "YOU CAN'T DO THAT" })
		return events
	end
	p.sp -= info.sp

	local guarding = false
	local stepping = false
	local endReleaseNow = false

	table.insert(events, { kind = "say", text = info.name })

	if actionId == "Strike" then
		hitBoss(self, events, roll(self, cfg.Actions.Strike.Damage), {})
	elseif actionId == "Skill" then
		local skill = self.race.Skill
		hitBoss(self, events, roll(self, skill.Damage), { pierce = skill.Pierce })
		if skill.Heal then
			healPlayer(self, events, skill.Heal)
		end
	elseif actionId == "Guard" then
		guarding = true
		p.sp = math.min(p.maxSp, p.sp + cfg.Player.SpOnGuard)
		addGauge(self, cfg.Player.GaugeOnGuard)
	elseif actionId == "SpeedStep" then
		stepping = true
	elseif actionId == "Release" or actionId == "Mastery" then
		local form = if actionId == "Mastery" then self.mastery :: Form else self.release
		p.gauge = 0
		p.releasedTurns = form.Turns
		self.active = form
		if form.Bonus then
			self.bonus = mergeBonus(self.baseBonus, form.Bonus)
		end
		table.insert(events, { kind = "release", target = "player", text = form.Name, mastery = actionId == "Mastery" or nil })
	elseif actionId == "Finisher" then
		local fin = (self.active or self.release).Finisher
		hitBoss(self, events, roll(self, fin.Damage), { finisher = true })
		if fin.Heal then
			healPlayer(self, events, fin.Heal)
		end
		endReleaseNow = true
	end

	if checkOver(self, events) then
		return events
	end

	-- The enemy answers with the move it telegraphed.
	local move = self.enemy.Moves[self.boss.nextMove]
	if move.Damage then
		if stepping then
			table.insert(events, { kind = "dodge", target = "player", text = "YOU VANISH. " .. move.Name .. " CUTS ONLY RAIN" })
			hitBoss(self, events, roll(self, cfg.Actions.SpeedStep.Counter), {})
		elseif chance(self, self.bonus.Evade) then
			self.boss.charged = false
			table.insert(events, { kind = "dodge", target = "player", text = "YOU SLIP PAST " .. move.Name })
		else
			local amount = roll(self, move.Damage)
			if self.boss.charged then
				amount = math.floor(amount * 1.25 + 0.5)
				self.boss.charged = false
			end
			if guarding then
				amount = math.floor(amount * cfg.Actions.Guard.DamageTaken + 0.5)
			end
			p.hp = math.max(0, p.hp - amount)
			table.insert(events, { kind = "damage", target = "player", amount = amount, text = move.Name })
			addGauge(self, cfg.Player.GaugeOnHurt)
		end
	elseif move.Charge then
		self.boss.charged = true
		table.insert(events, { kind = "charge", target = "boss", text = move.Name })
		if stepping then
			table.insert(events, { kind = "say", text = "NOTHING TO DODGE" })
		end
	else
		table.insert(events, { kind = "say", text = self.enemy.Name .. " " .. self:intent() })
		if stepping then
			table.insert(events, { kind = "say", text = "NOTHING TO DODGE" })
		end
	end

	if checkOver(self, events) then
		return events
	end

	-- End of turn.
	p.sp = math.min(p.maxSp, p.sp + cfg.Player.SpRegen + (self.bonus.SpRegen or 0))
	local ended = false
	if endReleaseNow then
		p.releasedTurns = 0
		ended = true
	elseif p.releasedTurns > 0 and actionId ~= "Release" and actionId ~= "Mastery" then
		p.releasedTurns -= 1
		ended = p.releasedTurns == 0
	end
	if ended then
		self.active = nil
		self.bonus = self.baseBonus
		table.insert(events, { kind = "releaseEnd", target = "player" })
	end
	pickNextMove(self)
	self.turn += 1
	return events
end

return Engine
