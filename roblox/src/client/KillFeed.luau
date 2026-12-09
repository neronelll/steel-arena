--!nonstrict
-- Kill feed and streak banners.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local KillFeed = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui: ScreenGui
local list: Frame
local rows = {}
local banner, bannerLabel, bannerSub
local bannerUntil = 0
local bannerVisible = false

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

local function hex(color: Color3): string
	return "#" .. color:ToHex()
end

function KillFeed.init()
	local existing = playerGui:FindFirstChild("SteelKillFeed")
	if existing then
		existing:Destroy()
	end
	gui = make("ScreenGui", {
		Name = "SteelKillFeed",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	}, playerGui)

	list = make("Frame", {
		Name = "Feed",
		Size = UDim2.fromOffset(270, 140),
		Position = UDim2.fromOffset(18, 112),
		AnchorPoint = Vector2.new(0, 0),
		BackgroundTransparency = 1,
		Parent = gui,
	}, gui)
	make("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = list,
	}, list)

	banner = make("Frame", {
		Name = "StreakBanner",
		Size = UDim2.fromOffset(340, 54),
		Position = UDim2.new(0.5, 0, 0, 92),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	}, gui)
	local corner = make("UICorner", { CornerRadius = UDim.new(0, 10) }, banner)
	local stroke = make("UIStroke", { Color = Color3.fromRGB(232, 201, 138), Thickness = 1.2, Transparency = 0.4 }, banner)
	bannerLabel = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Color3.fromRGB(255, 240, 208),
		Text = "",
		Parent = banner,
	}, banner)
	bannerSub = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 30),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = Color3.fromRGB(200, 196, 186),
		Text = "",
		Parent = banner,
	}, banner)

	RunService.RenderStepped:Connect(function()
		if bannerVisible and Workspace:GetServerTimeNow() >= bannerUntil then
			bannerVisible = false
			TweenService:Create(banner, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(bannerLabel, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			TweenService:Create(bannerSub, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.delay(0.35, function()
				if not bannerVisible then
					banner.Visible = false
				end
			end)
		end
	end)
end

function KillFeed.add(data)
	if not gui or typeof(data) ~= "table" then
		return
	end
	local row = make("Frame", {
		Size = UDim2.fromOffset(270, 24),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		Parent = list,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	make("UIStroke", { Color = Color3.fromRGB(70, 70, 80), Thickness = 1, Transparency = 0.6 }, row)
	local label = make("TextLabel", {
		Size = UDim2.new(1, -14, 1, 0),
		Position = UDim2.fromOffset(7, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(226, 222, 212),
		RichText = true,
		Text = string.format(
			'<font color="%s">%s</font> <font color="#9a9a92">›</font> <font color="%s">%s</font>',
			hex(data.killerColor or Color3.fromRGB(232, 201, 138)),
			tostring(data.killer or "?"),
			hex(data.victimColor or Color3.fromRGB(206, 74, 74)),
			tostring(data.victim or "?")
		),
		Parent = row,
	}, row)
	if data.isPlayerKiller then
		label.TextColor3 = Color3.fromRGB(255, 244, 224)
	end
	table.insert(rows, row)
	if #rows > 5 then
		local old = table.remove(rows, 1)
		if old then
			old:Destroy()
		end
	end
	label.TextTransparency = 0.2
	TweenService:Create(label, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
	task.delay(6, function()
		if row.Parent then
			TweenService:Create(row, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.delay(0.45, function()
				row:Destroy()
			end)
		end
	end)
end

-- Field pickup. Short line so the feed stays readable.
function KillFeed.pickup(data)
	if not gui or typeof(data) ~= "table" then
		return
	end
	local names = {
		health = "+ИСЦЕЛЕНИЕ",
		stamina = "+ВЫНОСЛИВОСТЬ",
		ult = "+УЛЬТА",
		haste = "+УСКОРЕНИЕ",
		shield = "+БАРЬЕР",
	}
	local row = make("Frame", {
		Size = UDim2.fromOffset(270, 20),
		BackgroundColor3 = Color3.fromRGB(10, 11, 15),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Parent = list,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, row)
	local color = data.color or Color3.fromRGB(232, 201, 138)
	local label = make("TextLabel", {
		Size = UDim2.new(1, -12, 1, 0),
		Position = UDim2.fromOffset(6, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(210, 206, 198),
		RichText = true,
		Text = string.format(
			'<font color="%s">%s</font> <font color="#8a8a82">·</font> <font color="%s">%s</font>',
			hex(color:Lerp(Color3.new(1, 1, 1), 0.35)),
			tostring(data.name or "?"),
			hex(color),
			names[data.kind] or "+БОНУС"
		),
		Parent = row,
	}, row)
	table.insert(rows, row)
	if #rows > 5 then
		local old = table.remove(rows, 1)
		if old then
			old:Destroy()
		end
	end
	task.delay(4, function()
		if row.Parent then
			TweenService:Create(row, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
			task.delay(0.4, function()
				row:Destroy()
			end)
		end
	end)
end

function KillFeed.streak(data)
	if not gui or typeof(data) ~= "table" then
		return
	end
	local streak = tonumber(data.streak) or 0
	local isLocal = data.name == player.DisplayName
	banner.Visible = true
	banner.BackgroundTransparency = 0.15
	bannerLabel.TextTransparency = 0
	bannerSub.TextTransparency = 0
	if data.color then
		local border = banner:FindFirstChildOfClass("UIStroke")
		if border then
			border.Color = data.color
		end
	end
	bannerLabel.Text = string.format("%s · %d", tostring(data.name or "?"), streak)
	bannerLabel.TextColor3 = isLocal and Color3.fromRGB(255, 236, 190) or Color3.fromRGB(240, 230, 210)
	local titles = {
		[3] = "Серия из трёх · барьер",
		[5] = "Пятёрка · лечение и ускорение",
		[7] = "Семёрка · заряд ульты",
		[10] = "Десятка · неудержим",
	}
	bannerSub.Text = titles[streak] or "Серия устранений"
	bannerUntil = Workspace:GetServerTimeNow() + 2.4
	bannerVisible = true
end

return KillFeed
