--!strict
-- ReplicatedStorage > Shared > Config > Upgrades [ModuleScript]
-- Stardust upgrades. Cost of level n (starting at 0) = BaseCost * Growth^n. Effect is per level.

export type Upgrade = {
	Id: string,
	Name: string,
	Description: string,
	MaxLevel: number,
	BaseCost: number,
	Growth: number,
	EffectPerLevel: number,
}

local list: { Upgrade } = {
	{
		Id = "Speed",
		Name = "Thrusters",
		Description = "+1 walk speed per level",
		MaxLevel = 20,
		BaseCost = 100,
		Growth = 1.6,
		EffectPerLevel = 1,
	},
	{
		Id = "Strength",
		Name = "Grip Gauntlets",
		Description = "Less slowdown while carrying a Core",
		MaxLevel = 9,
		BaseCost = 250,
		Growth = 1.9,
		EffectPerLevel = 1,
	},
	{
		Id = "Luck",
		Name = "Star Charts",
		Description = "+5% meteor luck per level",
		MaxLevel = 15,
		BaseCost = 500,
		Growth = 2.1,
		EffectPerLevel = 0.05,
	},
}

local byId: { [string]: Upgrade } = {}
for _, upgrade in list do
	byId[upgrade.Id] = upgrade
end

local Upgrades = {
	List = list,
	ById = byId,
}

-- Returns the Stardust cost to buy the next level, or nil when already at max level.
function Upgrades.costForNext(id: string, currentLevel: number): number?
	local upgrade = byId[id]
	assert(upgrade, `Unknown upgrade '{id}'`)
	if currentLevel >= upgrade.MaxLevel then
		return nil
	end
	return math.floor(upgrade.BaseCost * upgrade.Growth ^ currentLevel)
end

return Upgrades
