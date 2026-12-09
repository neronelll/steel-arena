--!strict
local Pool = {}
Pool.__index = Pool

type State = {
	parent: Instance,
	limit: number,
	idle: {Part},
	active: {[Part]: boolean},
	disposed: boolean,
	created: number,
	reused: number,
}

export type Pool = typeof(setmetatable({} :: State, Pool))

function Pool.new(parent: Instance, limit: number): Pool
	return setmetatable({
		parent = parent,
		limit = limit,
		idle = {},
		active = {},
		disposed = false,
		created = 0,
		reused = 0,
	}, Pool)
end

local function createPart(): Part
	local part = Instance.new("Part")
	part.Name = "CombatVfx"
	part.Size = Vector3.one
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = 1
	return part
end

function Pool.acquire(self: Pool): Part?
	if self.disposed then
		return nil
	end
	local part = table.remove(self.idle)
	if part then
		self.reused += 1
	else
		part = createPart()
		self.created += 1
	end
	self.active[part] = true
	return part
end

function Pool.show(self: Pool, part: Part)
	if self.active[part] and not part.Parent then
		part.Parent = self.parent
	end
end

function Pool.release(self: Pool, part: Part)
	if not self.active[part] then
		return
	end
	self.active[part] = nil
	part.Parent = nil
	if self.disposed or #self.idle >= self.limit then
		part:Destroy()
		return
	end
	part.Transparency = 1
	part.Shape = Enum.PartType.Block
	part.Material = Enum.Material.Neon
	part:ClearAllChildren()
	table.insert(self.idle, part)
end

function Pool.trim(self: Pool, limit: number)
	self.limit = limit
	while #self.idle > limit do
		local part = table.remove(self.idle)
		if part then
			part:Destroy()
		end
	end
end

function Pool.destroy(self: Pool)
	self.disposed = true
	for part in self.active do
		part:Destroy()
	end
	for _, part in self.idle do
		part:Destroy()
	end
	table.clear(self.active)
	table.clear(self.idle)
end

return Pool
