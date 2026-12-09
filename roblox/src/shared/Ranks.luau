--!nonstrict
-- Level curve, rank titles and end-of-match rewards.

local Config = require(script.Parent.Config)

local Ranks = {}

Ranks.titles = {
	{ level = 1, title = "Новичок" },
	{ level = 4, title = "Ученик" },
	{ level = 8, title = "Страж" },
	{ level = 13, title = "Клинок" },
	{ level = 19, title = "Мастер" },
	{ level = 26, title = "Тень" },
	{ level = 34, title = "Ветеран" },
	{ level = 43, title = "Легенда" },
	{ level = 52, title = "Бессмертный" },
}

-- XP needed to go from `level` to `level + 1`.
function Ranks.xpForLevel(level: number): number
	local l = math.max(1, level)
	return math.floor(90 + l * 46 + l * l * 1.6)
end

function Ranks.levelFromXp(xp: number)
	local remaining = math.max(0, math.floor(xp))
	local level = 1
	while level < Config.Progression.MaxLevel do
		local need = Ranks.xpForLevel(level)
		if remaining < need then
			break
		end
		remaining -= need
		level += 1
	end
	local need = Ranks.xpForLevel(level)
	return {
		level = level,
		into = remaining,
		need = need,
		fraction = math.clamp(remaining / need, 0, 1),
	}
end

function Ranks.title(level: number): string
	local title = Ranks.titles[1].title
	for _, row in Ranks.titles do
		if level >= row.level then
			title = row.title
		end
	end
	return title
end

-- Returns xp and coins for one finished match.
function Ranks.reward(stats: { [string]: any }, place: number, playerCount: number, won: boolean)
	local P = Config.Progression
	local kills = math.max(0, stats.kills or 0)
	local deaths = math.max(0, stats.deaths or 0)
	local xp = P.XpMatch + kills * P.XpKill + math.max(0, playerCount - place) * P.XpPlaceStep
	if won then
		xp += P.XpWin
	end
	local coins = P.CoinsKill * kills + P.CoinsPlace
	if won then
		coins += P.CoinsWin
	end
	if deaths > kills then
		xp = math.floor(xp * 0.85)
	end
	return xp, coins
end

return Ranks
