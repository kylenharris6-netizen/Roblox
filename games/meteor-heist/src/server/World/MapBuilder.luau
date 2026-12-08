--!strict
-- ServerScriptService > Server > World > MapBuilder [ModuleScript]
-- Builds the whole map from code. Run it once from the Studio command bar so the result is saved in the place:
--   require(game.ServerScriptService.Server.World.MapBuilder).Build()
-- Build() is idempotent: it deletes the previous map, terrain and lighting effects first. PlotService calls
-- it at runtime only if the saved place has no map.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Config"):WaitForChild("Tuning"))
local MapLayout = require(Shared.Config:WaitForChild("MapLayout"))

local MapBuilder = {}

MapBuilder.MapName = "Map"
MapBuilder.Tags = {
	Plot = "Plot",
	Pedestal = "Pedestal",
	MeteorZone = "MeteorZone",
	Collector = "Collector",
	LockButton = "LockButton",
}

local EFFECT_PREFIX = "MeteorHeist"
local FLOOR_THICKNESS = 1
local PEDESTAL_HEIGHT = 1.2

local PALETTE = {
	Floor = Color3.fromRGB(46, 31, 92),
	Wall = Color3.fromRGB(27, 16, 53),
	Trim = Color3.fromRGB(0, 209, 255),
	Pedestal = Color3.fromRGB(120, 90, 200),
	Collector = Color3.fromRGB(76, 255, 122),
	Lock = Color3.fromRGB(255, 138, 0),
	Lobby = Color3.fromRGB(60, 40, 120),
	Crystal = Color3.fromRGB(179, 92, 255),
}

function MapBuilder.barrierGroup(index: number): string
	return `Barrier{index}`
end

function MapBuilder.ownerGroup(index: number): string
	return `Owner{index}`
end

-- Registers the collision groups used by the base Lock. Safe to call repeatedly.
function MapBuilder.ensureCollisionGroups()
	for index = 1, Tuning.Server.PlotCount do
		local barrier = MapBuilder.barrierGroup(index)
		local owner = MapBuilder.ownerGroup(index)
		if not PhysicsService:IsCollisionGroupRegistered(barrier) then
			PhysicsService:RegisterCollisionGroup(barrier)
		end
		if not PhysicsService:IsCollisionGroupRegistered(owner) then
			PhysicsService:RegisterCollisionGroup(owner)
		end
		-- The owner of base N walks through barrier N; everyone else is blocked by it.
		PhysicsService:CollisionGroupSetCollidable(barrier, owner, false)
	end
end

local function makePart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function addLabel(part: BasePart, name: string, text: string, studsOffset: Vector3, color: Color3)
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromOffset(220, 44)
	gui.StudsOffset = studsOffset
	gui.AlwaysOnTop = false
	gui.MaxDistance = 90
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

local function clearPrevious()
	local existing = workspace:FindFirstChild(MapBuilder.MapName)
	if existing then
		existing:Destroy()
	end
	workspace.Terrain:Clear()
	for _, child in Lighting:GetChildren() do
		if string.sub(child.Name, 1, #EFFECT_PREFIX) == EFFECT_PREFIX then
			child:Destroy()
		end
	end
end

local function buildTerrain()
	local terrain = workspace.Terrain
	local map = Tuning.Map
	-- Rock disc with its top face at y = 0.
	terrain:FillCylinder(CFrame.new(0, -map.DiscDepth / 2, 0), map.DiscDepth, map.DiscRadius, Enum.Material.Slate)
	-- The Crater Field: carve a bowl, then line it with basalt so it reads as scorched ground.
	local center = Vector3.new(0, map.CraterBallCenterY, 0)
	terrain:FillBall(center, map.CraterBallRadius + 3, Enum.Material.Basalt)
	terrain:FillBall(center, map.CraterBallRadius, Enum.Material.Air)
	-- The basalt lining ball also reaches above the ground; clear everything over the surface (y > 0).
	local clearSize = map.DiscRadius * 2 + 20
	terrain:FillBlock(CFrame.new(0, 100, 0), Vector3.new(clearSize, 200, clearSize), Enum.Material.Air)
end

local function buildLighting()
	Lighting.ClockTime = 0
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(135, 115, 195)
	Lighting.OutdoorAmbient = Color3.fromRGB(160, 140, 220)
	Lighting.ColorShift_Top = Color3.fromRGB(120, 80, 255)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = `{EFFECT_PREFIX}Atmosphere`
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(120, 90, 200)
	atmosphere.Decay = Color3.fromRGB(46, 26, 92)
	atmosphere.Glare = 0
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Name = `{EFFECT_PREFIX}Bloom`
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 1.1
	bloom.Parent = Lighting

	local correction = Instance.new("ColorCorrectionEffect")
	correction.Name = `{EFFECT_PREFIX}Correction`
	correction.Saturation = 0.15
	correction.Contrast = 0.1
	correction.TintColor = Color3.fromRGB(235, 225, 255)
	correction.Parent = Lighting
end

local function buildCrystals(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Crystals"
	folder.Parent = parent
	local map = Tuning.Map
	local rng = Random.new(map.CrystalSeed)
	for i = 1, map.CrystalCount do
		local angle = rng:NextNumber(0, 2 * math.pi)
		-- Scatter them between the Crater rim and the base ring, outside the bowl and outside every base.
		local radius = rng:NextNumber(map.CraterBallRadius, map.RingRadius - Tuning.Plot.Size)
		local height = rng:NextNumber(4, 11)
		local width = rng:NextNumber(1.5, 3)
		local lean =
			CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 2 * math.pi), rng:NextNumber(-0.25, 0.25))
		local position = Vector3.new(math.cos(angle) * radius, height / 2 - 0.5, math.sin(angle) * radius)
		local crystal = makePart(
			`Crystal{i}`,
			Vector3.new(width, height, width),
			CFrame.new(position) * lean,
			PALETTE.Crystal,
			Enum.Material.Neon,
			folder
		)
		crystal.Transparency = 0.2
		crystal.CanCollide = false
		crystal.CanQuery = false
		crystal.CanTouch = false
	end
end

local function buildMeteorZones(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "MeteorZones"
	folder.Parent = parent
	local map = Tuning.Map
	-- Thin invisible pads on the bowl's floor: MeteorService raycasts down onto these. The bowl is a sphere, so the
	-- pad height follows the sphere at each pad's distance from the center.
	local rng = Random.new(map.CrystalSeed + 1)
	for i = 1, map.MeteorZoneCount do
		local angle = (i - 1) * (2 * math.pi / map.MeteorZoneCount) + rng:NextNumber(-0.2, 0.2)
		local radius = if i == 1 then 0 else map.MeteorZoneRadius * rng:NextNumber(0.25, 0.5)
		local bowlY = map.CraterBallCenterY - math.sqrt(map.CraterBallRadius ^ 2 - radius ^ 2)
		local zone = makePart(
			`Zone{i}`,
			Vector3.new(16, 1, 16),
			CFrame.new(math.cos(angle) * radius, bowlY + 1, math.sin(angle) * radius),
			PALETTE.Trim,
			Enum.Material.Neon,
			folder
		)
		zone.Transparency = 1
		zone.CanCollide = false
		zone.CanTouch = false
		CollectionService:AddTag(zone, MapBuilder.Tags.MeteorZone)
	end
end

local function buildPlot(index: number, parent: Instance)
	local plotSettings = Tuning.Plot
	local size = plotSettings.Size
	local wall = plotSettings.WallHeight
	local x, z = MapLayout.plotCenter(index)
	local origin = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0))

	local model = Instance.new("Model")
	model.Name = `Plot{index}`
	model:SetAttribute("PlotId", index)
	model:SetAttribute("OwnerUserId", 0)

	local function at(localX: number, localY: number, localZ: number): CFrame
		return origin * CFrame.new(localX, localY, localZ)
	end

	local floor = makePart(
		"Floor",
		Vector3.new(size, FLOOR_THICKNESS, size),
		at(0, FLOOR_THICKNESS / 2, 0),
		PALETTE.Floor,
		Enum.Material.Slate,
		model
	)
	model.PrimaryPart = floor

	-- Back and side walls. The front (toward the Crater Field) stays open and is closed only by the Lock barrier.
	local half = size / 2
	makePart("WallBack", Vector3.new(size, wall, 1), at(0, wall / 2, half), PALETTE.Wall, Enum.Material.Metal, model)
	makePart("WallLeft", Vector3.new(1, wall, size), at(-half, wall / 2, 0), PALETTE.Wall, Enum.Material.Metal, model)
	makePart("WallRight", Vector3.new(1, wall, size), at(half, wall / 2, 0), PALETTE.Wall, Enum.Material.Metal, model)
	local trim = makePart(
		"FrontTrim",
		Vector3.new(size, 0.4, 0.8),
		at(0, FLOOR_THICKNESS + 0.2, -half + 0.4),
		PALETTE.Trim,
		Enum.Material.Neon,
		model
	)
	trim.CanCollide = false

	-- Owner sign above the back wall.
	local sign = makePart(
		"Sign",
		Vector3.new(14, 4, 0.5),
		at(0, wall + 2, half),
		PALETTE.Wall,
		Enum.Material.SmoothPlastic,
		model
	)
	sign.CanCollide = false
	sign.CanQuery = false
	addLabel(sign, "OwnerLabel", "Free Base", Vector3.new(0, 0, -1), Color3.fromRGB(255, 255, 255))

	-- Spawn: disabled until a player owns the base.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(6, 0.4, 6)
	spawn.CFrame = at(MapLayout.Furniture.Spawn.x, FLOOR_THICKNESS + 0.2, MapLayout.Furniture.Spawn.z)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Enabled = false
	spawn.Duration = 0
	spawn.Material = Enum.Material.Neon
	spawn.Color = PALETTE.Trim
	spawn.Transparency = 0.5
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.CastShadow = false
	spawn.Parent = model

	-- Pedestals: all 20 are built; PlotService shows the unlocked ones.
	local pedestals = Instance.new("Folder")
	pedestals.Name = "Pedestals"
	pedestals.Parent = model
	for slot = 1, Tuning.Base.MaxPedestals do
		local px, pz = MapLayout.pedestalLocal(slot)
		local pedestal = makePart(
			`Pedestal{slot}`,
			Vector3.new(5, PEDESTAL_HEIGHT, 5),
			at(px, FLOOR_THICKNESS + PEDESTAL_HEIGHT / 2, pz),
			PALETTE.Pedestal,
			Enum.Material.Neon,
			pedestals
		)
		pedestal.Shape = Enum.PartType.Cylinder
		pedestal.CFrame = pedestal.CFrame * CFrame.Angles(0, 0, math.pi / 2)
		pedestal:SetAttribute("Slot", slot)
		pedestal.Transparency = 1
		pedestal.CanCollide = false
		pedestal.CanQuery = false
		pedestal.CanTouch = false
		CollectionService:AddTag(pedestal, MapBuilder.Tags.Pedestal)
	end

	-- Collector pad: the owner steps on it to collect the income pool.
	local collector = makePart(
		"Collector",
		Vector3.new(10, 0.6, 8),
		at(MapLayout.Furniture.Collector.x, FLOOR_THICKNESS + 0.3, MapLayout.Furniture.Collector.z),
		PALETTE.Collector,
		Enum.Material.Neon,
		model
	)
	collector.CanCollide = false
	collector.CanQuery = false
	addLabel(collector, "PoolLabel", "Stardust: 0", Vector3.new(0, 4, 0), PALETTE.Collector)
	CollectionService:AddTag(collector, MapBuilder.Tags.Collector)

	-- Lock button with its prompt. PlotService enables the prompt once the base has an owner.
	local lockButton = makePart(
		"LockButton",
		Vector3.new(4, 1.2, 4),
		at(MapLayout.Furniture.LockButton.x, FLOOR_THICKNESS + 0.6, MapLayout.Furniture.LockButton.z),
		PALETTE.Lock,
		Enum.Material.Neon,
		model
	)
	lockButton.CanQuery = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LockPrompt"
	prompt.ActionText = "Lock Base"
	prompt.ObjectText = "Base Lock"
	prompt.HoldDuration = plotSettings.LockPromptHoldSeconds
	prompt.MaxActivationDistance = plotSettings.LockPromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = lockButton
	CollectionService:AddTag(lockButton, MapBuilder.Tags.LockButton)

	-- Lock barrier across the open front. Only the owner's collision group walks through it.
	local barrier = makePart(
		"LockBarrier",
		Vector3.new(size, wall, 1),
		at(0, wall / 2, -half),
		PALETTE.Lock,
		Enum.Material.ForceField,
		model
	)
	barrier.Transparency = 1
	barrier.CanCollide = false
	barrier.CanTouch = false
	barrier.CollisionGroup = MapBuilder.barrierGroup(index)

	model:PivotTo(origin)
	CollectionService:AddTag(model, MapBuilder.Tags.Plot)
	model.Parent = parent
end

local function buildLobby(parent: Instance)
	local map = Tuning.Map
	local angle = math.rad(map.LobbyAngleDegrees)
	local position = Vector3.new(math.cos(angle) * map.LobbyRadius, 0.5, math.sin(angle) * map.LobbyRadius)
	local lobby = Instance.new("SpawnLocation")
	lobby.Name = "LobbySpawn"
	lobby.Size = Vector3.new(14, 1, 14)
	lobby.CFrame = CFrame.lookAt(position, Vector3.new(0, 0.5, 0))
	lobby.Anchored = true
	lobby.Neutral = true
	lobby.Duration = 0
	lobby.Material = Enum.Material.Neon
	lobby.Color = PALETTE.Lobby
	lobby.TopSurface = Enum.SurfaceType.Smooth
	lobby.CastShadow = false
	lobby.Parent = parent
end

function MapBuilder.Build(): Folder
	clearPrevious()
	MapBuilder.ensureCollisionGroups()
	buildLighting()
	buildTerrain()

	local map = Instance.new("Folder")
	map.Name = MapBuilder.MapName
	local bases = Instance.new("Folder")
	bases.Name = "Bases"
	bases.Parent = map
	for index = 1, Tuning.Server.PlotCount do
		buildPlot(index, bases)
	end
	buildLobby(map)
	buildMeteorZones(map)
	buildCrystals(map)
	map.Parent = workspace
	print(`MapBuilder: built {Tuning.Server.PlotCount} bases, {Tuning.Map.MeteorZoneCount} meteor zones`)
	return map
end

return MapBuilder
