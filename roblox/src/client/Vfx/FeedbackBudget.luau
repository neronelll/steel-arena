--!strict
-- Separate token buckets for transient native instances that the mesh pool cannot reuse.
local FeedbackBudget = {}
FeedbackBudget.__index = FeedbackBudget

type Channel = {
	rate: number,
	burst: number,
	remaining: number,
	clock: number,
}

type State = { channels: {[string]: Channel}, recent: {[string]: number} }
export type Budget = typeof(setmetatable({} :: State, FeedbackBudget))

local function channel(rate: number, burst: number): Channel
	return { rate = rate, burst = burst, remaining = burst, clock = 0 }
end

function FeedbackBudget.new(): Budget
	return setmetatable({
		channels = {
			particles = channel(26, 13),
			text = channel(16, 8),
			audio = channel(32, 12),
		},
		recent = {},
	}, FeedbackBudget)
end

function FeedbackBudget.take(self: Budget, name: string, now: number): boolean
	local entry = self.channels[name]
	if not entry then
		return false
	end
	local elapsed = math.max(now - entry.clock, 0)
	entry.clock = now
	entry.remaining = math.min(entry.burst, entry.remaining + elapsed * entry.rate)
	if entry.remaining < 1 then
		return false
	end
	entry.remaining -= 1
	return true
end

function FeedbackBudget.once(self: Budget, name: string, window: number, now: number): boolean
	local last = self.recent[name]
	if last and now - last < window then
		return false
	end
	self.recent[name] = now
	return true
end

return FeedbackBudget
