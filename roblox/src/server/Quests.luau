--!nonstrict
-- Quest progress. Match, Combat and Shrine call the small hooks below.
-- Rewards go through Progress.award, so XP and coins save with the profile.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Quests = require(Shared.Quests)
local Progress = require(script.Parent.Progress)

local Server = {}

local remote: RemoteEvent

local function profileOf(player)
	local profile = Progress.ensure(player)
	profile.quests = Quests.normalized(profile.quests)
	return profile
end

local function snapshot(player)
	local profile = profileOf(player)
	return Quests.snapshot(profile.quests)
end

local function finish(player, profile)
	local finished = {}
	for _, quest in Quests.List do
		local value = profile.quests.progress[quest.id] or 0
		local done = profile.quests.done[quest.id] == true
		if not done and value >= quest.need then
			profile.quests.done[quest.id] = true
			Progress.award(player, quest.xp, quest.coins, nil)
			table.insert(finished, {
				id = quest.id,
				name = quest.name,
				xp = quest.xp,
				coins = quest.coins,
			})
		end
	end
	if #finished > 0 and remote then
		remote:FireClient(player, "quest", {
			finished = finished,
			quests = Quests.snapshot(profile.quests),
		})
	end
end

local function add(player, key: string, amount: number)
	if not player or not player.Parent or amount <= 0 then
		return
	end
	local profile = profileOf(player)
	local progress = profile.quests.progress
	progress[key] = (progress[key] or 0) + amount
	finish(player, profile)
end

-- Fighter hooks: bots have no player, so they cost nothing.
function Server.addFor(st, key: string, amount: number)
	if st and st.player then
		add(st.player, key, amount)
	end
end

function Server.push(player)
	if not remote or not player then
		return
	end
	remote:FireClient(player, "quests", { quests = snapshot(player) })
end

function Server.reset(player)
	local profile = profileOf(player)
	profile.quests = Quests.blank()
	Server.push(player)
end

function Server.init(profileRemote: RemoteEvent)
	remote = profileRemote
end

function Server.initForNewPlayer(player)
	profileOf(player)
end

return Server
