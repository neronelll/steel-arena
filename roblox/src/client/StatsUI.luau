--!nonstrict
-- Round summary with the player's own numbers. Shown next to the result panel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local StatsUI = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local panel: Frame
local list: Frame
local title, subtitle, gradeLabel
local built = false

local ROWS = {
	{ key = "damage", name = "НАНОСИМЫЙ УРОН", max = 1500 },
	{ key = "taken", name = "ПОЛУЧЕННЫЙ УРОН", max = 1200 },
	{ key = "kills", name = "УСТРАНЕНИЯ", max = 10 },
	{ key = "parries", name = "ИДЕАЛЬНЫЕ РЫВКИ", max = 10 },
	{ key = "executions", name = "КАЗНИ", max = 5 },
	{ key = "shrines", name = "СВЯТИЛИЩЕ", max = 3 },
	{ key = "bestCombo", name = "ЛУЧШЕЕ КОМБО", max = 12 },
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
		Parent = parent,
	}, parent)
end

local function build()
	if built then
		return
	end
	built = true

	gui = make("ScreenGui", {
		Name = "SteelRoundStats",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 24,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)

	panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(340, 470),
		Position = UDim2.new(0.5, -250, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(panel, 14)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1.2, 0.4)
	make("UISizeConstraint", { MaxSize = Vector2.new(360, 500), MinSize = Vector2.new(280, 380) }, panel)

	title = label(panel, "ИТОГИ РАУНДА", UDim2.new(1, -100, 0, 26), UDim2.fromOffset(16, 14), 18,
		Color3.fromRGB(232, 201, 138))
	title.TextXAlignment = Enum.TextXAlignment.Left
	subtitle = label(panel, "", UDim2.new(1, -100, 0, 14), UDim2.fromOffset(16, 40), 9,
		Color3.fromRGB(150, 150, 146), Enum.TextXAlignment.Left)

	gradeLabel = label(panel, "—", UDim2.fromOffset(62, 62), UDim2.new(1, -80, 0, 12), 34,
		Color3.fromRGB(232, 201, 138))
	corner(gradeLabel, 12)
	stroke(gradeLabel, Color3.fromRGB(232, 201, 138), 1.5, 0.4)
	gradeLabel.BackgroundColor3 = Color3.fromRGB(18, 19, 25)
	gradeLabel.BackgroundTransparency = 0.1

	list = make("Frame", {
		Size = UDim2.new(1, -32, 0, 320),
		Position = UDim2.fromOffset(16, 88),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = list,
	}, list)

	local close = make("TextButton", {
		Size = UDim2.new(1, -32, 0, 34),
		Position = UDim2.new(0, 16, 1, -46),
		BackgroundColor3 = Color3.fromRGB(26, 28, 36),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "СКРЫТЬ",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = panel,
	}, panel)
	corner(close, 9)
	stroke(close, Color3.fromRGB(232, 201, 138), 1, 0.55)
	close.MouseButton1Click:Connect(function()
		StatsUI.hide()
	end)

	label(panel, string.format("ВЕРСИЯ %s", Config.Version), UDim2.new(0, 120, 0, 12),
		UDim2.new(1, -140, 0, 60), 8, Color3.fromRGB(120, 120, 116), Enum.TextXAlignment.Right)
end

local function clearList()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function row(order: number, name: string, value: number, max: number)
	local frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		LayoutOrder = order,
		Parent = list,
	}, list)
	label(frame, name, UDim2.new(1, -80, 0, 14), UDim2.fromOffset(0, 0), 9,
		Color3.fromRGB(170, 168, 160), Enum.TextXAlignment.Left)
	label(frame, tostring(value), UDim2.new(0, 76, 0, 14), UDim2.new(1, -76, 0, 0), 11,
		Color3.fromRGB(236, 232, 222), Enum.TextXAlignment.Right)
	local back = make("Frame", {
		Size = UDim2.new(1, 0, 0, 8),
		Position = UDim2.fromOffset(0, 18),
		BackgroundColor3 = Color3.fromRGB(8, 9, 12),
		BorderSizePixel = 0,
		Parent = frame,
	}, frame)
	corner(back, 4)
	local fill = make("Frame", {
		Size = UDim2.fromScale(math.clamp(value / math.max(1, max), 0, 1), 1),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		BorderSizePixel = 0,
		Parent = back,
	}, back)
	corner(fill, 4)
end

function StatsUI.show(data)
	if typeof(data) ~= "table" then
		return
	end
	build()
	local stats = data.stats or {}
	clearList()
	for index, spec in ROWS do
		row(index, spec.name, math.floor(tonumber(stats[spec.key]) or 0), spec.max)
	end
	local seconds = math.floor(tonumber(stats.seconds) or 0)
	subtitle.Text = string.format("Время в раунде %d:%02d", math.floor(seconds / 60), seconds % 60)
	gradeLabel.Text = tostring(data.grade or "—")
	if typeof(data.color) == "table" or typeof(data.color) == "Color3" then
		gradeLabel.TextColor3 = data.color
	end
	gui.Enabled = true
end

function StatsUI.hide()
	if gui then
		gui.Enabled = false
	end
end

function StatsUI.init(remotes)
	build()
	remotes.MatchEvent.OnClientEvent:Connect(function(kind, data)
		if kind == "roundStats" then
			StatsUI.show(data)
		elseif kind == "roundStart" then
			StatsUI.hide()
		end
	end)
end

function StatsUI.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

return StatsUI
