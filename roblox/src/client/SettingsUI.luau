--!nonstrict
-- Preferences panel. Values are applied at once and saved by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Settings = require(Shared.Settings)
local VfxTuning = require(Shared.VfxTuning)
local SurfaceTextures = require(script.Parent.Materials.SurfaceTextures)

local SettingsUI = {}

SettingsUI.onApply = function(_values) end
SettingsUI.onPreview = function() end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes
local gui: ScreenGui
local panel: Frame
local rows = {}
local current = Settings.normalized(nil)
local started = false

local ROWS = {
	{ key = "volume", title = "ЗВУК", kind = "number" },
	{ key = "shake", title = "ТРЯСКА КАМЕРЫ", kind = "number" },
	{ key = "hitNumbers", title = "ЧИСЛА УРОНА", kind = "toggle" },
	{ key = "showRadar", title = "РАДАР АРЕНЫ", kind = "toggle" },
	{ key = "vfxQuality", title = "КАЧЕСТВО ЭФФЕКТОВ", kind = "number" },
	{ key = "flash", title = "ВСПЫШКИ ЭКРАНА", kind = "number" },
	{ key = "surfaceTextures", title = "ТЕКСТУРЫ", kind = "toggle" },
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

local function label(parent: Instance, text: string, size: UDim2, position: UDim2, fontSize: number, color: Color3?)
	return make("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = fontSize,
		TextColor3 = color or Color3.fromRGB(236, 233, 226),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = parent,
	}, parent)
end

local function button(parent: Instance, text: string, size: UDim2, position: UDim2, color: Color3?): TextButton
	local btn = make("TextButton", {
		Size = size,
		Position = position,
		BackgroundColor3 = Color3.fromRGB(20, 22, 29),
		AutoButtonColor = false,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = color or Color3.fromRGB(232, 201, 138),
		Parent = parent,
	}, parent)
	corner(btn, 8)
	stroke(btn, color or Color3.fromRGB(232, 201, 138), 1, 0.6)
	return btn
end

local function valueText(key: string): string
	local value = current[key]
	if typeof(value) == "boolean" then
		return value and "ВКЛ" or "ВЫКЛ"
	end
	if key == "vfxQuality" then
		return VfxTuning.tier(value).name
	end
	return string.format("%d%%", math.floor(value * 100 + 0.5))
end

local function refresh()
	for key, row in rows do
		row.value.Text = valueText(key)
		local value = current[key]
		row.value.TextColor3 = (typeof(value) == "boolean" and not value) and Color3.fromRGB(150, 150, 146)
			or Color3.fromRGB(232, 201, 138)
		if row.toggle then
			row.toggle.Text = value and "ВКЛ" or "ВЫКЛ"
			row.toggle.TextColor3 = value and Color3.fromRGB(214, 240, 208) or Color3.fromRGB(190, 150, 150)
		end
	end
end

local function apply()
	current = Settings.normalized(current)
	Settings.applyToPlayer(player, current)
	refresh()
	SettingsUI.onApply(current)
	if remotes then
		remotes.Shop:FireServer({ action = "settings", settings = current })
	end
end

local function buildRow(order: number, spec)
	local row = make("Frame", {
		Name = "Row_" .. spec.key,
		Size = UDim2.new(1, -32, 0, 46),
		Position = UDim2.fromOffset(16, 74 + (order - 1) * 52),
		BackgroundColor3 = Color3.fromRGB(17, 19, 25),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Parent = panel,
	}, panel)
	corner(row, 10)
	label(row, spec.title, UDim2.new(1, -170, 1, 0), UDim2.fromOffset(14, 0), 12, Color3.fromRGB(214, 208, 196))

	local entry = { value = nil, toggle = nil }
	if spec.kind == "toggle" then
		local toggle = button(row, "ВКЛ", UDim2.fromOffset(92, 30), UDim2.new(1, -106, 0.5, -15))
		toggle.TextSize = 12
		toggle.MouseButton1Click:Connect(function()
			current[spec.key] = not current[spec.key]
			apply()
		end)
		entry.toggle = toggle
	else
		local minus = button(row, "−", UDim2.fromOffset(32, 30), UDim2.new(1, -134, 0.5, -15))
		local plus = button(row, "+", UDim2.fromOffset(32, 30), UDim2.new(1, -44, 0.5, -15))
		entry.value = label(row, "", UDim2.fromOffset(52, 30), UDim2.new(1, -98, 0.5, -15), if spec.key == "vfxQuality" then 9 else 13, Color3.fromRGB(232, 201, 138))
		entry.value.TextXAlignment = Enum.TextXAlignment.Center
		minus.MouseButton1Click:Connect(function()
			current[spec.key] = Settings.step(spec.key, current[spec.key], -1)
			apply()
		end)
		plus.MouseButton1Click:Connect(function()
			current[spec.key] = Settings.step(spec.key, current[spec.key], 1)
			apply()
		end)
	end
	if not entry.value then
		entry.value = entry.toggle
	end
	rows[spec.key] = entry
end

local function build(values)
	if started then
		return
	end
	started = true
	current = Settings.normalized(values)

	gui = make("ScreenGui", {
		Name = "SteelSettings",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 30,
		Enabled = false,
		Parent = playerGui,
	}, playerGui)

	local dim = make("TextButton", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(6, 7, 10),
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Text = "",
		Parent = gui,
	}, gui)
	dim.MouseButton1Click:Connect(function()
		SettingsUI.hide()
	end)

	panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(360, 514),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(12, 13, 18),
		BackgroundTransparency = 0.03,
		BorderSizePixel = 0,
		Parent = gui,
	}, gui)
	corner(panel, 14)
	stroke(panel, Color3.fromRGB(232, 201, 138), 1.5, 0.3)
	SurfaceTextures.decoratePanel(panel, "shinobi_twill", 0.1, 150)

	local title = label(panel, "НАСТРОЙКИ", UDim2.new(1, -32, 0, 30), UDim2.fromOffset(16, 16), 20, Color3.fromRGB(232, 201, 138))
	title.TextXAlignment = Enum.TextXAlignment.Center
	local hint = label(panel, "Сохраняются в профиле", UDim2.new(1, -32, 0, 18), UDim2.fromOffset(16, 46), 10, Color3.fromRGB(150, 150, 146))
	hint.TextXAlignment = Enum.TextXAlignment.Center

	for order, spec in ROWS do
		buildRow(order, spec)
	end

	local preview = button(panel, "ПРОСМОТР ЭФФЕКТОВ", UDim2.new(1, -32, 0, 27), UDim2.fromOffset(16, 432))
	preview.TextSize = 11
	preview.Activated:Connect(function()
		SettingsUI.onPreview()
	end)

	local reset = button(panel, "СБРОС", UDim2.fromOffset(120, 34), UDim2.fromOffset(16, 466))
	reset.TextSize = 12
	reset.MouseButton1Click:Connect(function()
		current = Settings.normalized(nil)
		apply()
	end)

	local close = button(panel, "ЗАКРЫТЬ", UDim2.fromOffset(160, 34), UDim2.new(1, -176, 0, 466), Color3.fromRGB(232, 201, 138))
	close.BackgroundColor3 = Color3.fromRGB(232, 201, 138)
	close.TextColor3 = Color3.fromRGB(16, 16, 20)
	close.TextSize = 12
	close.MouseButton1Click:Connect(function()
		SettingsUI.hide()
	end)

	refresh()
end

function SettingsUI.init(remoteFolder, values)
	remotes = remoteFolder
	build(values or Settings.normalized(nil))
end

function SettingsUI.show(values)
	build(values or current)
	if typeof(values) == "table" then
		current = Settings.normalized(values)
		refresh()
	end
	gui.Enabled = true
end

function SettingsUI.hide()
	if gui then
		gui.Enabled = false
	end
end

function SettingsUI.toggle()
	if not gui then
		return
	end
	if gui.Enabled then
		SettingsUI.hide()
	else
		SettingsUI.show()
	end
end

function SettingsUI.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

function SettingsUI.setProfile(data)
	if typeof(data) ~= "table" or typeof(data.settings) ~= "table" then
		return
	end
	current = Settings.normalized(data.settings)
	Settings.applyToPlayer(player, current)
	if gui then
		refresh()
	end
	SettingsUI.onApply(current)
end

function SettingsUI.get()
	return current
end

SettingsUI.Config = Config

return SettingsUI
