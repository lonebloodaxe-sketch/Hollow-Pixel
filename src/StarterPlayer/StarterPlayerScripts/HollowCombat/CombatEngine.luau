--!strict
-- Hollow Pixel: turn-based combat rules (prototype).
-- Pure Luau with no Roblox APIs so it can be unit-tested outside Studio.
-- The UI asks for available actions, calls act(), and plays back the
-- returned events in order.
--
-- Turn: the player acts, then the boss performs the move it telegraphed
-- last turn, then SP regenerates, the release timer ticks, and the boss
-- picks (and telegraphs) its next move.

local Engine = {}
Engine.__index = Engine

export type Event = {
	kind: string, -- "say" | "damage" | "heal" | "blocked" | "dodge" | "release" | "guardBroken" | "releaseEnd" | "charge" | "win" | "lose"
	target: string?, -- "player" | "boss"
	amount: number?,
	text: string?,
}

export type ActionInfo = {
	id: string, -- "Strike" | "Skill" | "Guard" | "SpeedStep" | "Release" | "Finisher"
	name: string,
	enabled: boolean,
	reason: string?,
	sp: number,
}

type Fighter = { hp: number, maxHp: number }

export type State = typeof(setmetatable(
	{} :: {
		config: any,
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

function Engine.new(config: any, raceId: string, rng: (number, number) -> number): State
	local race = config.Races[raceId] or config.Races.Shinigami
	local p = config.Player
	local self = setmetatable({
		config = config,
		raceId = if config.Races[raceId] then raceId else "Shinigami",
		race = race,
		rng = rng,
		player = { hp = p.MaxHp, maxHp = p.MaxHp, sp = p.StartSp, maxSp = p.MaxSp, gauge = 0, releasedTurns = 0 },
		boss = { hp = config.Boss.MaxHp, maxHp = config.Boss.MaxHp, guarded = true, charged = false, patternIndex = 1, nextMove = config.Boss.PatternGuarded[1] },
		turn = 1,
		over = nil :: string?,
	}, Engine)
	return self
end

function Engine.isReleased(self: State): boolean
	return self.player.releasedTurns > 0
end

function Engine.intent(self: State): string
	return self.config.Boss.Moves[self.boss.nextMove].Intent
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
		add("Finisher", self.race.Finisher.Name, 0, true, nil)
	else
		local full = p.gauge >= cfg.Player.GaugeMax
		add("Release", self.race.ReleaseName, 0, full, if full then nil else "GAUGE NOT FULL")
	end
	return list
end

local function roll(self: State, range: { number }): number
	return self.rng(range[1], range[2])
end

local function addGauge(self: State, amount: number)
	if self:isReleased() then
		return
	end
	local p = self.player
	p.gauge = math.min(self.config.Player.GaugeMax, p.gauge + amount)
end

-- Damage from the player to the boss, applying release and guard rules.
local function hitBoss(self: State, events: { Event }, base: number, opts: { finisher: boolean?, pierce: number? })
	local cfg = self.config
	local released = self:isReleased()
	local amount = base * (if released then cfg.Player.ReleasedMultiplier else 1)
	local boss = self.boss

	if boss.guarded and not opts.finisher then
		local through = if released then cfg.Boss.ReleasedThroughGuard else cfg.Boss.GuardedMultiplier
		through = math.max(through, opts.pierce or 0)
		amount *= through
	end
	amount = math.floor(amount + 0.5)

	if amount <= 0 then
		table.insert(events, { kind = "blocked", target = "boss", amount = 0, text = "HE DOESN'T EVEN FLINCH" })
	else
		boss.hp = math.max(0, boss.hp - amount)
		table.insert(events, { kind = "damage", target = "boss", amount = amount })
	end

	if opts.finisher and boss.guarded then
		boss.guarded = false
		boss.patternIndex = 0
		table.insert(events, { kind = "guardBroken", target = "boss", text = "HIS GUARD SHATTERS" })
	end
	addGauge(self, cfg.Player.GaugeOnHit)
end

local function healPlayer(self: State, events: { Event }, amount: number)
	local p = self.player
	local before = p.hp
	p.hp = math.min(p.maxHp, p.hp + amount)
	if p.hp > before then
		table.insert(events, { kind = "heal", target = "player", amount = p.hp - before })
	end
end

local function checkOver(self: State, events: { Event }): boolean
	if self.boss.hp <= 0 then
		self.over = "win"
		table.insert(events, { kind = "win", text = self.config.Boss.Name .. " RETREATS" })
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
	local pattern = if boss.guarded then self.config.Boss.PatternGuarded else self.config.Boss.PatternBroken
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
	elseif actionId == "Release" then
		p.gauge = 0
		p.releasedTurns = cfg.Player.ReleasedTurns
		table.insert(events, { kind = "release", target = "player", text = self.race.ReleaseName })
	elseif actionId == "Finisher" then
		local fin = self.race.Finisher
		hitBoss(self, events, roll(self, fin.Damage), { finisher = true })
		if fin.Heal then
			healPlayer(self, events, fin.Heal)
		end
		endReleaseNow = true
	end

	if checkOver(self, events) then
		return events
	end

	-- The boss answers with the move it telegraphed.
	local move = cfg.Boss.Moves[self.boss.nextMove]
	if move.Damage then
		if stepping then
			table.insert(events, { kind = "dodge", target = "player", text = "YOU VANISH. " .. move.Name .. " CUTS ONLY RAIN" })
			hitBoss(self, events, roll(self, cfg.Actions.SpeedStep.Counter), {})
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
		table.insert(events, { kind = "say", text = cfg.Boss.Name .. " " .. self:intent() })
		if stepping then
			table.insert(events, { kind = "say", text = "NOTHING TO DODGE" })
		end
	end

	if checkOver(self, events) then
		return events
	end

	-- End of turn.
	p.sp = math.min(p.maxSp, p.sp + cfg.Player.SpRegen)
	if endReleaseNow then
		p.releasedTurns = 0
		table.insert(events, { kind = "releaseEnd", target = "player" })
	elseif p.releasedTurns > 0 and actionId ~= "Release" then
		p.releasedTurns -= 1
		if p.releasedTurns == 0 then
			table.insert(events, { kind = "releaseEnd", target = "player" })
		end
	end
	pickNextMove(self)
	self.turn += 1
	return events
end

return Engine
