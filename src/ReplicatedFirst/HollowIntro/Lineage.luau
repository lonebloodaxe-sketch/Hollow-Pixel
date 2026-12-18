--!strict
-- Hollow Pixel: clan lineage and weapon release rolls (Config.Lineage).
-- Pure data helpers, shared by customization, the menu and combat.

local Config = require(script.Parent:WaitForChild("Config"))

local L = Config.Lineage

local Lineage = {}

export type Kind = "clan" | "release"

function Lineage.list(kind: Kind): { any }
	return if kind == "clan" then L.Clans else L.Releases
end

function Lineage.find(kind: Kind, id: any): any?
	for _, entry in Lineage.list(kind) do
		if entry.Id == id then
			return entry
		end
	end
	return nil
end

-- A weighted random pick. random(): number in [0, 1).
function Lineage.roll(kind: Kind, random: () -> number): any
	local list = Lineage.list(kind)
	local total = 0
	for _, entry in list do
		total += entry.Weight
	end
	local r = random() * total
	for _, entry in list do
		r -= entry.Weight
		if r < 0 then
			return entry
		end
	end
	return list[#list]
end

function Lineage.rarity(entry: any): any
	return (L.Rarities :: any)[entry.Rarity] or L.Rarities.Common
end

-- Chance of each rarity, as whole percents (for the reroll screen).
function Lineage.odds(kind: Kind): { [string]: number }
	local total, by = 0, {}
	for _, entry in Lineage.list(kind) do
		total += entry.Weight
		by[entry.Rarity] = (by[entry.Rarity] or 0) + entry.Weight
	end
	for k, v in by do
		by[k] = math.floor(v / total * 100 + 0.5)
	end
	return by
end

function Lineage.releaseText(release: any): string
	return string.format("x%.1f FOR %d TURNS, %s %d-%d", release.Multiplier, release.Turns, release.Finisher.Name, release.Finisher.Damage[1], release.Finisher.Damage[2])
end

-- Adds bonus tables together (clan + Hollow form + shop charms).
function Lineage.mergeBonus(...: any): { [string]: number }
	local out: { [string]: number } = {}
	for i = 1, select("#", ...) do
		local b = select(i, ...)
		if type(b) == "table" then
			for k, v in b do
				out[k] = (out[k] or 0) + v
			end
		end
	end
	return out
end

return Lineage
