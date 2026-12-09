--!nonstrict
-- Cosmetic catalog. The server validates every purchase and equip action.

local Cosmetics = {}

Cosmetics.defaultOwned = { "trail-ink", "kill-ink", "pose-bow" }

Cosmetics.slots = { "trail", "kill", "pose" }

Cosmetics.items = {
	-- Blade trails.
	{ id = "trail-ink", slot = "trail", name = "Чернильный след", note = "Базовый тёмный шлейф", cost = 0, color = Color3.fromRGB(160, 150, 210) },
	{ id = "trail-ember", slot = "trail", name = "Тлеющий след", note = "Оранжевые искры на клинке", cost = 220, color = Color3.fromRGB(255, 140, 60) },
	{ id = "trail-frost", slot = "trail", name = "Морозный след", note = "Холодная синяя пыль", cost = 260, color = Color3.fromRGB(150, 210, 255) },
	{ id = "trail-jade", slot = "trail", name = "Нефритовый след", note = "Зелёные лепестки", cost = 300, color = Color3.fromRGB(90, 235, 170) },
	{ id = "trail-void", slot = "trail", name = "Пустотный след", note = "Фиолетовая тень без света", cost = 420, color = Color3.fromRGB(168, 96, 255) },
	{ id = "trail-gold", slot = "trail", name = "Золото храма", note = "Тёплый золотой шлейф", cost = 500, color = Color3.fromRGB(240, 206, 140) },

	-- Kill effects.
	{ id = "kill-ink", slot = "kill", name = "Чернильное пятно", note = "Тёмный взрыв при устранении", cost = 0, color = Color3.fromRGB(40, 32, 60) },
	{ id = "kill-petals", slot = "kill", name = "Лепестки", note = "Алые лепестки на ветру", cost = 240, color = Color3.fromRGB(220, 96, 120) },
	{ id = "kill-sparks", slot = "kill", name = "Сноп искр", note = "Металлические искры", cost = 280, color = Color3.fromRGB(255, 190, 110) },
	{ id = "kill-shatter", slot = "kill", name = "Разлом", note = "Осколки камня и пыль", cost = 360, color = Color3.fromRGB(150, 170, 200) },

	-- Victory poses.
	{ id = "pose-bow", slot = "pose", name = "Поклон", note = "Сдержанный поклон клинка", cost = 0, color = Color3.fromRGB(232, 201, 138) },
	{ id = "pose-point", slot = "pose", name = "Указующий клинок", note = "Клинок в сторону цели", cost = 180, color = Color3.fromRGB(255, 180, 120) },
	{ id = "pose-sheathe", slot = "pose", name = "Возврат в ножны", note = "Медленное вложение клинка", cost = 320, color = Color3.fromRGB(180, 220, 255) },
	{ id = "pose-storm", slot = "pose", name = "Шторм клинков", note = "Вращение оружием", cost = 460, color = Color3.fromRGB(190, 150, 255) },
}

local byId = {}
for _, item in Cosmetics.items do
	byId[item.id] = item
end

function Cosmetics.get(id: string?)
	if typeof(id) == "string" and byId[id] then
		return byId[id]
	end
	return nil
end

function Cosmetics.forSlot(slot: string)
	local out = {}
	for _, item in Cosmetics.items do
		if item.slot == slot then
			table.insert(out, item)
		end
	end
	return out
end

function Cosmetics.defaultLoadout()
	return {
		trail = "trail-ink",
		kill = "kill-ink",
		pose = "pose-bow",
	}
end

function Cosmetics.validSlot(slot: string): boolean
	for _, name in Cosmetics.slots do
		if name == slot then
			return true
		end
	end
	return false
end

return Cosmetics
