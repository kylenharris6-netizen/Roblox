--!strict
-- ReplicatedStorage > Shared > Util > CarryMath [ModuleScript]
-- Pure rules for carrying, tackling and raid protection. No Roblox instances, so the unit tests can run them.

local Tuning = require(script.Parent.Parent:WaitForChild("Config"):WaitForChild("Tuning"))
local Upgrades = require(script.Parent.Parent.Config:WaitForChild("Upgrades"))

local CarryMath = {}

export type Candidate = {
	Carrying: boolean,
	Distance: number,
}

-- Share of walk speed lost while carrying. Each Strength level removes part of the slow, down to a floor.
function CarryMath.slowPercent(strengthLevel: number): number
	local level = math.clamp(math.floor(strengthLevel), 0, Upgrades.ById.Strength.MaxLevel)
	local slow = Tuning.Carry.SlowPercent - level * Tuning.Carry.StrengthSlowReductionPerLevel
	return math.max(Tuning.Carry.MinSlowPercent, slow)
end

-- The WalkSpeed the server sets for a player, from their upgrade levels and what they are doing.
function CarryMath.walkSpeed(
	speedLevel: number,
	strengthLevel: number,
	carrying: boolean,
	winding: boolean,
	ragdolled: boolean
): number
	if ragdolled then
		return 0
	end
	local level = math.clamp(math.floor(speedLevel), 0, Upgrades.ById.Speed.MaxLevel)
	local speed = Tuning.Carry.BaseWalkSpeed + level * Upgrades.ById.Speed.EffectPerLevel
	if carrying then
		speed *= 1 - CarryMath.slowPercent(strengthLevel)
	end
	if winding then
		speed *= Tuning.Tackle.WindupSpeedFactor
	end
	return speed
end

-- Seconds of new-player protection left for someone who has played `playSeconds` seconds (0 when it is over).
function CarryMath.protectionRemaining(playSeconds: number): number
	if playSeconds ~= playSeconds then
		return Tuning.Base.NewPlayerProtectionSeconds
	end
	return math.max(0, Tuning.Base.NewPlayerProtectionSeconds - math.max(0, playSeconds))
end

-- True when a target at `distance` studs is inside tackle reach (range plus the latency leeway).
function CarryMath.inTackleReach(distance: number): boolean
	return distance == distance and distance <= Tuning.Tackle.RangeStuds + Tuning.Tackle.LeewayStuds
end

-- True when `facingDot` (tackler look vector dot direction to target) is within the allowed cone.
function CarryMath.isFacing(facingDot: number): boolean
	return facingDot == facingDot and facingDot >= Tuning.Tackle.MinFacingDot
end

-- Is candidate `a` a better tackle target than `b`? Carriers first, then the nearer one.
function CarryMath.betterTarget(a: Candidate, b: Candidate?): boolean
	if b == nil then
		return true
	end
	if a.Carrying ~= b.Carrying then
		return a.Carrying
	end
	return a.Distance < b.Distance
end

-- A hold of `heldSeconds` satisfies a prompt that needs `requiredSeconds`, allowing for network jitter.
function CarryMath.holdSatisfied(heldSeconds: number, requiredSeconds: number): boolean
	return heldSeconds == heldSeconds and heldSeconds >= requiredSeconds * Tuning.Base.HoldTolerance
end

return CarryMath
