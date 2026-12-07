--!strict
-- ReplicatedStorage > Shared > Util > WeightedRandom [ModuleScript]
-- Weighted picks and the meteor rarity roll. Takes a Random object so results are testable.

local Rarities = require(script.Parent.Parent.Config.Rarities)

export type RollOptions = {
	-- Multiplies the weight of Rare and better tiers. 1 = no luck.
	Luck: number?,
	-- Multiplies the weight of Common and Uncommon tiers (used for minor meteors).
	LowTierBias: number?,
	-- Lowest rarity Order allowed (e.g. 3 = Rare or better, for Summon products).
	MinOrder: number?,
}

local LUCK_FROM_ORDER = 3
local LOW_TIER_MAX_ORDER = 2

local WeightedRandom = {}

-- entries: array of items, weightOf: returns each item's weight (>= 0). Returns nil if all weights are 0.
function WeightedRandom.pick<T>(rng: Random, entries: { T }, weightOf: (T) -> number): T?
	local total = 0
	for _, entry in entries do
		total += math.max(0, weightOf(entry))
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:NextNumber() * total
	local running = 0
	for _, entry in entries do
		running += math.max(0, weightOf(entry))
		if roll < running then
			return entry
		end
	end
	return entries[#entries]
end

-- Effective weight of a rarity under the given options.
function WeightedRandom.rarityWeight(rarity: Rarities.Rarity, options: RollOptions?): number
	local luck = math.max(1, (options and options.Luck) or 1)
	local bias = math.max(0, (options and options.LowTierBias) or 1)
	local minOrder = (options and options.MinOrder) or 1
	if rarity.Order < minOrder then
		return 0
	end
	local weight = rarity.Weight
	if rarity.Order >= LUCK_FROM_ORDER then
		weight *= luck
	end
	if rarity.Order <= LOW_TIER_MAX_ORDER then
		weight *= bias
	end
	return weight
end

-- Rolls a rarity name for a meteor.
function WeightedRandom.rollRarity(rng: Random, options: RollOptions?): string
	local picked = WeightedRandom.pick(rng, Rarities.List, function(rarity: Rarities.Rarity): number
		return WeightedRandom.rarityWeight(rarity, options)
	end)
	assert(picked, "rollRarity: no rarity has weight under these options")
	return picked.Name
end

-- Exact probability of each rarity under the given options (for the odds panel).
function WeightedRandom.rarityOdds(options: RollOptions?): { [string]: number }
	local total = 0
	for _, rarity in Rarities.List do
		total += WeightedRandom.rarityWeight(rarity, options)
	end
	local odds: { [string]: number } = {}
	for _, rarity in Rarities.List do
		odds[rarity.Name] = if total > 0 then WeightedRandom.rarityWeight(rarity, options) / total else 0
	end
	return odds
end

return WeightedRandom
