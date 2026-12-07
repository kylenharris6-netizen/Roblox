--!strict
-- ReplicatedStorage > Shared > Config > Mutations [ModuleScript]
-- Rolled once when a meteor is cracked. Checked from rarest to most common; the first hit wins.
-- OneIn = normal odds (1 in N). EventOneIn = odds while the named world event is active.

export type Mutation = {
	Name: string,
	OneIn: number,
	Multiplier: number,
	Event: string?,
	EventOneIn: number?,
	ShellMaterial: Enum.Material?,
	ShellColor: Color3?,
	Particle: string?,
}

local list: { Mutation } = {
	{
		Name = "Rainbow",
		OneIn = 1000,
		Multiplier = 15,
		ShellMaterial = Enum.Material.ForceField,
		Particle = "Rainbow",
	},
	{
		Name = "Void",
		OneIn = 400,
		Multiplier = 8,
		ShellMaterial = Enum.Material.ForceField,
		ShellColor = Color3.fromHex("140022"),
		Particle = "VoidSparks",
	},
	{
		Name = "Solar",
		OneIn = 150,
		Multiplier = 5,
		Event = "SolarFlare",
		EventOneIn = 15,
		ShellMaterial = Enum.Material.Neon,
		ShellColor = Color3.fromHex("FF7A00"),
		Particle = "Flames",
	},
	{
		Name = "Diamond",
		OneIn = 60,
		Multiplier = 3,
		ShellMaterial = Enum.Material.Glass,
		ShellColor = Color3.fromHex("BFF6FF"),
		Particle = "Sparkles",
	},
	{
		Name = "Golden",
		OneIn = 20,
		Multiplier = 2,
		ShellMaterial = Enum.Material.Foil,
		ShellColor = Color3.fromHex("FFD34D"),
		Particle = "GoldGlint",
	},
}

local NORMAL = "Normal"

local byName: { [string]: Mutation } = {}
for _, mutation in list do
	byName[mutation.Name] = mutation
end

local Mutations = {
	List = list,
	ByName = byName,
	Normal = NORMAL,
}

-- Returns the multiplier for a mutation name ("Normal" -> 1).
function Mutations.multiplier(name: string): number
	if name == NORMAL then
		return 1
	end
	local mutation = byName[name]
	assert(mutation, `Unknown mutation '{name}'`)
	return mutation.Multiplier
end

function Mutations.isValid(name: string): boolean
	return name == NORMAL or byName[name] ~= nil
end

-- Rolls a mutation. activeEvents is a set of world event names currently running.
-- luckMultiplier >= 1 divides every OneIn (higher luck = more mutations), floored at 2.
function Mutations.roll(rng: Random, activeEvents: { [string]: boolean }, luckMultiplier: number): string
	local luck = math.max(1, luckMultiplier)
	for _, mutation in list do
		local oneIn = mutation.OneIn
		if mutation.Event and mutation.EventOneIn and activeEvents[mutation.Event] then
			oneIn = mutation.EventOneIn
		end
		oneIn = math.max(2, oneIn / luck)
		if rng:NextNumber() < 1 / oneIn then
			return mutation.Name
		end
	end
	return NORMAL
end

return Mutations
