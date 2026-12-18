--!strict
-- Hollow Pixel: the universal avatar.
-- Every race uses this same body. It is composed from layers in
-- AvatarArt (body pose, outfit overlay, hair overlay) and coloured from
-- Config.Avatar. Idle (breathing) and slash are frame animations: each
-- frame is pre-built once and shown or hidden, so swapping frames is cheap.
--
-- Rigged 3D animation is not part of this project. Config.Avatar.AnimationIds
-- and Avatar.playRigAnimation are the integration point for when it is.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local AvatarArt = require(script.Parent:WaitForChild("AvatarArt"))

local A = Config.Avatar

-- Looked up by name, so give them indexers.
local Poses = AvatarArt.Poses :: { [string]: { string } }
local HeadAnchor = AvatarArt.HeadAnchor :: { [string]: Vector2 }
local Coat = AvatarArt.Coat :: { [string]: { At: Vector2, Rows: { string } } }
local AnimationIds = A.AnimationIds :: { [string]: string }

local Avatar = {}

-- Indices into AvatarArt.Hair and the Config.Avatar lists.
export type Look = {
	hair: number,
	hairColor: number,
	outfit: number,
	outfitColor: number,
	accent: number,
}

export type Controller = {
	root: Frame,
	slash: (self: Controller) -> number,
	setTransparency: (self: Controller, t: number) -> (),
	destroy: (self: Controller) -> (),
}

function Avatar.defaultLook(): Look
	return { hair = 1, hairColor = 1, outfit = 1, outfitColor = 1, accent = 1 }
end

-- Clamps a look read from outside (attributes, saved data) to valid indices.
function Avatar.sanitize(raw: any): Look
	local look = Avatar.defaultLook()
	if type(raw) ~= "table" then
		return look
	end
	local limits: { [string]: number } = {
		hair = #AvatarArt.Hair,
		hairColor = #A.HairColors,
		outfit = #A.Outfits,
		outfitColor = #A.OutfitColors,
		accent = #A.AccentColors,
	}
	for key, limit in limits do
		local v = raw[key]
		if type(v) == "number" and v >= 1 and v <= limit and v % 1 == 0 then
			(look :: any)[key] = v
		end
	end
	return look
end

local function toGrid(rows: { string }): { { string } }
	local grid = {}
	for y, row in rows do
		local line = {}
		for x = 1, #row do
			line[x] = string.sub(row, x, x)
		end
		grid[y] = line
	end
	return grid
end

-- Draws rows onto the grid with their top-left at (ox, oy), 0-based.
local function stamp(grid: { { string } }, rows: { string }, ox: number, oy: number)
	local h = #grid
	local w = #grid[1]
	for y, row in rows do
		local gy = oy + y
		if gy >= 1 and gy <= h then
			for x = 1, #row do
				local ch = string.sub(row, x, x)
				local gx = ox + x
				if ch ~= "." and gx >= 1 and gx <= w then
					grid[gy][gx] = ch
				end
			end
		end
	end
end

-- The composed rows of one pose for a look.
function Avatar.compose(pose: string, look: Look): { string }
	local base = Poses[pose]
	local grid = toGrid(base)
	local head = HeadAnchor[pose]
	local outfit = A.Outfits[look.outfit] or A.Outfits[1]

	if outfit.Layer == "Coat" then
		local coat = Coat[pose]
		if coat then
			stamp(grid, coat.Rows, coat.At.X, coat.At.Y)
		end
	elseif outfit.Layer == "Scarf" then
		stamp(grid, AvatarArt.Scarf.Rows, head.X + AvatarArt.Scarf.Offset.X, head.Y + AvatarArt.Scarf.Offset.Y)
	end

	local hair = AvatarArt.Hair[look.hair] or AvatarArt.Hair[1]
	stamp(grid, hair.Rows, head.X + hair.Offset.X, head.Y + hair.Offset.Y)

	local out = {}
	for y, line in grid do
		out[y] = table.concat(line)
	end
	return out
end

-- Idle breathing frame: the upper body sinks one pixel.
function Avatar.breathe(rows: { string }): { string }
	local out = table.clone(rows)
	local last = math.min(AvatarArt.BreatheRow, #rows)
	for y = last, 2, -1 do
		out[y] = rows[y - 1]
	end
	out[1] = string.rep(".", #rows[1])
	return out
end

-- Colour table for a look. overrides replaces individual keys (used for
-- the combat release glow).
function Avatar.colors(look: Look, overrides: { [string]: Color3 }?): { [string]: Color3 }
	local colors: { [string]: Color3 } = table.clone(A.BaseColors :: any)
	local hair = A.HairColors[look.hairColor] or A.HairColors[1]
	local outfit = A.OutfitColors[look.outfitColor] or A.OutfitColors[1]
	local accent = A.AccentColors[look.accent] or A.AccentColors[1]
	colors.h, colors.H = hair.Main, hair.Shade
	colors.c, colors.C = outfit.Main, outfit.Shade
	colors.a, colors.b = accent.Main, accent.Shade
	if overrides then
		for k, v in overrides do
			colors[k] = v
		end
	end
	return colors
end

-- Plain-data description of a look (for the IntroFinished payload).
function Avatar.describe(look: Look): { [string]: any }
	local function hex(c: Color3): string
		return "#" .. c:ToHex():upper()
	end
	return {
		hair = AvatarArt.Hair[look.hair].Name,
		outfit = A.Outfits[look.outfit].Name,
		hairColor = hex(A.HairColors[look.hairColor].Main),
		outfitColor = hex(A.OutfitColors[look.outfitColor].Main),
		accentColor = hex(A.AccentColors[look.accent].Main),
	}
end

-- Builds an animated avatar. The returned root keeps the sprite's aspect
-- ratio; size it by height with Stage.place. It idles until destroyed.
function Avatar.new(look: Look, overrides: { [string]: Color3 }?): Controller
	local colors = Avatar.colors(look, overrides)
	local idleRows = Avatar.compose("Idle", look)
	local w, h = #idleRows[1], #idleRows

	local root = Instance.new("Frame")
	root.Name = "Avatar"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = w / h
	aspect.Parent = root

	local frames: { [string]: Frame } = {}
	local function addFrame(name: string, rows: { string })
		local sprite = Pixel.sprite(rows, colors, root)
		sprite.Name = name
		sprite.Size = UDim2.fromScale(1, 1)
		sprite.Visible = false
		frames[name] = sprite
	end
	addFrame("Idle", idleRows)
	addFrame("Breathe", Avatar.breathe(idleRows))
	for _, step in A.Slash do
		if not frames[step.Pose] then
			addFrame(step.Pose, Avatar.compose(step.Pose, look))
		end
	end

	local current = "Idle"
	frames.Idle.Visible = true
	local function show(name: string)
		if frames[current] then
			frames[current].Visible = false
		end
		current = name
		frames[name].Visible = true
	end

	local alive = true
	local slashing = false

	task.spawn(function()
		local breathe = false
		while alive do
			task.wait(A.IdleFrameTime)
			if not alive then
				break
			end
			if not slashing then
				breathe = not breathe
				show(if breathe then "Breathe" else "Idle")
			end
		end
	end)

	local controller = {} :: any
	controller.root = root

	-- Plays the slash (does not yield). Returns its length in seconds.
	function controller.slash(_self: Controller): number
		local total = 0
		for _, step in A.Slash do
			total += step.Time
		end
		if slashing or not alive then
			return total
		end
		slashing = true
		task.spawn(function()
			for _, step in A.Slash do
				if not alive then
					return
				end
				show(step.Pose)
				task.wait(step.Time)
			end
			if alive then
				show("Idle")
			end
			slashing = false
		end)
		return total
	end

	function controller.setTransparency(_self: Controller, t: number)
		for _, sprite in frames do
			Pixel.setSpriteTransparency(sprite, t)
		end
	end

	function controller.destroy(_self: Controller)
		alive = false
		root:Destroy()
	end

	root.Destroying:Connect(function()
		alive = false
	end)

	return controller :: Controller
end

-- INTEGRATION POINT: plays Config.Avatar.AnimationIds[name] on a rigged
-- character's Animator. Does nothing (returns nil) while no id is set or
-- no animator is given, which is the case everywhere in this project.
function Avatar.playRigAnimation(animator: Animator?, name: string): AnimationTrack?
	local id = AnimationIds[name]
	if not animator or not id or id == "" then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track:Play()
	return track
end

return Avatar
