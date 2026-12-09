--!strict
-- Limits are per client. Warnings use a reserved part budget.
local VfxTuning = {}

export type Tier = {
	name: string,
	parts: number,
	warnings: number,
	segments: number,
	sparks: number,
	particleScale: number,
	distance: number,
	afterimages: number,
	glow: boolean,
	lighting: boolean,
}

VfxTuning.Tiers = {
	table.freeze({
		name = "НИЗКОЕ",
		parts = 72,
		warnings = 96,
		segments = 8,
		sparks = 3,
		particleScale = 0.3,
		distance = 82,
		afterimages = 1,
		glow = false,
		lighting = false,
	}),
	table.freeze({
		name = "СРЕДНЕЕ",
		parts = 144,
		warnings = 144,
		segments = 14,
		sparks = 7,
		particleScale = 0.65,
		distance = 118,
		afterimages = 2,
		glow = true,
		lighting = false,
	}),
	table.freeze({
		name = "ВЫСОКОЕ",
		parts = 224,
		warnings = 176,
		segments = 20,
		sparks = 11,
		particleScale = 1,
		distance = 150,
		afterimages = 3,
		glow = true,
		lighting = true,
	}),
}

VfxTuning.MinQuality = 1
VfxTuning.MaxQuality = #VfxTuning.Tiers
VfxTuning.DefaultQuality = 2
VfxTuning.FlashMin = 0
VfxTuning.FlashMax = 1
VfxTuning.WarningDistance = 120
VfxTuning.WarningMaxTime = 3
VfxTuning.MaxPartsInPool = 250
VfxTuning.Colors = table.freeze({
	danger = Color3.fromRGB(255, 115, 77),
	friendly = Color3.fromRGB(111, 223, 236),
	shield = Color3.fromRGB(139, 199, 255),
	parry = Color3.fromRGB(255, 235, 181),
	ink = Color3.fromRGB(44, 36, 57),
})

function VfxTuning.quality(value: any): number
	if type(value) ~= "number" or value ~= value then
		return VfxTuning.DefaultQuality
	end
	return math.clamp(math.floor(value + 0.5), 1, #VfxTuning.Tiers)
end

function VfxTuning.tier(value: any): Tier
	return VfxTuning.Tiers[VfxTuning.quality(value)]
end

return VfxTuning
