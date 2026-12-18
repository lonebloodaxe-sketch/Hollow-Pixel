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
	EmblemArrancar = "rbxassetid://100403816722129",
	-- Attack effects (transparent images), animated in code.
	FxSlash = "rbxassetid://96412240681429", -- sword arc
	FxCrescent = "rbxassetid://112263087863570", -- flying crimson crescent wave
	FxArrow = "rbxassetid://125807859244149", -- light arrow
	FxPaleBlade = "rbxassetid://114700665168850", -- the Sovereign's pale-light blast
	FxClaw = "rbxassetid://139098068170686", -- hollow claw marks
	FxImpact = "rbxassetid://98445262712517", -- hit burst
}

-- Pixel size of each uploaded image (for aspect ratio and mirroring).
-- Anything not listed is treated as 1024 x 1024.
Config.ImageSizes = {
	Ruins = Vector2.new(1376, 768),
	SkyRain = Vector2.new(1376, 768),
	EmblemShinigami = Vector2.new(1254, 1254),
	EmblemHollow = Vector2.new(1254, 1254),
	EmblemArrancar = Vector2.new(1254, 1254),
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
		Lines = { "FERAL CLAWS, LIFE DRAIN", "EVOLVES IN BATTLE" },
		Emblem = "EmblemHollow",
		Accent = P.Crimson,
		Backdrop = "Desert",
	},
	{
		Id = "Arrancar",
		Name = "ARRANCAR",
		Tagline = "A HOLLOW THAT BROKE ITS MASK",
		Lines = { "PIERCING VOID LANCE", "AWAKENED SEALED BLADE" },
		Emblem = "EmblemArrancar",
		Accent = Color3.fromRGB(196, 232, 110),
		Backdrop = "Palace",
	},
}

-- The universal avatar: one body for every race, built in layers (body,
-- outfit, hair) from AvatarArt.luau. Race never changes it; the race only
-- themes the screen around it.
Config.Avatar = {
	IdleFrameTime = 0.55, -- seconds per breathing frame
	-- The slash: poses from AvatarArt.Poses with how long each is held.
	Slash = {
		{ Pose = "Windup", Time = 0.14 },
		{ Pose = "Strike", Time = 0.28 },
	},
	PreviewSlashEvery = 4.5, -- customization preview slashes on its own (0 = off)
	-- INTEGRATION POINT for rigged 3D animation. The avatar here is a 2D
	-- pixel sprite animated by frame swaps, so nothing loads these. When a
	-- rigged character exists, put its Animation asset ids here and call
	-- Avatar.playRigAnimation(animator, "Idle" / "Slash").
	AnimationIds = {
		Idle = "",
		Slash = "",
	},
	-- Fixed colours (keys from AvatarArt).
	BaseColors = {
		k = Color3.fromRGB(18, 14, 22),
		s = Color3.fromRGB(240, 198, 162),
		S = Color3.fromRGB(196, 142, 112),
		e = Color3.fromRGB(30, 24, 40),
		p = Color3.fromRGB(30, 28, 36),
		P = Color3.fromRGB(18, 16, 22),
		f = Color3.fromRGB(60, 50, 48),
		F = Color3.fromRGB(36, 30, 30),
		L = Color3.fromRGB(220, 228, 240),
		l = Color3.fromRGB(150, 170, 200),
		g = Color3.fromRGB(120, 80, 40),
		G = Color3.fromRGB(200, 170, 60),
	},
	-- Outfits: Layer is an overlay from AvatarArt ("Coat", "Scarf") or nil.
	Outfits = {
		{ Name = "JACKET", Layer = nil },
		{ Name = "LONG COAT", Layer = "Coat" },
		{ Name = "WAR SCARF", Layer = "Scarf" },
	},
	HairColors = {
		{ Name = "CRIMSON", Main = Color3.fromRGB(150, 30, 40), Shade = Color3.fromRGB(112, 22, 32) },
		{ Name = "INK", Main = Color3.fromRGB(40, 40, 52), Shade = Color3.fromRGB(24, 24, 34) },
		{ Name = "ASH", Main = Color3.fromRGB(214, 214, 224), Shade = Color3.fromRGB(150, 152, 170) },
		{ Name = "EMBER", Main = Color3.fromRGB(236, 140, 40), Shade = Color3.fromRGB(180, 90, 24) },
		{ Name = "TIDE", Main = Color3.fromRGB(60, 96, 180), Shade = Color3.fromRGB(38, 60, 126) },
	},
	OutfitColors = {
		{ Name = "SLATE", Main = Color3.fromRGB(52, 58, 84), Shade = Color3.fromRGB(34, 38, 58) },
		{ Name = "VOID", Main = Color3.fromRGB(30, 30, 38), Shade = Color3.fromRGB(16, 16, 22) },
		{ Name = "BONE", Main = Color3.fromRGB(226, 220, 204), Shade = Color3.fromRGB(170, 162, 146) },
		{ Name = "OXBLOOD", Main = Color3.fromRGB(110, 26, 36), Shade = Color3.fromRGB(74, 16, 24) },
		{ Name = "MOSS", Main = Color3.fromRGB(58, 84, 60), Shade = Color3.fromRGB(36, 56, 40) },
	},
	AccentColors = {
		{ Name = "WHITE", Main = Color3.fromRGB(232, 232, 238), Shade = Color3.fromRGB(160, 160, 172) },
		{ Name = "CRIMSON", Main = Color3.fromRGB(200, 40, 52), Shade = Color3.fromRGB(130, 24, 34) },
		{ Name = "GOLD", Main = Color3.fromRGB(236, 190, 60), Shade = Color3.fromRGB(170, 126, 30) },
		{ Name = "SPIRIT", Main = Color3.fromRGB(90, 170, 255), Shade = Color3.fromRGB(44, 100, 180) },
	},
}

-- Control hints shown at the bottom of the menus.
Config.Hints = {
	Race = "< > CHOOSE    ENTER / A  SELECT",
	RaceSelected = "ENTER / A  CONFIRM    BACKSPACE / B  BACK",
	Customize = "^ v OPTION    < > CHANGE    CLICK AVATAR  SLASH    BACKSPACE / B  RACE",
}

return Config
