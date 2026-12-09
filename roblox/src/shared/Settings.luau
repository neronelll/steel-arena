--!nonstrict
-- Player preferences. The server saves them inside the profile.
-- Shared by client (widgets, effects) and server (saving).

local VfxTuning = require(script.Parent.VfxTuning)

local Settings = {}

Settings.Defaults = {
	volume = 0.8,
	shake = 1,
	hitNumbers = true,
	showRadar = true,
	vfxQuality = VfxTuning.DefaultQuality,
	flash = 1,
	surfaceTextures = true,
}

Settings.Limits = {
	volume = { min = 0, max = 1, step = 0.1 },
	shake = { min = 0, max = 1.5, step = 0.25 },
	vfxQuality = { min = VfxTuning.MinQuality, max = VfxTuning.MaxQuality, step = 1 },
	flash = { min = VfxTuning.FlashMin, max = VfxTuning.FlashMax, step = 0.25 },
}

-- Attributes that every module can read from the local player.
Settings.Attributes = {
	volume = "SettingVolume",
	shake = "SettingShake",
	hitNumbers = "SettingHitNumbers",
	showRadar = "SettingShowRadar",
	vfxQuality = "SettingVfxQuality",
	flash = "SettingFlash",
	surfaceTextures = "SettingSurfaceTextures",
}

Settings.Order = { "volume", "shake", "hitNumbers", "showRadar", "vfxQuality", "flash", "surfaceTextures" }

function Settings.number(key: string, value): number
	local limit = Settings.Limits[key]
	local default = Settings.Defaults[key]
	local number = tonumber(value)
	if not limit or not number or number ~= number then
		return default
	end
	number = math.clamp(number, limit.min, limit.max)
	local steps = math.floor((number - limit.min) / limit.step + 0.5)
	local snapped = limit.min + steps * limit.step
	return math.clamp(snapped, limit.min, limit.max)
end

function Settings.normalized(raw)
	local out = {}
	for key, default in Settings.Defaults do
		local value = nil
		if typeof(raw) == "table" then
			value = raw[key]
		end
		if typeof(default) == "number" then
			out[key] = Settings.number(key, value)
		else
			out[key] = if typeof(value) == typeof(default) then value else default
		end
	end
	return out
end

-- Writes the values on the player so every client module can read them.
function Settings.applyToPlayer(target: Player, values)
	local settings = Settings.normalized(values)
	for key, attribute in Settings.Attributes do
		target:SetAttribute(attribute, settings[key])
	end
	return settings
end

function Settings.read(target: Player, key: string)
	local attribute = Settings.Attributes[key]
	local value = attribute and target:GetAttribute(attribute)
	if value == nil then
		return Settings.Defaults[key]
	end
	return value
end

function Settings.step(key: string, value, direction: number)
	local limit = Settings.Limits[key]
	local current = Settings.number(key, value)
	if not limit then
		return current
	end
	return Settings.number(key, current + (direction or 1) * limit.step)
end

return Settings
