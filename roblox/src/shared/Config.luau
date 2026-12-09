--!nonstrict
-- STEEL ARENA / Roblox port. Shared tuning values.

local Config = {}

Config.Version = "2.1"

Config.Arena = {
	HalfX = 56,
	HalfZ = 46,
	WallHeight = 15,
	FloorY = 0,
}

Config.Match = {
	KillLimit = 10,
	TimeLimit = 180,
	RespawnDelay = 4,
	RoundEndDelay = 8,
	BotCount = 7,
	BotNames = { "Аки", "Рин", "Кай", "Сора", "Юки", "Рэй", "Хаку" },
}

Config.Stamina = {
	Max = 100,
	Segments = 3,
	DashCost = 34,
	TechCost = 28,
	HeavyCost = 42,
	Regen = 24,
	RegenDelay = 0.85,
}

Config.Combat = {
	UltMax = 100,
	UltPerHit = 9,
	UltOnKill = 22,
	UltOnTakeHit = 3,
	ComboWindow = 1.4,
	ComboStep = 0.04,
	ComboMax = 0.16,
	PostureMax = 100,
	StaggerTime = 1.1,
	InvulnOnSpawn = 2.0,
	DashIFrames = 0.16,
	CounterWindow = 0.55,
	KillCreditTime = 6,
	HitCooldown = 0.12,
	StreakStep = 3,
}

-- Heavy strike: slow, guard-breaking, strong posture damage.
Config.Heavy = {
	DamageMul = 1.85,
	PostureMul = 2.3,
	ReachMul = 1.2,
	Windup = 0.34,
	CooldownMul = 1.35,
	Stamina = 42,
}

-- Execute: finish a staggered, low-health enemy.
Config.Execute = {
	Threshold = 0.24,
	Reach = 6.0,
	Duration = 1.15,
	Heal = 12,
}

-- Status effects applied by builds.
Config.Status = {
	BurnTime = 3.0,
	BurnDps = 3.6,
	SlowTime = 2.2,
	SlowFactor = 0.62,
	MarkTime = 4.0,
	MarkAmp = 0.18,
}

-- Shrinking safe zone. Elapsed seconds, not time left.
Config.Storm = {
	StartAt = 92,
	ShrinkTime = 62,
	StartRadius = 78,
	EndRadius = 19,
	Dps = 7,
	Tick = 0.8,
	WarningAt = 88,
}

-- Field pickups. Server owns spawn and cooldown.
Config.Powerups = {
	Count = 6,
	Respawn = 13,
	Radius = 3.4,
	LifeTime = 30,
	Kinds = {
		{ id = "health", weight = 3, name = "Исцеление" },
		{ id = "stamina", weight = 2, name = "Второе дыхание" },
		{ id = "ult", weight = 2, name = "Заряд ульты" },
		{ id = "haste", weight = 2, name = "Ускорение" },
		{ id = "shield", weight = 2, name = "Барьер" },
	},
	Effects = {
		health = { heal = 38 },
		stamina = { stamina = 100 },
		ult = { ult = 35 },
		haste = { duration = 8, speed = 1.22 },
		shield = { amount = 45, duration = 12 },
	},
}

-- Player progression. XP is permanent, coins buy cosmetics.
Config.Progression = {
	XpKill = 32,
	XpAssist = 10,
	XpMatch = 25,
	XpWin = 110,
	XpPlaceStep = 9,
	CoinsKill = 6,
	CoinsAssist = 2,
	CoinsWin = 55,
	CoinsPlace = 8,
	MaxLevel = 60,
	SaveInterval = 120,
}

-- Round mutators. The server picks one each round and broadcasts it.
Config.Mutators = {
	{
		id = "normal",
		name = "Тихая ночь",
		note = "Стандартные правила",
		damageMul = 1,
		botAggro = 1,
		ventMul = 1,
		fog = 1,
		tint = Color3.fromRGB(214, 222, 244),
	},
	{
		id = "bloodmoon",
		name = "Кровавая луна",
		note = "Урон +25%, стойка ломается быстрее",
		damageMul = 1.25,
		botAggro = 1.1,
		ventMul = 1,
		fog = 1,
		tint = Color3.fromRGB(255, 186, 186),
	},
	{
		id = "fog",
		name = "Мёртвый туман",
		note = "Видимость падает, боты осторожнее",
		damageMul = 1,
		botAggro = 0.85,
		ventMul = 1,
		fog = 3.2,
		tint = Color3.fromRGB(196, 206, 214),
	},
	{
		id = "ember",
		name = "Пожар арены",
		note = "Огненные ловушки срабатывают чаще",
		damageMul = 1.05,
		botAggro = 1.15,
		ventMul = 2.1,
		fog = 1.2,
		tint = Color3.fromRGB(255, 208, 168),
	},
	{
		id = "hunt",
		name = "Охота",
		note = "Боты агрессивны и не отступают",
		damageMul = 1.1,
		botAggro = 1.45,
		ventMul = 1,
		fog = 0.85,
		tint = Color3.fromRGB(222, 214, 232),
	},
}

-- Kill streak rewards. Applied by Server/Streaks.luau.
Config.Streaks = {
	ShieldAt = 3,
	ShieldAmount = 30,
	ShieldTime = 10,
	HealAt = 5,
	Heal = 28,
	HasteTime = 6,
	UltAt = 7,
	Ult = 30,
	FullAt = 10,
	FullShield = 50,
}

-- Random arena events (Server/ArenaEvents.luau).
Config.ArenaEvents = {
	HealAmount = 18,
	QuakePush = 26,
}

-- Center shrine: stand inside the sigil to charge the ultimate.
Config.ShrinePosition = Vector3.new(0, 0, 0)

Config.Shrine = {
	Radius = 7,
	HoldTime = 3,
	Cooldown = 25,
	Ult = 35,
	Heal = 30,
}

-- Assist reward. Paid to fighters who damaged the victim shortly before death.
Config.Assist = {
	Ult = 10,
}

-- Bounty on the current leader. Paid to the fighter who removes the leader.
Config.Bounty = {
	Ult = 25,
	Xp = 14,
}

Config.Difficulty = {
	easy = { react = 0.6, dodge = 0.12, tech = 0.25, retreat = 0.2 },
	normal = { react = 0.32, dodge = 0.3, tech = 0.5, retreat = 0.3 },
	hard = { react = 0.16, dodge = 0.5, tech = 0.72, retreat = 0.42 },
}

Config.Colors = {
	Stone = Color3.fromRGB(31, 33, 40),
	StoneDark = Color3.fromRGB(21, 23, 28),
	StoneLight = Color3.fromRGB(49, 52, 61),
	Metal = Color3.fromRGB(86, 90, 101),
	Cloth = Color3.fromRGB(24, 26, 33),
	ClothLight = Color3.fromRGB(44, 47, 57),
	Gold = Color3.fromRGB(232, 201, 138),
	Ember = Color3.fromRGB(255, 148, 72),
	Moon = Color3.fromRGB(190, 204, 235),
	Ink = Color3.fromRGB(12, 10, 20),
	Health = Color3.fromRGB(206, 74, 74),
	Stamina = Color3.fromRGB(214, 190, 110),
	Storm = Color3.fromRGB(120, 60, 200),
}

-- Eight spawn points, one per solo fighter.
Config.Spawns = {
	Vector3.new(-38, 4, -28),
	Vector3.new(0, 4, -33),
	Vector3.new(38, 4, -28),
	Vector3.new(-42, 4, 6),
	Vector3.new(42, 4, 6),
	Vector3.new(-30, 4, 33),
	Vector3.new(0, 4, 35),
	Vector3.new(30, 4, 33),
}

-- Four rooftop braziers and the low-wall districts.
Config.Vents = {
	Vector3.new(-18, 0.35, -12),
	Vector3.new(18, 0.35, -12),
	Vector3.new(-18, 0.35, 14),
	Vector3.new(18, 0.35, 14),
}

Config.Barrels = {
	Vector3.new(-30, 1.4, -4),
	Vector3.new(-26, 1.4, 6),
	Vector3.new(30, 1.4, -4),
	Vector3.new(26, 1.4, 6),
	Vector3.new(-8, 1.4, -22),
	Vector3.new(8, 1.4, -22),
	Vector3.new(-8, 1.4, 26),
	Vector3.new(8, 1.4, 26),
}

-- Pickup pads. Kept off the central platform so fights still happen there.
Config.PowerupSpawns = {
	Vector3.new(-40, 1, -34),
	Vector3.new(40, 1, -34),
	Vector3.new(-46, 1, 0),
	Vector3.new(46, 1, 0),
	Vector3.new(-40, 1, 34),
	Vector3.new(40, 1, 34),
	Vector3.new(0, 1, -42),
	Vector3.new(0, 1, 42),
}

function Config.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Config.dist2d(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

function Config.mutator(id: string?)
	if not id then
		return Config.Mutators[1]
	end
	for _, mutator in Config.Mutators do
		if mutator.id == id then
			return mutator
		end
	end
	return Config.Mutators[1]
end

return Config
