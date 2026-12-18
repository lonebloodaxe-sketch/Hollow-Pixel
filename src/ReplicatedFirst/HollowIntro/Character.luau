--!strict
-- Hollow Pixel: the player character.
-- Illustrated layers stacked in one frame: body, the race's clothing, then
-- hair tinted with ImageColor3 (the hair art is light silver). Every layer
-- is the same canvas (Config.Character.CanvasSize) so they line up exactly.
-- A Hollow player also picks a beast form (Config.HollowForms); it fights
-- as that beast until it evolves into an Arrancar.
-- Animation is code-driven: a slow breathing bob and a quick lunge.

local TweenService = game:GetService("TweenService")

local Config = require(script.Parent:WaitForChild("Config"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local Lineage = require(script.Parent:WaitForChild("Lineage"))

local C = Config.Character

local Character = {}

export type Look = {
	hair: number,
	hairColor: number,
	outfit: number, -- index into Config.Character.Clothing[race]
	form: number, -- index into Config.HollowForms (Hollow only)
	clan: string?, -- Config.Lineage.Clans Id (rolled)
	release: string?, -- Config.Lineage.Releases Id (rolled)
}

export type Controller = {
	root: Frame,
	slash: (self: Controller) -> (),
	setGlow: (self: Controller, color: Color3?) -> (),
	destroy: (self: Controller) -> (),
}

function Character.defaultLook(): Look
	return { hair = 1, hairColor = 1, outfit = 1, form = 1 }
end

function Character.outfits(raceId: string): { any }
	return (C.Clothing :: any)[raceId] or C.Clothing.Shinigami
end

-- Turns untrusted data (an attribute, a remote payload) into a valid look.
function Character.sanitize(raw: any, raceId: string): Look
	local look = Character.defaultLook()
	if type(raw) ~= "table" then
		return look
	end
	local function pick(value: any, count: number): number?
		if type(value) == "number" and value == math.floor(value) and value >= 1 and value <= count then
			return value
		end
		return nil
	end
	look.hair = pick(raw.hair, #C.Hair) or 1
	look.hairColor = pick(raw.hairColor, #C.HairColors) or 1
	look.outfit = pick(raw.outfit, #Character.outfits(raceId)) or 1
	look.form = pick(raw.form, #Config.HollowForms) or 1
	look.clan = if Lineage.find("clan", raw.clan) then raw.clan else nil
	look.release = if Lineage.find("release", raw.release) then raw.release else nil
	return look
end

-- Readable names for the selection (what the server hook receives).
function Character.describe(look: Look, raceId: string): { [string]: string }
	local out = {
		Hair = C.Hair[look.hair].Name,
		HairColor = C.HairColors[look.hairColor].Name,
		Outfit = Character.outfits(raceId)[look.outfit].Name,
	}
	if raceId == "Hollow" then
		out.HollowForm = Config.HollowForms[look.form].Id
	end
	local clan = Lineage.find("clan", look.clan)
	local release = Lineage.find("release", look.release)
	if clan then
		out.Clan = clan.Name
	end
	if release then
		out.Release = release.Name
	end
	return out
end

local function layer(parent: Instance, image: string, z: number, name: string): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = image
	img.ScaleType = Enum.ScaleType.Stretch
	img.ZIndex = z
	img.Parent = parent
	return img
end

-- A soft ring of light behind the figure (release / evolve state).
local function makeGlow(parent: Instance): { Frame }
	local discs = {}
	for i, t in { 0.86, 0.76, 0.66 } do
		local d = Instance.new("Frame")
		d.Name = "Glow"
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Position = UDim2.fromScale(0.5, 0.52)
		local s = 1.25 - (i - 1) * 0.25
		d.Size = UDim2.fromScale(s, s * 0.62)
		d.BackgroundTransparency = t
		d.BorderSizePixel = 0
		d.Visible = false
		d.ZIndex = 0
		d.Parent = parent
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = d
		discs[i] = d
	end
	return discs
end

-- Wraps a rig frame (the moving part) in a root (the placed part) with
-- breathing, lunge and glow.
local function controller(root: Frame, rig: Frame, facing: number): Controller
	local glow = makeGlow(root)
	local breath = TweenService:Create(
		rig,
		TweenInfo.new(C.BreathTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.fromScale(0, -C.BreathLift) }
	)
	breath:Play()

	local self = {} :: any
	self.root = root

	function self.slash(_: Controller)
		local out = TweenService:Create(rig, TweenInfo.new(C.LungeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(C.LungeDistance * facing, 0),
		})
		breath:Pause()
		out:Play()
		task.delay(C.LungeTime + 0.08, function()
			if rig.Parent then
				local back = TweenService:Create(rig, TweenInfo.new(C.LungeTime * 2), { Position = UDim2.fromScale(0, 0) })
				back:Play()
				back.Completed:Wait()
				if rig.Parent then
					breath:Play()
				end
			end
		end)
	end

	function self.setGlow(_: Controller, color: Color3?)
		for _, d in glow do
			d.Visible = color ~= nil
			if color then
				d.BackgroundColor3 = color
			end
		end
	end

	function self.destroy(_: Controller)
		breath:Cancel()
		root:Destroy()
	end

	return self :: Controller
end

local function shell(aspect: number): (Frame, Frame)
	local root = Instance.new("Frame")
	root.Name = "Character"
	root.BackgroundTransparency = 1
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = aspect
	ratio.Parent = root
	local rig = Instance.new("Frame")
	rig.Name = "Rig"
	rig.BackgroundTransparency = 1
	rig.Size = UDim2.fromScale(1, 1)
	rig.ZIndex = 1
	rig.Parent = root
	return root, rig
end

-- The humanoid figure. outfitImage overrides the clothing layer.
function Character.new(look: Look, raceId: string, outfitImage: string?): Controller
	local root, rig = shell(C.CanvasSize.X / C.CanvasSize.Y)
	layer(rig, C.Body, 1, "Body")
	local outfit = Character.outfits(raceId)[look.outfit] or Character.outfits(raceId)[1]
	layer(rig, outfitImage or outfit.Image, 2, "Clothing")
	local hair = layer(rig, C.Hair[look.hair].Image, 3, "Hair")
	hair.ImageColor3 = C.HairColors[look.hairColor].Color
	return controller(root, rig, 1)
end

-- A Hollow beast: imageKey is a Config.Images key. face: "right" for the
-- player's side, "left" for enemies. tint multiplies the art's colours.
function Character.beast(imageKey: string, face: string, tint: Color3?): Controller
	local root, rig = shell(1)
	local img = Stage.character(imageKey, { face = face, tint = tint })
	img.Size = UDim2.fromScale(1, 1)
	img.ZIndex = 1
	img.Parent = rig
	return controller(root, rig, if face == "left" then -1 else 1)
end

function Character.form(look: Look): any
	return Config.HollowForms[look.form] or Config.HollowForms[1]
end

-- One picker icon: part of the full figure seen through an image rect.
function Character.icon(parent: Instance, images: { { image: string, color: Color3? } }, rect: { Offset: Vector2, Size: Vector2 }, z: number): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = z
	frame.Parent = parent
	for i, entry in images do
		local img = layer(frame, entry.image, z + i, "Layer")
		img.ImageRectOffset = rect.Offset
		img.ImageRectSize = rect.Size
		if entry.color then
			img.ImageColor3 = entry.color
		end
	end
	return frame
end

return Character
