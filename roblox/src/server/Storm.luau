--!nonstrict
-- Shrinking safe zone. After a delay the storm closes on the temple and
-- pushes fighters out of the districts.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Characters = require(script.Parent.Characters)

local Storm = {}

local folder: Folder
local walls = {}
local effectRemote: RemoteEvent
local stateFolder: Folder
local active = false
local elapsed = 0
local radius = Config.Storm.StartRadius
local damageAt = 0
local warned = false
local broadcastAt = 0
local segments = 30
local onDamage = nil

local function buildRing()
	local existing = Workspace:FindFirstChild("Storm")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Storm"
	folder.Parent = Workspace

	walls = {}
	for i = 1, segments do
		local wall = Instance.new("Part")
		wall.Name = "StormWall"
		wall.Anchored = true
		wall.CanCollide = false
		wall.CanQuery = false
		wall.CastShadow = false
		wall.Material = Enum.Material.Neon
		wall.Color = Config.Colors.Storm
		wall.Transparency = 0.86
		wall.Size = Vector3.new(3.2, 26, 11)
		wall.Parent = folder
		table.insert(walls, wall)
	end
end

local function layoutRing(center: Vector3, r: number)
	local angleStep = math.pi * 2 / segments
	for i, wall in walls do
		local angle = i * angleStep
		local pos = center + Vector3.new(math.cos(angle) * r, 13, math.sin(angle) * r)
		local nextPos = center + Vector3.new(math.cos(angle + angleStep) * r, 13, math.sin(angle + angleStep) * r)
		wall.CFrame = CFrame.lookAt(pos, nextPos)
		wall.Size = Vector3.new(11, 26, 3.2)
	end
end

local function setVisible(visible: boolean)
	for _, wall in walls do
		wall.Transparency = visible and 0.86 or 1
	end
end

function Storm.init(remote: RemoteEvent, state: Folder)
	effectRemote = remote
	stateFolder = state
	buildRing()
	layoutRing(Vector3.new(0, 0, 0), Config.Storm.StartRadius)
	setVisible(false)

	RunService.Heartbeat:Connect(function(dt)
		Storm.update(math.min(dt, 0.2))
	end)
end

function Storm.setDamageHandler(handler)
	onDamage = handler
end

function Storm.startRound()
	active = true
	elapsed = 0
	warned = false
	radius = Config.Storm.StartRadius
	damageAt = 0
	broadcastAt = 0
	setVisible(false)
	layoutRing(Vector3.new(0, 0, 0), radius)
	if stateFolder then
		stateFolder:SetAttribute("StormActive", false)
		stateFolder:SetAttribute("StormRadius", math.floor(radius))
	end
end

function Storm.stop()
	active = false
	setVisible(false)
	if stateFolder then
		stateFolder:SetAttribute("StormActive", false)
	end
end

function Storm.timeToClose(): number
	return math.max(0, Config.Storm.StartAt - elapsed)
end

function Storm.currentRadius(): number
	return radius
end

function Storm.isActive(): boolean
	return active and elapsed >= Config.Storm.StartAt
end

function Storm.update(dt: number)
	if not active then
		return
	end
	elapsed += dt
	local now = Characters.now()

	if elapsed >= Config.Storm.WarningAt and not warned then
		warned = true
		if effectRemote then
			effectRemote:FireAllClients("stormWarning", { seconds = math.ceil(Config.Storm.StartAt - elapsed) })
		end
	end

	if elapsed >= Config.Storm.StartAt then
		local progress = math.clamp((elapsed - Config.Storm.StartAt) / Config.Storm.ShrinkTime, 0, 1)
		local newRadius = Config.Storm.StartRadius + (Config.Storm.EndRadius - Config.Storm.StartRadius) * progress
		radius = newRadius
		setVisible(true)
		layoutRing(Vector3.new(0, 0, 0), radius)
		if stateFolder then
			stateFolder:SetAttribute("StormActive", true)
			stateFolder:SetAttribute("StormRadius", math.floor(radius))
		end

		if now - broadcastAt > 0.9 then
			broadcastAt = now
			if effectRemote then
				effectRemote:FireAllClients("storm", {
					radius = radius,
					active = true,
					damage = Config.Storm.Dps,
				})
			end
		end

		if now >= damageAt and onDamage then
			damageAt = now + Config.Storm.Tick
			for model, st in Characters.all() do
				if st.alive and model.Parent then
					local root = model:FindFirstChild("HumanoidRootPart")
					if root then
						local dist = Config.flat(root.Position).Magnitude
						if dist > radius then
							onDamage(st, Config.Storm.Dps * Config.Storm.Tick)
						end
					end
				end
			end
		end
	end
end

return Storm
