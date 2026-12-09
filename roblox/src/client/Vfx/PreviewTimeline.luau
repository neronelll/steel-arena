--!nonstrict
-- Local demonstrations use the same style, timing, radii and warning renderer
-- as a match. They emit no RemoteEvents.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local CombatVfx = require(Shared.CombatVfx)

local PreviewTimeline = {}
local ORIGIN = Vector3.new(0, 2.3, 10)
local TARGET = Vector3.new(0, 2.3, -2)
local RIGHT_TARGET = Vector3.new(4.5, 2.3, -5)
local FORWARD = -Vector3.zAxis
local INTRO = 0.25
local LEAD = 0.38

PreviewTimeline.Origin = ORIGIN
PreviewTimeline.Target = TARGET
PreviewTimeline.RightTarget = RIGHT_TARGET
PreviewTimeline.Forward = FORWARD

local function emit(steps, when, method, data, color)
	table.insert(steps, { at = when, method = method, data = data, color = color })
end

local function warning(steps, impactAt, shape, center, fields)
	local lead = math.min(impactAt, LEAD)
	local start = impactAt - lead
	local data = CombatVfx.makeWarning(shape, center, start, lead, nil)
	for key, value in fields do
		data[key] = value
	end
	emit(steps, start, "warning", data)
end

local function normalStrike(steps, build, heavy: boolean)
	local spec = build.attack
	local reach = math.clamp(spec.reach, 4, 18)
	local windup = if heavy then INTRO + 0.34 else INTRO + spec.first
	local direction = FORWARD
	if heavy then
		emit(steps, INTRO, "cast", { pos = ORIGIN, dir = direction, kind = build.id }, build.color)
		warning(steps, windup, "sector", ORIGIN, {
			radius = reach * 1.2,
			dir = direction,
			angle = spec.arc,
		})
	end
	local pose = ORIGIN + direction * math.min(reach * 0.65, 9) + Vector3.yAxis * 1.7
	local heavyCount = if heavy then 1 else spec.hits
	for i = 1, heavyCount do
		local at = windup + (i - 1) * spec.gap
		emit(steps, at, if heavy then "heavy" else "strike", {
			pos = pose,
			from = ORIGIN + Vector3.yAxis * 2,
			to = TARGET + Vector3.yAxis * 1.9,
			ranged = reach > 12,
			dir = direction,
			build = build.id,
			kind = build.style,
			size = reach,
		}, build.color)
		emit(steps, at + 0.075, "hit", {
			pos = TARGET + Vector3.yAxis,
			dir = direction,
			heavy = heavy,
		}, build.color)
	end
end

local function technique(steps, build)
	local at = INTRO + build.technique.first
	emit(steps, INTRO, "cast", { pos = ORIGIN, kind = build.id, dir = FORWARD }, build.color)
	if build.id == "ember" then
		local radius = CombatVfx.Radius.EmberTechnique
		local center = ORIGIN + FORWARD * 4.2
		warning(steps, at, "circle", center, { radius = radius })
		emit(steps, at, "pulse", { pos = center, radius = radius, kind = "ember" }, build.color)
	elseif build.id == "jade" or build.id == "shadow" then
		emit(steps, INTRO, "projectile", {
			pos = ORIGIN,
			from = ORIGIN + Vector3.yAxis * 2,
			to = TARGET + Vector3.yAxis * 1.5,
			kind = build.shape,
			build = build.id,
		}, build.color)
		for i = 1, build.technique.hits do
			local hitAt = at + (i - 1) * build.technique.gap
			emit(steps, hitAt, "hit", {
				pos = TARGET + Vector3.yAxis * (0.8 + i * 0.25),
				dir = FORWARD,
			}, build.color)
		end
	elseif build.id == "specter" then
		emit(steps, INTRO + 0.05, "blink", { pos = TARGET + FORWARD * 3, dir = -FORWARD }, build.color)
		for i = 1, build.technique.hits do
			emit(steps, at + (i - 1) * build.technique.gap, "specterImpact", {
				pos = TARGET + Vector3.yAxis * 1.5,
				dir = -FORWARD,
				size = 9,
			}, build.color)
		end
	else
		for i = 1, build.technique.hits do
			emit(steps, at + (i - 1) * build.technique.gap, "pulse", {
				pos = TARGET,
				radius = math.min(build.technique.reach * 0.6, 8),
				kind = build.id,
			}, build.color)
		end
	end
end

local function ultimate(steps, build)
	local spec = build.ultimate
	local impact = INTRO + spec.first
	emit(steps, INTRO, "cast", { pos = ORIGIN, kind = build.id, ultimate = true }, build.color)
	if build.id == "ember" then
		local radius = CombatVfx.Radius.EmberUltimate
		warning(steps, impact, "circle", TARGET, { radius = radius })
		emit(steps, impact, "pillar", { pos = TARGET, radius = radius }, build.color)
	elseif build.id == "jade" then
		local from = ORIGIN + Vector3.yAxis * 2.4
		local to = from + FORWARD * spec.reach
		warning(steps, impact, "line", from, { to = to, halfWidth = CombatVfx.JadeHalfWidth })
		emit(steps, impact, "beam", { pos = from, from = from, to = to }, build.color)
	elseif build.id == "crescent" then
		for i = 1, spec.hits do
			local radius = CombatVfx.crescentRadius(i)
			local at = impact + (i - 1) * spec.gap
			warning(steps, at, "circle", ORIGIN, { radius = radius })
			emit(steps, at, "pulse", { pos = ORIGIN, kind = "crescent", radius = radius }, build.color)
		end
	elseif build.id == "shadow" then
		local radius = CombatVfx.Radius.ShadowUltimate
		for i = 1, spec.hits do
			local at = impact + (i - 1) * spec.gap
			warning(steps, at, "circle", TARGET, { radius = radius })
			emit(steps, at, "shadowImpact", {
				pos = TARGET,
				dir = FORWARD,
				kind = build.id,
				strike = i,
				radius = radius,
			}, build.color)
		end
	else
		for i = 1, spec.hits do
			local dir = CombatVfx.specterDirection(FORWARD, i)
			local at = impact + (i - 1) * spec.gap
			warning(steps, at, "sector", ORIGIN, { dir = dir, radius = spec.reach, angle = CombatVfx.SpecterArc })
			emit(steps, at, "specterImpact", {
				pos = ORIGIN + dir * math.min(spec.reach * 0.55, 10) + Vector3.yAxis * 2.4,
				dir = dir,
				size = math.min(spec.reach, 18),
			}, build.color)
		end
	end
end

local function defense(steps, build)
	emit(steps, 0.3, "dash", { pos = ORIGIN, dir = FORWARD }, build.color)
	emit(steps, 0.65, "parry", { pos = TARGET }, build.color)
	emit(steps, 1.02, "barrier", { pos = RIGHT_TARGET, dir = FORWARD }, build.color)
	emit(steps, 1.47, "execute", { pos = TARGET, dir = FORWARD }, build.color)
end

local descriptions = {
	strike = "Базовая атака",
	heavy = "Тяжёлый удар и предупреждение",
	defense = "Рывок, парирование, барьер и добивание",
}

function PreviewTimeline.build(buildId: string, action: string)
	local build = Builds.get(buildId)
	local steps = {}
	if action == "ultimate" then
		ultimate(steps, build)
	elseif action == "technique" then
		technique(steps, build)
	elseif action == "defense" then
		defense(steps, build)
	else
		normalStrike(steps, build, action == "heavy")
	end
	-- Preserve insertion order for same-frame impact and feedback.
	for i, step in steps do
		step.order = i
	end
	table.sort(steps, function(a, b)
		return if a.at == b.at then a.order < b.order else a.at < b.at
	end)
	local duration = steps[#steps].at + 1
	local description = if action == "ultimate" then build.ultimateName
		elseif action == "technique" then build.techniqueName else descriptions[action] or descriptions.strike
	return steps, duration, description, build.color
end

return PreviewTimeline
