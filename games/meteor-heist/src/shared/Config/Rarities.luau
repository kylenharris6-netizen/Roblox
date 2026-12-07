--!strict
-- ReplicatedStorage > Shared > Config > Rarities [ModuleScript]
-- Core rarity tiers, in ascending order. Weight is the relative spawn weight (they sum to 100).
-- Source of truth: games/meteor-heist/docs/bible.md, section 2.

export type Rarity = {
	Name: string,
	Order: number,
	Weight: number,
	Color: Color3,
	AccentColor: Color3,
	IncomeMin: number,
	IncomeMax: number,
	Announce: boolean,
	InstantCrack: boolean,
}

local list: { Rarity } = {
	{
		Name = "Common",
		Order = 1,
		Weight = 55,
		Color = Color3.fromHex("B8C4D6"),
		AccentColor = Color3.fromHex("8A96A8"),
		IncomeMin = 1,
		IncomeMax = 5,
		Announce = false,
		InstantCrack = false,
	},
	{
		Name = "Uncommon",
		Order = 2,
		Weight = 25,
		Color = Color3.fromHex("5CE07A"),
		AccentColor = Color3.fromHex("2FA84E"),
		IncomeMin = 8,
		IncomeMax = 25,
		Announce = false,
		InstantCrack = false,
	},
	{
		Name = "Rare",
		Order = 3,
		Weight = 12,
		Color = Color3.fromHex("3FA9FF"),
		AccentColor = Color3.fromHex("1C6FD1"),
		IncomeMin = 40,
		IncomeMax = 120,
		Announce = false,
		InstantCrack = false,
	},
	{
		Name = "Epic",
		Order = 4,
		Weight = 5.5,
		Color = Color3.fromHex("B35CFF"),
		AccentColor = Color3.fromHex("7A2BD1"),
		IncomeMin = 200,
		IncomeMax = 600,
		Announce = false,
		InstantCrack = false,
	},
	{
		Name = "Legendary",
		Order = 5,
		Weight = 2,
		Color = Color3.fromHex("FFB020"),
		AccentColor = Color3.fromHex("D17A00"),
		IncomeMin = 1000,
		IncomeMax = 4000,
		Announce = false,
		InstantCrack = false,
	},
	{
		Name = "Mythic",
		Order = 6,
		Weight = 0.45,
		Color = Color3.fromHex("FF3D6E"),
		AccentColor = Color3.fromHex("C4103E"),
		IncomeMin = 10000,
		IncomeMax = 40000,
		Announce = true,
		InstantCrack = true,
	},
	{
		Name = "Secret",
		Order = 7,
		Weight = 0.05,
		Color = Color3.fromHex("FFFFFF"),
		AccentColor = Color3.fromHex("FF7AF5"),
		IncomeMin = 150000,
		IncomeMax = 600000,
		Announce = true,
		InstantCrack = true,
	},
}

local byName: { [string]: Rarity } = {}
for _, rarity in list do
	byName[rarity.Name] = rarity
end

local Rarities = {
	List = list,
	ByName = byName,
}

function Rarities.get(name: string): Rarity
	local rarity = byName[name]
	assert(rarity, `Unknown rarity '{name}'`)
	return rarity
end

function Rarities.totalWeight(): number
	local total = 0
	for _, rarity in list do
		total += rarity.Weight
	end
	return total
end

return Rarities
