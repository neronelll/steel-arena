--!nonstrict
-- Session hall of fame. Records are kept for the life of the server and are
-- shown at the end of every round. Nothing here is saved to DataStore.

local Champions = {}

local RECORDS = {
	kills = "больше всех устранений",
	damage = "больше всех урона",
	streak = "самая длинная серия",
	parries = "больше всех идеальных рывков",
}

local records = {}
local lastRound = nil

local function blank()
	local out = {}
	for key in RECORDS do
		out[key] = { value = 0, name = "—" }
	end
	return out
end

local function better(key: string, name: string, value: number)
	local record = records[key]
	if not record then
		return false
	end
	if value > record.value then
		record.value = value
		record.name = name
		return true
	end
	return false
end

function Champions.reset()
	records = blank()
	lastRound = nil
end

-- rows: the standings from Match, ordered by score.
function Champions.process(rows)
	if typeof(rows) ~= "table" then
		return
	end
	Champions.reset()
	local fresh = {}
	for _, row in rows do
		if better("kills", row.name, tonumber(row.kills) or 0) then
			fresh.kills = row.name
		end
		if better("damage", row.name, tonumber(row.damage) or 0) then
			fresh.damage = row.name
		end
		if better("streak", row.name, tonumber(row.streak) or 0) then
			fresh.streak = row.name
		end
	end
	lastRound = fresh
	return fresh
end

function Champions.addParries(name: string, value: number)
	if not name then
		return
	end
	better("parries", name, tonumber(value) or 0)
end

function Champions.snapshot()
	local list = {}
	for key, note in RECORDS do
		local record = records[key] or { value = 0, name = "—" }
		table.insert(list, {
			id = key,
			note = note,
			name = record.name,
			value = math.floor(record.value),
		})
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	return list
end

-- One short line for the feed: the most impressive new record of the round.
function Champions.headline()
	if not lastRound then
		return nil
	end
	local bestKey, bestValue = nil, -1
	for key in lastRound do
		local record = records[key]
		if record and record.value > bestValue then
			bestKey, bestValue = key, record.value
		end
	end
	if not bestKey then
		return nil
	end
	local record = records[bestKey]
	return string.format("РЕКОРД · %s · %s (%d)", record.name, RECORDS[bestKey], math.floor(record.value))
end

function Champions.get(key: string)
	return records[key]
end

Champions.reset()

return Champions
