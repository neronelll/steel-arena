--!nonstrict
-- Controls and rules panel. Opened with H or the ПОМОЩЬ button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local HelpUI = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local started = false

local LINES = {
	{ "ДВИЖЕНИЕ", "WASD или стик. Мышью камера. Сенсор: джойстик." },
	{ "УДАР", "ЛКМ · кнопка УДАР. Автозахват ближней цели." },
	{ "РЫВОК", "ПРОБЕЛ · кнопка РЫВОК. Даёт кадры неуязвимости." },
	{ "ПРИЁМ", "Q · кнопка ПРИЁМ. Своя техника у каждого билда." },
	{ "УЛЬТА", "E · кнопка УЛЬТА. Нужно 100 заряда." },
	{ "ТЯЖЁЛЫЙ", "R · кнопка ТЯЖ. Ломает стойку, тратит выносливость." },
	{ "КАЗНЬ", "X · кнопка КАЗНЬ. Добивает раненого или оглушённого." },
	{ "ПРЫЖОК", "F · кнопка ПРЫЖОК. Перепрыгивает низкие стены." },
	{ "СПЕКТАТОР", "V или C. Переключение по павшим бойцам." },
	{ "ТАБЛО", "Tab · кнопка ТАБЛО. Счёт и серии." },
	{ "ЗАДАНИЯ", "K. Цели и награды за прогресс." },
	{ "ДОСТИЖЕНИЯ", "L. Значки за всю историю профиля." },
	{ "МАГАЗИН", "B. Косметика, следы и эффекты за монеты." },
	{ "НАСТРОЙКИ", "P · кнопка НАСТР. Звук, тряска, радар." },
	{ "ПОМОЩЬ", "H. Открывает эту страницу." },
}

local RULES = {
	"Держи серии: 3 устранения дают барьер, 5 — лечение, 7 — ульту.",
	"Зона сжатия начинается после " .. Config.Storm.StartAt .. " с. Держись ближе к храму.",
	"Идеальный рывок под удар даёт контратаку и урон ×1.5.",
	"Билд меняется после смерти или между раундами.",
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

local function label(parent: Instance, text: string, size: UDim2, position: UDim2, fontSize: number, color: Color3?, align: Enum.TextXAlignment?)
	return make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = fontSize,
		TextColor3 = color or Color3.fromRGB(220, 216, 206),
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		Parent = parent,
	}, parent)
end

local function build()
	if started then
		return
	end
	started = true

	gui = make("ScreenGui", {
		Name = "SteelHelp",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 29,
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
		HelpUI.hide()
	end)

	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(660, 520),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, panel)
	make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1.5, Transparency = 0.3 }, panel)

	local title = label(panel, "УПРАВЛЕНИЕ И ПРАВИЛА", UDim2.new(1, -32, 0, 30), UDim2.fromOffset(16, 14), 20, Color3.fromRGB(232, 201, 138))
	title.TextXAlignment = Enum.TextXAlignment.Center

	local left = make("Frame", {
		Size = UDim2.new(0.5, -20, 1, -92),
		Position = UDim2.fromOffset(16, 52),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)
	local right = make("Frame", {
		Size = UDim2.new(0.5, -20, 1, -92),
		Position = UDim2.new(0.5, 4, 0, 52),
		BackgroundTransparency = 1,
		Parent = panel,
	}, panel)

	local y = 0
	for _, line in LINES do
		label(left, line[1], UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, y), 11, Color3.fromRGB(232, 201, 138))
		label(left, line[2], UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, y + 14), 10, Color3.fromRGB(196, 192, 184))
		y += 27
	end

	label(right, "ПРАВИЛА РАУНДА", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 0), 12, Color3.fromRGB(232, 201, 138))
	local ry = 20
	for _, rule in RULES do
		label(right, "· " .. rule, UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, ry), 10)
		ry += 38
	end
	label(right, string.format("ВЕРСИЯ %s", Config.Version), UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, ry + 10), 9, Color3.fromRGB(140, 140, 136))

	local close = make("TextButton", {
		Size = UDim2.fromOffset(180, 36),
		Position = UDim2.new(0.5, 0, 1, -48),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(232, 201, 138),
		AutoButtonColor = false,
		Text = "ПОНЯТНО",
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(16, 16, 20),
		Parent = panel,
	}, panel)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, close)
	close.MouseButton1Click:Connect(function()
		HelpUI.hide()
	end)
end

function HelpUI.init()
	build()
end

function HelpUI.show()
	build()
	gui.Enabled = true
end

function HelpUI.hide()
	if gui then
		gui.Enabled = false
	end
end

function HelpUI.toggle()
	if not gui then
		build()
	end
	if gui.Enabled then
		HelpUI.hide()
	else
		HelpUI.show()
	end
end

return HelpUI
