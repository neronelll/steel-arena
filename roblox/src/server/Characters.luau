--!nonstrict
-- Fighter registry and replicated state. One table per living fighter.

local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local Builds = require(Shared.Builds)
local CharacterFactory = require(script.Parent.CharacterFactory)

local Characters = {}

Characters.onDeath = nil
Characters.onStatusTick = nil

local registry: { [Model]: any } = {}
local registryByPlayer: { [Player]: any } = {}
local spawnPoints = Config.Spawns
local syncTimer = 0
local botIndex = 0

function Characters.now(): number
	return Workspace:GetServerTimeNow()
end

function Characters.get(model: Model?)
	if not model then
		return nil
	end
	return registry[model]
end

function Characters.all(): { [Model]: any }
	return registry
end

function Characters.setSpawns(spawns)
	spawnPoints = spawns
end

function Characters.pickSpawn(): Vector3
	local best = spawnPoints[1]
	local bestScore = -math.huge
	for _, spawn in spawnPoints do
		local nearest = math.huge
		for model in registry do
			if model.Parent and model:GetAttribute("Alive") ~= false then
				local root = model:FindFirstChild("HumanoidRootPart")
				if root then
					nearest = math.min(nearest, (root.Position - spawn).Magnitude)
				end
			end
		end
		local score = nearest + math.random() * 8
		if score > bestScore then
			bestScore = score
			best = spawn
		end
	end
	return best
end

local function visibleStatus(st): string
	local now = Characters.now()
	local tags = {}
	if (st.shield or 0) > 0 and now < (st.shieldUntil or 0) then
		table.insert(tags, "shield")
	end
	if now < (st.burnUntil or 0) then
		table.insert(tags, "burn")
	end
	if now < (st.slowUntil or 0) then
		table.insert(tags, "slow")
	end
	if now < (st.markUntil or 0) then
		table.insert(tags, "mark")
	end
	if now < (st.hasteUntil or 0) then
		table.insert(tags, "haste")
	end
	return table.concat(tags, ",")
end

function Characters.sync(st)
	local model = st.model
	if not model or not model.Parent then
		return
	end
	local now = Characters.now()
	model:SetAttribute("Alive", st.alive)
	model:SetAttribute("Stamina", math.floor(st.stamina))
	model:SetAttribute("UltCharge", math.floor(st.ult))
	model:SetAttribute("Kills", st.kills)
	model:SetAttribute("Deaths", st.deaths)
	model:SetAttribute("Damage", math.floor(st.damage))
	model:SetAttribute("StunUntil", st.stunUntil)
	model:SetAttribute("InvulnUntil", st.invulnUntil)
	model:SetAttribute("TechReadyAt", st.techReadyAt)
	model:SetAttribute("DashReadyAt", st.dashReadyAt)
	model:SetAttribute("Posture", math.floor(st.posture))
	model:SetAttribute("Combo", st.combo or 0)
	model:SetAttribute("IsBot", st.isBot)
	model:SetAttribute("Shield", math.floor(st.shield or 0))
	model:SetAttribute("Streak", st.streak or 0)
	model:SetAttribute("Status", visibleStatus(st))
	model:SetAttribute("HasHaste", now < (st.hasteUntil or 0))
	model:SetAttribute("CounterReady", now < (st.counterUntil or 0))
	if st.player then
		model:SetAttribute("OwnerId", st.player.UserId)
		model:SetAttribute("IsLocal", false)
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local speed = st.stats.speed
		if now < (st.slowUntil or 0) then
			speed *= Config.Status.SlowFactor
		end
		if now < (st.hasteUntil or 0) then
			speed *= Config.Powerups.Effects.haste.speed
		end
		if st.alive then
			humanoid.WalkSpeed = speed
		end
	end
end

function Characters.setAction(st, kind: string, duration: number)
	st.actionKind = kind
	st.actionAt = Characters.now()
	st.actionDuration = duration
	st.actionUntil = st.actionAt + duration
	local model = st.model
	if model and model.Parent then
		model:SetAttribute("ActionKind", kind)
		model:SetAttribute("ActionAt", st.actionAt)
		model:SetAttribute("ActionDuration", duration)
		model:SetAttribute("ActionStyle", st.stats.build.style)
	end
	if kind ~= "" and duration > 0 then
		local startedAt = st.actionAt
		task.delay(duration, function()
			if st.actionAt == startedAt and st.actionKind == kind then
				st.actionKind = ""
				st.actionDuration = 0
				if st.model and st.model.Parent then
					st.model:SetAttribute("ActionKind", "")
					st.model:SetAttribute("ActionDuration", 0)
				end
			end
		end)
	end
end

local function makeState(model: Model, stats, loadout, isBot: boolean, player: Player?, displayName: string, difficulty: string?)
	return {
		model = model,
		stats = stats,
		loadout = loadout,
		isBot = isBot,
		player = player,
		name = displayName,
		difficulty = difficulty or "normal",
		alive = true,
		stamina = Config.Stamina.Max,
		staminaSpentAt = 0,
		ult = 0,
		techReadyAt = 0,
		dashReadyAt = 0,
		attackReadyAt = 0,
		heavyReadyAt = 0,
		stunUntil = 0,
		invulnUntil = Characters.now() + Config.Combat.InvulnOnSpawn,
		lastHitter = nil,
		lastHitAt = 0,
		combo = 0,
		lastComboAt = 0,
		posture = 0,
		kills = 0,
		deaths = 0,
		damage = 0,
		streak = 0,
		bestStreak = 0,
		shield = 0,
		shieldUntil = 0,
		hasteUntil = 0,
		slowUntil = 0,
		markUntil = 0,
		burnUntil = 0,
		burnDps = 0,
		burnSource = nil,
		counterUntil = 0,
		executed = false,
		actionKind = "",
		actionAt = 0,
		actionDuration = 0,
		actionUntil = 0,
		respawnPending = false,
		ai = {
			target = nil,
			nextThink = 0,
			nextPath = 0,
			retreatUntil = 0,
			sideSign = math.random() < 0.5 and -1 or 1,
			dodgeAt = 0,
			strafe = 0,
			powerup = nil,
			nextPowerup = 0,
			combo = 0,
			lastAttackAt = 0,
		},
	}
end

function Characters.spawnPlayer(player: Player, loadout, preserveScore: boolean?)
	local old = registryByPlayer[player]
	local stats = Builds.resolve(loadout.buildId, loadout.armorId, loadout.passiveId)
	local model = CharacterFactory.build(player.DisplayName, stats, loadout)
	local spawn = Characters.pickSpawn()
	model:PivotTo(CFrame.lookAt(spawn, Vector3.new(0, spawn.Y, 0)) * CFrame.Angles(0, math.rad(math.random(-6, 6)), 0))
	model.Parent = Workspace.Fighters

	local st = makeState(model, stats, loadout, false, player, player.DisplayName, "normal")
	if preserveScore and old then
		st.kills = old.kills
		st.deaths = old.deaths
		st.damage = old.damage
		st.streak = old.streak
		st.bestStreak = old.bestStreak
	end
	if old and old.model then
		old.model:Destroy()
		registry[old.model] = nil
	end
	registry[model] = st
	registryByPlayer[player] = st

	player.Character = model
	player:SetAttribute("RespawnAt", 0)
	Characters.sync(st)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			if Characters.onDeath then
				Characters.onDeath(st)
			end
		end)
	end
	return st
end

function Characters.spawnBot(index: number, buildId: string, armorId: string, passiveId: string, difficulty: string, preserveScore: boolean?, previous)
	botIndex = math.max(botIndex, index)
	local loadout = { buildId = buildId, armorId = armorId, passiveId = passiveId }
	local stats = Builds.resolve(buildId, armorId, passiveId)
	local displayName = Config.Match.BotNames[index] or ("Бот " .. index)
	local model = CharacterFactory.build(displayName, stats, loadout)
	local spawn = Characters.pickSpawn()
	model:PivotTo(CFrame.lookAt(spawn, Vector3.new(0, spawn.Y, 0)) * CFrame.Angles(0, math.rad(math.random(-180, 180)), 0))
	model.Parent = Workspace.Fighters

	local st = makeState(model, stats, loadout, true, nil, displayName, difficulty)
	st.botIndex = index
	if preserveScore and previous then
		st.kills = previous.kills
		st.deaths = previous.deaths
		st.damage = previous.damage
		st.streak = previous.streak
		st.bestStreak = previous.bestStreak
	end
	registry[model] = st
	Characters.sync(st)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			if Characters.onDeath then
				Characters.onDeath(st)
			end
		end)
	end
	return st
end

function Characters.despawn(st)
	if not st then
		return
	end
	if st.model then
		registry[st.model] = nil
		st.model:Destroy()
	end
	if st.player then
		registryByPlayer[st.player] = nil
	end
end

function Characters.hideBody(st)
	local model = st.model
	if not model or not model.Parent then
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.Transparency = 1
		elseif part:IsA("BillboardGui") then
			part.Enabled = false
		elseif part:IsA("Decal") then
			part.Transparency = 1
		end
	end
end

function Characters.findPlayer(player: Player)
	return registryByPlayer[player]
end

function Characters.count(): number
	local n = 0
	for _ in pairs(registry) do
		n += 1
	end
	return n
end

function Characters.resetScore(st)
	st.kills = 0
	st.deaths = 0
	st.damage = 0
	st.combo = 0
	st.ult = 0
	st.streak = 0
	Characters.sync(st)
end

RunService.Heartbeat:Connect(function(dt)
	local now = Characters.now()
	for model, st in registry do
		if not model.Parent then
			registry[model] = nil
		elseif st.alive then
			if now - st.staminaSpentAt > Config.Stamina.RegenDelay and st.stamina < Config.Stamina.Max then
				st.stamina = math.min(Config.Stamina.Max, st.stamina + st.stats.staminaRegen * dt)
			end
			if st.posture > 0 and now > st.stunUntil then
				st.posture = math.max(0, st.posture - 9 * dt)
			end
			if st.combo > 0 and now - st.lastComboAt > Config.Combat.ComboWindow then
				st.combo = 0
			end
			if (st.shield or 0) > 0 and now >= (st.shieldUntil or 0) then
				st.shield = 0
				st.shieldUntil = 0
			end
			if now < (st.burnUntil or 0) and (st.burnDps or 0) > 0 and Characters.onStatusTick then
				st.burnTickAt = st.burnTickAt or 0
				if now >= st.burnTickAt then
					st.burnTickAt = now + 0.5
					Characters.onStatusTick(st, (st.burnDps or 0) * 0.5, st.burnSource)
				end
			end
		end
	end
	syncTimer += dt
	if syncTimer >= 0.1 then
		syncTimer = 0
		for _, st in registry do
			if st.alive then
				Characters.sync(st)
			end
		end
	end
end)

return Characters
