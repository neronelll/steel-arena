--!nonstrict
-- Quest definitions and helpers. Shared by the server (progress) and the
-- client (the quest panel). Progress lives in the player profile.

local Quests = {}

-- Every quest counts something the round hooks already report.
Quests.List = {
	{
		id = "kills",
		name = "Охотник",
		note = "Устрани 10 бойцов",
		need = 10,
		xp = 60,
		coins = 20,
	},
	{
		id = "wins",
		name = "Победитель",
		note = "Выиграй 2 раунда",
		need = 2,
		xp = 90,
		coins = 30,
	},
	{
		id = "parries",
		name = "Стальная защита",
		note = "Поймай 8 идеальных рывков",
		need = 8,
		xp = 70,
		coins = 22,
	},
	{
		id = "executions",
		name = "Палач",
		note = "Проведи 4 казни",
		need = 4,
		xp = 65,
		coins = 20,
	},
	{
		id = "shrines",
		name = "Служитель",
		note = "Удержи святилище 3 раза",
		need = 3,
		xp = 55,
		coins = 18,
	},
	{
		id = "damage",
		name = "Разрушитель",
		note = "Нанеси 4000 урона",
		need = 4000,
		xp = 80,
		coins = 26,
	},
}

Quests.Order = {}

for index, quest in Quests.List do
	Quests.Order[index] = quest.id
end

function Quests.get(id: string?)
	if not id then
		return nil
	end
	for _, quest in Quests.List do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

function Quests.blank()
	local progress = {}
	local done = {}
	for _, quest in Quests.List do
		progress[quest.id] = 0
		done[quest.id] = false
	end
	return { progress = progress, done = done }
end

function Quests.normalized(raw)
	local out = Quests.blank()
	if typeof(raw) ~= "table" then
		return out
	end
	if typeof(raw.progress) == "table" then
		for _, quest in Quests.List do
			local value = tonumber(raw.progress[quest.id])
			if value then
				out.progress[quest.id] = math.max(0, math.floor(value))
			end
		end
	end
	if typeof(raw.done) == "table" then
		for _, quest in Quests.List do
			out.done[quest.id] = raw.done[quest.id] == true
		end
	end
	return out
end

-- Ready-to-draw rows for the client.
function Quests.snapshot(raw)
	local quests = Quests.normalized(raw)
	local rows = {}
	for _, quest in Quests.List do
		local value = quests.progress[quest.id] or 0
		local done = quests.done[quest.id] == true
		table.insert(rows, {
			id = quest.id,
			name = quest.name,
			note = quest.note,
			value = math.min(value, quest.need),
			total = value,
			need = quest.need,
			done = done,
			fraction = math.clamp(value / quest.need, 0, 1),
			xp = quest.xp,
			coins = quest.coins,
		})
	end
	return rows
end

function Quests.finishedCount(raw)
	local quests = Quests.normalized(raw)
	local count = 0
	for _, quest in Quests.List do
		if quests.done[quest.id] then
			count += 1
		end
	end
	return count
end

return Quests
