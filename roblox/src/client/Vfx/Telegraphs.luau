--!nonstrict
-- Ground warnings use absolute server timestamps so network delay shortens
-- the presentation instead of moving the apparent impact into the future.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatVfx = require(Shared.CombatVfx)
local Tuning = require(Shared.VfxTuning)
local Geometry = require(script.Parent.Geometry)

local Telegraphs = {}
Telegraphs.__index = Telegraphs

local UP = Vector3.yAxis
local TAU = 2 * math.pi
local HEIGHT = 0.17

function Telegraphs.new(runtime, getLocalCharacter, project)
	local self = setmetatable({}, Telegraphs)
	self.runtime = runtime
	self.getLocalCharacter = getLocalCharacter
	self.project = project
	return self
end

function Telegraphs.projectArena(point: Vector3): Vector3
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then
		return point
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {arena}
	params.RespectCanCollide = true
	local ray = Workspace:Raycast(point + UP * 0.7, -UP * 45, params)
	return if ray then ray.Position else point - UP * 2
end

local function vector(value)
	return typeof(value) == "Vector3" and value.Magnitude < 5000
end

local function number(value, lower, upper)
	return type(value) == "number" and value >= lower and value <= upper
end

local function validate(data)
	if type(data) ~= "table" or not vector(data.pos) then
		return false
	end
	if not number(data.duration, 0.015, Tuning.WarningMaxTime) or type(data.impactAt) ~= "number" then
		return false
	end
	if data.shape == "circle" then
		return number(data.radius, 0.2, 60)
	elseif data.shape == "line" then
		return vector(data.to) and number(data.halfWidth, 0.1, 20)
	elseif data.shape == "sector" then
		return vector(data.dir) and number(data.angle, 0.05, TAU) and number(data.radius, 0.25, 45)
	end
	return false
end

local function getCenter(data)
	if data.follow and data.model then
		local root = data.model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root.Position
		end
	end
	return data.pos
end

local function circlePoint(center, i, count, radius)
	local theta = TAU * (i - 1) / count
	return center + Vector3.new(math.cos(theta) * radius, 0, math.sin(theta) * radius)
end

local function staticCircle(data, segments, project)
	local points = table.create(segments + 1)
	-- A low-detail outline stays outside the damaging circle even between vertices.
	local radius = data.radius / math.cos(math.pi / segments)
	for i = 1, segments do
		points[i] = project(circlePoint(data.pos, i, segments, radius)) + UP * HEIGHT
	end
	points[segments + 1] = points[1]
	return points
end

local function linePoints(data, project)
	local delta = CombatVfx.flat(data.to - data.pos)
	if delta.Magnitude < CombatVfx.MinLength then
		return nil
	end
	local side = (delta.Unit:Cross(UP)) * data.halfWidth
	return {
		project(data.pos - side) + UP * HEIGHT,
		project(data.pos + side) + UP * HEIGHT,
		project(data.to + side) + UP * HEIGHT,
		project(data.to - side) + UP * HEIGHT,
	}
end

local function stroke(progress)
	local ease = progress * progress
	return 0.26 + ease * 0.42, 0.27 - ease * 0.19
end

local function drawCircle(part, index, t, points, color, progress)
	local width, alpha = stroke(progress(t))
	Geometry.bar(part, points[index], points[index + 1], width, 0.13, color, alpha)
end

local function drawLine(part, index, t, points, color, progress)
	local width, alpha = stroke(progress(t))
	local count = #points
	Geometry.bar(part, points[index], points[index % count + 1], width, 0.14, color, alpha)
end

local function drawSector(part, index, t, total, center, data, color, progress)
	local width, alpha = stroke(progress(t))
	local forward, right = Geometry.basis(data.dir)
	local half = data.angle / 2
	local slices = math.max(1, total - 2)
	local step = data.angle / slices
	local a, b
	if index == 1 then
		a, b = center, Geometry.polar(center, forward, right, -half, data.radius)
	elseif index == total then
		a, b = Geometry.polar(center, forward, right, half, data.radius), center
	else
		local angle = -half + (index - 2) * step
		a = Geometry.polar(center, forward, right, angle, data.radius)
		b = Geometry.polar(center, forward, right, angle + step, data.radius)
	end
	Geometry.bar(part, a, b, width, 0.13, color, alpha)
end

function Telegraphs.show(self, data, now: number?)
	if not validate(data) then
		return false
	end
	local serverTime = now or Workspace:GetServerTimeNow()
	local remaining = data.impactAt - serverTime
	if not number(remaining, 0.02, Tuning.WarningMaxTime) then
		return false
	end
	local model = data.model
	if model ~= nil and (typeof(model) ~= "Instance" or not model:IsA("Model")) then
		return false
	end
	local ally = model ~= nil and model == self.getLocalCharacter()
	local color = if ally then Tuning.Colors.friendly else Tuning.Colors.danger
	local function progress(t)
		return CombatVfx.warningProgress(data.impactAt, data.duration, serverTime + remaining * t)
	end
	local function valid()
		return not model or (model.Parent ~= nil and model:GetAttribute("Alive") ~= false)
	end
	local segments = math.clamp(self.runtime.tier.segments, 8, 16)
	local draw, count
	if data.shape == "circle" then
		local points
		count = segments
		draw = function(part, i, t, total)
			if not points then
				points = staticCircle(data, total, self.project)
			end
			drawCircle(part, i, t, points, color, progress)
		end
	elseif data.shape == "line" then
		local points = linePoints(data, self.project)
		if not points then
			return false
		end
		count = 4
		draw = function(part, i, t)
			drawLine(part, i, t, points, color, progress)
		end
	else
		local center = self.project(getCenter(data)) + UP * HEIGHT
		local trackedCenter = getCenter(data)
		local updatedAt = -1
		count = math.max(4, math.floor(segments * 0.67))
		draw = function(part, i, t, total)
			if data.follow and updatedAt ~= t then
				local position = getCenter(data)
				if (position - trackedCenter).Magnitude >= 0.35 then
					center = self.project(position) + UP * HEIGHT
					trackedCenter = position
				end
				updatedAt = t
			end
			drawSector(part, i, t, total, center, data, color, progress)
		end
	end
	return self.runtime:spawn({
		count = count,
		minimum = 4,
		duration = remaining,
		warning = true,
		valid = valid,
		draw = draw,
	})
end

return Telegraphs
