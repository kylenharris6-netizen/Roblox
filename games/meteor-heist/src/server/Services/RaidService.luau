--!strict
-- ServerScriptService > Server > Services > RaidService [ModuleScript]
-- The two things a player does at a pedestal. Owners place the Core they carry on an empty pedestal ("Place Core").
-- Anyone else can raid an occupied pedestal ("Steal Core", hold 2 s) while the owner is in the server, the base is
-- not locked and the owner is past the new-player protection. No remotes: both are server-side ProximityPrompts,
-- and every rule is decided from server positions, server data and server time.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CoreCatalog = require(Shared:WaitForChild("Config"):WaitForChild("CoreCatalog"))
local Tuning = require(Shared.Config:WaitForChild("Tuning"))
local Net = require(Shared:WaitForChild("Net"))
local CarryMath = require(Shared:WaitForChild("Util"):WaitForChild("CarryMath"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))
local CarryService = require(script.Parent:WaitForChild("CarryService"))
local Ragdoll = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Ragdoll"))

local PROMPT_TAG = "PedestalPrompt"
local NOTICE_COLOR = Color3.fromRGB(200, 200, 215)
local FEED_RAID_COLOR = Color3.fromRGB(255, 138, 0)

type Hold = {
	StartedAt: number,
	Position: Vector3,
}

local RaidService = {
	Priority = 60,
}

local stealPrompts: { [BasePart]: ProximityPrompt } = {}
local placePrompts: { [BasePart]: ProximityPrompt } = {}
local holds: { [ProximityPrompt]: { [Player]: Hold } } = {}

local function notice(player: Player, text: string)
	Net.fireClient("Announcement", player, text, NOTICE_COLOR)
end

local function standingRoot(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		character
		and root
		and root:IsA("BasePart")
		and humanoid
		and humanoid.Health > 0
		and not Ragdoll.isRagdolled(character)
	then
		return root
	end
	return nil
end

local function makePrompt(part: BasePart, name: string, action: string, hold: number, role: string): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = "Pedestal"
	prompt.HoldDuration = hold
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Tuning.Plot.LockPromptDistance
	-- The HUD reads these two attributes to show each prompt only to the right people (owner or raider).
	prompt:SetAttribute("Role", role)
	prompt:SetAttribute("Active", false)
	prompt.Parent = part
	CollectionService:AddTag(prompt, PROMPT_TAG)
	holds[prompt] = {}
	return prompt
end

-- Prompt state follows the pedestal: Place shows on unlocked empty pedestals, Steal on occupied ones.
local function updatePrompts(plotModel: Model)
	for _, ref in PlotService.listPedestals() do
		if ref.Plot == plotModel then
			local unlocked = ref.Part:GetAttribute("Unlocked") == true
			local occupied = ref.Part:GetAttribute("CoreId") ~= nil
			local place = placePrompts[ref.Part]
			local steal = stealPrompts[ref.Part]
			if place then
				place:SetAttribute("Active", unlocked and not occupied)
			end
			if steal then
				steal:SetAttribute("Active", unlocked and occupied)
			end
		end
	end
end

local function pedestalOf(part: BasePart): (Model?, number?)
	for _, ref in PlotService.listPedestals() do
		if ref.Part == part then
			return ref.Plot, ref.Slot
		end
	end
	return nil, nil
end

local function onPlace(part: BasePart, player: Player)
	local plotModel, slot = pedestalOf(part)
	if plotModel == nil or slot == nil or PlotService.getPlotOwner(plotModel) ~= player then
		return
	end
	local root = standingRoot(player)
	if root == nil or (root.Position - part.Position).Magnitude > Tuning.Base.PlaceMaxDistance then
		return
	end
	if part:GetAttribute("Unlocked") ~= true then
		return
	end
	local data = DataService.getData(player)
	local key = tostring(slot)
	if data == nil or data.Pedestals[key] ~= nil then
		return
	end
	local info = CarryService.getCarried(player)
	if info == nil then
		notice(player, "Carry a Core here to place it.")
		return
	end
	-- Everything from here to the end is synchronous: the Core leaves the player's hands and enters the data together.
	local taken = CarryService.take(player)
	if taken == nil then
		return
	end
	data.Pedestals[key] = { CoreId = taken.CoreId, Mutation = taken.Mutation, PlacedAt = os.time() }
	DataService.markIndexed(player, taken.CoreId, taken.Mutation)
	PlotService.refreshPedestals(player)
end

local function holdSatisfied(prompt: ProximityPrompt, player: Player, root: BasePart): boolean
	local hold = holds[prompt][player]
	-- A hold pays for one attempt only, so a failed attempt cannot be repeated without holding again.
	holds[prompt][player] = nil
	if hold == nil then
		return false
	end
	if not CarryMath.holdSatisfied(os.clock() - hold.StartedAt, Tuning.Base.StealHoldSeconds) then
		return false
	end
	return (root.Position - hold.Position).Magnitude <= Tuning.Crack.CancelMoveStuds
end

local function onSteal(part: BasePart, prompt: ProximityPrompt, thief: Player)
	local plotModel, slot = pedestalOf(part)
	if plotModel == nil or slot == nil then
		return
	end
	local victim = PlotService.getPlotOwner(plotModel)
	if victim == nil or victim == thief then
		return
	end
	local root = standingRoot(thief)
	if root == nil or (root.Position - part.Position).Magnitude > Tuning.Base.StealMaxDistance then
		return
	end
	if not holdSatisfied(prompt, thief, root) then
		return
	end
	if CarryService.isCarrying(thief) then
		notice(thief, "You are already carrying a Core.")
		return
	end
	local blockReason = PlotService.raidBlockReason(victim)
	if blockReason ~= nil then
		notice(thief, blockReason)
		return
	end
	local victimData = DataService.getData(victim)
	local key = tostring(slot)
	local entry = if victimData then victimData.Pedestals[key] else nil
	if victimData == nil or entry == nil then
		return
	end
	local coreId = entry.CoreId
	local mutation = entry.Mutation
	-- Hand the Core to the thief first; only if that worked is it removed from the victim, so nothing is lost or copied.
	if not CarryService.give(thief, coreId, mutation, victim.UserId) then
		return
	end
	victimData.Pedestals[key] = nil
	DataService.update(thief, function(data: DataService.Data)
		data.Stats.Steals += 1
	end)
	DataService.update(victim, function(data: DataService.Data)
		data.Stats.TimesStolenFrom += 1
	end)
	PlotService.refreshPedestals(victim)
	local core = CoreCatalog.get(coreId)
	local coreName = if core then core.Name else "a Core"
	Net.fireAllClients(
		"StealFeed",
		`{thief.DisplayName} raided {victim.DisplayName} and took {coreName}!`,
		FEED_RAID_COLOR
	)
	notice(victim, `{thief.DisplayName} stole your {coreName}! Tackle them to get it back.`)
end

local function attachPrompts(part: BasePart)
	local place = makePrompt(part, "PlacePrompt", "Place Core", Tuning.Base.PlaceHoldSeconds, "Place")
	place.Triggered:Connect(function(player: Player)
		onPlace(part, player)
	end)
	placePrompts[part] = place

	local steal = makePrompt(part, "StealPrompt", "Steal Core", Tuning.Base.StealHoldSeconds, "Steal")
	steal.PromptButtonHoldBegan:Connect(function(player: Player)
		local root = standingRoot(player)
		if root then
			holds[steal][player] = { StartedAt = os.clock(), Position = root.Position }
		end
	end)
	steal.PromptButtonHoldEnded:Connect(function(player: Player)
		-- Triggered fires before HoldEnded when the hold completes, so clearing here is safe.
		holds[steal][player] = nil
	end)
	steal.Triggered:Connect(function(player: Player)
		onSteal(part, steal, player)
	end)
	stealPrompts[part] = steal
end

function RaidService.Init()
	PlotService.Changed:Connect(updatePrompts)
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, perPlayer in holds do
			perPlayer[player] = nil
		end
	end)
end

function RaidService.Start()
	for _, ref in PlotService.listPedestals() do
		attachPrompts(ref.Part)
	end
	for _, ref in PlotService.listPedestals() do
		updatePrompts(ref.Plot)
	end
end

return RaidService
