-- Hollow Pixel: character customization for the chosen race.
-- Options come from Config.Races[n].Options and are palette swaps on the
-- race's pixel sprite (plus an aura colour). The race stays visible in the
-- preview and the header. "CHANGE RACE" goes back to race select.
-- Controls: Up/Down (W/S, D-pad) pick a row, Left/Right (A/D) change it,
-- Enter/Space/gamepad A confirm, Backspace/gamepad B change race; or click.

local Config = require(script.Parent:WaitForChild("Config"))
local Pixel = require(script.Parent:WaitForChild("Pixel"))
local Stage = require(script.Parent:WaitForChild("Stage"))
local RaceSelect = require(script.Parent:WaitForChild("RaceSelect"))

local P = Config.Palette
local T = Config.Timing

local Customize = {}

export type Result = {
	action: "confirm" | "back",
	race: string?,
	choices: { [string]: number }?, -- option name -> choice index (1-based)
	colors: { [string]: Color3 }?, -- sprite key / "aura" -> colour
}

function Customize.run(stage: any, raceIndex: number): Result
	stage:setCinematic(false)
	local race = Config.Races[raceIndex]
	-- Illustrated races can't have per-part palette swaps (they are painted
	-- images), so only the aura option applies to them for now.
	local options = race.Options
	if Stage.hasImage(race.Sprite) then
		local auraOnly = {}
		for _, option in race.Options do
			if option.Key == "aura" then
				table.insert(auraOnly, option)
			end
		end
		options = auraOnly
	end
	local scene = stage:newScene(P.Black)
	Stage.gradient(scene, P.Black, Color3.fromRGB(24, 22, 30))

	local picks: { number } = {}
	for i = 1, #options do
		picks[i] = 1
	end

	local function currentColors(): { [string]: Color3 }
		local out: { [string]: Color3 } = {}
		for i, option in options do
			out[option.Key] = option.Choices[picks[i]]
		end
		return out
	end

	local function auraColor(): Color3
		return currentColors().aura or race.Accent
	end

	---------------------------------------------------------------- preview
	local previewGlow = Instance.new("Frame")
	previewGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	previewGlow.Position = UDim2.fromScale(0.72, 0.5)
	previewGlow.Size = UDim2.fromScale(0.5, 0.86)
	previewGlow.BackgroundColor3 = auraColor()
	previewGlow.BackgroundTransparency = 0.35
	previewGlow.BorderSizePixel = 0
	previewGlow.ZIndex = 2
	previewGlow.Parent = scene
	local glowShape = Instance.new("UIGradient")
	glowShape.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	glowShape.Parent = previewGlow

	local preview, previewStroke = Stage.panel(scene, UDim2.fromScale(0.5, 0.1), UDim2.fromScale(0.44, 0.74), 3)
	preview.ClipsDescendants = true
	previewStroke.Color = race.Accent
	previewStroke.Thickness = 4
	RaceSelect.backdrop(preview, race.Backdrop, 3)

	local raceBanner = Stage.label(preview, race.Name, UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.6, 0.06), race.Accent, 6)
	local raceStroke = Instance.new("UIStroke")
	raceStroke.Thickness = 2
	raceStroke.Color = Color3.new(0, 0, 0)
	raceStroke.Parent = raceBanner

	local previewSprite: GuiObject? = nil
	local function rebuildPreview()
		if previewSprite then
			previewSprite:Destroy()
		end
		local s = RaceSelect.characterSprite(race, currentColors())
		s.Parent = preview
		Stage.place(s, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.94), UDim2.fromScale(0.7, 0.7), 5)
		previewSprite = s
		Pixel.tween(previewGlow, T.MenuTween, { BackgroundColor3 = auraColor() })
	end
	rebuildPreview()

	-- Aura particles that always use the current aura colour.
	task.spawn(function()
		local rng = Random.new()
		while stage:alive(preview) do
			local size = rng:NextInteger(1, 2) * 4
			local p = Instance.new("Frame")
			p.BorderSizePixel = 0
			p.BackgroundColor3 = auraColor()
			p.Size = UDim2.fromOffset(size, size)
			p.Position = UDim2.fromScale(rng:NextNumber(0.3, 0.7), 0.95)
			p.ZIndex = 4
			p.Parent = preview
			local life = rng:NextNumber(1, 1.8)
			Pixel.tween(p, life, {
				Position = UDim2.fromScale(p.Position.X.Scale + rng:NextNumber(-0.05, 0.05), rng:NextNumber(0.2, 0.5)),
				BackgroundTransparency = 1,
			}, Enum.EasingStyle.Linear)
			task.delay(life, function()
				p:Destroy()
			end)
			task.wait(0.06)
		end
	end)

	---------------------------------------------------------------- options
	local menu = Stage.panel(scene, UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.4, 0.74), 3)
	Stage.label(menu, "CUSTOMIZE", UDim2.fromScale(0.06, 0.04), UDim2.fromScale(0.6, 0.06), P.White, 5)
	local badge = Stage.label(menu, "RACE: " .. race.Name, UDim2.fromScale(0.06, 0.12), UDim2.fromScale(0.88, 0.04), race.Accent, 5)
	badge.TextXAlignment = Enum.TextXAlignment.Left

	type Row = {
		frame: Frame,
		stroke: UIStroke,
		swatch: Frame?,
		count: TextLabel?,
	}
	local rows: { Row } = {}
	local rowHeight = 0.09
	local top = 0.2

	local focusedRow = 1
	local done: Result? = nil

	local function refreshRow(i: number)
		local row = rows[i]
		local option = options[i]
		if row and option and row.swatch and row.count then
			row.swatch.BackgroundColor3 = option.Choices[picks[i]]
			row.count.Text = string.format("%d/%d", picks[i], #option.Choices)
		end
	end

	local function setFocus(i: number)
		focusedRow = math.clamp(i, 1, #options + 2)
		for r, row in rows do
			local on = r == focusedRow
			row.stroke.Color = on and race.Accent or Color3.fromRGB(70, 70, 80)
			row.stroke.Thickness = on and 3 or 1
			row.frame.BackgroundTransparency = on and 0 or 0.4
		end
	end

	local function change(i: number, delta: number)
		local option = options[i]
		if not option then
			return
		end
		local n = #option.Choices
		picks[i] = ((picks[i] - 1 + delta) % n) + 1
		stage:playSound(Config.Sounds.UiMove, 0.4)
		refreshRow(i)
		rebuildPreview()
	end

	local function confirm()
		if done then
			return
		end
		local choices: { [string]: number } = {}
		for i, option in options do
			choices[option.Name] = picks[i]
		end
		stage:playSound(Config.Sounds.UiSelect, 0.7)
		stage:flash(auraColor(), 0.05, 0.05, 0.4)
		done = { action = "confirm", race = race.Id, choices = choices, colors = currentColors() }
	end

	local function back()
		if done then
			return
		end
		stage:playSound(Config.Sounds.UiMove, 0.4)
		done = { action = "back" }
	end

	local function makeRow(i: number, y: number): Row
		local frame, stroke = Stage.panel(menu, UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, rowHeight - 0.015), 4)
		frame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
		local hit = Instance.new("TextButton")
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Parent = frame
		hit.MouseEnter:Connect(function()
			setFocus(i)
		end)
		return { frame = frame, stroke = stroke, hit = hit } :: any
	end

	for i, option in options do
		local row = makeRow(i, top + (i - 1) * rowHeight)
		Stage.label(row.frame, option.Name, UDim2.fromScale(0.05, 0.3), UDim2.fromScale(0.36, 0.4), P.White, 6)

		local left = Stage.button(row.frame, "<", UDim2.fromScale(0.44, 0.15), UDim2.fromScale(0.1, 0.7), 7)
		local swatch = Instance.new("Frame")
		swatch.BorderSizePixel = 0
		swatch.Position = UDim2.fromScale(0.57, 0.2)
		swatch.Size = UDim2.fromScale(0.12, 0.6)
		swatch.ZIndex = 6
		swatch.Parent = row.frame
		local swatchStroke = Instance.new("UIStroke")
		swatchStroke.Color = P.White
		swatchStroke.Thickness = 1
		swatchStroke.Parent = swatch
		local right = Stage.button(row.frame, ">", UDim2.fromScale(0.72, 0.15), UDim2.fromScale(0.1, 0.7), 7)
		local count = Stage.label(row.frame, "", UDim2.fromScale(0.84, 0.32), UDim2.fromScale(0.14, 0.36), P.Bone, 6)

		left.Activated:Connect(function()
			setFocus(i)
			change(i, -1)
		end)
		right.Activated:Connect(function()
			setFocus(i)
			change(i, 1)
		end)
		left.MouseEnter:Connect(function()
			setFocus(i)
		end)
		right.MouseEnter:Connect(function()
			setFocus(i)
		end)

		row.swatch = swatch
		row.count = count
		rows[i] = row
		refreshRow(i)
	end

	-- Two action rows under the options.
	local actionsTop = top + #options * rowHeight + 0.04
	local backIndex = #options + 1
	local confirmIndex = #options + 2

	local backRow = makeRow(backIndex, actionsTop)
	local backLabel = Stage.label(backRow.frame, "< CHANGE RACE", UDim2.fromScale(0.05, 0.3), UDim2.fromScale(0.9, 0.4), P.Bone, 6)
	backLabel.TextXAlignment = Enum.TextXAlignment.Center
	;(backRow :: any).hit.Activated:Connect(back)
	rows[backIndex] = backRow

	local confirmRow = makeRow(confirmIndex, actionsTop + rowHeight)
	local confirmLabel = Stage.label(confirmRow.frame, "CONFIRM", UDim2.fromScale(0.05, 0.3), UDim2.fromScale(0.9, 0.4), race.Accent, 6)
	confirmLabel.TextXAlignment = Enum.TextXAlignment.Center
	;(confirmRow :: any).hit.Activated:Connect(confirm)
	rows[confirmIndex] = confirmRow

	local hint = Stage.label(scene, Config.Hints.Customize, UDim2.fromScale(0.5, 0.9), UDim2.fromScale(0.9, 0.025), P.Bone, 10)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.TextXAlignment = Enum.TextXAlignment.Center

	stage:onAction(function(action)
		if action == "up" then
			setFocus(if focusedRow <= 1 then confirmIndex else focusedRow - 1)
		elseif action == "down" then
			setFocus(if focusedRow >= confirmIndex then 1 else focusedRow + 1)
		elseif action == "left" then
			change(focusedRow, -1)
		elseif action == "right" then
			change(focusedRow, 1)
		elseif action == "back" then
			back()
		elseif action == "confirm" then
			if focusedRow == backIndex then
				back()
			elseif focusedRow == confirmIndex then
				confirm()
			else
				setFocus(confirmIndex)
			end
		end
	end)

	setFocus(1)
	while done == nil do
		task.wait()
	end
	stage:onAction(nil)
	task.wait(0.3)
	return done :: Result
end

return Customize
