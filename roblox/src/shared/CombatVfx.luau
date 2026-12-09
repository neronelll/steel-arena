--!strict
-- The server owns areas and impact times. Clients use the same dimensions for warnings.
local CombatVfx = {}

CombatVfx.Radius = table.freeze({
	EmberTechnique = 6.2,
	EmberUltimate = 8.5,
	ShadowUltimate = 8,
})

CombatVfx.JadeHalfWidth = 2.8
CombatVfx.SpecterArc = 0.75
CombatVfx.MinLength = 0.05

export type WarningShape = "circle" | "line" | "sector"

export type Warning = {
	shape: WarningShape,
	pos: Vector3,
	to: Vector3?,
	dir: Vector3?,
	radius: number?,
	halfWidth: number?,
	angle: number?,
	impactAt: number,
	duration: number,
	model: Model?,
	follow: boolean?,
}

function CombatVfx.crescentRadius(hitIndex: number): number
	return 6.5 + hitIndex * 2.1
end

function CombatVfx.specterDirection(direction: Vector3, hitIndex: number): Vector3
	return CFrame.Angles(0, (hitIndex - 2) * 0.55, 0) * direction
end

function CombatVfx.flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function CombatVfx.flatDirection(vector: Vector3): Vector3
	local flat = CombatVfx.flat(vector)
	if flat.Magnitude <= CombatVfx.MinLength then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

function CombatVfx.lineContains(from: Vector3, to: Vector3, position: Vector3, halfWidth: number): boolean
	local flat = CombatVfx.flat(to - from)
	local length = flat.Magnitude
	if length < CombatVfx.MinLength then
		return false
	end
	local direction = flat / length
	local delta = CombatVfx.flat(position - from)
	local along = delta:Dot(direction)
	return along >= 0 and along <= length and (delta - direction * along).Magnitude <= halfWidth
end

function CombatVfx.makeWarning(shape: WarningShape, position: Vector3, serverTime: number, duration: number, model: Model?): Warning
	return {
		shape = shape,
		pos = position,
		impactAt = serverTime + duration,
		duration = duration,
		model = model,
	}
end

function CombatVfx.warningProgress(impactAt: number, duration: number, serverTime: number): number
	if duration <= 0 then
		return 1
	end
	return math.clamp(1 - (impactAt - serverTime) / duration, 0, 1)
end

return CombatVfx
