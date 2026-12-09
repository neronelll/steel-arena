--!strict
-- Appearance-only recipes. Do not change a part's physics material here.
local SurfaceCatalog = {}

local faces = Enum.NormalId
local top = table.freeze({ faces.Top })
local frontBack = table.freeze({ faces.Front, faces.Back })
local sides = table.freeze({ faces.Front, faces.Back, faces.Left, faces.Right })
local topSides = table.freeze({ faces.Top, faces.Front, faces.Back, faces.Left, faces.Right })
local all = table.freeze({ faces.Top, faces.Bottom, faces.Front, faces.Back, faces.Left, faces.Right })

export type Recipe = {
	id: string,
	tile: number,
	transparency: number,
	faces: {Enum.NormalId},
	colorMix: number,
}

local function recipe(id: string, tile: number, transparency: number, surfaceFaces: {Enum.NormalId}, colorMix: number?): Recipe
	return table.freeze({
		id = id,
		tile = tile,
		transparency = transparency,
		faces = surfaceFaces,
		colorMix = colorMix or 0,
	})
end

local floor = recipe("basalt_pavers", 14.5, 0.18, top)
local trimStone = recipe("honed_slate", 5.2, 0.29, topSides)
local walls = recipe("bluestone_wall", 12, 0.26, sides)
local platform = recipe("honed_slate", 7.5, 0.25, topSides)
local roof = recipe("ceramic_roof", 9.5, 0.14, top)
local lacquer = recipe("torii_lacquer", 7.8, 0.28, topSides, 0.12)
local timber = recipe("smoked_timber", 4.7, 0.22, topSides)
local brass = recipe("brass_patina", 4.5, 0.43, topSides)
local iron = recipe("hammered_iron", 3.2, 0.34, topSides)
local grate = recipe("hammered_iron", 2.5, 0.39, top)
local paper = recipe("lantern_paper", 2.3, 0.78, sides, 0.24)
local brocade = recipe("silk_brocade", 3.6, 0.22, frontBack)
local leaves = recipe("ash_leaves", 8.5, 0.27, topSides)
local bark = recipe("charcoal_bark", 5.2, 0.26, sides)
local bamboo = recipe("olive_bamboo", 6.5, 0.38, sides)
local wrapped = recipe("black_leather", 1.15, 0.32, sides, 0.18)
local masks = recipe("black_leather", 1.05, 0.27, frontBack, 0.22)
local blade = recipe("blade_steel", 2.15, 0.33, all, 0.1)
local tunic = recipe("shinobi_twill", 1.7, 0.34, topSides, 0.34)
local scarf = recipe("silk_brocade", 1.8, 0.54, all, 0.43)
local armor = recipe("hammered_iron", 1.35, 0.41, topSides, 0.45)

local arena: {[string]: Recipe} = {
	Floor = floor,
	Lane = floor,
	WallNorth = walls,
	WallSouth = walls,
	WallEast = walls,
	WallWest = walls,
	LowWall = walls,
	LowWallCap = trimStone,
	ToriiPillar = lacquer,
	ToriiBeam = lacquer,
	ToriiTop = lacquer,
	ToriiFoot = trimStone,
	ToriiTrim = brass,
	ToriiBanner = brocade,
	TemplePillar = platform,
	PillarCap = trimStone,
	TemplePlatform = platform,
	TempleStep1 = platform,
	TempleStep2 = platform,
	TempleBeam = timber,
	PagodaRoof1 = roof,
	PagodaRoof2 = roof,
	PagodaTrim1 = brass,
	PagodaTrim2 = brass,
	PagodaFinial = brass,
	Banner = brocade,
	BannerRod = brass,
	LanternBase = trimStone,
	LanternPost = trimStone,
	LanternCap = trimStone,
	LanternChain = iron,
	LanternFinial = brass,
	LanternGlow = paper,
	HangingLantern = paper,
	FlameVent = grate,
	Brazier = iron,
	BrazierBase = trimStone,
	WallTrim = brass,
	Terrace = platform,
	TerraceColumn = trimStone,
	TerraceStep = platform,
	TerraceTrim = brass,
	TerraceRail = timber,
	TreeTrunk = bark,
	TreeLeaves = leaves,
	Bamboo = bamboo,
	Crate = timber,
	PowderBarrel = timber,
	BarrelBand = iron,
}

local fighter: {[string]: Recipe} = {
	Torso = tunic,
	Head = tunic,
	Mask = masks,
	["Right Arm"] = tunic,
	["Left Arm"] = tunic,
	["Right Leg"] = tunic,
	["Left Leg"] = tunic,
	Collar = tunic,
	Belt = wrapped,
	Scarf = scarf,
	WaistCloth = scarf,
	RightPauldron = armor,
	LeftPauldron = armor,
	RightShin = armor,
	LeftShin = armor,
	Handle = wrapped,
	Guard = armor,
	Blade = blade,
}

local nativeFallback: {[Enum.Material]: Recipe} = {
	[Enum.Material.WoodPlanks] = timber,
	[Enum.Material.Slate] = trimStone,
	[Enum.Material.Concrete] = trimStone,
	[Enum.Material.Cobblestone] = walls,
	[Enum.Material.CorrodedMetal] = iron,
	[Enum.Material.Metal] = iron,
	[Enum.Material.DiamondPlate] = grate,
	[Enum.Material.Fabric] = brocade,
}

function SurfaceCatalog.arena(part: BasePart): Recipe?
	local direct = arena[part.Name]
	if direct then
		return direct
	end
	if part.Transparency > 0.82 or part.Material == Enum.Material.Neon then
		return nil
	end
	if part:IsA("WedgePart") and part.Material == Enum.Material.WoodPlanks then
		return roof
	end
	return nativeFallback[part.Material]
end

function SurfaceCatalog.fighter(part: BasePart): Recipe?
	if part.Transparency >= 1 or part.Material == Enum.Material.Neon then
		return nil
	end
	if part:GetAttribute("Blade") == true then
		return blade
	end
	return fighter[part.Name]
end

return SurfaceCatalog
