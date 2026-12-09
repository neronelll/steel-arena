--!nonstrict
-- Local albedo overlays backed by a shared EditableImage per material.
-- An owner can supply an uploaded image ID through MaterialService attributes.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Catalog = require(script.Parent.SurfaceCatalog)
local TextureAssets = require(ReplicatedStorage:WaitForChild("Shared").TextureAssets)
local AtlasSource = script.Parent.AtlasData
local Atlas = require(AtlasSource)

local SurfaceTextures = {}
local watched = {}
local work = {}
local overlays = setmetatable({}, { __mode = "k" })
local queued = setmetatable({}, { __mode = "k" })
local panels = setmetatable({}, { __mode = "k" })
local cache = {}
local registered = false
local enabled = true
local wakeConnection
local disabledReason
local WHITE = Color3.new(1, 1, 1)
local cursor = 1

local FOLDERS = {
	Arena = Catalog.arena,
	Fighters = Catalog.fighter,
}

local function createPixels(id)
	local module = AtlasSource:FindFirstChild(id)
	if not module or not module:IsA("ModuleScript") then
		return nil
	end
	local encoded = require(module)
	local compressed = EncodingService:Base64Decode(buffer.fromstring(encoded))
	local mode = Enum.CompressionAlgorithm.Zstd
	local expectedSize = Atlas.Size * Atlas.Size * 4
	if EncodingService:GetDecompressedBufferSize(compressed, mode) ~= expectedSize then
		error("Invalid atlas tile size for " .. id)
	end
	local pixels = EncodingService:DecompressBuffer(compressed, mode)
	if buffer.len(pixels) ~= expectedSize then
		error("Invalid atlas tile buffer for " .. id)
	end
	local size = Vector2.new(Atlas.Size, Atlas.Size)
	local image = AssetService:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	local ok, content = pcall(function()
		image:WritePixelsBuffer(Vector2.zero, size, pixels)
		return Content.fromObject(image)
	end)
	if not ok then
		image:Destroy()
		error(content)
	end
	return { content = content, image = image }
end

local function contentFor(id)
	local existing = cache[id]
	if existing ~= nil then
		return existing and existing.content
	end
	local ok, record = pcall(function()
		local uri = TextureAssets.uri(id)
		if uri then
			return { content = Content.fromUri(uri) }
		end
		if disabledReason then
			return nil
		end
		return createPixels(id)
	end)
	if not ok or not record then
		cache[id] = false
		if not ok and not disabledReason then
			disabledReason = tostring(record)
			if RunService:IsStudio() then
				warn("STEEL ARENA textures use native materials because the embedded atlas is unavailable:", disabledReason)
			end
		end
		return nil
	end
	cache[id] = record
	return record.content
end

local function syncAlpha(part, entry)
	local visible = (1 - part.Transparency) * (1 - part.LocalTransparencyModifier)
	local opacity = if enabled then (1 - entry.recipe.transparency) * visible else 0
	local color = WHITE:Lerp(part.Color, entry.recipe.colorMix)
	for _, texture in entry.faces do
		texture.Transparency = 1 - opacity
		if entry.recipe.colorMix > 0 then
			texture.Color3 = color
		end
	end
end

local function applyPart(part, folder, resolver)
	if overlays[part] or not part:IsDescendantOf(folder) then
		return
	end
	local recipe = resolver(part)
	if not recipe then
		return
	end
	local content = contentFor(recipe.id)
	if not content then
		return
	end
	local entry = { recipe = recipe, faces = table.create(#recipe.faces) }
	local success = pcall(function()
		for _, face in recipe.faces do
			local texture = Instance.new("Texture")
			table.insert(entry.faces, texture)
			texture.Name = "SteelSurface"
			texture.Face = face
			texture.ColorMapContent = content
			texture.StudsPerTileU = recipe.tile
			texture.StudsPerTileV = recipe.tile
			texture.Transparency = 1
			texture.Parent = part
		end
	end)
	if not success then
		for _, texture in entry.faces do
			texture:Destroy()
		end
		return
	end
	overlays[part] = entry
	syncAlpha(part, entry)
	part:GetPropertyChangedSignal("Transparency"):Connect(function()
		syncAlpha(part, entry)
	end)
	if folder.Name == "Fighters" then
		part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
			syncAlpha(part, entry)
		end)
		if recipe.colorMix > 0 then
			part:GetPropertyChangedSignal("Color"):Connect(function()
				syncAlpha(part, entry)
			end)
		end
	end
end

local function cutoff()
	if wakeConnection then
		wakeConnection:Disconnect()
		wakeConnection = nil
	end
end

local function process()
	if not enabled then
		return
	end
	for _ = 1, 12 do
		local item = work[cursor]
		if not item then
			table.clear(work)
			cursor = 1
			cutoff()
			return
		end
		cursor += 1
		queued[item.part] = nil
		if watched[item.folder] then
			applyPart(item.part, item.folder, item.resolver)
		end
	end
	-- Compact long queues without shifting on each item.
	if cursor > 160 and cursor > #work / 2 then
		local remaining = #work - cursor + 1
		table.move(work, cursor, #work, 1)
		for index = remaining + 1, #work do
			work[index] = nil
		end
		cursor = 1
	end
end

local function enqueue(part, folder, resolver)
	if not part:IsA("BasePart") or queued[part] or overlays[part] then
		return
	end
	queued[part] = true
	table.insert(work, { part = part, folder = folder, resolver = resolver })
end

local function resume()
	if enabled and not wakeConnection and #work >= cursor then
		wakeConnection = RunService.Heartbeat:Connect(process)
	end
end

local function watch(folder)
	local resolver = FOLDERS[folder.Name]
	if not resolver or watched[folder] then
		return
	end
	watched[folder] = folder.DescendantAdded:Connect(function(instance)
		enqueue(instance, folder, resolver)
		resume()
	end)
	for _, instance in folder:GetDescendants() do
		enqueue(instance, folder, resolver)
	end
	resume()
end

function SurfaceTextures.decoratePanel(parent: GuiObject, id: string, opacity: number, scale: number)
	local image = Instance.new("ImageLabel")
	image.Name = "SteelPanelGrain"
	image.BackgroundTransparency = 1
	image.ImageTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.ScaleType = Enum.ScaleType.Tile
	image.TileSize = UDim2.fromOffset(scale, scale)
	image.Active = false
	image.ZIndex = parent.ZIndex
	image.Parent = parent
	panels[image] = { id = id, opacity = opacity }
	local function apply()
		if not image.Parent then
			return
		end
		local content = if enabled then contentFor(id) else nil
		if content then
			image.ImageContent = content
		end
		image.ImageTransparency = if content then 1 - opacity else 1
	end
	task.defer(function()
		pcall(apply)
	end)
	return image
end

function SurfaceTextures.setEnabled(value: boolean)
	if enabled == value then
		return
	end
	enabled = value
	for part, entry in overlays do
		syncAlpha(part, entry)
	end
	for image, spec in panels do
		if image.Parent then
			pcall(function()
				local content = if enabled then contentFor(spec.id) else nil
				if content then
					image.ImageContent = content
				end
				image.ImageTransparency = if content then 1 - spec.opacity else 1
			end)
		end
	end
	if enabled then
		resume()
	else
		cutoff()
	end
end

function SurfaceTextures.start()
	if registered then
		return
	end
	registered = true
	Workspace.ChildAdded:Connect(watch)
	Workspace.ChildRemoved:Connect(function(folder)
		local connection = watched[folder]
		if connection then
			connection:Disconnect()
			watched[folder] = nil
		end
	end)
	for name in FOLDERS do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			watch(folder)
		end
	end
end

return SurfaceTextures
