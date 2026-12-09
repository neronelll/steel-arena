-- Minimal deterministic Roblox adapters for VfxChecks. No rendering.
local Vector3 = {}
local vectorMethods = {}
local vectorMeta = { _type = "Vector3" }

function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, vectorMeta)
end

function vectorMeta.__index(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
	elseif key == "Unit" then
		local length = self.Magnitude
		if length == 0 then
			return Vector3.zero
		end
		return self / length
	end
	return vectorMethods[key]
end

function vectorMeta.__add(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end

function vectorMeta.__sub(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end

function vectorMeta.__unm(v)
	return Vector3.new(-v.X, -v.Y, -v.Z)
end

function vectorMeta.__mul(a, b)
	if type(a) == "number" then
		return Vector3.new(a * b.X, a * b.Y, a * b.Z)
	end
	return Vector3.new(a.X * b, a.Y * b, a.Z * b)
end

function vectorMeta.__div(a, b)
	return Vector3.new(a.X / b, a.Y / b, a.Z / b)
end

function vectorMethods.Dot(a, b)
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end

function vectorMethods.Cross(a, b)
	return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
end

function vectorMethods.Lerp(a, b, t)
	return a + (b - a) * t
end

Vector3.zero = Vector3.new()
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)

local Color3 = {}
local colorMeta = { _type = "Color3" }

function Color3.new(r, g, b)
	return setmetatable({ R = r, G = g, B = b }, colorMeta)
end

function Color3.fromRGB(r, g, b)
	return Color3.new(r / 255, g / 255, b / 255)
end

function colorMeta.__index(self, key)
	if key == "Lerp" then
		return function(a, b, t)
			return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
		end
	end
	return nil
end

local CFrame = {}
local frameMeta = { _type = "CFrame" }

function CFrame.new(position)
	return setmetatable({ Position = position or Vector3.zero }, frameMeta)
end

function CFrame.lookAt(position, target, up)
	local frame = CFrame.new(position)
	frame.LookVector = (target - position).Unit
	frame.UpVector = up
	assert((target - position).Magnitude > 0, "Degenerate lookAt")
	return frame
end

function CFrame.fromMatrix(position, xAxis, yAxis)
	assert(xAxis:Cross(yAxis).Magnitude > 0, "Degenerate matrix basis")
	return CFrame.new(position)
end

function CFrame.Angles(_, yaw, _)
	return setmetatable({ Yaw = yaw, Position = Vector3.zero }, frameMeta)
end

function frameMeta.__mul(cf, vector)
	local c, s = math.cos(cf.Yaw), math.sin(cf.Yaw)
	return Vector3.new(c * vector.X + s * vector.Z, vector.Y, -s * vector.X + c * vector.Z)
end

local function enum()
	return setmetatable({}, { __index = function(_, key) return key end })
end

local Enum = setmetatable({}, { __index = enum })

local Random = {}
local randomMethods = {}
local randomMeta = { __index = randomMethods }

function Random.new(seed)
	return setmetatable({ state = seed or 1 }, randomMeta)
end

function randomMethods.NextNumber(self, lo, hi)
	self.state = (self.state * 48271) % 2147483647
	return lo + (hi - lo) * (self.state / 2147483647)
end

local Instance = {}
local instance = { _type = "Instance" }
local methods = {}
instance.__index = methods

function Instance.new(class)
	return setmetatable({ ClassName = class, attributes = {}, children = {}, destroyed = false }, instance)
end

function methods.Destroy(self)
	assert(not self.destroyed, "double destroy")
	self.destroyed = true
	self.Parent = nil
end

function methods.ClearAllChildren(self)
	table.clear(self.children)
end

function methods.IsA(self, class)
	return self.ClassName == class or (class == "BasePart" and self.ClassName == "Part")
end

function methods.FindFirstChild(self, id)
	return self.children[id]
end

function methods.GetAttribute(self, attribute)
	return self.attributes[attribute]
end

function methods.SetAttribute(self, attribute, value)
	self.attributes[attribute] = value
end

local typeof = function(value)
	if type(value) == "table" then
		local meta = getmetatable(value)
		if meta and meta._type then
			return meta._type
		end
	end
	return type(value)
end

local workspaceMock = { serverTime = 500 }
function workspaceMock:GetServerTimeNow()
	return self.serverTime
end
function workspaceMock:FindFirstChild()
	return nil
end

local services = {
	Workspace = workspaceMock,
	ReplicatedStorage = {
		WaitForChild = function() return {} end,
	},
	RunService = {
		Heartbeat = {
			Connect = function()
				return { Disconnect = function() end }
			end,
		},
	},
}

local game = {}
function game:GetService(name)
	assert(services[name], "Unknown test service: " .. name)
	return services[name]
end
