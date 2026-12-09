--!nonstrict
-- Layered ambience, heartbeat and storm rumble. Built-in Roblox sounds only.

local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SoundKit = {}

local ambient: Sound
local heartbeat: Sound
local storm: Sound
local started = false
local health = 1
local beatAt = 0

local function create(id: string, looped: boolean, volume: number, speed: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Looped = looped
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.Parent = SoundService
	return sound
end

function SoundKit.init()
	if started then
		return
	end
	started = true
	-- A low droney bed. Kept quiet so the fight sounds stay readable.
	ambient = create("rbxasset://sounds/bass.wav", true, 0.045, 0.24)
	ambient:Play()
	heartbeat = create("rbxasset://sounds/electronicpingshort.wav", true, 0, 0.7)
	heartbeat:Play()
	storm = create("rbxasset://sounds/bass.wav", true, 0, 0.32)
	storm:Play()

	RunService.RenderStepped:Connect(function()
		local player = Players.LocalPlayer
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		health = humanoid and humanoid.Health / humanoid.MaxHealth or 1

		local low = health < 0.32 and humanoid and humanoid.Health > 0
		local targetVolume = low and 0.1 or 0
		heartbeat.Volume = heartbeat.Volume + (targetVolume - heartbeat.Volume) * 0.1
		if low then
			local now = os.clock()
			if now >= beatAt then
				beatAt = now + (0.55 + health * 0.9)
				heartbeat.PlaybackSpeed = 0.55 + (1 - health) * 0.35
			end
		end
	end)
end

function SoundKit.setStorm(active: boolean)
	if not storm then
		return
	end
	storm.Volume = active and 0.11 or 0
end

-- Round result sting. Victory is higher and brighter.
function SoundKit.round(won: boolean)
	local sound = create("rbxasset://sounds/electronicpingshort.wav", false, won and 0.22 or 0.14, won and 1.4 or 0.72)
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
end

function SoundKit.click()
	local sound = create("rbxasset://sounds/electronicpingshort.wav", false, 0.18, 1.6)
	sound:Play()
	task.delay(2, function()
		sound:Destroy()
	end)
end

function SoundKit.setMasterVolume(volume: number)
	if ambient then
		ambient.Volume = 0.045 * math.clamp(volume, 0, 1)
	end
end

return SoundKit
