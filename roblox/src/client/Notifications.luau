--!nonstrict
-- Stacked notices. Match events push here instead of a single fading line,
-- so two things can happen at once without hiding each other.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Notifications = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local stack: Frame
local items = {}
local built = false

local MAX_ITEMS = 4
local LIFE = 4.2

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

local function build()
	if built then
		return
	end
	built = true
	gui = make("ScreenGui", {
		Name = "SteelNotices",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 7,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)
	stack = make("Frame", {
		Name = "Stack",
		Size = UDim2.fromOffset(430, 140),
		Position = UDim2.new(0.5, 0, 0, 112),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	}, gui)
	make("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = stack,
	}, stack)
end

local function reorder()
	for index, item in items do
		item.row.LayoutOrder = index
		item.row.BackgroundTransparency = 0.16 + (index - 1) * 0.08
		local scale = 1 - (index - 1) * 0.04
		item.label.TextSize = math.floor(13 * scale)
	end
end

local function remove(item)
	for index, entry in items do
		if entry == item then
			table.remove(items, index)
			break
		end
	end
	if item.row.Parent then
		item.row:Destroy()
	end
	reorder()
end

function Notifications.push(text: string, color: Color3?)
	if typeof(text) ~= "string" or text == "" then
		return
	end
	build()
	local tint = color or Color3.fromRGB(232, 201, 138)
	local row = make("Frame", {
		Size = UDim2.fromOffset(420, 26),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
		Parent = stack,
	}, stack)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, row)
	make("UIStroke", { Color = tint, Thickness = 1, Transparency = 0.55 }, row)
	local bar = make("Frame", {
		Size = UDim2.fromOffset(3, 18),
		Position = UDim2.fromOffset(8, 4),
		BackgroundColor3 = tint,
		BorderSizePixel = 0,
		Parent = row,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 2) }, bar)
	local label = make("TextLabel", {
		Size = UDim2.new(1, -26, 1, 0),
		Position = UDim2.fromOffset(18, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(236, 232, 222),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	}, row)

	local item = { row = row, label = label, tint = tint }
	table.insert(items, item)
	if #items > MAX_ITEMS then
		remove(items[1])
	end
	reorder()

	row.BackgroundTransparency = 1
	label.TextTransparency = 1
	TweenService:Create(row, TweenInfo.new(0.16), { BackgroundTransparency = 0.16 }):Play()
	TweenService:Create(label, TweenInfo.new(0.16), { TextTransparency = 0 }):Play()

	task.delay(LIFE, function()
		if not row.Parent then
			return
		end
		TweenService:Create(row, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		task.wait(0.32)
		remove(item)
	end)
end

function Notifications.clear()
	for _, item in items do
		if item.row.Parent then
			item.row:Destroy()
		end
	end
	items = {}
end

function Notifications.init()
	build()
end

function Notifications.count(): number
	return #items
end

return Notifications
