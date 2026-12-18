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

return CombatConfig
