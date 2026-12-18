--!strict
-- Hollow Pixel: enemies for each menu mode (training, arena, tower,
-- tutorial). Returns scaled copies of CombatConfig enemies; the originals
-- are never changed.

local ReplicatedFirst = game:GetService("ReplicatedFirst")

local CombatConfig = require(script.Parent:WaitForChild("CombatConfig"))
local Config = require(ReplicatedFirst:WaitForChild("HollowIntro"):WaitForChild("Config"))

local M = CombatConfig.Modes

local Modes = {}

-- A copy of an enemy with HP and damage multiplied. title is shown in
-- place of the name when given (e.g. "FLOOR 12: GRAVE WOLF").
function Modes.scale(def: any, hp: number, damage: number, title: string?): any
	local e = table.clone(def)
	e.MaxHp = math.max(1, math.floor(def.MaxHp * hp + 0.5))
	e.Moves = {}
	for key, move in def.Moves do
		local m = table.clone(move)
		if move.Damage then
			m.Damage = {
				math.max(1, math.floor(move.Damage[1] * damage + 0.5)),
				math.max(1, math.floor(move.Damage[2] * damage + 0.5)),
			}
		end
		e.Moves[key] = m
	end
	if title then
		e.Name = title
	end
	e.Source = def -- the unscaled entry (to tell bosses apart)
	return e
end

-- Wild Hollows that have art (the rest wait for theirs).
function Modes.drawnHollows(): { any }
	local list = {}
	for _, h in CombatConfig.Hollows do
		local id = (Config.Images :: any)[h.Image]
		if id and id ~= "" then
			table.insert(list, h)
		end
	end
	return list
end

function Modes.hollowById(id: string): any?
	for _, h in CombatConfig.Hollows do
		if h.Id == id then
			return h
		end
	end
	return nil
end

local function randomHollow(): any
	local pool = Modes.drawnHollows()
	return pool[math.random(1, #pool)]
end

function Modes.training(): any
	local s = M.Training.Strength
	return Modes.scale(randomHollow(), s, s)
end

-- streak: wins so far in this arena run.
function Modes.arena(streak: number): any
	local s = 1 + streak * M.Arena.StrengthPerWin
	local h = randomHollow()
	return Modes.scale(h, s, s, string.format("BOUT %d: %s", streak + 1, h.Name))
end

function Modes.arenaReward(streak: number): number
	return M.Arena.Reward + M.Arena.RewardPerStreak * streak
end

-- Floor 1-100. Every BossEvery floors THE HOLLOW ALPHA; the last floor is
-- THE SOVEREIGN.
function Modes.tower(floor: number): any
	local t = M.Tower
	local hp = 1 + t.HpPerFloor * (floor - 1)
	local damage = 1 + t.DamagePerFloor * (floor - 1)
	local def
	if floor >= t.Floors then
		def = CombatConfig.Boss
	elseif floor % t.BossEvery == 0 then
		def = CombatConfig.Evolution.Boss
		hp *= t.BossHp
	else
		def = randomHollow()
	end
	return Modes.scale(def, hp, damage, string.format("FLOOR %d: %s", floor, def.Name))
end

function Modes.towerReward(floor: number): number
	return M.Tower.Reward + M.Tower.RewardPerFloor * floor
end

function Modes.tutorial(): any
	local t = CombatConfig.Tutorial
	local def = Modes.hollowById(t.Enemy) or randomHollow()
	return Modes.scale(def, t.Strength, t.Strength)
end

return Modes
