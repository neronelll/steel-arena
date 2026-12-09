--!nonstrict
-- STEEL ARENA / Roblox. Server bootstrap.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CombatVfx = require(Shared.CombatVfx)

local Arena = require(script.Parent.Arena)
local Characters = require(script.Parent.Characters)
local Combat = require(script.Parent.Combat)
local Bots = require(script.Parent.Bots)
local Match = require(script.Parent.Match)
local Progress = require(script.Parent.Progress)
local Powerups = require(script.Parent.Powerups)
local Storm = require(script.Parent.Storm)
local Shrine = require(script.Parent.Shrine)
local AntiCheat = require(script.Parent.AntiCheat)
local Quests = require(script.Parent.Quests)
local Stats = require(script.Parent.Stats)
local Weather = require(script.Parent.Weather)
local ArenaEvents = require(script.Parent.ArenaEvents)

Players.CharacterAutoLoads = false

-- Remotes.
local remoteFolder = Instance.new("Folder")
remoteFolder.Name = "SteelArenaRemotes"
remoteFolder.Parent = ReplicatedStorage

local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remoteFolder
	return event
end

local remotes = {
	Action = remote("Action"),
	Loadout = remote("Loadout"),
	Effect = remote("Effect"),
	MatchEvent = remote("MatchEvent"),
	Profile = remote("Profile"),
	Shop = remote("Shop"),
}

-- Shared match state.
local state = Instance.new("Folder")
state.Name = "SteelArenaState"
state:SetAttribute("Active", true)
state:SetAttribute("TimeLeft", Config.Match.TimeLimit)
state:SetAttribute("KillLimit", Config.Match.KillLimit)
state:SetAttribute("LeaderName", "—")
state:SetAttribute("LeaderKills", 0)
state:SetAttribute("Difficulty", "normal")
state:SetAttribute("StormActive", false)
state:SetAttribute("StormRadius", Config.Storm.StartRadius)
state:SetAttribute("Elapsed", 0)
state:SetAttribute("Round", 1)
state.Parent = ReplicatedStorage

-- Arena and hazards.
local arenaData = Arena.build()
Characters.setSpawns(arenaData.spawns)
Arena.setVentData(arenaData.ventData)

Combat.init(remotes.Effect)
Bots.init()
Progress.init(remotes.Profile)
Storm.init(remotes.Effect, state)
Powerups.init(remotes.Effect, remotes.MatchEvent)
Shrine.init(remotes.Effect, remotes.MatchEvent, state)
Quests.init(remotes.Profile)
Stats.init(remotes.MatchEvent)
Weather.init(remotes.Effect, remotes.MatchEvent, state)
AntiCheat.init()

Arena.startHazards(function(pos, radius, damage, first)
	if not Match.isActive() then
		return
	end
	Combat.areaDamage(nil, pos, radius, damage, 0, 8, "environment")
	remotes.Effect:FireAllClients("vent", { pos = pos, radius = radius, first = first })
end, function(pos, radius, duration)
	if not Match.isActive() then
		return
	end
	local data = CombatVfx.makeWarning("circle", pos, Workspace:GetServerTimeNow(), duration, nil)
	data.radius = radius
	remotes.Effect:FireAllClients("telegraph", data)
end)

Combat.isRoundActive = Match.isActive
Match.init(remoteFolder, state, "normal")
ArenaEvents.init(remotes.MatchEvent, remotes.Effect, Match.getMutator)

local allowed = {
	attack = true,
	heavy = true,
	execute = true,
	tech = true,
	ultimate = true,
	ult = true,
	dash = true,
	jump = true,
}

remotes.Action.OnServerEvent:Connect(function(player: Player, action)
	if typeof(action) ~= "string" or not allowed[action] then
		return
	end
	if not AntiCheat.allow(player, "action") then
		return
	end
	local character = player.Character
	local st = Characters.get(character)
	if not st or st.player ~= player or not st.alive then
		return
	end
	Combat.act(st, action)
end)

remotes.Loadout.OnServerEvent:Connect(function(player: Player, data)
	if not AntiCheat.allow(player, "loadout") then
		return
	end
	Match.applyLoadout(player, data)
end)

remotes.Shop.OnServerEvent:Connect(function(player: Player, data)
	if typeof(data) ~= "table" or typeof(data.action) ~= "string" then
		return
	end
	if not AntiCheat.allow(player, "shop") then
		return
	end
	if data.action == "profile" then
		Progress.push(player)
		return
	end
	local ok, message
	if data.action == "buy" and typeof(data.id) == "string" then
		ok, message = Progress.buy(player, data.id)
	elseif data.action == "equip" and typeof(data.id) == "string" and typeof(data.slot) == "string" then
		ok, message = Progress.equip(player, data.slot, data.id)
	elseif data.action == "settings" then
		ok, message = Progress.setSettings(player, data.settings)
	else
		ok, message = false, "Неверный запрос"
	end
	remotes.MatchEvent:FireClient(player, "notice", { text = message })
	if ok then
		remotes.MatchEvent:FireClient(player, "shopUpdated", {})
	end
end)

local function addPlayer(player: Player)
	Progress.load(player)
	Match.addPlayer(player)
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	Match.removePlayer(player)
	Progress.unload(player)
end)
for _, player in Players:GetPlayers() do
	task.spawn(addPlayer, player)
end

print("[STEEL ARENA] Arena ready. Bots:", Config.Match.BotCount, "Kill limit:", Config.Match.KillLimit, "Version:", Config.Version)
