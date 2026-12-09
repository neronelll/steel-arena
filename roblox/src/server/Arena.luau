--!nonstrict
-- Procedural arena. One source of truth for cover, props and hazard positions.

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local Config = require(Shared.Config)
local TextureAssets = require(Shared.TextureAssets)

local Arena = {}
Arena.ventMul = 1
local folder: Folder
local barrels: { BasePart } = {}
local vents: { BasePart } = {}
local arenaFolder: Folder

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = props.size or Vector3.new(4, 1, 4)
	p.CFrame = props.cframe or CFrame.new()
	p.Color = props.color or Config.Colors.Stone
	p.Material = props.material or Enum.Material.Slate
	p.Transparency = props.transparency or 0
	p.CanCollide = props.collide ~= false
	p.CastShadow = props.shadow ~= false
	p.Name = props.name or "Stone"
	p.Shape = props.shape or Enum.PartType.Block
	if props.reflect then
		p.Reflectance = props.reflect
	end
	p.Parent = props.parent or folder
	return p
end

local function wedge(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cframe
	w.Color = color
	w.Material = material
	w.Parent = folder
	return w
end

local function lightAt(parent: BasePart, color: Color3, range: number, brightness: number, shadows: boolean)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = shadows
	light.Parent = parent
	return light
end

local function fireParticles(parent: BasePart, size: number, color: Color3)
	local fire = Instance.new("ParticleEmitter")
	fire.Name = "Fire"
	fire.Texture = TextureAssets.sprite("ember_flake", "rbxasset://textures/particles/sparkles_main.dds")
	fire.Color = ColorSequence.new(color, Color3.fromRGB(255, 92, 32))
	fire.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	fire.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	fire.Lifetime = NumberRange.new(0.45, 0.9)
	fire.Speed = NumberRange.new(2, 4)
	fire.SpreadAngle = Vector2.new(18, 18)
	fire.Rate = 26
	fire.LightEmission = 0.8
	fire.LightInfluence = 0
	fire.Parent = parent
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = TextureAssets.sprite("vent_smoke", "rbxasset://textures/particles/smoke_main.dds")
	smoke.Color = ColorSequence.new(Color3.fromRGB(28, 26, 30))
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.6),
		NumberSequenceKeypoint.new(1, size * 2.4),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(1.4, 2.6)
	smoke.Speed = NumberRange.new(3, 6)
	smoke.Rate = 8
	smoke.LightInfluence = 0.6
	smoke.Parent = parent
	return fire
end

local function stoneLantern(pos: Vector3)
	local base = part({ size = Vector3.new(3, 0.6, 3), cframe = CFrame.new(pos), color = Config.Colors.StoneDark, material = Enum.Material.Concrete, name = "LanternBase" })
	part({ size = Vector3.new(1.1, 4.2, 1.1), cframe = CFrame.new(pos + Vector3.new(0, 2.4, 0)), color = Config.Colors.Stone, material = Enum.Material.Slate, name = "LanternPost" })
	local cabin = part({ size = Vector3.new(2.2, 1.5, 2.2), cframe = CFrame.new(pos + Vector3.new(0, 5.1, 0)), color = Config.Colors.Ember, material = Enum.Material.Neon, name = "LanternGlow", transparency = 0.15, collide = false })
	part({ size = Vector3.new(3.1, 0.45, 3.1), cframe = CFrame.new(pos + Vector3.new(0, 6.1, 0)), color = Config.Colors.StoneDark, material = Enum.Material.Slate, name = "LanternCap" })
	part({ size = Vector3.new(0.35, 0.9, 0.35), cframe = CFrame.new(pos + Vector3.new(0, 6.7, 0)), color = Config.Colors.Gold, material = Enum.Material.Metal, name = "LanternFinial" })
	lightAt(cabin, Color3.fromRGB(255, 158, 82), 24, 1.6, false)
	base.CastShadow = false
end

local function brazier(pos: Vector3)
	local bowl = part({ size = Vector3.new(3.4, 1.4, 3.4), cframe = CFrame.new(pos + Vector3.new(0, 3.4, 0)), color = Config.Colors.StoneDark, material = Enum.Material.CorrodedMetal, name = "Brazier", shape = Enum.PartType.Cylinder })
	bowl.CFrame = CFrame.new(pos + Vector3.new(0, 3.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part({ size = Vector3.new(2.4, 3, 2.4), cframe = CFrame.new(pos + Vector3.new(0, 1.5, 0)), color = Config.Colors.StoneDark, material = Enum.Material.Concrete, name = "BrazierBase" })
	local coals = part({ size = Vector3.new(2.9, 0.35, 2.9), cframe = CFrame.new(pos + Vector3.new(0, 4.1, 0)), color = Color3.fromRGB(255, 108, 40), material = Enum.Material.Neon, name = "Coals", shape = Enum.PartType.Cylinder })
	coals.CFrame = CFrame.new(pos + Vector3.new(0, 4.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	fireParticles(bowl, 3.2, Color3.fromRGB(255, 132, 48))
	lightAt(bowl, Color3.fromRGB(255, 140, 64), 30, 2.2, true)
end

local function torii(pos: Vector3, faceZ: number)
	local mat = Enum.Material.WoodPlanks
	local col = Color3.fromRGB(74, 36, 34)
	for _, x in { -5.2, 5.2 } do
		part({ size = Vector3.new(1.5, 14, 1.5), cframe = CFrame.new(pos + Vector3.new(x, 7, 0)), color = col, material = mat, name = "ToriiPillar" })
		part({ size = Vector3.new(2.1, 0.5, 2.1), cframe = CFrame.new(pos + Vector3.new(x, 0.25, 0)), color = Config.Colors.StoneDark, material = Enum.Material.Slate, name = "ToriiFoot" })
	end
	part({ size = Vector3.new(13.4, 1.1, 2.4), cframe = CFrame.new(pos + Vector3.new(0, 13.6, 0)), color = Color3.fromRGB(52, 26, 27), material = mat, name = "ToriiTop" })
	part({ size = Vector3.new(11.6, 0.6, 1.6), cframe = CFrame.new(pos + Vector3.new(0, 11.1, 0)), color = col, material = mat, name = "ToriiBeam" })
	part({ size = Vector3.new(12.6, 0.3, 1.8), cframe = CFrame.new(pos + Vector3.new(0, 14.25, 0)), color = Config.Colors.Gold, material = Enum.Material.CorrodedMetal, name = "ToriiTrim" })
	if faceZ ~= 0 then
		part({ size = Vector3.new(3.2, 5.2, 0.35), cframe = CFrame.new(pos + Vector3.new(0, 9.2, 0)), color = Color3.fromRGB(26, 24, 30), material = Enum.Material.Fabric, name = "ToriiBanner" })
	end
end

local function tree(pos: Vector3, scale: number)
	local trunk = part({ size = Vector3.new(1.6 * scale, 9 * scale, 1.6 * scale), cframe = CFrame.new(pos + Vector3.new(0, 4.5 * scale, 0)), color = Color3.fromRGB(38, 32, 30), material = Enum.Material.Wood, name = "TreeTrunk" })
	trunk.Shape = Enum.PartType.Cylinder
	trunk.CFrame = CFrame.new(pos + Vector3.new(0, 4.5 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local leaves = Color3.fromRGB(48, 62, 52)
	for i = 1, 3 do
		local offset = Vector3.new(math.sin(i * 2.1) * 2.2, 8.5 * scale + i * 1.4, math.cos(i * 1.7) * 2.2)
		local blob = part({
			size = Vector3.new(7, 5.4, 7) * scale,
			cframe = CFrame.new(pos + offset) * CFrame.Angles(i, i * 0.7, 0),
			color = leaves,
			material = Enum.Material.Grass,
			name = "TreeLeaves",
			shape = Enum.PartType.Ball,
		})
		blob.CastShadow = true
	end
end

local function bamboo(pos: Vector3)
	for i = 1, 5 do
		local offset = Vector3.new(math.sin(i * 1.9) * 1.5, 0, math.cos(i * 2.4) * 1.5)
		local stalk = part({
			size = Vector3.new(0.34, 11 + i * 0.8, 0.34),
			cframe = CFrame.new(pos + offset + Vector3.new(0, (11 + i * 0.8) * 0.5, 0)),
			color = Color3.fromRGB(54, 71, 52),
			material = Enum.Material.Grass,
			name = "Bamboo",
			collide = false,
		})
		stalk.Shape = Enum.PartType.Cylinder
		stalk.CFrame = CFrame.new(pos + offset + Vector3.new(0, (11 + i * 0.8) * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
end

local function crate(pos: Vector3, size: number)
	part({
		size = Vector3.new(size, size, size),
		cframe = CFrame.new(pos + Vector3.new(0, size * 0.5, 0)) * CFrame.Angles(0, math.rad(math.random(-12, 12)), 0),
		color = Color3.fromRGB(56, 44, 34),
		material = Enum.Material.WoodPlanks,
		name = "Crate",
	})
end

local function barrel(pos: Vector3)
	local b = part({
		size = Vector3.new(2.7, 2.9, 2.7),
		cframe = CFrame.new(pos),
		color = Color3.fromRGB(63, 45, 33),
		material = Enum.Material.WoodPlanks,
		name = "PowderBarrel",
		shape = Enum.PartType.Cylinder,
	})
	b.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	local band = part({
		size = Vector3.new(2.9, 0.3, 2.9),
		cframe = b.CFrame,
		color = Config.Colors.Metal,
		material = Enum.Material.CorrodedMetal,
		name = "BarrelBand",
		collide = false,
		shadow = false,
	})
	band.CFrame = b.CFrame
	b:SetAttribute("Hp", 40)
	b:SetAttribute("Barrel", true)
	table.insert(barrels, b)
	return b
end

local function spawnPad(pos: Vector3)
	local pad = part({
		size = Vector3.new(5.5, 0.2, 5.5),
		cframe = CFrame.new(pos.X, 0.1, pos.Z),
		color = Config.Colors.Gold,
		material = Enum.Material.Neon,
		name = "SpawnPad",
		transparency = 0.82,
		collide = false,
		shape = Enum.PartType.Cylinder,
	})
	pad.CFrame = CFrame.new(pos.X, 0.1, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	pad.CastShadow = false
end

local function ventGrate(pos: Vector3)
	local grate = part({
		size = Vector3.new(4.4, 0.35, 4.4),
		cframe = CFrame.new(pos.X, 0.2, pos.Z),
		color = Color3.fromRGB(38, 33, 30),
		material = Enum.Material.DiamondPlate,
		name = "FlameVent",
		transparency = 0,
	})
	grate:SetAttribute("Vent", true)
	local fire = fireParticles(grate, 4.5, Color3.fromRGB(255, 120, 40))
	fire.Rate = 0
	fire.Speed = NumberRange.new(8, 15)
	local light = lightAt(grate, Color3.fromRGB(255, 120, 40), 20, 0, false)
	local ring = part({
		size = Vector3.new(4.9, 0.06, 4.9),
		cframe = CFrame.new(pos.X, 0.4, pos.Z),
		color = Config.Colors.Ember,
		material = Enum.Material.Neon,
		name = "VentRing",
		transparency = 1,
		collide = false,
		shadow = false,
		shape = Enum.PartType.Cylinder,
	})
	ring.CFrame = CFrame.new(pos.X, 0.4, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	table.insert(vents, grate)
	return { grate = grate, fire = fire, light = light, ring = ring, pos = pos }
end

local function lighting()
	Lighting.ClockTime = 0.2
	Lighting.Brightness = 1.8
	Lighting.Ambient = Color3.fromRGB(30, 32, 41)
	Lighting.OutdoorAmbient = Color3.fromRGB(40, 43, 56)
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.35
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 340
	Lighting.FogStart = 120
	Lighting.FogColor = Color3.fromRGB(20, 22, 30)

	for _, name in { "SteelAtmosphere", "SteelBloom", "SteelColor", "SteelDepth", "SteelMoonLight" } do
		local existing = Lighting:FindFirstChild(name)
		if existing then
			existing:Destroy()
		end
	end

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "SteelAtmosphere"
	atmosphere.Density = 0.38
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(58, 63, 82)
	atmosphere.Decay = Color3.fromRGB(34, 38, 54)
	atmosphere.Glare = 0.15
	atmosphere.Haze = 1.6
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "SteelBloom"
	bloom.Intensity = 0.55
	bloom.Size = 26
	bloom.Threshold = 1.35
	bloom.Parent = Lighting

	local color = Instance.new("ColorCorrectionEffect")
	color.Name = "SteelColor"
	color.Brightness = -0.02
	color.Contrast = 0.12
	color.Saturation = -0.18
	color.TintColor = Color3.fromRGB(214, 222, 244)
	color.Parent = Lighting

	local depth = Instance.new("DepthOfFieldEffect")
	depth.Name = "SteelDepth"
	depth.FarIntensity = 0.12
	depth.FocusDistance = 42
	depth.InFocusRadius = 34
	depth.NearIntensity = 0.06
	depth.Parent = Lighting

end

local function moon()
	local moonPart = Instance.new("Part")
	moonPart.Name = "Moon"
	moonPart.Shape = Enum.PartType.Ball
	moonPart.Size = Vector3.new(64, 64, 64)
	moonPart.CFrame = CFrame.new(-150, 170, -260)
	moonPart.Anchored = true
	moonPart.CanCollide = false
	moonPart.CanQuery = false
	moonPart.CastShadow = false
	moonPart.Material = Enum.Material.Neon
	moonPart.Color = Color3.fromRGB(196, 210, 240)
	moonPart.Parent = arenaFolder
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(180, 200, 255)
	glow.Range = 200
	glow.Brightness = 0.6
	glow.Parent = moonPart
end

-- Side terrace: a raised reading platform with stairs and railings.
local function terrace(cx: number, cz: number, toward: number)
	part({
		size = Vector3.new(11, 0.8, 18),
		cframe = CFrame.new(cx, 4.6, cz),
		color = Color3.fromRGB(38, 40, 48),
		material = Enum.Material.Slate,
		name = "Terrace",
	})
	part({
		size = Vector3.new(11.4, 0.22, 18.4),
		cframe = CFrame.new(cx, 5.05, cz),
		color = Config.Colors.Gold,
		material = Enum.Material.Metal,
		name = "TerraceTrim",
		collide = false,
		shadow = false,
		transparency = 0.35,
	})
	for _, corner in { { -4.6, -8.2 }, { 4.6, -8.2 }, { -4.6, 8.2 }, { 4.6, 8.2 } } do
		part({
			size = Vector3.new(0.9, 4.6, 0.9),
			cframe = CFrame.new(cx + corner[1], 2.3, cz + corner[2]),
			color = Config.Colors.StoneDark,
			material = Enum.Material.Concrete,
			name = "TerraceColumn",
		})
	end
	-- Stairs face the arena center.
	for i = 1, 4 do
		part({
			size = Vector3.new(1.5, 0.55, 6),
			cframe = CFrame.new(cx + toward * (5.5 + i * 1.4), 4.6 - i * 1.05, cz),
			color = Color3.fromRGB(42, 44, 52),
			material = Enum.Material.Cobblestone,
			name = "TerraceStep",
		})
	end
	-- Railing on the outer edge.
	part({
		size = Vector3.new(0.35, 1.4, 18),
		cframe = CFrame.new(cx - toward * 5.2, 5.8, cz),
		color = Config.Colors.Gold,
		material = Enum.Material.CorrodedMetal,
		name = "TerraceRail",
		collide = false,
	})
	stoneLantern(Vector3.new(cx + toward * 4.2, 5, cz - 7.4))
	stoneLantern(Vector3.new(cx + toward * 4.2, 5, cz + 7.4))
end

-- Two-tier pagoda roof above the temple.
local function pagoda()
	local wood = Color3.fromRGB(40, 32, 34)
	part({ size = Vector3.new(30, 0.8, 30), cframe = CFrame.new(0, 15.4, 0), color = wood, material = Enum.Material.WoodPlanks, name = "PagodaRoof1" })
	part({ size = Vector3.new(30.6, 0.25, 30.6), cframe = CFrame.new(0, 15.05, 0), color = Config.Colors.Gold, material = Enum.Material.CorrodedMetal, name = "PagodaTrim1", collide = false })
	part({ size = Vector3.new(21, 0.7, 21), cframe = CFrame.new(0, 18.6, 0), color = Color3.fromRGB(32, 28, 32), material = Enum.Material.WoodPlanks, name = "PagodaRoof2" })
	part({ size = Vector3.new(21.6, 0.22, 21.6), cframe = CFrame.new(0, 18.3, 0), color = Config.Colors.Gold, material = Enum.Material.CorrodedMetal, name = "PagodaTrim2", collide = false })
	for _, corner in { { -14.4, -14.4 }, { 14.4, -14.4 }, { -14.4, 14.4 }, { 14.4, 14.4 } } do
		local w = wedge(Vector3.new(4, 2.4, 4), CFrame.new(corner[1], 16.6, corner[2]) * CFrame.Angles(0, math.rad(45), 0), wood, Enum.Material.WoodPlanks)
		w.CanCollide = false
	end
	part({ size = Vector3.new(1.1, 3.6, 1.1), cframe = CFrame.new(0, 20.8, 0), color = Config.Colors.Gold, material = Enum.Material.CorrodedMetal, name = "PagodaFinial", collide = false })
	-- Hanging lanterns under the lower roof.
	for _, corner in { { -9, -9 }, { 9, -9 }, { -9, 9 }, { 9, 9 } } do
		local chain = part({ size = Vector3.new(0.1, 2.6, 0.1), cframe = CFrame.new(corner[1], 13.6, corner[2]), color = Config.Colors.Metal, material = Enum.Material.Metal, name = "LanternChain", collide = false, shadow = false })
		local lantern = part({ size = Vector3.new(1.1, 1.4, 1.1), cframe = CFrame.new(corner[1], 12.1, corner[2]), color = Config.Colors.Ember, material = Enum.Material.Neon, name = "HangingLantern", collide = false, shadow = false, transparency = 0.1 })
		lightAt(lantern, Color3.fromRGB(255, 168, 96), 20, 1.3, false)
		chain.CastShadow = false
	end
end

-- Wall banners and the temple sigil.
local function banners()
	local cloth = Color3.fromRGB(48, 26, 30)
	for _, side in { { -20, -45.6, 0 }, { 20, -45.6, 0 }, { -20, 45.6, 0 }, { 20, 45.6, 0 } } do
		part({ size = Vector3.new(5.4, 7.5, 0.18), cframe = CFrame.new(side[1], 9, side[2]), color = cloth, material = Enum.Material.Fabric, name = "Banner", collide = false })
		part({ size = Vector3.new(5.6, 0.3, 0.25), cframe = CFrame.new(side[1], 12.75, side[2]), color = Config.Colors.Gold, material = Enum.Material.Metal, name = "BannerRod", collide = false })
		part({ size = Vector3.new(3.4, 0.18, 0.22), cframe = CFrame.new(side[1], 9, side[2] - 0.14), color = Config.Colors.Gold, material = Enum.Material.Neon, name = "BannerMark", collide = false, shadow = false })
	end
end

local function templeSigil()
	for i, radius in { 4.2, 6.8, 9.4 } do
		local ringPart = part({
			size = Vector3.new(0.08, radius * 2, radius * 2),
			cframe = CFrame.new(0, 1.56 + i * 0.01, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color = Config.Colors.Gold,
			material = Enum.Material.Neon,
			name = "TempleSigil",
			collide = false,
			shadow = false,
			transparency = 0.62,
			shape = Enum.PartType.Cylinder,
		})
		ringPart.CanQuery = false
	end
end

-- Slow falling ash over the whole arena.
local function ashFall()
	local anchor = part({
		size = Vector3.new(2, 2, 2),
		cframe = CFrame.new(0, 58, 0),
		color = Color3.new(0, 0, 0),
		material = Enum.Material.SmoothPlastic,
		name = "AshAnchor",
		transparency = 1,
		collide = false,
		shadow = false,
	})
	anchor.CanQuery = false
	local ash = Instance.new("ParticleEmitter")
	ash.Name = "Ash"
	ash.Texture = TextureAssets.sprite("ash_flake", "rbxasset://textures/particles/smoke_main.dds")
	ash.Color = ColorSequence.new(Color3.fromRGB(150, 148, 156), Color3.fromRGB(92, 90, 100))
	ash.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	ash.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.8, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	ash.Lifetime = NumberRange.new(14, 22)
	ash.Speed = NumberRange.new(1.5, 3.5)
	ash.SpreadAngle = Vector2.new(180, 180)
	ash.Rate = 70
	ash.Acceleration = Vector3.new(1.4, -2.2, 0.6)
	ash.LightInfluence = 0.5
	ash.Parent = anchor
end

function Arena.build()
	local existing = Workspace:FindFirstChild("Arena")
	if existing then
		existing:Destroy()
	end
	arenaFolder = Instance.new("Folder")
	arenaFolder.Name = "Arena"
	arenaFolder.Parent = Workspace
	folder = Instance.new("Folder")
	folder.Name = "Stonework"
	folder.Parent = arenaFolder
	barrels = {}
	vents = {}

	lighting()

	local halfX, halfZ = Config.Arena.HalfX, Config.Arena.HalfZ

	-- Ground: layered dark stone with a lighter combat lane.
	part({ size = Vector3.new(halfX * 2, 1, halfZ * 2), cframe = CFrame.new(0, -0.5, 0), color = Config.Colors.Stone, material = Enum.Material.Slate, name = "Floor", shadow = false })
	part({ size = Vector3.new(halfX * 2 - 8, 0.08, halfZ * 2 - 8), cframe = CFrame.new(0, 0.02, 0), color = Color3.fromRGB(45, 47, 55), material = Enum.Material.Cobblestone, name = "Lane", shadow = false, collide = false })
	for i = -5, 5 do
		part({
			size = Vector3.new(2.6, 0.05, halfZ * 2 - 10),
			cframe = CFrame.new(i * 9.6, 0.035, 0),
			color = Color3.fromRGB(36, 38, 45),
			material = Enum.Material.Cobblestone,
			collide = false,
			shadow = false,
		})
	end

	-- Outer walls.
	local wallCol = Color3.fromRGB(30, 32, 39)
	part({ size = Vector3.new(halfX * 2 + 4, Config.Arena.WallHeight, 2), cframe = CFrame.new(0, Config.Arena.WallHeight * 0.5, -halfZ - 1), color = wallCol, material = Enum.Material.Cobblestone, name = "WallNorth" })
	part({ size = Vector3.new(halfX * 2 + 4, Config.Arena.WallHeight, 2), cframe = CFrame.new(0, Config.Arena.WallHeight * 0.5, halfZ + 1), color = wallCol, material = Enum.Material.Cobblestone, name = "WallSouth" })
	part({ size = Vector3.new(2, Config.Arena.WallHeight, halfZ * 2), cframe = CFrame.new(-halfX - 1, Config.Arena.WallHeight * 0.5, 0), color = wallCol, material = Enum.Material.Cobblestone, name = "WallWest" })
	part({ size = Vector3.new(2, Config.Arena.WallHeight, halfZ * 2), cframe = CFrame.new(halfX + 1, Config.Arena.WallHeight * 0.5, 0), color = wallCol, material = Enum.Material.Cobblestone, name = "WallEast" })
	for _, side in { { 0, -halfZ - 2.4 }, { 0, halfZ + 2.4 }, { -halfX - 2.4, 0 }, { halfX + 2.4, 0 } } do
		part({ size = Vector3.new(4, 0.5, 4), cframe = CFrame.new(side[1], Config.Arena.WallHeight, side[2]), color = Config.Colors.Gold, material = Enum.Material.CorrodedMetal, name = "WallTrim", collide = false })
	end

	-- Four low district walls with lanes and jumpable gaps.
	local lowCol = Color3.fromRGB(27, 29, 35)
	local function lowWall(x: number, z: number, sx: number, sz: number)
		local wall = part({ size = Vector3.new(sx, 4.4, sz), cframe = CFrame.new(x, 2.2, z), color = lowCol, material = Enum.Material.Slate, name = "LowWall" })
		part({ size = Vector3.new(sx + 0.4, 0.35, sz + 0.4), cframe = CFrame.new(x, 4.5, z), color = Config.Colors.StoneLight, material = Enum.Material.Concrete, name = "LowWallCap", collide = false })
		return wall
	end
	lowWall(-26, -22, 22, 2)
	lowWall(26, -22, 22, 2)
	lowWall(-26, 22, 22, 2)
	lowWall(26, 22, 22, 2)
	lowWall(-26, -8, 2, 12)
	lowWall(26, -8, 2, 12)
	lowWall(-26, 8, 2, 12)
	lowWall(26, 8, 2, 12)
	lowWall(-40, 0, 14, 2)
	lowWall(40, 0, 14, 2)
	lowWall(-8, 0, 2, 10)
	lowWall(8, 0, 2, 10)

	-- Central temple platform with stairs.
	part({ size = Vector3.new(32, 0.5, 32), cframe = CFrame.new(0, 0.25, 0), color = Color3.fromRGB(38, 40, 47), material = Enum.Material.Cobblestone, name = "TempleStep1" })
	part({ size = Vector3.new(29, 0.5, 29), cframe = CFrame.new(0, 0.75, 0), color = Color3.fromRGB(42, 44, 51), material = Enum.Material.Cobblestone, name = "TempleStep2" })
	part({ size = Vector3.new(26, 0.5, 26), cframe = CFrame.new(0, 1.25, 0), color = Config.Colors.StoneLight, material = Enum.Material.Slate, name = "TemplePlatform" })
	part({ size = Vector3.new(20, 0.06, 20), cframe = CFrame.new(0, 1.52, 0), color = Config.Colors.Gold, material = Enum.Material.Metal, name = "TempleInlay", transparency = 0.55, shadow = false, collide = false })
	for _, corner in { { -10, -10 }, { 10, -10 }, { -10, 10 }, { 10, 10 } } do
		local pillar = part({ size = Vector3.new(1.7, 11, 1.7), cframe = CFrame.new(corner[1], 7, corner[2]), color = Color3.fromRGB(48, 50, 58), material = Enum.Material.Slate, name = "TemplePillar" })
		pillar.CastShadow = true
		part({ size = Vector3.new(2.4, 0.5, 2.4), cframe = CFrame.new(corner[1], 12.3, corner[2]), color = Config.Colors.StoneDark, material = Enum.Material.Concrete, name = "PillarCap" })
	end
	part({ size = Vector3.new(24, 0.9, 2.2), cframe = CFrame.new(0, 12.9, -10), color = Color3.fromRGB(35, 30, 32), material = Enum.Material.WoodPlanks, name = "TempleBeam" })
	part({ size = Vector3.new(24, 0.9, 2.2), cframe = CFrame.new(0, 12.9, 10), color = Color3.fromRGB(35, 30, 32), material = Enum.Material.WoodPlanks, name = "TempleBeam" })
	part({ size = Vector3.new(2.2, 0.9, 24), cframe = CFrame.new(-10, 13.5, 0), color = Color3.fromRGB(35, 30, 32), material = Enum.Material.WoodPlanks, name = "TempleBeam" })
	part({ size = Vector3.new(2.2, 0.9, 24), cframe = CFrame.new(10, 13.5, 0), color = Color3.fromRGB(35, 30, 32), material = Enum.Material.WoodPlanks, name = "TempleBeam" })

	-- Torii gates.
	torii(Vector3.new(0, 0, -36), -1)
	torii(Vector3.new(0, 0, 36), 1)
	torii(Vector3.new(-44, 0, 0), 0)
	torii(Vector3.new(44, 0, 0), 0)

	-- Lanterns, braziers, spawn pads.
	stoneLantern(Vector3.new(-13, 0, -13))
	stoneLantern(Vector3.new(13, 0, -13))
	stoneLantern(Vector3.new(-13, 0, 13))
	stoneLantern(Vector3.new(13, 0, 13))
	stoneLantern(Vector3.new(-38, 0, -36))
	stoneLantern(Vector3.new(38, 0, -36))
	stoneLantern(Vector3.new(-38, 0, 36))
	stoneLantern(Vector3.new(38, 0, 36))
	brazier(Vector3.new(-22, 0, -36))
	brazier(Vector3.new(22, 0, -36))
	brazier(Vector3.new(-22, 0, 36))
	brazier(Vector3.new(22, 0, 36))

	for _, spawn in Config.Spawns do
		spawnPad(spawn)
	end

	-- Trees and bamboo at the edges.
	tree(Vector3.new(-48, 0, -20), 1.15)
	tree(Vector3.new(-49, 0, 20), 0.95)
	tree(Vector3.new(48, 0, -20), 1.05)
	tree(Vector3.new(49, 0, 18), 1.2)
	tree(Vector3.new(-24, 0, 40), 1.0)
	tree(Vector3.new(24, 0, 40), 1.1)
	tree(Vector3.new(-44, 0, 30), 0.85)
	tree(Vector3.new(44, 0, 32), 0.9)
	bamboo(Vector3.new(-51, 0, -4))
	bamboo(Vector3.new(51, 0, 2))
	bamboo(Vector3.new(-36, 0, -42))
	bamboo(Vector3.new(36, 0, 42))

	-- Cover crates.
	crate(Vector3.new(-34, 0, -12), 3.4)
	crate(Vector3.new(34, 0, -12), 3.2)
	crate(Vector3.new(-34, 0, 12), 3.6)
	crate(Vector3.new(34, 0, 12), 3.4)
	crate(Vector3.new(-14, 0, 30), 3.0)
	crate(Vector3.new(14, 0, -30), 3.0)
	crate(Vector3.new(-30, 0, 30), 3.8)
	crate(Vector3.new(30, 0, -30), 3.8)

	-- Barrels.
	for _, pos in Config.Barrels do
		barrel(pos)
	end

	-- Elevated terraces, pagoda, banners, sigil and ash.
	terrace(-46, 0, 1)
	terrace(46, 0, -1)
	pagoda()
	banners()
	templeSigil()
	ashFall()

	-- Flame vents.
	local ventData = {}
	for _, pos in Config.Vents do
		table.insert(ventData, ventGrate(pos))
	end
	Arena.lastVentData = ventData

	moon()

	Workspace:SetAttribute("ArenaBuilt", true)

	return {
		folder = arenaFolder,
		spawns = Config.Spawns,
		barrels = barrels,
		ventData = ventData,
	}
end

-- Applies damage to barrels near a point and returns explosion positions.
function Arena.damageBarrels(position: Vector3, radius: number, damage: number): { Vector3 }
	local explosions = {}
	for _, b in barrels do
		if b and b.Parent and (b:GetAttribute("Hp") or 0) > 0 then
			if (b.Position - position).Magnitude <= radius + 2.8 then
				local hp = (b:GetAttribute("Hp") or 0) - damage
				b:SetAttribute("Hp", hp)
				if hp <= 0 then
					table.insert(explosions, b.Position)
					b.Transparency = 1
					b.CanCollide = false
					b.CanQuery = false
					local band = b:FindFirstChild("BarrelBand")
					if band then
						band.Transparency = 1
					end
					task.delay(24, function()
						if b.Parent then
							b:SetAttribute("Hp", 40)
							b.Transparency = 0
							b.CanCollide = true
							b.CanQuery = true
							if band and band.Parent then
								band.Transparency = 0
							end
						end
					end)
				end
			end
		end
	end
	return explosions
end

-- Timed flame vents. onDamage(position, radius, damage) is injected by combat.
function Arena.setVentMul(multiplier: number)
	Arena.ventMul = math.clamp(multiplier or 1, 0.2, 4)
end

function Arena.startHazards(onDamage, onWarn)
	for index, vent in Arena.lastVentData or {} do
		task.spawn(function()
			task.wait(2 + index * 1.3)
			while vent.grate.Parent do
				vent.ring.Transparency = 0.35
				vent.ring.Color = Color3.fromRGB(255, 96, 48)
				local center = vent.pos + Vector3.new(0, 1, 0)
				local radius = 6.5
				local warningTime = 0.75
				onWarn(center, radius, warningTime)
				task.wait(warningTime)
				if not vent.grate.Parent then
					break
				end
				vent.ring.Transparency = 0
				vent.fire.Rate = 120
				vent.light.Brightness = 3
				for tickIndex = 1, 4 do
					onDamage(center, radius, 14, tickIndex == 1)
					task.wait(0.28)
				end
				vent.fire.Rate = 0
				vent.light.Brightness = 0
				vent.ring.Transparency = 1
				task.wait((3.2 + math.random() * 2.4) / (Arena.ventMul or 1))
			end
		end)
	end
end

function Arena.setVentData(data)
	Arena.lastVentData = data
end

return Arena
