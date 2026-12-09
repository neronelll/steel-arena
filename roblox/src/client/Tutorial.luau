--!nonstrict
-- Short first-match tutorial. It watches the character, so it needs no extra
-- server work: each step is a state the client can already read.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local Tutorial = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local list: Frame
local title: TextLabel
local steps = {}
local current = 1
local built = false
local active = false
local clock = 0
local moveSeconds = 0

local STEPS = {
	{ id = "move", text = "Двигайся: WASD, стик или джойстик" },
	{ id = "attack", text = "Удары: ЛКМ или кнопка УДАР" },
	{ id = "dash", text = "Рывок: ПРОБЕЛ или кнопка РЫВОК" },
	{ id = "heavy", text = "Тяжёлый удар: R или кнопка ТЯЖ" },
	{ id = "shrine", text = "Зайди в святилище в центре арены" },
	{ id = "ult", text = "Набери 100% заряда и нажми E / УЛЬТА" },
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for key, value in props do
		inst[key] = value
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function label(parent: Instance, text: string, size: UDim2, position: UDim2, sizePx: number, color: Color3?, align)
	return make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = sizePx,
		TextColor3 = color or Color3.fromRGB(226, 222, 212),
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
		Parent = parent,
	}, parent)
end

local function build()
	if built then
		return
	end
	built = true
	gui = make("ScreenGui", {
		Name = "SteelTutorial",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 22,
		Enabled = false,
		Parent = playerGui,
	}, playerGui)

	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(330, 250),
		Position = UDim2.fromOffset(18, 300),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
	make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1.2, Transparency = 0.45 }, panel)

	title = label(panel, "ПЕРВЫЙ БОЙ", UDim2.new(1, -28, 0, 20), UDim2.fromOffset(14, 10), 14,
		Color3.fromRGB(232, 201, 138))

	list = make("Frame", {
		Size = UDim2.new(1, -28, 1, -74),
		Position = UDim2.fromOffset(14, 36),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	}, list)

	steps = {}
	for index, step in STEPS do
		local row = make("Frame", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Parent = list,
		}, list)
		local box = make("TextLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(0, 3),
			BackgroundColor3 = Color3.fromRGB(20, 21, 28),
			BorderSizePixel = 0,
			Text = tostring(index),
			Font = Enum.Font.GothamBold,
			TextSize = 9,
			TextColor3 = Color3.fromRGB(160, 158, 150),
			Parent = row,
		}, row)
		make("UICorner", { CornerRadius = UDim.new(0, 4) }, box)
		local text = label(row, step.text, UDim2.new(1, -22, 1, 0), UDim2.fromOffset(22, 0), 10,
			Color3.fromRGB(190, 188, 180))
		steps[index] = { row = row, box = box, label = text, done = false }
	end

	local skip = make("TextButton", {
		Size = UDim2.new(1, -28, 0, 26),
		Position = UDim2.new(0, 14, 1, -34),
		BackgroundColor3 = Color3.fromRGB(20, 21, 28),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "ПРОПУСТИТЬ",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(200, 196, 186),
		Parent = panel,
	}, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, skip)
	skip.MouseButton1Click:Connect(function()
		Tutorial.finish()
	end)
end

local function markDone(index: number)
	local step = steps[index]
	if not step or step.done then
		return
	end
	step.done = true
	step.box.Text = "✓"
	step.box.TextColor3 = Color3.fromRGB(150, 226, 170)
	step.box.BackgroundColor3 = Color3.fromRGB(22, 34, 26)
	step.label.TextColor3 = Color3.fromRGB(150, 200, 160)
end

local function advanceIfReady(actionKind: string?, nearShrine: boolean, moving: boolean, sampleTime: number)
	if current > #STEPS then
		return
	end
	local id = STEPS[current].id
	local pass = false
	if id == "move" then
		moveSeconds = if moving then moveSeconds + sampleTime else 0
		pass = moveSeconds >= 0.4
	elseif id == "attack" and actionKind == "attack" then
		pass = true
	elseif id == "dash" and actionKind == "dash" then
		pass = true
	elseif id == "heavy" and actionKind == "heavy" then
		pass = true
	elseif id == "ult" and (actionKind == "ult" or actionKind == "ultimate") then
		pass = true
	elseif id == "shrine" and nearShrine then
		pass = true
	end
	if pass then
		markDone(current)
		current += 1
		if current > #STEPS then
			Tutorial.finish()
		end
	end
end

function Tutorial.start()
	build()
	if active or player:GetAttribute("TutorialDone") == true then
		return
	end
	active = true
	current = 1
	moveSeconds = 0
	for index, step in steps do
		step.done = false
		step.box.Text = tostring(index)
		step.box.TextColor3 = Color3.fromRGB(160, 158, 150)
		step.box.BackgroundColor3 = Color3.fromRGB(20, 21, 28)
		step.label.TextColor3 = Color3.fromRGB(190, 188, 180)
	end
	title.Text = "ПЕРВЫЙ БОЙ"
	gui.Enabled = true
end

function Tutorial.finish()
	active = false
	player:SetAttribute("TutorialDone", true)
	if gui then
		gui.Enabled = false
	end
end

function Tutorial.isActive(): boolean
	return active
end

function Tutorial.init()
	build()
	RunService.RenderStepped:Connect(function(dt)
		if not active then
			return
		end
		clock += dt
		if clock < 0.1 then
			return
		end
		local sampleTime = clock
		clock = 0
		local character = player.Character
		if not character or not character.Parent then
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local moving = humanoid.MoveDirection.Magnitude > 0.1
		local nearShrine = false
		if root then
			nearShrine = (Config.flat(root.Position) - Config.flat(Config.ShrinePosition)).Magnitude <= Config.Shrine.Radius
		end
		advanceIfReady(character:GetAttribute("ActionKind"), nearShrine, moving, sampleTime)
	end)
end

return Tutorial
