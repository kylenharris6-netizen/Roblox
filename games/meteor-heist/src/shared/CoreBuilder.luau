--!strict
-- ReplicatedStorage > Shared > CoreBuilder [ModuleScript]
-- Turns a Core's data recipe into a Model of primitives: inner Neon sphere, shell, rings, spikes, orbiters,
-- a PointLight and an aura. No meshes. Every part is welded to the inner sphere (the PrimaryPart), which is
-- anchored; whoever carries the Core unanchors it. Parts never collide or take part in queries.

local CoreCatalog = require(script.Parent.Config.CoreCatalog)
local Mutations = require(script.Parent.Config.Mutations)

local CoreBuilder = {}

local INNER_SCALE = 0.55
local RING_THICKNESS = 0.18
local SPIKE_THICKNESS = 0.22
local SPIKE_LENGTH_SCALE = 0.55
local ORBITER_SCALE = 0.16
local GOLDEN_ANGLE = math.pi * (3 - math.sqrt(5))

local function styled(part: BasePart, color: Color3, material: Enum.Material, transparency: number)
	part.Color = color
	part.Material = material
	part.Transparency = transparency
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function weld(part: BasePart, to: BasePart)
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = to
	joint.Part1 = part
	joint.Parent = part
end

local function addPart(model: Model, inner: BasePart, part: BasePart, name: string, cframe: CFrame)
	part.Name = name
	part.CFrame = cframe
	part.Parent = model
	weld(part, inner)
end

-- Evenly spread unit directions over a sphere (Fibonacci lattice).
local function sphereDirection(index: number, count: number): Vector3
	local y = 1 - (index - 0.5) * 2 / count
	local radius = math.sqrt(math.max(0, 1 - y * y))
	local theta = GOLDEN_ANGLE * index
	return Vector3.new(math.cos(theta) * radius, y, math.sin(theta) * radius)
end

-- Builds the Core model centred on `origin` (default: world origin). mutation is "Normal" or a Mutations name.
function CoreBuilder.build(coreId: string, mutation: string, origin: CFrame?): Model
	local core = CoreCatalog.get(coreId)
	assert(core, `CoreBuilder: unknown core '{coreId}'`)
	assert(Mutations.isValid(mutation), `CoreBuilder: unknown mutation '{mutation}'`)
	local recipe = core.Recipe
	local center = origin or CFrame.new()
	local mutated = if mutation == Mutations.Normal then nil else Mutations.ByName[mutation]

	local model = Instance.new("Model")
	model.Name = core.Name
	model:SetAttribute("CoreId", core.Id)
	model:SetAttribute("Rarity", core.Rarity)
	model:SetAttribute("Mutation", mutation)

	local inner = Instance.new("Part")
	inner.Shape = Enum.PartType.Ball
	inner.Size = Vector3.one * (recipe.Size * INNER_SCALE)
	styled(inner, recipe.CoreColor, Enum.Material.Neon, 0)
	inner.Anchored = true
	inner.Name = "Inner"
	inner.CFrame = center
	inner.Parent = model
	model.PrimaryPart = inner

	local shellMaterial = if mutated then mutated.ShellMaterial else recipe.ShellMaterial
	local shellColor = if mutated then mutated.ShellColor else recipe.AccentColor
	local shell = Instance.new("Part")
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.one * recipe.Size
	styled(shell, shellColor, shellMaterial, recipe.ShellTransparency)
	addPart(model, inner, shell, "Shell", center)

	local accent = if mutated then mutated.ShellColor else recipe.AccentColor
	for i = 1, recipe.Rings do
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		-- A Cylinder's axis is X, so the flat face is YZ: thin along X, wide along Y and Z.
		local diameter = recipe.Size * (1.25 + 0.2 * i)
		ring.Size = Vector3.new(RING_THICKNESS, diameter, diameter)
		styled(ring, accent, Enum.Material.Neon, 0.15)
		local tilt = CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(math.rad(35 * i), math.rad(60 * i), 0)
		addPart(model, inner, ring, `Ring{i}`, center * tilt)
	end

	for i = 1, recipe.Spikes do
		local direction = sphereDirection(i, recipe.Spikes)
		local length = recipe.Size * SPIKE_LENGTH_SCALE
		local spike = Instance.new("Part")
		spike.Size = Vector3.new(SPIKE_THICKNESS, SPIKE_THICKNESS, length)
		styled(spike, recipe.CoreColor, Enum.Material.Neon, 0)
		local tip = center.Position + direction * (recipe.Size / 2 + length / 2 - 0.1)
		addPart(model, inner, spike, `Spike{i}`, CFrame.lookAt(tip, tip + direction))
	end

	for i = 1, recipe.Orbiters do
		local angle = (i - 1) * (2 * math.pi / recipe.Orbiters)
		local orbiter = Instance.new("Part")
		orbiter.Shape = Enum.PartType.Ball
		orbiter.Size = Vector3.one * (recipe.Size * ORBITER_SCALE)
		styled(orbiter, accent, Enum.Material.Neon, 0)
		local offset = Vector3.new(math.cos(angle), 0.35 * math.sin(angle * 2), math.sin(angle)) * (recipe.Size * 0.95)
		addPart(model, inner, orbiter, `Orbiter{i}`, center * CFrame.new(offset))
	end

	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = recipe.CoreColor
	light.Range = recipe.LightRange
	light.Brightness = 2
	light.Shadows = false
	light.Parent = inner

	if recipe.Aura then
		local aura = Instance.new("ParticleEmitter")
		aura.Name = "Aura"
		aura.Color = ColorSequence.new(if mutated then mutated.ShellColor else recipe.CoreColor)
		aura.LightEmission = 1
		aura.Rate = 12
		aura.Lifetime = NumberRange.new(0.8, 1.4)
		aura.Speed = NumberRange.new(0.5, 1.5)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, recipe.Size * 0.18),
			NumberSequenceKeypoint.new(1, 0),
		})
		aura.Transparency = NumberSequence.new(0.2, 1)
		aura.Parent = inner
	end

	return model
end

return CoreBuilder
