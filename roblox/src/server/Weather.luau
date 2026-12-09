--!nonstrict
-- Slow weather cycle for the arena. The server only picks the mood; the client
-- builds the particles. Weather never changes damage or speed, so it cannot
-- break the balance of a round.

local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)

local Weather = {}

local MODES = {
	{
		id = "clear",
		name = "Ясная ночь",
		note = "Ветер стих",
		density = 0.35,
		drift = 1,
		color = Color3.fromRGB(196, 206, 220),
	},
	{
		id = "ash",
		name = "Пепельный ветер",
		note = "Пепел летит через арену",
		density = 1,
		drift = 1.4,
		color = Color3.fromRGB(150, 146, 150),
	},
	{
		id = "rain",
		name = "Холодный дождь",
		note = "Дождь и брызги на камне",
		density = 1.2,
		drift = 2.2,
		color = Color3.fromRGB(150, 186, 220),
	},
	{
		id = "ember",
		name = "Искры над храмом",
		note = "Тёплые искры в воздухе",
		density = 0.9,
		drift = 0.8,
		color = Color3.fromRGB(255, 158, 92),
	},
	{
		id = "mist",
		name = "Холодный туман",
		note = "Туман стелется у земли",
		density = 1.5,
		drift = 0.4,
		color = Color3.fromRGB(178, 190, 200),
	},
}

local effectRemote: RemoteEvent
local stateFolder: Folder
local matchRemote: RemoteEvent
local active = true
local mode = MODES[1]
local nextAt = 0
local announced = false

local function minutes()
	return math.random(40, 70)
end

local function broadcast()
	if effectRemote then
		effectRemote:FireAllClients("weather", {
			id = mode.id,
			name = mode.name,
			density = mode.density,
			drift = mode.drift,
			color = mode.color,
		})
	end
	if stateFolder then
		stateFolder:SetAttribute("Weather", mode.id)
		stateFolder:SetAttribute("WeatherName", mode.name)
	end
	if announced and matchRemote then
		matchRemote:FireAllClients("notice", {
			text = string.format("%s · %s", mode.name, mode.note),
		})
	end
	nextAt = os.clock() + minutes()
end

local function pick()
	local pool = {}
	for _, entry in MODES do
		if entry.id ~= mode.id then
			table.insert(pool, entry)
		end
	end
	if #pool == 0 then
		return
	end
	mode = pool[math.random(1, #pool)]
end

function Weather.setActive(value: boolean)
	active = value
end

function Weather.current()
	return mode
end

function Weather.reset(announce: boolean?)
	active = true
	mode = MODES[1]
	announced = announce == true
	broadcast()
	announced = true
end

function Weather.init(remote: RemoteEvent, events: RemoteEvent, state: Folder)
	effectRemote = remote
	matchRemote = events
	stateFolder = state
	mode = MODES[math.random(1, #MODES)]
	announced = false
	broadcast()
	announced = true

	RunService.Heartbeat:Connect(function()
		if not active then
			return
		end
		if os.clock() >= nextAt then
			pick()
			broadcast()
		end
	end)
end

return Weather
