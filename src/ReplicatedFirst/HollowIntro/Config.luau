--!strict
-- Hollow Pixel: intro data.
-- Everything you would want to tweak (text, timing, colours, sprites, races,
-- customization options, sounds) lives here so the scripts stay about
-- choreography and UI only.

local Config = {}

Config.Title = "HOLLOW PIXEL"
Config.Subtitle = "TURN-BASED COMBAT"

-- Original cast of the opening fight.
Config.HeroName = "KAZE"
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
	Hollow = "rbxassetid://121887768683376",
	Arrancar = "rbxassetid://75291483729568",
	Quincy = "rbxassetid://92469078600370",
	Ruins = "rbxassetid://119751266561805", -- 16:9 battle background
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
	Hollow = "left",
	Arrancar = "left",
	Quincy = "right",
}

-- Optional server hook. If a RemoteEvent with this name exists in
-- ReplicatedStorage when the player confirms, the selection is sent to it.
-- Nothing in this project creates it yet; see docs/intro.md.
Config.SubmitRemoteName = "SubmitCharacter"

-- Seconds.
Config.Timing = {
	TitleStamp = 1.2, -- letters stamping in
	TitleHold = 2.2, -- title held before the cut (any key shortens it)
	CutToBlack = 0.7,
	Reveal = 3.0, -- hero hanging above the ruins in the rain
	RivalArrives = 1.6,
	BlockedStrike = 1.5,
	Release = 2.2,
	FlashStep = 1.3,
	FinalClash = 2.2,
	WhiteOut = 0.9,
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
	E = Color3.fromRGB(60, 120, 230), -- Quincy trim
	A = Color3.fromRGB(170, 230, 255), -- bow of light
}

Config.Sprites = {}

-- KAZE, the player's swordsman: black robe, white sash, blade held low.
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

-- KAZE mid-strike, blade thrust forward.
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

-- KAZE released: white hair, tattered white half-cape with crimson lining,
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

-- A masked hollow (race card + preview).
Config.Sprites.Hollow = {
	"....WWWWWWWW....",
	"...WWWWWWWWWW...",
	"..WWkkWWWWkkWW..",
	"..WWkYWWWWYkWW..",
	"..WWWWWWWWWWWW..",
	"..WRWWWWWWWWRW..",
	"...WkWkWkWkWW...",
	"....kkkkkkkk....",
	"..kkkkkkkkkkkk..",
	".kkkk.kkkk.kkkk.",
	"kkk...kkkk...kkk",
	"Wk....kkkk....kW",
	"W.....kk.kk....W",
	"......kk..kk....",
}

-- An arrancar: mask fragment on the left of the face, white uniform,
-- hollow hole in the chest, black sash.
Config.Sprites.Arrancar = {
	"....hhhh......",
	"...hhhhhh.....",
	"..hWWWsssh....",
	"...WRWsks.....",
	"...WWWsss.....",
	"....WWss......",
	"...wwwwww.....",
	"..wwwwwwww....",
	".wwwwddwwww...",
	".ww.wddww.ww..",
	".ww.wwwww.ww..",
	".ss.BBBBB.ss..",
	"....wwwww.....",
	"...wwwwwww....",
	"...wwwwwww....",
	"...www.www....",
	"...www.www....",
	"...ww...ww....",
	"...BB...BB....",
	"..BBB...BBB...",
}

-- A quincy: white coat with blue trim, bow of light in the right hand.
Config.Sprites.Quincy = {
	"....hhhh......",
	"...hhhhhh....A",
	"..hhssssh...A.",
	"...skssks...A.",
	"....ssss....A.",
	"...WWEEWW...A.",
	"..WWWEEWWWssA.",
	".WWWWWEWWWW.A.",
	".WW.WWWW.WW.A.",
	".Ws.WWWW.....A",
	"....WWWW......",
	"...WWWWWW.....",
	"...WEWWWEW....",
	"..WWWWWWWWW...",
	"..WWWWWWWWW...",
	"..WEW..WEW....",
	"..WWW..WWW....",
	"..WW....WW....",
	"..EE....EE....",
	".EEE....EEE...",
}

-- Races offered after the intro. Exactly these three.
-- Sprite: key in Config.Sprites. Colors: sprite colour overrides for this
-- race's default look. Accent: the colour its card lights up with.
-- Options: what customization can change, each a sprite colour key with a
-- list of choices. "aura" is special: it tints particles and the backdrop.
Config.Races = {
	{
		Id = "Shinigami",
		Name = "SHINIGAMI",
		Tagline = "BLADE-BEARER OF THE SOUL CITY",
		Sprite = "Reaper",
		Accent = P.Spirit,
		Backdrop = "City",
		Colors = {},
		Options = {
			{ Name = "HAIR", Key = "h", Choices = {
				P.Hair, Color3.fromRGB(30, 30, 36), Color3.fromRGB(240, 150, 40), Color3.fromRGB(230, 230, 240), Color3.fromRGB(70, 90, 170),
			} },
			{ Name = "EYES", Key = "k", Choices = {
				Color3.fromRGB(16, 10, 12), Color3.fromRGB(120, 70, 30), P.Spirit, P.Gold,
			} },
			{ Name = "SASH", Key = "w", Choices = {
				P.Sash, P.Blood, P.Gold, Color3.fromRGB(110, 70, 180),
			} },
			{ Name = "AURA", Key = "aura", Choices = {
				P.Spirit, P.Crimson, P.Gold, Color3.fromRGB(150, 90, 255),
			} },
		},
	},
	{
		Id = "Hollow",
		Name = "HOLLOW",
		-- Hollows can later evolve into an arrancar (Config.Sprites.Arrancar);
		-- the combat prototype uses that form as the Hollow's Release.
		Evolution = "Arrancar",
		Tagline = "HUNGER BEHIND A WHITE MASK",
		Sprite = "Hollow",
		Accent = P.Crimson,
		Backdrop = "Desert",
		Colors = {},
		Options = {
			{ Name = "MARKINGS", Key = "R", Choices = {
				P.Blood, Color3.fromRGB(40, 120, 220), P.Gold, Color3.fromRGB(40, 40, 40),
			} },
			{ Name = "EYES", Key = "Y", Choices = {
				P.Gold, P.Crimson, P.Spirit, P.White,
			} },
			{ Name = "BODY", Key = "k", Choices = {
				Color3.fromRGB(16, 10, 12), Color3.fromRGB(50, 20, 60), Color3.fromRGB(20, 40, 50),
			} },
			{ Name = "AURA", Key = "aura", Choices = {
				P.Crimson, Color3.fromRGB(150, 90, 255), P.Gold, P.Spirit,
			} },
		},
	},
	{
		Id = "Quincy",
		Name = "QUINCY",
		Tagline = "ARCHER OF GATHERED SPIRIT LIGHT",
		Sprite = "Quincy",
		Accent = Color3.fromRGB(120, 190, 255),
		Backdrop = "Spire",
		Colors = { h = Color3.fromRGB(28, 32, 60) },
		Options = {
			{ Name = "HAIR", Key = "h", Choices = {
				Color3.fromRGB(28, 32, 60), Color3.fromRGB(230, 230, 240), Color3.fromRGB(240, 200, 90), Color3.fromRGB(120, 60, 40),
			} },
			{ Name = "TRIM", Key = "E", Choices = {
				Color3.fromRGB(60, 120, 230), P.Gold, Color3.fromRGB(110, 70, 180), Color3.fromRGB(40, 40, 50),
			} },
			{ Name = "BOW", Key = "A", Choices = {
				Color3.fromRGB(170, 230, 255), P.Gold, Color3.fromRGB(200, 160, 255), P.White,
			} },
			{ Name = "AURA", Key = "aura", Choices = {
				Color3.fromRGB(120, 190, 255), P.White, P.Gold, Color3.fromRGB(150, 90, 255),
			} },
		},
	},
}

-- Control hints shown at the bottom of the menus.
Config.Hints = {
	Race = "< > CHOOSE   ENTER/A SELECT",
	Customize = "^ v OPTION   < > CHANGE   ENTER/A CONFIRM   BACKSPACE/B RACE",
}

return Config
