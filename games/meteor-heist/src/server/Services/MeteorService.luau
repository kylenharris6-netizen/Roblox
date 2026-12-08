--!strict
-- ServerScriptService > Server > Services > MeteorService [ModuleScript]
-- Runs the meteor cycle: one major meteor every Tuning.Meteor.MajorIntervalSeconds with a 30 s warning, one minor
-- meteor every MinorIntervalSeconds. The server rolls the rarity and landing spot, broadcasts the warning, drops the
-- rock, plays the impact, and lets players crack it (hold E) into a Core. All of it happens on the server; clients
-- only receive display events and cannot send anything that changes a meteor.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreBuilder = require(Shared:WaitForChild("CoreBuilder"))
local CoreCatalog = require(Shared:WaitForChild("Config"):WaitForChild("CoreCatalog"))
local Mutations = require(Shared.Config:WaitForChild("Mutations"))
local Rarities = require(Shared.Config:WaitForChild("Rarities"))
local Tuning = require(Shared.Config:WaitForChild("Tuning"))
local Upgrades = require(Shared.Config:WaitForChild("Upgrades"))
local Net = require(Shared:WaitForChild("Net"))
local MeteorText = require(Shared:WaitForChild("Util"):WaitForChild("MeteorText"))
local WeightedRandom = require(Shared.Util:WaitForChild("WeightedRandom"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local MeteorService = {}
MeteorService.Priority = 50

local ZONE_TAG = "MeteorZone"
local METEOR_TAG = "Meteor"
local ZONE_JITTER_STUDS = 6
local SYNC_RATE_PER_SECOND = 1
local CRACK_HOLD_TOLERANCE = 0.97
local ARM_DELAY_SECONDS = 1.5
local CORE_HOVER_STUDS = 4
local FIELD_FOLDER_NAME = "MeteorField"
local SCHEDULER_STEP_SECONDS = 1

type Warning = {
	Id: number,
	Rarity: string,
	Major: boolean,
	LandingTime: number,
	Position: Vector3,
}

type Meteor = {
	Model: Model,
	Rock: BasePart,
	Rarity: string,
	Cracked: boolean,
	ArmedAt: number,
	Holds: { [Player]: { StartedAt: number, Position: Vector3 } },
}

local rng = Random.new()
local nextId = 0
local warnings: { [number]: Warning } = {}
local meteors: { [Model]: Meteor } = {}
local activeCount = 0
local fieldFolder: Folder? = nil

local function getField(): Folder
	if fieldFolder and fieldFolder.Parent then
		return fieldFolder
	end
	local folder = Instance.new("Folder")
	folder.Name = FIELD_FOLDER_NAME
	folder.Parent = workspace
	fieldFolder = folder
	return folder
end

local function newId(): number
	nextId += 1
	return nextId
end

-- Picks a landing point: a random MeteorZone pad, jittered, snapped to the pad surface with a raycast.
local function pickLanding(): Vector3?
	local zones = CollectionService:GetTagged(ZONE_TAG)
	if #zones == 0 then
		return nil
	end
	local zone = zones[rng:NextInteger(1, #zones)]
	if not zone:IsA("BasePart") then
		return nil
	end
	local origin = zone.Position
		+ Vector3.new(
			rng:NextNumber(-ZONE_JITTER_STUDS, ZONE_JITTER_STUDS),
			0,
			rng:NextNumber(-ZONE_JITTER_STUDS, ZONE_JITTER_STUDS)
		)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { zone }
	local hit = workspace:Raycast(origin + Vector3.new(0, 80, 0), Vector3.new(0, -160, 0), params)
	if hit then
		return hit.Position
	end
	return zone.Position + Vector3.new(0, zone.Size.Y / 2, 0)
end

local function addNeonPart(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Ground ring plus a tall light pillar that marks where the meteor will land during the warning.
local function buildMarker(position: Vector3, color: Color3, lifetime: number): Model
	local marker = Instance.new("Model")
	marker.Name = "LandingMarker"
	local ring = addNeonPart(
		marker,
		Vector3.new(0.4, 26, 26),
		CFrame.new(position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		0.35
	)
	ring.Shape = Enum.PartType.Cylinder
	addNeonPart(marker, Vector3.new(2, 140, 2), CFrame.new(position + Vector3.new(0, 70, 0)), color, 0.7)
	marker.PrimaryPart = ring
	marker.Parent = getField()
	TweenService:Create(
		ring,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.8 }
	):Play()
	Debris:AddItem(marker, lifetime + 5)
	return marker
end

local function burst(position: Vector3, color: Color3, count: number, speed: number, size: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Parent = getField()
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.6, 1.4)
	emitter.Speed = NumberRange.new(speed * 0.6, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new(0, 1)
	emitter.Rate = 0
	emitter.Enabled = false
	emitter.Parent = anchor
	emitter:Emit(count)
	Debris:AddItem(anchor, 3)
end

local function shockwave(position: Vector3, color: Color3, radius: number)
	local ring = addNeonPart(
		getField(),
		Vector3.new(0.5, 4, 4),
		CFrame.new(position + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		0.2
	)
	ring.Shape = Enum.PartType.Cylinder
	local info = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = Vector3.new(0.5, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 1)
end

local function impactEffects(position: Vector3, rarity: Rarities.Rarity)
	local scale = 1 + rarity.Order * 0.25
	local flash = Instance.new("Explosion")
	flash.Position = position
	flash.BlastPressure = 0
	flash.BlastRadius = 0
	flash.DestroyJointRadiusPercent = 0
	flash.Visible = true
	flash.Parent = getField()
	shockwave(position, rarity.Color, 30 * scale)
	burst(position + Vector3.new(0, 2, 0), rarity.Color, 60 + rarity.Order * 15, 40 * scale, 3 * scale)
	burst(position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 200, 120), 30, 25, 2)
	-- Scorch mark under the rock.
	local scorch = addNeonPart(
		getField(),
		Vector3.new(0.2, 14 * scale, 14 * scale),
		CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(30, 14, 40),
		0.1
	)
	scorch.Shape = Enum.PartType.Cylinder
	scorch.Material = Enum.Material.Slate
	Debris:AddItem(scorch, Tuning.Meteor.DespawnSeconds + 5)
end

local function rockDiameter(rarity: Rarities.Rarity): number
	return 5 + rarity.Order * 0.9
end

local function makeRock(rarity: Rarities.Rarity, position: CFrame): (Model, Part)
	local diameter = rockDiameter(rarity)
	local model = Instance.new("Model")
	model.Name = "Meteor"
	model:SetAttribute("Rarity", rarity.Name)

	local rock = Instance.new("Part")
	rock.Name = "Rock"
	rock.Shape = Enum.PartType.Ball
	rock.Size = Vector3.one * diameter
	rock.Material = Enum.Material.Basalt
	rock.Color = Color3.fromRGB(52, 38, 66)
	rock.Anchored = true
	rock.CanCollide = false
	rock.CanQuery = true
	rock.CastShadow = false
	rock.CFrame = position
	rock.Parent = model
	model.PrimaryPart = rock

	-- Glowing cracks in the rarity colour: thin neon bars welded across the rock.
	for i = 1, 3 do
		local crack = addNeonPart(
			model,
			Vector3.new(0.35, diameter * 0.95, 0.35),
			position * CFrame.Angles(math.rad(70 * i), math.rad(40 * i), math.rad(25 * i)),
			rarity.Color,
			0
		)
		crack.Name = `Crack{i}`
		local joint = Instance.new("WeldConstraint")
		joint.Part0 = rock
		joint.Part1 = crack
		joint.Parent = crack
	end
	local light = Instance.new("PointLight")
	light.Color = rarity.Color
	light.Range = 22
	light.Brightness = 2.5
	light.Parent = rock
	return model, rock
end

local function holdSecondsFor(rarity: Rarities.Rarity): number
	if rarity.InstantCrack then
		return 0
	end
	return Tuning.Crack.HoldSeconds
end

local function luckFor(player: Player): number
	local data = DataService.getData(player)
	if not data then
		return 1
	end
	local level = data.Upgrades.Luck or 0
	return 1 + level * Upgrades.ById.Luck.EffectPerLevel
end

local function removeMeteor(meteor: Meteor)
	if meteors[meteor.Model] == nil then
		return
	end
	meteors[meteor.Model] = nil
	activeCount -= 1
end

local function spawnCore(meteor: Meteor, player: Player)
	local rarity = Rarities.get(meteor.Rarity)
	local core = CoreCatalog.randomOfRarity(rng, meteor.Rarity)
	local mutation = Mutations.roll(rng, {}, luckFor(player))
	local rockPosition = meteor.Rock.Position
	local color = rarity.Color

	local coreModel = CoreBuilder.build(
		core.Id,
		mutation,
		CFrame.new(rockPosition + Vector3.new(0, core.Recipe.Size / 2 + CORE_HOVER_STUDS, 0))
	)
	coreModel.Name = "FieldCore"
	CollectionService:AddTag(coreModel, "FieldCore")
	coreModel.Parent = getField()
	Debris:AddItem(coreModel, Tuning.Meteor.DespawnSeconds)

	burst(rockPosition + Vector3.new(0, 3, 0), color, 80, 30, 2.5)
	shockwave(rockPosition, color, 18)

	meteor.Model:Destroy()
	removeMeteor(meteor)

	DataService.update(player, function(data: DataService.Data)
		data.Stats.MeteorsCracked += 1
	end)
	if rarity.Announce then
		Net.fireAllClients(
			"Announcement",
			MeteorText.announce(player.DisplayName, core.Name, meteor.Rarity, mutation),
			color
		)
	end
	print(`MeteorService: {player.Name} cracked a {meteor.Rarity} meteor into {core.Name} ({mutation})`)
end

-- Server-side crack validation: the player is alive, close enough, held for long enough and did not walk away.
local function tryCrack(meteor: Meteor, player: Player)
	if meteor.Cracked or meteors[meteor.Model] == nil then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
		return
	end
	if (root.Position - meteor.Rock.Position).Magnitude > Tuning.Crack.MaxDistance + meteor.Rock.Size.X / 2 then
		return
	end
	local required = holdSecondsFor(Rarities.get(meteor.Rarity))
	if required > 0 then
		local hold = meteor.Holds[player]
		if not hold then
			return
		end
		if os.clock() - hold.StartedAt < required * CRACK_HOLD_TOLERANCE then
			return
		end
		if (root.Position - hold.Position).Magnitude > Tuning.Crack.CancelMoveStuds then
			return
		end
	end
	if os.clock() < meteor.ArmedAt then
		return
	end
	meteor.Cracked = true
	local ok, err = pcall(spawnCore, meteor, player)
	if not ok then
		warn(`MeteorService: cracking failed, removing meteor: {err}`)
		if meteor.Model.Parent then
			meteor.Model:Destroy()
		end
		removeMeteor(meteor)
	end
end

local function addCrackPrompt(meteor: Meteor, rarity: Rarities.Rarity)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CrackPrompt"
	prompt.ActionText = "Crack Meteor"
	prompt.ObjectText = `{rarity.Name} Meteor`
	prompt.HoldDuration = holdSecondsFor(rarity)
	prompt.MaxActivationDistance = Tuning.Crack.MaxDistance + meteor.Rock.Size.X / 2
	prompt.RequiresLineOfSight = false
	prompt.Parent = meteor.Rock

	prompt.PromptButtonHoldBegan:Connect(function(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			meteor.Holds[player] = { StartedAt = os.clock(), Position = root.Position }
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player: Player)
		-- Triggered fires before HoldEnded when the hold completes, so clearing here is safe.
		meteor.Holds[player] = nil
	end)
	prompt.Triggered:Connect(function(player: Player)
		tryCrack(meteor, player)
	end)
end

local function landMeteor(rarity: Rarities.Rarity, position: Vector3)
	if activeCount >= Tuning.Meteor.MaxActive then
		return
	end
	local model, rock = makeRock(rarity, CFrame.new(position + Vector3.new(0, rockDiameter(rarity) / 2, 0)))
	model.Parent = getField()
	CollectionService:AddTag(model, METEOR_TAG)
	local meteor: Meteor = {
		Model = model,
		Rock = rock,
		Rarity = rarity.Name,
		Cracked = false,
		ArmedAt = os.clock() + ARM_DELAY_SECONDS,
		Holds = {},
	}
	meteors[model] = meteor
	activeCount += 1
	addCrackPrompt(meteor, rarity)
	impactEffects(position, rarity)
	Net.fireAllClients("MeteorImpact", position, rarity.Name)
	task.delay(Tuning.Meteor.DespawnSeconds, function()
		if meteors[model] ~= nil then
			meteor.Cracked = true
			burst(rock.Position, rarity.Color, 25, 15, 1.5)
			model:Destroy()
			removeMeteor(meteor)
		end
	end)
end

function MeteorService.spawnNow(rarityName: string?, warningSeconds: number?, major: boolean?): boolean
	local landing = pickLanding()
	if not landing then
		warn("MeteorService: no MeteorZone parts found; run MapBuilder.Build()")
		return false
	end
	local name = rarityName
	if name == nil then
		name = WeightedRandom.rollRarity(
			rng,
			if major == false then { LowTierBias = Tuning.Meteor.MinorCommonBias } else nil
		)
	end
	local rarity = Rarities.get(name :: string)
	local isMajor = if major == nil then true else major
	local warnFor = warningSeconds
		or (if isMajor then Tuning.Meteor.MajorWarningSeconds else Tuning.Meteor.MinorWarningSeconds)
	local id = newId()
	local landingTime = workspace:GetServerTimeNow() + warnFor
	local warning: Warning =
		{ Id = id, Rarity = rarity.Name, Major = isMajor, LandingTime = landingTime, Position = landing }
	warnings[id] = warning
	Net.fireAllClients("MeteorWarning", id, rarity.Name, isMajor, landingTime, landing)
	local marker = buildMarker(landing, rarity.Color, warnFor)

	task.delay(warnFor + 5, function()
		warnings[id] = nil
	end)
	task.spawn(function()
		local fall = math.min(Tuning.Meteor.FallSeconds, warnFor)
		task.wait(warnFor - fall)
		-- The falling rock: a glowing ball that tweens from the sky onto the marker.
		local diameter = rockDiameter(rarity)
		local fallingModel, fallingRock =
			makeRock(rarity, CFrame.new(landing + Vector3.new(0, Tuning.Meteor.SkyHeight, 0)))
		fallingModel.Name = "FallingMeteor"
		fallingModel.Parent = getField()
		local trail = Instance.new("ParticleEmitter")
		trail.Color = ColorSequence.new(rarity.Color)
		trail.LightEmission = 1
		trail.Rate = 80
		trail.Lifetime = NumberRange.new(0.5, 1)
		trail.Speed = NumberRange.new(2, 6)
		trail.Size =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, diameter * 0.6), NumberSequenceKeypoint.new(1, 0) })
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.Parent = fallingRock
		TweenService:Create(fallingRock, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(landing + Vector3.new(0, diameter / 2, 0)),
		}):Play()
		task.wait(fall)
		fallingModel:Destroy()
		marker:Destroy()
		warnings[id] = nil
		landMeteor(rarity, landing)
	end)
	return true
end

local function sendSync(player: Player)
	for _, warning in warnings do
		Net.fireClient(
			"MeteorWarning",
			player,
			warning.Id,
			warning.Rarity,
			warning.Major,
			warning.LandingTime,
			warning.Position
		)
	end
end

function MeteorService.Init()
	Net.declare("MeteorWarning", "Event")
	Net.declare("MeteorImpact", "Event")
	Net.declare("Announcement", "Event")
	-- A joining client asks for warnings that started before it connected. Takes no arguments.
	Net.onServerEvent("MeteorSync", SYNC_RATE_PER_SECOND, function(player: Player)
		sendSync(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, meteor in meteors do
			meteor.Holds[player] = nil
		end
	end)
end

function MeteorService.Start()
	task.spawn(function()
		local majorAt = os.clock() + Tuning.Meteor.FirstMajorDelaySeconds
		local minorAt = os.clock() + Tuning.Meteor.MinorIntervalSeconds
		while true do
			task.wait(SCHEDULER_STEP_SECONDS)
			local now = os.clock()
			if now >= majorAt then
				majorAt = now + Tuning.Meteor.MajorIntervalSeconds
				local ok, err = pcall(MeteorService.spawnNow, nil, nil, true)
				if not ok then
					warn(`MeteorService: major meteor failed: {err}`)
				end
			end
			if now >= minorAt then
				minorAt = now + Tuning.Meteor.MinorIntervalSeconds
				local ok, err = pcall(MeteorService.spawnNow, nil, nil, false)
				if not ok then
					warn(`MeteorService: minor meteor failed: {err}`)
				end
			end
		end
	end)
end

return MeteorService
