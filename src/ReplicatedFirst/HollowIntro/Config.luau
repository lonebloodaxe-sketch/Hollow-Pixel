--!strict
-- Hollow Pixel: intro data.
-- Everything you would want to tweak (text, timing, colours, sprites, races,
-- customization options, sounds) lives here so the scripts stay about
-- choreography and UI only.

local Config = {}

Config.Title = "HOLLOW PIXEL"
Config.Subtitle = "A TURN-BASED SPIRIT RPG"
Config.TitlePrompt = "PRESS ANY KEY"

-- Original cast of the opening. The intro is about KAZEA; the player's own
-- character is created afterwards (race, then the universal avatar).
Config.HeroName = "KAZEA"
Config.HeroEpithet = "THE EDGE OF THE STORM"
Config.RivalEpithet = "HE WHO WAS WAITING"
Config.ClashLabel = "CLASH"
Config.ClashHint = "ENTER / A / CLICK"
Config.ClosingLine = "THE STORM REMEMBERS THIS CLASH."
Config.RivalName = "THE SOVEREIGN"
Config.ReleaseWord = "RELEASE"

-- When false the intro is skipped entirely and IntroFinished fires at once.
Config.Enabled = true

-- Roblox ships Press Start 2P, a proper 8-bit pixel font.
Config.Font = Font.new("rbxasset://fonts/families/PressStart2P.json")

-- Sound asset ids (rbxassetid://...). Leave as "" to stay silent.
Config.Sounds = {
	Music = "", -- looping track under the whole flow
	Rain = "", -- looping rain bed during the battle
	Thunder = "", -- lightning flashes
	FlashStep = "", -- the vanish
	Clang = "", -- blade on blade
	Release = "", -- power release hit
	Impact = "", -- final clash
	UiMove = "", -- focus moves in menus
	UiSelect = "", -- confirm in menus
}

-- Illustrated art uploaded to Roblox (rbxassetid://...). When an entry is
-- set, that character or backdrop is drawn as an image; when it is "",
-- the pixel-block sprite of the same name in Config.Sprites is used.
Config.Images = {
	Reaper = "rbxassetid://71480025137253",
	ReaperReleased = "rbxassetid://75373043990630",
	Sovereign = "rbxassetid://136797786629505",
	Ruins = "rbxassetid://119751266561805", -- 16:9 illustrated map: title + combat
	SkyRain = "rbxassetid://89187287541671", -- 16:9 illustrated rainy sky over the ruins: the clash
	-- Race emblems (transparent). Race select shows these, never characters.
	EmblemShinigami = "rbxassetid://106245672114441",
	EmblemHollow = "rbxassetid://112334077371512",
	EmblemQuincy = "rbxassetid://80289621523510",
	-- Attack effects (transparent images), animated in code.
	FxSlash = "rbxassetid://96412240681429", -- sword arc
	FxCrescent = "rbxassetid://112263087863570", -- flying crimson crescent wave
	FxArrow = "rbxassetid://125807859244149", -- light arrow
	FxPaleBlade = "rbxassetid://114700665168850", -- the Sovereign's pale-light blast
	FxClaw = "rbxassetid://139098068170686", -- hollow claw marks
	FxImpact = "rbxassetid://98445262712517", -- hit burst
	-- Hollows (transparent, 1024 x 1024, facing left). The first four are
	-- the beast forms a Hollow player can pick; all of them appear as enemies.
	HollowScorpion = "rbxassetid://132197941119020",
	HollowGorilla = "rbxassetid://108719448318160",
	HollowSerpent = "rbxassetid://120578266803294",
	HollowRaven = "rbxassetid://97395954167641",
	HollowMantis = "rbxassetid://108913264074342",
	HollowSpider = "rbxassetid://138724893630916",
	HollowWolf = "rbxassetid://116602121513766",
	HollowBoar = "rbxassetid://97335765683231",
	-- Not drawn yet (enemies without art are left out of the rotation).
	HollowCrab = "",
	HollowCentipede = "",
	HollowOwl = "",
	HollowShark = "",
	HollowToad = "",
	HollowMoth = "",
	HollowHyena = "",
	HollowBull = "",
	HollowJelly = "",
	HollowLizard = "",
	HollowGolem = "",
	HollowBat = "",
}

-- Pixel size of each uploaded image (for aspect ratio and mirroring).
-- Anything not listed is treated as 1024 x 1024.
Config.ImageSizes = {
	Ruins = Vector2.new(1376, 768),
	SkyRain = Vector2.new(1376, 768),
	EmblemShinigami = Vector2.new(1254, 1254),
	EmblemHollow = Vector2.new(1254, 1254),
	EmblemQuincy = Vector2.new(1254, 1254),
	FxSlash = Vector2.new(1672, 941),
	FxCrescent = Vector2.new(1536, 1024),
	FxArrow = Vector2.new(1672, 941),
	FxPaleBlade = Vector2.new(1672, 941),
	FxClaw = Vector2.new(1448, 1086),
	FxImpact = Vector2.new(1254, 1254),
}

-- Poses that have no image of their own reuse another character's image.
Config.ImageAliases = {
	ReaperStrike = "Reaper",
}

-- Which way each image faces. Images are flipped so the player side
-- faces right and the rival faces left.
Config.ImageFacing = {
	Reaper = "right",
	ReaperReleased = "right",
	Sovereign = "left",
	HollowScorpion = "left",
	HollowGorilla = "left",
	HollowSerpent = "left",
	HollowRaven = "left",
	HollowMantis = "left",
	HollowSpider = "left",
	HollowWolf = "left",
	HollowBoar = "left",
	HollowCrab = "left",
	HollowCentipede = "left",
	HollowOwl = "left",
	HollowShark = "left",
	HollowToad = "left",
	HollowMoth = "left",
	HollowHyena = "left",
	HollowBull = "left",
	HollowJelly = "left",
	HollowLizard = "left",
	HollowGolem = "left",
	HollowBat = "left",
}

-- Optional server hook. If a RemoteEvent with this name exists in
-- ReplicatedStorage when the player confirms, the selection is sent to it.
-- Nothing in this project creates it yet; see docs/intro.md.
Config.SubmitRemoteName = "SubmitCharacter"

-- Seconds.
Config.Timing = {
	CutToBlack = 0.7,
	TitleFade = 1.6, -- title fading in over the map
	TitleHold = 2.4, -- held before the prompt appears
	TitlePromptMax = 6, -- the title moves on by itself after this
	SkyReveal = 1.4, -- black opening onto the rainy sky
	HeroArrive = 1.0, -- KAZEA flash-steps in
	NameCard = 2.0, -- name card held
	RivalArrives = 1.8,
	ClashPromptAuto = 15, -- CLASH presses itself after this (never stuck)
	ClashButton = 0.55, -- the button's own cut animation
	Exchange = 0.42, -- one flash-step exchange above the ruins
	Release = 1.6,
	FinalClash = 2.0,
	WhiteOut = 0.9,
	Closing = 2.2, -- closing line on white before race select
	MenuTween = 0.25, -- focus / panel tweens in race select and customize
	ScreenFade = 0.5, -- fades between race select and customize
}

-- Rain: drops per second and fall time (seconds to cross the screen).
Config.Rain = {
	Rate = 140,
	FallTime = 0.42,
	Angle = 12, -- degrees, wind from the left
	FreezeRadius = 0.22, -- share of screen width cleared by a flash step
}

Config.Palette = {
	Black = Color3.fromRGB(8, 8, 12),
	Night = Color3.fromRGB(14, 16, 32),
	StormTop = Color3.fromRGB(18, 22, 34),
	StormLow = Color3.fromRGB(46, 52, 66),
	Ink = Color3.fromRGB(18, 12, 20),
	White = Color3.fromRGB(240, 236, 228),
	Bone = Color3.fromRGB(214, 206, 190),
	Gold = Color3.fromRGB(255, 196, 40),
	Ember = Color3.fromRGB(255, 120, 30),
	Blood = Color3.fromRGB(196, 24, 40),
	Crimson = Color3.fromRGB(255, 48, 64),
	DeepRed = Color3.fromRGB(70, 6, 16),
	Spirit = Color3.fromRGB(80, 170, 255),
	SpiritDeep = Color3.fromRGB(24, 50, 120),
	Rain = Color3.fromRGB(150, 170, 200),
	Steel = Color3.fromRGB(200, 210, 222),
	Skin = Color3.fromRGB(240, 196, 160),
	Hair = Color3.fromRGB(150, 30, 40),
	Robe = Color3.fromRGB(20, 20, 26),
	Sash = Color3.fromRGB(230, 230, 236),
	Hilt = Color3.fromRGB(120, 80, 40),
	Ivory = Color3.fromRGB(236, 230, 214),
	IvoryShade = Color3.fromRGB(170, 162, 146),
	RivalBlade = Color3.fromRGB(150, 230, 255),
	Wall = Color3.fromRGB(196, 196, 200),
	WallShade = Color3.fromRGB(120, 122, 132),
	Roof = Color3.fromRGB(40, 44, 58),
	Sand = Color3.fromRGB(70, 66, 60),
}

local P = Config.Palette

-- Characters used inside the sprite strings below. "." is transparent.
Config.SpriteColors = {
	W = P.White,
	k = Color3.fromRGB(16, 10, 12),
	Y = P.Gold,
	O = P.Ember,
	d = Color3.fromRGB(0, 0, 0),
	R = P.Blood,
	C = P.Crimson,
	h = P.Hair,
	s = P.Skin,
	B = P.Robe,
	w = P.Sash,
	L = P.Steel,
	g = P.Hilt,
	b = P.Bone,
	V = P.Ivory,
	v = P.IvoryShade,
	S = P.RivalBlade,
	-- Ruins
	G = P.Wall,
	D = P.Roof,
	x = P.WallShade,
	n = P.Sand,
}

Config.Sprites = {}

-- KAZEA, the opening's swordsman: black robe, white sash, blade held low.
Config.Sprites.Reaper = {
	"....hhhh......",
	"...hhhhhh.....",
	"..hhssssh.....",
	"...skssks.....",
	"....ssss......",
	"...BBwwBB.....",
	"..BBBwwBBB....",
	".BBBBBwBBBB...",
	".BB.BBBB.BBs..",
	".Bs.BBBB..sg..",
	"....BBBB...L..",
	"...BBBBBB..L..",
	"...BBBBBB...L.",
	"..BBBBBBBB..L.",
	"..BBBBBBBB...L",
	"..BBB..BBB...L",
	"..BBB..BBB....",
	"..BB....BB....",
	"..ww....ww....",
	".www....www...",
}

-- KAZEA mid-strike, blade thrust forward.
Config.Sprites.ReaperStrike = {
	"....hhhh..........",
	"...hhhhhh.........",
	"..hhssssh.........",
	"...skssks.........",
	"....ssss..........",
	"...BBwwBB.........",
	"..BBBwwBBBssgLLLLL",
	".BBBBBwBBBB.......",
	".BB.BBBB..........",
	".Bs.BBBB..........",
	"....BBBB..........",
	"...BBBBBB.........",
	"...BBBBBB.........",
	"..BBBBBBBB........",
	"..BBBBBBBB........",
	".BBB....BBB.......",
	".BB......BB.......",
	"BB........BB......",
	"ww........ww......",
	"ww.........ww.....",
}

-- KAZEA released: white hair, tattered white half-cape with crimson lining,
-- blade burning crimson. Kept distinct from any existing anime design.
Config.Sprites.ReaperReleased = {
	"...WWWWW.......",
	"..WWWWWWW......",
	".WWWssssW......",
	"..WsCssCs......",
	"...ssssss......",
	"..VVBwwBB......",
	".VCVBwwBBB.....",
	"VCVBBBwBBBB....",
	"VCV.BBBB.BBs...",
	"VCV.BBBB..sgC..",
	"VCV.BBBB...C...",
	"VCVBBBBBB..C...",
	"VC.BBBBBB...C..",
	"V..BBBBBBB..C..",
	"V..BBBBBBB...C.",
	"...BBB.BBB...C.",
	"...BBB.BBB....C",
	"...BB...BB.....",
	"...ww...ww.....",
	"..www...www....",
}

-- THE SOVEREIGN: tall, ivory cloak, gold crown and trim, crowned mask with
-- red eyes, glowing pale-blue blade held at his side.
Config.Sprites.Sovereign = {
	".......Y.Y.Y......",
	".......YYYYY......",
	"......YYYYYYY.....",
	"......VVVVVVV.....",
	"......VRVVVRV.....",
	"......VVVkVVV.....",
	".......VVVVV......",
	".....YYYYYYYYY....",
	"....VVVVVVVVVVV..S",
	"...vVVVVVYVVVVVV.S",
	"...vVVVVVYVVVVVVkS",
	"..vvVVVVVYVVVVVV.S",
	"..vvVVVVVYVVVVVV.S",
	"..vvVVVVVYVVVVVV.S",
	"..vvVVVVVYVVVVVV.S",
	".vvvVVVVVYVVVVVVVS",
	".vvvVVVVVYVVVVVVVS",
	".vvvVVVVVYVVVVVVVS",
	".vvvVVVVVYVVVVVVV.",
	"vvvvVVVVVYVVVVVVVV",
	"vvvvVVVVVYVVVVVVVV",
	"vvvvVVVVVYVVVVVVVV",
	"vvvvVVVVVYVVVVVVVV",
	"vYvvVVVVVYVVVVVVYV",
	"YYYYYYYYYYYYYYYYYY",
	"...kk......kk.....",
}

-- Where the clash happens: each flash-step exchange is a meeting point on
-- screen (0-1) above the ruins. KAZEA and THE SOVEREIGN vanish and collide
-- there in order. Add or remove entries to change the number of exchanges.
Config.Clash = {
	Exchanges = {
		Vector2.new(0.52, 0.42),
		Vector2.new(0.32, 0.4),
		Vector2.new(0.68, 0.52),
	},
	HeroHome = UDim2.fromScale(0.27, 0.62),
	RivalHome = UDim2.fromScale(0.76, 0.56),
	HeroHeight = 0.28,
	RivalHeight = 0.36,
}

-- Races offered after the intro. Exactly these three. The race UI shows
-- only the emblem image, light, fog and particles: no characters.
-- Emblem: key in Config.Images. Accent: the colour the screen lights with.
-- Backdrop: the environment drawn behind the race (RaceSelect.backdrop).
-- Evolution: a Hollow is not a separate race from an Arrancar; it becomes
-- one when it evolves in battle (see HollowCombat).
Config.Races = {
	{
		Id = "Shinigami",
		Name = "SHINIGAMI",
		Tagline = "BLADE-BEARER OF THE SOUL CITY",
		Lines = { "DISCIPLINED SWORDPLAY", "SPIRIT-BLADE RELEASE" },
		Emblem = "EmblemShinigami",
		Accent = P.Spirit,
		Backdrop = "City",
	},
	{
		Id = "Hollow",
		Name = "HOLLOW",
		Tagline = "HUNGER BEHIND A WHITE MASK",
		Lines = { "CHOOSE A BEAST FORM", "EVOLVES INTO ARRANCAR" },
		Emblem = "EmblemHollow",
		Accent = P.Crimson,
		Backdrop = "Desert",
		Evolution = "ARRANCAR",
	},
	{
		Id = "Quincy",
		Name = "QUINCY",
		Tagline = "ARCHER OF GATHERED LIGHT",
		Lines = { "PIERCING LIGHT ARROWS", "ASCENDED FORM" },
		Emblem = "EmblemQuincy",
		Accent = Color3.fromRGB(190, 220, 255),
		Backdrop = "Spire",
	},
}

-- The player character: illustrated layers stacked in one frame. Every
-- layer is the same 532 x 1024 transparent canvas (body, then clothing,
-- then hair), so they line up exactly. Hair art is light silver so
-- ImageColor3 can tint it to any hair colour.
Config.Character = {
	CanvasSize = Vector2.new(532, 1024),
	Body = "rbxassetid://120029887060931",
	Hair = {
		{ Name = "SPIKED", Image = "rbxassetid://83777436424937" },
		{ Name = "WILD", Image = "rbxassetid://131590175137966" },
		{ Name = "CROP", Image = "rbxassetid://113838925797741" },
		{ Name = "CURTAIN", Image = "rbxassetid://70400320494356" },
		{ Name = "LONG", Image = "rbxassetid://88467777008833" },
		{ Name = "PONYTAIL", Image = "rbxassetid://112152726445191" },
		{ Name = "SLICKED", Image = "rbxassetid://75236166683232" },
		{ Name = "UNDERCUT", Image = "rbxassetid://118466223635371" },
		{ Name = "WOLF CUT", Image = "rbxassetid://90906329411002" },
	},
	-- Multiplied onto the silver hair art.
	HairColors = {
		{ Name = "SILVER", Color = Color3.fromRGB(255, 255, 255) },
		{ Name = "INK", Color = Color3.fromRGB(70, 70, 90) },
		{ Name = "CRIMSON", Color = Color3.fromRGB(235, 70, 80) },
		{ Name = "EMBER", Color = Color3.fromRGB(255, 160, 70) },
		{ Name = "GOLD", Color = Color3.fromRGB(255, 215, 110) },
		{ Name = "TIDE", Color = Color3.fromRGB(110, 160, 255) },
		{ Name = "MOSS", Color = Color3.fromRGB(130, 200, 120) },
		{ Name = "ORCHID", Color = Color3.fromRGB(205, 140, 255) },
		{ Name = "ROSE", Color = Color3.fromRGB(255, 150, 190) },
		{ Name = "UMBER", Color = Color3.fromRGB(150, 100, 70) },
	},
	-- Each race wears its own set. A Hollow picks its clothing only once it
	-- has evolved into an Arrancar.
	Clothing = {
		Shinigami = {
			{ Name = "DUTY ROBE", Image = "rbxassetid://128567989103628" },
			{ Name = "GUARD COAT", Image = "rbxassetid://105780078436771" },
			{ Name = "WANDERER", Image = "rbxassetid://122245757245733" },
		},
		Hollow = {
			{ Name = "ARRANCAR WHITE", Image = "rbxassetid://81866934206727" },
			{ Name = "BONE CLOAK", Image = "rbxassetid://87360577966610" },
			{ Name = "HUNTER", Image = "rbxassetid://72386229094624" },
			{ Name = "VOID WRAP", Image = "rbxassetid://114687353680625" },
		},
		Quincy = {
			{ Name = "LIGHT COAT", Image = "rbxassetid://97190218032948" },
			{ Name = "SCOUT", Image = "rbxassetid://115237236262424" },
			{ Name = "UNIFORM", Image = "rbxassetid://76891419873339" },
		},
	},
	-- Parts of the canvas shown in the picker icons (pixels).
	HairIcon = { Offset = Vector2.new(146, 0), Size = Vector2.new(240, 240) },
	ClothIcon = { Offset = Vector2.new(16, 196), Size = Vector2.new(500, 500) },
	-- Idle: a slow breathing bob (share of the character's height).
	BreathTime = 1.4,
	BreathLift = 0.008,
	-- Attack: a quick lunge (share of the character's width).
	LungeTime = 0.1,
	LungeDistance = 0.12,
	PreviewSlashEvery = 4.5, -- customization preview attacks on its own (0 = off)
}

-- Hollow beast forms a Hollow player picks from. The player fights as the
-- beast until it beats its evolution boss and becomes an Arrancar for good
-- (CombatConfig.Evolution). The form's bonus stays after evolving. Image: key in Config.Images
-- (the art faces left and is mirrored for the player's side).
-- Bonus is applied by HollowCombat/CombatEngine:
--   Hp, Sp: added to the maximum. SpRegen: added per turn.
--   Power: extra damage share (0.15 = +15%). Crit: chance of x1.5 damage.
--   Evade: chance to slip an enemy attack. Drain: share of damage dealt healed.
Config.HollowForms = {
	{
		Id = "Scorpion",
		Name = "SCORPION",
		Tagline = "A STINGER THAT FINDS THE GAP",
		Image = "HollowScorpion",
		Bonus = { Crit = 0.2, Power = 0.05 },
		BonusText = { "+20% CRIT", "+5% DAMAGE" },
	},
	{
		Id = "Gorilla",
		Name = "GORILLA",
		Tagline = "BONE-PLATED BRUTE",
		Image = "HollowGorilla",
		Bonus = { Hp = 40, Power = 0.15 },
		BonusText = { "+40 HP", "+15% DAMAGE" },
	},
	{
		Id = "Serpent",
		Name = "SERPENT",
		Tagline = "COILS THAT DRINK SPIRIT",
		Image = "HollowSerpent",
		Bonus = { Sp = 20, SpRegen = 3, Drain = 0.15 },
		BonusText = { "+20 SP, +3 SP A TURN", "HEALS 15% OF DAMAGE" },
	},
	{
		Id = "Raven",
		Name = "RAVEN",
		Tagline = "A SHADOW ON BLACK WINGS",
		Image = "HollowRaven",
		Bonus = { Evade = 0.2, Crit = 0.1 },
		BonusText = { "+20% EVADE", "+10% CRIT" },
	},
}

-- Clan lineage and weapon release, rolled in customization. Both are
-- original. Weight: relative chance within the table. Bonus uses the same
-- fields as Config.HollowForms (Hp, Sp, SpRegen, Power, Crit, Evade, Drain).
-- A release replaces the race's Release in combat: Multiplier and Turns
-- while released, and its own Finisher. Rerolls are client-side for the
-- session (nothing is saved); FreeRerolls are given at character creation,
-- more come from the Shop.
Config.Lineage = {
	FreeRerolls = 3,
	RollTime = 0.8, -- seconds of name-cycling before a roll lands
	Rarities = {
		Common = { Name = "COMMON", Color = Color3.fromRGB(190, 190, 200) },
		Rare = { Name = "RARE", Color = Color3.fromRGB(90, 170, 255) },
		Epic = { Name = "EPIC", Color = Color3.fromRGB(190, 110, 255) },
		Legendary = { Name = "LEGENDARY", Color = Color3.fromRGB(255, 196, 40) },
	},
	Clans = {
		{ Id = "Ashvale", Name = "ASHVALE", Rarity = "Common", Weight = 20, Bonus = { Hp = 10 }, Text = "+10 HP" },
		{ Id = "Kitewind", Name = "KITEWIND", Rarity = "Common", Weight = 20, Bonus = { Evade = 0.05 }, Text = "+5% EVADE" },
		{ Id = "Emberwake", Name = "EMBERWAKE", Rarity = "Common", Weight = 20, Bonus = { Power = 0.05 }, Text = "+5% DAMAGE" },
		{ Id = "Greymoor", Name = "GREYMOOR", Rarity = "Rare", Weight = 10, Bonus = { Hp = 20, Sp = 5 }, Text = "+20 HP, +5 SP" },
		{ Id = "Silverthorn", Name = "SILVERTHORN", Rarity = "Rare", Weight = 10, Bonus = { Crit = 0.1 }, Text = "+10% CRIT" },
		{ Id = "Hollowbane", Name = "HOLLOWBANE", Rarity = "Rare", Weight = 10, Bonus = { Power = 0.1 }, Text = "+10% DAMAGE" },
		{ Id = "Nightveil", Name = "NIGHTVEIL", Rarity = "Epic", Weight = 4.5, Bonus = { Evade = 0.1, Crit = 0.05 }, Text = "+10% EVADE, +5% CRIT" },
		{ Id = "Stormcrest", Name = "STORMCREST", Rarity = "Epic", Weight = 4.5, Bonus = { Power = 0.15, SpRegen = 2 }, Text = "+15% DAMAGE, +2 SP A TURN" },
		{ Id = "Skyrend", Name = "SKYREND", Rarity = "Legendary", Weight = 1, Bonus = { Power = 0.2, Hp = 20, Crit = 0.1 }, Text = "+20% DAMAGE, +20 HP, +10% CRIT" },
	},
	Releases = {
		{ Id = "StoneFang", Name = "STONE FANG", Rarity = "Common", Weight = 20, Multiplier = 1.4, Turns = 3, Finisher = { Name = "FANG BREAK", Damage = { 38, 46 } } },
		{ Id = "RiverCut", Name = "RIVER CUT", Rarity = "Common", Weight = 20, Multiplier = 1.3, Turns = 4, Finisher = { Name = "UNDERTOW", Damage = { 36, 44 } } },
		{ Id = "AshBloom", Name = "ASH BLOOM", Rarity = "Common", Weight = 20, Multiplier = 1.5, Turns = 2, Finisher = { Name = "CINDER PETALS", Damage = { 40, 48 } } },
		{ Id = "CinderCoil", Name = "CINDER COIL", Rarity = "Rare", Weight = 10, Multiplier = 1.5, Turns = 3, Finisher = { Name = "COIL BURST", Damage = { 44, 52 } } },
		{ Id = "FrostLily", Name = "FROST LILY", Rarity = "Rare", Weight = 10, Multiplier = 1.4, Turns = 4, Finisher = { Name = "WHITE BLOSSOM", Damage = { 42, 50 } } },
		{ Id = "GaleSpire", Name = "GALE SPIRE", Rarity = "Rare", Weight = 10, Multiplier = 1.6, Turns = 2, Finisher = { Name = "SKY PIERCER", Damage = { 46, 54 } } },
		{ Id = "ThunderLotus", Name = "THUNDER LOTUS", Rarity = "Epic", Weight = 4.5, Multiplier = 1.6, Turns = 3, Finisher = { Name = "STORM BLOOM", Damage = { 50, 58 } } },
		{ Id = "VoidMirror", Name = "VOID MIRROR", Rarity = "Epic", Weight = 4.5, Multiplier = 1.5, Turns = 4, Finisher = { Name = "SHATTERED SKY", Damage = { 48, 56 } } },
		{ Id = "HeavensEdge", Name = "HEAVEN'S EDGE", Rarity = "Legendary", Weight = 1, Multiplier = 1.8, Turns = 3, Finisher = { Name = "FINAL HORIZON", Damage = { 56, 64 } } },
	},
}

-- Control hints shown at the bottom of the menus.
Config.Hints = {
	Race = "< > CHOOSE    ENTER / A  SELECT",
	RaceSelected = "ENTER / A  CONFIRM    BACKSPACE / B  BACK",
	Customize = "^ v TAB    < > PICK    ENTER / A  CONFIRM    BACKSPACE / B  RACE",
	Evolve = "^ v TAB    < > PICK    ENTER / A  CONFIRM",
	Menu = "^ v CHOOSE    ENTER / A  SELECT",
	Dialogue = "ENTER / A / CLICK  NEXT",
}

return Config
