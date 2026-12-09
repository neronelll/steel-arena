--!nonstrict
-- Weather particles. The server picks the mood and this module draws it.
-- One emitter is reused, so switching weather costs almost nothing.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextureAssets = require(ReplicatedStorage:WaitForChild("Shared").TextureAssets)

local WeatherFX = {}

local holder = nil
local emitter = nil
local currentId = "clear"
local strength = 0.35

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEXTURES = {
	ash = TextureAssets.sprite("ash_flake", SPARK),
	rain = TextureAssets.sprite("rain_streak", SPARK),
	ember = TextureAssets.sprite("ember_flake", SPARK),
	mist = TextureAssets.sprite("vent_smoke", SMOKE),
}

local PRESETS = {
	clear = {
		rate = 6,
		lifetime = NumberRange.new(3, 5),
		speed = NumberRange.new(1, 2),
		accel = Vector3.new(0, -0.6, 0),
		transparency = 0.75,
		key = "ash",
	},
	ash = {
		rate = 42,
		lifetime = NumberRange.new(4, 7),
		speed = NumberRange.new(1.5, 3.5),
		accel = Vector3.new(-0.6, -1.2, 0.4),
		transparency = 0.55,
		key = "ash",
	},
	rain = {
		rate = 130,
		lifetime = NumberRange.new(1.1, 1.6),
		speed = NumberRange.new(38, 46),
		accel = Vector3.new(0, -60, 0),
		transparency = 0.35,
		key = "rain",
	},
	ember = {
		rate = 36,
		lifetime = NumberRange.new(2.2, 3.6),
		speed = NumberRange.new(1.2, 3),
		accel = Vector3.new(0.2, 1.6, -0.2),
		transparency = 0.25,
		key = "ember",
	},
	mist = {
		rate = 24,
		lifetime = NumberRange.new(5, 8),
		speed = NumberRange.new(1, 2.4),
		accel = Vector3.new(0.2, -0.3, 0),
		transparency = 0.82,
		key = "mist",
	},
}

local function ensure()
	if holder and holder.Parent and emitter then
		return
	end
	local folder = Workspace:FindFirstChild("Weather")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Weather"
		folder.Parent = Workspace
	end
	local part = Instance.new("Part")
	part.Name = "WeatherVolume"
	part.Size = Vector3.new(220, 2, 220)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = folder
	holder = part

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "WeatherDust"
	dust.Rate = 0
	dust.LightInfluence = 0
	dust.Parent = part
	emitter = dust
end

local function apply(id: string, color: Color3?, density: number?)
	ensure()
	currentId = id
	strength = math.clamp(tonumber(density) or 1, 0.2, 2)
	local preset = PRESETS[id] or PRESETS.clear
	emitter.Texture = TEXTURES[preset.key] or TEXTURES.ash
	emitter.Rate = preset.rate * strength
	emitter.Lifetime = preset.lifetime
	emitter.Speed = preset.speed
	emitter.Acceleration = preset.accel
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, preset.transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(color or Color3.fromRGB(200, 204, 214))

	if id == "mist" then
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 9),
			NumberSequenceKeypoint.new(1, 16),
		})
	elseif id == "rain" then
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0.16),
		})
	elseif id == "ember" then
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(1, 0.05),
		})
	else
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.26),
			NumberSequenceKeypoint.new(1, 0.1),
		})
	end

	emitter.SpreadAngle = (id == "rain") and Vector2.new(0, 0) or Vector2.new(40, 40)
	emitter.Rotation = (id == "rain") and NumberRange.new(90) or NumberRange.new(0, 360)
	emitter.Squash = (id == "rain") and NumberSequence.new(3) or NumberSequence.new(1)
	emitter.LightEmission = (id == "ember") and 0.9 or 0
end

function WeatherFX.set(id: string, color: Color3?, density: number?)
	apply(id, color, density)
end

function WeatherFX.init(remote: RemoteEvent)
	ensure()
	apply("clear")

	remote.OnClientEvent:Connect(function(kind, data)
		if kind ~= "weather" then
			return
		end
		if typeof(data) ~= "table" then
			return
		end
		apply(tostring(data.id or "clear"), data.color, data.density)
	end)

	RunService.RenderStepped:Connect(function()
		if not holder then
			return
		end
		local camera = Workspace.CurrentCamera
		if camera then
			holder.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 26, 0))
		end
	end)
end

function WeatherFX.current(): string
	return currentId
end

return WeatherFX
