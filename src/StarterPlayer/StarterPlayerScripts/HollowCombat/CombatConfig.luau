--!strict
-- Hollow Pixel: turn-based combat data (prototype).
-- Numbers, names and the boss pattern live here; CombatEngine applies them.

local CombatConfig = {}

-- Start the first encounter automatically when the intro finishes.
CombatConfig.AutoStartAfterIntro = true

CombatConfig.EncounterTitle = "FIRST ENCOUNTER"

CombatConfig.Player = {
	MaxHp = 120,
	MaxSp = 60,
	StartSp = 30,
	GaugeMax = 100,
	GaugeOnHit = 15, -- dealing a hit (even a blocked one)
	GaugeOnHurt = 12, -- taking damage
	GaugeOnGuard = 10,
	SpOnGuard = 12,
	SpRegen = 4, -- every turn
	ReleasedTurns = 3,
	ReleasedMultiplier = 1.5,
}

-- Player actions. Damage is {min, max}.
CombatConfig.Actions = {
	Strike = { Name = "STRIKE", Damage = { 10, 14 }, Sp = 0 },
	Guard = { Name = "GUARD", Sp = 0, DamageTaken = 0.5 },
	SpeedStep = { Name = "SPEED STEP", Sp = 10, Counter = { 8, 12 } },
	Release = { Name = "RELEASE", Sp = 0 }, -- needs a full gauge
}

-- Each race has its own skill and its own flavour of Release.
CombatConfig.Races = {
	Shinigami = {
		Skill = { Name = "SPIRIT SLASH", Damage = { 18, 24 }, Sp = 15 },
		ReleaseName = "RELEASE",
		Finisher = { Name = "CRESCENT WAVE", Damage = { 44, 52 } },
		-- Look while released: a different sprite and/or colour overrides.
		ReleasedSprite = "ReaperReleased",
		ReleasedColors = {},
	},
	Hollow = {
		Skill = { Name = "RAVAGE", Damage = { 14, 18 }, Sp = 15, Heal = 10 },
		-- Release turns the Hollow into its evolved arrancar form.
		ReleaseName = "EVOLVE",
		Finisher = { Name = "CRIMSON ROAR", Damage = { 40, 48 }, Heal = 15 },
		ReleasedSprite = "Arrancar",
		ReleasedColors = {},
	},
	Quincy = {
		Skill = { Name = "LIGHT ARROW", Damage = { 18, 24 }, Sp = 15, Pierce = 0.35 },
		ReleaseName = "ASCEND",
		Finisher = { Name = "STAR VOLLEY", Damage = { 46, 54 } },
		ReleasedSprite = nil,
		ReleasedColors = { W = Color3.fromRGB(220, 240, 255), E = Color3.fromRGB(170, 230, 255), A = Color3.fromRGB(255, 255, 255), h = Color3.fromRGB(230, 240, 255) },
	},
}

-- THE SOVEREIGN. While his guard holds, ordinary attacks do nothing;
-- released attacks get half through; a finisher breaks it for good.
CombatConfig.Boss = {
	Name = "THE SOVEREIGN",
	MaxHp = 260,
	GuardedMultiplier = 0, -- ordinary attacks while guarded
	ReleasedThroughGuard = 0.5, -- released attacks while guarded
	-- Moves the boss can use. Intent text is shown a turn ahead so the
	-- player can answer it (Speed Step dodges anything with Damage).
	Moves = {
		Edge = { Intent = "RAISES HIS PALE BLADE", Name = "PALE EDGE", Damage = { 12, 16 } },
		Gather = { Intent = "GATHERS LIGHT", Name = "GATHER LIGHT", Charge = true },
		Judgement = { Intent = "LIGHT GATHERS TO A POINT", Name = "JUDGEMENT", Damage = { 30, 36 } },
		Sweep = { Intent = "TURNS HIS BLADE WIDE", Name = "WIDE ARC", Damage = { 18, 22 } },
		Observe = { Intent = "WATCHES YOU", Name = "WATCH", },
	},
	PatternGuarded = { "Observe", "Edge", "Edge", "Gather", "Judgement" },
	PatternBroken = { "Edge", "Sweep", "Gather", "Judgement", "Sweep" },
}

return CombatConfig
