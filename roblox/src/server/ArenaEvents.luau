--!nonstrict
-- Random arena events. They add pressure between fights without touching
-- the base damage numbers. Every temporary boost is put back on round end.

local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Characters = require(script.Parent.Characters)
local Bots = require(script.Parent.Bots)
local Powerups = require(script.Parent.Powerups)
local Arena = script.Parent:FindFirstChild("Arena") and require(script.Parent.Arena) or nil

local ArenaEvents = {}

local EVENTS = {
	{
		id = "supply",
		name = "ДАР АРЕНЫ",
		note = "Площадки подбора восстановлены",
		weight = 3,
	},
	{
		id = "vents",
		name = "ПОРЫВ ОГНЯ",
		note = "Пламя бьёт чаще на 20 секунд",
		weight = 2,
		duration = 20,
	},
	{
		id = "hunt",
		name = "ОХОТА",
		note = "Боты злее на 20 секунд",
		weight = 2,
		duration = 20,
	},
	{
		id = "heal",
		name = "ВТОРОЕ ДЫХАНИЕ",
		note = "Все бойцы получают немного здоровья",
		weight = 2,
	},
	{
		id = "quake",
		name = "ДРОЖЬ АРЕНЫ",
		note = "Толчок по всей арене",
		weight = 1,
	},
}

local matchRemote: RemoteEvent
local effectRemote: RemoteEvent
local getMutator = nil
local active = false
local nextAt = 0
local lastId = nil
local spawnInterval = 70

local function flat(position: Vector3): Vector3
	return Config.flat(position)
end

local function notice(text: string, color: Color3?)
	if matchRemote then
		matchRemote:FireAllClients("notice", { text = text, color = color })
	end
end

local function healAll(amount: number)
	for model, st in Characters.all() do
		if st.alive and model.Parent then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
			end
		end
	end
end

local function shakeAll(power: number)
	for model, st in Characters.all() do
		if st.alive and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then
				local direction = flat(root.Position)
				if direction.Magnitude < 0.5 then
					direction = Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))
				end
				direction = direction.Unit
				root.AssemblyLinearVelocity = root.AssemblyLinearVelocity
					+ direction * power
					+ Vector3.new(0, 5, 0)
			end
		end
	end
	if effectRemote then
		effectRemote:FireAllClients("stormWarning", {})
	end
end

local function mutatorValues()
	if getMutator then
		local ok, mutator = pcall(getMutator)
		if ok and typeof(mutator) == "table" then
			return mutator
		end
	end
	return Config.Mutators[1]
end

local function restoreTemps()
	local mutator = mutatorValues()
	if Arena then
		Arena.setVentMul(mutator.ventMul or 1)
	end
	Bots.setAggro(mutator.botAggro or 1)
end

local function runTemp(event)
	local mutator = mutatorValues()
	if event.id == "vents" then
		if Arena then
			Arena.setVentMul((mutator.ventMul or 1) * 2.2)
		end
	elseif event.id == "hunt" then
		Bots.setAggro((mutator.botAggro or 1) * 1.45)
	end
	local duration = event.duration or 20
	task.delay(duration, function()
		if active then
			restoreTemps()
		end
	end)
end

local function run(event)
	if event.id == "supply" then
		Powerups.reset()
	elseif event.id == "heal" then
		healAll(Config.ArenaEvents.HealAmount)
	elseif event.id == "quake" then
		shakeAll(Config.ArenaEvents.QuakePush)
	else
		runTemp(event)
	end
	notice(string.format("%s · %s", event.name, event.note), event.id == "quake" and Color3.fromRGB(255, 160, 140) or nil)
end

local function pick()
	local total = 0
	for _, event in EVENTS do
		if event.id ~= lastId then
			total += event.weight
		end
	end
	if total <= 0 then
		return EVENTS[1]
	end
	local roll = math.random() * total
	for _, event in EVENTS do
		if event.id ~= lastId then
			roll -= event.weight
			if roll <= 0 then
				return event
			end
		end
	end
	return EVENTS[1]
end

function ArenaEvents.setActive(value: boolean)
	active = value
	if not value then
		restoreTemps()
	end
end

function ArenaEvents.reset()
	active = true
	lastId = nil
	spawnInterval = math.random(60, 85)
	nextAt = os.clock() + 40
end

function ArenaEvents.nextIn(): number
	return math.max(0, nextAt - os.clock())
end

function ArenaEvents.init(events: RemoteEvent, effects: RemoteEvent, mutatorGetter)
	matchRemote = events
	effectRemote = effects
	getMutator = mutatorGetter
	nextAt = os.clock() + 40

	RunService.Heartbeat:Connect(function()
		if not active then
			return
		end
		if os.clock() >= nextAt then
			local event = pick()
			lastId = event.id
			nextAt = os.clock() + spawnInterval
			spawnInterval = math.random(60, 85)
			pcall(run, event)
		end
	end)
end

return ArenaEvents
