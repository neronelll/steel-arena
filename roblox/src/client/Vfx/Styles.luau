--!nonstrict
-- Each class has a readable silhouette independent of its color.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatVfx = require(Shared.CombatVfx)
local Tuning = require(Shared.VfxTuning)
local Geometry = require(script.Parent.Geometry)

local Styles = {}
Styles.__index = Styles

local UP = Vector3.yAxis
local DEFAULT_DIRECTION = -Vector3.zAxis

local ATTACKS = table.freeze({
	shadow = table.freeze({ width = 0.6, arc = 1.65, pitch = 0.8, duration = 0.2, gap = 0.12 }),
	crescent = table.freeze({ width = 0.9, arc = 2.45, pitch = 0.64, duration = 0.29, gap = 0.02 }),
	jade = table.freeze({ width = 0.58, arc = 2.05, pitch = 0.33, duration = 0.26, gap = 0.06 }),
	ember = table.freeze({ width = 1.06, arc = 1.85, pitch = 1.8, duration = 0.33, gap = 0.045 }),
	specter = table.freeze({ width = 0.55, arc = 1.52, pitch = 1.32, duration = 0.23, gap = 0.075 }),
})

function Styles.new(runtime, projectFloor)
	return setmetatable({ runtime = runtime, projectFloor = projectFloor }, Styles)
end

local function direction(data)
	return if typeof(data.dir) == "Vector3" then CombatVfx.flatDirection(data.dir) else DEFAULT_DIRECTION
end

local function endpoints(data)
	return if typeof(data.from) == "Vector3" then data.from else data.pos,
		if typeof(data.to) == "Vector3" then data.to else data.pos
end

function Styles.ground(self, point)
	return self.projectFloor(point) + UP * 0.16
end

function Styles.sparks(self, point, dir, color, heavy)
	Geometry.sparkSpray(self.runtime, {
		center = point,
		direction = dir,
		color = Geometry.tint(color, 0.52),
		speed = if heavy then 24 else 15,
		width = if heavy then 0.19 else 0.12,
		duration = if heavy then 0.43 else 0.28,
	})
end

function Styles.projectile(self, data, color)
	local from, to = endpoints(data)
	local delta = to - from
	local distance = delta.Magnitude
	if distance < CombatVfx.MinLength then
		return
	end
	local runtime = self.runtime
	local travel = math.clamp(distance / 140, 0.08, 0.3)
	local duration = travel + 0.12
	local axis = delta.Unit
	local direction2, right = Geometry.basis(axis)
	local fan = data.kind == "fan" or data.build == "jade"
	local paired = data.kind == "kunai" and data.build == "shadow"
	local heads = if paired then 2 else 1
	local tails = if fan and runtime.tier.glow then 3 else heads
	local pale = Geometry.tint(color, 0.6)
	runtime:spawn({
		count = heads + tails,
		minimum = heads,
		duration = duration,
		draw = function(part, i, fraction)
			local age = fraction * duration
			local f = math.clamp(age / travel, 0, 1)
			local fade = math.clamp((age - travel) / (duration - travel), 0, 1)
			local position = from:Lerp(to, f)
			if i <= heads then
				local bias = if paired then right * (i == 1 and -0.75 or 0.75) * (0.25 + 0.75 * math.sin(math.pi * f)) else Vector3.zero
				local nose = position + bias + axis * (fan and 0.4 or 0.85)
				local tail = position + bias - axis * (fan and 0.45 or 0.65)
				Geometry.bar(part, tail, nose, if fan then 0.7 else 0.23, 0.18, pale, Geometry.fade(fade, 0.04))
				return
			end
			local lane = i - heads
			local side = if paired then (lane == 1 and -1 or 1)
				elseif lane == 2 then -1 elseif lane == 3 then 1 else 0
			local offset = right * side * (0.18 + math.sin(math.pi * f) * 0.6)
			local tail = from:Lerp(to, math.max(0, f - (if fan then 0.27 else 0.19))) + offset
			local tip = position + offset - direction2 * 0.15
			Geometry.bar(part, tail, tip, if fan then 0.24 else 0.14, 0.12, color, Geometry.fade(fade, 0.25))
		end,
	})
end

function Styles.strike(self, data, color, heavy: boolean)
	local runtime = self.runtime
	local build = data.build
	local style = ATTACKS[build] or ATTACKS.crescent
	local dir = direction(data)
	local reach = math.clamp(tonumber(data.size) or 6, 3, 18)
	local center = data.pos - dir * (reach * 0.38)
	local wide = heavy and 1.22 or 1
	if data.ranged and typeof(data.from) == "Vector3" and typeof(data.to) == "Vector3" then
		self:projectile(data, color)
		center = data.to + UP * 0.5 - dir * 2
		reach = 5.2
	end
	Geometry.sweep(runtime, {
		center = center,
		direction = dir,
		radius = reach * 0.55 * wide,
		arc = style.arc * wide,
		width = style.width * wide,
		pitch = style.pitch * wide,
		gap = style.gap,
		duration = style.duration + (heavy and 0.08 or 0),
		color = color,
		priority = heavy,
	})
	if heavy then
		Geometry.sweep(runtime, {
			center = center - UP * 0.55,
			direction = dir,
			radius = reach * 0.48,
			arc = style.arc * 0.94,
			width = style.width * 0.52,
			pitch = -style.pitch * 0.58,
			gap = 0.05,
			duration = style.duration + 0.13,
			color = Geometry.tint(color, 0.62),
			segments = math.floor(runtime.tier.segments * 0.68),
			core = false,
		})
		Geometry.flare(runtime, {
			center = data.pos,
			direction = dir,
			size = 1.28,
			color = Geometry.tint(color, 0.76),
		})
	elseif build == "specter" or data.kind == "cross" then
		Geometry.sweep(runtime, {
			center = center,
			direction = dir,
			radius = reach * 0.52,
			arc = style.arc * 0.94,
			width = 0.33,
			pitch = -1.6,
			duration = style.duration + 0.08,
			color = Geometry.tint(color, 0.72),
			segments = math.floor(runtime.tier.segments * 0.64),
			core = false,
		})
	elseif build == "shadow" and runtime.tier.glow then
		Geometry.sweep(runtime, {
			center = center + UP * 0.45,
			direction = dir,
			radius = reach * 0.49,
			arc = style.arc,
			width = 0.5,
			pitch = -style.pitch,
			gap = 0.25,
			duration = 0.17,
			color = Tuning.Colors.ink,
			core = false,
		})
	end
	self:sparks(data.pos, dir, color, heavy)
end

function Styles.hit(self, data, color)
	local heavy = data.heavy == true
	local pos = data.pos
	Geometry.flare(self.runtime, {
		center = pos,
		color = Geometry.tint(color, heavy and 0.8 or 0.55),
		size = heavy and 1.34 or 0.62,
		duration = heavy and 0.24 or 0.13,
		priority = heavy,
	})
	if heavy or self.runtime.tier.glow then
		self:sparks(pos, direction(data), color, heavy)
	end
end

function Styles.cast(self, data, color)
	local runtime = self.runtime
	local pos = self:ground(data.pos)
	local ultimate = data.ultimate == true
	local radius = if ultimate then 3.6 else 2
	Geometry.ring(runtime, {
		center = pos,
		radius = radius,
		grow = ultimate and 1.15 or 0.65,
		duration = if ultimate then 0.53 else 0.26,
		width = ultimate and 0.55 or 0.3,
		color = color,
		gap = if data.kind == "shadow" then 0.19 else 0.045,
		priority = ultimate,
	})
	if ultimate then
		Geometry.burstRays(runtime, {
			center = pos + UP * 0.65,
			color = Geometry.tint(color, 0.4),
			radius = 3.25,
			duration = 0.45,
			lift = 3.1,
		})
	elseif data.kind == "ember" then
		self:sparks(pos + UP * 0.35, direction(data), color, false)
	end
end

function Styles.pulse(self, data, color)
	local runtime = self.runtime
	local center = self:ground(data.pos)
	local radius = math.clamp(tonumber(data.radius) or 5, 0.5, 26)
	local crescent = data.kind == "crescent"
	local shadow = data.kind == "shadow"
	local sweepHeight = if crescent then 0.8 else 0.22
	Geometry.ring(runtime, {
		center = center,
		radius = radius * 0.86,
		grow = radius * 0.15,
		rise = sweepHeight,
		width = if crescent then 0.83 else 0.4,
		duration = if crescent then 0.46 else 0.36,
		color = color,
		gap = if shadow then 0.23 else 0.04,
		spin = if shadow then 0.36 else 0,
		priority = crescent or shadow,
	})
	if crescent and runtime.tier.glow then
		Geometry.ring(runtime, {
			center = center + UP * 0.18,
			radius = radius * 0.65,
			grow = radius * 0.14,
			width = 0.36,
			rise = 0.2,
			duration = 0.31,
			color = Geometry.tint(color, 0.7),
			gap = 0.08,
		})
	end
	if shadow or crescent or data.kind == "ember" then
		Geometry.burstRays(runtime, {
			center = center,
			color = Geometry.tint(color, if shadow then 0.2 else 0.5),
			radius = radius * 0.76,
			lift = if shadow then 0.8 else 2,
			duration = 0.37,
		})
	end
end

function Styles.shadowImpact(self, data, color)
	local center = data.pos
	local runtime = self.runtime
	local dir = direction(data)
	local offset = (data.strike or 1) % 2 == 0 and -0.65 or 0.65
	Geometry.sweep(runtime, {
		center = center + UP * 1.7,
		direction = dir,
		radius = 5.4,
		arc = 2.15,
		width = 0.7,
		rotation = offset,
		pitch = 2.05,
		duration = 0.28,
		gap = 0.14,
		color = color,
		priority = true,
	})
	Geometry.sweep(runtime, {
		center = center + UP * 2.35,
		direction = -dir,
		radius = 4.1,
		arc = 1.85,
		width = 0.43,
		rotation = -offset * 0.76,
		pitch = -1.8,
		duration = 0.22,
		gap = 0.16,
		color = Geometry.tint(color, 0.56),
		core = false,
	})
	if data.strike == 1 then
		self:pulse(data, color)
	end
	self:sparks(center + UP * 1.15, dir, color, true)
end

function Styles.specterImpact(self, data, color)
	local center = data.pos
	local dir = direction(data)
	self:strike({
		pos = center,
		dir = dir,
		size = data.size or 15,
		build = "specter",
		kind = "cross",
	}, color, false)
	Geometry.flare(self.runtime, {
		center = center,
		direction = dir,
		size = 1.35,
		duration = 0.2,
		color = Geometry.tint(color, 0.7),
	})
end

function Styles.beam(self, data, color)
	local from, to = endpoints(data)
	local line = to - from
	local length = line.Magnitude
	if length < CombatVfx.MinLength then
		return
	end
	local runtime = self.runtime
	local glow = runtime.tier.glow
	local forward, right = Geometry.basis(line)
	local core = Geometry.tint(color, 0.82)
	local edge = math.min(1.25, length * 0.1)
	runtime:spawn({
		count = if glow then 5 else 3,
		minimum = 3,
		duration = 0.38,
		priority = true,
		draw = function(part, i, t)
			local tip = from:Lerp(to, math.clamp(t * 11 + 0.12, 0, 1))
			local alpha = Geometry.fade(t, 0.06, 1.6)
			local thickness = if i == 1 then 0.42 else 0.18
			if i == 1 then
				Geometry.bar(part, from, tip, thickness * (1 - 0.72 * t), thickness, core, alpha)
			elseif i == 4 or i == 5 then
				local bias = right * (i == 4 and 0.46 or -0.46)
				local height = UP * (0.18 + 0.3 * math.sin(t * math.pi))
				Geometry.bar(part, from + bias + height, tip + bias + height, 0.27, 0.27, color, Geometry.fade(t, 0.37))
			else
				local side = if i == 2 then 1 else -1
				local spread = side * edge * (0.28 + 0.86 * t)
				local bias = right * spread
				Geometry.bar(part, from + bias * 0.4, tip + bias + UP * (0.5 * t), thickness, 0.17, color, Geometry.fade(t, 0.19))
			end
		end,
	})
	Geometry.flare(runtime, { center = from, direction = forward, color = core, size = 1.3, duration = 0.22 })
	self:sparks(to, forward, color, true)
	Geometry.light(runtime, { position = from, color = color, brightness = 2.2, range = 19 })
end

function Styles.pillar(self, data, color)
	local runtime = self.runtime
	local center = self:ground(data.pos)
	local radius = math.clamp(tonumber(data.radius) or CombatVfx.Radius.EmberUltimate, 1, 24)
	local capacity = if runtime.tier.glow then 3 else 2
	local hot = Geometry.tint(color, 0.67)
	runtime:spawn({
		count = capacity,
		minimum = 2,
		duration = 0.72,
		priority = true,
		draw = function(part, i, t)
			local ramp = Geometry.easeOut(math.min(1, t * 5 + 0.12))
			local height = (if i == 1 then 20 elseif i == 2 then 30 else 24) * ramp
			height *= 1 - math.max(0, (t - 0.52) * 0.85)
			local pillarRadius = radius * (if i == 1 then 0.21 elseif i == 2 then 0.39 else 0.57)
			pillarRadius *= 0.72 + 0.34 * Geometry.easeOut(t)
			local alpha = if i == 1 then 0.25 elseif i == 2 then 0.61 else 0.82
			Geometry.disc(part, center + UP * height / 2, pillarRadius, height, if i == 1 then hot else color, Geometry.fade(t, alpha, 1.38))
		end,
	})
	self:pulse({ pos = data.pos, radius = radius, kind = "ember" }, color)
	Geometry.verticalSpiral(runtime, {
		center = center,
		radius = radius * 0.48,
		height = 18,
		duration = 0.55,
		color = Geometry.tint(color, 0.32),
		layers = if runtime.tier.glow then 2 else 1,
		turns = 0.81,
	})
	Geometry.light(runtime, { position = center + UP * 2.4, color = color, brightness = 3.5, range = 23, duration = 0.41 })
end

function Styles.parry(self, data)
	local runtime = self.runtime
	local center = data.pos
	local floor = self:ground(center)
	local color = Tuning.Colors.parry
	Geometry.flare(runtime, { center = center + UP * 0.5, color = color, size = 1.55, duration = 0.22, priority = true })
	Geometry.ring(runtime, {
		center = floor,
		radius = 1.35,
		grow = 3.7,
		width = 0.49,
		duration = 0.3,
		color = color,
		rise = 0.28,
		priority = true,
	})
	Geometry.burstRays(runtime, { center = center, color = color, radius = 3.1, duration = 0.29 })
end

function Styles.barrier(self, data)
	local runtime = self.runtime
	local center = data.pos
	local color = Tuning.Colors.shield
	local sides = if runtime.tier.glow then 8 else 6
	local forward, right = Geometry.basis(direction(data))
	runtime:spawn({
		count = sides,
		minimum = 5,
		duration = 0.28,
		draw = function(part, i, t, total)
			local angle = math.pi * 2 * (i - 1) / total
			local step = math.pi * 2 / total
			local radius = 1.6 + Geometry.easeOut(t) * 1.4
			local a = Geometry.polar(center, forward, right, angle, radius, 0.3 * math.sin(angle))
			local b = Geometry.polar(center, forward, right, angle + step, radius, 0.3 * math.sin(angle + step))
			Geometry.bar(part, a, b, 0.19, 0.47 * (1 - t), color, Geometry.fade(t, 0.13, 1.7))
		end,
	})
	Geometry.flare(runtime, { center = center, color = color, size = 0.62 })
end

function Styles.dash(self, data, color, blink: boolean)
	local dir, right = Geometry.basis(direction(data))
	local center = data.pos
	local runtime = self.runtime
	local afterimages = runtime.tier.afterimages
	local pale = Geometry.tint(color, if blink then 0.6 else 0.31)
	local count = afterimages * 3
	runtime:spawn({
		count = count,
		minimum = 3,
		duration = if blink then 0.4 else 0.27,
		draw = function(part, i, t)
			local lane = (i - 1) % 3 - 1
			local ordinal = math.floor((i - 1) / 3)
			local length = (if blink then 7.4 else 4.2) + ordinal * 0.8
			local offset = -dir * ordinal * 1.45 + right * lane * 0.57 + UP * (1 - math.abs(lane) * 0.58)
			local point = center + offset - dir * (t * 1.7)
			local tail = point - dir * (length * (0.43 + 0.57 * Geometry.easeOut(t)))
			Geometry.bar(part, tail, point, 0.16, 0.24, if lane == 0 then pale else color, Geometry.fade(t, 0.2 + ordinal * 0.12, 1.5))
		end,
	})
	if blink then
		Geometry.flare(runtime, {
			center = center + UP * 0.45,
			direction = dir,
			color = pale,
			size = 1.55,
			duration = 0.24,
		})
	end
end

function Styles.execute(self, data, color)
	local runtime = self.runtime
	local pos = data.pos
	local center = pos + UP * 1.65
	local dir = direction(data)
	for sign = -1, 1, 2 do
		Geometry.sweep(runtime, {
			center = center,
			direction = if sign < 0 then dir else -dir,
			radius = 4.75,
			arc = 2,
			pitch = 2.2 * sign,
			width = 0.95,
			duration = 0.34,
			gap = 0.03,
			color = if sign < 0 then color else Geometry.tint(color, 0.68),
			priority = true,
		})
	end
	Geometry.flare(runtime, { center = center, direction = dir, color = Geometry.tint(color, 0.86), size = 1.95, duration = 0.31 })
	Geometry.burstRays(runtime, {
		center = self:ground(pos),
		color = color,
		radius = 4.9,
		lift = 0.85,
		duration = 0.42,
	})
end

return Styles
