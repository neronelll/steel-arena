--!nonstrict
-- Per-player round statistics. Combat, Shrine and Match call the hooks.
-- At the end of a round each player gets their own numbers.

local Players = game:GetService("Players")

local Stats = {}

local matchRemote: RemoteEvent
local startedAt = 0
local active = false
local best = {}

local function blank()
	return {
		damage = 0,
		taken = 0,
		kills = 0,
		deaths = 0,
		parries = 0,
		executions = 0,
		shrines = 0,
		bestCombo = 0,
		seconds = 0,
	}
end

local function entry(player: Player)
	local row = best[player.UserId]
	if not row then
		row = blank()
		best[player.UserId] = row
	end
	return row
end

local function add(st, key: string, amount: number)
	if not st or not st.player then
		return
	end
	local row = entry(st.player)
	row[key] = (row[key] or 0) + amount
end

function Stats.beginRound()
	best = {}
	startedAt = os.clock()
	active = true
end

function Stats.finishRound()
	active = false
end

function Stats.addDamage(attackerSt, amount: number)
	add(attackerSt, "damage", amount)
end

function Stats.takeDamage(victimSt, amount: number)
	add(victimSt, "taken", amount)
end

function Stats.addKill(st)
	add(st, "kills", 1)
end

function Stats.addDeath(st)
	add(st, "deaths", 1)
end

function Stats.addParry(st)
	add(st, "parries", 1)
end

function Stats.addExecute(st)
	add(st, "executions", 1)
end

function Stats.addShrine(st)
	add(st, "shrines", 1)
end

function Stats.addCombo(st, combo: number)
	if not st or not st.player then
		return
	end
	local row = entry(st.player)
	row.bestCombo = math.max(row.bestCombo or 0, combo or 0)
end

local function grade(row)
	local score = row.damage * 0.5 + row.kills * 90 + row.parries * 40 + row.executions * 60 + row.shrines * 30
	if row.taken > 0 then
		score += math.min(120, row.damage / row.taken * 30)
	end
	if score >= 900 then
		return "S", Color3.fromRGB(255, 226, 150)
	elseif score >= 620 then
		return "A", Color3.fromRGB(190, 236, 190)
	elseif score >= 400 then
		return "B", Color3.fromRGB(180, 214, 246)
	elseif score >= 220 then
		return "C", Color3.fromRGB(214, 206, 190)
	end
	return "D", Color3.fromRGB(180, 176, 170)
end

function Stats.forPlayer(player: Player)
	return entry(player)
end

function Stats.publish()
	if not matchRemote then
		return
	end
	for _, player in Players:GetPlayers() do
		local row = entry(player)
		row.seconds = math.floor(os.clock() - startedAt)
		local tag, color = grade(row)
		matchRemote:FireClient(player, "roundStats", {
			stats = {
				damage = math.floor(row.damage),
				taken = math.floor(row.taken),
				kills = row.kills,
				deaths = row.deaths,
				parries = row.parries,
				executions = row.executions,
				shrines = row.shrines,
				bestCombo = row.bestCombo,
				seconds = row.seconds,
			},
			grade = tag,
			color = color,
		})
	end
end

function Stats.resetFor(player: Player)
	best[player.UserId] = nil
end

function Stats.init(remote: RemoteEvent)
	matchRemote = remote
	Players.PlayerRemoving:Connect(function(player)
		best[player.UserId] = nil
	end)
	-- Best combo is read from the fighter state, so one place sets it.
end

function Stats.isActive(): boolean
	return active
end

return Stats
