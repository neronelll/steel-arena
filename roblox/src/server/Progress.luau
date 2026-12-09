--!nonstrict
-- Persistent player profiles: XP, coins, cosmetics and lifetime stats.
-- DataStore calls are wrapped so Studio without API access still runs.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Ranks = require(Shared.Ranks)
local Cosmetics = require(Shared.Cosmetics)
local Settings = require(Shared.Settings)
local Quests = require(Shared.Quests)

local Progress = {}

local store = DataStoreService:GetDataStore("SteelArenaProfiles_v2")
local cache: { [Player]: any } = {}
local profiles: { [number]: any } = {}
local profileRemote: RemoteEvent
local storeWarned = false

local function defaultProfile()
	return {
		xp = 0,
		coins = 0,
		owned = { "trail-ink", "kill-ink", "pose-bow" },
		trail = "trail-ink",
		kill = "kill-ink",
		pose = "pose-bow",
		settings = Settings.normalized(nil),
		quests = Quests.blank(),
		stats = {
			kills = 0,
			deaths = 0,
			matches = 0,
			wins = 0,
			bestStreak = 0,
			damage = 0,
		},
	}
end

local function ownedSet(profile): { [string]: boolean }
	local set = {}
	for _, id in profile.owned do
		set[id] = true
	end
	for _, id in Cosmetics.defaultOwned do
		set[id] = true
	end
	return set
end

local function normalized(raw)
	local profile = defaultProfile()
	if typeof(raw) ~= "table" then
		return profile
	end
	profile.settings = Settings.normalized(raw.settings)
	profile.quests = Quests.normalized(raw.quests)
	profile.xp = math.max(0, math.floor(tonumber(raw.xp) or 0))
	profile.coins = math.max(0, math.floor(tonumber(raw.coins) or 0))
	if typeof(raw.stats) == "table" then
		for key in profile.stats do
			profile.stats[key] = math.max(0, math.floor(tonumber(raw.stats[key]) or 0))
		end
	end
	if typeof(raw.owned) == "table" then
		local seen = {}
		local list = {}
		for _, id in raw.owned do
			if typeof(id) == "string" and Cosmetics.get(id) and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
		profile.owned = list
	end
	for _, id in Cosmetics.defaultOwned do
		local found = false
		for _, owned in profile.owned do
			if owned == id then
				found = true
			end
		end
		if not found then
			table.insert(profile.owned, id)
		end
	end
	local set = ownedSet(profile)
	for slot, key in { trail = "trail", kill = "kill", pose = "pose" } do
		local item = Cosmetics.get(raw[key])
		if item and item.slot == slot and set[item.id] then
			profile[key] = item.id
		end
	end
	return profile
end

local function derived(profile)
	local level = Ranks.levelFromXp(profile.xp)
	return {
		xp = profile.xp,
		coins = profile.coins,
		level = level.level,
		title = Ranks.title(level.level),
		into = level.into,
		need = level.need,
		fraction = level.fraction,
		owned = profile.owned,
		trail = profile.trail,
		kill = profile.kill,
		pose = profile.pose,
		settings = profile.settings,
		quests = Quests.snapshot(profile.quests),
		stats = profile.stats,
	}
end

local function updateLeaderstats(player, profile)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return
	end
	local level = Ranks.levelFromXp(profile.xp)
	local function set(name: string, value: number)
		local stat = stats:FindFirstChild(name)
		if stat and stat:IsA("IntValue") then
			stat.Value = value
		end
	end
	set("Уровень", level.level)
	set("Опыт", level.into)
	set("Монеты", profile.coins)
	set("Устранения", profile.stats.kills)
end

function Progress.push(player: Player)
	local profile = profiles[player.UserId]
	if not profile then
		return
	end
	updateLeaderstats(player, profile)
	player:SetAttribute("Level", Ranks.levelFromXp(profile.xp).level)
	player:SetAttribute("Coins", profile.coins)
	if profileRemote then
		profileRemote:FireClient(player, derived(profile))
	end
end

function Progress.get(player: Player)
	return profiles[player.UserId]
end

function Progress.ensure(player: Player)
	if profiles[player.UserId] then
		return profiles[player.UserId]
	end
	local profile = defaultProfile()
	profiles[player.UserId] = profile
	cache[player] = profile
	return profile
end

function Progress.load(player: Player)
	local profile = Progress.ensure(player)
	if player:FindFirstChild("leaderstats") == nil then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		for _, name in { "Уровень", "Опыт", "Монеты", "Устранения" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Value = 0
			value.Parent = stats
		end
		stats.Parent = player
	end
	local key = "Player_" .. player.UserId
	local ok, result = pcall(function()
		return store:GetAsync(key)
	end)
	if ok then
		profiles[player.UserId] = normalized(result)
		cache[player] = profiles[player.UserId]
	else
		if not storeWarned then
			storeWarned = true
			warn("[STEEL ARENA] DataStore is not available. Progress stays for this session only.")
		end
	end
	Progress.push(player)
end

function Progress.save(player: Player)
	local profile = profiles[player.UserId]
	if not profile then
		return
	end
	local key = "Player_" .. player.UserId
	local ok, err = pcall(function()
		store:SetAsync(key, profile)
	end)
	if not ok then
		warn("[STEEL ARENA] Profile save failed:", err)
	end
end

function Progress.unload(player: Player)
	Progress.save(player)
	profiles[player.UserId] = nil
	cache[player] = nil
end

-- Awards XP and coins, then pushes the new profile to the client.
function Progress.award(player: Player, xp: number, coins: number, delta)
	local profile = Progress.ensure(player)
	local beforeLevel = Ranks.levelFromXp(profile.xp).level
	profile.xp += math.max(0, math.floor(xp))
	profile.coins += math.max(0, math.floor(coins))
	if typeof(delta) == "table" then
		for key, value in delta do
			if profile.stats[key] then
				profile.stats[key] += math.max(0, math.floor(value))
			end
		end
	end
	Progress.push(player)
	local afterLevel = Ranks.levelFromXp(profile.xp).level
	if afterLevel > beforeLevel then
		if profileRemote then
			profileRemote:FireClient(player, "levelUp", { level = afterLevel, title = Ranks.title(afterLevel) })
		end
	end
	return afterLevel > beforeLevel, afterLevel
end

function Progress.buy(player: Player, itemId: string)
	local item = Cosmetics.get(itemId)
	if not item then
		return false, "Такого предмета нет"
	end
	local profile = Progress.ensure(player)
	local set = ownedSet(profile)
	if set[item.id] then
		return false, "Уже куплено"
	end
	if profile.coins < item.cost then
		return false, "Не хватает монет"
	end
	profile.coins -= item.cost
	table.insert(profile.owned, item.id)
	profile[item.slot] = item.id
	Progress.push(player)
	Progress.save(player)
	return true, "Куплено: " .. item.name
end

function Progress.equip(player: Player, slot: string, itemId: string)
	local item = Cosmetics.get(itemId)
	if not item or item.slot ~= slot or not Cosmetics.validSlot(slot) then
		return false, "Неверный предмет"
	end
	local profile = Progress.ensure(player)
	local set = ownedSet(profile)
	if not set[item.id] then
		return false, "Предмет не куплен"
	end
	profile[slot] = item.id
	Progress.push(player)
	Progress.save(player)
	return true, "Надето: " .. item.name
end

-- Saves the preference panel values. Client sends the whole table.
function Progress.setSettings(player: Player, values)
	local profile = Progress.ensure(player)
	profile.settings = Settings.normalized(values)
	Progress.push(player)
	Progress.save(player)
	return true, "Настройки сохранены"
end

function Progress.init(remote: RemoteEvent)
	profileRemote = remote

	Players.PlayerRemoving:Connect(function(player)
		Progress.unload(player)
	end)

	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			Progress.save(player)
		end
		if RunService:IsStudio() then
			task.wait(0.2)
		end
	end)

	task.spawn(function()
		while task.wait(Config.Progression.SaveInterval) do
			for _, player in Players:GetPlayers() do
				Progress.save(player)
			end
		end
	end)
end

return Progress
