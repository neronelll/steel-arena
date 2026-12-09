--!nonstrict
-- Cosmetic shop. Coins, trails, kill effects and victory poses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Cosmetics)

local ShopUI = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes
local gui: ScreenGui
local profile = nil
local tab = "trail"
local grid: ScrollingFrame
local coinLabel, levelLabel, statsLabel
local tabButtons = {}
local open = false
local pendingBuy = nil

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

local function owned(id: string): boolean
	if not profile or typeof(profile.owned) ~= "table" then
		return false
	end
	for _, item in profile.owned do
		if item == id then
			return true
		end
	end
	return false
end

local function equipped(item): boolean
	if not profile then
		return false
	end
	return profile[item.slot] == item.id
end

local function rebuild()
	if not grid then
		return
	end
	for _, child in grid:GetChildren() do
		if not child:IsA("UIGridLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
	local items = Cosmetics.forSlot(tab)
	for index, item in items do
		local isOwned = owned(item.id)
		local isEquipped = equipped(item)
		local card = make("Frame", {
			Size = UDim2.new(0.5, -6, 0, 104),
			BackgroundColor3 = isEquipped and Color3.fromRGB(40, 36, 24) or Color3.fromRGB(17, 18, 24),
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			LayoutOrder = index,
			Parent = grid,
		}, grid)
		corner(card, 9)
		local border = make("UIStroke", {
			Color = isEquipped and Color3.fromRGB(232, 201, 138) or item.color,
			Thickness = isEquipped and 2 or 1,
			Transparency = isEquipped and 0.05 or 0.6,
		}, card)
		make("Frame", {
			Size = UDim2.new(0, 4, 1, -16),
			Position = UDim2.fromOffset(6, 8),
			BackgroundColor3 = item.color,
			BorderSizePixel = 0,
			Parent = card,
		}, card)
		label(card, item.name, UDim2.new(1, -24, 0, 22), UDim2.fromOffset(16, 8), 13, Color3.fromRGB(240, 238, 232), Enum.TextXAlignment.Left)
		label(card, item.note, UDim2.new(1, -24, 0, 28), UDim2.fromOffset(16, 30), 9, Color3.fromRGB(152, 152, 148), Enum.TextXAlignment.Left)
		local confirming = pendingBuy == item.id and not isOwned and not isEquipped
		local statusText = isEquipped and "НАДЕТО"
			or (isOwned and "НАДЕТЬ" or (confirming and "ПОДТВЕРДИТЬ?" or (tostring(item.cost) .. " МОНЕТ")))
		local action = make("TextButton", {
			Size = UDim2.new(1, -24, 0, 26),
			Position = UDim2.fromOffset(16, 68),
			BackgroundColor3 = isEquipped and Color3.fromRGB(30, 28, 22) or Color3.fromRGB(26, 28, 36),
			BorderSizePixel = 0,
			Text = statusText,
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = isEquipped and Color3.fromRGB(232, 201, 138) or (isOwned and Color3.fromRGB(200, 230, 210) or Color3.fromRGB(240, 216, 160)),
			AutoButtonColor = false,
			Parent = card,
		}, card)
		corner(action, 6)
		make("UIStroke", { Color = item.color, Thickness = 1, Transparency = 0.55 }, action)
		action.MouseButton1Click:Connect(function()
			if isEquipped then
				return
			end
			if isOwned then
				remotes.Shop:FireServer({ action = "equip", slot = item.slot, id = item.id })
			elseif pendingBuy == item.id then
				pendingBuy = nil
				remotes.Shop:FireServer({ action = "buy", id = item.id })
			else
				-- Two clicks: the first one only asks for confirmation.
				pendingBuy = item.id
				rebuild()
			end
		end)
		if border then
			border.Color = item.color
		end
	end
end

local function refreshHeader()
	if not profile then
		return
	end
	coinLabel.Text = string.format("◈ %d", profile.coins or 0)
	levelLabel.Text = string.format("УР. %d · %s", profile.level or 1, profile.title or "Новичок")
	if statsLabel then
		local stats = profile.stats or {}
		statsLabel.Text = string.format(
			"Матчи %d · Устранения %d · Смерти %d · Победы %d · Лучшая серия %d",
			stats.matches or 0,
			stats.kills or 0,
			stats.deaths or 0,
			stats.wins or 0,
			stats.bestStreak or 0
		)
	end
end

local function refreshTabs()
	for id, button in tabButtons do
		local selected = id == tab
		button.BackgroundColor3 = selected and Color3.fromRGB(44, 38, 24) or Color3.fromRGB(17, 18, 24)
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Transparency = selected and 0.05 or 0.7
		end
	end
end

function ShopUI.setProfile(newProfile)
	if typeof(newProfile) ~= "table" then
		return
	end
	profile = newProfile
	pendingBuy = nil
	refreshHeader()
	rebuild()
end

function ShopUI.show()
	if not gui then
		return
	end
	open = true
	gui.Enabled = true
	refreshTabs()
	rebuild()
	refreshHeader()
end

function ShopUI.hide()
	if not gui then
		return
	end
	open = false
	pendingBuy = nil
	gui.Enabled = false
end

function ShopUI.toggle()
	if open then
		ShopUI.hide()
	else
		ShopUI.show()
	end
end

function ShopUI.isOpen(): boolean
	return open
end

function ShopUI.init(remoteFolder)
	remotes = remoteFolder
	local existing = playerGui:FindFirstChild("SteelShop")
	if existing then
		existing:Destroy()
	end
	gui = make("ScreenGui", {
		Name = "SteelShop",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 26,
		Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)

	local back = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 6, 9),
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)

	local panel = make("Frame", {
		Size = UDim2.fromOffset(600, 560),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = back,
	}, back)
	corner(panel, 16)
	make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1.2, Transparency = 0.45 }, panel)
	make("UISizeConstraint", { MaxSize = Vector2.new(640, 600), MinSize = Vector2.new(340, 460) }, panel)

	label(panel, "МАГАЗИН", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 12), 19, Color3.fromRGB(232, 201, 138))
	levelLabel = label(panel, "УР. 1 · Новичок", UDim2.new(0.5, -20, 0, 18), UDim2.fromOffset(20, 40), 10, Color3.fromRGB(178, 174, 164), Enum.TextXAlignment.Left)
	coinLabel = label(panel, "◈ 0", UDim2.new(0.5, -20, 0, 20), UDim2.new(1, -140, 0, 40), 16, Color3.fromRGB(240, 212, 150), Enum.TextXAlignment.Right)

	local close = make("TextButton", {
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.new(1, -40, 0, 10),
		BackgroundTransparency = 1,
		Text = "X",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Color3.fromRGB(200, 196, 186),
		Parent = panel,
	}, panel)
	close.MouseButton1Click:Connect(function()
		ShopUI.hide()
	end)

	local tabRow = make("Frame", {
		Size = UDim2.new(1, -32, 0, 32),
		Position = UDim2.fromOffset(16, 68),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabRow }, tabRow)
	local tabs = { { "trail", "СЛЕДЫ" }, { "kill", "УБИЙСТВА" }, { "pose", "ПОЗЫ" } }
	for _, entry in tabs do
		local button = make("TextButton", {
			Size = UDim2.new(1 / 3, -4, 1, 0),
			BackgroundColor3 = Color3.fromRGB(17, 18, 24),
			BorderSizePixel = 0,
			Text = entry[2],
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(226, 222, 212),
			AutoButtonColor = false,
			Parent = tabRow,
		}, tabRow)
		corner(button, 7)
		make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1, Transparency = 0.7 }, button)
		button.MouseButton1Click:Connect(function()
			tab = entry[1]
			pendingBuy = nil
			refreshTabs()
			rebuild()
		end)
		tabButtons[entry[1]] = button
	end

	grid = make("ScrollingFrame", {
		Size = UDim2.new(1, -32, 1, -172),
		Position = UDim2.fromOffset(16, 108),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Color3.fromRGB(232, 201, 138),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	}, panel)
	make("UIGridLayout", {
		CellSize = UDim2.new(0.5, -6, 0, 104),
		CellPadding = UDim2.new(0, 12, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	}, grid)
	make("UIPadding", { PaddingBottom = UDim.new(0, 8) }, grid)

	label(panel, "Монеты дают за устранения, помощь и победы. Косметика видна в бою.", UDim2.new(1, -32, 0, 16), UDim2.new(0, 16, 1, -44), 9, Color3.fromRGB(140, 140, 136), Enum.TextXAlignment.Left)
	statsLabel = label(panel, "", UDim2.new(1, -32, 0, 16), UDim2.new(0, 16, 1, -26), 9, Color3.fromRGB(184, 178, 164), Enum.TextXAlignment.Left)

	refreshTabs()
	rebuild()
end

return ShopUI
