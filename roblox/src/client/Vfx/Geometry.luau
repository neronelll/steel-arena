--!nonstrict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatVfx = require(Shared.CombatVfx)

local Geometry = {}
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local MIN_SIZE = 0.05

function Geometry.easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end

function Geometry.fade(t: number, start: number, power: number?): number
	return start + (1 - start) * t ^ (power or 1)
end

function Geometry.basis(direction: Vector3): (Vector3, Vector3)
	local forward = CombatVfx.flatDirection(direction)
	return forward, forward:Cross(UP)
end

function Geometry.polar(center, forward, right, angle, radius, height: number?)
	return center + (forward * math.cos(angle) + right * math.sin(angle)) * radius + UP * (height or 0)
end

function Geometry.tint(color: Color3, blend: number): Color3
	return color:Lerp(WHITE, blend)
end

function Geometry.bar(part: Part, first: Vector3, last: Vector3, width: number, height: number, color: Color3, alpha: number)
	local delta = last - first
	local length = delta.Magnitude
	if length < MIN_SIZE then
		part.Transparency = 1
		return
	end
	local axis = delta / length
	local up = if math.abs(axis:Dot(UP)) > 0.97 then Vector3.xAxis else UP
	local mid = (first + last) * 0.5
	part.Shape = Enum.PartType.Block
	part.Color = color
	part.Size = Vector3.new(math.max(MIN_SIZE, width), math.max(MIN_SIZE, height), length)
	part.CFrame = CFrame.lookAt(mid, mid + axis, up)
	part.Transparency = math.clamp(alpha, 0, 1)
end

function Geometry.disc(part: Part, position: Vector3, radius: number, thickness: number, color: Color3, alpha: number)
	local diameter = math.max(MIN_SIZE, radius * 2)
	part.Shape = Enum.PartType.Cylinder
	part.Color = color
	part.CFrame = CFrame.fromMatrix(position, UP, Vector3.zAxis)
	part.Size = Vector3.new(math.max(MIN_SIZE, thickness), diameter, diameter)
	part.Transparency = math.clamp(alpha, 0, 1)
end

function Geometry.box(part: Part, cf: CFrame, size: Vector3, color: Color3, alpha: number)
	part.Shape = Enum.PartType.Block
	part.CFrame = cf
	part.Size = size
	part.Color = color
	part.Transparency = math.clamp(alpha, 0, 1)
end

function Geometry.ring(runtime, options)
	local center = options.center
	local radius = options.radius
	local thickness = options.width or 0.35
	local color = options.color
	local grow = options.grow or 0
	local startAlpha = options.alpha or 0.16
	local y = options.height or 0
	local count = options.segments or runtime.tier.segments
	local rise = options.rise or 0
	local forward, right = Geometry.basis(options.direction or Vector3.zAxis)
	runtime:spawn({
		count = count,
		minimum = math.min(count, 7),
		duration = options.duration or 0.4,
		priority = options.priority,
		draw = function(part, index, t, total)
			local f = Geometry.easeOut(t)
			local currentRadius = math.max(0.1, radius + grow * f)
			local phase = options.spin and t * options.spin or 0
			local angle = TAU * (index - 1) / total + phase
			local stride = TAU / total
			local gap = options.gap or 0
			local start = Geometry.polar(center, forward, right, angle + gap * stride, currentRadius, y + rise * f)
			local finish = Geometry.polar(center, forward, right, angle + stride * (1 - gap), currentRadius, y + rise * f)
			Geometry.bar(part, start, finish, thickness * (1 - 0.65 * t), 0.12, color, Geometry.fade(t, startAlpha, 2))
		end,
	})
end

function Geometry.sweep(runtime, options)
	local forward, right = Geometry.basis(options.direction)
	local center = options.center
	local radius = options.radius
	local halfAngle = options.arc * 0.5
	local pitch = options.pitch or 0
	local duration = options.duration or 0.24
	local color = options.color
	local rotation = options.rotation or 0
	local colorCore = Geometry.tint(color, 0.64)
	local core = runtime.tier.glow and options.core ~= false
	local layers = if core then 2 else 1
	local slices = options.segments or runtime.tier.segments
	local function point(a, r)
		return Geometry.polar(center, forward, right, a, r, math.sin(a - rotation) * pitch)
	end

	runtime:spawn({
		count = slices * layers,
		multiple = layers,
		minimum = math.min(slices, 7) * layers,
		duration = duration,
		priority = options.priority,
		draw = function(part, index, t, total)
			local onCore = core and index % 2 == 0
			local cell = math.ceil(index / layers)
			local sliceCount = math.ceil(total / layers)
			local alpha = (cell - 1) / sliceCount
			local a = rotation - halfAngle + 2 * halfAngle * alpha
			local stride = (2 * halfAngle) / sliceCount
			local taper = 0.36 + 0.64 * math.sin(math.pi * (alpha + 0.5 / sliceCount))
			local rollout = Geometry.easeOut(t)
			local r = radius * (0.82 + 0.28 * rollout) * (0.88 + 0.12 * taper)
			local gap = options.gap or 0.01
			local first = point(a + stride * gap, r)
			local finish = point(a + stride * (1 - gap), r)
			local width = (options.width or 0.85) * taper * (1 - 0.66 * t)
			local height = (options.height or 0.19) * taper
			if onCore then
				local lift = UP * (height * 0.28)
				Geometry.bar(part, first + lift, finish + lift, width * 0.45, height * 0.62, colorCore, Geometry.fade(t, 0.03, 1.65))
			else
				Geometry.bar(part, first, finish, width, height, color, Geometry.fade(t, 0.18, 1.4))
			end
		end,
	})
end

function Geometry.sparkSpray(runtime, options)
	local random = runtime:nextRandom()
	local count = options.count or runtime.tier.sparks
	local speed = options.speed or 19
	local center, color = options.center, options.color
	local forward, right = Geometry.basis(options.direction or Vector3.zAxis)
	local vectors = table.create(count)
	local lengths = table.create(count)
	for i = 1, count do
		vectors[i] = forward * random:NextNumber(0.1, 1) * speed
			+ right * random:NextNumber(-0.88, 0.88) * speed
			+ UP * random:NextNumber(0.18, 0.78) * speed
		lengths[i] = random:NextNumber(0.35, 1)
	end
	local lifetime = options.duration or 0.38
	local gravity = options.gravity or 22
	local width = options.width or 0.12
	runtime:spawn({
		count = count,
		minimum = 1,
		duration = lifetime,
		draw = function(part, i, t)
			local seconds = t * lifetime
			local speedVector = vectors[i]
			local point = center + speedVector * seconds - UP * (gravity * seconds ^ 2)
			local direction = speedVector - UP * (2 * gravity * seconds)
			local tail = point - direction.Unit * math.max(0.08, lengths[i] * (1 - t))
			Geometry.bar(part, tail, point, width * (1 - t), width * (1 - t), color, Geometry.fade(t, 0.06, 1.8))
		end,
	})
end

function Geometry.burstRays(runtime, options)
	local count = options.count or runtime.tier.sparks
	local center, color = options.center, options.color
	local forward, right = Geometry.basis(options.direction or Vector3.zAxis)
	local random = runtime:nextRandom()
	local phases = table.create(count)
	local sizes = table.create(count)
	for i = 1, count do
		phases[i] = TAU * (i - 1) / count + random:NextNumber(-0.15, 0.15)
		sizes[i] = random:NextNumber(0.55, 1)
	end

	runtime:spawn({
		count = count,
		minimum = math.min(count, 3),
		duration = options.duration or 0.32,
		draw = function(part, i, t)
			local phase = phases[i]
			local r = (options.radius or 4) * sizes[i] * (0.12 + Geometry.easeOut(t))
			local y = (options.lift or 1) * t
			local front = Geometry.polar(center, forward, right, phase, r + sizes[i] * (1 - t) * 1.45, y)
			local back = Geometry.polar(center, forward, right, phase, r, y * 0.68)
			Geometry.bar(part, back, front, 0.13, 0.14, color, Geometry.fade(t, 0.08, 1.6))
		end,
	})
end

function Geometry.light(runtime, options)
	if not runtime.tier.lighting then
		return
	end
	local light
	runtime:spawn({
		count = 1,
		duration = options.duration or 0.26,
		draw = function(part, _, t)
			if not light then
				part.Transparency = 1
				part.CFrame = CFrame.new(options.position)
				light = Instance.new("PointLight")
				light.Color = options.color
				light.Range = options.range or 14
				light.Shadows = false
				light.Parent = part
			end
			light.Brightness = (options.brightness or 1.6) * (1 - t) ^ 2
		end,
	})
end

function Geometry.flare(runtime, options)
	local center, color = options.center, options.color
	local forward, right = Geometry.basis(options.direction or Vector3.zAxis)
	local size = options.size or 1
	runtime:spawn({
		count = 3,
		duration = options.duration or 0.18,
		minimum = 1,
		priority = options.priority,
		draw = function(part, i, t)
			local axis = if i == 1 then UP elseif i == 2 then right else forward
			local reach = size * (0.35 + Geometry.easeOut(t))
			Geometry.bar(part, center - axis * reach, center + axis * reach,
				0.2 * (1 - t), 0.19 * (1 - t), color, Geometry.fade(t, 0.03, 1.4))
		end,
	})
end

function Geometry.verticalSpiral(runtime, options)
	local center, color = options.center, options.color
	local forward, right = Geometry.basis(Vector3.zAxis)
	local height = options.height or 12
	local radius = options.radius or 3
	local turns = options.turns or 1.1
	local layers = options.layers or 1
	local duration = options.duration or 0.6
	runtime:spawn({
		count = runtime.tier.segments * layers,
		multiple = layers,
		minimum = 6,
		duration = duration,
		draw = function(part, i, t, total)
			local layer = (i - 1) % layers
			local segment = math.floor((i - 1) / layers)
			local perLayer = math.ceil(total / layers)
			local at = (segment / perLayer) * turns * TAU + layer * math.pi + t * 1.8
			local nextAt = at + TAU * turns / perLayer
			local r = radius * (0.76 + 0.36 * Geometry.easeOut(t))
			local y = height * segment / perLayer * (0.68 + 0.4 * t)
			local a = Geometry.polar(center, forward, right, at, r, y)
			local b = Geometry.polar(center, forward, right, nextAt, r, y + height / perLayer)
			Geometry.bar(part, a, b, 0.28 * (1 - t), 0.24 * (1 - t), color, Geometry.fade(t, 0.16, 1.5))
		end,
	})
end

return Geometry
