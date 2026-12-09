--!nonstrict
-- Builds the common Assassin rig. Armor, cloth and weapon shapes are procedural.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Builds = require(Shared.Builds)

local CharacterFactory = {}

local function bodyPart(model: Model, name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = false
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function weld(a: BasePart, b: BasePart, name: string?)
	local w = Instance.new("WeldConstraint")
	w.Name = name or "Weld"
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function motor(model: Model, name: string, part0: BasePart, part1: BasePart, c0: CFrame, c1: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = c0
	m.C1 = c1
	m.Parent = part0
	return m
end

local function decor(model: Model, parent: BasePart, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
	local p = bodyPart(model, name, size, color, material)
	p.CFrame = parent.CFrame * offset
	weld(parent, p)
	return p
end

-- Weapon shapes. Every blade carries an emissive trim in the build color.
local function makeWeapon(model: Model, arm: BasePart, stats, side: number, main: boolean)
	local build = stats.build
	local s = stats.scale
	local color = build.color
	local metal = Color3.fromRGB(150, 156, 170)
	local dark = Color3.fromRGB(36, 38, 45)
	local hand = arm.CFrame * CFrame.new(0, -0.95 * s, 0) * CFrame.Angles(math.rad(-18), 0, 0)

	local weapon = Instance.new("Model")
	weapon.Name = main and "Weapon" or "Offhand"
	weapon.Parent = model

	local function wpart(name: string, size: Vector3, cf: CFrame, mat: Enum.Material, col: Color3, neon: boolean?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.Material = mat
		p.Color = col
		if neon then
			p.Material = Enum.Material.Neon
		end
		p.Parent = weapon
		weld(p, arm, "GripWeld")
		return p
	end

	local shape = build.shape
	local blade: Part
	local trim: Part

	if shape == "katana" then
		wpart("Handle", Vector3.new(0.17, 1.15, 0.17) * s, hand, Enum.Material.Fabric, dark)
		wpart("Guard", Vector3.new(0.62, 0.1, 0.62) * s, hand * CFrame.new(0, 0.58 * s, 0), Enum.Material.Metal, Color3.fromRGB(104, 96, 84))
		blade = wpart("Blade", Vector3.new(0.13, 3.2, 0.28) * s, hand * CFrame.Angles(math.rad(-32), 0, 0) * CFrame.new(0, 2.1 * s, 0), Enum.Material.Metal, metal)
		trim = wpart("BladeTrim", Vector3.new(0.05, 3.2, 0.3) * s, blade.CFrame * CFrame.new(0, 0, 0.02), Enum.Material.Neon, color, true)
	elseif shape == "twin" then
		wpart("Handle", Vector3.new(0.15, 1.1, 0.15) * s, hand, Enum.Material.Fabric, dark)
		wpart("Guard", Vector3.new(0.5, 0.1, 0.5) * s, hand * CFrame.new(0, 0.55 * s, 0), Enum.Material.Metal, Color3.fromRGB(96, 103, 118))
		blade = wpart("Blade", Vector3.new(0.11, 2.9, 0.24) * s, hand * CFrame.Angles(math.rad(-38), 0, math.rad(side * 12)) * CFrame.new(0, 1.95 * s, 0), Enum.Material.Metal, metal)
		trim = wpart("BladeTrim", Vector3.new(0.045, 2.9, 0.26) * s, blade.CFrame, Enum.Material.Neon, color, true)
	elseif shape == "greatsword" then
		wpart("Handle", Vector3.new(0.24, 1.6, 0.24) * s, hand, Enum.Material.Fabric, dark)
		wpart("Guard", Vector3.new(0.95, 0.16, 0.5) * s, hand * CFrame.new(0, 0.8 * s, 0), Enum.Material.Metal, Color3.fromRGB(82, 76, 68))
		blade = wpart("Blade", Vector3.new(0.55, 4.2, 0.18) * s, hand * CFrame.Angles(math.rad(-26), 0, 0) * CFrame.new(0, 3.0 * s, 0), Enum.Material.Metal, Color3.fromRGB(130, 134, 145))
		trim = wpart("BladeTrim", Vector3.new(0.1, 4.0, 0.2) * s, blade.CFrame, Enum.Material.Neon, color, true)
	elseif shape == "nodachi" then
		wpart("Handle", Vector3.new(0.15, 1.7, 0.15) * s, hand, Enum.Material.Fabric, dark)
		wpart("Guard", Vector3.new(0.56, 0.1, 0.42) * s, hand * CFrame.new(0, 0.85 * s, 0), Enum.Material.Metal, Color3.fromRGB(74, 82, 102))
		blade = wpart("Blade", Vector3.new(0.11, 4.8, 0.19) * s, hand * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 3.0 * s, 0), Enum.Material.Metal, Color3.fromRGB(166, 174, 192))
		trim = wpart("BladeTrim", Vector3.new(0.05, 4.8, 0.2) * s, blade.CFrame, Enum.Material.Neon, color, true)
	else -- fan: five throwing blades around the grip
		wpart("Handle", Vector3.new(0.18, 0.9, 0.18) * s, hand, Enum.Material.Fabric, dark)
		for i = -2, 2 do
			local angle = math.rad(i * 17)
			local p = wpart(
				"Blade",
				Vector3.new(0.06, 2.1, 0.2) * s,
				hand * CFrame.Angles(0, 0, angle) * CFrame.new(0, 1.35 * s, 0),
				Enum.Material.Metal,
				metal
			)
			p:SetAttribute("Blade", true)
			local t = wpart(
				"BladeTrim",
				Vector3.new(0.025, 2.0, 0.21) * s,
				p.CFrame,
				Enum.Material.Neon,
				color,
				true
			)
			t:SetAttribute("Blade", true)
			if i == 0 then
				blade, trim = p, t
			end
		end
	end

	if blade then
		blade:SetAttribute("Blade", true)
	end
	if trim then
		trim:SetAttribute("Blade", true)
	end
	weapon.PrimaryPart = weapon:FindFirstChild("Handle")
	return weapon
end

function CharacterFactory.build(displayName: string, stats, loadout)
	local build = stats.build
	local s = stats.scale
	local model = Instance.new("Model")
	model.Name = "Fighter"

	local root = bodyPart(model, "HumanoidRootPart", Vector3.new(2, 2, 1) * s, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	root.Transparency = 1
	root.CanCollide = false
	root.CastShadow = false

	local torso = bodyPart(model, "Torso", Vector3.new(2, 2, 1) * s, build.color:Lerp(Color3.fromRGB(28, 30, 38), 0.82), Enum.Material.Fabric)
	torso.CanCollide = true
	torso.CFrame = root.CFrame
	motor(model, "RootJoint", root, torso, CFrame.new(), CFrame.new())

	local head = bodyPart(model, "Head", Vector3.new(1.35, 1.35, 1.35) * s, Color3.fromRGB(34, 36, 44), Enum.Material.SmoothPlastic)
	head.CFrame = root.CFrame * CFrame.new(0, 1.72 * s, 0)
	motor(model, "Neck", torso, head, CFrame.new(0, 1 * s, 0), CFrame.new(0, -0.68 * s, 0))

	local rightArm = bodyPart(model, "Right Arm", Vector3.new(1, 2, 1) * s, build.color:Lerp(Color3.fromRGB(24, 26, 33), 0.72), Enum.Material.Fabric)
	rightArm.CFrame = root.CFrame * CFrame.new(1.5 * s, 0, 0)
	motor(model, "Right Shoulder", torso, rightArm, CFrame.new(1 * s, 0.5 * s, 0), CFrame.new(-0.5 * s, 0.5 * s, 0))

	local leftArm = bodyPart(model, "Left Arm", Vector3.new(1, 2, 1) * s, build.color:Lerp(Color3.fromRGB(24, 26, 33), 0.72), Enum.Material.Fabric)
	leftArm.CFrame = root.CFrame * CFrame.new(-1.5 * s, 0, 0)
	motor(model, "Left Shoulder", torso, leftArm, CFrame.new(-1 * s, 0.5 * s, 0), CFrame.new(0.5 * s, 0.5 * s, 0))

	local rightLeg = bodyPart(model, "Right Leg", Vector3.new(1, 2, 1) * s, Color3.fromRGB(22, 24, 31), Enum.Material.Fabric)
	rightLeg.CFrame = root.CFrame * CFrame.new(0.55 * s, -2 * s, 0)
	motor(model, "Right Hip", torso, rightLeg, CFrame.new(0.55 * s, -1 * s, 0), CFrame.new(0, 1 * s, 0))

	local leftLeg = bodyPart(model, "Left Leg", Vector3.new(1, 2, 1) * s, Color3.fromRGB(22, 24, 31), Enum.Material.Fabric)
	leftLeg.CFrame = root.CFrame * CFrame.new(-0.55 * s, -2 * s, 0)
	motor(model, "Left Hip", torso, leftLeg, CFrame.new(-0.55 * s, -1 * s, 0), CFrame.new(0, 1 * s, 0))

	-- Mask, eyes, scarf and build trim.
	local mask = decor(model, head, "Mask", Vector3.new(1.1, 0.62, 0.08) * s, CFrame.new(0, -0.12 * s, -0.69 * s), Color3.fromRGB(14, 15, 20), Enum.Material.SmoothPlastic)
	decor(model, mask, "EyeLeft", Vector3.new(0.24, 0.07, 0.05) * s, CFrame.new(-0.25 * s, 0.1 * s, -0.05 * s), build.color, Enum.Material.Neon)
	decor(model, mask, "EyeRight", Vector3.new(0.24, 0.07, 0.05) * s, CFrame.new(0.25 * s, 0.1 * s, -0.05 * s), build.color, Enum.Material.Neon)

	decor(model, torso, "Collar", Vector3.new(1.25, 0.22, 0.55) * s, CFrame.new(0, 0.82 * s, -0.35 * s), build.color:Lerp(Color3.fromRGB(20, 20, 28), 0.35), Enum.Material.Fabric)
	decor(model, torso, "Belt", Vector3.new(2.1, 0.22, 1.08) * s, CFrame.new(0, -0.82 * s, 0), Color3.fromRGB(15, 15, 20), Enum.Material.Fabric)
	decor(model, torso, "BeltClasp", Vector3.new(0.34, 0.3, 0.1) * s, CFrame.new(0, -0.82 * s, -0.55 * s), build.color, Enum.Material.Neon)

	local scarf = decor(model, torso, "Scarf", Vector3.new(0.95, 0.16, 2.4) * s, CFrame.new(0, 1.02 * s, 0.55 * s) * CFrame.Angles(math.rad(-14), 0, 0), build.color:Lerp(Color3.fromRGB(20, 20, 27), 0.55), Enum.Material.Fabric)
	decor(model, scarf, "ScarfEdge", Vector3.new(1.0, 0.04, 2.4) * s, CFrame.new(0, -0.1 * s, 0), build.color, Enum.Material.Neon)

	decor(model, rightArm, "RightPauldron", Vector3.new(0.78, 0.5, 1.1) * s, CFrame.new(0, 0.62 * s, 0), build.color:Lerp(Color3.fromRGB(26, 27, 35), 0.45), Enum.Material.Metal)
	decor(model, leftArm, "LeftPauldron", Vector3.new(0.78, 0.5, 1.1) * s, CFrame.new(0, 0.62 * s, 0), build.color:Lerp(Color3.fromRGB(26, 27, 35), 0.45), Enum.Material.Metal)
	decor(model, rightLeg, "RightShin", Vector3.new(0.86, 0.55, 0.86) * s, CFrame.new(0, -0.62 * s, 0), Color3.fromRGB(28, 29, 36), Enum.Material.Metal)
	decor(model, leftLeg, "LeftShin", Vector3.new(0.86, 0.55, 0.86) * s, CFrame.new(0, -0.62 * s, 0), Color3.fromRGB(28, 29, 36), Enum.Material.Metal)

	-- Waist cloth for the heavier armors.
	if stats.armor.id ~= "light" then
		local cloth = decor(model, torso, "WaistCloth", Vector3.new(1.4, 2.2, 0.12) * s, CFrame.new(0, -1.9 * s, 0.52 * s), build.color:Lerp(Color3.fromRGB(22, 23, 30), 0.7), Enum.Material.Fabric)
		decor(model, cloth, "WaistTrim", Vector3.new(1.4, 0.12, 0.14) * s, CFrame.new(0, 1.02 * s, 0), build.color, Enum.Material.Neon)
	end

	-- Humanoid and joints.
	local humanoid = Instance.new("Humanoid")
	humanoid.Name = "Humanoid"
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.HipHeight = 0
	humanoid.WalkSpeed = stats.speed
	humanoid.JumpPower = 54
	humanoid.UseJumpPower = true
	humanoid.AutoRotate = true
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = stats.maxHp
	humanoid.Health = stats.maxHp
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = root

	-- Weapons: twin build gets a second blade on the left hand.
	local weapon = makeWeapon(model, rightArm, stats, 1, true)
	if build.shape == "twin" then
		makeWeapon(model, leftArm, stats, -1, false)
	end

	root.CFrame = CFrame.new(0, 3.2 * s, 0)
	model:PivotTo(CFrame.new(0, 3.2 * s, 0))

	-- Name tag (static).
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "NameTag"
	billboard.Size = UDim2.fromOffset(120, 22)
	billboard.StudsOffset = Vector3.new(0, 2.6 * s, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 90
	billboard.Adornee = head
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = displayName
	label.TextSize = 13
	label.TextColor3 = build.color:Lerp(Color3.new(1, 1, 1), 0.55)
	label.TextStrokeTransparency = 0.4
	label.Parent = billboard

	model:SetAttribute("BuildId", build.id)
	model:SetAttribute("ArmorId", stats.armor.id)
	model:SetAttribute("PassiveId", stats.passive.id)
	model:SetAttribute("DisplayName", displayName)
	model:SetAttribute("WeaponShape", build.shape)

	return model, weapon
end

return CharacterFactory
