--!nonstrict
-- Free-for-all match: rounds, mutators, storm, rewards and standings.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local Builds = require(Shared.Builds)
local Ranks = require(Shared.Ranks)
local Characters = require(script.Parent.Characters)
local Combat = require(script.Parent.Combat)
local Bots = require(script.Parent.Bots)
local Progress = require(script.Parent.Progress)
local Powerups = require(script.Parent.Powerups)
local Storm = require(script.Parent.Storm)
local Streaks = require(script.Parent.Streaks)
local Arena = script.Parent:FindFirstChild("Arena") and require(script.Parent.Arena) or nil
local Shrine = script.Parent:FindFirstChild("Shrine") and require(script.Parent.Shrine) or nil
local ArenaEvents = script.Parent:FindFirstChild("ArenaEvents") and require(script.Parent.ArenaEvents) or nil
local Quests = require(script.Parent.Quests)
local Stats = require(script.Parent.Stats)
local Champions = require(script.Parent.Champions)

local Match = {}

local state: Folder
local remotes
local active = false
local remaining = Config.Match.TimeLimit
local difficulty = "normal"
local playerLoadouts: { [number]: any } = {}
local leaderName = "—"
local leaderKills = 0
local roundEnding = false
local mutator = Config.Mutators[1]
local roundIndex = 0
local elapsed = 0
local stormWarned = false
local suddenDeath = false

local function broadcast(kind: string, data)
	remotes.MatchEvent:FireAllClients(kind, data or {})
end

local function scoreOf(st): number
	return st.kills * 100 + st.damage * 0.5
end

local function standings()
	local list = {}
	for _, st in Characters.all() do
		table.insert(list, {
			name = st.name,
			kills = st.kills,
			deaths = st.deaths,
			damage = math.floor(st.damage),
			streak = st.bestStreak or 0,
			score = math.floor(scoreOf(st)),
			isPlayer = st.player ~= nil,
		})
	end
	table.sort(list, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		if a.kills ~= b.kills then
			return a.kills > b.kills
		end
		return a.damage > b.damage
	end)
	for i, row in list do
		row.place = i
	end
	return list
end

local function updateLeader()
	local bestName, bestKills = "—", 0
	for _, st in Characters.all() do
		if st.kills > bestKills then
			bestKills = st.kills
			bestName = st.name
		end
	end
	leaderName, leaderKills = bestName, bestKills
	if state then
		state:SetAttribute("LeaderName", leaderName)
		state:SetAttribute("LeaderKills", leaderKills)
	end
end

local function announceState()
	if not state then
		return
	end
	state:SetAttribute("Active", active)
	state:SetAttribute("TimeLeft", math.ceil(remaining))
	state:SetAttribute("KillLimit", Config.Match.KillLimit)
	state:SetAttribute("Difficulty", difficulty)
	state:SetAttribute("LeaderName", leaderName)
	state:SetAttribute("LeaderKills", leaderKills)
	state:SetAttribute("Mutator", mutator.id)
	state:SetAttribute("MutatorName", mutator.name)
	state:SetAttribute("Round", roundIndex)
	state:SetAttribute("SuddenDeath", suddenDeath)
end

local function spawnBotSet()
	for i = 1, Config.Match.BotCount do
		local build = Builds.ids[((i - 1) % #Builds.ids) + 1]
		local armor = ({ "light", "medium", "heavy", "medium", "light", "heavy", "medium" })[i] or "medium"
		local passive = ({ "pulse", "step", "breath", "focus", "iron", "pulse", "step" })[i] or "pulse"
		Characters.spawnBot(i, build, armor, passive, difficulty)
	end
end

local function respawnBot(st)
	if not active then
		return
	end
	local index = st.botIndex or 1
	local loadout = st.loadout
	local oldModel = st.model
	if oldModel and oldModel.Parent then
		oldModel:Destroy()
	end
	Characters.spawnBot(index, loadout.buildId, loadout.armorId, loadout.passiveId, st.difficulty, true, st)
end

local function respawnPlayer(st)
	if not active then
		return
	end
	local player = st.player
	if not player or not player.Parent then
		return
	end
	local current = Characters.findPlayer(player)
	if current and current.alive then
		return
	end
	local loadout = playerLoadouts[player.UserId] or st.loadout
	Characters.spawnPlayer(player, loadout, true)
	remotes.MatchEvent:FireClient(player, "spawned", {})
end

local function awardPlayers(results)
	for _, player in Players:GetPlayers() do
		local st = Characters.findPlayer(player)
		if st then
			local place = #results + 1
			for _, row in results do
				if row.isPlayer and st.player and row.name == st.name then
					place = row.place
				end
			end
			local won = false
			for _, row in results do
				if row.place == 1 and row.name == st.name then
					won = true
				end
			end
			local xp, coins = Ranks.reward({
				kills = st.kills,
				deaths = st.deaths,
				damage = st.damage,
			}, place, #results, won)
			if won and st then
				Quests.addFor(st, "wins", 1)
			end
			Progress.award(player, xp, coins, {
				matches = 1,
				kills = st.kills,
				deaths = st.deaths,
				damage = math.floor(st.damage),
				wins = won and 1 or 0,
				bestStreak = st.bestStreak or 0,
			})
			remotes.MatchEvent:FireClient(player, "reward", {
				xp = xp,
				coins = coins,
				place = place,
				won = won,
			})
		end
	end
end

function Match.handleKill(killerSt, victimSt)
	local victimWasLeader = leaderKills > 0 and victimSt.name == leaderName
	updateLeader()
	-- Assist payout. Helpers get ult charge and a little XP.
	if victimSt.assistants then
		for _, helper in victimSt.assistants do
			if helper.alive then
				helper.ult = math.min(Config.Combat.UltMax, helper.ult + Config.Assist.Ult)
				Characters.sync(helper)
				if helper.player then
					Progress.award(helper.player, Config.Progression.XpAssist, Config.Progression.CoinsAssist, nil)
					remotes.MatchEvent:FireClient(helper.player, "notice", {
						text = string.format("ПОМОЩЬ · +%d ОПЫТА · +%d УЛЬТЫ", Config.Progression.XpAssist, Config.Assist.Ult),
					})
				end
			end
		end
		victimSt.assistants = nil
	end
	if killerSt and killerSt ~= victimSt then
		local streak = killerSt.streak or 0
		broadcast("kill", {
			killer = killerSt.name,
			victim = victimSt.name,
			streak = streak,
			killerColor = killerSt.stats.build.color,
			victimColor = victimSt.stats.build.color,
			isPlayerKiller = killerSt.player ~= nil,
			isPlayerVictim = victimSt.player ~= nil,
		})
		if streak > 0 and streak % Config.Combat.StreakStep == 0 and streak >= Config.Combat.StreakStep then
			broadcast("streak", { name = killerSt.name, streak = streak, color = killerSt.stats.build.color })
		end
		Quests.addFor(killerSt, "kills", 1)
		local reward = Streaks.onKill(killerSt)
		if reward then
			broadcast("notice", { text = killerSt.name .. " · " .. reward })
		end
		-- Bounty: the fighter who removes the current leader gets ult charge back.
		if victimWasLeader then
			killerSt.ult = math.min(Config.Combat.UltMax, killerSt.ult + Config.Bounty.Ult)
			Characters.sync(killerSt)
			broadcast("notice", { text = string.format("%s СНЯЛ ЛИДЕРА · +%d УЛЬТЫ", killerSt.name, Config.Bounty.Ult) })
		end
	else
		broadcast("kill", {
			killer = "Арена",
			victim = victimSt.name,
			streak = 0,
			killerColor = Config.Colors.Ember,
			victimColor = victimSt.stats.build.color,
			isPlayerVictim = victimSt.player ~= nil,
		})
	end
	if active and killerSt and killerSt.kills >= Config.Match.KillLimit then
		Match.endRound(killerSt.name)
		return
	end
	local player = victimSt.player
	if player then
		player:SetAttribute("RespawnAt", Characters.now() + Config.Match.RespawnDelay)
	end
	if active then
		task.delay(Config.Match.RespawnDelay, function()
			if not active then
				return
			end
			if victimSt.player then
				if victimSt.player.Parent then
					respawnPlayer(victimSt)
				end
			else
				respawnBot(victimSt)
			end
		end)
	end
end

function Match.endRound(winnerName: string?)
	if not active or roundEnding then
		return
	end
	roundEnding = true
	active = false
	Bots.setActive(false)
	Powerups.setActive(false)
	Storm.stop()
	if Shrine then
		Shrine.setActive(false)
	end
	local results = standings()
	local winner = winnerName or (results[1] and results[1].name) or "—"
	remaining = 0
	announceState()
	awardPlayers(results)
	Champions.process(results)
	local headline = Champions.headline()
	if headline then
		broadcast("notice", { text = headline, color = Config.Colors.Gold })
	end
	broadcast("champions", { records = Champions.snapshot() })
	Stats.publish()
	Stats.finishRound()
	if ArenaEvents then
		ArenaEvents.setActive(false)
	end
	broadcast("roundEnd", {
		winner = winner,
		results = results,
		mvp = results[1],
		mutator = mutator.name,
		next = Config.Match.RoundEndDelay,
	})
	task.delay(Config.Match.RoundEndDelay, function()
		Match.resetRound()
	end)
end

local function pickMutator()
	roundIndex += 1
	if roundIndex <= 1 then
		mutator = Config.Mutators[1]
		return
	end
	local options = {}
	for _, entry in Config.Mutators do
		if entry.id ~= mutator.id then
			table.insert(options, entry)
		end
	end
	mutator = options[math.random(1, #options)] or Config.Mutators[1]
end

local function applyMutator()
	Combat.setDamageMul(mutator.damageMul)
	Bots.setAggro(mutator.botAggro)
	if Arena and Arena.setVentMul then
		Arena.setVentMul(mutator.ventMul)
	end
end

function Match.resetRound()
	if not state then
		return
	end
	roundEnding = false
	local toDespawn = {}
	for _, st in Characters.all() do
		table.insert(toDespawn, st)
	end
	for _, st in toDespawn do
		Characters.despawn(st)
	end

	pickMutator()
	applyMutator()
	elapsed = 0
	stormWarned = false
	suddenDeath = false
	remaining = Config.Match.TimeLimit
	active = true
	Bots.setActive(true)
	Powerups.reset()
	Powerups.setActive(true)
	Stats.beginRound()
	if ArenaEvents then
		ArenaEvents.setActive(true)
		ArenaEvents.reset()
	end
	if Shrine then
		Shrine.setActive(true)
		Shrine.reset()
	end
	Storm.startRound()
	leaderName, leaderKills = "—", 0
	spawnBotSet()
	for _, player in Players:GetPlayers() do
		local loadout = playerLoadouts[player.UserId]
		if loadout then
			Characters.spawnPlayer(player, loadout)
			player:SetAttribute("RespawnAt", 0)
			remotes.MatchEvent:FireClient(player, "spawned", {})
		end
	end
	announceState()
	broadcast("roundStart", {
		time = remaining,
		mutator = { id = mutator.id, name = mutator.name, note = mutator.note, tint = mutator.tint, fog = mutator.fog },
	})
	updateLeader()
end

function Match.applyLoadout(player: Player, data)
	if not player or not player.Parent then
		return
	end
	if typeof(data) ~= "table" then
		return
	end
	local buildId = data.buildId
	local armorId = data.armorId
	local passiveId = data.passiveId
	if typeof(buildId) ~= "string" or typeof(armorId) ~= "string" or typeof(passiveId) ~= "string" then
		return
	end
	local valid = false
	for _, id in Builds.ids do
		if id == buildId then
			valid = true
		end
	end
	if not valid or not Builds.armors[armorId] or not Builds.passives[passiveId] then
		return
	end

	local loadout = { buildId = buildId, armorId = armorId, passiveId = passiveId }
	playerLoadouts[player.UserId] = loadout
	if typeof(data.difficulty) == "string" and Config.Difficulty[data.difficulty] then
		difficulty = data.difficulty
		Bots.setDifficulty(difficulty)
		announceState()
	end

	local st = Characters.findPlayer(player)
	if st and st.alive then
		remotes.MatchEvent:FireClient(player, "notice", { text = "Сменить билд можно после смерти" })
		return
	end
	if not active then
		remotes.MatchEvent:FireClient(player, "notice", { text = "Приготовься к следующему раунду" })
		return
	end
	Characters.spawnPlayer(player, loadout, true)
	player:SetAttribute("RespawnAt", 0)
	remotes.MatchEvent:FireClient(player, "spawned", {})
	updateLeader()
end

function Match.addPlayer(player: Player)
	player:SetAttribute("RespawnAt", 0)
	player:SetAttribute("InMatch", false)
	remotes.MatchEvent:FireClient(player, "select", {
		difficulty = difficulty,
		mutator = { id = mutator.id, name = mutator.name, note = mutator.note },
	})
end

function Match.removePlayer(player: Player)
	playerLoadouts[player.UserId] = nil
	local st = Characters.findPlayer(player)
	if st then
		Characters.despawn(st)
	end
end

function Match.setActive(value: boolean)
	active = value
	announceState()
end

function Match.isActive(): boolean
	return active
end

function Match.getMutator()
	return mutator
end

function Match.init(remoteFolder, stateFolder: Folder, startDifficulty: string)
	remotes = remoteFolder
	state = stateFolder
	difficulty = startDifficulty or "normal"
	Bots.setDifficulty(difficulty)
	Bots.setActive(true)
	Powerups.setActive(true)
	Storm.setDamageHandler(function(st, amount)
		Combat.damage(st, amount, nil, 0, 0, "storm")
	end)
	Combat.onKill = function(killerSt, victimSt)
		Match.handleKill(killerSt, victimSt)
	end
	Streaks.init(remoteFolder.Effect)
	Characters.onDeath = function(st)
		if st and st.alive then
			local killer = st.lastHitter
			if killer and killer.alive and Characters.now() - st.lastHitAt < Config.Combat.KillCreditTime then
				Combat.kill(st, killer)
			else
				Combat.kill(st, nil)
			end
		end
	end

	active = true
	remaining = Config.Match.TimeLimit
	pickMutator()
	applyMutator()
	Storm.startRound()
	Stats.beginRound()
	spawnBotSet()
	announceState()
	updateLeader()

	RunService.Heartbeat:Connect(function(dt)
		if not active then
			return
		end
		remaining = math.max(0, remaining - dt)
		elapsed += dt
		local shown = math.ceil(remaining)
		if state:GetAttribute("TimeLeft") ~= shown then
			state:SetAttribute("TimeLeft", shown)
		end
		if state:GetAttribute("Elapsed") ~= math.floor(elapsed) then
			state:SetAttribute("Elapsed", math.floor(elapsed))
		end

		-- Sudden death: the storm is closing and the timer is short.
		if not stormWarned and elapsed >= Config.Storm.WarningAt then
			stormWarned = true
			broadcast("suddenDeath", {
				seconds = math.ceil(Config.Storm.StartAt - elapsed),
				note = "Арена сжимается. Выходи к храму.",
			})
		end
		if not suddenDeath and elapsed >= Config.Storm.StartAt then
			suddenDeath = true
			state:SetAttribute("SuddenDeath", true)
			broadcast("suddenDeath", { seconds = 0, note = "Зона сжатия активна" })
		end

		if remaining <= 0 then
			Match.endRound(nil)
		end
	end)
end

return Match
