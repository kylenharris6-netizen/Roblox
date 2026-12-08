--!strict
-- ServerScriptService > Server > Services > CombatService [ModuleScript]
-- The Tackle. The client only asks ("Tackle", no arguments); the server runs the 1.5 s wind-up, then picks the target
-- from server positions (range, facing, line of sight), ragdolls them for 2 s and makes a carrier drop the Core.
-- Cooldown, wind-up and ragdoll are mirrored to the player as attributes (server clock) so the HUD can show them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Config"):WaitForChild("Tuning"))
local Net = require(Shared:WaitForChild("Net"))
local CarryMath = require(Shared:WaitForChild("Util"):WaitForChild("CarryMath"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local CarryService = require(script.Parent:WaitForChild("CarryService"))
local Ragdoll = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Ragdoll"))
local SpeedControl = require(script.Parent.Parent.Util:WaitForChild("SpeedControl"))

local TACKLE_RATE_PER_SECOND = 2
local FEED_TACKLE_COLOR = Color3.fromRGB(255, 80, 60)
local LINE_OF_SIGHT_LIFT = Vector3.new(0, 1.5, 0)

local CombatService = {
	Priority = 40,
}

-- Bumped whenever a player's wind-up is cancelled or finishes, so a stale timer does nothing.
local windupToken: { [Player]: number } = {}
local readyAt: { [Player]: number } = {}
local ragdollToken: { [Player]: number } = {}

local function alive(player: Player): (BasePart?, Model?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, character
	end
	return nil, nil
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

-- Ragdolls the player's character for `seconds`, then stands them up (unless they died or respawned meanwhile).
function CombatService.ragdoll(player: Player, seconds: number, knockback: Vector3?): boolean
	local _, character = alive(player)
	if character == nil or not Ragdoll.apply(character, knockback) then
		return false
	end
	local token = (ragdollToken[player] or 0) + 1
	ragdollToken[player] = token
	player:SetAttribute("RagdollUntil", serverNow() + seconds)
	SpeedControl.refresh(player)
	task.delay(seconds, function()
		if ragdollToken[player] ~= token then
			return
		end
		player:SetAttribute("RagdollUntil", nil)
		Ragdoll.release(character)
		SpeedControl.refresh(player)
	end)
	return true
end

-- Picks the best valid target for `tackler` right now, or nil.
local function findTarget(tackler: Player, root: BasePart, character: Model): Player?
	local best: Player? = nil
	local bestCandidate: CarryMath.Candidate? = nil
	local look = root.CFrame.LookVector
	for _, other in Players:GetPlayers() do
		if other ~= tackler then
			local otherRoot, otherCharacter = alive(other)
			if otherRoot and otherCharacter and not Ragdoll.isRagdolled(otherCharacter) then
				local offset = otherRoot.Position - root.Position
				local distance = offset.Magnitude
				if
					CarryMath.inTackleReach(distance) and (distance < 0.5 or CarryMath.isFacing(look:Dot(offset.Unit)))
				then
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { character, otherCharacter }
					local blocked = workspace:Raycast(root.Position + LINE_OF_SIGHT_LIFT, offset, params)
					if blocked == nil or not blocked.Instance.CanCollide then
						local candidate: CarryMath.Candidate =
							{ Carrying = CarryService.isCarrying(other), Distance = distance }
						if CarryMath.betterTarget(candidate, bestCandidate) then
							best = other
							bestCandidate = candidate
						end
					end
				end
			end
		end
	end
	return best
end

local function resolveTackle(tackler: Player)
	local root, character = alive(tackler)
	if root == nil or character == nil or Ragdoll.isRagdolled(character) then
		return
	end
	local target = findTarget(tackler, root, character)
	if target == nil then
		return
	end
	local targetRoot = alive(target)
	if targetRoot == nil then
		return
	end
	local direction = targetRoot.Position - root.Position
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local push = if flat.Magnitude > 1e-3 then flat.Unit else root.CFrame.LookVector
	local knockback = push * Tuning.Tackle.KnockbackSpeed + Vector3.new(0, Tuning.Tackle.KnockbackSpeed * 0.3, 0)
	local hadCore = CarryService.isCarrying(target)
	-- The Core drops first, so it appears where the target stood, not wherever the ragdoll flings them.
	CarryService.drop(target, tackler)
	CombatService.ragdoll(target, Tuning.Tackle.RagdollSeconds, knockback)
	if hadCore then
		Net.fireAllClients(
			"StealFeed",
			`{tackler.DisplayName} tackled {target.DisplayName} and knocked the Core loose!`,
			FEED_TACKLE_COLOR
		)
	end
end

local function requestTackle(player: Player)
	if not DataService.isLoaded(player) then
		return
	end
	local root, character = alive(player)
	if root == nil or character == nil or Ragdoll.isRagdolled(character) then
		return
	end
	if windupToken[player] ~= nil and player:GetAttribute("TackleWindupUntil") ~= nil then
		return
	end
	if serverNow() < (readyAt[player] or 0) then
		return
	end
	local token = (windupToken[player] or 0) + 1
	windupToken[player] = token
	local resolveAt = serverNow() + Tuning.Tackle.WindupSeconds
	readyAt[player] = resolveAt + Tuning.Tackle.CooldownSeconds
	player:SetAttribute("TackleWindupUntil", resolveAt)
	player:SetAttribute("TackleReadyAt", readyAt[player])
	SpeedControl.refresh(player)
	task.delay(Tuning.Tackle.WindupSeconds, function()
		if windupToken[player] ~= token then
			return
		end
		player:SetAttribute("TackleWindupUntil", nil)
		SpeedControl.refresh(player)
		local ok, err = pcall(resolveTackle, player)
		if not ok then
			warn(`CombatService: tackle failed: {err}`)
		end
	end)
end

local function cancelWindup(player: Player)
	if player:GetAttribute("TackleWindupUntil") ~= nil then
		windupToken[player] = (windupToken[player] or 0) + 1
		player:SetAttribute("TackleWindupUntil", nil)
	end
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		-- A new body starts fresh: no wind-up, no ragdoll.
		cancelWindup(player)
		ragdollToken[player] = (ragdollToken[player] or 0) + 1
		player:SetAttribute("RagdollUntil", nil)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				cancelWindup(player)
				ragdollToken[player] = (ragdollToken[player] or 0) + 1
				player:SetAttribute("RagdollUntil", nil)
			end)
		end
	end)
end

function CombatService.Init()
	-- The request carries no data: the server decides who, if anyone, is hit.
	Net.onServerEvent("Tackle", TACKLE_RATE_PER_SECOND, function(player: Player, ...: unknown)
		if select("#", ...) > 0 then
			return
		end
		requestTackle(player)
	end)
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		windupToken[player] = nil
		readyAt[player] = nil
		ragdollToken[player] = nil
	end)
end

function CombatService.Start()
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
end

return CombatService
