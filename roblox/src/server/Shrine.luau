--!nonstrict
-- Center shrine. Stand inside the sigil to charge the ultimate and heal.
-- The sigil turns dim while it recharges.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Characters = require(script.Parent.Characters)
local Stats = require(script.Parent.Stats)
local Quests = require(script.Parent.Quests)

local Shrine = {}

local effectRemote: RemoteEvent
local matchRemote: RemoteEvent
local stateFolder: Folder? = nil
local shownLeft = -1
local folder: Folder
local beam: Part
local disc: Part
local readyAt = 0
local active = true
local holdTime = {}
local center = Config.flat(Config.ShrinePosition)

local function shade(on: boolean)
	if not beam or not beam.Parent then
		return
	end
	TweenService:Create(beam, TweenInfo.new(0.35), { Transparency = on and 0.78 or 0.96 }):Play()
	TweenService:Create(disc, TweenInfo.new(0.35), { Transparency = on and 0.45 or 0.78 }):Play()
end

function Shrine.build()
	local existing = Workspace:FindFirstChild("Shrine")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Shrine"
	folder.Parent = Workspace

	disc = Instance.new("Part")
	disc.Name = "ShrineSigil"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = Config.Colors.Gold
	disc.Transparency = 0.45
	disc.Size = Vector3.new(0.2, Config.Shrine.Radius * 2, Config.Shrine.Radius * 2)
	disc.CFrame = CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = folder

	beam = Instance.new("Part")
	beam.Name = "ShrineBeam"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Config.Colors.Moon
	-- Keep the beam under the pagoda roof, which starts near y = 15.
	beam.Transparency = 0.78
	beam.Size = Vector3.new(Config.Shrine.Radius * 1.2, 12, Config.Shrine.Radius * 1.2)
	beam.CFrame = CFrame.new(0, 6.6, 0)
	beam.Parent = folder
end

function Shrine.setActive(value: boolean)
	active = value
	if not value then
		holdTime = {}
	end
end

function Shrine.reset()
	readyAt = 0
	holdTime = {}
	if active then
		shade(true)
	end
end

local function grant(st)
	local root = st.model and st.model:FindFirstChild("HumanoidRootPart")
	local position = root and root.Position or Vector3.new(0, 2, 0)
	st.ult = math.min(Config.Combat.UltMax, st.ult + Config.Shrine.Ult)
	local humanoid = st.model and st.model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Shrine.Heal)
	end
	Characters.sync(st)
	Stats.addShrine(st)
	Quests.addFor(st, "shrines", 1)
	if effectRemote then
		effectRemote:FireAllClients("powerup", { pos = position, kind = "ult", color = Config.Colors.Gold })
		effectRemote:FireAllClients("ring", { pos = position, radius = Config.Shrine.Radius, color = Config.Colors.Gold })
	end
	if matchRemote then
		matchRemote:FireAllClients("notice", {
			text = string.format("СВЯТИЛИЩЕ · %s ПОЛУЧИЛ ЗАРЯД", st.name),
		})
	end
end

local function publish(ready: boolean, seconds: number)
	if not stateFolder then
		return
	end
	if stateFolder:GetAttribute("ShrineReady") ~= ready then
		stateFolder:SetAttribute("ShrineReady", ready)
	end
	if seconds ~= shownLeft then
		shownLeft = seconds
		stateFolder:SetAttribute("ShrineLeft", seconds)
	end
end

function Shrine.update(dt: number)
	if not active then
		publish(false, 0)
		return
	end
	local t = Characters.now()
	if t < readyAt then
		publish(false, math.ceil(readyAt - t))
		return
	end
	publish(true, 0)
	for st in pairs(holdTime) do
		if not st.alive then
			holdTime[st] = nil
		end
	end
	local granted = false
	for model, st in Characters.all() do
		if st.alive and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then
				local flat = Config.flat(root.Position)
				local inside = (flat - center).Magnitude <= Config.Shrine.Radius
				if inside then
					holdTime[st] = (holdTime[st] or 0) + math.min(dt, 0.25)
					if holdTime[st] >= Config.Shrine.HoldTime and not granted then
						granted = true
						grant(st)
					end
				else
					holdTime[st] = nil
				end
			end
		end
	end
	if granted then
		readyAt = t + Config.Shrine.Cooldown
		holdTime = {}
		shade(false)
		if matchRemote then
			matchRemote:FireAllClients("notice", {
				text = string.format("СВЯТИЛИЩЕ ВОССТАНОВИТСЯ ЧЕРЕЗ %d С", Config.Shrine.Cooldown),
			})
		end
	end
end

function Shrine.init(remote: RemoteEvent, events: RemoteEvent, state: Folder?)
	effectRemote = remote
	matchRemote = events
	stateFolder = state
	Shrine.build()
	shade(true)
	RunService.Heartbeat:Connect(function(dt)
		Shrine.update(math.min(dt, 0.2))
	end)
end

function Shrine.timeLeft(): number
	return math.max(0, readyAt - Characters.now())
end

return Shrine
