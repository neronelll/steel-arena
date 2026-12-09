local CombatVfx = modules.CombatVfx
local Tuning = modules.VfxTuning
local Settings = modules.Settings
local Pool = modules.Pool
local Runtime = modules.Runtime
local Telegraphs = modules.Telegraphs
local Styles = modules.Styles
local Timeline = modules.PreviewTimeline
local Builds = modules.Builds
local FeedbackBudget = modules.FeedbackBudget

local function near(a, b)
	return math.abs(a - b) < 0.0001
end

local function ground(point)
	return Vector3.new(point.X, 0, point.Z)
end

local function frame(draw)
	draw.Transparency = 0.2
end

local function newRuntime(quality)
	return Runtime.new(Instance.new("Folder"), quality, true)
end

local function assertPart(part)
	assert(part.Parent, "Every active Part is shown")
	assert(part.Transparency >= 0 and part.Transparency <= 1, "Invalid transparency")
	if part.Size then
		assert(part.Size.X > 0 and part.Size.Y > 0 and part.Size.Z > 0, "Invalid Roblox Part size")
	end
	if part.CFrame then
		local pos = part.CFrame.Position
		assert(pos.Magnitude == pos.Magnitude and pos.Magnitude < 5000, "Invalid point")
	end
end

local function validateFrame(runtime)
	local stats = runtime:stats()
	assert(stats.parts <= runtime.tier.parts)
	assert(stats.warningParts <= runtime.tier.warnings)
	local parts = 0
	for part in runtime.pool.active do
		parts += 1
		assertPart(part)
	end
	assert(parts == stats.parts + stats.warningParts)
end

assert(Tuning.quality(nil) == 2)
assert(Tuning.quality(-10) == 1)
assert(Tuning.quality(1.7) == 2)
assert(Tuning.quality(10) == 3)
assert(Tuning.quality(0 / 0) == 2)
local oldSettings = Settings.normalized({ volume = 0.5, hitNumbers = false, showRadar = false })
assert(oldSettings.vfxQuality == 2 and oldSettings.flash == 1)
assert(oldSettings.hitNumbers == false and oldSettings.showRadar == false and near(oldSettings.volume, 0.5))
local savedSettings = Settings.normalized({ vfxQuality = 9, flash = -1 })
assert(savedSettings.vfxQuality == 3 and savedSettings.flash == 0)
assert(Settings.normalized({ flash = 0 / 0 }).flash == 1)
assert(Settings.step("vfxQuality", 2, -1) == 1)
assert(Settings.step("vfxQuality", 3, 1) == 3)

local from, to = Vector3.new(5, 3, 5), Vector3.new(5, 3, -15)
assert(CombatVfx.lineContains(from, to, Vector3.new(7.8, 3, -1), 2.8))
assert(not CombatVfx.lineContains(from, to, Vector3.new(7.9, 3, -1), 2.8))
assert(not CombatVfx.lineContains(from, to, Vector3.new(5, 3, -16), 2.8), "beam must stop where it was clipped")
assert(not CombatVfx.lineContains(from, from, from, 2.8))
local angles = CombatVfx.specterDirection(-Vector3.zAxis, 1)
assert(angles.X > 0 and near(angles.Magnitude, 1))
assert(CombatVfx.crescentRadius(1) < CombatVfx.crescentRadius(3))
assert(near(CombatVfx.warningProgress(10, 0.5, 9.75), 0.5))
assert(CombatVfx.warningProgress(10, 0.5, 11) == 1)
assert(CombatVfx.warningProgress(10, 0.5, 9) == 0)

local budget = FeedbackBudget.new()
for _ = 1, 8 do
	assert(budget:take("text", 10))
end
assert(not budget:take("text", 10))
assert(budget:take("text", 10.1))
assert(not budget:take("missing", 10.1))
assert(budget:once("flash", 0.075, 12))
assert(not budget:once("flash", 0.075, 12.02))
assert(budget:once("flash", 0.075, 12.1))

local parent = Instance.new("Folder")
local pool = Pool.new(parent, 1)
local first, second = pool:acquire(), pool:acquire()
pool:show(first)
assert(first.Parent == parent)
pool:release(first)
pool:release(first)
pool:release(second)
assert(not first.destroyed and second.destroyed)
assert(pool:acquire() == first and pool.reused == 1)
pool:destroy()
assert(first.destroyed and pool:acquire() == nil)

local runtime = newRuntime(1)
local tier = runtime.tier
assert(runtime:spawn({ count = tier.parts, duration = 1, draw = frame }))
assert(not runtime:spawn({ count = 8, duration = 1, draw = frame }))
assert(runtime:spawn({ count = 4, duration = 0.5, warning = true, draw = frame }))
assert(runtime:spawn({ count = 8, duration = 1, priority = true, draw = frame }))
assert(runtime:stats().parts == 8 and runtime:stats().warningParts == 4)
runtime:clearWarnings()
assert(runtime:stats().warningParts == 0 and runtime:stats().parts == 8)
runtime:advance(1.1)
assert(runtime:stats().parts == 0 and runtime:stats().warningParts == 0 and runtime:stats().reused >= 8)
runtime:destroy()

runtime = newRuntime(3)
assert(runtime:spawn({ count = 180, duration = 2, draw = frame }))
assert(runtime:spawn({ count = 12, duration = 1, warning = true, draw = frame }))
runtime:setQuality(1)
assert(runtime:stats().parts <= Tuning.tier(1).parts)
assert(runtime:stats().warningParts == 12, "Quality change must preserve a visible warning")
runtime:destroy()

runtime = newRuntime(1)
local caster = Instance.new("Model")
caster.Parent = parent
local root = Instance.new("Part")
root.Position = Vector3.new(1, 3, 10)
caster.children.HumanoidRootPart = root
local telegraphs = Telegraphs.new(runtime, function() return caster end, ground)
local marker = CombatVfx.makeWarning("sector", root.Position, 20, 0.4, caster)
marker.dir = -Vector3.zAxis
marker.radius = 5
marker.angle = 1.4
marker.follow = true
assert(not telegraphs:show(marker, 21), "Stale packet")
assert(telegraphs:show(marker, 20.25), "Late but still valid")
assert(runtime:stats().warningParts >= 4)
local warningGroup = runtime.warnings[1]
local piece = warningGroup.parts[1]
local previous = piece.CFrame.Position
root.Position += Vector3.xAxis
runtime:advance(0.01)
assert((piece.CFrame.Position - previous).Magnitude >= 0.5, "Followed caster motion")
caster:SetAttribute("Alive", false)
runtime:advance(0.01)
assert(runtime:stats().warningParts == 0, "A dead caster must cancel the warning")
local invalid = CombatVfx.makeWarning("circle", Vector3.zero, 20, 0.4, nil)
invalid.radius = 500
assert(not telegraphs:show(invalid, 20.1))
runtime:destroy()

local actions = {"strike", "heavy", "technique", "ultimate", "defense"}
local scenarios = 0
local function runTimeline(quality, buildId, action)
	local playerRuntime = newRuntime(quality)
	local styles = Styles.new(playerRuntime, ground)
	local warnings = Telegraphs.new(playerRuntime, function() return nil end, ground)
	local timeline, length = Timeline.build(buildId, action)
	assert(#timeline >= 2 and length > timeline[#timeline].at)
	local elapsed = 0
	for _, event in timeline do
		assert(event.at >= elapsed)
		playerRuntime:advance(event.at - elapsed)
		elapsed = event.at
		if event.method == "warning" then
			assert(warnings:show(event.data, event.at))
		elseif event.method == "heavy" then
			styles:strike(event.data, event.color, true)
		elseif event.method == "blink" then
			styles:dash(event.data, event.color, true)
		else
			styles[event.method](styles, event.data, event.color)
		end
		validateFrame(playerRuntime)
	end
	for _ = 1, 20 do
		playerRuntime:advance(0.05)
		validateFrame(playerRuntime)
	end
	assert(playerRuntime:stats().parts == 0 and playerRuntime:stats().warningParts == 0)
	playerRuntime:destroy()
	scenarios += 1
end

for quality = 1, Tuning.MaxQuality do
	for _, buildId in Builds.ids do
		for _, action in actions do
			runTimeline(quality, buildId, action)
		end
	end
end
assert(scenarios == 75)
print(string.format("PASS: %d VFX timelines plus settings migration, beam bounds, time sync, pool and budgets.", scenarios))
