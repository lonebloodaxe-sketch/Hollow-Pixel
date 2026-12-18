--!strict
-- Hollow Pixel: intro data.
-- Everything you would want to tweak (text, timing, colours, sprites, sounds)
-- lives here so the sequence script stays about choreography only.

local Config = {}

Config.Title = "HOLLOW PIXEL"
Config.Subtitle = "TURN-BASED COMBAT"
Config.PressPrompt = "PRESS ANY KEY"

-- Set to true while developing to see the intro on every play test.
-- When false it still plays once per server join (it is a client intro).
Config.Enabled = true

-- Roblox ships Press Start 2P, a proper 8-bit pixel font.
Config.Font = Font.new("rbxasset://fonts/families/PressStart2P.json")

-- Sound asset ids (rbxassetid://...). Leave as "" to stay silent.
-- Upload or pick sounds in the Creator Store and paste the ids here.
Config.Sounds = {
	Music = "", -- looping intro track
	EyeOpen = "", -- low rumble when the eyes open
	Whoosh = "", -- scene cuts
	Slash = "", -- the big crescent slash
	Title = "", -- title hit
}

-- Seconds. The whole intro runs about 26 seconds.
Config.Timing = {
	EyesClosed = 1.2,
	EyesHalf = 0.5,
	EyesOpen = 2.4,
	Caption = 2.6, -- each montage shot
	Clash = 3.2,
	TitleFadeIn = 1.4,
}

Config.Palette = {
	Black = Color3.fromRGB(8, 8, 12),
	Night = Color3.fromRGB(14, 16, 32),
	Ink = Color3.fromRGB(18, 12, 20),
	White = Color3.fromRGB(240, 236, 228),
	Bone = Color3.fromRGB(214, 206, 190),
	Gold = Color3.fromRGB(255, 196, 40),
	Ember = Color3.fromRGB(255, 120, 30),
	Blood = Color3.fromRGB(196, 24, 40),
	DeepRed = Color3.fromRGB(70, 6, 16),
	Spirit = Color3.fromRGB(80, 170, 255),
	SpiritDeep = Color3.fromRGB(24, 50, 120),
	Steel = Color3.fromRGB(200, 210, 222),
	Skin = Color3.fromRGB(240, 196, 160),
	Hair = Color3.fromRGB(150, 30, 40),
	Robe = Color3.fromRGB(20, 20, 26),
	Sash = Color3.fromRGB(230, 230, 236),
	Hilt = Color3.fromRGB(120, 80, 40),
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
	h = P.Hair,
	s = P.Skin,
	B = P.Robe,
	w = P.Sash,
	L = P.Steel,
	g = P.Hilt,
	b = P.Bone,
}

-- Hollow eyes: black sclera, gold iris, set in a white mask outline.
Config.Sprites = {}

Config.Sprites.EyeClosed = {
	"...............",
	"...............",
	"...............",
	"WWWWWWWWWWWWWWW",
	"...............",
	"...............",
	"...............",
}

Config.Sprites.EyeHalf = {
	"...............",
	"...............",
	"..WWWWWWWWWWW..",
	"WWkkkYYdYYkkkWW",
	"..WWWWWWWWWWW..",
	"...............",
	"...............",
}

Config.Sprites.EyeOpen = {
	"....WWWWWWW....",
	"..WWkkkkkkkWW..",
	".WkkkYYYYYkkkW.",
	"WkkkYYOdOYYkkkW",
	".WkkkYYYYYkkkW.",
	"..WWkkkkkkkWW..",
	"....WWWWWWW....",
}

-- The player's soul reaper: black robe, white sash, blade held low.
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

-- A masked hollow.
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

-- Montage shots, in order. Each "Scene" name maps to a builder in the
-- sequence script. Captions sit at the bottom like the reference trailer.
Config.Montage = {
	{ Scene = "Rooftop", Caption = "AWAKEN YOUR SOUL" },
	{ Scene = "Chapters", Caption = "PROGRESS THROUGH THE STORY" },
	{ Scene = "Training", Caption = "TRAIN YOUR SPIRIT" },
	{ Scene = "Hunt", Caption = "HUNT THE HOLLOWS" },
	{ Scene = "Split", Caption = "WIN BATTLES" },
}

Config.Chapters = {
	{ Number = "01", Name = "THE FIRST HOLLOW", Missions = "04 MISSIONS" },
	{ Number = "02", Name = "SPIRIT ACADEMY", Missions = "06 MISSIONS" },
	{ Number = "03", Name = "THE BROKEN SEAL", Missions = "05 MISSIONS" },
	{ Number = "04", Name = "BEYOND THE GATE", Missions = "08 MISSIONS" },
}

Config.Stats = {
	{ Name = "SPIRIT", Value = 0.82, Color = P.Spirit },
	{ Name = "BLADE", Value = 0.64, Color = P.Steel },
	{ Name = "SPEED", Value = 0.71, Color = P.Gold },
	{ Name = "RESOLVE", Value = 0.55, Color = P.Blood },
}

return Config
