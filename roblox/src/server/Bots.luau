--!nonstrict
-- Solo bot brain. Bots use the same combat actions as the player.
-- They now pick up field items, hunt low-health targets and punish heavy wind-ups.

local Workspace = game:GetService("Workspace")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local TargetUtil = require(Shared.TargetUtil)
local Characters = require(script.Parent.Characters)
local Combat = require(script.Parent.Combat)
local Storm = require(script.Parent.Storm)
local Shrine = require(script.Parent.Shrine)

local Bots = {}
local active = true
local difficulty = "normal"
local aggro = 1
local patrolPoints = {}
local powerupPoints = {}

local function now(): number
	return Characters.now()
end

function Bots.init()
	patrolPoints = {}
	for _, spawn in Config.Spawns do
		table.insert(patrolPoints, spawn)
	end
	table.insert(patrolPoints, Vector3.new(0, 4, 0))
	table.insert(patrolPoints, Vector3.new(-20, 4, 0))
	table.insert(patrolPoints, Vector3.new(20, 4, 0))
	table.insert(patrolPoints, Vector3.new(0, 4, -22))
	table.insert(patrolPoints, Vector3.new(0, 4, 22))
	powerupPoints = {}
	for _, pos in Config.PowerupSpawns do
		table.insert(powerupPoints, pos)
	end
end

function Bots.setDifficulty(level: string)
	difficulty = Config.Difficulty[level] and level or "normal"
end

function Bots.setAggro(multiplier: number)
	aggro = math.clamp(multiplier or 1, 0.5, 2)
end

function Bots.setActive(value: boolean)
	active = value
end

local function humanoidOf(st)
	local model = st.model
	if not model or not model.Parent then
		return nil
	end
	return model:FindFirstChildOfClass("Humanoid")
end

local function rootOf(st)
	local model = st.model
	if not model or not model.Parent then
		return nil
	end
	return model:FindFirstChild("HumanoidRootPart")
end

local function highestPriorityTarget(st)
	local root = rootOf(st)
	if not root then
		return nil
	end
	local best, bestScore = nil, math.huge
	for model, other in Characters.all() do
		if other ~= st and other.alive and model.Parent then
			local otherRoot = TargetUtil.root(model)
			if otherRoot then
				local dist = (otherRoot.Position - root.Position).Magnitude
				if dist < 48 and TargetUtil.canSee(st.model, model, 50) then
					local score = dist
					local humanoid = humanoidOf(other)
					if humanoid then
						local missing = 1 - humanoid.Health / humanoid.MaxHealth
						score -= missing * 12
					end
					if other.stats.build.id == "jade" then
						score -= 3
					end
					if (other.streak or 0) >= Config.Combat.StreakStep then
						score -= 4
					end
					if now() < (other.markUntil or 0) then
						score -= 3
					end
					if other.player then
						score -= 2
					end
					if score < bestScore then
						bestScore = score
						best = model
					end
				end
			end
		end
	end
	return best
end

local function moveAlong(st, goalPosition: Vector3)
	local root = rootOf(st)
	local humanoid = humanoidOf(st)
	if not root or not humanoid then
		return
	end
	local ai = st.ai
	ai.goal = goalPosition

	if now() >= ai.nextPath then
		ai.nextPath = now() + 1.1 + math.random() * 0.5
		if not ai.pathPending then
			ai.pathPending = true
			local start = root.Position
			task.spawn(function()
				local path = PathfindingService:CreatePath({
					AgentRadius = 2,
					AgentHeight = 5,
					AgentCanJump = true,
					AgentJumpHeight = 8,
					AgentMaxSlope = 48,
					WaypointSpacing = 4,
				})
				local ok = pcall(function()
					path:ComputeAsync(start, goalPosition)
				end)
				if ok and path.Status == Enum.PathStatus.Success then
					ai.waypoints = path:GetWaypoints()
					ai.waypointIndex = 2
				else
					ai.waypoints = nil
				end
				ai.pathPending = false
			end)
		end
	end

	local waypoints = ai.waypoints
	if waypoints and ai.waypointIndex and waypoints[ai.waypointIndex] then
		local point = waypoints[ai.waypointIndex]
		if point.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		if (root.Position - point.Position).Magnitude < 3.6 then
			ai.waypointIndex += 1
			point = waypoints[ai.waypointIndex] or waypoints[#waypoints]
		end
		if point then
			if point.Action == Enum.PathWaypointAction.Jump and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping then
				humanoid.Jump = true
			end
			humanoid:MoveTo(point.Position)
		end
	else
		humanoid:MoveTo(goalPosition)
		-- Direct steering fallback: hop over low walls.
		local look = humanoid.MoveDirection
		if look.Magnitude > 0.1 then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { Workspace:FindFirstChild("Fighters"), Workspace:FindFirstChild("FX") }
			local hit = Workspace:Raycast(root.Position, look.Unit * 3.6, params)
			if hit then
				humanoid.Jump = true
			end
		end
	end
end

local function tryDodge(st, target)
	local root = rootOf(st)
	if not root or now() < (st.ai.dodgeAt or 0) then
		return
	end
	local targetRoot = target and TargetUtil.root(target)
	if not targetRoot then
		return
	end
	local targetSt = Characters.get(target)
	if not targetSt then
		return
	end
	local dist = (targetRoot.Position - root.Position).Magnitude
	local threat = targetSt.actionKind
	local cfg = Config.Difficulty[st.difficulty] or Config.Difficulty.normal
	local chance = cfg.dodge
	if threat == "heavy" or threat == "ult" then
		chance += 0.2
	elseif threat == "tech" then
		chance += 0.1
	end
	if (threat == "attack" or threat == "tech" or threat == "heavy" or threat == "ult") and dist < 10 then
		if math.random() < chance then
			local dir = root.Position - targetRoot.Position
			dir = Vector3.new(dir.Z, 0, -dir.X)
			if dir.Magnitude < 0.01 then
				dir = Vector3.new(1, 0, 0)
			end
			Combat.dash(st, dir.Unit)
			st.ai.dodgeAt = now() + 1.4
		end
	end
end

local function nearestPowerup(st)
	if now() < (st.ai.nextPowerup or 0) then
		return nil
	end
	local root = rootOf(st)
	local humanoid = humanoidOf(st)
	if not root or not humanoid then
		return nil
	end
	if humanoid.Health / humanoid.MaxHealth > 0.85 and st.ult > 40 then
		return nil
	end
	local best, bestDist = nil, 42
	for _, point in powerupPoints do
		local dist = (Config.flat(point) - Config.flat(root.Position)).Magnitude
		if dist < bestDist then
			best, bestDist = point, dist
		end
	end
	return best
end

local function think(st)
	local humanoid = humanoidOf(st)
	local root = rootOf(st)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local ai = st.ai
	local cfg = Config.Difficulty[st.difficulty] or Config.Difficulty.normal
	ai.nextThink = now() + cfg.react + math.random() * 0.12

	local target = ai.target
	if not (target and target.Parent and TargetUtil.isAlive(target)) then
		target = highestPriorityTarget(st)
		ai.target = target
	end
	local targetRoot = target and TargetUtil.root(target)
	local pickup = nearestPowerup(st)

	-- A bot with a low ultimate contests the center shrine now and then.
	if st.ult < 55 and Shrine.timeLeft() <= 0 and math.random() < 0.2 then
		local centerDist = Config.flat(root.Position).Magnitude
		if centerDist < 34 and centerDist > 2 then
			moveAlong(st, Vector3.new(0, root.Position.Y, 0))
			ai.nextThink = now() + 0.5
			return
		end
	end

	-- The storm kills. Run to the temple before looking for a fight.
	if Storm.isActive() then
		local radius = Storm.currentRadius()
		local fromCenter = Config.flat(root.Position).Magnitude
		if fromCenter > radius - 7 then
			local inward = Vector3.new(-root.Position.X, 0, -root.Position.Z)
			if inward.Magnitude < 0.5 then
				inward = Vector3.new(1, 0, 0)
			end
			local goal = root.Position + inward.Unit * 14
			moveAlong(st, Vector3.new(goal.X, root.Position.Y, goal.Z))
			ai.nextThink = now() + 0.2
			return
		end
	end

	if not target or not targetRoot then
		if pickup then
			moveAlong(st, pickup)
			st.ai.nextPowerup = now() + 6
		elseif now() > (ai.patrolUntil or 0) or (ai.goal and (root.Position - ai.goal).Magnitude < 4) then
			ai.patrolUntil = now() + 5
			ai.goal = patrolPoints[math.random(1, #patrolPoints)]
			if ai.goal then
				moveAlong(st, ai.goal)
			end
		elseif ai.goal then
			moveAlong(st, ai.goal)
		end
		return
	end

	local dist = (targetRoot.Position - root.Position).Magnitude
	local hpFraction = humanoid.Health / humanoid.MaxHealth
	if ai.retreatUntil > now() then
		local away = root.Position + (root.Position - targetRoot.Position).Unit * 14
		away = Vector3.new(math.clamp(away.X, -50, 50), root.Position.Y, math.clamp(away.Z, -42, 42))
		moveAlong(st, away)
		return
	end
	if hpFraction < cfg.retreat / aggro and math.random() < 0.25 then
		ai.retreatUntil = now() + 2.2
		return
	end

	local build = st.stats.build
	local spacing = build.spacing * (build.attack.reach > 12 and 1 or 0.8)

	-- Grab a pickup when it is on the way and the bot is hurt.
	if pickup and hpFraction < 0.7 then
		moveAlong(st, pickup)
		st.ai.nextPowerup = now() + 8
		return
	end

	if dist > spacing + 2.5 then
		moveAlong(st, targetRoot.Position)
	elseif dist < spacing - 2.5 and build.attack.reach < 12 then
		local away = root.Position + (root.Position - targetRoot.Position).Unit * 5
		moveAlong(st, away)
	else
		if now() > (ai.strafeUntil or 0) then
			ai.strafeUntil = now() + 1.6 + math.random()
			ai.sideSign = math.random() < 0.5 and -1 or 1
		end
		local rad = (targetRoot.Position - root.Position)
		local side = Vector3.new(-rad.Z, 0, rad.X).Unit * ai.sideSign
		moveAlong(st, root.Position + side * 6)
	end

	tryDodge(st, target)

	local targetSt = Characters.get(target)
	local targetHumanoid = targetSt and humanoidOf(targetSt)
	local lowTarget = targetHumanoid and targetHumanoid.Health / targetHumanoid.MaxHealth <= Config.Execute.Threshold
	local downed = targetSt and now() < (targetSt.executableUntil or 0)

	if dist <= Config.Execute.Reach and (lowTarget or downed) and math.random() < 0.9 then
		Combat.act(st, "execute")
	elseif now() < (st.counterUntil or 0) and dist <= build.attack.reach * 1.25 then
		-- Perfect dodge opened a counter window. Punish it.
		Combat.act(st, "heavy")
	elseif dist <= build.attack.reach * 1.1 and now() >= st.attackReadyAt then
		local roll = math.random()
		if roll < 0.22 then
			Combat.act(st, "heavy")
		elseif roll < 0.9 then
			Combat.act(st, "attack")
		end
	elseif st.ult >= Config.Combat.UltMax and dist <= build.ultimate.reach * 0.85 and math.random() < 0.6 then
		Combat.act(st, "ultimate")
	elseif now() >= st.techReadyAt and dist <= build.technique.reach * 0.9 and math.random() < cfg.tech then
		Combat.act(st, "tech")
	end

	if not TargetUtil.canSee(st.model, target, 46) then
		moveAlong(st, targetRoot.Position)
	end
end

function Bots.update()
	if not active then
		return
	end
	local t = now()
	for _, st in Characters.all() do
		if st.isBot and st.alive and t >= (st.ai.nextThink or 0) then
			think(st)
		end
	end
end

RunService.Heartbeat:Connect(function()
	Bots.update()
end)

return Bots
