--!nonstrict
-- Full match table. Opened with Tab (desktop) or the HUD table button.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Builds = require(Shared.Builds)

local Scoreboard = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local list: Frame
local title: TextLabel
local footer: TextLabel
local visible = false
local refreshAt = 0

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

local function buildRow(index: number): Frame
	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = index % 2 == 0 and Color3.fromRGB(20, 22, 28) or Color3.fromRGB(16, 17, 23),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		LayoutOrder = index,
		Parent = list,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, row)
	make("Frame", {
		Name = "Stripe",
		Size = UDim2.fromOffset(3, 30),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		BorderSizePixel = 0,
		Parent = row,
	}, row)
	local labels = {}
	local widths = { 34, 190, 58, 58, 66, 60 }
	local offset = 0
	for i, width in widths do
		local label = make("TextLabel", {
			Size = UDim2.fromOffset(width, 30),
			Position = UDim2.fromOffset(offset, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			Text = "",
			TextColor3 = Color3.fromRGB(224, 220, 210),
			TextXAlignment = i == 2 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
			Parent = row,
		}, row)
		labels[i] = label
		offset += width
	end
	labels[1].TextColor3 = Color3.fromRGB(232, 201, 138)
	return row
end

local function rows()
	local frames = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			table.insert(frames, child)
		end
	end
	table.sort(frames, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return frames
end

local function refresh()
	local fighters = Workspace:FindFirstChild("Fighters")
	if not fighters then
		return
	end
	local entries = {}
	for _, model in fighters:GetChildren() do
		if model:IsA("Model") then
			table.insert(entries, {
				name = model:GetAttribute("DisplayName") or model.Name,
				kills = model:GetAttribute("Kills") or 0,
				deaths = model:GetAttribute("Deaths") or 0,
				damage = model:GetAttribute("Damage") or 0,
				streak = model:GetAttribute("Streak") or 0,
				buildId = model:GetAttribute("BuildId") or "shadow",
				alive = model:GetAttribute("Alive") ~= false,
				isLocal = model == player.Character,
			})
		end
	end
	table.sort(entries, function(a, b)
		if a.kills ~= b.kills then
			return a.kills > b.kills
		end
		return a.damage > b.damage
	end)
	local state = game:GetService("ReplicatedStorage"):FindFirstChild("SteelArenaState")
	for index, entry in entries do
		local row = rows()[index]
		if not row then
			row = buildRow(index)
		end
		row.LayoutOrder = index
		local labels = {}
		for _, child in row:GetChildren() do
			if child:IsA("TextLabel") then
				table.insert(labels, child)
			end
		end
		table.sort(labels, function(a, b)
			return a.Position.X.Offset < b.Position.X.Offset
		end)
		if labels[1] then
			labels[1].Text = tostring(index)
		end
		if labels[2] then
			labels[2].Text = (entry.isLocal and "▸ " or "") .. entry.name
			labels[2].TextColor3 = entry.isLocal and Color3.fromRGB(255, 236, 190) or Color3.fromRGB(232, 230, 222)
		end
		local stripe = row:FindFirstChild("Stripe")
		if stripe and stripe:IsA("Frame") then
			local build = Builds.get(entry.buildId)
			stripe.BackgroundColor3 = build and build.color or Color3.fromRGB(232, 201, 138)
		end
		if labels[3] then
			labels[3].Text = tostring(entry.kills)
			labels[3].TextColor3 = Color3.fromRGB(255, 214, 150)
		end
		if labels[4] then
			labels[4].Text = tostring(entry.deaths)
			labels[4].TextColor3 = Color3.fromRGB(214, 170, 170)
		end
		if labels[5] then
			labels[5].Text = tostring(entry.damage)
		end
		if labels[6] then
			labels[6].Text = entry.streak > 0 and ("×" .. tostring(entry.streak)) or "—"
			labels[6].TextColor3 = entry.streak >= 3 and Color3.fromRGB(255, 160, 120) or Color3.fromRGB(170, 170, 166)
		end
		row.BackgroundColor3 = entry.isLocal and Color3.fromRGB(42, 38, 26) or (index % 2 == 0 and Color3.fromRGB(20, 22, 28) or Color3.fromRGB(16, 17, 23))
	end
	for i = #entries + 1, #rows() do
		rows()[i]:Destroy()
	end
	if state then
		local mutator = state:GetAttribute("MutatorName") or "—"
		local storm = state:GetAttribute("StormActive") and "Зона сжатия" or "Зона стабильна"
		local round = state:GetAttribute("Round") or 1
		local shrine = state:GetAttribute("ShrineReady") == true and "Святилище готово" or "Святилище заряжается"
		footer.Text = string.format("Раунд %d · %s · %s · %s", round, mutator, storm, shrine)
	end
	title.Text = string.format("ТАБЛО · %d БОЙЦОВ", #entries)
end

function Scoreboard.init()
	local existing = playerGui:FindFirstChild("SteelScoreboard")
	if existing then
		existing:Destroy()
	end
	gui = make("ScreenGui", {
		Name = "SteelScoreboard",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 25,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)

	local back = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 5, 8),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)

	local panel = make("Frame", {
		Size = UDim2.fromOffset(580, 430),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = back,
	}, back)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
	make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1.2, Transparency = 0.45 }, panel)
	make("UISizeConstraint", { MaxSize = Vector2.new(620, 470) }, panel)

	title = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Text = "ТАБЛО",
		Parent = panel,
	}, panel)

	local header = make("Frame", {
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.fromOffset(20, 48),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	local names = { "#", "БОЕЦ", "УСТР.", "СМЕРТИ", "УРОН", "СЕРИЯ" }
	local widths = { 34, 190, 58, 58, 66, 60 }
	local offset = 0
	for i, name in names do
		make("TextLabel", {
			Size = UDim2.fromOffset(widths[i], 20),
			Position = UDim2.fromOffset(offset, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 9,
			TextColor3 = Color3.fromRGB(150, 148, 140),
			Text = name,
			TextXAlignment = i == 2 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
			Parent = header,
		}, header)
		offset += widths[i]
	end

	list = make("Frame", {
		Size = UDim2.new(1, -40, 0, 300),
		Position = UDim2.fromOffset(20, 72),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list }, list)

	footer = make("TextLabel", {
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.new(0, 20, 1, -32),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(170, 168, 160),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	}, panel)
	make("TextLabel", {
		Size = UDim2.fromOffset(180, 20),
		Position = UDim2.new(1, -200, 1, -32),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Color3.fromRGB(130, 130, 126),
		Text = "TAB / кнопка ТАБЛО",
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = panel,
	}, panel)

	RunService.RenderStepped:Connect(function()
		if not visible then
			return
		end
		local now = Workspace:GetServerTimeNow()
		if now >= refreshAt then
			refreshAt = now + 0.4
			pcall(refresh)
		end
	end)
end

function Scoreboard.show()
	if not gui then
		return
	end
	visible = true
	gui.Enabled = true
	pcall(refresh)
end

function Scoreboard.hide()
	if not gui then
		return
	end
	visible = false
	gui.Enabled = false
end

function Scoreboard.toggle()
	if visible then
		Scoreboard.hide()
	else
		Scoreboard.show()
	end
end

function Scoreboard.isOpen(): boolean
	return visible
end

return Scoreboard
