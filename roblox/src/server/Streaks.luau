--!nonstrict
-- Kill streak rewards. Match.handleKill calls Streaks.onKill after a kill.
-- Streak numbers live in Config.Streaks.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Characters = require(script.Parent.Characters)

local Streaks = {}

local effectRemote: RemoteEvent

function Streaks.init(remote: RemoteEvent)
	effectRemote = remote
end

local function fx(kind: string, data)
	if effectRemote then
		effectRemote:FireAllClients(kind, data)
	end
end

local function rootOf(st): Vector3
	local root = st.model and st.model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return Vector3.new()
end

local function humanoidOf(st)
	local model = st.model
	if not model or not model.Parent then
		return nil
	end
	return model:FindFirstChildOfClass("Humanoid")
end

local function heal(st, amount: number)
	local humanoid = humanoidOf(st)
	if humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
	end
end

local function addShield(st, amount: number, duration: number)
	st.shield = math.max(st.shield or 0, amount)
	st.shieldUntil = Characters.now() + duration
end

-- Returns a short notice for the killer, or nil when the streak has no reward.
function Streaks.onKill(st): string?
	if not st or not st.alive then
		return nil
	end
	local rules = Config.Streaks
	local streak = st.streak or 0
	local position = rootOf(st)
	local text = nil

	if streak == rules.ShieldAt then
		addShield(st, rules.ShieldAmount, rules.ShieldTime)
		fx("powerup", { pos = position, kind = "shield", color = Color3.fromRGB(140, 200, 255) })
		text = string.format("СЕРИЯ %d · БАРЬЕР", streak)
	elseif streak == rules.HealAt then
		heal(st, rules.Heal)
		st.hasteUntil = Characters.now() + rules.HasteTime
		fx("powerup", { pos = position, kind = "haste", color = Color3.fromRGB(186, 236, 196) })
		text = string.format("СЕРИЯ %d · ЛЕЧЕНИЕ И УСКОРЕНИЕ", streak)
	elseif streak == rules.UltAt then
		st.ult = math.min(Config.Combat.UltMax, st.ult + rules.Ult)
		fx("powerup", { pos = position, kind = "ult", color = Config.Colors.Gold })
		text = string.format("СЕРИЯ %d · ЗАРЯД УЛЬТЫ", streak)
	elseif streak >= rules.FullAt and streak % rules.FullAt == 0 then
		local humanoid = humanoidOf(st)
		if humanoid then
			humanoid.Health = humanoid.MaxHealth
		end
		addShield(st, rules.FullShield, rules.ShieldTime)
		fx("powerup", { pos = position, kind = "health", color = Config.Colors.Ember })
		text = string.format("НЕУДЕРЖИМ · СЕРИЯ %d", streak)
	end

	if text then
		Characters.sync(st)
	end
	return text
end

return Streaks
