--!strict
-- ServerScriptService > Server > Services > CarryService [ModuleScript]
-- Owns every Core that is not on a pedestal: Cores floating in the field, Cores dropped by tackled or fallen
-- carriers, and the one Core a player may carry. The server welds the carried Core above the player's head, slows
-- the carrier, highlights them, and drops the Core on tackle, death or leaving. No remotes: pickup is a server-side
-- ProximityPrompt and every check uses server positions and server state.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreBuilder = require(Shared:WaitForChild("CoreBuilder"))
local CoreCatalog = require(Shared:WaitForChild("Config"):WaitForChild("CoreCatalog"))
local Mutations = require(Shared.Config:WaitForChild("Mutations"))
local Rarities = require(Shared.Config:WaitForChild("Rarities"))
local Tuning = require(Shared.Config:WaitForChild("Tuning"))
local Net = require(Shared:WaitForChild("Net"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local MeteorService = require(script.Parent:WaitForChild("MeteorService"))
local Ragdoll = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Ragdoll"))
local SpeedControl = require(script.Parent.Parent.Util:WaitForChild("SpeedControl"))

local FIELD_CORE_TAG = "FieldCore"
local FIELD_FOLDER_NAME = "MeteorField"
local PICKUP_PROMPT_NAME = "PickupPrompt"
local PROMPT_REACH_PADDING = 4
local MAX_RAY_DOWN = 60
local FEED_PICKUP_COLOR = Color3.fromRGB(255, 176, 32)

export type CarriedInfo = {
	CoreId: string,
	Mutation: string,
}

type Carried = {
	CoreId: string,
	Mutation: string,
	Model: Model,
	Highlight: Highlight,
	-- UserId of the player this Core was taken from (0 when it came from a meteor).
	StolenFromUserId: number,
}

local carried: { [Player]: Carried } = {}
-- Field Cores that have been picked up or returned; a second pickup of the same model does nothing.
local claimed: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local characterConnections: { [Player]: { RBXScriptConnection } } = {}

local CarryService = {
	Priority = 30,
}

local function isAlive(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

local function getField(): Instance
	local existing = workspace:FindFirstChild(FIELD_FOLDER_NAME)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = FIELD_FOLDER_NAME
	folder.Parent = workspace
	return folder
end

local function postFeed(text: string, color: Color3)
	Net.fireAllClients("StealFeed", text, color)
end

-- Field Cores ----------------------------------------------------------------------------------

local function buildBeacon(model: Model, position: Vector3, color: Color3)
	local height = Tuning.Carry.DropBeaconHeight
	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CanTouch = false
	beacon.CastShadow = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = color
	beacon.Transparency = 0.65
	beacon.Size = Vector3.new(1.4, height, 1.4)
	beacon.CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0))
	beacon.TopSurface = Enum.SurfaceType.Smooth
	beacon.BottomSurface = Enum.SurfaceType.Smooth
	beacon.Parent = model
end

local function onPickup(model: Model, player: Player)
	if claimed[model] or not model:IsDescendantOf(workspace) or carried[player] ~= nil then
		return
	end
	if not DataService.isLoaded(player) then
		return
	end
	local readyAt = model:GetAttribute("PickupAt")
	if type(readyAt) == "number" and workspace:GetServerTimeNow() < readyAt then
		return
	end
	local root = isAlive(player)
	local inner = model.PrimaryPart
	if root == nil or inner == nil or player.Character == nil or Ragdoll.isRagdolled(player.Character) then
		return
	end
	if (root.Position - inner.Position).Magnitude > Tuning.Carry.PickupMaxDistance then
		return
	end
	local coreId = model:GetAttribute("CoreId")
	local mutation = model:GetAttribute("Mutation")
	if type(coreId) ~= "string" or type(mutation) ~= "string" then
		return
	end
	local stolenFrom = model:GetAttribute("StolenFromUserId")
	local victimId = if type(stolenFrom) == "number" then stolenFrom else 0
	claimed[model] = true
	if not CarryService.give(player, coreId, mutation, victimId) then
		claimed[model] = nil
		return
	end
	model:Destroy()
	if victimId ~= 0 and victimId ~= player.UserId then
		DataService.update(player, function(data: DataService.Data)
			data.Stats.Steals += 1
		end)
		local victim = Players:GetPlayerByUserId(victimId)
		if victim then
			DataService.update(victim, function(data: DataService.Data)
				data.Stats.TimesStolenFrom += 1
			end)
		end
		local core = CoreCatalog.get(coreId)
		if core then
			postFeed(`{player.DisplayName} grabbed the dropped {core.Name}!`, FEED_PICKUP_COLOR)
		end
	end
end

local function attachPickup(instance: Instance)
	if not instance:IsA("Model") or instance.PrimaryPart == nil then
		return
	end
	local model = instance
	local inner = model.PrimaryPart :: BasePart
	if inner:FindFirstChild(PICKUP_PROMPT_NAME) then
		return
	end
	local coreId = model:GetAttribute("CoreId")
	local catalogCore = if type(coreId) == "string" then CoreCatalog.get(coreId) else nil
	local coreName = if catalogCore then catalogCore.Name else "Core"
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PICKUP_PROMPT_NAME
	prompt.ActionText = "Pick Up"
	prompt.ObjectText = coreName
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Tuning.Carry.PickupMaxDistance - PROMPT_REACH_PADDING
	prompt.Parent = inner
	prompt.Triggered:Connect(function(player: Player)
		onPickup(model, player)
	end)
end

-- Puts a Core on the ground as a pickup anyone can take after DropPickupDelaySeconds. Returns the model.
local function spawnFieldCore(coreId: string, mutation: string, position: Vector3, stolenFromUserId: number): Model
	local core = CoreCatalog.get(coreId)
	assert(core, `CarryService: unknown core '{coreId}'`)
	local rarity = Rarities.get(core.Rarity)
	local model = CoreBuilder.build(coreId, mutation, CFrame.new(position))
	model.Name = "FieldCore"
	model:SetAttribute("PickupAt", workspace:GetServerTimeNow() + Tuning.Carry.DropPickupDelaySeconds)
	model:SetAttribute("StolenFromUserId", stolenFromUserId)
	buildBeacon(model, position, rarity.Color)
	CollectionService:AddTag(model, FIELD_CORE_TAG)
	model.Parent = getField()
	task.delay(Tuning.Carry.DropDespawnSeconds, function()
		if claimed[model] or model.Parent == nil then
			return
		end
		-- Nobody took it: it goes back into the field as a fresh meteor of the same tier.
		claimed[model] = true
		model:Destroy()
		MeteorService.spawnNow(core.Rarity, Tuning.Meteor.MinorWarningSeconds, false)
	end)
	return model
end

-- Carrying ---------------------------------------------------------------------------------------

local function setCarryAttributes(player: Player, coreId: string?, mutation: string?)
	local core = if coreId then CoreCatalog.get(coreId) else nil
	player:SetAttribute("CarryCoreId", if core then core.Id else nil)
	player:SetAttribute("CarryCoreName", if core then core.Name else nil)
	player:SetAttribute("CarryRarity", if core then core.Rarity else nil)
	player:SetAttribute("CarryMutation", if core then mutation else nil)
end

function CarryService.isCarrying(player: Player): boolean
	return carried[player] ~= nil
end

function CarryService.getCarried(player: Player): CarriedInfo?
	local state = carried[player]
	if state == nil then
		return nil
	end
	return { CoreId = state.CoreId, Mutation = state.Mutation }
end

-- Welds a new copy of the Core above the player's head. Returns false (and changes nothing) if the player cannot
-- carry right now: already carrying, dead, no data loaded, or an unknown Core.
function CarryService.give(player: Player, coreId: string, mutation: string, stolenFromUserId: number?): boolean
	if carried[player] ~= nil or not DataService.isLoaded(player) then
		return false
	end
	local core = CoreCatalog.get(coreId)
	if core == nil or not Mutations.isValid(mutation) then
		return false
	end
	local root = isAlive(player)
	local character = player.Character
	if root == nil or character == nil then
		return false
	end
	local rarity = Rarities.get(core.Rarity)
	local model = CoreBuilder.build(coreId, mutation)
	model.Name = "CarriedCore"
	model.Parent = character
	model:PivotTo(root.CFrame * CFrame.new(0, Tuning.Carry.HeadClearanceStuds + core.Recipe.Size / 2, 0))
	local inner = model.PrimaryPart :: BasePart
	inner.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = root
	weld.Part1 = inner
	weld.Parent = inner

	local highlight = Instance.new("Highlight")
	highlight.Name = "CarryHighlight"
	highlight.Adornee = character
	highlight.FillColor = rarity.Color
	highlight.FillTransparency = 0.6
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = character

	carried[player] = {
		CoreId = coreId,
		Mutation = mutation,
		Model = model,
		Highlight = highlight,
		StolenFromUserId = stolenFromUserId or 0,
	}
	setCarryAttributes(player, coreId, mutation)
	SpeedControl.refresh(player)
	return true
end

-- Removes the carried Core from the player and returns what it was (nil when nothing was carried).
function CarryService.take(player: Player): CarriedInfo?
	local state = carried[player]
	if state == nil then
		return nil
	end
	carried[player] = nil
	state.Model:Destroy()
	state.Highlight:Destroy()
	setCarryAttributes(player, nil, nil)
	SpeedControl.refresh(player)
	return { CoreId = state.CoreId, Mutation = state.Mutation }
end

-- Drops the carried Core on the ground where the player stands. `attacker` is credited when someone else picks it up.
function CarryService.drop(player: Player, attacker: Player?): boolean
	local state = carried[player]
	if state == nil then
		return false
	end
	local info = CarryService.take(player)
	if info == nil then
		return false
	end
	local core = CoreCatalog.get(info.CoreId)
	if core == nil then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		-- No body to drop it at (the player is leaving or the character is gone): it returns as a meteor.
		MeteorService.spawnNow(core.Rarity, Tuning.Meteor.MinorWarningSeconds, false)
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, getField() }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -MAX_RAY_DOWN, 0), params)
	local base = if hit then hit.Position else root.Position - Vector3.new(0, 3, 0)
	local position = base + Vector3.new(0, Tuning.Carry.DropHoverStuds + core.Recipe.Size / 2, 0)
	local stolenFrom = if attacker ~= nil and attacker ~= player then player.UserId else 0
	spawnFieldCore(info.CoreId, info.Mutation, position, stolenFrom)
	return true
end

-- Lifecycle --------------------------------------------------------------------------------------

local function clearConnections(player: Player)
	local list = characterConnections[player]
	if list then
		for _, connection in list do
			connection:Disconnect()
		end
	end
	characterConnections[player] = nil
end

local function watchCharacter(player: Player, character: Model)
	SpeedControl.refresh(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	local list = characterConnections[player]
	if list == nil then
		return
	end
	table.insert(
		list,
		humanoid.Died:Connect(function()
			CarryService.drop(player, nil)
			Ragdoll.forget(character)
		end)
	)
end

local function watchPlayer(player: Player)
	if characterConnections[player] ~= nil then
		return
	end
	local list: { RBXScriptConnection } = {}
	characterConnections[player] = list
	table.insert(
		list,
		player.CharacterAdded:Connect(function(character: Model)
			task.spawn(watchCharacter, player, character)
		end)
	)
	table.insert(
		list,
		player.CharacterRemoving:Connect(function()
			-- A reset or respawn that did not go through Died still must not delete the Core.
			CarryService.drop(player, nil)
		end)
	)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

function CarryService.Init()
	Net.declare("StealFeed", "Event")
	CollectionService:GetInstanceAddedSignal(FIELD_CORE_TAG):Connect(attachPickup)
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		CarryService.drop(player, nil)
		clearConnections(player)
	end)
	DataService.ProfileLoaded:Connect(function(player: Player)
		SpeedControl.refresh(player)
	end)
end

function CarryService.Start()
	for _, instance in CollectionService:GetTagged(FIELD_CORE_TAG) do
		attachPickup(instance)
	end
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return CarryService
