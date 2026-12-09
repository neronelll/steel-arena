--!nonstrict
-- Five Assassin weapon builds, three armor sets and five passive talents.

local Builds = {}

local full = math.pi * 2

type MoveSpec = {
	reach: number,
	arc: number,
	damage: number,
	hits: number,
	first: number,
	gap: number,
	duration: number,
	push: number,
	posture: number,
}

type BuildDef = {
	id: string,
	name: string,
	role: string,
	techniqueName: string,
	techniqueShort: string,
	ultimateName: string,
	color: Color3,
	hp: number,
	speed: number,
	attack: MoveSpec,
	technique: MoveSpec,
	ultimate: MoveSpec,
	techniqueCooldown: number,
	attackCooldown: number,
	spacing: number,
	dashPower: number,
	style: string,
	shape: string,
	trim: string,
	status: string?,
	backstab: number?,
}

Builds.list = {
	{
		id = "shadow",
		name = "Тень",
		role = "Удар ногой · крит со спины",
		techniqueName = "Двойной кунай",
		techniqueShort = "КУНАИ",
		ultimateName = "Шквал из тени",
		color = Color3.fromRGB(180, 106, 250),
		hp = 100,
		speed = 16.1,
		attack = { reach = 5.2, arc = 1.9, damage = 12, hits = 2, first = 0.16, gap = 0.16, duration = 0.46, push = 2, posture = 12 },
		technique = { reach = 23, arc = 0.5, damage = 14, hits = 2, first = 0.22, gap = 0.18, duration = 0.62, push = 1, posture = 10 },
		ultimate = { reach = 22, arc = 2.1, damage = 17, hits = 4, first = 0.2, gap = 0.18, duration = 1.05, push = 3, posture = 22 },
		techniqueCooldown = 5.2,
		attackCooldown = 0.46,
		spacing = 4.6,
		dashPower = 46,
		style = "kick",
		shape = "kunai",
		trim = "violet",
		status = "none",
		backstab = 1.4,
	},
	{
		id = "crescent",
		name = "Полумесяц",
		role = "Быстрые взмахи · бой в толпе",
		techniqueName = "Режущий вихрь",
		techniqueShort = "ВИХРЬ",
		ultimateName = "Три луны",
		color = Color3.fromRGB(84, 184, 255),
		hp = 114,
		speed = 14.7,
		attack = { reach = 6.0, arc = 2.22, damage = 13, hits = 2, first = 0.16, gap = 0.18, duration = 0.56, push = 2, posture = 10 },
		technique = { reach = 9.0, arc = 2.05, damage = 15, hits = 2, first = 0.2, gap = 0.16, duration = 0.64, push = 4, posture = 16 },
		ultimate = { reach = 9.6, arc = full, damage = 16, hits = 3, first = 0.26, gap = 0.16, duration = 0.95, push = 5, posture = 24 },
		techniqueCooldown = 5.6,
		attackCooldown = 0.56,
		spacing = 5.9,
		dashPower = 44,
		style = "slash",
		shape = "twin",
		trim = "azure",
		status = "none",
		backstab = 1.12,
	},
	{
		id = "jade",
		name = "Нефрит",
		role = "Метательные клинки · дистанция",
		techniqueName = "Возвратный веер",
		techniqueShort = "ВЕЕР",
		ultimateName = "Нефритовый разлом",
		color = Color3.fromRGB(79, 233, 176),
		hp = 93,
		speed = 15.0,
		attack = { reach = 27, arc = 0.24, damage = 15, hits = 1, first = 0.18, gap = 0, duration = 0.44, push = 0, posture = 8 },
		technique = { reach = 26, arc = 0.7, damage = 12, hits = 3, first = 0.2, gap = 0.12, duration = 0.62, push = 1, posture = 10 },
		ultimate = { reach = 55, arc = 0.3, damage = 42, hits = 1, first = 0.3, gap = 0, duration = 0.92, push = 8, posture = 30 },
		techniqueCooldown = 5.0,
		attackCooldown = 0.52,
		spacing = 18,
		dashPower = 44,
		style = "throw",
		shape = "fan",
		trim = "jade",
		status = "slow",
		backstab = 1.1,
	},
	{
		id = "ember",
		name = "Пепел",
		role = "Тяжёлые клинки · сбивание стойки",
		techniqueName = "Падающий клинок",
		techniqueShort = "ОБВАЛ",
		ultimateName = "Столп пепла",
		color = Color3.fromRGB(255, 154, 71),
		hp = 134,
		speed = 13.8,
		attack = { reach = 5.8, arc = 1.74, damage = 23, hits = 1, first = 0.24, gap = 0, duration = 0.66, push = 4, posture = 26 },
		technique = { reach = 9.2, arc = 1.75, damage = 27, hits = 1, first = 0.3, gap = 0, duration = 0.78, push = 6, posture = 34 },
		ultimate = { reach = 17.5, arc = full, damage = 42, hits = 1, first = 0.5, gap = 0, duration = 1.1, push = 9, posture = 40 },
		techniqueCooldown = 6.2,
		attackCooldown = 0.66,
		spacing = 5.4,
		dashPower = 40,
		style = "cleave",
		shape = "greatsword",
		trim = "ember",
		status = "burn",
		backstab = 1.08,
	},
	{
		id = "specter",
		name = "Мираж",
		role = "Молниеносные выпады · длинные разрезы",
		techniqueName = "Фантомный шаг",
		techniqueShort = "МИРАЖ",
		ultimateName = "Перекрёстный разрез",
		color = Color3.fromRGB(173, 194, 255),
		hp = 104,
		speed = 15.6,
		attack = { reach = 6.6, arc = 0.75, damage = 19, hits = 1, first = 0.17, gap = 0, duration = 0.5, push = 3, posture = 14 },
		technique = { reach = 13, arc = 0.7, damage = 15, hits = 2, first = 0.2, gap = 0.14, duration = 0.64, push = 3, posture = 14 },
		ultimate = { reach = 19, arc = 0.8, damage = 19, hits = 3, first = 0.26, gap = 0.14, duration = 0.98, push = 5, posture = 22 },
		techniqueCooldown = 5.8,
		attackCooldown = 0.5,
		spacing = 6.2,
		dashPower = 48,
		style = "stab",
		shape = "nodachi",
		trim = "frost",
		status = "mark",
		backstab = 1.2,
	},
} :: { BuildDef }

Builds.armors = {
	light = { id = "light", name = "Лёгкая", note = "Скорость +15%, здоровье −10%", defense = 0.9, mobility = 1.15, scale = 0.92 },
	medium = { id = "medium", name = "Средняя", note = "Сбалансированная защита", defense = 1.0, mobility = 1.0, scale = 1.0 },
	heavy = { id = "heavy", name = "Тяжёлая", note = "Здоровье +25%, скорость −15%", defense = 1.25, mobility = 0.85, scale = 1.1 },
}

Builds.passives = {
	pulse = { id = "pulse", name = "Темп", note = "Перезарядка приёма −18%", cooldownMul = 0.82, dashMul = 1, staminaMul = 1, reachMul = 1, guard = 1 },
	step = { id = "step", name = "Скольжение", note = "Перезарядка рывка −24%", cooldownMul = 1, dashMul = 0.76, staminaMul = 1, reachMul = 1, guard = 1 },
	breath = { id = "breath", name = "Второе дыхание", note = "Выносливость +25%", cooldownMul = 1, dashMul = 1, staminaMul = 1.25, reachMul = 1, guard = 1 },
	focus = { id = "focus", name = "Фокус", note = "Дальность приёма +12%", cooldownMul = 1, dashMul = 1, staminaMul = 1, reachMul = 1.12, guard = 1 },
	iron = { id = "iron", name = "Железо", note = "Стойкость +20%", cooldownMul = 1, dashMul = 1, staminaMul = 1, reachMul = 1, guard = 1.2 },
}

Builds.ids = { "shadow", "crescent", "jade", "ember", "specter" }

function Builds.get(id: string): BuildDef
	for _, build in Builds.list do
		if build.id == id then
			return build
		end
	end
	return Builds.list[1]
end

function Builds.armor(id: string)
	return Builds.armors[id] or Builds.armors.medium
end

function Builds.passive(id: string)
	return Builds.passives[id] or Builds.passives.pulse
end

-- Resolves a build + armor + passive into final runtime numbers.
function Builds.resolve(buildId: string, armorId: string, passiveId: string)
	local build = Builds.get(buildId)
	local armor = Builds.armor(armorId)
	local passive = Builds.passive(passiveId)
	return {
		build = build,
		armor = armor,
		passive = passive,
		maxHp = math.floor(build.hp * armor.defense + 0.5),
		speed = build.speed * armor.mobility,
		techCooldown = build.techniqueCooldown * passive.cooldownMul,
		dashCooldown = 1.45 * passive.dashMul,
		staminaRegen = 24 * passive.staminaMul,
		reachMul = passive.reachMul,
		guard = passive.guard,
		scale = 1,
	}
end

return Builds
