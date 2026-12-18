--!strict
-- Hollow Pixel: tiny pixel-art toolkit built from GUI Frames.
-- Sprites are lists of strings; each character is a colour key.
-- Horizontal runs of the same colour are merged into one Frame,
-- so even big sprites stay cheap.

local TweenService = game:GetService("TweenService")

local Pixel = {}

export type Grid = { string }

-- Builds a Frame holding the sprite. The frame keeps the sprite's aspect
-- ratio, so you only set its height (or width) with Scale.
function Pixel.sprite(rows: Grid, colors: { [string]: Color3 }, parent: Instance?): Frame
	local h = #rows
	local w = #rows[1]

	local canvas = Instance.new("Frame")
	canvas.Name = "Sprite"
	canvas.BackgroundTransparency = 1
	canvas.BorderSizePixel = 0

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = w / h
	aspect.Parent = canvas

	for y, row in rows do
		local x = 1
		while x <= w do
			local key = string.sub(row, x, x)
			local color = colors[key]
			if color then
				local runEnd = x
				while runEnd < w and string.sub(row, runEnd + 1, runEnd + 1) == key do
					runEnd += 1
				end
				local px = Instance.new("Frame")
				px.BorderSizePixel = 0
				px.BackgroundColor3 = color
				px.Position = UDim2.fromScale((x - 1) / w, (y - 1) / h)
				-- +1 pixel overlap hides seams from scale rounding.
				px.Size = UDim2.new((runEnd - x + 1) / w, 1, 1 / h, 1)
				px.Parent = canvas
				x = runEnd + 1
			else
				x += 1
			end
		end
	end

	if parent then
		canvas.Parent = parent
	end
	return canvas
end

-- Builds a grid procedurally: fn(x, y) returns a colour key or nil.
function Pixel.generate(w: number, h: number, fn: (number, number) -> string?): Grid
	local rows: Grid = {}
	for y = 1, h do
		local chars: { string } = {}
		for x = 1, w do
			chars[x] = fn(x, y) or "."
		end
		rows[y] = table.concat(chars)
	end
	return rows
end

-- A filled pixel circle (moons, orbs).
function Pixel.circle(size: number, key: string, shadeKey: string?): Grid
	local r = size / 2
	return Pixel.generate(size, size, function(x, y)
		local dx, dy = x - 0.5 - r, y - 0.5 - r
		local d = math.sqrt(dx * dx + dy * dy)
		if d <= r then
			if shadeKey and dx + dy > r * 0.55 then
				return shadeKey
			end
			return key
		end
		return nil
	end)
end

-- A crescent: a circle with an offset circle bitten out of it.
function Pixel.crescent(size: number, key: string, edgeKey: string): Grid
	local r = size / 2
	return Pixel.generate(size, size, function(x, y)
		local dx, dy = x - 0.5 - r, y - 0.5 - r
		local outer = math.sqrt(dx * dx + dy * dy)
		local bx, by = dx + r * 0.42, dy
		local inner = math.sqrt(bx * bx + by * by)
		if outer <= r and inner > r * 0.86 then
			if outer > r - 1.5 or inner < r * 0.86 + 1.5 then
				return edgeKey
			end
			return key
		end
		return nil
	end)
end

-- A city skyline: random blocky towers with lit windows.
function Pixel.skyline(w: number, h: number, seed: number): Grid
	local rng = Random.new(seed)
	local heights: { number } = {}
	local x = 1
	while x <= w do
		local width = rng:NextInteger(3, 7)
		local height = rng:NextInteger(math.floor(h * 0.3), h)
		for i = x, math.min(w, x + width - 1) do
			heights[i] = height
		end
		x += width
	end
	local windowRng = Random.new(seed + 1)
	local lit: { boolean } = {}
	for i = 1, w * h do
		lit[i] = windowRng:NextNumber() < 0.12
	end
	return Pixel.generate(w, h, function(px, py)
		local top = h - heights[px] + 1
		if py < top then
			return nil
		end
		if py > top + 1 and px % 2 == 0 and py % 3 == 0 and lit[(py - 1) * w + px] then
			return "Y"
		end
		return "k"
	end)
end

-- A copy of a colour table with some keys replaced (palette swaps).
function Pixel.colorsWith(base: { [string]: Color3 }, overrides: { [string]: Color3 }?): { [string]: Color3 }
	local out = table.clone(base)
	if overrides then
		for key, color in overrides do
			out[key] = color
		end
	end
	return out
end

-- A colour table that paints every key of the sprite one flat colour
-- (silhouettes for lightning and impact frames).
function Pixel.silhouetteColors(rows: Grid, color: Color3): { [string]: Color3 }
	local out: { [string]: Color3 } = {}
	for _, row in rows do
		for i = 1, #row do
			local key = string.sub(row, i, i)
			if key ~= "." then
				out[key] = color
			end
		end
	end
	return out
end

-- A one-pixel ring outline (shockwaves, flash-step bursts).
function Pixel.ring(size: number, key: string): Grid
	local r = size / 2
	return Pixel.generate(size, size, function(x, y)
		local dx, dy = x - 0.5 - r, y - 0.5 - r
		local d = math.sqrt(dx * dx + dy * dy)
		if d <= r and d > r - 1.2 then
			return key
		end
		return nil
	end)
end

-- Ruined white-walled compounds: long pale walls with dark tiled roof caps.
-- Some sections are intact, others are smashed into jagged stumps with
-- cracks. Keys: G wall, x wall shadow/crack, D roof.
function Pixel.ruins(w: number, h: number, seed: number): Grid
	local rng = Random.new(seed)
	local top: { number } = {} -- first wall row per column
	local roof: { boolean } = {} -- column has a roof cap
	local x = 1
	while x <= w do
		local width = rng:NextInteger(6, 14)
		local broken = rng:NextNumber() < 0.55
		local base = rng:NextInteger(math.floor(h * 0.35), math.floor(h * 0.75))
		for i = x, math.min(w, x + width - 1) do
			if broken then
				top[i] = math.clamp(h - base + rng:NextInteger(-3, 4), 2, h)
				roof[i] = false
			else
				top[i] = h - base
				roof[i] = true
			end
		end
		x += width
	end
	local crackRng = Random.new(seed + 7)
	local cracks: { boolean } = {}
	for i = 1, w * h do
		cracks[i] = crackRng:NextNumber() < 0.05
	end
	return Pixel.generate(w, h, function(px, py)
		local t = top[px]
		if py < t then
			return nil
		end
		if roof[px] and py <= t + 1 then
			return "D"
		end
		if cracks[(py - 1) * w + px] or py >= h - 1 then
			return "x"
		end
		if roof[px] and py == t + 2 then
			return "x" -- shadow under the eaves
		end
		return "G"
	end)
end

-- Rolling dunes (Hollow card backdrop). Key: n.
function Pixel.dunes(w: number, h: number, seed: number): Grid
	local rng = Random.new(seed)
	local phase = rng:NextNumber(0, math.pi * 2)
	return Pixel.generate(w, h, function(x, y)
		local surface = h * 0.45 + math.sin(x / w * math.pi * 2.2 + phase) * h * 0.18
		if y >= surface then
			return "n"
		end
		return nil
	end)
end

function Pixel.tween(obj: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tween = TweenService:Create(
		obj,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tween:Play()
	return tween
end

-- Fades every Frame inside a sprite (sprites are made of many frames).
function Pixel.fadeSprite(sprite: Instance, time: number, transparency: number)
	for _, child in sprite:GetChildren() do
		if child:IsA("Frame") then
			Pixel.tween(child, time, { BackgroundTransparency = transparency })
		end
	end
end

function Pixel.setSpriteTransparency(sprite: Instance, transparency: number)
	for _, child in sprite:GetChildren() do
		if child:IsA("Frame") then
			child.BackgroundTransparency = transparency
		end
	end
end

return Pixel
