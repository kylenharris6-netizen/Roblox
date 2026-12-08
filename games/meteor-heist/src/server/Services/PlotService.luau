--!strict
-- ServerScriptService > Server > Services > PlotService [ModuleScript]
-- Assigns each player one of the 8 bases, shows their unlocked pedestals, runs the Lock button and the
-- collector pad. No remotes: the Lock is a server-side ProximityPrompt, and the collector is a server Touched check.
-- Everything is decided from server positions and server data; clients only trigger prompts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent:WaitForChild("DataService"))
local MapBuilder = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("MapBuilder"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Config"):WaitForChild("Tuning"))
local MapLayout = require(Shared.Config:WaitForChild("MapLayout"))
local Format = require(Shared:WaitForChild("Util"):WaitForChild("Format"))
local CarryMath = require(Shared.Util:WaitForChild("CarryMath"))
local Signal = require(Shared.Util:WaitForChild("Signal"))
local CoreBuilder = require(Shared:WaitForChild("CoreBuilder"))

local MAX_POOL = 1e300

type PlotState = {
	id: number,
	model: Model,
	owner: Player?,
	spawn: SpawnLocation,
	sign: BillboardGui,
	collector: BasePart,
	poolLabel: TextLabel,
	lockButton: BasePart,
	prompt: ProximityPrompt,
	barrier: BasePart,
	pedestals: { BasePart },
	-- The Core models shown above occupied pedestals, by slot.
	displays: { [number]: Model },
	-- Bumped whenever the Lock state changes or the base changes hands, so stale timers do nothing.
	lockToken: number,
	characterConnections: { RBXScriptConnection },
}

local plots: { PlotState } = {}
local plotByPlayer: { [Player]: PlotState } = {}
local pools: { [Player]: number } = {}
local lastCollect: { [Player]: number } = {}
-- Lock recharge deadline per UserId, kept after a player leaves so rejoining cannot skip the recharge.
local lockReadyByUser: { [number]: number } = {}

local PlotService = {
	Priority = 10,
	-- Fires (plotModel) whenever a base is assigned, released, or its pedestals change.
	Changed = Signal.new(),
}

local function isFinitePositive(value: unknown): boolean
	return type(value) == "number" and value == value and value > 0 and value ~= math.huge
end

local function findMap(): Folder
	local map = workspace:FindFirstChild(MapBuilder.MapName)
	if map == nil or not map:IsA("Folder") or map:FindFirstChild("Bases") == nil then
		warn("PlotService: no saved map found; building one now. Run MapBuilder.Build() in Studio and save the place.")
		return MapBuilder.Build()
	end
	return map
end

local function requirePart(model: Instance, path: { string }): Instance
	local current: Instance = model
	for _, name in path do
		local child = current:FindFirstChild(name)
		assert(child, `PlotService: {model.Name} is missing {table.concat(path, ".")}`)
		current = child
	end
	return current
end

local function loadPlot(model: Model): PlotState
	local id = model:GetAttribute("PlotId")
	assert(type(id) == "number", `PlotService: {model.Name} has no PlotId`)
	local pedestals: { BasePart } = {}
	local pedestalFolder = requirePart(model, { "Pedestals" })
	for slot = 1, Tuning.Base.MaxPedestals do
		pedestals[slot] = requirePart(pedestalFolder, { `Pedestal{slot}` }) :: BasePart
	end
	local collector = requirePart(model, { "Collector" }) :: BasePart
	local lockButton = requirePart(model, { "LockButton" }) :: BasePart
	return {
		id = id,
		model = model,
		owner = nil,
		spawn = requirePart(model, { "Spawn" }) :: SpawnLocation,
		sign = requirePart(model, { "Sign", "OwnerLabel" }) :: BillboardGui,
		collector = collector,
		poolLabel = requirePart(collector, { "PoolLabel", "Text" }) :: TextLabel,
		lockButton = lockButton,
		prompt = requirePart(lockButton, { "LockPrompt" }) :: ProximityPrompt,
		barrier = requirePart(model, { "LockBarrier" }) :: BasePart,
		pedestals = pedestals,
		displays = {},
		lockToken = 0,
		characterConnections = {},
	}
end

-- Display ------------------------------------------------------------------------------------

local function setSignText(plot: PlotState, text: string)
	local label = plot.sign:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

local function showPool(plot: PlotState, amount: number)
	plot.poolLabel.Text = `Stardust: {Format.abbreviate(amount)}`
	plot.model:SetAttribute("Pool", amount)
end

local function showPedestals(plot: PlotState, unlocked: number)
	for slot, part in plot.pedestals do
		local visible = slot <= unlocked
		part.Transparency = if visible then 0 else 1
		part:SetAttribute("Unlocked", visible)
	end
	plot.model:SetAttribute("PedestalCount", unlocked)
end

local function clearDisplays(plot: PlotState)
	for slot, model in plot.displays do
		model:Destroy()
		plot.displays[slot] = nil
	end
end

-- Shows each placed Core hovering above its pedestal, and mirrors it onto the pedestal part's attributes.
local function showPlacedCores(plot: PlotState, data: DataService.Data)
	for slot, part in plot.pedestals do
		local entry = data.Pedestals[tostring(slot)]
		part:SetAttribute("CoreId", if entry then entry.CoreId else nil)
		part:SetAttribute("Mutation", if entry then entry.Mutation else nil)
		local shown = plot.displays[slot]
		local wanted = entry ~= nil and part:GetAttribute("Unlocked") == true
		local shownId = if shown then shown:GetAttribute("CoreId") else nil
		local shownMutation = if shown then shown:GetAttribute("Mutation") else nil
		if shown and (not wanted or entry == nil or shownId ~= entry.CoreId or shownMutation ~= entry.Mutation) then
			shown:Destroy()
			plot.displays[slot] = nil
			shown = nil
		end
		if wanted and entry and shown == nil then
			local core = CoreBuilder.build(entry.CoreId, entry.Mutation)
			local lift = part.Size.Y / 2 + Tuning.Plot.DisplayHoverStuds
			core.Name = `Display{slot}`
			core:PivotTo(CFrame.new(part.Position + Vector3.new(0, lift, 0)))
			core.Parent = plot.model
			plot.displays[slot] = core
		end
	end
end

local function setBarrier(plot: PlotState, locked: boolean)
	plot.barrier.CanCollide = locked
	plot.barrier.Transparency = if locked then 0.55 else 1
end

-- Lock ---------------------------------------------------------------------------------------

local function resetLock(plot: PlotState)
	plot.lockToken += 1
	setBarrier(plot, false)
	plot.model:SetAttribute("LockedUntil", 0)
	plot.model:SetAttribute("LockReadyAt", 0)
	plot.prompt.Enabled = plot.owner ~= nil
	plot.prompt.ActionText = "Lock Base"
end

local function startLock(plot: PlotState)
	plot.lockToken += 1
	local token = plot.lockToken
	local now = workspace:GetServerTimeNow()
	local lockedUntil = now + Tuning.Base.LockSeconds
	local readyAt = lockedUntil + Tuning.Base.LockRechargeSeconds
	setBarrier(plot, true)
	plot.model:SetAttribute("LockedUntil", lockedUntil)
	plot.model:SetAttribute("LockReadyAt", readyAt)
	plot.prompt.Enabled = false
	if plot.owner then
		lockReadyByUser[plot.owner.UserId] = readyAt
	end

	task.delay(Tuning.Base.LockSeconds, function()
		if plot.lockToken ~= token then
			return
		end
		setBarrier(plot, false)
	end)
	task.delay(Tuning.Base.LockSeconds + Tuning.Base.LockRechargeSeconds, function()
		if plot.lockToken ~= token then
			return
		end
		plot.prompt.Enabled = plot.owner ~= nil
	end)
end

local function onLockTriggered(plot: PlotState, player: Player)
	if plot.owner ~= player then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	if (root.Position - plot.lockButton.Position).Magnitude > Tuning.Plot.LockMaxDistance then
		return
	end
	local readyAt = plot.model:GetAttribute("LockReadyAt")
	if type(readyAt) == "number" and workspace:GetServerTimeNow() < readyAt then
		return
	end
	startLock(plot)
end

-- Collector ----------------------------------------------------------------------------------

local function collect(player: Player)
	local amount = pools[player]
	local plot = plotByPlayer[player]
	if plot == nil or amount == nil or amount <= 0 then
		return
	end
	-- Zero the pool first; put it back if the data is not available, so nothing is lost or paid twice.
	pools[player] = 0
	if DataService.addStardust(player, amount) then
		showPool(plot, 0)
	else
		pools[player] = amount
	end
end

local function onCollectorTouched(plot: PlotState, hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if player == nil or plot.owner ~= player then
		return
	end
	local now = os.clock()
	if now - (lastCollect[player] or 0) < Tuning.Plot.CollectDebounceSeconds then
		return
	end
	lastCollect[player] = now
	collect(player)
end

-- Characters ---------------------------------------------------------------------------------

local function setCharacterGroup(character: Model, group: string)
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = group
		end
	end
end

local function placeCharacter(plot: PlotState, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root == nil or plot.owner == nil or character.Parent == nil then
		return
	end
	character:PivotTo(plot.spawn.CFrame + Vector3.new(0, 4, 0))
	setCharacterGroup(character, MapBuilder.ownerGroup(plot.id))
	-- Accessories and tools that arrive later get the owner's group too.
	-- Dies with the character, so nothing needs tracking.
	character.DescendantAdded:Connect(function(descendant: Instance)
		if descendant:IsA("BasePart") and plot.owner ~= nil then
			descendant.CollisionGroup = MapBuilder.ownerGroup(plot.id)
		end
	end)
end

local function watchCharacter(plot: PlotState, player: Player)
	table.insert(
		plot.characterConnections,
		player.CharacterAdded:Connect(function(character: Model)
			if plot.owner == player then
				placeCharacter(plot, character)
			end
		end)
	)
	if player.Character then
		task.spawn(placeCharacter, plot, player.Character)
	end
end

-- Assignment ---------------------------------------------------------------------------------

local function firstFreePlot(): PlotState?
	for _, plot in plots do
		if plot.owner == nil then
			return plot
		end
	end
	return nil
end

local function assignPlot(player: Player, data: DataService.Data)
	if plotByPlayer[player] ~= nil then
		return
	end
	local plot = firstFreePlot()
	if plot == nil then
		warn(`PlotService: no free base for {player.Name}`)
		return
	end
	plot.owner = player
	plotByPlayer[player] = plot
	pools[player] = pools[player] or 0

	plot.model:SetAttribute("OwnerUserId", player.UserId)
	player:SetAttribute("PlotId", plot.id)
	setSignText(plot, `{player.DisplayName}'s Base`)
	plot.spawn.Enabled = true
	player.RespawnLocation = plot.spawn
	resetLock(plot)
	local savedReadyAt = lockReadyByUser[player.UserId]
	if savedReadyAt ~= nil and savedReadyAt > workspace:GetServerTimeNow() then
		plot.model:SetAttribute("LockReadyAt", savedReadyAt)
		plot.prompt.Enabled = false
		local token = plot.lockToken
		task.delay(savedReadyAt - workspace:GetServerTimeNow(), function()
			if plot.lockToken == token then
				plot.prompt.Enabled = plot.owner ~= nil
			end
		end)
	end
	showPedestals(plot, MapLayout.pedestalCount(data.Rebirths, false))
	showPlacedCores(plot, data)
	showPool(plot, pools[player] or 0)
	plot.model:SetAttribute(
		"ProtectedUntil",
		workspace:GetServerTimeNow() + CarryMath.protectionRemaining(data.Stats.PlaySeconds)
	)
	watchCharacter(plot, player)
	PlotService.Changed:Fire(plot.model)
end

local function releasePlot(player: Player)
	local plot = plotByPlayer[player]
	-- The pool is left alone here: ProfileReleasing pays it out and clears it just before the final save.
	lastCollect[player] = nil
	if plot == nil then
		return
	end
	plotByPlayer[player] = nil
	plot.owner = nil
	for _, connection in plot.characterConnections do
		connection:Disconnect()
	end
	table.clear(plot.characterConnections)
	resetLock(plot)
	plot.prompt.Enabled = false
	plot.spawn.Enabled = false
	plot.model:SetAttribute("OwnerUserId", 0)
	plot.model:SetAttribute("Pool", 0)
	setSignText(plot, "Free Base")
	showPool(plot, 0)
	showPedestals(plot, 0)
	for _, part in plot.pedestals do
		part:SetAttribute("CoreId", nil)
		part:SetAttribute("Mutation", nil)
	end
	clearDisplays(plot)
	plot.model:SetAttribute("ProtectedUntil", 0)
	PlotService.Changed:Fire(plot.model)
end

-- Public API ---------------------------------------------------------------------------------

function PlotService.getPlotModel(player: Player): Model?
	local plot = plotByPlayer[player]
	return if plot then plot.model else nil
end

function PlotService.getPedestalPart(player: Player, slot: number): BasePart?
	local plot = plotByPlayer[player]
	if plot == nil or type(slot) ~= "number" then
		return nil
	end
	return plot.pedestals[slot]
end

-- The owner of the base that `model` is, or nil for a free base or a model that is not a base.
function PlotService.getPlotOwner(model: Instance): Player?
	for _, plot in plots do
		if plot.model == model then
			return plot.owner
		end
	end
	return nil
end

export type PedestalRef = {
	Part: BasePart,
	Slot: number,
	Plot: Model,
}

-- Every pedestal of every base (20 per base), used to attach the place and steal prompts once.
function PlotService.listPedestals(): { PedestalRef }
	local list: { PedestalRef } = {}
	for _, plot in plots do
		for slot, part in plot.pedestals do
			table.insert(list, { Part = part, Slot = slot, Plot = plot.model })
		end
	end
	return list
end

-- Re-reads the owner's saved pedestals and updates the attributes and the Core models above them.
function PlotService.refreshPedestals(player: Player)
	local plot = plotByPlayer[player]
	local data = DataService.getData(player)
	if plot == nil or data == nil then
		return
	end
	showPlacedCores(plot, data)
	PlotService.Changed:Fire(plot.model)
end

-- Why `owner`'s base cannot be raided right now, or nil when it can. Checked on the server at the moment of a steal.
function PlotService.raidBlockReason(owner: Player): string?
	local plot = plotByPlayer[owner]
	if plot == nil then
		return "That base has no owner in this server."
	end
	local lockedUntil = plot.model:GetAttribute("LockedUntil")
	if type(lockedUntil) == "number" and lockedUntil > workspace:GetServerTimeNow() then
		return "That base is locked."
	end
	local data = DataService.getData(owner)
	if data == nil then
		return "That base is not ready yet."
	end
	if CarryMath.protectionRemaining(data.Stats.PlaySeconds) > 0 then
		return "That player is a new player and is protected."
	end
	return nil
end

-- Income goes into an uncollected pool; the player collects it on the collector pad.
function PlotService.addToPool(player: Player, amount: number): boolean
	local plot = plotByPlayer[player]
	if plot == nil or not isFinitePositive(amount) or not DataService.isLoaded(player) then
		return false
	end
	local pool = math.min((pools[player] or 0) + amount, MAX_POOL)
	pools[player] = pool
	showPool(plot, pool)
	return true
end

function PlotService.getPool(player: Player): number
	return pools[player] or 0
end

-- Lifecycle ----------------------------------------------------------------------------------

local function findLobby(): Instance?
	local map = workspace:FindFirstChild(MapBuilder.MapName)
	return if map then map:FindFirstChild("LobbySpawn") else nil
end

-- Players without a base always respawn at the lobby, never at a random base spawn.
local function setLobbyRespawn(player: Player)
	local lobby = findLobby()
	if lobby and lobby:IsA("SpawnLocation") and plotByPlayer[player] == nil then
		player.RespawnLocation = lobby
	end
end

-- Moves every non-owner standing inside a locked base to the lobby. The barrier alone cannot stop an exploiter
-- who noclips, so the server enforces it with positions. Future steal paths must also check LockedUntil themselves.
local function ejectIntruders()
	local now = workspace:GetServerTimeNow()
	local half = Tuning.Plot.Size / 2
	for _, plot in plots do
		local lockedUntil = plot.model:GetAttribute("LockedUntil")
		if type(lockedUntil) == "number" and lockedUntil > now then
			local frame = plot.model:GetPivot()
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if character and player ~= plot.owner and root and root:IsA("BasePart") then
					local offset = frame:PointToObjectSpace(root.Position)
					if
						math.abs(offset.X) <= half
						and math.abs(offset.Z) <= half
						and offset.Y <= Tuning.Plot.WallHeight + 10
					then
						local lobby = findLobby()
						if lobby and lobby:IsA("BasePart") then
							character:PivotTo(lobby.CFrame + Vector3.new(0, 4, 0))
						end
					end
				end
			end
		end
	end
end

function PlotService.Init()
	MapBuilder.ensureCollisionGroups()
	local map = findMap()
	local bases = map:FindFirstChild("Bases")
	assert(bases, "PlotService: map has no Bases folder")
	for index = 1, Tuning.Server.PlotCount do
		local model = bases:FindFirstChild(`Plot{index}`)
		assert(model and model:IsA("Model"), `PlotService: Plot{index} is missing; run MapBuilder.Build()`)
		local plot = loadPlot(model)
		plots[index] = plot
		plot.prompt.Triggered:Connect(function(player: Player)
			onLockTriggered(plot, player)
		end)
		plot.collector.Touched:Connect(function(hit: BasePart)
			onCollectorTouched(plot, hit)
		end)
		resetLock(plot)
		plot.prompt.Enabled = false
		plot.spawn.Enabled = false
		showPedestals(plot, 0)
		showPool(plot, 0)
		setSignText(plot, "Free Base")
	end

	DataService.ProfileLoaded:Connect(function(player: Player, data: DataService.Data)
		assignPlot(player, data)
	end)

	-- Runs before the final save: uncollected income is paid out so a player never loses it by leaving.
	DataService.ProfileReleasing:Connect(function(player: Player, data: DataService.Data)
		local pool = pools[player]
		if pool ~= nil and pool > 0 then
			data.Stardust = math.min(data.Stardust + pool, MAX_POOL)
			data.TotalStardust = math.min(data.TotalStardust + pool, MAX_POOL)
		end
		pools[player] = nil
	end)

	Players.PlayerRemoving:Connect(releasePlot)
	Players.PlayerAdded:Connect(setLobbyRespawn)
	for _, player in Players:GetPlayers() do
		setLobbyRespawn(player)
	end
end

function PlotService.Start()
	task.spawn(function()
		while true do
			task.wait(Tuning.Plot.EjectIntervalSeconds)
			local ok, err = pcall(ejectIntruders)
			if not ok then
				warn(`PlotService: eject check failed: {err}`)
			end
		end
	end)
	-- Players whose data loaded before this service started.
	for _, player in Players:GetPlayers() do
		local data = DataService.getData(player)
		if data then
			assignPlot(player, data)
		end
	end
end

return PlotService
