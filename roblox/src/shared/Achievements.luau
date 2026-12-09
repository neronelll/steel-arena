--!nonstrict
-- Lifetime badges. They read the profile only, so no extra server work is
-- needed: level, matches, kills, wins and best streak are already saved.

local Achievements = {}

Achievements.List = {
	{
		id = "first-blood",
		name = "Первая кровь",
		note = "Устрани первого бойца",
		stat = "kills",
		need = 1,
		color = Color3.fromRGB(206, 96, 96),
	},
	{
		id = "ten-kills",
		name = "Десятка",
		note = "Устрани 10 бойцов",
		stat = "kills",
		need = 10,
		color = Color3.fromRGB(232, 150, 120),
	},
	{
		id = "century",
		name = "Сотня",
		note = "Устрани 100 бойцов",
		stat = "kills",
		need = 100,
		color = Color3.fromRGB(255, 186, 120),
	},
	{
		id = "veteran",
		name = "Ветеран",
		note = "Проведи 10 матчей",
		stat = "matches",
		need = 10,
		color = Color3.fromRGB(180, 200, 230),
	},
	{
		id = "winner",
		name = "Триумф",
		note = "Выиграй раунд",
		stat = "wins",
		need = 1,
		color = Color3.fromRGB(232, 201, 138),
	},
	{
		id = "champion",
		name = "Чемпион",
		note = "Выиграй 10 раундов",
		stat = "wins",
		need = 10,
		color = Color3.fromRGB(255, 226, 150),
	},
	{
		id = "streaker",
		name = "Неудержимый",
		note = "Сделай серию из 5 устранений",
		stat = "bestStreak",
		need = 5,
		color = Color3.fromRGB(255, 160, 130),
	},
	{
		id = "ranked",
		name = "Мастер клинка",
		note = "Достигни 10 уровня",
		stat = "level",
		need = 10,
		color = Color3.fromRGB(150, 220, 190),
	},
}

function Achievements.snapshot(profile)
	local rows = {}
	if typeof(profile) ~= "table" then
		return rows
	end
	local stats = profile.stats or {}
	local level = tonumber(profile.level) or 1
	local values = {
		kills = tonumber(stats.kills) or 0,
		matches = tonumber(stats.matches) or 0,
		wins = tonumber(stats.wins) or 0,
		bestStreak = tonumber(stats.bestStreak) or 0,
		level = level,
	}
	for _, def in Achievements.List do
		local value = values[def.stat] or 0
		table.insert(rows, {
			id = def.id,
			name = def.name,
			note = def.note,
			color = def.color,
			value = math.min(value, def.need),
			need = def.need,
			fraction = math.clamp(value / def.need, 0, 1),
			done = value >= def.need,
		})
	end
	return rows
end

function Achievements.unlocked(profile): number
	local n = 0
	for _, row in Achievements.snapshot(profile) do
		if row.done then
			n += 1
		end
	end
	return n
end

return Achievements
