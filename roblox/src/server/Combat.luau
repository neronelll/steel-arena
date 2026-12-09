--!nonstrict
-- Server-authoritative combat. Every strike auto-locks the nearest visible enemy.
-- Strikes support heavy attacks, status effects, perfect-dodge counters and executions.

local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local CombatVfx = require(Shared.CombatVfx)
local TargetUtil = require(Shared.TargetUtil)
local Characters = require(script.Parent.Characters)
local Arena = script.Parent:FindFirstChild("Arena") and require(script.Parent.Arena) or nil
local Stats = require(script.Parent.Stats)
local Quests = require(script.Parent.Quests)

local Combat = {}

local Effects: RemoteEvent
Combat.onKill = nil
Combat.damageMul = 1
Combat.isRoundActive = function() return true end

function Combat.init(effectRemote: RemoteEvent)
	Effects = effectRemote
	Characters.onStatusTick = function(victimSt, amount, sourceSt)
		Combat.damage(victimSt, amount, sourceSt, 0, 0, "burn", nil, { silent = true })
	end
end

function Combat.setDamageMul(value: number)
	Combat.damageMul = math.clamp(value or 1, 0.4, 2.5)
end

local function now(): number
	return Characters.now()
end

local function fx(kind: string, data: { [string]: any })
	if Effects then
		Effects:FireAllClients(kind, data)
	end
end

-- Later combo hits get their own warning shortly before the actual impact.
local function warn(st, shape, position, delay, fields)
	local lead = math.min(delay, 0.38)
	local impactAt = Workspace:GetServerTimeNow() + delay
	local data = CombatVfx.makeWarning(shape, position, impactAt - lead, lead, st.model)
	for key, value in fields do
		data[key] = value
	end
	local function show()
		if Combat.isRoundActive() and st.alive and st.model.Parent then
			fx("telegraph", data)
		end
	end
	if delay > lead then
		task.delay(delay - lead, show)
	else
		show()
	end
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

local function spendStamina(st, amount: number): boolean
	if st.stamina < amount then
		fx("ui", { kind = "stamina", model = st.model })
		return false
	end
	st.stamina -= amount
	st.staminaSpentAt = now()
	Characters.sync(st)
	return true
end

local function lookOf(st): Vector3
	local root = rootOf(st)
	if not root then
		return Vector3.new(0, 0, -1)
	end
	local look = root.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return look.Unit
end

local function faceTarget(st, target): Vector3
	local root = rootOf(st)
	if not root then
		return Vector3.new(0, 0, -1)
	end
	local look
	if target then
		local targetRoot = TargetUtil.root(target)
		if targetRoot then
			TargetUtil.facePoint(st.model, targetRoot.Position)
			local delta = targetRoot.Position - root.Position
			look = Vector3.new(delta.X, 0, delta.Z)
			if look.Magnitude < 0.01 then
				look = Vector3.new(0, 0, -1)
			else
				look = look.Unit
			end
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
		end
	end
	if not look then
		look = lookOf(st)
	end
	st.aim = look
	return look
end

-- Ray endpoint for a strike, used by VFX and barrels.
local function tracePoint(st, reach: number): Vector3
	local root = rootOf(st)
	if not root then
		return Vector3.new()
	end
	local origin = root.Position + Vector3.new(0, 1.6, 0)
	local look = st.aim or root.CFrame.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Workspace:FindFirstChild("Fighters"), Workspace:FindFirstChild("FX") }
	local hit = Workspace:Raycast(origin, look * reach, params)
	if hit then
		return hit.Position
	end
	return origin + look * reach
end

-- Applies a build status to a victim. Server only; lasts are in Config.Status.
function Combat.applyStatus(victimSt, kind: string, attackerSt)
	if not victimSt or not victimSt.alive or not kind or kind == "none" then
		return
	end
	local t = now()
	if kind == "burn" then
		victimSt.burnUntil = t + Config.Status.BurnTime
		victimSt.burnDps = Config.Status.BurnDps
		victimSt.burnSource = attackerSt
		victimSt.burnTickAt = t + 0.5
		fx("status", { pos = rootOf(victimSt) and rootOf(victimSt).Position or Vector3.new(), kind = "burn", model = victimSt.model })
	elseif kind == "slow" then
		victimSt.slowUntil = t + Config.Status.SlowTime
		Characters.sync(victimSt)
		fx("status", { pos = rootOf(victimSt) and rootOf(victimSt).Position or Vector3.new(), kind = "slow", model = victimSt.model })
	elseif kind == "mark" then
		victimSt.markUntil = t + Config.Status.MarkTime
		fx("status", { pos = rootOf(victimSt) and rootOf(victimSt).Position or Vector3.new(), kind = "mark", model = victimSt.model })
	end
end

local function backstabMul(attackerSt, victimSt): number
	local build = attackerSt.stats.build
	local bonus = build.backstab or 1
	if bonus <= 1 then
		return 1
	end
	local victimRoot = rootOf(victimSt)
	if not victimRoot then
		return 1
	end
	local attackerLook = attackerSt.aim or lookOf(attackerSt)
	local victimLook = victimRoot.CFrame.LookVector
	victimLook = Vector3.new(victimLook.X, 0, victimLook.Z)
	if victimLook.Magnitude < 0.01 then
		return 1
	end
	if attackerLook:Dot(victimLook.Unit) > 0.35 then
		return bonus
	end
	return 1
end

function Combat.damage(victimSt, amount: number, attackerSt, push: number, posture: number, kind: string, hitPos: Vector3?, opts)
	if not victimSt or not victimSt.alive then
		return
	end
	local options = opts or {}
	local t = now()
	if not options.trueDamage and t < victimSt.invulnUntil then
		return
	end
	local victimRoot = rootOf(victimSt)
	if not victimRoot then
		return
	end

	-- Dash i-frames act as a perfect dodge if timed inside the counter window.
	if kind ~= "environment" and kind ~= "storm" and kind ~= "explosion" and victimSt.dashUntil and t < victimSt.dashUntil and attackerSt then
		victimSt.ult = math.min(Config.Combat.UltMax, victimSt.ult + 8)
		victimSt.counterUntil = t + Config.Combat.CounterWindow
		attackerSt.stunUntil = t + 0.9
		attackerSt.actionUntil = 0
		Characters.setAction(attackerSt, "", 0)
					victimSt.stamina = math.min(Config.Stamina.Max, victimSt.stamina + 18)
			Stats.addParry(victimSt)
			Quests.addFor(victimSt, "parries", 1)
			fx("parry", { pos = victimRoot.Position + Vector3.new(0, 2, 0), color = victimSt.stats.build.color, model = victimSt.model, attacker = attackerSt.model })
		fx("sound", { id = "parry", pos = victimRoot.Position })
		Characters.sync(victimSt)
		return
	end

	local multiplier = 1
	if attackerSt then
		multiplier = 1 + math.min(Config.Combat.ComboMax, attackerSt.combo * Config.Combat.ComboStep)
		if t < (attackerSt.counterUntil or 0) then
			multiplier *= 1.5
			attackerSt.counterUntil = 0
		end
		if t < (victimSt.markUntil or 0) then
			multiplier *= 1 + Config.Status.MarkAmp
		end
		multiplier *= backstabMul(attackerSt, victimSt)
	end
	multiplier *= Combat.damageMul

	local damage = math.max(1, math.floor(amount * multiplier + 0.5))

	-- Shields soak damage first.
	local absorbed = 0
	if (victimSt.shield or 0) > 0 and t < (victimSt.shieldUntil or 0) then
		absorbed = math.min(victimSt.shield, damage)
		victimSt.shield -= absorbed
		damage -= absorbed
		if absorbed > 0 then
			fx("shieldHit", {
				pos = victimRoot.Position + Vector3.new(0, 2, 0),
				amount = absorbed,
				color = Color3.fromRGB(140, 200, 255),
				model = victimSt.model,
			})
		end
		if victimSt.shield <= 0 then
			victimSt.shield = 0
			victimSt.shieldUntil = 0
		end
	end

	local humanoid = humanoidOf(victimSt)
	if not humanoid then
		return
	end

	if damage > 0 then
		humanoid.Health = math.max(0, humanoid.Health - damage)
	end

	if attackerSt then
		Stats.addDamage(attackerSt, damage + absorbed)
		Stats.takeDamage(victimSt, damage + absorbed)
		Quests.addFor(attackerSt, "damage", damage + absorbed)
		attackerSt.damage += damage + absorbed
		attackerSt.ult = math.min(Config.Combat.UltMax, attackerSt.ult + Config.Combat.UltPerHit)
		if t - attackerSt.lastComboAt <= Config.Combat.ComboWindow then
			attackerSt.combo += 1
		else
			attackerSt.combo = 1
		end
		attackerSt.lastComboAt = t
		Stats.addCombo(attackerSt, attackerSt.combo)
		victimSt.ult = math.min(Config.Combat.UltMax, victimSt.ult + Config.Combat.UltOnTakeHit)
		victimSt.lastHitter = attackerSt
		victimSt.lastHitAt = t
		victimSt.streak = 0
		-- Damage log for assists. Match pays helpers after a kill.
		victimSt.contributors = victimSt.contributors or {}
		victimSt.contributors[attackerSt] = { at = t }
	end

	if posture > 0 then
		victimSt.posture += posture * (1 / victimSt.stats.guard)
		local threshold = Config.Combat.PostureMax
		if victimSt.posture >= threshold and t >= victimSt.stunUntil then
			victimSt.posture = 0
			victimSt.stunUntil = t + Config.Combat.StaggerTime
			Characters.setAction(victimSt, "stagger", Config.Combat.StaggerTime)
			fx("stagger", { pos = victimRoot.Position + Vector3.new(0, 3, 0), color = victimSt.stats.build.color })
			fx("sound", { id = "stagger", pos = victimRoot.Position })
			-- A staggered fighter can be executed for a short time.
			victimSt.executableUntil = t + Config.Combat.StaggerTime + 0.5
		end
	end

	if push > 0 and attackerSt then
		local attackerRoot = rootOf(attackerSt)
		local dir = attackerRoot and (victimRoot.Position - attackerRoot.Position) or Vector3.new(0, 0, 1)
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude > 0.01 then
			victimRoot.AssemblyLinearVelocity = victimRoot.AssemblyLinearVelocity
				+ dir.Unit * push
				+ Vector3.new(0, 2.4, 0)
		end
	end

	if options.status and attackerSt then
		Combat.applyStatus(victimSt, options.status, attackerSt)
	end

	if damage > 0 or absorbed > 0 then
		local color = attackerSt and attackerSt.stats.build.color or Color3.fromRGB(255, 160, 80)
		local position = hitPos or (victimRoot.Position + Vector3.new(0, 2, 0))
		if not options.silent then
			fx("hit", {
				pos = position,
				color = color,
				amount = damage,
				absorbed = absorbed,
				victim = victimSt.model,
				attacker = attackerSt and attackerSt.model,
				heavy = damage >= 24 or kind == "heavy",
				kind = kind,
			})
		end
	end

	if humanoid.Health <= 0 then
		Combat.kill(victimSt, attackerSt)
	end
	Characters.sync(victimSt)
	if attackerSt then
		Characters.sync(attackerSt)
	end
end

function Combat.kill(victimSt, killerSt)
	if not victimSt or not victimSt.alive then
		return
	end
	local root = rootOf(victimSt)
	local position = root and root.Position or Vector3.new()
	victimSt.alive = false
	victimSt.deaths += 1
	victimSt.streak = 0
	victimSt.posture = 0
	victimSt.stunUntil = 0
	victimSt.actionKind = ""
	victimSt.shield = 0
	victimSt.burnDps = 0
	local humanoid = humanoidOf(victimSt)
	if humanoid then
		humanoid.Health = 0
	end

	-- Helpers keep a share if their last hit is recent.
	local assistants = {}
	if victimSt.contributors then
		local t = now()
		for helper, entry in victimSt.contributors do
			if helper ~= killerSt and helper ~= victimSt and t - (entry.at or 0) <= Config.Combat.KillCreditTime then
				table.insert(assistants, helper)
			end
		end
		victimSt.contributors = nil
	end
	victimSt.assistants = assistants

	if killerSt and killerSt ~= victimSt then
		Stats.addKill(killerSt)
		killerSt.kills += 1
		killerSt.streak = (killerSt.streak or 0) + 1
		killerSt.bestStreak = math.max(killerSt.bestStreak or 0, killerSt.streak)
		Stats.addDeath(victimSt)
		killerSt.ult = math.min(Config.Combat.UltMax, killerSt.ult + Config.Combat.UltOnKill)
		Characters.sync(killerSt)
	end
	if victimSt.player then
		victimSt.player:SetAttribute("RespawnAt", now() + Config.Match.RespawnDelay)
		victimSt.player:SetAttribute("LastKiller", killerSt and killerSt.name or "")
	end
	fx("death", { pos = position, color = victimSt.stats.build.color, killer = killerSt and killerSt.model })
	fx("sound", { id = "death", pos = position })
	Characters.sync(victimSt)
	task.delay(0.9, function()
		Characters.hideBody(victimSt)
	end)
	if Combat.onKill then
		Combat.onKill(killerSt, victimSt)
	end
end

function Combat.applyCone(st, reach: number, arc: number, damage: number, push: number, posture: number, kind: string, status: string?)
	local root = rootOf(st)
	if not root then
		return
	end
	local origin = root.Position
	local look = st.aim or root.CFrame.LookVector
	local color = st.stats.build.color
	local endPoint = tracePoint(st, math.min(reach, 28))
	local hits = 0

	for model, other in Characters.all() do
		if other ~= st and other.alive and model.Parent then
			local otherRoot = TargetUtil.root(model)
			if otherRoot and TargetUtil.inArc(origin, look, otherRoot.Position, reach, arc) then
				if TargetUtil.canSee(st.model, model, reach + 4) then
					hits += 1
					Combat.damage(other, damage, st, push, posture, kind, otherRoot.Position + Vector3.new(0, 1.6 + math.random(), 0), {
						status = status,
					})
				end
			end
		end
	end

	if Arena then
		local barrelPoint = origin + look * math.min(reach * 0.7, 10)
		local explosions = Arena.damageBarrels(barrelPoint, math.min(reach * 0.6, 7), damage)
		for _, pos in explosions do
			Combat.explode(pos, nil)
		end
	end

	if kind == "attack" or kind == "heavy" then
		fx(kind == "heavy" and "heavySlash" or "slash", {
			pos = origin + look * math.min(reach * 0.65, 9) + Vector3.new(0, 1.7, 0),
			color = color,
			dir = look,
			size = math.clamp(reach, 4, 12),
			kind = st.stats.build.style,
			build = st.stats.build.id,
			ranged = reach > 12,
			from = root.Position + Vector3.new(0, 2, 0),
			to = endPoint,
			hits = hits,
			model = st.model,
		})
		fx("sound", { id = "swing", pos = origin })
	elseif kind == "tech" then
		if st.stats.build.id == "specter" then
			fx("specterImpact", {
				pos = origin + look * math.min(reach * 0.55, 10) + Vector3.new(0, 1.7, 0),
				color = color, dir = look, size = math.min(reach, 18), model = st.model,
			})
		else
			fx("aoe", { pos = endPoint, radius = math.min(reach * 0.6, 8), color = color, kind = st.stats.build.id, model = st.model })
		end
		fx("sound", { id = "tech", pos = origin })
	end
end

function Combat.areaDamage(sourceSt, position: Vector3, radius: number, damage: number, push: number, posture: number, kind: string)
	for model, other in Characters.all() do
		if other ~= sourceSt and other.alive and model.Parent then
			local otherRoot = TargetUtil.root(model)
			if otherRoot and (otherRoot.Position - position).Magnitude <= radius then
				local hitPos = otherRoot.Position + Vector3.new(0, 2, 0)
				Combat.damage(other, damage, sourceSt, push, posture, kind, hitPos)
			end
		end
	end
end

function Combat.explode(position: Vector3, sourceSt)
	fx("explosion", { pos = position })
	fx("sound", { id = "explosion", pos = position })
	Combat.areaDamage(sourceSt, position, 9, 32, 9, 26, "explosion")
	if Arena then
		local chain = Arena.damageBarrels(position, 7, 40)
		for i, pos in chain do
			if i <= 2 then
				task.delay(0.12 * i, function()
					Combat.explode(pos, nil)
				end)
			end
		end
	end
end

function Combat.attack(st)
	local t = now()
	if t < st.attackReadyAt then
		return
	end
	local build = st.stats.build
	st.attackReadyAt = t + build.attackCooldown
	local target = TargetUtil.findTarget(st.model, 32)
	st.aim = faceTarget(st, target)
	Characters.setAction(st, "attack", build.attack.duration)
	local spec = build.attack
	local reach = spec.reach * st.stats.reachMul
	for i = 1, spec.hits do
		task.delay(spec.first + (i - 1) * spec.gap, function()
			if Combat.isRoundActive() and st.alive and rootOf(st) then
				Combat.applyCone(st, reach, spec.arc, spec.damage, spec.push, spec.posture, "attack", build.status)
			end
		end)
	end
end

-- Heavy strike: slower, breaks posture and applies the build status twice.
function Combat.heavy(st)
	local t = now()
	if t < st.heavyReadyAt then
		return
	end
	local build = st.stats.build
	if not spendStamina(st, Config.Heavy.Stamina) then
		return
	end
	st.heavyReadyAt = t + build.attackCooldown * Config.Heavy.CooldownMul
	st.attackReadyAt = t + build.attackCooldown * 0.8
	local target = TargetUtil.findTarget(st.model, 34)
	st.aim = faceTarget(st, target)
	local spec = build.attack
	local duration = spec.duration + Config.Heavy.Windup
	Characters.setAction(st, "heavy", duration)
	local root = rootOf(st)
	local windup = Config.Heavy.Windup + 0.1
	local reach = spec.reach * st.stats.reachMul * Config.Heavy.ReachMul
	if root then
		fx("charge", { pos = root.Position, color = build.color, model = st.model })
		warn(st, "sector", root.Position, windup, {
			dir = st.aim or root.CFrame.LookVector,
			radius = reach, angle = spec.arc, follow = true,
		})
	end
	task.delay(windup, function()
		if not (Combat.isRoundActive() and st.alive and rootOf(st)) then
			return
		end
		Combat.applyCone(st, reach, spec.arc, spec.damage * Config.Heavy.DamageMul, spec.push + 3, spec.posture * Config.Heavy.PostureMul, "heavy", build.status)
	end)
end

-- Executes a staggered or low-health enemy in front of the fighter.
function Combat.execute(st)
	if not Combat.isRoundActive() or not st.alive then
		return
	end
	local root = rootOf(st)
	if not root then
		return
	end
	local t = now()
	local best, bestDist = nil, math.huge
	for model, other in Characters.all() do
		if other ~= st and other.alive and model.Parent then
			local otherRoot = TargetUtil.root(model)
			if otherRoot then
				local humanoid = humanoidOf(other)
				local low = humanoid and humanoid.Health / humanoid.MaxHealth <= Config.Execute.Threshold
				local downed = t < (other.executableUntil or 0)
				if (low or downed) and (otherRoot.Position - root.Position).Magnitude <= Config.Execute.Reach then
					if TargetUtil.inArc(root.Position, st.aim or lookOf(st), otherRoot.Position, Config.Execute.Reach, 1.8) then
						local dist = (otherRoot.Position - root.Position).Magnitude
						if dist < bestDist then
							best, bestDist = other, dist
						end
					end
				end
			end
		end
	end
	if not best then
		fx("ui", { kind = "noexecute" })
		return
	end
	st.aim = faceTarget(st, best.model)
	Characters.setAction(st, "execute", Config.Execute.Duration)
	local victimRoot = TargetUtil.root(best.model)
	fx("execute", {
		pos = victimRoot and victimRoot.Position or root.Position,
		color = st.stats.build.color,
		model = st.model,
		victim = best.model,
	})
	fx("sound", { id = "execute", pos = root.Position })
	task.delay(0.32, function()
		if not Combat.isRoundActive() or not st.alive or not best.alive then
			return
		end
		Combat.kill(best, st)
		Stats.addExecute(st)
		Quests.addFor(st, "executions", 1)
		local humanoid = humanoidOf(st)
		if humanoid then
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Execute.Heal)
		end
		st.posture = 0
		Characters.sync(st)
	end)
end

function Combat.dash(st, forcedDir: Vector3?)
	local t = now()
	if t < st.dashReadyAt then
		return
	end
	if not spendStamina(st, Config.Stamina.DashCost) then
		return
	end
	local root = rootOf(st)
	local humanoid = humanoidOf(st)
	if not root or not humanoid then
		return
	end
	st.dashReadyAt = t + st.stats.dashCooldown
	st.dashUntil = t + Config.Combat.DashIFrames
	local dir = forcedDir or humanoid.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = lookOf(st)
	end
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, 0, -1)
	end
	dir = dir.Unit
	st.aim = dir
	if st.isBot then
		root.AssemblyLinearVelocity = Vector3.new(dir.X * st.stats.build.dashPower, 5, dir.Z * st.stats.build.dashPower)
	end
	Characters.setAction(st, "dash", 0.22)
	fx("dash", { pos = root.Position, color = st.stats.build.color, dir = dir, power = st.stats.build.dashPower, model = st.model })
	fx("sound", { id = "dash", pos = root.Position })
end

local function kunaiVolley(st, spec, reach, kind)
	local root = rootOf(st)
	if not root then
		return
	end
	local target = TargetUtil.findTarget(st.model, math.max(reach + 10, 34))
	if target then
		st.aim = faceTarget(st, target)
	end
	local look = st.aim or root.CFrame.LookVector
	local endPoint = tracePoint(st, reach)
	fx("projectile", {
		from = root.Position + Vector3.new(0, 2.2, 0),
		to = endPoint,
		color = st.stats.build.color,
		kind = st.stats.build.shape,
		build = st.stats.build.id,
		model = st.model,
	})
	for i = 1, spec.hits do
		task.delay(spec.first + (i - 1) * spec.gap, function()
			if Combat.isRoundActive() and st.alive and rootOf(st) then
				for model, other in Characters.all() do
					if other ~= st and other.alive and model.Parent then
						local otherRoot = TargetUtil.root(model)
						if otherRoot and TargetUtil.inArc(rootOf(st).Position, look, otherRoot.Position, reach, spec.arc) then
							if TargetUtil.canSee(st.model, model, reach + 4) then
								Combat.damage(other, spec.damage, st, spec.push, spec.posture, kind, otherRoot.Position + Vector3.new(0, 2, 0), {
									status = st.stats.build.status,
								})
							end
						end
					end
				end
			end
		end)
	end
end

function Combat.technique(st)
	local t = now()
	local build = st.stats.build
	if t < st.techReadyAt then
		return
	end
	if not spendStamina(st, Config.Stamina.TechCost) then
		return
	end
	st.techReadyAt = t + st.stats.techCooldown
	local spec = build.technique
	local reach = spec.reach * st.stats.reachMul
	Characters.setAction(st, "tech", spec.duration)
	fx("cast", { pos = rootOf(st) and rootOf(st).Position or Vector3.new(), color = build.color, kind = build.id })

	if build.id == "shadow" or build.id == "jade" then
		kunaiVolley(st, spec, reach, "tech")
		return
	end

	local target = TargetUtil.findTarget(st.model, 34)
	if target then
		st.aim = faceTarget(st, target)
	end

	if build.id == "specter" then
		-- Blink behind the target, then cut twice.
		local root = rootOf(st)
		local targetRoot = target and TargetUtil.root(target)
		if root and targetRoot then
			local behind = targetRoot.Position - targetRoot.CFrame.LookVector * 3.4
			root.CFrame = CFrame.new(behind.X, root.Position.Y, behind.Z)
			st.aim = faceTarget(st, target)
			fx("dash", { pos = root.Position, color = build.color, dir = st.aim, power = 0, model = st.model })
			fx("cast", { pos = root.Position, color = build.color, kind = "blink" })
			fx("blink", { pos = Vector3.new(behind.X, root.Position.Y, behind.Z), model = st.model, color = build.color })
		end
	end

	local center
	if build.id == "ember" then
		local root = rootOf(st)
		if root then
			center = root.Position + (st.aim or root.CFrame.LookVector) * 4.2
			warn(st, "circle", center, spec.first, { radius = CombatVfx.Radius.EmberTechnique })
		end
	end

	for i = 1, spec.hits do
		task.delay(spec.first + (i - 1) * spec.gap, function()
			if not (Combat.isRoundActive() and st.alive and rootOf(st)) then
				return
			end
			if build.id == "ember" and center then
				local radius = CombatVfx.Radius.EmberTechnique
				Combat.areaDamage(st, center, radius, spec.damage, spec.push, spec.posture, "tech")
				Combat.applyStatusInRadius(center, radius, "burn", st)
				fx("aoe", { pos = center, radius = radius, color = build.color, kind = "ember" })
			else
				Combat.applyCone(st, reach, spec.arc, spec.damage, spec.push, spec.posture, "tech", build.status)
			end
		end)
	end
end

function Combat.applyStatusInRadius(position: Vector3, radius: number, status: string, sourceSt)
	for model, other in Characters.all() do
		if other ~= sourceSt and other.alive and model.Parent then
			local otherRoot = TargetUtil.root(model)
			if otherRoot and (otherRoot.Position - position).Magnitude <= radius then
				Combat.applyStatus(other, status, sourceSt)
			end
		end
	end
end

function Combat.ultimate(st)
	local t = now()
	if t < st.actionUntil then
		return
	end
	if st.ult < Config.Combat.UltMax then
		return
	end
	local build = st.stats.build
	st.ult = 0
	Characters.sync(st)
	local spec = build.ultimate
	local reach = spec.reach * st.stats.reachMul
	Characters.setAction(st, "ult", spec.duration)
	fx("ult", { pos = rootOf(st) and rootOf(st).Position or Vector3.new(), color = build.color, kind = build.id, model = st.model })

	local target = TargetUtil.findTarget(st.model, math.max(40, reach + 14))
	if target then
		st.aim = faceTarget(st, target)
	end
	local targetRoot = target and TargetUtil.root(target)
	local root = rootOf(st)
	if not root then
		return
	end
	local look = st.aim or root.CFrame.LookVector

	if build.id == "ember" then
		local center = targetRoot and targetRoot.Position or (root.Position + look * 10)
		local radius = CombatVfx.Radius.EmberUltimate
		warn(st, "circle", center, spec.first, { radius = radius })
		task.delay(spec.first, function()
			if not Combat.isRoundActive() or not st.alive then
				return
			end
			fx("pillar", { pos = center, radius = radius, color = build.color, model = st.model })
			Combat.areaDamage(st, center, radius, spec.damage, spec.push, spec.posture, "ult")
			Combat.applyStatusInRadius(center, radius, "burn", st)
			if Arena then
				local explosions = Arena.damageBarrels(center, 7, 50)
				for _, pos in explosions do
					Combat.explode(pos, nil)
				end
			end
		end)
	elseif build.id == "jade" then
		local from = root.Position + Vector3.new(0, 2.4, 0)
		local to = from + look * reach
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { Workspace:FindFirstChild("Fighters"), Workspace:FindFirstChild("FX") }
		local hit = Workspace:Raycast(from, look * reach, params)
		if hit then
			to = hit.Position
		end
		local halfWidth = CombatVfx.JadeHalfWidth
		warn(st, "line", from, spec.first, { to = to, halfWidth = halfWidth })
		task.delay(spec.first, function()
			if not Combat.isRoundActive() or not st.alive then
				return
			end
			fx("beam", { pos = from, from = from, to = to, color = build.color, model = st.model })
			for model, other in Characters.all() do
				if other ~= st and other.alive and model.Parent then
					local otherRoot = TargetUtil.root(model)
					if otherRoot and CombatVfx.lineContains(from, to, otherRoot.Position, halfWidth) then
						Combat.damage(other, spec.damage, st, spec.push, spec.posture, "ult", otherRoot.Position + Vector3.new(0, 2, 0), {
							status = "slow",
						})
					end
				end
			end
		end)
	elseif build.id == "crescent" then
		local center = root.Position
		for i = 1, spec.hits do
			local radius = CombatVfx.crescentRadius(i)
			local delay = spec.first + (i - 1) * spec.gap
			warn(st, "circle", center, delay, { radius = radius })
			task.delay(delay, function()
				if not Combat.isRoundActive() or not st.alive then
					return
				end
				fx("ring", { pos = center, radius = radius, color = build.color, kind = "crescent", model = st.model })
				Combat.areaDamage(st, center, radius, spec.damage, spec.push, spec.posture, "ult")
			end)
		end
	elseif build.id == "shadow" then
		local center = targetRoot and targetRoot.Position or (root.Position + look * 8)
		local radius = CombatVfx.Radius.ShadowUltimate
		for i = 1, spec.hits do
			local delay = spec.first + (i - 1) * spec.gap
			warn(st, "circle", center, delay, { radius = radius })
			task.delay(delay, function()
				if not Combat.isRoundActive() or not st.alive then
					return
				end
				fx("shadowImpact", {
					pos = center, color = build.color, dir = look,
					strike = i, radius = radius, kind = "shadow", model = st.model,
				})
				Combat.areaDamage(st, center, radius, spec.damage, spec.push, spec.posture, "ult")
			end)
		end
	else -- Specter cross cut
		for i = 1, spec.hits do
			local dir = CombatVfx.specterDirection(look, i)
			local delay = spec.first + (i - 1) * spec.gap
			warn(st, "sector", root.Position, delay, {
				dir = dir, radius = reach, angle = CombatVfx.SpecterArc, follow = true,
			})
			task.delay(delay, function()
				local currentRoot = rootOf(st)
				if not Combat.isRoundActive() or not st.alive or not currentRoot then
					return
				end
				st.aim = dir
				fx("specterImpact", {
					pos = currentRoot.Position + dir * math.min(reach * 0.55, 10) + Vector3.new(0, 2.4, 0),
					color = build.color, dir = dir, size = math.min(reach, 18), model = st.model,
				})
				Combat.applyCone(st, reach, CombatVfx.SpecterArc, spec.damage, spec.push, spec.posture, "ult", "mark")
				st.aim = look
			end)
		end
	end
end

function Combat.jump(st)
	local humanoid = humanoidOf(st)
	if humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
		humanoid.Jump = true
	end
end

function Combat.act(st, action: string)
	if not Combat.isRoundActive() or not st or not st.alive then
		return
	end
	local t = now()
	if t < st.stunUntil then
		return
	end
	if action ~= "dash" and action ~= "execute" and t < st.actionUntil then
		return
	end
	if action == "attack" then
		Combat.attack(st)
	elseif action == "heavy" then
		Combat.heavy(st)
	elseif action == "execute" then
		Combat.execute(st)
	elseif action == "tech" then
		Combat.technique(st)
	elseif action == "ultimate" or action == "ult" then
		Combat.ultimate(st)
	elseif action == "dash" then
		Combat.dash(st)
	elseif action == "jump" then
		Combat.jump(st)
	end
end

return Combat
