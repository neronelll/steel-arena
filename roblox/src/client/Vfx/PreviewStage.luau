--!nonstrict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builds = require(Shared.Builds)
local Timeline = require(script.Parent.PreviewTimeline)

local Stage = {}
Stage.__index = Stage

local STONE = Color3.fromRGB(57, 62, 76)
local DARK = Color3.fromRGB(35, 38, 48)
local GOLD = Color3.fromRGB(166, 132, 79)
local RED = Color3.fromRGB(81, 41, 47)
local WOOD = Color3.fromRGB(52, 48, 54)

local ANGLES = {
	{ name = "БОЕВАЯ", position = Vector3.new(23, 24, 35), focus = Vector3.new(0, 3, 0), fov = 49 },
	{ name = "СВЕРХУ", position = Vector3.new(15, 42, 24), focus = Vector3.new(0, 0, -2), fov = 51 },
	{ name = "СБОКУ", position = Vector3.new(35, 15, 21), focus = Vector3.new(0, 6, 0), fov = 52 },
}

local function makePart(parent, name, size, cf, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

local function block(parent, name, size, position, color)
	return makePart(parent, name, size, CFrame.new(position), color)
end

local function tileColor(x, z)
	local phase = ((x * 7 + z * 11) % 7) - 3
	return Color3.fromRGB(54 + phase, 59 + phase, 71 + phase)
end

local function stageFloor(parent)
	block(parent, "Стена основания", Vector3.new(51, 0.8, 59), Vector3.new(0, -0.5, -4), DARK)
	for x = -4, 4 do
		for z = -5, 5 do
			local offset = if z % 2 == 0 then 0.36 else -0.32
			block(parent, "Камень", Vector3.new(5.36, 0.1, 5.26),
				Vector3.new(x * 5.54 + offset, -0.05, z * 5.42 - 4), tileColor(x, z))
		end
	end
end

local function lantern(parent, x, z)
	block(parent, "Фонарь", Vector3.new(1.7, 0.4, 1.7), Vector3.new(x, 0.2, z), DARK)
	block(parent, "Опора", Vector3.new(0.65, 2.4, 0.65), Vector3.new(x, 1.35, z), STONE)
	makePart(parent, "Свет", Vector3.new(1.02, 0.84, 1.02), CFrame.new(x, 2.9, z),
		Color3.fromRGB(255, 164, 87), Enum.Material.Neon)
	block(parent, "Крыша", Vector3.new(1.52, 0.25, 1.52), Vector3.new(x, 3.38, z), DARK)
end

local function gate(parent)
	for _, x in {-6.3, 6.3} do
		block(parent, "Стойка тории", Vector3.new(0.92, 7.3, 0.92), Vector3.new(x, 3.65, -22), RED)
		block(parent, "Основание тории", Vector3.new(1.45, 0.6, 1.45), Vector3.new(x, 0.3, -22), DARK)
	end
	block(parent, "Перекладина", Vector3.new(14.5, 0.66, 0.83), Vector3.new(0, 5.38, -22), RED)
	block(parent, "Навершие", Vector3.new(15.7, 0.62, 1.55), Vector3.new(0, 7.25, -22), WOOD)
	block(parent, "Кромка", Vector3.new(15.8, 0.1, 1.59), Vector3.new(0, 7.6, -22), GOLD)
end

local function dummy(parent, name, position, rotation, accent, armed)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	local base = CFrame.new(position.X, 0, position.Z) * CFrame.Angles(0, rotation, 0)
	local cloth = Color3.fromRGB(36, 39, 51)
	local trim = Color3.fromRGB(84, 90, 106)
	local function limb(label, size, offset, color, tilt)
		local frame = base * CFrame.new(offset) * (tilt or CFrame.new())
		return makePart(model, label, size, frame, color)
	end
	limb("Корпус", Vector3.new(1.84, 2.04, 0.96), Vector3.new(0, 2.89, 0), cloth)
	limb("Пояс", Vector3.new(1.96, 0.25, 1.06), Vector3.new(0, 2.17, 0), trim)
	limb("Маска", Vector3.new(1.18, 1.07, 1.06), Vector3.new(0, 4.45, 0), cloth)
	limb("Повязка", Vector3.new(1.24, 0.22, 1.1), Vector3.new(0, 4.51, 0), trim)
	for _, side in {-1, 1} do
		limb("Глаз", Vector3.new(0.24, 0.12, 0.1), Vector3.new(0.27 * side, 4.5, -0.56), accent)
		limb("Нога", Vector3.new(0.68, 1.9, 0.71), Vector3.new(side * 0.54, 1.05, side * 0.3), cloth,
			CFrame.Angles(side * 0.08, 0, side * 0.13))
		limb("Сапог", Vector3.new(0.74, 0.3, 1.05), Vector3.new(side * 0.62, 0.28, side * 0.3 - 0.12), trim)
		limb("Рука", Vector3.new(0.64, 1.93, 0.68), Vector3.new(side * 1.26, 2.89, -0.14), cloth,
			CFrame.Angles(if armed and side == 1 then 0.83 else 0.18, 0, side * 0.22))
		limb("Наплечник", Vector3.new(0.76, 0.34, 0.83), Vector3.new(side * 1.17, 3.73, -0.01), accent)
	end
	if armed then
		local tilt = CFrame.Angles(0.47, 0.14, -0.51)
		limb("Клинок", Vector3.new(0.31, 3.2, 0.17), Vector3.new(1.6, 3.1, -1.73), Color3.fromRGB(156, 162, 181), tilt)
		limb("Гарда", Vector3.new(0.75, 0.2, 0.32), Vector3.new(2.15, 1.84, -2.29), GOLD, tilt)
	end
	return model
end

function Stage.new(viewport, buildId)
	local self = setmetatable({}, Stage)
	local world = Instance.new("WorldModel")
	world.Name = "Стенд"
	world.Parent = viewport
	self.world = world
	self.angle = 1

	local camera = Instance.new("Camera")
	camera.Name = "Камера стенда"
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	self.camera = camera

	local fx = Instance.new("Folder")
	fx.Name = "Эффекты"
	fx.Parent = world
	self.fx = fx

	stageFloor(world)
	gate(world)
	for _, x in {-15, 15} do
		for _, z in {-17, 3, 17} do
			lantern(world, x, z)
		end
		block(world, "Парапет", Vector3.new(1.5, 2.6, 14), Vector3.new(x * 1.28, 1.3, -8), DARK)
		block(world, "Крышка парапета", Vector3.new(1.68, 0.3, 14.2), Vector3.new(x * 1.28, 2.72, -8), STONE)
	end
	self:setCast(buildId)
	self:look(false)
	return self
end

function Stage.setCast(self, buildId)
	if self.actor then
		self.actor:Destroy()
		self.firstTarget:Destroy()
		self.secondTarget:Destroy()
	end
	local color = Builds.get(buildId).color
	local muted = Color3.fromRGB(196, 128, 112)
	self.actor = dummy(self.world, "Боец", Timeline.Origin, 0, color, true)
	self.firstTarget = dummy(self.world, "Цель", Timeline.Target, math.pi, muted, false)
	self.secondTarget = dummy(self.world, "Вторая цель", Timeline.RightTarget, math.pi * 0.9, muted, false)
end

function Stage.look(self, nextAngle: boolean)
	if nextAngle then
		self.angle = self.angle % #ANGLES + 1
	end
	local view = ANGLES[self.angle]
	self.camera.CFrame = CFrame.lookAt(view.position, view.focus)
	self.camera.FieldOfView = view.fov
	return view.name
end

function Stage.destroy(self)
	self.world:Destroy()
	self.camera:Destroy()
end

return Stage
