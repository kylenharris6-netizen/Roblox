--!strict
-- ReplicatedStorage > Shared > Config > Tuning [ModuleScript]
-- Every gameplay number from the bible (section 1). Change numbers here, never inline in services.

local Tuning = {
	Server = {
		MaxPlayers = 8,
		PlotCount = 8,
	},
	Meteor = {
		MajorIntervalSeconds = 240,
		MajorWarningSeconds = 30,
		MinorIntervalSeconds = 45,
		-- Minor meteors roll rarity with this weight multiplier on Common and Uncommon (keeps them small).
		MinorCommonBias = 2,
		-- Seconds an uncracked meteor stays in the field before it fizzles.
		DespawnSeconds = 120,
		SlowMotionFinalSeconds = 3,
		-- The first major meteor warns this many seconds after the server starts (then every MajorIntervalSeconds).
		FirstMajorDelaySeconds = 20,
		-- Minor meteors warn briefly; the landing marker is shown for this long.
		MinorWarningSeconds = 8,
		-- The falling rock takes this long from the sky to the ground.
		FallSeconds = 2.5,
		SkyHeight = 260,
		-- At most this many meteors (landing or waiting to be cracked) exist at once.
		MaxActive = 6,
		-- Players beyond this distance (studs) from an impact feel no camera shake.
		ShakeRadius = 260,
	},
	Crack = {
		HoldSeconds = 3.0,
		AutoCrackHoldSeconds = 1.5,
		MaxDistance = 10,
		-- If the player moves more than this many studs while holding, the crack cancels.
		CancelMoveStuds = 2,
	},
	Carry = {
		BaseWalkSpeed = 16,
		SlowPercent = 0.35,
		-- Each Strength level removes this much of the slow, down to MinSlowPercent.
		StrengthSlowReductionPerLevel = 0.03,
		MinSlowPercent = 0.08,
		-- A dropped Core can be picked up by anyone after this delay.
		DropPickupDelaySeconds = 0.75,
		-- A dropped Core nobody picks up returns to the field as a meteor after this many seconds.
		DropDespawnSeconds = 45,
		-- Server-side distance limits (studs) for picking up a Core from the field.
		PickupMaxDistance = 14,
		-- The Core hovers this far above the carrier's root part (plus half its size).
		HeadClearanceStuds = 2.5,
		-- A Core dropped on the ground hovers this far above the floor (plus half its size).
		DropHoverStuds = 3,
		-- Height of the light pillar that marks a dropped Core.
		DropBeaconHeight = 90,
	},
	Tackle = {
		WindupSeconds = 1.5,
		RangeStuds = 8,
		RagdollSeconds = 2,
		CooldownSeconds = 6,
		-- The tackler moves at this fraction of normal speed while winding up.
		WindupSpeedFactor = 0.5,
		-- Extra reach (studs) to forgive latency and movement during the wind-up.
		LeewayStuds = 1.5,
		-- Minimum dot product between the tackler's facing and the direction to the target (1 = dead ahead).
		MinFacingDot = 0,
		-- Studs per second of knock-back applied to the target when it ragdolls.
		KnockbackSpeed = 40,
	},
	Base = {
		LockSeconds = 60,
		LockRechargeSeconds = 90,
		NewPlayerProtectionSeconds = 600,
		ShieldDomeSeconds = 900,
		StartingPedestals = 4,
		MaxPedestals = 20,
		StealHoldSeconds = 2,
		-- Server-side distance limits (studs) for placing a Core on, or stealing one from, a pedestal.
		PlaceMaxDistance = 14,
		StealMaxDistance = 14,
		PlaceHoldSeconds = 0.3,
		-- A hold counts only when it lasted this share of the required time (network jitter).
		HoldTolerance = 0.97,
		-- Protection is measured in seconds actually played, so rejoining does not restart it.
	},
	Map = {
		-- Terrain disc and the central Crater Field (a spherical bowl carved into the disc).
		DiscRadius = 300,
		DiscDepth = 40,
		CraterBallRadius = 55,
		CraterBallCenterY = 30,
		-- Radius of the flat-enough meteor landing area inside the bowl.
		MeteorZoneRadius = 32,
		MeteorZoneCount = 6,
		CrystalCount = 48,
		CrystalSeed = 20261207,
		-- The 8 bases sit on a ring of this radius around the Crater Field.
		RingRadius = 170,
		LobbyRadius = 235,
		LobbyAngleDegrees = 22.5,
	},
	Plot = {
		-- Base footprint (studs) and wall height. Local -Z faces the Crater Field.
		Size = 56,
		WallHeight = 14,
		PedestalColumns = 5,
		PedestalSpacing = 8,
		-- A placed Core hovers this far above its pedestal's top face (plus half its size).
		DisplayHoverStuds = 3,
		-- The Lock recharge counts from the moment the lock ends (60 s locked, then 90 s until it can be used again).
		LockPromptHoldSeconds = 0.3,
		LockPromptDistance = 10,
		-- Server-side distance limits (studs, measured on the server) for the Lock button and the collector pad.
		LockMaxDistance = 16,
		CollectDebounceSeconds = 0.25,
		-- How often the server moves non-owners out of a locked base.
		EjectIntervalSeconds = 0.25,
	},
	Economy = {
		IncomeTickSeconds = 1,
		OfflineRate = 0.5,
		OfflineCapHours = 8,
		VipOfflineRate = 1,
		VipOfflineCapHours = 24,
		FriendBonusPerFriend = 0.10,
		FriendBonusMax = 0.40,
	},
	Rebirth = {
		BaseCost = 1000000,
		CostGrowth = 2.5,
		IncomeBonusPerRebirth = 0.25,
		PedestalsPerRebirth = 1,
	},
	Luck = {
		GroupRewardLuck = 1,
		LuckPassMultiplier = 2,
	},
	Data = {
		StoreName = "MeteorHeist_Player_v1",
		PurchaseIdCacheSize = 100,
		LoadKickMessage = "Your data could not load. Please rejoin.",
		SessionEndKickMessage = "Your data was opened on another server. Please rejoin.",
		OutdatedServerKickMessage = "This server is running an older version. Please rejoin to get a new server.",
	},
}

return Tuning
