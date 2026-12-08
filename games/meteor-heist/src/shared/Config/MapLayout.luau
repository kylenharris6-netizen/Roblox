--!strict
-- ReplicatedStorage > Shared > Config > MapLayout [ModuleScript]
-- Pure geometry for the base ring. Returns plain numbers so MapBuilder, PlotService and the tests agree.
-- Every base has a local frame whose origin is the base center and whose -Z axis faces the Crater Field.

local Tuning = require(script.Parent:WaitForChild("Tuning"))

local MapLayout = {}

-- Angle (radians) of base `index` (1 to PlotCount) around the ring.
function MapLayout.plotAngle(index: number): number
	return (index - 1) * (2 * math.pi / Tuning.Server.PlotCount)
end

-- World X and Z of the center of base `index`.
function MapLayout.plotCenter(index: number): (number, number)
	local angle = MapLayout.plotAngle(index)
	return math.cos(angle) * Tuning.Map.RingRadius, math.sin(angle) * Tuning.Map.RingRadius
end

-- Local X and Z of pedestal `slot` (1 to MaxPedestals) inside a base: rows of PedestalColumns, rows toward the back wall.
function MapLayout.pedestalLocal(slot: number): (number, number)
	local columns = Tuning.Plot.PedestalColumns
	local spacing = Tuning.Plot.PedestalSpacing
	local row = math.floor((slot - 1) / columns)
	local column = (slot - 1) % columns
	local x = (column - (columns - 1) / 2) * spacing
	local z = -2 + row * spacing
	return x, z
end

-- How many pedestals a player has unlocked. `hasVip` adds the VIP pass pedestal.
function MapLayout.pedestalCount(rebirths: number, hasVip: boolean): number
	local count = Tuning.Base.StartingPedestals + rebirths * Tuning.Rebirth.PedestalsPerRebirth
	if hasVip then
		count += 1
	end
	return math.clamp(math.floor(count), 1, Tuning.Base.MaxPedestals)
end

-- Local X and Z for the fixed furniture of a base.
MapLayout.Furniture = {
	Spawn = { x = -20, z = -20 },
	Collector = { x = 0, z = -14 },
	LockButton = { x = 20, z = -20 },
}

return MapLayout
