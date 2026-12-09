--!nonstrict
-- On-screen markers for the shrine and the storm edge. Off-screen targets are
-- pushed to the border of the screen, so the objective is always readable.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local Compass = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local state = ReplicatedStorage:WaitForChild("SteelArenaState")
local gui: ScreenGui
local markers = {}
local built = false
local clock = 0

local MARGIN = 42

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

local function marker(name: string, color: Color3)
	local frame = make("Frame", {
		Name = name,
		Size = UDim2.fromOffset(88, 30),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, gui)
	local label = make("TextLabel", {
		Size = UDim2.fromScale(1, 0.5),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = color,
		TextStrokeTransparency = 0.45,
		Parent = frame,
	}, frame)
	local distance = make("TextLabel", {
		Size = UDim2.fromScale(1, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundTransparency = 1,
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 9,
		TextColor3 = Color3.fromRGB(200, 198, 190),
		TextStrokeTransparency = 0.6,
		Parent = frame,
	}, frame)
	local entry = { frame = frame, label = label, distance = distance, color = color }
	markers[name] = entry
	return entry
end

local function build()
	if built then
		return
	end
	built = true
	gui = make("ScreenGui", {
		Name = "SteelCompass",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 8,
		Parent = playerGui,
	}, playerGui)
	marker("Shrine", Color3.fromRGB(232, 201, 138))
	marker("Storm", Color3.fromRGB(196, 150, 255))
	marker("Temple", Color3.fromRGB(180, 200, 230))
end

local function clampToScreen(camera, position: Vector3): (Vector2, boolean)
	local viewport = camera.ViewportSize
	local point, onScreen = camera:WorldToViewportPoint(position)
	local screen = Vector2.new(point.X, point.Y)
	if onScreen and point.Z > 0 then
		local inside = screen.X > MARGIN and screen.X < viewport.X - MARGIN
			and screen.Y > MARGIN and screen.Y < viewport.Y - MARGIN
		if inside then
			return screen, false
		end
	end
	local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
	local relative = Vector2.new(point.X - center.X, point.Y - center.Y)
	if point.Z <= 0 then
		relative = Vector2.new(-relative.X, -relative.Y)
	end
	if relative.Magnitude < 1 then
		relative = Vector2.new(0, 1)
	end
	relative = relative.Unit
	local half = Vector2.new(viewport.X * 0.5 - MARGIN, viewport.Y * 0.5 - MARGIN)
	local scale = math.min(half.X / math.max(0.001, math.abs(relative.X)), half.Y / math.max(0.001, math.abs(relative.Y)))
	return center + relative * scale, true
end

local function place(entry, camera, position: Vector3, text: string, distanceText: string)
	local screen, offScreen = clampToScreen(camera, position)
	entry.frame.Visible = true
	entry.frame.Position = UDim2.fromOffset(screen.X, screen.Y)
	entry.label.Text = offScreen and ("▲ " .. text) or text
	entry.distance.Text = distanceText
	entry.label.TextColor3 = offScreen and entry.color or entry.color:Lerp(Color3.new(1, 1, 1), 0.25)
end

local function update()
	local character = player.Character
	local camera = Workspace.CurrentCamera
	if not character or not character.Parent or not camera then
		for _, entry in markers do
			entry.frame.Visible = false
		end
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or (humanoid and humanoid.Health <= 0) then
		for _, entry in markers do
			entry.frame.Visible = false
		end
		return
	end

	local position = root.Position

	-- Shrine: only while it is charged and can be used.
	local shrineReady = state:GetAttribute("ShrineReady") == true
	local shrineEntry = markers.Shrine
	local shrine = Workspace:FindFirstChild("Shrine")
	local beam = shrine and shrine:FindFirstChild("ShrineBeam")
	if shrineReady and beam and beam:IsA("BasePart") then
		local distance = (Config.flat(beam.Position) - Config.flat(position)).Magnitude
		place(shrineEntry, camera, beam.Position + Vector3.new(0, 2, 0), "СВЯТИЛИЩЕ",
			string.format("%d м", math.floor(distance)))
	else
		shrineEntry.frame.Visible = false
	end

	-- Storm: show the way back to the safe circle while outside it.
	local stormEntry = markers.Storm
	local stormActive = state:GetAttribute("StormActive") == true
	local radius = tonumber(state:GetAttribute("StormRadius")) or Config.Storm.StartRadius
	local fromCenter = Config.flat(position).Magnitude
	if stormActive and fromCenter > radius then
		local toward = Vector3.new(0, position.Y, 0) - position
		if toward.Magnitude < 0.5 then
			toward = Vector3.new(1, 0, 0)
		end
		local target = position + toward.Unit * math.min(20, fromCenter - radius + 6)
		place(stormEntry, camera, target, "В ЗОНУ", string.format("%d м", math.ceil(fromCenter - radius)))
	else
		stormEntry.frame.Visible = false
	end

	-- Temple marker keeps the center readable in fog.
	local templeEntry = markers.Temple
	if not shrineReady and fromCenter > 26 then
		place(templeEntry, camera, Vector3.new(0, position.Y + 6, 0), "ХРАМ",
			string.format("%d м", math.floor(fromCenter)))
	else
		templeEntry.frame.Visible = false
	end
end

function Compass.init()
	build()
	RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if clock < 0.1 then
			return
		end
		clock = 0
		pcall(update)
	end)
end

function Compass.setVisible(value: boolean)
	if gui then
		gui.Enabled = value
	end
end

return Compass
