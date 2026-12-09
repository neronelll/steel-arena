--!nonstrict
-- Field pickups: health, stamina, ultimate charge, haste and shields.
-- The server owns the pads, the roll and the cooldown.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local Characters = require(script.Parent.Characters)

local Powerups = {}

local folder: Folder
local pads = {}
local active = true
local effectRemote: RemoteEvent
local matchRemote = nil
local rng = Random.new()

local COLORS = {
	health = Color3.fromRGB(240, 96, 112),
	stamina = Color3.fromRGB(232, 206, 120),
	ult = Color3.fromRGB(190, 130, 255),
	haste = Color3.fromRGB(120, 220, 240),
	shield = Color3.fromRGB(140, 200, 255),
}

local function makePad(position: Vector3)
	local base = Instance.new("Part")
	base.Name = "PowerupPad"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(0.3, 5.4, 5.4)
	base.CFrame = CFrame.new(position.X, 0.18, position.Z) * CFrame.Angles(0, 0, math.rad(90))
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CastShadow = false
	base.Material = Enum.Material.Neon
	base.Color = Config.Colors.Gold
	base.Transparency = 0.72
	base.Parent = folder

	local orb = Instance.new("Part")
	orb.Name = "Pickup"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(1.9, 1.9, 1.9)
	orb.CFrame = CFrame.new(position.X, 2.6, position.Z)
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanQuery = false
	orb.CastShadow = false
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(240, 120, 120)
	orb.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = orb.Color
	light.Range = 18
	light.Brightness = 2.2
	light.Shadows = false
	light.Parent = orb

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PickupTag"
	billboard.Size = UDim2.fromOffset(130, 26)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 80
	billboard.Adornee = orb
	billboard.Parent = orb
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.Text = ""
	label.TextColor3 = Color3.fromRGB(240, 236, 226)
	label.TextStrokeTransparency = 0.35
	label.Parent = billboard

	local spin = TweenService:Create(orb, TweenInfo.new(2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {
		CFrame = orb.CFrame * CFrame.Angles(0, math.pi * 2, 0) * CFrame.new(0, 0.5, 0),
	})
	spin:Play()

	return {
		position = position,
		base = base,
		orb = orb,
		light = light,
		label = label,
		spin = spin,
		kind = "health",
		readyAt = 0,
	}
end

local function randomKind(): string
	local total = 0
	for _, entry in Config.Powerups.Kinds do
		total += entry.weight
	end
	local roll = rng:NextNumber(0, total)
	for _, entry in Config.Powerups.Kinds do
		roll -= entry.weight
		if roll <= 0 then
			return entry.id
		end
	end
	return "health"
end

local function setName(pad)
	local kind = pad.kind
	local entry
	for _, row in Config.Powerups.Kinds do
		if row.id == kind then
			entry = row
		end
	end
	local color = COLORS[kind] or Color3.fromRGB(240, 120, 120)
	pad.orb.Color = color
	pad.orb.Transparency = 0
	pad.orb.CanQuery = false
	pad.light.Color = color
	pad.light.Brightness = 2.2
	pad.base.Color = color
	pad.label.Text = entry and entry.name or kind
	pad.label.TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45)
	pad.orb.Transparency = 0
end

function Powerups.reset()
	for _, pad in pads do
		pad.kind = randomKind()
		pad.readyAt = 0
		setName(pad)
	end
	active = true
end

function Powerups.setActive(value: boolean)
	active = value
end

local function apply(st, kind): boolean
	local now = Characters.now()
	if kind == "health" then
		local model = st.model
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return false
		end
		if humanoid.Health >= humanoid.MaxHealth - 0.5 then
			return false
		end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Powerups.Effects.health.heal)
	elseif kind == "stamina" then
		st.stamina = Config.Stamina.Max
		st.staminaSpentAt = 0
	elseif kind == "ult" then
		if st.ult >= Config.Combat.UltMax - 1 then
			return false
		end
		st.ult = math.min(Config.Combat.UltMax, st.ult + Config.Powerups.Effects.ult.ult)
	elseif kind == "haste" then
		st.hasteUntil = now + Config.Powerups.Effects.haste.duration
	elseif kind == "shield" then
		st.shield = math.max(st.shield or 0, Config.Powerups.Effects.shield.amount)
		st.shieldUntil = now + Config.Powerups.Effects.shield.duration
	else
		return false
	end
	return true
end

function Powerups.update()
	if not active then
		return
	end
	local now = Characters.now()
	for _, pad in pads do
		if now >= pad.readyAt then
			for model, st in Characters.all() do
				if st.alive and model.Parent then
					local root = model:FindFirstChild("HumanoidRootPart")
					if root and (Config.flat(root.Position) - Config.flat(pad.position)).Magnitude <= Config.Powerups.Radius then
						if apply(st, pad.kind) then
							Characters.sync(st)
							pad.readyAt = now + Config.Powerups.Respawn
							pad.orb.Transparency = 1
							pad.light.Brightness = 0
							pad.label.Text = ""
							local color = COLORS[pad.kind] or Config.Colors.Gold
							if matchRemote then
								matchRemote:FireAllClients("pickup", { name = st.name, kind = pad.kind, color = color })
							end
							if effectRemote then
								effectRemote:FireAllClients("powerup", {
									pos = pad.position + Vector3.new(0, 2.4, 0),
									color = color,
									kind = pad.kind,
									model = model,
									name = st.name,
								})
							end
							task.delay(Config.Powerups.Respawn, function()
								if pad.orb.Parent and active then
									pad.kind = randomKind()
									setName(pad)
								end
							end)
							break
						end
					end
				end
			end
		end
	end
end

function Powerups.init(remote: RemoteEvent, events: RemoteEvent?)
	effectRemote = remote
	matchRemote = events
	local existing = Workspace:FindFirstChild("Powerups")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Powerups"
	folder.Parent = Workspace

	pads = {}
	for i = 1, math.min(Config.Powerups.Count, #Config.PowerupSpawns) do
		local pad = makePad(Config.PowerupSpawns[i])
		pad.kind = randomKind()
		setName(pad)
		table.insert(pads, pad)
	end

	RunService.Heartbeat:Connect(function()
		Powerups.update()
	end)
end

return Powerups
