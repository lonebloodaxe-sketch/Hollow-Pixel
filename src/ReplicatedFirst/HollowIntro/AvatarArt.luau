--!strict
-- Hollow Pixel: pixel art for the universal avatar (generated data; edit
-- freely, every row of a pose must keep the same width).
--
-- One body is shared by every race. It is built from layers:
--   body pose  (Poses)   outline, skin, top, belt, trousers, boots, blade
--   outfit     (Coat / Scarf overlays, or none)
--   hair       (Hair styles, placed from the pose's head anchor)
-- Colour keys (see Avatar.luau for which ones the player can change):
--   k outline  s skin  S skin shade  e eyes
--   c outfit   C outfit shade   a accent (sash/scarf)  b accent shade (belt)
--   p trousers P trousers shade  f boots  F boots shade
--   L blade    l blade shade     g hilt    G guard
--   h hair     H hair shade
-- "." is transparent.

local AvatarArt = {}

AvatarArt.Poses = {
	Idle = {
		"..............................",
		"..............................",
		"...........kkkkkk.............",
		"..........kssssssk............",
		".........kssssssssk...........",
		".........kssssssssk...........",
		".........kSsssessek...........",
		".........kSsssessek...........",
		".........kSSsssssssk..........",
		"..........kSSssssk............",
		"...........kkSSskk............",
		"............kSSk..............",
		".........kkkcaacckkk..........",
		"........kccccaaccccck.........",
		".......kcCcccaacccCcck........",
		".......kcCccccaaccCccck.......",
		".......kcCkccccaacCkccck......",
		"......kcCk.kccccaakk.kcck.....",
		"......kSk..kbbbbbbbk..kSSk....",
		"......kSSk.kbbbbbbbk..kSSkk...",
		".......kk.kppppPpppk...kkgGk..",
		"..........kpppPPpppk....kGLk..",
		"..........kppPkkPppk.....kLlk.",
		".........kpppPk.kPppk.....kLlk",
		".........kppPk..kPppk......kLk",
		".........kppPk...kPppk......kk",
		"........kpppk....kPppk........",
		"........kppPk.....kPpk........",
		"........kpPk......kPppk.......",
		"........kppk......kPppk.......",
		".......kffFk.......kfffk......",
		"......kfffFk.......kffffk.....",
		"......kffffFk......kfffffk....",
		"......kkkkkkk......kkkkkkk....",
	},
	Windup = {
		"..............................",
		"...................kk.........",
		"..........kkkkkk..kLLk........",
		".........kssssssk.kLlk........",
		"........kssssssssk.kLlk.......",
		"........kssssssssk..kLlk......",
		"........kSsssessek...kLlk.....",
		"........kSsssessek....kLlk....",
		"........kSSsssssssk....kLk....",
		".........kSSssssk.....kGGk....",
		"..........kkSSskk...kkkgk.....",
		"...........kSSk....kSSkk......",
		"........kkkcaacckkkSSk........",
		".......kccccaacccccck.........",
		"......kcCcccaacccCcck.........",
		"......kcCccccaaccCcck.........",
		"......kcCkccccaacCcck.........",
		".....kcCk.kccccaakkk..........",
		".....kSk..kbbbbbbbk...........",
		".....kSSk.kbbbbbbbk...........",
		"......kk.kppppPpppk...........",
		".........kpppPPpppk...........",
		".........kppPkkPppk...........",
		"........kpppPk.kPppk..........",
		".......kpppPk...kPppk.........",
		".......kppPk.....kPppk........",
		"......kpppk.......kPppk.......",
		"......kppPk........kPpk.......",
		".....kpPPk.........kPppk......",
		".....kppk..........kPppk......",
		"....kffFk...........kfffk.....",
		"...kfffFk...........kffffk....",
		"...kffffFk..........kfffffk...",
		"...kkkkkkk..........kkkkkkk...",
	},
	Strike = {
		"..............................",
		"..............................",
		"............kkkkkk............",
		"...........kssssssk...........",
		"..........kssssssssk..........",
		"..........kssssssssk..........",
		"..........kSsssessek..........",
		"..........kSsssessek..........",
		"..........kSSsssssssk.........",
		"...........kSSssssk...........",
		"............kkSSskk...........",
		".............kSSk.............",
		"..........kkkcaacckkkkk.......",
		".........kccccaacccccSSkkkkkkk",
		"........kcCcccaacccckSSkgGLLLl",
		".......kcCccccaaccCck.kkkkkkkk",
		".......kcCkccccaacCck.........",
		"......kcCk.kccccaakk..........",
		"......kSk..kbbbbbbbk..........",
		"......kSSk.kbbbbbbbk..........",
		".......kk.kppppPpppk..........",
		"..........kpppPPppppk.........",
		".........kppPkk.kPpppk........",
		"........kpppPk...kPpppk.......",
		".......kpppPk.....kPpppk......",
		"......kpppPk.......kPpppk.....",
		".....kpppk..........kPppk.....",
		".....kppPk...........kPpk.....",
		"....kpPPk............kPppk....",
		"....kppk.............kPppk....",
		"...kffFk..............kfffk...",
		"..kfffFk..............kffffk..",
		"..kffffFk.............kfffffk.",
		"..kkkkkkk.............kkkkkkk.",
	},
}

-- Top-left of the head outline in each pose (0-based column, row).
AvatarArt.HeadAnchor = {
	Idle = Vector2.new(11, 2),
	Windup = Vector2.new(10, 2),
	Strike = Vector2.new(12, 2),
}

-- Last row (1-based) that moves on the idle breathing frame.
AvatarArt.BreatheRow = 19

-- Hair styles: offset from the head anchor, then the rows.
AvatarArt.Hair = {
	{ Name = "SPIKED", Offset = Vector2.new(-3, -2), Rows = {
		"....k.kk.k....",
		"...khkhhkhk...",
		"..khhhhhhhhk..",
		".khhHhhhhhhhk.",
		"khhHhhhhhhhhhk",
		".kHhhhhhhhhhkk",
		".kHhk.........",
		"..kHk.........",
		"...k..........",
	} },
	{ Name = "SWEPT", Offset = Vector2.new(-3, -1), Rows = {
		"...kkkkkkk.....",
		"..khhhhhhhkk...",
		".khhHhhhhhhhk..",
		"khhHhhhhhhhhhk.",
		"khHhhhhhhhhk...",
		"kHhhk..........",
		"kHhk...........",
		"kHhk...........",
		"kHk............",
		".k.............",
	} },
	{ Name = "TIED", Offset = Vector2.new(-3, -2), Rows = {
		"...............",
		"...kkkkkkkk....",
		"..khhhhhhhhk...",
		".khHhhhhhhhhk..",
		"kkhHhhhhhhhhhk.",
		"khkHhhhhhhhhk..",
		"khkHhk.........",
		"kHk.kk.........",
		"kHhk...........",
		".kHhk..........",
		"..kHk..........",
		"...k...........",
	} },
	{ Name = "SHORT", Offset = Vector2.new(-2, -1), Rows = {
		"..kkkkkkk....",
		".khhhhhhhk...",
		"khHhhhhhhhk..",
		"kHhhhhhhhhhk.",
		"kHhkhhhkhkk..",
		".kk.kk.k.....",
	} },
}

-- Outfit overlays. Scarf: offset from the head anchor. Coat: per pose,
-- placed at the given top-left (0-based) of the pose grid.
AvatarArt.Scarf = { Offset = Vector2.new(-1, 9), Rows = {
		"..kkkkkkk....",
		".kaaaaaaak...",
		"kaabaaaaaak..",
		".kkkkaabkk...",
		"....kabk.....",
		"....kbak.....",
		"....kabk.....",
		".....kk......",
	} }

AvatarArt.Coat = {
	Idle = { At = Vector2.new(0, 20), Rows = {
			"......kCccccccccccccccck......",
			".........kCcccccccccccck......",
			".........kCcccccccccccck......",
			"........kCccck.kccccck........",
			".......kCccck..kcccccck.......",
			".......kCccck...kcccccck......",
			"......kCccck....kcccccck......",
			"......kCccck.....kccccck......",
			"......kaaak......kaaaaak......",
			"......kkkkk.......kkkkkk......",
		} },
	Windup = { At = Vector2.new(0, 20), Rows = {
			".....kCcccccccccccck..........",
			"........kCccccccccck..........",
			"........kCccccccccck..........",
			".......kCccck.kccccck.........",
			".....kCcccck..kccccccck.......",
			".....kCcccck...kccccccck......",
			"....kCcccck....kcccccccck.....",
			"....kCcccck.....kccccccck.....",
			"...kaaaaak......kaaaaaaaak....",
			"...kkkkkkk.......kkkkkkkkk....",
		} },
	Strike = { At = Vector2.new(0, 20), Rows = {
			"......kCcccccccccccck.........",
			".........kCcccccccccck........",
			"........kCcccccccccccck.......",
			".......kCcccck.kccccccck......",
			".....kCccccck..kccccccccck....",
			"....kCcccccck...kccccccccck...",
			"...kCcccccck....kccccccccck...",
			"...kCcccccck.....kcccccccck...",
			"..kaaaaaaak......kaaaaaaaaak..",
			"..kkkkkkkkk.......kkkkkkkkkk..",
		} },
}

return AvatarArt
