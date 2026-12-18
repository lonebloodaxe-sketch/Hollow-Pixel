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
