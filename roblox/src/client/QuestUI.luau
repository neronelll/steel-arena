--!nonstrict
-- Quest panel. Opened with K or from the loadout screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local QuestUI = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local panel: Frame
local list: Frame
local header: TextLabel
local rows = {}
local data = {}
local open = false
local built = false

QuestUI.onChanged = function(_rows) end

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

local function corner(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number)
	make("UIStroke", { Color = color, Thickness = thickness, Transparency = transparency }, parent)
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
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
		Parent = parent,
	}, parent)
end

local function countDone()
	local n = 0
	for _, row in data do
		if row.done then
			n += 1
		end
	end
	return n
end

local function rebuild()
	if not list then
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	rows = {}
	for index, row in data do
		local frame = make("Frame", {
			Name = row.id,
			Size = UDim2.new(1, 0, 0, 72),
			BackgroundColor3 = row.done and Color3.fromRGB(24, 30, 24) or Color3.fromRGB(17, 19, 25),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			LayoutOrder = index,
			Parent = list,
		}, list)
		corner(frame, 9)
		stroke(frame, row.done and Color3.fromRGB(150, 220, 160) or Color3.fromRGB(232, 201, 138), 1, row.done and 0.35 or 0.7)

		label(frame, row.name, UDim2.new(1, -140, 0, 20), UDim2.fromOffset(14, 8), 13,
			row.done and Color3.fromRGB(190, 232, 190) or Color3.fromRGB(240, 236, 226), Enum.TextXAlignment.Left)
		label(frame, row.note, UDim2.new(1, -140, 0, 14), UDim2.fromOffset(14, 28), 9,
			Color3.fromRGB(158, 158, 152), Enum.TextXAlignment.Left)

		local reward = string.format("+%d ОП · +%d ◈", row.xp, row.coins)
		label(frame, reward, UDim2.new(0, 140, 0, 18), UDim2.new(1, -148, 0, 8), 10,
			Color3.fromRGB(240, 212, 150), Enum.TextXAlignment.Right)

		local barBack = make("Frame", {
			Size = UDim2.new(1, -160, 0, 8),
			Position = UDim2.fromOffset(14, 52),
			BackgroundColor3 = Color3.fromRGB(10, 11, 15),
			BorderSizePixel = 0,
			Parent = frame,
		}, frame)
		corner(barBack, 4)
		local fill = make("Frame", {
			Size = UDim2.fromScale(row.fraction, 1),
			BackgroundColor3 = row.done and Color3.fromRGB(150, 220, 160) or Color3.fromRGB(232, 201, 138),
			BorderSizePixel = 0,
			Parent = barBack,
		}, barBack)
		corner(fill, 4)

		label(frame, string.format("%d / %d", row.value, row.need), UDim2.new(0, 130, 0, 14),
			UDim2.new(1, -138, 0, 48), 9,
			row.done and Color3.fromRGB(170, 220, 180) or Color3.fromRGB(186, 182, 172), Enum.TextXAlignment.Right)

		rows[row.id] = frame
	end
	if header then
		header.Text = string.format("ЗАДАНИЯ · %d ИЗ %d", countDone(), #data)
	end
end

local function build()
	if built then
		return
	end
	built = true

	gui = make("ScreenGui", {
		Name = "SteelQuests",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 27,
		Enabled = false,
		Parent = playerGui,
	}, playerGui)

	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 7, 10),
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		Text = "",
		Parent = gui,
	}, gui)
	dim.MouseButton1Click:Connect(function()
		QuestUI.hide()
	end)

	panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(520, 560),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(panel, 14)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1.4, 0.3)
	make("UISizeConstraint", { MaxSize = Vector2.new(540, 580), MinSize = Vector2.new(320, 420) }, panel)

	header = label(panel, "ЗАДАНИЯ", UDim2.new(1, -32, 0, 28), UDim2.fromOffset(16, 14), 19, Color3.fromRGB(232, 201, 138))
	header.TextXAlignment = Enum.TextXAlignment.Center
	label(panel, "Награда приходит сразу, когда цель закрыта", UDim2.new(1, -32, 0, 16),
		UDim2.fromOffset(16, 44), 10, Color3.fromRGB(150, 150, 146))

	list = make("Frame", {
		Size = UDim2.new(1, -32, 1, -120),
		Position = UDim2.fromOffset(16, 68),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	}, list)

	local close = make("TextButton", {
		Size = UDim2.fromOffset(180, 36),
		Position = UDim2.new(0.5, 0, 1, -48),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		AutoButtonColor = false,
		Text = "ЗАКРЫТЬ",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(16, 16, 20),
		Parent = panel,
	}, panel)
	corner(close, 10)
	close.MouseButton1Click:Connect(function()
		QuestUI.hide()
	end)

	label(panel, string.format("ВЕРСИЯ %s", Config.Version), UDim2.new(1, -32, 0, 14),
		UDim2.new(0, 16, 1, -68), 9, Color3.fromRGB(130, 130, 126), Enum.TextXAlignment.Left)
end

function QuestUI.init()
	build()
	RunService.RenderStepped:Connect(function()
		if not open then
			return
		end
		-- The panel stays cheap: it rebuilds only when the profile arrives.
	end)
end

function QuestUI.setProfile(profile)
	if typeof(profile) ~= "table" or typeof(profile.quests) ~= "table" then
		return
	end
	data = profile.quests
	if built then
		rebuild()
	end
	QuestUI.onChanged(data)
end

function QuestUI.setQuests(quests)
	if typeof(quests) ~= "table" then
		return
	end
	data = quests
	if built then
		rebuild()
	end
	QuestUI.onChanged(data)
end

function QuestUI.show()
	build()
	if #data == 0 then
		rebuild()
	end
	open = true
	gui.Enabled = true
end

function QuestUI.hide()
	if gui then
		open = false
		gui.Enabled = false
	end
end

function QuestUI.toggle()
	if not gui then
		QuestUI.show()
		return
	end
	if gui.Enabled then
		QuestUI.hide()
	else
		QuestUI.show()
	end
end

function QuestUI.isOpen(): boolean
	return open
end

function QuestUI.finished(): number
	return countDone()
end

return QuestUI
