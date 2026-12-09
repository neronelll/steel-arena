--!nonstrict
-- One scheduler owns effect lifetimes and priority budgets for each scene.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared.VfxTuning)
local Pool = require(script.Parent.Pool)

local Runtime = {}
Runtime.__index = Runtime

local LIMITS = {
	maxGroups = 128,
	maxWarningGroups = 24,
	minWarningPieces = 4,
	maxLifetime = 6,
}

local function removeSwap(list, index)
	local removed = list[index]
	local tail = table.remove(list)
	if index <= #list then
		list[index] = tail
	end
	return removed
end

function Runtime.new(parent: Instance, quality: number?, manuallyStepped: boolean?)
	local self = setmetatable({}, Runtime)
	self.pool = Pool.new(parent, Tuning.MaxPartsInPool)
	self.groups = {}
	self.warnings = {}
	self.live = 0
	self.liveWarnings = 0
	self.dropped = 0
	self.completed = 0
	self.nextSequence = 0
	self.age = 0
	self.tier = Tuning.tier(quality)
	self.connection = nil
	self.random = Random.new()
	self.disposed = false
	self.manuallyStepped = manuallyStepped == true
	return self
end

function Runtime.nextRandom(self)
	return self.random
end

function Runtime.setSeed(self, seed: number)
	self.random = Random.new(seed)
end

function Runtime.stats(self)
	return {
		parts = self.live,
		warningParts = self.liveWarnings,
		groups = #self.groups + #self.warnings,
		idle = #self.pool.idle,
		created = self.pool.created,
		reused = self.pool.reused,
		dropped = self.dropped,
		completed = self.completed,
	}
end

function Runtime.remove(self, list, index)
	local group = removeSwap(list, index)
	for _, part in group.parts do
		self.pool:release(part)
	end
	if group.warning then
		self.liveWarnings -= #group.parts
	else
		self.live -= #group.parts
	end
end

function Runtime.makeRoomFor(self, count)
	while self.live + count > self.tier.parts do
		local oldestIndex, oldestOrder
		for i, group in self.groups do
			if not oldestOrder or group.sequence < oldestOrder then
				oldestIndex = i
				oldestOrder = group.sequence
			end
		end
		if not oldestIndex then
			break
		end
		self:remove(self.groups, oldestIndex)
	end
end

function Runtime.setQuality(self, quality)
	self.tier = Tuning.tier(quality)
	self:makeRoomFor(0)
	self.pool:trim(math.min(Tuning.MaxPartsInPool, self.tier.parts + self.tier.warnings))
	-- Existing warnings keep their shape until impact. Only new warnings use the new cap.
end

function Runtime.sleepIfIdle(self)
	if #self.groups == 0 and #self.warnings == 0 and self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
end

function Runtime.updateGroup(self, group, fraction)
	for index, part in group.parts do
		group.draw(part, index, fraction, #group.parts)
	end
end

function Runtime.advance(self, dt)
	self.age += math.max(0, dt)
	for _, list in {self.warnings, self.groups} do
		local index = 1
		while index <= #list do
			local group = list[index]
			local elapsed = self.age - group.started
			if elapsed >= group.duration or (group.valid and not group.valid()) then
				self:remove(list, index)
				self.completed += 1
			else
				self:updateGroup(group, elapsed / group.duration)
				index += 1
			end
		end
	end
	self:sleepIfIdle()
end

function Runtime.wake(self)
	if not self.connection and not self.manuallyStepped then
		self.connection = RunService.Heartbeat:Connect(function(dt)
			self:advance(dt)
		end)
	end
end

-- draw writes a complete part state on every frame. Each group is admitted as a
-- unit, so throttling a ring or outline cannot leave half of its shape missing.
function Runtime.spawn(self, descriptor)
	if self.disposed then
		return false
	end
	local warning = descriptor.warning == true
	local list = if warning then self.warnings else self.groups
	local maxGroups = if warning then LIMITS.maxWarningGroups else LIMITS.maxGroups
	local remaining = if warning then self.tier.warnings - self.liveWarnings else self.tier.parts - self.live
	local requested = math.max(0, math.floor(descriptor.count))
	local minimum = descriptor.minimum or requested
	if warning then
		minimum = math.min(minimum, LIMITS.minWarningPieces)
	elseif descriptor.priority and requested > remaining then
		self:makeRoomFor(math.min(requested, self.tier.parts))
		remaining = self.tier.parts - self.live
	end
	local step = descriptor.multiple or 1
	local count = math.floor(math.min(requested, remaining) / step) * step
	if count < minimum or count < 1 or #list >= maxGroups then
		self.dropped += 1
		return false
	end
	self.nextSequence += 1
	local group = {
		parts = table.create(count),
		started = self.age,
		duration = math.clamp(descriptor.duration, 0.02, LIMITS.maxLifetime),
		warning = warning,
		draw = descriptor.draw,
		valid = descriptor.valid,
		sequence = self.nextSequence,
	}
	for i = 1, count do
		local part = self.pool:acquire()
		if not part then
			for _, allocated in group.parts do
				self.pool:release(allocated)
			end
			return false
		end
		group.parts[i] = part
	end
	self:updateGroup(group, 0)
	for _, part in group.parts do
		self.pool:show(part)
	end
	table.insert(list, group)
	if warning then
		self.liveWarnings += count
	else
		self.live += count
	end
	self:wake()
	return true
end

function Runtime.clearWarnings(self)
	for i = #self.warnings, 1, -1 do
		self:remove(self.warnings, i)
	end
	self:sleepIfIdle()
end

function Runtime.clear(self)
	self:clearWarnings()
	for i = #self.groups, 1, -1 do
		self:remove(self.groups, i)
	end
	self:sleepIfIdle()
end

function Runtime.destroy(self)
	self:clear()
	self.disposed = true
	self.pool:destroy()
end

return Runtime
