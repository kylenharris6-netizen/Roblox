--!strict
-- ServerScriptService > Server > Util > SpeedControl [ModuleScript]
-- The single place that sets a player's WalkSpeed on the server. It reads what the player is doing from
-- attributes the services set (Carrying, TackleWindupUntil, RagdollUntil) so carrying, winding up and
-- ragdoll never fight over the number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryMath = require(Shared:WaitForChild("Util"):WaitForChild("CarryMath"))

local DataService = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("DataService"))

local SpeedControl = {}

local function activeUntil(player: Player, attribute: string): boolean
	local value = player:GetAttribute(attribute)
	return type(value) == "number" and value > workspace:GetServerTimeNow()
end

function SpeedControl.refresh(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	local speedLevel = 0
	local strengthLevel = 0
	local data = DataService.getData(player)
	if data then
		speedLevel = data.Upgrades.Speed or 0
		strengthLevel = data.Upgrades.Strength or 0
	end
	local carrying = player:GetAttribute("CarryCoreId") ~= nil
	local winding = activeUntil(player, "TackleWindupUntil")
	local ragdolled = activeUntil(player, "RagdollUntil")
	humanoid.WalkSpeed = CarryMath.walkSpeed(speedLevel, strengthLevel, carrying, winding, ragdolled)
end

return SpeedControl
