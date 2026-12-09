--!nonstrict
-- Lifetime badge panel. Opened with L or from the quest panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Achievements = require(Shared.Achievements)
local Config = require(Shared.Config)

local AchievementsUI = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local list: Frame
local header: TextLabel
local rows = {}
local data = {}
local open = false
local built = false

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
			Size = UDim2.new(0.5, -5, 0, 92),
			BackgroundColor3 = row.done and Color3.fromRGB(22, 28, 24) or Color3.fromRGB(17, 19, 25),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			LayoutOrder = index,
			Parent = list,
		}, list)
		corner(frame, 9)
		stroke(frame, row.done and row.color or Color3.fromRGB(120, 120, 130), 1, row.done and 0.25 or 0.7)

		local medal = make("TextLabel", {
			Size = UDim2.fromOffset(26, 26),
			Position = UDim2.fromOffset(10, 10),
			BackgroundColor3 = row.done and row.color or Color3.fromRGB(30, 32, 40),
			BackgroundTransparency = row.done and 0.15 or 0.4,
			BorderSizePixel = 0,
			Text = row.done and "★" or "☆",
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = row.done and Color3.fromRGB(20, 20, 24) or Color3.fromRGB(160, 160, 165),
			Parent = frame,
		}, frame)
		corner(medal, 13)

		label(frame, row.name, UDim2.new(1, -52, 0, 18), UDim2.fromOffset(44, 10), 12,
			row.done and Color3.fromRGB(238, 234, 224) or Color3.fromRGB(206, 202, 194), Enum.TextXAlignment.Left)
		label(frame, row.note, UDim2.new(1, -52, 0, 24), UDim2.fromOffset(44, 28), 9,
			Color3.fromRGB(150, 150, 146), Enum.TextXAlignment.Left)

		local barBack = make("Frame", {
			Size = UDim2.new(1, -24, 0, 7),
			Position = UDim2.fromOffset(10, 62),
			BackgroundColor3 = Color3.fromRGB(8, 9, 12),
			BorderSizePixel = 0,
			Parent = frame,
		}, frame)
		corner(barBack, 3)
		local fill = make("Frame", {
			Size = UDim2.fromScale(row.fraction, 1),
			BackgroundColor3 = row.done and row.color or Color3.fromRGB(232, 201, 138),
			BorderSizePixel = 0,
			Parent = barBack,
		}, barBack)
		corner(fill, 3)

		label(frame, string.format("%d / %d", row.value, row.need), UDim2.new(1, -24, 0, 14),
			UDim2.fromOffset(10, 72), 8,
			row.done and Color3.fromRGB(190, 220, 190) or Color3.fromRGB(160, 158, 152), Enum.TextXAlignment.Right)
		rows[row.id] = frame
	end
	if header then
		header.Text = string.format("ДОСТИЖЕНИЯ · %d ИЗ %d", countDone(), #data)
	end
end

local function build()
	if built then
		return
	end
	built = true

	gui = make("ScreenGui", {
		Name = "SteelAchievements",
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
		AchievementsUI.hide()
	end)

	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(560, 560),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(panel, 14)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1.4, 0.3)
	make("UISizeConstraint", { MaxSize = Vector2.new(580, 580), MinSize = Vector2.new(320, 420) }, panel)

	header = label(panel, "ДОСТИЖЕНИЯ", UDim2.new(1, -32, 0, 28), UDim2.fromOffset(16, 14), 19, Color3.fromRGB(232, 201, 138))
	header.TextXAlignment = Enum.TextXAlignment.Center
	label(panel, "Награды за всю историю профиля", UDim2.new(1, -32, 0, 16), UDim2.fromOffset(16, 44), 10,
		Color3.fromRGB(150, 150, 146))

	list = make("Frame", {
		Size = UDim2.new(1, -32, 1, -120),
		Position = UDim2.fromOffset(16, 68),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIGridLayout", {
		CellSize = UDim2.new(0.5, -5, 0, 92),
		CellPadding = UDim2.new(0, 10, 0, 10),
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
		AchievementsUI.hide()
	end)

	label(panel, string.format("ВЕРСИЯ %s", Config.Version), UDim2.new(0, 140, 0, 14),
		UDim2.new(0, 16, 1, -68), 9, Color3.fromRGB(130, 130, 126), Enum.TextXAlignment.Left)
end

function AchievementsUI.init()
	build()
end

function AchievementsUI.setProfile(profile)
	data = Achievements.snapshot(profile)
	if built then
		rebuild()
	end
end

function AchievementsUI.show()
	build()
	rebuild()
	open = true
	gui.Enabled = true
end

function AchievementsUI.hide()
	if gui then
		open = false
		gui.Enabled = false
	end
end

function AchievementsUI.toggle()
	if not gui then
		AchievementsUI.show()
		return
	end
	if gui.Enabled then
		AchievementsUI.hide()
	else
		AchievementsUI.show()
	end
end

function AchievementsUI.isOpen(): boolean
	return open
end

return AchievementsUI
