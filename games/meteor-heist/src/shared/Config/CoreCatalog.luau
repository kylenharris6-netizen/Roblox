--!strict
-- ReplicatedStorage > Shared > Config > CoreCatalog [ModuleScript]
-- All 60 collectible Cores. Each has a data recipe that CoreBuilder turns into parts (no meshes).
-- Income is Stardust per second before mutation, rebirth and pass multipliers.

local Rarities = require(script.Parent.Rarities)

export type Recipe = {
	CoreColor: Color3,
	AccentColor: Color3,
	ShellMaterial: Enum.Material,
	ShellTransparency: number,
	Rings: number,
	Spikes: number,
	Size: number,
	LightRange: number,
	Aura: boolean,
	Orbiters: number,
}

export type Core = {
	Id: string,
	Name: string,
	Rarity: string,
	Income: number,
	Recipe: Recipe,
}

local function recipe(
	core: string,
	accent: string,
	shell: Enum.Material,
	transparency: number,
	rings: number,
	spikes: number,
	size: number,
	lightRange: number,
	aura: boolean,
	orbiters: number
): Recipe
	return {
		CoreColor = Color3.fromHex(core),
		AccentColor = Color3.fromHex(accent),
		ShellMaterial = shell,
		ShellTransparency = transparency,
		Rings = rings,
		Spikes = spikes,
		Size = size,
		LightRange = lightRange,
		Aura = aura,
		Orbiters = orbiters,
	}
end

local M = Enum.Material

-- stylua: ignore start
local list: { Core } = {
	-- Common
	{ Id = "pebble_core", Name = "Pebble Core", Rarity = "Common", Income = 1, Recipe = recipe("C3D0D6", "8F95B0", M.Glass, 0.45, 1, 3, 1.6, 6, false, 0) },
	{ Id = "dust_nugget", Name = "Dust Nugget", Rarity = "Common", Income = 1, Recipe = recipe("C3D2E3", "908FBD", M.ForceField, 0.2, 0, 0, 1.75, 6, false, 0) },
	{ Id = "grey_drift", Name = "Grey Drift", Rarity = "Common", Income = 1, Recipe = recipe("A3ABC9", "8074A3", M.Glass, 0.45, 0, 0, 1.9, 6, false, 0) },
	{ Id = "cinder_chip", Name = "Cinder Chip", Rarity = "Common", Income = 2, Recipe = recipe("C3CFD6", "8F94B0", M.Neon, 0.7, 0, 3, 1.6, 6, false, 0) },
	{ Id = "static_bead", Name = "Static Bead", Rarity = "Common", Income = 2, Recipe = recipe("C3D0E3", "938FBD", M.Foil, 0.6, 1, 0, 1.75, 6, false, 0) },
	{ Id = "moon_grit", Name = "Moon Grit", Rarity = "Common", Income = 2, Recipe = recipe("A3A9C9", "8374A3", M.ForceField, 0.2, 0, 0, 1.9, 6, false, 0) },
	{ Id = "ash_orb", Name = "Ash Orb", Rarity = "Common", Income = 2, Recipe = recipe("C3CED6", "8F92B0", M.Glass, 0.45, 0, 3, 1.6, 6, false, 0) },
	{ Id = "pale_shard", Name = "Pale Shard", Rarity = "Common", Income = 3, Recipe = recipe("C3CEE3", "958FBD", M.ForceField, 0.2, 0, 0, 1.75, 6, false, 0) },
	{ Id = "gravel_gem", Name = "Gravel Gem", Rarity = "Common", Income = 3, Recipe = recipe("A3A7C9", "8574A3", M.Glass, 0.45, 1, 0, 1.9, 6, false, 0) },
	{ Id = "lint_comet", Name = "Lint Comet", Rarity = "Common", Income = 4, Recipe = recipe("C3CDD6", "8F90B0", M.Neon, 0.7, 0, 3, 1.6, 6, false, 0) },
	{ Id = "crumb_star", Name = "Crumb Star", Rarity = "Common", Income = 4, Recipe = recipe("C3CCE3", "988FBD", M.Foil, 0.6, 0, 0, 1.75, 6, false, 0) },
	{ Id = "dim_spark", Name = "Dim Spark", Rarity = "Common", Income = 5, Recipe = recipe("A3BEC9", "747FA3", M.ForceField, 0.2, 0, 0, 1.9, 6, false, 0) },
	-- Uncommon
	{ Id = "moss_nova", Name = "Moss Nova", Rarity = "Uncommon", Income = 8, Recipe = recipe("70E067", "43BA73", M.ForceField, 0.2, 1, 3, 1.95, 9, false, 0) },
	{ Id = "jade_ripple", Name = "Jade Ripple", Rarity = "Uncommon", Income = 9, Recipe = recipe("61ED79", "3DC797", M.Glass, 0.45, 2, 6, 2.1, 9, false, 0) },
	{ Id = "lime_pulsar", Name = "Lime Pulsar", Rarity = "Uncommon", Income = 10, Recipe = recipe("4CD383", "2DAD9E", M.Neon, 0.7, 3, 0, 2.25, 9, false, 0) },
	{ Id = "fern_halo", Name = "Fern Halo", Rarity = "Uncommon", Income = 11, Recipe = recipe("69E067", "43BA7A", M.Foil, 0.6, 0, 5, 1.95, 9, false, 0) },
	{ Id = "mint_quasar", Name = "Mint Quasar", Rarity = "Uncommon", Income = 13, Recipe = recipe("61ED81", "3DC79F", M.ForceField, 0.2, 1, 8, 2.1, 9, false, 0) },
	{ Id = "clover_comet", Name = "Clover Comet", Rarity = "Uncommon", Income = 14, Recipe = recipe("4CD38B", "2DADA6", M.Glass, 0.45, 2, 0, 2.25, 9, false, 0) },
	{ Id = "sprout_star", Name = "Sprout Star", Rarity = "Uncommon", Income = 16, Recipe = recipe("67E06D", "43BA82", M.ForceField, 0.2, 3, 7, 1.95, 9, false, 0) },
	{ Id = "leaf_orbit", Name = "Leaf Orbit", Rarity = "Uncommon", Income = 18, Recipe = recipe("61ED89", "3DC7A7", M.Glass, 0.45, 0, 3, 2.1, 9, false, 0) },
	{ Id = "viper_glow", Name = "Viper Glow", Rarity = "Uncommon", Income = 20, Recipe = recipe("4CD393", "2DACAD", M.Neon, 0.7, 1, 0, 2.25, 9, false, 0) },
	{ Id = "pickle_planet", Name = "Pickle Planet", Rarity = "Uncommon", Income = 22, Recipe = recipe("67E074", "43BA89", M.Foil, 0.6, 2, 2, 1.95, 9, false, 0) },
	{ Id = "toxic_drop", Name = "Toxic Drop", Rarity = "Uncommon", Income = 25, Recipe = recipe("61ED92", "3DC7AF", M.ForceField, 0.2, 3, 5, 2.1, 9, false, 0) },
	-- Rare
	{ Id = "tide_core", Name = "Tide Core", Rarity = "Rare", Income = 40, Recipe = recipe("4CE4FF", "2B6BD9", M.Glass, 0.45, 2, 4, 2.3, 12, true, 0) },
	{ Id = "frost_comet", Name = "Frost Comet", Rarity = "Rare", Income = 45, Recipe = recipe("3FB5FF", "2039D9", M.Neon, 0.7, 3, 0, 2.45, 12, true, 0) },
	{ Id = "azure_ring", Name = "Azure Ring", Rarity = "Rare", Income = 51, Recipe = recipe("3078F2", "2814CC", M.Foil, 0.6, 0, 3, 2.6, 12, true, 0) },
	{ Id = "sapphire_pulse", Name = "Sapphire Pulse", Rarity = "Rare", Income = 58, Recipe = recipe("4CDAFF", "2B61D9", M.ForceField, 0.2, 1, 6, 2.3, 12, true, 0) },
	{ Id = "neptune_pearl", Name = "Neptune Pearl", Rarity = "Rare", Income = 65, Recipe = recipe("3FA9FF", "202DD9", M.Glass, 0.45, 2, 0, 2.45, 12, true, 0) },
	{ Id = "glacier_heart", Name = "Glacier Heart", Rarity = "Rare", Income = 74, Recipe = recipe("306CF2", "3314CC", M.ForceField, 0.2, 3, 5, 2.6, 12, true, 0) },
	{ Id = "sky_lantern", Name = "Sky Lantern", Rarity = "Rare", Income = 83, Recipe = recipe("4CCFFF", "2B57D9", M.Glass, 0.45, 0, 8, 2.3, 12, true, 0) },
	{ Id = "cobalt_spire", Name = "Cobalt Spire", Rarity = "Rare", Income = 94, Recipe = recipe("3F9DFF", "2022D9", M.Neon, 0.7, 1, 0, 2.45, 12, true, 0) },
	{ Id = "ripple_moon", Name = "Ripple Moon", Rarity = "Rare", Income = 110, Recipe = recipe("3061F2", "3E14CC", M.Foil, 0.6, 2, 7, 2.6, 12, true, 0) },
	{ Id = "hydro_nova", Name = "Hydro Nova", Rarity = "Rare", Income = 120, Recipe = recipe("4CC4FF", "2B4CD9", M.ForceField, 0.2, 3, 3, 2.3, 12, true, 0) },
	-- Epic
	{ Id = "phantom_prism", Name = "Phantom Prism", Rarity = "Epic", Income = 200, Recipe = recipe("8C69FF", "AE44D9", M.Neon, 0.7, 3, 0, 2.65, 15, true, 1) },
	{ Id = "amethyst_eye", Name = "Amethyst Eye", Rarity = "Epic", Income = 230, Recipe = recipe("A95CFF", "D139D9", M.Foil, 0.6, 0, 8, 2.8, 15, true, 2) },
	{ Id = "warp_bloom", Name = "Warp Bloom", Rarity = "Epic", Income = 260, Recipe = recipe("C24BF2", "CC2BAD", M.ForceField, 0.2, 1, 4, 2.95, 15, true, 3) },
	{ Id = "nebula_fang", Name = "Nebula Fang", Rarity = "Epic", Income = 300, Recipe = recipe("9569FF", "B744D9", M.Glass, 0.45, 2, 0, 2.65, 15, true, 1) },
	{ Id = "plasma_lotus", Name = "Plasma Lotus", Rarity = "Epic", Income = 350, Recipe = recipe("B35CFF", "D939D7", M.ForceField, 0.2, 3, 3, 2.8, 15, true, 2) },
	{ Id = "ultraviolet_crown", Name = "Ultraviolet Crown", Rarity = "Epic", Income = 400, Recipe = recipe("CC4BF2", "CC2BA3", M.Glass, 0.45, 0, 6, 2.95, 15, true, 3) },
	{ Id = "twilight_engine", Name = "Twilight Engine", Rarity = "Epic", Income = 460, Recipe = recipe("9E69FF", "C044D9", M.Neon, 0.7, 1, 0, 2.65, 15, true, 1) },
	{ Id = "psy_orb", Name = "Psy Orb", Rarity = "Epic", Income = 520, Recipe = recipe("BD5CFF", "D939CD", M.Foil, 0.6, 2, 5, 2.8, 15, true, 2) },
	{ Id = "rift_shard", Name = "Rift Shard", Rarity = "Epic", Income = 600, Recipe = recipe("D64BF2", "CC2B99", M.ForceField, 0.2, 3, 8, 2.95, 15, true, 3) },
	-- Legendary
	{ Id = "sunforge_core", Name = "Sunforge Core", Rarity = "Legendary", Income = 1000, Recipe = recipe("FF752D", "D9B511", M.Foil, 0.6, 0, 6, 3.0, 18, true, 2) },
	{ Id = "gilded_comet", Name = "Gilded Comet", Rarity = "Legendary", Income = 1200, Recipe = recipe("FFA320", "CBD906", M.ForceField, 0.2, 1, 2, 3.15, 18, true, 3) },
	{ Id = "solar_crown", Name = "Solar Crown", Rarity = "Legendary", Income = 1500, Recipe = recipe("F2CB12", "8DCC00", M.Glass, 0.45, 2, 0, 3.3, 18, true, 4) },
	{ Id = "amber_titan", Name = "Amber Titan", Rarity = "Legendary", Income = 1800, Recipe = recipe("FF822D", "D9C211", M.ForceField, 0.2, 3, 8, 3.0, 18, true, 2) },
	{ Id = "honey_nova", Name = "Honey Nova", Rarity = "Legendary", Income = 2200, Recipe = recipe("FFB020", "BED906", M.Glass, 0.45, 0, 4, 3.15, 18, true, 3) },
	{ Id = "blaze_halo", Name = "Blaze Halo", Rarity = "Legendary", Income = 2700, Recipe = recipe("F2D912", "81CC00", M.Neon, 0.7, 1, 0, 3.3, 18, true, 4) },
	{ Id = "pharaoh_star", Name = "Pharaoh Star", Rarity = "Legendary", Income = 3300, Recipe = recipe("FF8F2D", "D9CE11", M.Foil, 0.6, 2, 3, 3.0, 18, true, 2) },
	{ Id = "auric_engine", Name = "Auric Engine", Rarity = "Legendary", Income = 4000, Recipe = recipe("FFBD20", "B2D906", M.ForceField, 0.2, 3, 6, 3.15, 18, true, 3) },
	-- Mythic
	{ Id = "nebula_heart", Name = "Nebula Heart", Rarity = "Mythic", Income = 10000, Recipe = recipe("FF4AAE", "D92936", M.ForceField, 0.2, 1, 7, 3.35, 21, true, 3) },
	{ Id = "crimson_singularity", Name = "Crimson Singularity", Rarity = "Mythic", Income = 13000, Recipe = recipe("FF3D7A", "D93D1E", M.Glass, 0.45, 2, 0, 3.5, 21, true, 4) },
	{ Id = "starbreaker", Name = "Starbreaker", Rarity = "Mythic", Income = 17000, Recipe = recipe("F22E3C", "CC5E12", M.ForceField, 0.2, 3, 6, 3.65, 21, true, 4) },
	{ Id = "ruby_eclipse", Name = "Ruby Eclipse", Rarity = "Mythic", Income = 23000, Recipe = recipe("FF4AA3", "D9292B", M.Glass, 0.45, 0, 2, 3.35, 21, true, 3) },
	{ Id = "scarlet_pulsar", Name = "Scarlet Pulsar", Rarity = "Mythic", Income = 30000, Recipe = recipe("FF3D6E", "D9491E", M.Neon, 0.7, 1, 0, 3.5, 21, true, 4) },
	{ Id = "bloodmoon_relic", Name = "Bloodmoon Relic", Rarity = "Mythic", Income = 40000, Recipe = recipe("F22E30", "CC6912", M.Foil, 0.6, 2, 8, 3.65, 21, true, 4) },
	-- Secret
	{ Id = "event_horizon", Name = "Event Horizon", Rarity = "Secret", Income = 150000, Recipe = recipe("FFFFFF", "D9CDC3", M.Glass, 0.45, 2, 0, 3.7, 24, true, 4) },
	{ Id = "the_first_light", Name = "The First Light", Rarity = "Secret", Income = 240000, Recipe = recipe("FFE9A8", "C3D979", M.ForceField, 0.2, 3, 4, 3.85, 24, true, 4) },
	{ Id = "cosmic_egg", Name = "Cosmic Egg", Rarity = "Secret", Income = 380000, Recipe = recipe("C9B8FF", "C287D9", M.Glass, 0.45, 0, 7, 4.0, 24, true, 4) },
	{ Id = "quasar_king", Name = "Quasar King", Rarity = "Secret", Income = 600000, Recipe = recipe("8FFFF3", "64ADD9", M.Neon, 0.7, 1, 0, 3.7, 24, true, 4) },
}
-- stylua: ignore end

local byId: { [string]: Core } = {}
local byRarity: { [string]: { Core } } = {}
for _, rarity in Rarities.List do
	byRarity[rarity.Name] = {}
end
for _, core in list do
	assert(byId[core.Id] == nil, `Duplicate core id '{core.Id}'`)
	assert(byRarity[core.Rarity], `Core '{core.Id}' has unknown rarity '{core.Rarity}'`)
	byId[core.Id] = core
	table.insert(byRarity[core.Rarity], core)
end

local CoreCatalog = {
	List = list,
	ById = byId,
	ByRarity = byRarity,
	Count = #list,
}

function CoreCatalog.get(id: string): Core?
	return byId[id]
end

-- Picks a uniformly random Core of the given rarity.
function CoreCatalog.randomOfRarity(rng: Random, rarityName: string): Core
	local pool = byRarity[rarityName]
	assert(pool and #pool > 0, `No cores for rarity '{rarityName}'`)
	return pool[rng:NextInteger(1, #pool)]
end

return CoreCatalog
