-- Hollow Pixel: opening intro, race select and customization.
-- Lives in ReplicatedFirst so it shows before the rest of the game loads.
--
-- Flow:
--   1. Title over the illustrated map       (Battle.title)
--   2. KAZEA's opening on the rainy sky,    (Battle.fight)
--      one CLASH button, scripted clash, white-out. Cannot be lost.
--   3. Race select: Shinigami / Hollow / Quincy by emblem (RaceSelect.run)
--   4. Character customization, with Back to race  (Customize.run)
--   5. Finish: fade out, restore CoreGui, signal completion
--
-- SKIP (button, Tab, gamepad Y) jumps from the title or opening straight to
-- race select. Race select and customization cannot be skipped, but any
-- script error falls through to finish() so the overlay never traps anyone.
--
-- Completion signal (unchanged from the first intro):
--   * Player attribute "IntroFinished" = true
--   * ReplicatedFirst.IntroFinished (BindableEvent) fires with the selection
--     table, or nil if the intro was disabled or failed.
-- The selection is also put on the player as attributes "Race" (string) and
-- "Customization" (JSON: { race, look, appearance }, see docs/intro.md). These are client-side only: they are NOT saved
-- and the server cannot see them. See docs/intro.md for the server hook.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Config = require(script:WaitForChild("Config"))
local Pixel = require(script:WaitForChild("Pixel"))
local Stage = require(script:WaitForChild("Stage"))
local Battle = require(script:WaitForChild("Battle"))
local RaceSelect = require(script:WaitForChild("RaceSelect"))
local Customize = require(script:WaitForChild("Customize"))
local Character = require(script:WaitForChild("Character"))

local finishedEvent = Instance.new("BindableEvent")
finishedEvent.Name = "IntroFinished"
finishedEvent.Parent = ReplicatedFirst

local player = Players.LocalPlayer

if not Config.Enabled then
	player:SetAttribute("IntroFinished", true)
	finishedEvent:Fire(nil)
	return
end

ReplicatedFirst:RemoveDefaultLoadingScreen()

local function setCoreGui(enabled: boolean)
	-- SetCoreGuiEnabled can fail very early in startup; retry a few times.
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, enabled) then
				return
			end
			task.wait(0.2)
		end
	end)
end
setCoreGui(false)

local stage = Stage.new()

---------------------------------------------------------------------------
-- Finish
---------------------------------------------------------------------------

local finished = false

local function finish(selection: Customize.Result?)
	if finished then
		return
	end
	finished = true
	stage:onAction(nil)
	stage:stopShake()

	local payload = nil
	if selection and selection.action == "confirm" and selection.look then
		local raceId = selection.race or "Shinigami"
		local look = Character.sanitize(selection.look, raceId)
		payload = { race = selection.race, look = look, appearance = Character.describe(look, raceId) }
		-- Client-side only. Nothing here is saved.
		player:SetAttribute("Race", selection.race)
		player:SetAttribute("Customization", HttpService:JSONEncode(payload))

		-- INTEGRATION POINT: a future server script can create this
		-- RemoteEvent, validate the payload and save it with DataStoreService.
		local remote = ReplicatedStorage:FindFirstChild(Config.SubmitRemoteName)
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer(payload)
		end
	end

	local fade = Instance.new("Frame")
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 50
	fade.Parent = stage.gui
	Pixel.tween(fade, 0.6, { BackgroundTransparency = 0 })
	stage:stopLoops(0.8)
	task.wait(0.7)
	-- Reveal the world underneath, then drop the cover.
	stage.scanlines.Visible = false
	stage.vignette.Visible = false
	stage.stage.Visible = false
	stage.caption.Visible = false
	stage.skipButton.Visible = false
	stage.flashFrame.Visible = false
	Pixel.tween(fade, 0.6, { BackgroundTransparency = 1 })
	task.wait(0.6)
	stage:destroy()
	setCoreGui(true)
	player:SetAttribute("IntroFinished", true)
	finishedEvent:Fire(payload)
end

local function guarded(fn: () -> ())
	local ok, err = xpcall(fn, debug.traceback)
	if not ok then
		warn("[HollowIntro] intro failed, closing overlay:", err)
		task.spawn(finish, nil)
	end
end

---------------------------------------------------------------------------
-- Menus: race select <-> customization until the player confirms
---------------------------------------------------------------------------

local inMenus = false

local function menus()
	inMenus = true
	stage.skipButton.Visible = false
	stage:stopShake()
	stage:hideCaption()
	-- Come out of the white-out (or wherever a skip left the screen).
	Pixel.tween(stage.flashFrame, Config.Timing.ScreenFade, { BackgroundTransparency = 1 })

	stage.flashFrame:ClearAllChildren()

	local raceIndex = 1
	local look: Character.Look? = nil
	while true do
		raceIndex = RaceSelect.run(stage, raceIndex)
		local result = Customize.run(stage, raceIndex, look)
		if result.action == "confirm" then
			finish(result)
			return
		end
		look = result.look
	end
end

---------------------------------------------------------------------------
-- Run
---------------------------------------------------------------------------

local function run()
	stage:playSound(Config.Sounds.Music, 0.5, true)
	Battle.title(stage)
	Battle.fight(stage)
	menus()
end

local sequence = task.spawn(guarded, run)

local function skip()
	if inMenus or finished then
		return
	end
	inMenus = true
	task.cancel(sequence)
	stage:onAction(nil)
	-- Keep the music, drop the battle's rain loop.
	for i = #stage.loops, 1, -1 do
		local sound = stage.loops[i]
		if sound.SoundId == Config.Sounds.Rain then
			sound:Destroy()
			table.remove(stage.loops, i)
		end
	end
	stage.flashFrame.BackgroundColor3 = Config.Palette.Black
	stage.flashFrame.BackgroundTransparency = 0
	task.spawn(guarded, menus)
end

stage.skipButton.Activated:Connect(skip)
UserInputService.InputBegan:Connect(function(input)
	if Stage.toAction(input) == "skip" then
		skip()
	end
end)
