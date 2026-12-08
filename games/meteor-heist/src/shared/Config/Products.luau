--!strict
-- ReplicatedStorage > Shared > Config > Products [ModuleScript]
-- Gamepasses and developer products from the bible (section 3).
-- Id is the asset id from the Creator Dashboard. An Id of 0 means "not created yet": the shop hides it
-- and the server refuses to grant it. Fill these in during Session 8 after creating them on the dashboard.

export type Pass = {
	Key: string,
	Name: string,
	Id: number,
	PriceRobux: number,
	Description: string,
}

export type Product = {
	Key: string,
	Name: string,
	Id: number,
	PriceRobux: number,
	Description: string,
	OncePerAccount: boolean,
	RandomReward: boolean,
}

local passes: { Pass } = {
	{
		Key = "DoubleStardust",
		Name = "2x Stardust",
		Id = 0,
		PriceRobux = 399,
		Description = "Double all Stardust income.",
	},
	{
		Key = "DoubleLuck",
		Name = "2x Meteor Luck",
		Id = 0,
		PriceRobux = 299,
		Description = "Double luck on every meteor.",
	},
	{
		Key = "VIP",
		Name = "VIP",
		Id = 0,
		PriceRobux = 249,
		Description = "VIP tag, early crater alert, +1 pedestal, full offline earnings.",
	},
	{ Key = "AutoCrack", Name = "Auto-Crack", Id = 0, PriceRobux = 199, Description = "Crack meteors twice as fast." },
}

local products: { Product } = {
	{
		Key = "StarterPack",
		Name = "Starter Pack",
		Id = 0,
		PriceRobux = 49,
		Description = "A Rare Core and a 30 minute 2x boost.",
		OncePerAccount = true,
		RandomReward = true,
	},
	{
		Key = "SummonSmall",
		Name = "Summon Meteor",
		Id = 0,
		PriceRobux = 99,
		Description = "Call a meteor (Rare or better) and get a head start.",
		OncePerAccount = false,
		RandomReward = true,
	},
	{
		Key = "SummonLarge",
		Name = "Summon Big Meteor",
		Id = 0,
		PriceRobux = 399,
		Description = "Call a meteor (Epic or better) and get a head start.",
		OncePerAccount = false,
		RandomReward = true,
	},
	{
		Key = "SummonHuge",
		Name = "Summon Mega Meteor",
		Id = 0,
		PriceRobux = 1499,
		Description = "Call a meteor (Legendary or better) and get a head start.",
		OncePerAccount = false,
		RandomReward = true,
	},
	{
		Key = "ShieldDome",
		Name = "Shield Dome",
		Id = 0,
		PriceRobux = 25,
		Description = "Your base cannot be raided for 15 minutes.",
		OncePerAccount = false,
		RandomReward = false,
	},
	{
		Key = "InstantRebirth",
		Name = "Instant Rebirth",
		Id = 0,
		PriceRobux = 149,
		Description = "Rebirth now without paying the Stardust cost.",
		OncePerAccount = false,
		RandomReward = false,
	},
}

local passByKey: { [string]: Pass } = {}
local passById: { [number]: Pass } = {}
for _, pass in passes do
	passByKey[pass.Key] = pass
	if pass.Id ~= 0 then
		passById[pass.Id] = pass
	end
end

local productByKey: { [string]: Product } = {}
local productById: { [number]: Product } = {}
for _, product in products do
	productByKey[product.Key] = product
	if product.Id ~= 0 then
		productById[product.Id] = product
	end
end

local Products = {
	Passes = passes,
	PassByKey = passByKey,
	PassById = passById,
	DevProducts = products,
	ProductByKey = productByKey,
	ProductById = productById,
}

function Products.isLive(item: Pass | Product): boolean
	return item.Id ~= 0
end

return Products
