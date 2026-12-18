--!strict
-- Hollow Pixel: this play session's progress, shared by the intro, the
-- menu and combat (every LocalScript on the client gets the same table).
-- Client-side only and NOT saved: it resets when the player leaves. A
-- real version would keep this on the server in a DataStore.

local Config = require(script.Parent:WaitForChild("Config"))

local Session = {
	shards = 0, -- currency, earned in fights, spent in the Shop
	level = 1,
	xp = 0, -- toward the next level
	clanRerolls = Config.Lineage.FreeRerolls,
	releaseRerolls = Config.Lineage.FreeRerolls,
	wildWins = 0, -- wins as a Hollow beast (toward the evolution trial)
	evolved = false, -- a Hollow that beat its trial
	towerFloor = 1, -- next floor to climb (1-100)
	arenaBest = 0, -- best arena streak
	charms = {} :: { [string]: number }, -- shop charm id -> count
	tutorialDone = false,
	masteryUnlocked = false, -- won the MASTERY TRIAL
	sigil = nil :: string?, -- Quincy: rolled sigil Id
	sigilRerolls = 0,
}

return Session
