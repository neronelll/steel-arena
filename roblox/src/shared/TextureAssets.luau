--!strict
-- The project owner can fill these MaterialService attributes after importing
-- maps or sprites. A missing ID leaves the bundled/native fallback active.
local MaterialService = game:GetService("MaterialService")

local TextureAssets = {}

function TextureAssets.uri(id: string): string?
	local value = MaterialService:GetAttribute("SteelTexture_" .. id)
	local assetId
	if type(value) == "number" and value > 0 and value < 1e17 and value % 1 == 0 then
		assetId = string.format("%.0f", value)
	elseif type(value) == "string" then
		assetId = string.match(value, "^rbxassetid://([1-9]%d*)$") or string.match(value, "^([1-9]%d*)$")
	end
	return if assetId then "rbxassetid://" .. assetId else nil
end

function TextureAssets.sprite(id: string, fallback: string): string
	return TextureAssets.uri(id) or fallback
end

return TextureAssets
