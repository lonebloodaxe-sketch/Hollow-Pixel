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

-- Each race has its own skill and its own flavour of Release. Released
-- characters glow in their race colour. A Hollow fights as its beast form
-- (Config.HollowForms, with that form's stat bonus); once it beats its
-- evolution boss it fights as an Arrancar (the Arrancar kit below) for good.
CombatConfig.Races = {
	Shinigami = {
		Skill = { Name = "SPIRIT SLASH", Damage = { 18, 24 }, Sp = 15 },
		ReleaseName = "RELEASE",
		Finisher = { Name = "CRESCENT WAVE", Damage = { 44, 52 } },
		-- Attack effects: "slash" plays at the target, "shot" flies to it.
		Fx = {
			Strike = { kind = "slash", image = "FxSlash" },
			Skill = { kind = "shot", image = "FxCrescent", size = 0.3 },
			Finisher = { kind = "shot", image = "FxCrescent", size = 0.6, count = 1 },
		},
	},
	Hollow = {
		Skill = { Name = "RAVAGE", Damage = { 14, 18 }, Sp = 15, Heal = 10 },
		ReleaseName = "FRENZY",
		Fx = {
			Strike = { kind = "slash", image = "FxClaw" },
			Skill = { kind = "slash", image = "FxClaw", size = 0.45 },
			Finisher = { kind = "shot", image = "FxCrescent", size = 0.55, count = 2 },
		},
		Finisher = { Name = "CRIMSON ROAR", Damage = { 40, 48 }, Heal = 15 },
	},
	-- An evolved Hollow.
	Arrancar = {
		Skill = { Name = "VOID LANCE", Damage = { 18, 24 }, Sp = 15, Pierce = 0.35, Heal = 5 },
		ReleaseName = "AWAKEN",
		Fx = {
			Strike = { kind = "slash", image = "FxSlash" },
			Skill = { kind = "shot", image = "FxCrescent", size = 0.26 },
			Finisher = { kind = "shot", image = "FxCrescent", size = 0.5, count = 3 },
		},
		Finisher = { Name = "HOLLOW FLARE", Damage = { 46, 54 } },
	},
	Quincy = {
		Skill = { Name = "LIGHT ARROW", Damage = { 18, 24 }, Sp = 15, Pierce = 0.35 },
		ReleaseName = "ASCEND",
		Fx = {
			Strike = { kind = "shot", image = "FxArrow", size = 0.2 },
			Skill = { kind = "shot", image = "FxArrow", size = 0.28 },
			Finisher = { kind = "shot", image = "FxArrow", size = 0.32, count = 5 },
		},
		Finisher = { Name = "STAR VOLLEY", Damage = { 46, 54 } },
	},
}

-- Crit hits (Hollow form bonus) deal this much more.
CombatConfig.CritMultiplier = 1.5

-- THE SOVEREIGN, the first encounter. While his guard holds, ordinary attacks do nothing;
-- released attacks get half through; a finisher breaks it for good.
CombatConfig.Boss = {
	Name = "THE SOVEREIGN",
	MaxHp = 260,
	-- The Sovereign's attacks fly at the player as pale-light blasts.
	Fx = { kind = "shot", image = "FxPaleBlade", size = 0.25 },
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
	DefeatText = "THE SOVEREIGN RETREATS",
}

-- A Hollow's evolution. After WinsNeeded wild Hollows are beaten (as a
-- beast, this session), the end card offers the EVOLUTION TRIAL against
-- Boss. Winning it evolves the Hollow into an Arrancar for good and opens
-- the human customizer. Progress is client-side and resets on rejoin.
CombatConfig.Evolution = {
	WinsNeeded = 5,
	Boss = {
		Id = "Alpha",
		Name = "THE HOLLOW ALPHA",
		-- Placeholder art until it has its own: an existing beast, tinted
		-- and drawn larger.
		Image = "HollowGorilla",
		Tint = Color3.fromRGB(255, 130, 140),
		Scale = 1.25,
		MaxHp = 260,
		Fx = { kind = "slash", image = "FxClaw", size = 0.38 },
		Moves = {
			Maul = { Intent = "BARES ITS MASKED JAWS", Name = "MAUL", Damage = { 12, 16 } },
			Devour = { Intent = "OPENS ITS VOID", Name = "DEVOUR", Charge = true },
			Rampage = { Intent = "TEARS UP THE GROUND", Name = "RAMPAGE", Damage = { 18, 22 } },
			Howl = { Intent = "HOWLS FOR THE HUNGER", Name = "HUNGER HOWL", Damage = { 26, 30 } },
		},
		Pattern = { "Maul", "Rampage", "Maul", "Devour", "Howl" },
		DefeatText = "THE ALPHA IS DEVOURED",
	},
}

-- Wild Hollows fought after the first encounter ("NEXT HOLLOW"). Image is
-- a key in the intro's Config.Images; a Hollow whose image is still "" is
-- left out of the rotation until its art exists. No guard: every hit lands.
-- Each turn a Hollow follows its Pattern: a light attack, a charge (its
-- next hit lands 25% harder) and a heavy attack it telegraphs a turn ahead.
type Move = { string | number }
local function hollow(id: string, name: string, hp: number, light: Move, heavy: Move, charge: { string }): any
	return {
		Id = id,
		Name = name,
		Image = "Hollow" .. id,
		MaxHp = hp,
		Fx = { kind = "slash", image = "FxClaw", size = 0.3 },
		Moves = {
			Light = { Intent = light[1], Name = light[2], Damage = { light[3], light[4] } },
			Heavy = { Intent = heavy[1], Name = heavy[2], Damage = { heavy[3], heavy[4] } },
			Charge = { Intent = charge[1], Name = charge[2], Charge = true },
		},
		Pattern = { "Light", "Light", "Charge", "Heavy" },
		DefeatText = name .. " DISSOLVES",
	}
end

CombatConfig.Hollows = {
	-- The four beast forms also roam wild.
	hollow("Scorpion", "STING SCORPION", 150, { "RAISES ITS CLAWS", "PINCER", 11, 15 }, { "ARCHES ITS TAIL", "VENOM STING", 24, 28 }, { "SKITTERS SIDEWAYS", "SKITTER" }),
	hollow("Gorilla", "BONE GORILLA", 200, { "POUNDS ITS CHEST", "HAMMER FIST", 13, 17 }, { "RAISES BOTH FISTS", "GROUND BREAKER", 26, 30 }, { "ROARS", "WAR ROAR" }),
	hollow("Serpent", "PALE SERPENT", 160, { "FLICKS ITS TONGUE", "FANG", 10, 14 }, { "COILS TIGHT", "CRUSHING COIL", 22, 26 }, { "SHEDS ITS SKIN", "SHED" }),
	hollow("Raven", "BLACK RAVEN", 130, { "CIRCLES ABOVE", "TALON DIVE", 12, 16 }, { "SPREADS ITS WINGS", "FEATHER STORM", 22, 26 }, { "VANISHES INTO SHADOW", "SHADOW" }),
	-- Wild only.
	hollow("Mantis", "BLADE MANTIS", 140, { "SWAYS ITS SCYTHES", "TWIN SCYTHE", 12, 16 }, { "CROSSES ITS BLADES", "SCYTHE FLURRY", 24, 28 }, { "GOES STILL", "PRAY" }),
	hollow("Spider", "HOLLOW WIDOW", 150, { "TWITCHES ITS LEGS", "BITE", 10, 14 }, { "SPINS A WIDE WEB", "WEB SNARE", 20, 24 }, { "WEAVES IN THE DARK", "WEAVE" }),
	hollow("Wolf", "GRAVE WOLF", 140, { "BARES ITS FANGS", "REND", 12, 16 }, { "HOWLS AT THE MOON", "PACK FRENZY", 22, 26 }, { "CIRCLES YOU", "STALK" }),
	hollow("Boar", "TUSK BOAR", 180, { "PAWS THE GROUND", "GORE", 12, 16 }, { "LOWERS ITS TUSKS", "STAMPEDE", 26, 30 }, { "SNORTS", "BRISTLE" }),
	hollow("Crab", "IRON CRAB", 190, { "CLACKS ITS CLAW", "CLAMP", 10, 14 }, { "HUNKERS DOWN", "SHELL CRUSH", 22, 26 }, { "HARDENS ITS SHELL", "HARDEN" }),
	hollow("Centipede", "HUNDRED-LEG", 150, { "RIPPLES ITS LEGS", "LASH", 11, 15 }, { "REARS UP HIGH", "COIL STRIKE", 23, 27 }, { "BURROWS", "BURROW" }),
	hollow("Owl", "HUSH OWL", 130, { "TURNS ITS HEAD", "SILENT TALON", 11, 15 }, { "FIXES ITS EYES ON YOU", "DREAD GAZE", 22, 26 }, { "FLUFFS ITS FEATHERS", "HUSH" }),
	hollow("Shark", "SAND SHARK", 170, { "CIRCLES BELOW", "BITE", 12, 16 }, { "SURGES UP", "BREACH", 26, 30 }, { "SMELLS BLOOD", "BLOOD SCENT" }),
	hollow("Toad", "BOG TOAD", 170, { "PUFFS ITS THROAT", "TONGUE WHIP", 10, 14 }, { "SQUATS LOW", "BODY SLAM", 24, 28 }, { "CROAKS", "SWELL" }),
	hollow("Moth", "ASH MOTH", 120, { "FLUTTERS", "DUST WING", 10, 14 }, { "GLOWS FAINTLY", "BLINDING SCALES", 20, 24 }, { "DRIFTS TO THE LIGHT", "DRIFT" }),
	hollow("Hyena", "GRIN HYENA", 140, { "CACKLES", "SNAP", 11, 15 }, { "LAUGHS AND LUNGES", "MAULING", 22, 26 }, { "LICKS ITS LIPS", "HUNGER" }),
	hollow("Bull", "HORN BULL", 190, { "SCRAPES A HOOF", "HORN HOOK", 12, 16 }, { "LOWERS ITS HORNS", "CHARGE", 28, 32 }, { "STEAMS", "FURY" }),
	hollow("Jelly", "DRIFT JELLY", 130, { "TRAILS ITS TENDRILS", "STING", 9, 13 }, { "PULSES", "SHOCK WAVE", 20, 24 }, { "GLOWS", "PULSE" }),
	hollow("Lizard", "SCALE LIZARD", 150, { "FLICKS ITS TAIL", "TAIL WHIP", 11, 15 }, { "OPENS ITS JAWS", "JAW SNAP", 22, 26 }, { "BASKS", "BASK" }),
	hollow("Golem", "MASK GOLEM", 230, { "GRINDS FORWARD", "STONE FIST", 12, 16 }, { "RAISES A BOULDER", "LANDSLIDE", 28, 32 }, { "GATHERS RUBBLE", "RUBBLE" }),
	hollow("Bat", "HOLLOW BAT", 120, { "SCREECHES", "BITE", 10, 14 }, { "DIVES FROM ABOVE", "SONIC SHRIEK", 20, 24 }, { "HANGS IN THE DARK", "ROOST" }),
}

-- Third forms ("MASTERY" page in the menu). Each race's top form, with
-- original names. Unlocks after the Tower reaches RequireFloor and the
-- MASTERY TRIAL is won. A Hollow must evolve first (Arrancar form).
-- In battle it is its own action next to the release: a full gauge plus
-- Sp. Multiplier and Turns while it lasts, plus Bonus, and its Finisher.
CombatConfig.Mastery = {
	RequireFloor = 20,
	Forms = {
		Shinigami = {
			Title = "BLADE ASCENSION",
			Name = "ASCENSION",
			Text = "THE BLADE'S TRUE NAME, SPOKEN ALOUD",
			Multiplier = 1.8,
			Turns = 3,
			Sp = 40,
			Bonus = { Crit = 0.1 },
			Finisher = { Name = "SKYFALL EDGE", Damage = { 64, 74 } },
		},
		Arrancar = {
			Title = "UNSEALED FORM",
			Name = "UNSEAL",
			Text = "THE BEAST SEALED IN THE BLADE, SET FREE",
			Multiplier = 1.8,
			Turns = 3,
			Sp = 40,
			Bonus = { Drain = 0.1 },
			Finisher = { Name = "VOID MAW", Damage = { 62, 72 } },
		},
		Quincy = {
			Title = "STAR SIGILS",
			Name = "SIGIL",
			Text = "A SIGIL OF LIGHT BURNED INTO THE SOUL",
			Multiplier = 1.75,
			Turns = 3,
			Sp = 40,
			-- Bonus and Finisher come from the rolled sigil (Sigils below).
			Finisher = { Name = "STARFALL", Damage = { 60, 70 } },
		},
	},
	-- A Quincy rolls one sigil when mastery unlocks (rerollable in the Shop).
	Sigils = {
		{ Id = "Aegis", Name = "SIGIL OF AEGIS", Rarity = "Rare", Weight = 22, Bonus = { Evade = 0.25 }, Text = "+25% EVADE", Finisher = { Name = "HALO BULWARK", Damage = { 58, 66 } } },
		{ Id = "Comet", Name = "SIGIL OF COMETS", Rarity = "Rare", Weight = 22, Bonus = { Power = 0.2 }, Text = "+20% DAMAGE", Finisher = { Name = "COMET RAIN", Damage = { 60, 70 } } },
		{ Id = "Tide", Name = "SIGIL OF TIDES", Rarity = "Rare", Weight = 22, Bonus = { Drain = 0.2 }, Text = "HEALS 20% OF DAMAGE", Finisher = { Name = "RISING TIDE", Damage = { 58, 66 } } },
		{ Id = "Ember", Name = "SIGIL OF EMBERS", Rarity = "Epic", Weight = 15, Bonus = { Crit = 0.25 }, Text = "+25% CRIT", Finisher = { Name = "EMBER CROWN", Damage = { 62, 72 } } },
		{ Id = "Gale", Name = "SIGIL OF GALES", Rarity = "Epic", Weight = 15, Bonus = { SpRegen = 6, Evade = 0.1 }, Text = "+6 SP A TURN, +10% EVADE", Finisher = { Name = "GALE SPIRAL", Damage = { 60, 68 } } },
		{ Id = "Zenith", Name = "SIGIL OF ZENITH", Rarity = "Legendary", Weight = 4, Bonus = { Power = 0.3, Crit = 0.15 }, Text = "+30% DAMAGE, +15% CRIT", Finisher = { Name = "ZENITH LANCE", Damage = { 70, 80 } } },
	},
	-- The trial: KAZEA tests you (the opening's hero, mirrored to face you).
	Trial = {
		Id = "KazeaTrial",
		Name = "KAZEA",
		Image = "Reaper",
		MaxHp = 300,
		Fx = { kind = "shot", image = "FxCrescent", size = 0.3 },
		Moves = {
			Cut = { Intent = "STEADIES HIS BLADE", Name = "STORM CUT", Damage = { 14, 18 } },
			Step = { Intent = "VANISHES IN THE RAIN", Name = "FLASH CUT", Damage = { 18, 22 } },
			Focus = { Intent = "CLOSES HIS EYES", Name = "STILL STORM", Charge = true },
			Crescent = { Intent = "RAISES HIS BLADE HIGH", Name = "CRIMSON CRESCENT", Damage = { 28, 34 } },
		},
		Pattern = { "Cut", "Step", "Cut", "Focus", "Crescent" },
		DefeatText = "KAZEA LOWERS HIS BLADE",
	},
}

-- Player level (this session): every win gives XpPerWin XP, plus the
-- floor number in the Tower; every XpPerLevel XP is a level. Each level
-- adds PerLevel. A first-pass balance: simulated climbs with a
-- mechanics-aware bot clear most floors at the level a straight climb
-- reaches, with boss floors (every 10th) the walls before MASTERY.
CombatConfig.Levels = {
	XpPerWin = 20,
	XpPerLevel = 50,
	PerLevel = { Hp = 6, Power = 0.03, Sp = 1 },
	Max = 100,
}

-- Main menu modes. Rewards are SOUL SHARDS (client-side, this session).
CombatConfig.Modes = {
	Training = { Strength = 0.7, Reward = 5 },
	Arena = { StrengthPerWin = 0.1, Reward = 15, RewardPerStreak = 5 },
	Tower = {
		Floors = 100,
		HpPerFloor = 0.04, -- +4% enemy HP each floor
		DamagePerFloor = 0.02, -- +2% enemy damage each floor
		BossEvery = 10, -- every 10th floor: THE HOLLOW ALPHA
		BossHp = 0.8, -- boss floors: share of the scaled HP
		Reward = 10,
		RewardPerFloor = 1,
	},
	TrialReward = 50,
}

-- Tutorial (KAZEA teaches the basics, then a guided fight).
CombatConfig.Tutorial = {
	Enemy = "Wolf", -- an Id from CombatConfig.Hollows
	Strength = 0.6,
	Reward = 20,
	Intro = {
		"SO YOU SURVIVED THE STORM. GOOD.",
		"I AM KAZEA. LISTEN, AND YOU MIGHT LIVE THROUGH THE NEXT ONE.",
		"EVERY FIGHT IS TURNS. YOU ACT, THEN YOUR ENEMY DOES WHAT IT WARNED YOU IT WOULD DO.",
		"WATCH THE NEXT PANEL. IT TELLS YOU THE ENEMY'S NEXT MOVE.",
		"A WEAK HOLLOW IS NEARBY. SHOW ME WHAT YOU'VE GOT.",
	},
	Outro = {
		"NOT BAD.",
		"TRAIN, FIGHT IN THE ARENA, CLIMB THE TOWER. GROW STRONG ENOUGH AND YOUR THIRD FORM WILL ANSWER.",
		"WHEN YOU REACH FLOOR 20, COME FIND ME. I'LL TEST YOU MYSELF.",
	},
}

-- Shop (SOUL SHARDS). Max: how many can be owned or bought this session.
CombatConfig.Shop = {
	{ Id = "ClanReroll", Name = "LINEAGE REROLL", Text = "ONE MORE CLAN ROLL", Price = 60 },
	{ Id = "ReleaseReroll", Name = "RELEASE REROLL", Text = "ONE MORE WEAPON RELEASE ROLL", Price = 60 },
	{ Id = "SigilReroll", Name = "SIGIL REROLL", Text = "QUINCY: ONE MORE SIGIL ROLL", Price = 80 },
	{ Id = "Vitality", Name = "VITALITY CHARM", Text = "+10 MAX HP", Price = 100, Max = 5, Bonus = { Hp = 10 } },
	{ Id = "Focus", Name = "FOCUS CHARM", Text = "+5 MAX SP", Price = 100, Max = 5, Bonus = { Sp = 5 } },
	{ Id = "Edge", Name = "EDGE CHARM", Text = "+5% DAMAGE", Price = 150, Max = 3, Bonus = { Power = 0.05 } },
}

return CombatConfig
