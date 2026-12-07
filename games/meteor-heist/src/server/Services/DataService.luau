--!strict
-- ServerScriptService > Server > Services > DataService [ModuleScript]
-- Owns every player's saved data through ProfileStore (session-locked, auto-saving).
-- Other services read and change data only through this module's functions, and never yield
-- between reading and writing the same value.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("ProfileStore"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Tuning = require(Shared:WaitForChild("Config"):WaitForChild("Tuning"))
local Mutations = require(Shared.Config:WaitForChild("Mutations"))
local CoreCatalog = require(Shared.Config:WaitForChild("CoreCatalog"))
local Upgrades = require(Shared.Config:WaitForChild("Upgrades"))
local Signal = require(Shared:WaitForChild("Util"):WaitForChild("Signal"))

local SCHEMA_VERSION = 1

export type PedestalSlot = {
	CoreId: string,
	Mutation: string,
	PlacedAt: number,
}

export type Data = {
	SchemaVersion: number,
	Stardust: number,
	TotalStardust: number,
	Rebirths: number,
	Upgrades: { [string]: number },
	-- Keyed by slot number as a string ("1".."20"); ProfileStore cannot store arrays with gaps.
	Pedestals: { [string]: PedestalSlot },
	-- Index[coreId][mutationName] = true once that combination has been owned.
	Index: { [string]: { [string]: boolean } },
	PurchaseIds: { string },
	Flags: {
		TutorialDone: boolean,
		StarterPackClaimed: boolean,
		GroupRewardClaimed: boolean,
	},
	Stats: {
		PlaySeconds: number,
		MeteorsCracked: number,
		Steals: number,
		TimesStolenFrom: number,
	},
	FirstJoin: number,
	LastOnline: number,
}

local TEMPLATE: Data = {
	SchemaVersion = SCHEMA_VERSION,
	Stardust = 0,
	TotalStardust = 0,
	Rebirths = 0,
	Upgrades = {
		Speed = 0,
		Strength = 0,
		Luck = 0,
	},
	Pedestals = {},
	Index = {},
	PurchaseIds = {},
	Flags = {
		TutorialDone = false,
		StarterPackClaimed = false,
		GroupRewardClaimed = false,
	},
	Stats = {
		PlaySeconds = 0,
		MeteorsCracked = 0,
		Steals = 0,
		TimesStolenFrom = 0,
	},
	FirstJoin = 0,
	LastOnline = 0,
}

-- MIGRATIONS[n] upgrades data from schema n to n + 1. Add one entry per schema bump.
-- Example for the future: MIGRATIONS[1] = function(data) data.NewField = data.OldField; data.OldField = nil end
local MIGRATIONS: { [number]: (any) -> () } = {}

-- Attributes mirrored onto the Player so clients can display them. Clients cannot write these.
local REPLICATED_KEYS = { "Stardust", "TotalStardust", "Rebirths" }

local PlayerStore = ProfileStore.New(Tuning.Data.StoreName, TEMPLATE)

type Profile = typeof(PlayerStore:StartSessionAsync(""))

local profiles: { [Player]: Profile } = {}
local sessionStarted: { [Player]: boolean } = {}

local DataService = {
	Priority = 1,
	-- Fires (player, data) once a player's profile is loaded and ready to use.
	ProfileLoaded = Signal.new(),
	-- Fires (player, data) right before the final save, for every way a session ends. Handlers must not
	-- yield; anything they write into data is included in that final save.
	ProfileReleasing = Signal.new(),
}

-- Currency is capped well below the double limit so sums can never reach inf.
local MAX_CURRENCY = 1e300

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function isFinitePositive(value: number): boolean
	return isFiniteNumber(value) and value > 0
end

-- Any non-number, NaN or inf becomes 0; the result is floored and clamped to [0, max].
local function cleanCount(value: unknown, max: number): number
	if not isFiniteNumber(value) then
		return 0
	end
	return math.clamp(math.floor(value :: number), 0, max)
end

local function cleanAmount(value: unknown): number
	if not isFiniteNumber(value) then
		return 0
	end
	return math.clamp(value :: number, 0, MAX_CURRENCY)
end

local function deepCopy<T>(original: T): T
	if type(original) ~= "table" then
		return original
	end
	local copy = {}
	for key, value in original :: any do
		copy[key] = deepCopy(value)
	end
	return copy :: any
end

local function savedSchemaVersion(data: any): number
	local version = if type(data) == "table" then tonumber(data.SchemaVersion) else nil
	if version == nil or not isFiniteNumber(version) then
		return 1
	end
	return math.floor(version)
end

-- Upgrades data in place from its saved schema to SCHEMA_VERSION. Errors if a step is missing.
local function migrate(data: any)
	local version = savedSchemaVersion(data)
	while version < SCHEMA_VERSION do
		local step = MIGRATIONS[version]
		assert(step, `DataService: no migration from schema {version}`)
		step(data)
		version += 1
	end
	data.SchemaVersion = SCHEMA_VERSION
end

-- Drops anything a bad write or an old build could have left in an invalid state.
local NESTED_TABLE_KEYS = { "Upgrades", "Pedestals", "Index", "PurchaseIds", "Flags", "Stats" }

local function sanitize(data: Data)
	-- A nested field saved as a non-table would make every later step error; reset it to the template.
	for _, key in NESTED_TABLE_KEYS do
		if type((data :: any)[key]) ~= "table" then
			(data :: any)[key] = deepCopy((TEMPLATE :: any)[key])
		end
	end
	for flag, default in TEMPLATE.Flags :: any do
		if type((data.Flags :: any)[flag]) ~= "boolean" then
			(data.Flags :: any)[flag] = default
		end
	end
	for coreId, mutations in data.Index do
		if type(mutations) ~= "table" or CoreCatalog.get(coreId) == nil then
			data.Index[coreId] = nil
		end
	end
	data.Stardust = cleanAmount(data.Stardust)
	data.TotalStardust = math.max(cleanAmount(data.TotalStardust), data.Stardust)
	data.Rebirths = cleanCount(data.Rebirths, 1e6)
	for _, upgrade in Upgrades.List do
		data.Upgrades[upgrade.Id] = cleanCount(data.Upgrades[upgrade.Id], upgrade.MaxLevel)
	end
	for key, value in data.Stats do
		(data.Stats :: any)[key] = cleanCount(value, MAX_CURRENCY)
	end
	data.FirstJoin = cleanCount(data.FirstJoin, MAX_CURRENCY)
	data.LastOnline = cleanCount(data.LastOnline, MAX_CURRENCY)
	for slot, entry in data.Pedestals do
		local valid = type(entry) == "table"
			and type(entry.CoreId) == "string"
			and CoreCatalog.get(entry.CoreId) ~= nil
			and type(entry.Mutation) == "string"
			and Mutations.isValid(entry.Mutation)
			and tonumber(slot) ~= nil
		if not valid then
			data.Pedestals[slot] = nil
		end
	end
	local trimmed: { string } = {}
	for _, purchaseId in data.PurchaseIds do
		if type(purchaseId) == "string" then
			table.insert(trimmed, purchaseId)
		end
	end
	while #trimmed > Tuning.Data.PurchaseIdCacheSize do
		table.remove(trimmed, 1)
	end
	data.PurchaseIds = trimmed
end

local function replicate(player: Player, data: Data)
	for _, key in REPLICATED_KEYS do
		player:SetAttribute(key, (data :: any)[key])
	end
	player:SetAttribute("PlaySeconds", data.Stats.PlaySeconds)
end

local function kickIfPresent(player: Player, message: string)
	if player.Parent == Players then
		player:Kick(message)
	end
end

local function onPlayerAdded(player: Player)
	if sessionStarted[player] then
		return
	end
	sessionStarted[player] = true

	local profile = PlayerStore:StartSessionAsync(tostring(player.UserId), {
		Cancel = function(): boolean
			return player.Parent ~= Players
		end,
	})

	if profile == nil then
		kickIfPresent(player, Tuning.Data.LoadKickMessage)
		return
	end

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	-- Data saved by a newer build: this server must not touch it (an old server would stamp it as an
	-- old schema and the next new server would migrate it twice).
	if savedSchemaVersion(profile.Data) > SCHEMA_VERSION then
		profile:EndSession()
		kickIfPresent(player, Tuning.Data.OutdatedServerKickMessage)
		return
	end

	-- Migrate and clean a copy, so a failure leaves the saved data exactly as it was.
	local original = profile.Data
	local working = deepCopy(original)
	local prepared, prepareError = pcall(function()
		migrate(working)
		profile.Data = working
		profile:Reconcile()
		sanitize(profile.Data :: Data)
	end)
	if not prepared then
		profile.Data = original
		warn(`DataService: could not prepare data for {player.UserId}: {prepareError}`)
		profile:EndSession()
		kickIfPresent(player, Tuning.Data.LoadKickMessage)
		return
	end

	profile:AddUserId(player.UserId)
	local data = profile.Data :: Data
	if data.FirstJoin == 0 then
		data.FirstJoin = os.time()
	end

	profile.OnSave:Connect(function()
		if profile:IsActive() then
			(profile.Data :: Data).LastOnline = os.time()
		end
	end)

	-- Fires before the final write for every ending (leave, shutdown, session taken by another server),
	-- so services can write back state here and it will be saved.
	profile.OnLastSave:Connect(function(_reason: string)
		local finalData = profile.Data :: Data
		finalData.LastOnline = os.time()
		DataService.ProfileReleasing:Fire(player, finalData)
	end)

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:SetAttribute("DataLoaded", false)
		kickIfPresent(player, Tuning.Data.SessionEndKickMessage)
	end)

	profiles[player] = profile
	replicate(player, data)
	player:SetAttribute("DataLoaded", true)
	DataService.ProfileLoaded:Fire(player, data)
end

local function onPlayerRemoving(player: Player)
	sessionStarted[player] = nil
	local profile = profiles[player]
	if profile ~= nil then
		profile:EndSession()
	end
end

-- Public API ----------------------------------------------------------------------------------

function DataService.isLoaded(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and profile:IsActive()
end

-- Returns the live data table, or nil if the profile is not loaded. Do not hold it across yields.
function DataService.getData(player: Player): Data?
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return nil
	end
	return profile.Data :: Data
end

-- Returns the ProfileStore profile (needed by ProcessReceipt handling). nil if not loaded.
function DataService.getProfile(player: Player): Profile?
	local profile = profiles[player]
	if profile == nil or not profile:IsActive() then
		return nil
	end
	return profile
end

-- Yields until the player's data is loaded, the player leaves, or timeoutSeconds passes.
function DataService.waitForData(player: Player, timeoutSeconds: number?): Data?
	local deadline = os.clock() + (timeoutSeconds or 30)
	while player.Parent == Players and os.clock() < deadline do
		local data = DataService.getData(player)
		if data then
			return data
		end
		task.wait(0.1)
	end
	return DataService.getData(player)
end

-- Runs mutator(data) synchronously, then re-replicates attributes. Returns false if not loaded.
-- The mutator must not yield.
function DataService.update(player: Player, mutator: (Data) -> ()): boolean
	local data = DataService.getData(player)
	if data == nil then
		return false
	end
	mutator(data)
	replicate(player, data)
	return true
end

function DataService.addStardust(player: Player, amount: number): boolean
	if not isFinitePositive(amount) then
		return false
	end
	return DataService.update(player, function(data: Data)
		data.Stardust = math.min(data.Stardust + amount, MAX_CURRENCY)
		data.TotalStardust = math.min(data.TotalStardust + amount, MAX_CURRENCY)
	end)
end

-- Spends Stardust if the player has enough. Returns true only when the amount was deducted.
function DataService.spendStardust(player: Player, amount: number): boolean
	if not isFinitePositive(amount) then
		return false
	end
	local data = DataService.getData(player)
	if data == nil or data.Stardust < amount then
		return false
	end
	data.Stardust -= amount
	replicate(player, data)
	return true
end

-- Records a Core + mutation in the player's index. Returns true if it was new.
function DataService.markIndexed(player: Player, coreId: string, mutation: string): boolean
	if CoreCatalog.get(coreId) == nil or not Mutations.isValid(mutation) then
		return false
	end
	local isNew = false
	DataService.update(player, function(data: Data)
		local entry = data.Index[coreId]
		if entry == nil then
			entry = {}
			data.Index[coreId] = entry
		end
		if not entry[mutation] then
			entry[mutation] = true
			isNew = true
		end
	end)
	return isNew
end

-- Lifecycle -----------------------------------------------------------------------------------

function DataService.Init()
	ProfileStore.OnError:Connect(function(message: string, storeName: string, profileKey: string)
		warn(`DataService: ProfileStore error in {storeName}/{profileKey}: {message}`)
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

function DataService.Start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	while true do
		task.wait(1)
		for player, profile in profiles do
			if profile:IsActive() then
				local data = profile.Data :: Data
				data.Stats.PlaySeconds += 1
				player:SetAttribute("PlaySeconds", data.Stats.PlaySeconds)
			end
		end
	end
end

return DataService
