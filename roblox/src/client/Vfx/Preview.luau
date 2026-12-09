--!nonstrict
-- Local inspection window. The preview owns its camera and effect pool.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local Tuning = require(Shared.VfxTuning)
local Runtime = require(script.Parent.Runtime)
local Stage = require(script.Parent.PreviewStage)
local Styles = require(script.Parent.Styles)
local Telegraphs = require(script.Parent.Telegraphs)
local Timeline = require(script.Parent.PreviewTimeline)

local Preview = {}
local player = Players.LocalPlayer

local C = {
	bg = Color3.fromRGB(12, 14, 20),
	control = Color3.fromRGB(24, 27, 38),
	stroke = Color3.fromRGB(63, 67, 83),
	selected = Color3.fromRGB(54, 49, 39),
	text = Color3.fromRGB(226, 225, 222),
	muted = Color3.fromRGB(166, 173, 189),
	gold = Color3.fromRGB(232, 201, 138),
}

local ACTIONS = {
	{id = "strike", name = "УДАР"},
	{id = "heavy", name = "ТЯЖЁЛЫЙ"},
	{id = "technique", name = "ПРИЁМ"},
	{id = "ultimate", name = "УЛЬТА"},
	{id = "defense", name = "ЗАЩИТА"},
}

local gui, viewport, title, caption, status, fill, playButton, qualityButton, cameraButton, speedButton
local stage, runtime, styles, telegraphs, connection
local buildButtons, actionButtons = {}, {}
local selectedBuild = "crescent"
local selectedAction = "ultimate"
local quality = Tuning.DefaultQuality
local steps, duration, cursor, elapsed = {}, 0, 1, 0
local playing = false
local slow = false
local lastStatusAt = -1

local function make(class, parent, props)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function corner(target, radius)
	make("UICorner", target, { CornerRadius = UDim.new(0, radius) })
end

local function stroke(target, color)
	return make("UIStroke", target, { Color = color, Thickness = 1, Transparency = 0.2 })
end

local function text(parent, value, position, size, textSize, color)
	return make("TextLabel", parent, {
		BackgroundTransparency = 1,
		Position = position,
		Size = size,
		Text = value,
		Font = Enum.Font.GothamBold,
		TextSize = textSize,
		TextColor3 = color or C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

local function button(parent, value, position, size, onClick)
	local element = make("TextButton", parent, {
		Position = position,
		Size = size,
		Text = value,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		AutoButtonColor = true,
		BackgroundColor3 = C.control,
		TextColor3 = C.text,
		BorderSizePixel = 0,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	corner(element, 7)
	stroke(element, C.stroke)
	element.Activated:Connect(onClick)
	return element
end

local function refreshButtons()
	for id, element in buildButtons do
		local active = id == selectedBuild
		element.BackgroundColor3 = if active then C.selected else C.control
		element.TextColor3 = if active then Builds.get(id).color else C.text
	end
	for id, element in actionButtons do
		local active = id == selectedAction
		element.BackgroundColor3 = if active then C.selected else C.control
		element.TextColor3 = if active then C.gold else C.text
	end
	qualityButton.Text = Tuning.tier(quality).name
	speedButton.Text = if slow then "0,5×" else "1×"
end

local function renderStatus(force)
	if not runtime then
		return
	end
	local now = os.clock()
	if not force and now - lastStatusAt < 0.16 then
		return
	end
	lastStatusAt = now
	local counters = runtime:stats()
	status.Text = string.format("Объекты %d · предупреждения %d · пропуски %d", counters.parts, counters.warningParts, counters.dropped)
end

local function settlePlayState(active)
	playing = active
	playButton.Text = if active then "ПАУЗА" else if elapsed >= duration then "ПОВТОР" else "ПУСК"
end

local function deliver(step)
	local method, data, color = step.method, step.data, step.color
	if method == "warning" then
		telegraphs:show(data, elapsed)
	elseif method == "heavy" then
		styles:strike(data, color, true)
	elseif method == "blink" then
		styles:dash(data, color, true)
	else
		styles[method](styles, data, color)
	end
end

local function stepClock(dt)
	if not playing then
		return
	end
	local nextTime = math.min(duration, elapsed + math.min(dt, 0.12) * (if slow then 0.5 else 1))
	while cursor <= #steps and steps[cursor].at <= nextTime do
		local step = steps[cursor]
		local due = math.max(elapsed, step.at)
		runtime:advance(due - elapsed)
		elapsed = due
		deliver(step)
		cursor += 1
	end
	runtime:advance(nextTime - elapsed)
	elapsed = nextTime
	fill.Size = UDim2.fromScale(elapsed / math.max(duration, 0.001), 1)
	if elapsed >= duration then
		settlePlayState(false)
		renderStatus(true)
	else
		renderStatus(false)
	end
end

local function replay()
	if not runtime then
		return
	end
	runtime:clear()
	runtime:setSeed(1553)
	runtime.dropped = 0
	local description, buildColor
	steps, duration, description, buildColor = Timeline.build(selectedBuild, selectedAction)
	elapsed = 0
	cursor = 1
	title.Text = Builds.get(selectedBuild).name
	title.TextColor3 = buildColor
	caption.Text = description
	fill.Size = UDim2.fromScale(0, 1)
	settlePlayState(true)
	refreshButtons()
	renderStatus(true)
end

local function selectBuild(id)
	if selectedBuild == id then
		return
	end
	selectedBuild = id
	stage:setCast(id)
	replay()
end

local function selectAction(id)
	selectedAction = id
	replay()
end

local function clickPlay()
	if elapsed >= duration then
		replay()
	else
		settlePlayState(not playing)
	end
end

local function cycleQuality()
	quality = quality % Tuning.MaxQuality + 1
	runtime:setQuality(quality)
	replay()
end

local function makeRow(parent, name, y)
	local row = make("Frame", parent, {
		Name = name,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -28, 0, 32),
		Position = UDim2.fromOffset(14, y),
	})
	make("UIListLayout", row, {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})
	return row
end

local function makePicker(parent)
	local buildRow = makeRow(parent, "Билды", 44)
	for index, id in Builds.ids do
		local element = button(buildRow, Builds.get(id).name, UDim2.new(), UDim2.new(0.2, -5, 1, 0), function()
			selectBuild(id)
		end)
		element.LayoutOrder = index
		buildButtons[id] = element
	end
	local actionRow = makeRow(parent, "Эффекты", 82)
	for index, spec in ACTIONS do
		local element = button(actionRow, spec.name, UDim2.new(), UDim2.new(0.2, -5, 1, 0), function()
			selectAction(spec.id)
		end)
		element.LayoutOrder = index
		actionButtons[spec.id] = element
	end
end

local function makeFooter(parent)
	local footer = make("Frame", parent, {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 1, -99),
		Size = UDim2.new(1, -28, 0, 88),
	})
	title = text(footer, "", UDim2.fromOffset(0, 1), UDim2.new(0.45, 0, 0, 19), 13, C.gold)
	caption = text(footer, "", UDim2.new(0.45, 4, 0, 1), UDim2.new(0.55, -4, 0, 19), 11, C.muted)
	caption.TextXAlignment = Enum.TextXAlignment.Right
	local track = make("Frame", footer, {
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.fromOffset(0, 25),
		BackgroundColor3 = C.stroke,
		BorderSizePixel = 0,
	})
	fill = make("Frame", track, {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.gold,
		BorderSizePixel = 0,
	})
	local controls = make("Frame", footer, {
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 35),
		BackgroundTransparency = 1,
	})
	local slot = UDim2.new(0.25, -5, 1, 0)
	playButton = button(controls, "ПУСК", UDim2.new(), slot, clickPlay)
	speedButton = button(controls, "1×", UDim2.fromScale(0.25, 0), slot, function()
		slow = not slow
		refreshButtons()
	end)
	cameraButton = button(controls, "БОЕВАЯ", UDim2.fromScale(0.5, 0), slot, function()
		cameraButton.Text = stage:look(true)
	end)
	qualityButton = button(controls, Tuning.tier(quality).name, UDim2.fromScale(0.75, 0), slot, cycleQuality)
	status = text(footer, "", UDim2.fromOffset(0, 67), UDim2.new(1, 0, 0, 17), 10, C.muted)
end

local function buildGui()
	local parent = player:WaitForChild("PlayerGui")
	gui = make("ScreenGui", parent, {
		Name = "SteelVfxPreview",
		DisplayOrder = 33,
		ResetOnSpawn = false,
		Enabled = false,
	})
	local dim = make("TextButton", gui, {
		Text = "",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 5, 9),
		BackgroundTransparency = 0.24,
		AutoButtonColor = false,
	})
	dim.Activated:Connect(function()
		Preview.hide()
	end)

	local panel = make("Frame", gui, {
		Size = UDim2.fromScale(0.94, 0.95),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.bg,
		BorderSizePixel = 0,
		Active = true,
	})
	make("UISizeConstraint", panel, { MaxSize = Vector2.new(840, 620) })
	corner(panel, 13)
	stroke(panel, C.stroke)
	text(panel, "ПРОСМОТР ЭФФЕКТОВ", UDim2.fromOffset(14, 7), UDim2.new(1, -120, 0, 28), 16, C.gold)
	button(panel, "ЗАКРЫТЬ", UDim2.new(1, -92, 0, 8), UDim2.fromOffset(78, 27), function()
		Preview.hide()
	end)

	makePicker(panel)
	viewport = make("ViewportFrame", panel, {
		Position = UDim2.fromOffset(14, 122),
		Size = UDim2.new(1, -28, 1, -226),
		BackgroundColor3 = Color3.fromRGB(20, 25, 37),
		BorderSizePixel = 0,
		Ambient = Color3.fromRGB(126, 134, 156),
		LightColor = Color3.fromRGB(228, 230, 246),
		LightDirection = Vector3.new(-0.4, -0.9, -0.2),
	})
	corner(viewport, 8)
	stroke(viewport, C.stroke)
	makeFooter(panel)
end

function Preview.show(savedQuality: number?)
	if Preview.isOpen() then
		return
	end
	if not gui then
		buildGui()
	end
	quality = Tuning.quality(savedQuality)
	slow = false
	stage = Stage.new(viewport, selectedBuild)
	cameraButton.Text = "БОЕВАЯ"
	runtime = Runtime.new(stage.fx, quality, true)
	local function project(point)
		return Vector3.new(point.X, 0.02, point.Z)
	end
	styles = Styles.new(runtime, project)
	telegraphs = Telegraphs.new(runtime, function() return nil end, project)
	gui.Enabled = true
	connection = RunService.RenderStepped:Connect(stepClock)
	replay()
end

function Preview.hide()
	if not Preview.isOpen() then
		return
	end
	gui.Enabled = false
	playing = false
	connection:Disconnect()
	connection = nil
	runtime:destroy()
	stage:destroy()
	stage, runtime, styles, telegraphs = nil, nil, nil, nil
end

function Preview.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

return Preview
