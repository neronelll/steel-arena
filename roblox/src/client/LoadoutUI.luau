--!nonstrict
-- Build selection screen. Sends the loadout to the server and waits for a spawn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local SurfaceTextures = require(script.Parent.Materials.SurfaceTextures)

local LoadoutUI = {}

local player = Players.LocalPlayer
local remotes
local gui: ScreenGui
local selectedBuild = "shadow"
local selectedArmor = "medium"
local selectedPassive = "pulse"
local selectedDifficulty = "normal"
local cardButtons = {}
local armorButtons = {}
local passiveButtons = {}
local difficultyButtons = {}
local abilityNote, armorNote, passiveNote, statusLabel, deployButton, closeButton
local profileLabel, shopButton
local deployAttempt = 0

LoadoutUI.onOpenShop = function() end
LoadoutUI.onOpenHelp = function() end

local STATUS_NAMES = {
	burn = "ГОРЕНИЕ",
	slow = "ЗАМЕДЛЕНИЕ",
	mark = "МЕТКА",
	none = "БЕЗ СТАТУСА",
}

local DIFFICULTY_NOTES = {
	easy = "Боты медленно реагируют и редко защищаются",
	normal = "Боты держат дистанцию и уклоняются",
	hard = "Боты быстро реагируют и наказывают ошибки",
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

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness, Transparency = transparency }, parent)
end

local function label(parent: Instance, text: string, size: UDim2, position: UDim2, fontSize: number, color: Color3?, align)
	return make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = fontSize,
		TextColor3 = color or Color3.fromRGB(228, 225, 218),
		TextXAlignment = align or Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
		Parent = parent,
	}, parent)
end

local function healthSpeed(build): string
	return string.format("HP %d · СКОРОСТЬ %.1f · ДАЛЬНОСТЬ %.0f", build.hp, build.speed, build.attack.reach)
end

local function statusLine(build): string
	local status = STATUS_NAMES[build.status or "none"] or "БЕЗ СТАТУСА"
	local back = build.backstab or 1
	if back > 1.01 then
		return string.format("%s · СПИНА ×%.2f", status, back)
	end
	return status
end

local function refreshCards()
	for id, button in cardButtons do
		local build = Builds.get(id)
		local selected = id == selectedBuild
		button.BackgroundColor3 = selected and Color3.fromRGB(34, 33, 40) or Color3.fromRGB(16, 17, 22)
		button.BackgroundTransparency = selected and 0 or 0.08
		local line = button:FindFirstChild("Stripe")
		if line then
			line.BackgroundColor3 = build.color
		end
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Color = build.color
			border.Transparency = selected and 0.05 or 0.75
			border.Thickness = selected and 2 or 1
		end
	end
	for id, button in armorButtons do
		local selected = id == selectedArmor
		button.BackgroundColor3 = selected and Color3.fromRGB(50, 45, 32) or Color3.fromRGB(17, 18, 24)
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Transparency = selected and 0.05 or 0.7
		end
	end
	for id, button in passiveButtons do
		local selected = id == selectedPassive
		button.BackgroundColor3 = selected and Color3.fromRGB(50, 45, 32) or Color3.fromRGB(17, 18, 24)
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Transparency = selected and 0.05 or 0.7
		end
	end
	for id, button in difficultyButtons do
		local selected = id == selectedDifficulty
		button.BackgroundColor3 = selected and Color3.fromRGB(44, 42, 32) or Color3.fromRGB(17, 18, 24)
		local border = button:FindFirstChildOfClass("UIStroke")
		if border then
			border.Transparency = selected and 0.05 or 0.7
		end
	end
	local build = Builds.get(selectedBuild)
	abilityNote.Text = string.format("Q · %s  ·  E · %s", build.techniqueName, build.ultimateName)
	armorNote.Text = Builds.armor(selectedArmor).note
	passiveNote.Text = Builds.passive(selectedPassive).note
end

local function selectBuild(id: string)
	selectedBuild = id
	refreshCards()
end

local function deployText(): string
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then "СОХРАНИТЬ БИЛД" else "В БОЙ"
end

function LoadoutUI.setDeployStatus(message: string)
	deployAttempt += 1
	deployButton.Active = true
	deployButton.Text = deployText()
	statusLabel.Text = message
end

local function deploy()
	if deployButton.Active == false then
		return
	end
	deployAttempt += 1
	local attempt = deployAttempt
	deployButton.Active = false
	deployButton.Text = "СОХРАНЕНИЕ…"
	statusLabel.Text = "Отправляем билд"
	remotes.Loadout:FireServer({
		buildId = selectedBuild,
		armorId = selectedArmor,
		passiveId = selectedPassive,
		difficulty = selectedDifficulty,
	})
	task.delay(5, function()
		if attempt == deployAttempt and gui.Enabled then
			LoadoutUI.setDeployStatus("Сервер не ответил. Нажми ещё раз")
		end
	end)
end

function LoadoutUI.init(remoteFolder)
	remotes = remoteFolder
	local playerGui = player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("SteelSelect")
	if existing then
		existing:Destroy()
	end
	gui = make("ScreenGui", {
		Name = "SteelSelect",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 20,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
		Parent = playerGui,
	}, playerGui)

	local backdrop = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 7, 10),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(12, 14, 20), Color3.fromRGB(5, 6, 9)),
		Rotation = 90,
	}, backdrop)
	SurfaceTextures.decoratePanel(backdrop, "honed_slate", 0.19, 300)

	local panel = make("Frame", {
		Size = UDim2.fromScale(0.96, 0.94),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(13, 14, 19),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(panel, 16)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1, 0.55)
	make("UISizeConstraint", { MaxSize = Vector2.new(580, 640), MinSize = Vector2.new(320, 480) }, panel)

	closeButton = make("TextButton", {
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -38, 0, 10),
		BackgroundTransparency = 1,
		Text = "X",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Color3.fromRGB(190, 186, 178),
		Visible = false,
		Parent = panel,
	}, panel)
	closeButton.MouseButton1Click:Connect(function()
		LoadoutUI.hide()
	end)

	local brand = label(panel, "STEEL ARENA", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 10), 19, Color3.fromRGB(232, 201, 138))
	brand.TextXAlignment = Enum.TextXAlignment.Center
	profileLabel = label(panel, "", UDim2.fromOffset(150, 20), UDim2.fromOffset(14, 12), 9, Color3.fromRGB(190, 184, 170), Enum.TextXAlignment.Left)

	shopButton = make("TextButton", {
		Size = UDim2.fromOffset(76, 26),
		Position = UDim2.new(1, -120, 0, 10),
		BackgroundColor3 = Color3.fromRGB(22, 22, 30),
		BorderSizePixel = 0,
		Text = "МАГАЗИН",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		AutoButtonColor = false,
		Parent = panel,
	}, panel)
	corner(shopButton, 6)
	stroke(shopButton, Color3.fromRGB(232, 201, 138), 1, 0.6)
	shopButton.MouseButton1Click:Connect(function()
		LoadoutUI.onOpenShop()
	end)

	local helpButton = make("TextButton", {
		Size = UDim2.fromOffset(70, 26),
		Position = UDim2.new(1, -196, 0, 10),
		BackgroundColor3 = Color3.fromRGB(22, 22, 30),
		BorderSizePixel = 0,
		Text = "ПРАВИЛА",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		AutoButtonColor = false,
		Parent = panel,
	}, panel)
	corner(helpButton, 6)
	stroke(helpButton, Color3.fromRGB(232, 201, 138), 1, 0.6)
	helpButton.MouseButton1Click:Connect(function()
		LoadoutUI.onOpenHelp()
	end)
	label(panel, "БИЛДЫ АССАСИНА", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 35), 11, Color3.fromRGB(168, 166, 158))
	label(panel, "Каждый за себя · 8 бойцов · до 10 устранений", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 53), 10, Color3.fromRGB(126, 126, 122))

	local list = make("ScrollingFrame", {
		Name = "Builds",
		Size = UDim2.new(1, -28, 1, -384),
		Position = UDim2.fromOffset(14, 76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Color3.fromRGB(232, 201, 138),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = panel,
	}, panel)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	for index, id in Builds.ids do
		local build = Builds.get(id)
		local card = make("TextButton", {
			Name = id,
			Size = UDim2.new(1, 0, 0, 86),
			BackgroundColor3 = Color3.fromRGB(16, 17, 22),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = index,
			Parent = list,
		}, list)
		corner(card, 9)
		stroke(card, build.color, 1, 0.7)
		local stripe = make("Frame", {
			Name = "Stripe",
			Size = UDim2.new(0, 4, 1, -14),
			Position = UDim2.fromOffset(6, 7),
			BackgroundColor3 = build.color,
			BorderSizePixel = 0,
			Parent = card,
		}, card)
		corner(stripe, 2)
		label(card, build.name, UDim2.new(0, 120, 0, 24), UDim2.fromOffset(18, 8), 17, Color3.fromRGB(240, 238, 232), Enum.TextXAlignment.Left)
		label(card, build.role, UDim2.new(1, -260, 0, 16), UDim2.fromOffset(18, 32), 9, Color3.fromRGB(158, 157, 152), Enum.TextXAlignment.Left)
		label(card, healthSpeed(build), UDim2.new(1, -260, 0, 14), UDim2.fromOffset(18, 52), 9, build.color:Lerp(Color3.new(1, 1, 1), 0.35), Enum.TextXAlignment.Left)
		label(card, build.techniqueName, UDim2.new(0, 130, 0, 14), UDim2.new(1, -240, 0, 12), 9, Color3.fromRGB(206, 206, 200), Enum.TextXAlignment.Right)
		label(card, build.ultimateName, UDim2.new(0, 130, 0, 14), UDim2.new(1, -240, 0, 30), 9, Color3.fromRGB(206, 206, 200), Enum.TextXAlignment.Right)
		label(card, "ПРИЁМ / УЛЬТА", UDim2.new(0, 130, 0, 12), UDim2.new(1, -240, 0, 48), 8, Color3.fromRGB(120, 120, 116), Enum.TextXAlignment.Right)
		label(card, statusLine(build), UDim2.new(1, -272, 0, 14), UDim2.fromOffset(18, 68), 8, build.color:Lerp(Color3.new(1, 1, 1), 0.45), Enum.TextXAlignment.Left)
		card.MouseButton1Click:Connect(function()
			selectBuild(id)
		end)
		cardButtons[id] = card
	end

	abilityNote = label(panel, "", UDim2.new(1, -28, 0, 16), UDim2.new(0, 14, 1, -304), 10, Color3.fromRGB(196, 190, 176), Enum.TextXAlignment.Left)
	abilityNote.TextXAlignment = Enum.TextXAlignment.Center

	local armorLabel = label(panel, "БРОНЯ", UDim2.new(0, 60, 0, 16), UDim2.new(0, 16, 1, -284), 10, Color3.fromRGB(232, 201, 138), Enum.TextXAlignment.Left)
	local armorRow = make("Frame", {
		Size = UDim2.new(1, -32, 0, 30),
		Position = UDim2.new(0, 16, 1, -266),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = armorRow,
	}, armorRow)
	for index, id in { "light", "medium", "heavy" } do
		local armor = Builds.armors[id]
		local button = make("TextButton", {
			Size = UDim2.new(1 / 3, -4, 1, 0),
			BackgroundColor3 = Color3.fromRGB(17, 18, 24),
			BorderSizePixel = 0,
			Text = armor.name,
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			TextColor3 = Color3.fromRGB(226, 222, 212),
			AutoButtonColor = false,
			LayoutOrder = index,
			Parent = armorRow,
		}, armorRow)
		corner(button, 7)
		stroke(button, Color3.fromRGB(232, 201, 138), 1, 0.7)
		button.MouseButton1Click:Connect(function()
			selectedArmor = id
			refreshCards()
		end)
		armorButtons[id] = button
	end
	armorNote = label(panel, "", UDim2.new(1, -32, 0, 14), UDim2.new(0, 16, 1, -234), 9, Color3.fromRGB(150, 150, 146), Enum.TextXAlignment.Left)

	local passiveLabel = label(panel, "ТАЛАНТ", UDim2.new(0, 70, 0, 16), UDim2.new(0, 16, 1, -214), 10, Color3.fromRGB(232, 201, 138), Enum.TextXAlignment.Left)
	local passiveRow = make("Frame", {
		Size = UDim2.new(1, -32, 0, 28),
		Position = UDim2.new(0, 16, 1, -196),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = passiveRow,
	}, passiveRow)
	local passiveIds = { "pulse", "step", "breath", "focus", "iron" }
	for index, id in passiveIds do
		local passive = Builds.passives[id]
		local button = make("TextButton", {
			Size = UDim2.new(1 / 5, -4, 1, 0),
			BackgroundColor3 = Color3.fromRGB(17, 18, 24),
			BorderSizePixel = 0,
			Text = passive.name,
			Font = Enum.Font.GothamBold,
			TextSize = 9,
			TextColor3 = Color3.fromRGB(226, 222, 212),
			AutoButtonColor = false,
			LayoutOrder = index,
			Parent = passiveRow,
		}, passiveRow)
		corner(button, 6)
		stroke(button, Color3.fromRGB(232, 201, 138), 1, 0.7)
		button.MouseButton1Click:Connect(function()
			selectedPassive = id
			refreshCards()
		end)
		passiveButtons[id] = button
	end
	passiveNote = label(panel, "", UDim2.new(1, -32, 0, 14), UDim2.new(0, 16, 1, -166), 9, Color3.fromRGB(150, 150, 146), Enum.TextXAlignment.Left)

	label(panel, "СЛОЖНОСТЬ ИИ", UDim2.new(0, 110, 0, 14), UDim2.new(0, 16, 1, -146), 9, Color3.fromRGB(232, 201, 138), Enum.TextXAlignment.Left)
	local diffRow = make("Frame", {
		Size = UDim2.new(1, -32, 0, 26),
		Position = UDim2.new(0, 16, 1, -130),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = diffRow }, diffRow)
	local difficulties = { { "easy", "Спокойная" }, { "normal", "Обычная" }, { "hard", "Агрессивная" } }
	for index, entry in difficulties do
		local button = make("TextButton", {
			Size = UDim2.new(1 / 3, -4, 1, 0),
			BackgroundColor3 = Color3.fromRGB(17, 18, 24),
			BorderSizePixel = 0,
			Text = entry[2],
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = Color3.fromRGB(222, 218, 208),
			AutoButtonColor = false,
			LayoutOrder = index,
			Parent = diffRow,
		}, diffRow)
		corner(button, 6)
		stroke(button, Color3.fromRGB(232, 201, 138), 1, 0.7)
		button.MouseButton1Click:Connect(function()
			selectedDifficulty = entry[1]
			statusLabel.Text = DIFFICULTY_NOTES[entry[1]] or ""
			refreshCards()
		end)
		difficultyButtons[entry[1]] = button
	end

	deployButton = make("TextButton", {
		Name = "Deploy",
		Size = UDim2.new(1, -48, 0, 44),
		Position = UDim2.new(0.5, 0, 1, -62),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		BorderSizePixel = 0,
		Text = "В БОЙ",
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		TextColor3 = Color3.fromRGB(14, 14, 18),
		AutoButtonColor = false,
		Parent = panel,
	}, panel)
	corner(deployButton, 10)
	deployButton.MouseButton1Click:Connect(deploy)

	statusLabel = label(panel, "", UDim2.new(1, -32, 0, 14), UDim2.new(0, 16, 1, -16), 9, Color3.fromRGB(160, 158, 150), Enum.TextXAlignment.Left)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Center

	refreshCards()
end

function LoadoutUI.show()
	if not gui then
		return
	end
	gui.Enabled = true
	closeButton.Visible = player.Character ~= nil
	LoadoutUI.setDeployStatus("Выбери билд, броню и талант")
end

function LoadoutUI.hide()
	if gui then
		deployAttempt += 1
		gui.Enabled = false
	end
end

function LoadoutUI.setProfile(profile)
	if not profileLabel or typeof(profile) ~= "table" then
		return
	end
	profileLabel.Text = string.format("УР. %d · %s · ◈ %d", profile.level or 1, profile.title or "", profile.coins or 0)
end

function LoadoutUI.setDifficulty(level: string)
	if Builds and level then
		selectedDifficulty = level
		refreshCards()
	end
end

function LoadoutUI.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

return LoadoutUI
