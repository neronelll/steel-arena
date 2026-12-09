--!nonstrict
-- Small request gate. Remote events are cheap to spam, so each action gets a
-- per-player cooldown and a burst budget. Nothing here punishes a player; it
-- only drops requests that arrive faster than a human can press them.

local Players = game:GetService("Players")

local AntiCheat = {}

local DEFAULTS = {
	action = { cooldown = 0.04, burst = 12, window = 1 },
	loadout = { cooldown = 0.5, burst = 4, window = 2 },
	shop = { cooldown = 0.15, burst = 8, window = 2 },
	profile = { cooldown = 0.4, burst = 4, window = 2 },
	quest = { cooldown = 0.4, burst = 4, window = 2 },
}

type Bucket = {
	last: number,
	stamps: { number },
	drops: number,
}

local buckets: { [Player]: { [string]: Bucket } } = {}
local drops: { [Player]: number } = {}

local function bucketFor(player: Player, key: string): Bucket
	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end
	local bucket = playerBuckets[key]
	if not bucket then
		bucket = { last = 0, stamps = {}, drops = 0 }
		playerBuckets[key] = bucket
	end
	return bucket
end

local function rule(key: string)
	return DEFAULTS[key] or DEFAULTS.action
end

-- Returns true when the request may run.
function AntiCheat.allow(player: Player, key: string): boolean
	if not player or not player.Parent then
		return false
	end
	local now = os.clock()
	local limits = rule(key)
	local bucket = bucketFor(player, key)
	if now - bucket.last < limits.cooldown then
		bucket.drops += 1
		drops[player] = (drops[player] or 0) + 1
		return false
	end
	local kept = {}
	for _, stamp in bucket.stamps do
		if now - stamp <= limits.window then
			table.insert(kept, stamp)
		end
	end
	bucket.stamps = kept
	if #kept >= limits.burst then
		bucket.drops += 1
		drops[player] = (drops[player] or 0) + 1
		return false
	end
	table.insert(bucket.stamps, now)
	bucket.last = now
	return true
end

function AntiCheat.dropped(player: Player): number
	return drops[player] or 0
end

function AntiCheat.reset(player: Player)
	buckets[player] = nil
	drops[player] = nil
end

-- A player who moves far faster than any build allows is put back on the
-- ground. This only reacts to clear teleports, not to lag spikes.
local MAX_SPEED = 130

local function watch(player: Player)
	task.spawn(function()
		task.wait(3)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local last = root and root.Position or nil
		local lastAt = os.clock()
		while player.Parent do
			task.wait(0.5)
			character = player.Character
			root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				local now = os.clock()
				local delta = now - lastAt
				if last and delta > 0.05 then
					local moved = (root.Position - last).Magnitude
					local speed = moved / delta
					if speed > MAX_SPEED and moved > 26 then
						root.CFrame = CFrame.new(last)
						root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
					end
				end
				last = root.Position
				lastAt = now
			else
				last = nil
				lastAt = os.clock()
			end
		end
	end)
end

function AntiCheat.init()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return AntiCheat
