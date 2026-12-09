--!nonstrict
-- Battle HUD: bars, ability buttons, radar, target bracket and end-of-round screen.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local Config = require(Shared.Config)
local TargetUtil = require(Shared.TargetUtil)
local Settings = require(Shared.Settings)

local Hud = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local stateFolder: Folder
local remotes
local character: any = nil
local gui: ScreenGui
local root: Frame
local hpFill, hpText, staminaPips, timerText, leaderText, killsText, placeText
local ultButton, ultLabel, techButton, techLabel, dashButton, jumpButton, attackButton
local heavyButton, executeButton, statusLabel, comboLabel, stormText, rewardText, deathKiller, tableButton
local lastReward = nil
local radarDots = {}
local radarFrame
local targetGui, targetHighlight
local flashFrame
local deathFrame, deathCountdown
local hitMarkerLines = {}
local lowHealth
local resultFrame, resultList, resultTitle, resultSub, resultTimer
local noticeLabel
local hudClock = 0
local shrineLine
local healthBars = {}
local lastHealth = 0
local uiClock = 0
local resultEndsAt = 0

Hud.onOpenSelect = function() end
Hud.onToggleScoreboard = function() end
Hud.onOpenSettings = function() end
Hud.onOpenHelp = function() end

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

local function gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?)
	make("UIGradient", {
		Color = ColorSequence.new(top, bottom),
		Rotation = rotation or 90,
	}, parent)
end

local function textLabel(parent: Instance, text: string, size: UDim2, position: UDim2, fontSize: number, color: Color3?, font: Enum.Font?)
	local label = make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		Font = font or Enum.Font.GothamBold,
		TextSize = fontSize,
		TextColor3 = color or Color3.fromRGB(236, 233, 226),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = parent,
	}, parent)
	return label
end

local function abilityButton(name: string, text: string, size: UDim2, position: UDim2, color: Color3)
	local button = make("TextButton", {
		Name = name,
		Size = size,
		Position = position,
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = color,
		TextWrapped = true,
		Parent = gui,
	}, gui)
	corner(button, 18)
	stroke(button, color, 1.4, 0.45)
	gradient(button, Color3.fromRGB(26, 28, 36), Color3.fromRGB(10, 11, 15))
	return button
end

local function buildTargetBracket()
	targetGui = make("BillboardGui", {
		Name = "TargetBracket",
		Size = UDim2.fromOffset(84, 108),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 60,
		Enabled = false,
		Parent = playerGui,
	}, playerGui)
	local gold = Color3.fromRGB(232, 201, 138)
	local corners = {
		{ UDim2.fromOffset(0, 0), 0 },
		{ UDim2.new(1, -16, 0, 0), 0 },
		{ UDim2.fromOffset(0, 92), 0 },
		{ UDim2.new(1, -16, 0, 92), 0 },
	}
	for _, c in corners do
		local line = make("Frame", {
			Size = UDim2.fromOffset(16, 2),
			Position = c[1],
			BackgroundColor3 = gold,
			BorderSizePixel = 0,
			Parent = targetGui,
		}, targetGui)
		line.Name = "Corner"
	end
	textLabel(targetGui, "ЦЕЛЬ", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, -20), 11, gold)
	targetHighlight = make("Highlight", {
		FillTransparency = 1,
		OutlineColor = gold,
		OutlineTransparency = 0.15,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Parent = playerGui,
	}, playerGui)
end

local function buildRadar()
	radarFrame = make("Frame", {
		Name = "Radar",
		Size = UDim2.fromOffset(156, 150),
		Position = UDim2.new(1, -18, 0, 62),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(radarFrame, 10)
	stroke(radarFrame, Color3.fromRGB(232, 201, 138), 1, 0.6)
	textLabel(radarFrame, "АРЕНА", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 2), 10, Color3.fromRGB(232, 201, 138))
	shrineLine = textLabel(radarFrame, "СВЯТИЛИЩЕ", UDim2.new(1, -16, 0, 14), UDim2.new(0, 8, 1, -18), 9, Color3.fromRGB(150, 160, 180))
	shrineLine.TextXAlignment = Enum.TextXAlignment.Left
	local map = make("Frame", {
		Size = UDim2.new(1, -16, 1, -46),
		Position = UDim2.fromOffset(8, 20),
		BackgroundColor3 = Color3.fromRGB(22, 24, 31),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = radarFrame,
	}, radarFrame)
	corner(map, 6)
	for i = 1, 2 do
		make("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromScale(0, i / 3),
			BackgroundColor3 = Color3.fromRGB(232, 201, 138),
			BackgroundTransparency = 0.85,
			BorderSizePixel = 0,
			Parent = map,
		}, map)
		make("Frame", {
			Size = UDim2.new(0, 1, 1, 0),
			Position = UDim2.fromScale(i / 3, 0),
			BackgroundColor3 = Color3.fromRGB(232, 201, 138),
			BackgroundTransparency = 0.85,
			BorderSizePixel = 0,
			Parent = map,
		}, map)
	end
	for i = 1, 10 do
		local dot = make("Frame", {
			Size = UDim2.fromOffset(6, 6),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(206, 74, 74),
			BorderSizePixel = 0,
			Visible = false,
			Parent = map,
		}, map)
		corner(dot, 4)
		radarDots[i] = dot
	end
end

local function buildBars()
	local hpBack = make("Frame", {
		Name = "HealthBack",
		Size = UDim2.fromOffset(276, 16),
		Position = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Color3.fromRGB(8, 9, 12),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(hpBack, 8)
	stroke(hpBack, Color3.fromRGB(232, 201, 138), 1, 0.35)
	hpFill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Config.Colors.Health,
		BorderSizePixel = 0,
		Parent = hpBack,
	}, hpBack)
	corner(hpFill, 8)
	gradient(hpFill, Color3.fromRGB(232, 108, 96), Color3.fromRGB(138, 34, 40))
	hpText = textLabel(hpBack, "100", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 12, Color3.fromRGB(255, 244, 232))
	hpText.TextXAlignment = Enum.TextXAlignment.Center

	local pipBack = make("Frame", {
		Size = UDim2.fromOffset(276, 8),
		Position = UDim2.fromOffset(18, 40),
		BackgroundTransparency = 1,
		Parent = gui,
	}, gui)
	staminaPips = {}
	for i = 1, Config.Stamina.Segments do
		local pip = make("Frame", {
			Size = UDim2.new(1 / Config.Stamina.Segments, -4, 1, 0),
			Position = UDim2.fromScale((i - 1) / Config.Stamina.Segments, 0),
			BackgroundColor3 = Config.Colors.Stamina,
			BorderSizePixel = 0,
			Parent = pipBack,
		}, pipBack)
		corner(pip, 4)
		staminaPips[i] = pip
	end
	textLabel(gui, "ВЫНОСЛИВОСТЬ", UDim2.fromOffset(200, 14), UDim2.fromOffset(20, 52), 9, Color3.fromRGB(176, 176, 166))
	statusLabel = textLabel(gui, "", UDim2.fromOffset(276, 16), UDim2.fromOffset(18, 66), 9, Color3.fromRGB(196, 208, 226))
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
end

local function buildTop()
	local top = make("Frame", {
		Name = "TopBar",
		Size = UDim2.fromOffset(360, 82),
		Position = UDim2.new(0.5, 0, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(top, 12)
	stroke(top, Color3.fromRGB(232, 201, 138), 1, 0.5)
	timerText = textLabel(top, "03:00", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 4), 24)
	leaderText = textLabel(top, "ЛИДЕР: —", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 34), 10, Color3.fromRGB(214, 198, 160))
	stormText = textLabel(top, "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 56), 9, Color3.fromRGB(170, 150, 220))
	killsText = textLabel(gui, "0 / 10", UDim2.fromOffset(148, 20), UDim2.fromOffset(18, 84), 14, Color3.fromRGB(232, 201, 138))
	killsText.TextXAlignment = Enum.TextXAlignment.Left
	placeText = textLabel(gui, "МЕСТО 1/8", UDim2.fromOffset(132, 20), UDim2.fromOffset(170, 84), 11, Color3.fromRGB(180, 180, 172))
	placeText.TextXAlignment = Enum.TextXAlignment.Left
end

local function buildActions()
	attackButton = abilityButton("Attack", "УДАР", UDim2.fromOffset(96, 96), UDim2.new(1, -16, 1, -16), Color3.fromRGB(238, 224, 196))
	attackButton.TextSize = 17
	techButton = abilityButton("Tech", "ПРИЁМ", UDim2.fromOffset(70, 70), UDim2.new(1, -122, 1, -16), Color3.fromRGB(160, 210, 255))
	ultButton = abilityButton("Ultimate", "УЛЬТА", UDim2.fromOffset(70, 70), UDim2.new(1, -122, 1, -96), Color3.fromRGB(232, 201, 138))
	dashButton = abilityButton("Dash", "РЫВОК", UDim2.fromOffset(62, 62), UDim2.new(1, -16, 1, -124), Color3.fromRGB(196, 206, 226))
	jumpButton = abilityButton("Jump", "ПРЫЖОК", UDim2.fromOffset(56, 56), UDim2.new(1, -200, 1, -166), Color3.fromRGB(176, 220, 190))
	techLabel = techButton
	ultLabel = ultButton
	heavyButton = abilityButton("Heavy", "ТЯЖ", UDim2.fromOffset(62, 62), UDim2.new(1, -200, 1, -16), Color3.fromRGB(255, 196, 140))
	heavyButton.TextSize = 11
	executeButton = abilityButton("Execute", "КАЗНЬ", UDim2.fromOffset(62, 62), UDim2.new(1, -200, 1, -92), Color3.fromRGB(255, 150, 140))
	executeButton.TextSize = 10
	executeButton.BackgroundTransparency = 0.55
	executeButton.TextTransparency = 0.35
	heavyButton.TextSize = 10

	local selectButton = make("TextButton", {
		Name = "ChangeBuild",
		Size = UDim2.fromOffset(92, 30),
		Position = UDim2.new(1, -18, 0, 216),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.2,
		Text = "БИЛД",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = gui,
	}, gui)
	corner(selectButton, 8)
	stroke(selectButton, Color3.fromRGB(232, 201, 138), 1, 0.55)
	selectButton.MouseButton1Click:Connect(function()
		Hud.onOpenSelect()
	end)

	tableButton = make("TextButton", {
		Name = "Table",
		Size = UDim2.fromOffset(92, 26),
		Position = UDim2.new(1, -18, 0, 250),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.2,
		Text = "ТАБЛО",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = gui,
	}, gui)
	corner(tableButton, 8)
	stroke(tableButton, Color3.fromRGB(232, 201, 138), 1, 0.55)
	tableButton.MouseButton1Click:Connect(function()
		Hud.onToggleScoreboard()
	end)

	local settingsButton = make("TextButton", {
		Name = "Settings",
		Size = UDim2.fromOffset(92, 26),
		Position = UDim2.new(1, -18, 0, 284),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.2,
		Text = "НАСТР",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = gui,
	}, gui)
	corner(settingsButton, 8)
	stroke(settingsButton, Color3.fromRGB(232, 201, 138), 1, 0.55)
	settingsButton.MouseButton1Click:Connect(function()
		Hud.onOpenSettings()
	end)

	local helpButton = make("TextButton", {
		Name = "Help",
		Size = UDim2.fromOffset(92, 26),
		Position = UDim2.new(1, -18, 0, 318),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.2,
		Text = "ПОМОЩЬ H",
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = gui,
	}, gui)
	corner(helpButton, 8)
	stroke(helpButton, Color3.fromRGB(232, 201, 138), 1, 0.55)
	helpButton.MouseButton1Click:Connect(function()
		Hud.onOpenHelp()
	end)

	local function fire(action: string)
		return function()
			if action == "attack" or action == "heavy" or action == "execute" then
				local target = character and TargetUtil.findTarget(character, 32)
				if target then
					local targetRoot = TargetUtil.root(target)
					if targetRoot then
						TargetUtil.facePoint(character, targetRoot.Position)
					end
				end
			elseif action == "jump" and character then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid.Jump = true
				end
			end
			remotes.Action:FireServer(action)
		end
	end
	attackButton.MouseButton1Click:Connect(fire("attack"))
	heavyButton.MouseButton1Click:Connect(fire("heavy"))
	executeButton.MouseButton1Click:Connect(fire("execute"))
	techButton.MouseButton1Click:Connect(fire("tech"))
	ultButton.MouseButton1Click:Connect(fire("ultimate"))
	dashButton.MouseButton1Click:Connect(fire("dash"))
	jumpButton.MouseButton1Click:Connect(fire("jump"))
end

local function buildOverlays()
	flashFrame = make("Frame", {
		Name = "HitFlash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(180, 40, 40),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 20,
		Parent = gui,
	}, gui)

	lowHealth = make("Frame", {
		Name = "LowHealth",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(120, 18, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = gui,
	}, gui)

	deathFrame = make("Frame", {
		Name = "Death",
		Size = UDim2.fromOffset(280, 96),
		Position = UDim2.fromScale(0.5, 0.42),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(8, 9, 12),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 15,
		Parent = gui,
	}, gui)
	corner(deathFrame, 12)
	stroke(deathFrame, Color3.fromRGB(206, 74, 74), 1.5, 0.25)
	textLabel(deathFrame, "УСТРАНЁН", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 8), 26, Color3.fromRGB(232, 108, 96), Enum.Font.GothamBold)
	deathCountdown = textLabel(deathFrame, "Возрождение через 4", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 50), 12, Color3.fromRGB(222, 216, 204))
	deathKiller = textLabel(deathFrame, "", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 68), 9, Color3.fromRGB(190, 160, 150))
	local change = make("TextButton", {
		Size = UDim2.fromOffset(160, 26),
		Position = UDim2.new(0.5, 0, 0, 74),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Text = "СМЕНИТЬ БИЛД",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		Parent = deathFrame,
	}, deathFrame)
	change.MouseButton1Click:Connect(function()
		Hud.onOpenSelect()
	end)

	noticeLabel = make("TextLabel", {
		Name = "Notice",
		Size = UDim2.fromOffset(420, 26),
		Position = UDim2.new(0.5, 0, 0, 86),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(232, 201, 138),
		TextTransparency = 1,
		ZIndex = 18,
		Parent = gui,
	}, gui)

	for i = 1, 4 do
		local dx = (i % 2 == 0) and 11 or -11
		local dy = (i <= 2) and -11 or 11
		local line = make("Frame", {
			Name = "HitLine",
			Size = UDim2.fromOffset(9, 2),
			Position = UDim2.new(0.5, dx, 0.5, dy),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = (dx * dy > 0) and 45 or -45,
			BackgroundColor3 = Color3.fromRGB(255, 240, 220),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 19,
			Parent = gui,
		}, gui)
		table.insert(hitMarkerLines, line)
	end

	comboLabel = make("TextLabel", {
		Name = "Combo",
		Size = UDim2.fromOffset(240, 34),
		Position = UDim2.new(0.5, 0, 1, -186),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(255, 226, 160),
		TextStrokeTransparency = 0.4,
		ZIndex = 12,
		Parent = gui,
	}, gui)

	resultFrame = make("Frame", {
		Name = "Result",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 7, 10),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	}, gui)
	local panel = make("Frame", {
		Size = UDim2.fromOffset(380, 420),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Parent = resultFrame,
	}, resultFrame)
	corner(panel, 14)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1.5, 0.25)
	resultTitle = textLabel(panel, "МАТЧ ОКОНЧЕН", UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 18), 24, Color3.fromRGB(232, 201, 138))
	resultSub = textLabel(panel, "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 54), 12, Color3.fromRGB(208, 202, 190))
	resultTimer = textLabel(panel, "", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 78), 10, Color3.fromRGB(150, 150, 146))
	rewardText = textLabel(panel, "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 96), 11, Color3.fromRGB(240, 212, 150))
	resultList = make("Frame", {
		Size = UDim2.new(1, -40, 0, 204),
		Position = UDim2.fromOffset(20, 118),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	make("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = resultList,
	}, resultList)
	local again = make("TextButton", {
		Size = UDim2.fromOffset(200, 40),
		Position = UDim2.new(0.5, 0, 1, -62),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		BorderSizePixel = 0,
		Text = "ВЫБРАТЬ БИЛД",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(16, 16, 20),
		Parent = panel,
	}, panel)
	corner(again, 10)
	again.MouseButton1Click:Connect(function()
		Hud.hideResult()
		Hud.onOpenSelect()
	end)
end

function Hud.init(localPlayer: Player, state: Folder, remoteFolder)
	player = localPlayer
	playerGui = player:WaitForChild("PlayerGui")
	stateFolder = state
	remotes = remoteFolder

	local existing = playerGui:FindFirstChild("SteelHUD")
	if existing then
		existing:Destroy()
	end
	gui = make("ScreenGui", {
		Name = "SteelHUD",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)
	root = make("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, gui)
	buildBars()
	buildTop()
	buildRadar()
	buildActions()
	buildOverlays()
	buildTargetBracket()

	-- Bars stay outside Root so they can hide with the character.
	local barsRoot = gui:FindFirstChild("HealthBack")
	Hud.setVisible(false)

	Workspace:WaitForChild("Fighters").ChildAdded:Connect(function(model)
		if model:IsA("Model") then
			Hud.addHealthBar(model)
		end
	end)
	for _, model in Workspace.Fighters:GetChildren() do
		if model:IsA("Model") then
			Hud.addHealthBar(model)
		end
	end

	RunService.RenderStepped:Connect(function(dt)
		uiClock += dt
		Hud.update(dt)
	end)
end

function Hud.setVisible(value: boolean)
	for _, frame in gui:GetChildren() do
		local toggle = frame:IsA("Frame") or frame:IsA("TextButton") or frame:IsA("TextLabel")
		if toggle and frame ~= resultFrame and frame ~= flashFrame and frame ~= noticeLabel then
			frame.Visible = value
		end
	end
	targetGui.Enabled = false
	targetHighlight.Enabled = false
end

function Hud.bindCharacter(model)
	character = model
	lastHealth = 0
	Hud.setVisible(model ~= nil)
	if model then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			lastHealth = humanoid.Health
		end
	end
end

-- Small cross that shows when the local fighter lands a hit.
function Hud.hitMarker(heavy: boolean)
	local color = heavy and Color3.fromRGB(255, 176, 120) or Color3.fromRGB(255, 240, 220)
	for _, line in hitMarkerLines do
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0.05
		TweenService:Create(line, TweenInfo.new(heavy and 0.45 or 0.3), { BackgroundTransparency = 1 }):Play()
	end
end

function Hud.flashHit(power: number, color: Color3?)
	flashFrame.BackgroundColor3 = color or Color3.fromRGB(190, 44, 44)
	flashFrame.BackgroundTransparency = 0.55
	TweenService:Create(flashFrame, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
end

function Hud.notice(text: string)
	noticeLabel.Text = text
	noticeLabel.TextTransparency = 0
	TweenService:Create(noticeLabel, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
end

function Hud.addHealthBar(model: Model)
	if healthBars[model] then
		return
	end
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local buildId = model:GetAttribute("BuildId")
	local color = buildId and Builds.get(buildId).color or Color3.fromRGB(206, 74, 74)
	local billboard = make("BillboardGui", {
		Name = "HealthBar",
		Size = UDim2.fromOffset(64, 7),
		StudsOffset = Vector3.new(0, 1.55, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 70,
		Adornee = head,
		Parent = playerGui,
	}, playerGui)
	local fill = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = billboard,
	}, billboard)
	corner(fill, 3)
	local back = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = billboard,
	}, billboard)
	stroke(back, Color3.fromRGB(8, 8, 10), 1, 0.1)
	healthBars[model] = { gui = billboard, fill = fill }
	model.AncestryChanged:Connect(function()
		if not model.Parent then
			billboard:Destroy()
			healthBars[model] = nil
		end
	end)
end

local function updateRadar(now: number)
	local map = radarFrame:FindFirstChild("Frame") or radarFrame:FindFirstChildWhichIsA("Frame")
	-- The map is the first child Frame after the title.
	if not map then
		return
	end
	local fighters = Workspace:FindFirstChild("Fighters")
	if not fighters then
		return
	end
	local index = 0
	for _, model in fighters:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("Alive") ~= false then
			local hrp = model:FindFirstChild("HumanoidRootPart")
			if hrp then
				index += 1
				local dot = radarDots[index]
				if dot then
					local x = math.clamp(0.5 + hrp.Position.X / (Config.Arena.HalfX * 2), 0.04, 0.96)
					local z = math.clamp(0.5 + hrp.Position.Z / (Config.Arena.HalfZ * 2), 0.04, 0.96)
					dot.Position = UDim2.fromScale(x, z)
					dot.Visible = true
					if model == character then
						dot.BackgroundColor3 = Color3.fromRGB(255, 226, 156)
						dot.Size = UDim2.fromOffset(8, 8)
					else
						local buildId = model:GetAttribute("BuildId")
						dot.BackgroundColor3 = buildId and Builds.get(buildId).color or Color3.fromRGB(206, 74, 74)
						dot.Size = UDim2.fromOffset(6, 6)
					end
				end
			end
		end
	end
	for i = index + 1, #radarDots do
		radarDots[i].Visible = false
	end
end

local function findBracketTarget(): Model?
	if not character or not character.Parent then
		return nil
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in Workspace:FindFirstChild("Fighters"):GetChildren() do
		if model:IsA("Model") and model ~= character and model:GetAttribute("Alive") ~= false then
			local other = model:FindFirstChild("HumanoidRootPart")
			if other then
				local dist = (other.Position - hrp.Position).Magnitude
				if dist < bestDist and dist < 38 then
					best, bestDist = model, dist
				end
			end
		end
	end
	return best
end

function Hud.update(dt: number)
	local t = Workspace:GetServerTimeNow()
	local top = gui:FindFirstChild("TopBar")
	local visible = character ~= nil and character.Parent ~= nil
	if top then
		top.Visible = visible
	end
	if not visible then
		return
	end
	radarFrame.Visible = Settings.read(player, "showRadar")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	local hp = humanoid and math.max(0, humanoid.Health / humanoid.MaxHealth) or 0
	hpFill.Size = UDim2.fromScale(hp, 1)
	hpText.Text = tostring(math.ceil(humanoid and humanoid.Health or 0))
	-- Red edge tint when health is low. Quiet, not a strobing effect.
	if alive and hp < 0.34 then
		lowHealth.BackgroundTransparency = 1 - (0.34 - hp) / 0.34 * 0.16
	else
		lowHealth.BackgroundTransparency = 1
	end
	if humanoid and humanoid.Health < lastHealth - 0.5 then
		Hud.flashHit(1)
	end
	lastHealth = humanoid and humanoid.Health or 0

	local stamina = character:GetAttribute("Stamina") or 0
	local segments = Config.Stamina.Segments
	for i, pip in staminaPips do
		local segmentValue = math.clamp(stamina - (i - 1) * (Config.Stamina.Max / segments), 0, Config.Stamina.Max / segments)
		pip.BackgroundTransparency = segmentValue > 1 and 0.1 or 0.85
	end

	local status = character:GetAttribute("Status") or ""
	local statusNames = {
		shield = "БАРЬЕР",
		burn = "ГОРЕНИЕ",
		slow = "ЗАМЕДЛЕНИЕ",
		mark = "МЕТКА",
		haste = "УСКОРЕНИЕ",
	}
	local tags = {}
	for token in string.gmatch(status, "[^,]+") do
		if statusNames[token] then
			table.insert(tags, statusNames[token])
		end
	end
	statusLabel.Text = table.concat(tags, " · ")

	local combo = character:GetAttribute("Combo") or 0
	comboLabel.Text = combo >= 2 and string.format("КОМБО ×%d", combo) or ""
	comboLabel.TextColor3 = combo >= 6 and Color3.fromRGB(255, 150, 120) or Color3.fromRGB(255, 226, 160)

	local stormActive = stateFolder:GetAttribute("StormActive") == true
	local stormRadius = stateFolder:GetAttribute("StormRadius") or Config.Storm.StartRadius
	if stormActive then
		stormText.Text = string.format("ЗОНА СЖАТИЯ · РАДИУС %d · УРОН %d/С", math.floor(stormRadius), Config.Storm.Dps)
		stormText.TextColor3 = Color3.fromRGB(196, 150, 255)
	else
		stormText.Text = "ЗОНА СТАБИЛЬНА"
		stormText.TextColor3 = Color3.fromRGB(140, 150, 160)
	end
	local shrineReady = stateFolder:GetAttribute("ShrineReady") == true
	local shrineLeft = stateFolder:GetAttribute("ShrineLeft") or 0
	if shrineReady then
		shrineLine.Text = "СВЯТИЛИЩЕ ГОТОВО"
		shrineLine.TextColor3 = Color3.fromRGB(232, 201, 138)
	else
		shrineLine.Text = "СВЯТИЛИЩЕ · " .. tostring(shrineLeft) .. " С"
		shrineLine.TextColor3 = Color3.fromRGB(142, 152, 166)
	end

	if stormActive then
		local fighterRoot = character:FindFirstChild("HumanoidRootPart")
		if fighterRoot then
			local outside = Config.flat(fighterRoot.Position).Magnitude - stormRadius
			if outside > 0 then
				stormText.Text = string.format("ВНЕ ЗОНЫ · ДО КРАЯ %d · УРОН %d/С", math.ceil(outside), Config.Storm.Dps)
				stormText.TextColor3 = Color3.fromRGB(255, 138, 138)
			end
		end
	end

	-- Execute becomes available when a nearby enemy is low or staggered.
	local canExecute = false
	local myRoot = character:FindFirstChild("HumanoidRootPart")
	if myRoot and alive then
		local fighters = Workspace:FindFirstChild("Fighters")
		if fighters then
			for _, other in fighters:GetChildren() do
				if other:IsA("Model") and other ~= character and other:GetAttribute("Alive") ~= false then
					local otherRoot = other:FindFirstChild("HumanoidRootPart")
					local hum = other:FindFirstChildOfClass("Humanoid")
					if otherRoot and hum and (otherRoot.Position - myRoot.Position).Magnitude <= Config.Execute.Reach then
						local low = hum.Health / hum.MaxHealth <= Config.Execute.Threshold
						local stunned = t < (other:GetAttribute("StunUntil") or 0)
						if low or stunned then
							canExecute = true
						end
					end
				end
			end
		end
	end
	executeButton.BackgroundTransparency = canExecute and 0.15 or 0.55
	executeButton.TextTransparency = canExecute and 0 or 0.4

	local timeLeft = stateFolder:GetAttribute("TimeLeft") or 0
	timerText.Text = string.format("%02d:%02d", math.floor(timeLeft / 60), math.floor(timeLeft % 60))
	leaderText.Text = "ЛИДЕР: " .. tostring(stateFolder:GetAttribute("LeaderName") or "—") .. " · " .. tostring(stateFolder:GetAttribute("LeaderKills") or 0)
	local kills = character:GetAttribute("Kills") or 0
	killsText.Text = "УСТРАНЕНИЯ " .. tostring(kills) .. " / " .. tostring(Config.Match.KillLimit)

	local place = 1
	for _, model in Workspace:FindFirstChild("Fighters"):GetChildren() do
		if model:IsA("Model") and model ~= character then
			if (model:GetAttribute("Kills") or 0) > kills then
				place += 1
			end
		end
	end
	placeText.Text = "МЕСТО " .. place .. "/8 · " .. (alive and "В БОЮ" or "ПАЛ")

	local ult = character:GetAttribute("UltCharge") or 0
	local techReadyAt = character:GetAttribute("TechReadyAt") or 0
	local dashReadyAt = character:GetAttribute("DashReadyAt") or 0
	local techLeft = math.max(0, techReadyAt - t)
	local dashLeft = math.max(0, dashReadyAt - t)
	local build = Builds.get(character:GetAttribute("BuildId") or "shadow")

	techButton.Text = techLeft > 0.05 and string.format("%s\n%.1f", build.techniqueShort, techLeft) or (build.techniqueShort .. "\nГОТОВ")
	techButton.TextTransparency = techLeft > 0.05 and 0.55 or 0
	ultButton.Text = string.format("УЛЬТА\n%d%%", math.floor(ult))
	ultButton.TextTransparency = ult >= 100 and 0 or 0.35
	ultButton.BackgroundColor3 = ult >= 100 and Color3.fromRGB(40, 36, 24) or Color3.fromRGB(12, 13, 18)
	dashButton.Text = dashLeft > 0.05 and string.format("РЫВОК\n%.1f", dashLeft) or "РЫВОК"
	dashButton.TextTransparency = dashLeft > 0.05 and 0.55 or 0
	attackButton.TextTransparency = alive and 0 or 0.6
	jumpButton.TextTransparency = alive and 0 or 0.6

	local respawnAt = player:GetAttribute("RespawnAt") or 0
	local dead = not alive or not character.Parent
	deathFrame.Visible = dead and respawnAt > t
	if dead and respawnAt > t then
		deathCountdown.Text = "Возрождение через " .. math.ceil(respawnAt - t)
		local killer = player:GetAttribute("LastKiller")
		deathKiller.Text = (killer and killer ~= "") and ("Убил: " .. killer) or "Наблюдение за ареной"
	end

	-- Target bracket.
	local target = findBracketTarget()
	if target then
		local hrp = target:FindFirstChild("HumanoidRootPart")
		targetGui.Adornee = hrp
		targetGui.Enabled = true
		targetHighlight.Adornee = target
		targetHighlight.Enabled = true
	else
		targetGui.Enabled = false
		targetHighlight.Enabled = false
	end

	-- Health bars.
	local fighters = Workspace:FindFirstChild("Fighters")
	if fighters then
		for model, bar in healthBars do
			if not model.Parent then
				bar.gui:Destroy()
				healthBars[model] = nil
			else
				local hum = model:FindFirstChildOfClass("Humanoid")
				local fraction = hum and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
				bar.fill.Size = UDim2.fromScale(fraction, 1)
				bar.gui.Enabled = hum ~= nil and hum.Health > 0
			end
		end
	end

	if uiClock > 0.2 then
		uiClock = 0
		updateRadar(t)
	end

	if resultEndsAt > 0 then
		local left = math.max(0, math.ceil(resultEndsAt - t))
		resultTimer.Text = "Новый раунд через " .. left .. " с"
		if left <= 0 then
			resultEndsAt = 0
		end
	end
end

function Hud.showResult(data)
	resultFrame.Visible = true
	resultTitle.Text = "МАТЧ ОКОНЧЕН"
	resultSub.Text = "Победитель: " .. tostring(data.winner or "—") .. (data.mutator and (" · " .. tostring(data.mutator)) or "")
	if typeof(data.mvp) == "table" then
		resultSub.Text = resultSub.Text .. string.format(" · MVP %s (%d урона)", tostring(data.mvp.name), tonumber(data.mvp.damage) or 0)
	end
	if lastReward then
		rewardText.Text = string.format("+%d ОПЫТА · +%d МОНЕТ · МЕСТО %d", lastReward.xp or 0, lastReward.coins or 0, lastReward.place or 0)
	else
		rewardText.Text = ""
	end
	lastReward = nil
	resultEndsAt = Workspace:GetServerTimeNow() + (data.next or 8)
	for _, row in resultList:GetChildren() do
		if row:IsA("Frame") then
			row:Destroy()
		end
	end
	local results = data.results or {}
	for i = 1, math.min(7, #results) do
		local row = results[i]
		local frame = make("Frame", {
			Size = UDim2.new(1, 0, 0, 27),
			BackgroundColor3 = row.isPlayer and Color3.fromRGB(36, 33, 24) or Color3.fromRGB(18, 19, 25),
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			LayoutOrder = i,
			Parent = resultList,
		}, resultList)
		corner(frame, 5)
		textLabel(frame, tostring(row.place), UDim2.fromOffset(30, 27), UDim2.fromOffset(6, 0), 11, Color3.fromRGB(232, 201, 138))
		local name = textLabel(frame, row.name, UDim2.new(0, 170, 0, 27), UDim2.fromOffset(36, 0), 12, Color3.fromRGB(232, 230, 222))
		name.TextXAlignment = Enum.TextXAlignment.Left
		local kills = textLabel(frame, tostring(row.kills) .. " уст.", UDim2.fromOffset(90, 27), UDim2.new(1, -100, 0, 0), 11, Color3.fromRGB(190, 188, 180))
		kills.TextXAlignment = Enum.TextXAlignment.Right
	end
end

function Hud.hideResult()
	resultFrame.Visible = false
	resultEndsAt = 0
end

function Hud.setReward(data)
	if typeof(data) == "table" then
		lastReward = data
	end
end

return Hud
