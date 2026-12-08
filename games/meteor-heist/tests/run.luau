--!nocheck
-- Unit tests for pure modules. Run from games/meteor-heist:  lune run tests/run.luau

local H = require("./harness")
local test, eq, near = H.test, H.eq, H.near

local Rarities = H.require("src/shared/Config/Rarities")
local Mutations = H.require("src/shared/Config/Mutations")
local CoreCatalog = H.require("src/shared/Config/CoreCatalog")
local Upgrades = H.require("src/shared/Config/Upgrades")
local Products = H.require("src/shared/Config/Products")
local Tuning = H.require("src/shared/Config/Tuning")
local MapLayout = H.require("src/shared/Config/MapLayout")
local Format = H.require("src/shared/Util/Format")
local WeightedRandom = H.require("src/shared/Util/WeightedRandom")
local MeteorText = H.require("src/shared/Util/MeteorText")
local CarryMath = H.require("src/shared/Util/CarryMath")

print("Config")
test("rarity weights sum to 100 and orders ascend 1..7", function()
	near(Rarities.totalWeight(), 100, 1e-9, "total weight")
	eq(#Rarities.List, 7, "tier count")
	for i, r in Rarities.List do
		eq(r.Order, i, r.Name .. " order")
	end
end)

test("catalog has 60 cores with the bible's count per tier", function()
	eq(CoreCatalog.Count, 60, "core count")
	local expected = { Common = 12, Uncommon = 11, Rare = 10, Epic = 9, Legendary = 8, Mythic = 6, Secret = 4 }
	for name, count in expected do
		eq(#CoreCatalog.ByRarity[name], count, name .. " count")
	end
end)

test("every core's income sits inside its tier range and rises within the tier", function()
	for _, r in Rarities.List do
		local last = 0
		for _, core in CoreCatalog.ByRarity[r.Name] do
			assert(core.Income >= r.IncomeMin and core.Income <= r.IncomeMax, core.Id .. " income out of range")
			assert(core.Income >= last, core.Id .. " income lower than previous core")
			last = core.Income
		end
	end
end)

test("every recipe is within sane bounds", function()
	for _, core in CoreCatalog.List do
		local rc = core.Recipe
		assert(rc.Rings >= 0 and rc.Rings <= 3, core.Id .. " rings")
		assert(rc.Spikes >= 0 and rc.Spikes <= 8, core.Id .. " spikes")
		assert(rc.Size >= 1 and rc.Size <= 5, core.Id .. " size")
		assert(rc.ShellTransparency >= 0 and rc.ShellTransparency < 1, core.Id .. " transparency")
	end
end)

test("upgrade costs grow and stop at max level", function()
	eq(Upgrades.costForNext("Speed", 0), 100, "speed L0")
	eq(Upgrades.costForNext("Speed", 1), 160, "speed L1")
	eq(Upgrades.costForNext("Speed", 20), nil, "speed at max")
end)

test("no product is live until its Id is set", function()
	for _, p in Products.Passes do
		eq(Products.isLive(p), false, p.Key)
	end
	for _, p in Products.DevProducts do
		eq(Products.isLive(p), false, p.Key)
	end
end)

test("tuning matches the bible's headline numbers", function()
	eq(Tuning.Meteor.MajorIntervalSeconds, 240, "major interval")
	eq(Tuning.Meteor.MajorWarningSeconds, 30, "warning")
	eq(Tuning.Crack.HoldSeconds, 3, "crack hold")
	eq(Tuning.Tackle.RangeStuds, 8, "tackle range")
	eq(Tuning.Base.LockSeconds, 60, "lock")
end)

print("Format")
test("abbreviate", function()
	eq(Format.abbreviate(0), "0")
	eq(Format.abbreviate(999), "999")
	eq(Format.abbreviate(1000), "1K")
	eq(Format.abbreviate(1234), "1.23K")
	eq(Format.abbreviate(100000), "100K")
	eq(Format.abbreviate(15300000), "15.3M")
	eq(Format.abbreviate(-2500), "-2.5K")
	eq(Format.abbreviate(1e33), "1Dc")
	eq(Format.abbreviate(0 / 0), "0")
end)
test("commas, clock, duration, rate, oneIn", function()
	eq(Format.commas(1234567), "1,234,567")
	eq(Format.commas(100), "100")
	eq(Format.clock(75), "1:15")
	eq(Format.clock(3725), "1:02:05")
	eq(Format.duration(125), "2m 5s")
	eq(Format.rate(1500), "1.5K/s")
	eq(Format.oneIn(0.0005), "1 in 2,000")
end)

print("Odds")
test("rarity odds sum to 1 and match weights with no luck", function()
	local odds = WeightedRandom.rarityOdds()
	local total = 0
	for _, p in odds do
		total += p
	end
	near(total, 1, 1e-9, "sum")
	near(odds.Common, 0.55, 1e-9, "common")
	near(odds.Secret, 0.0005, 1e-12, "secret")
end)
test("MinOrder removes lower tiers; luck raises rare share", function()
	local summon = WeightedRandom.rarityOdds({ MinOrder = 3 })
	eq(summon.Common, 0, "common under MinOrder 3")
	eq(summon.Uncommon, 0, "uncommon under MinOrder 3")
	local base = WeightedRandom.rarityOdds()
	local lucky = WeightedRandom.rarityOdds({ Luck = 2 })
	assert(lucky.Mythic > base.Mythic, "luck should raise mythic odds")
	assert(lucky.Common < base.Common, "luck should lower common odds")
end)
test("200k seeded rolls land within 1% of the stated odds", function()
	local rng = H.Random.new(12345)
	local counts = {}
	local n = 200000
	for _ = 1, n do
		local name = WeightedRandom.rollRarity(rng)
		counts[name] = (counts[name] or 0) + 1
	end
	local odds = WeightedRandom.rarityOdds()
	for name, p in odds do
		near((counts[name] or 0) / n, p, 0.01, name)
	end
end)
test("mutation roll rates track their 1-in-N odds", function()
	local rng = H.Random.new(999)
	local counts = {}
	local n = 200000
	for _ = 1, n do
		local m = Mutations.roll(rng, {}, 1)
		counts[m] = (counts[m] or 0) + 1
	end
	near(counts.Golden / n, 1 / 20, 0.005, "golden")
	assert((counts.Normal or 0) / n > 0.9, "most rolls should be Normal")
	local flare = { SolarFlare = true }
	local solar = 0
	for _ = 1, 20000 do
		if Mutations.roll(rng, flare, 1) == "Solar" then
			solar += 1
		end
	end
	assert(solar / 20000 > 0.05, "solar flare should make Solar common")
end)

print("MapLayout")
test("8 bases sit on the ring, evenly spaced, none overlapping", function()
	local centers = {}
	for i = 1, Tuning.Server.PlotCount do
		local x, z = MapLayout.plotCenter(i)
		near(math.sqrt(x * x + z * z), Tuning.Map.RingRadius, 1e-6, "ring radius " .. i)
		centers[i] = { x, z }
	end
	for i = 1, #centers do
		for j = i + 1, #centers do
			local dx, dz = centers[i][1] - centers[j][1], centers[i][2] - centers[j][2]
			assert(math.sqrt(dx * dx + dz * dz) > Tuning.Plot.Size, "bases " .. i .. " and " .. j .. " overlap")
		end
	end
end)

test("every pedestal slot fits inside the base and none overlap the furniture", function()
	local half = Tuning.Plot.Size / 2 - 4
	local seen = {}
	for slot = 1, Tuning.Base.MaxPedestals do
		local x, z = MapLayout.pedestalLocal(slot)
		assert(math.abs(x) <= half and math.abs(z) <= half, "slot " .. slot .. " outside the floor")
		local key = x .. "," .. z
		assert(not seen[key], "slot " .. slot .. " duplicates another")
		seen[key] = true
		for name, f in MapLayout.Furniture do
			assert(math.abs(x - f.x) > 5 or math.abs(z - f.z) > 5, "slot " .. slot .. " overlaps " .. name)
		end
	end
end)

test("pedestal count starts at 4, grows per rebirth, VIP adds one, capped at 20", function()
	eq(MapLayout.pedestalCount(0, false), 4, "start")
	eq(MapLayout.pedestalCount(0, true), 5, "vip")
	eq(MapLayout.pedestalCount(3, false), 7, "3 rebirths")
	eq(MapLayout.pedestalCount(500, true), 20, "cap")
end)

print("Meteor text and timing")
test("warning banner matches the bible's wording and rounds the countdown up", function()
	eq(MeteorText.banner("Mythic", 30), "⚠️ MYTHIC METEOR INBOUND, 0:30", "banner at 30s")
	eq(MeteorText.banner("Rare", 29.2), "⚠️ RARE METEOR INBOUND, 0:30", "rounds up")
	eq(MeteorText.banner("Common", -4), "⚠️ COMMON METEOR INBOUND, 0:00", "never negative")
end)

test("announcement names the mutation only when there is one", function()
	eq(MeteorText.announce("Ana", "Nebula Heart", "Mythic", "Normal"), "Ana cracked Nebula Heart (Mythic)!", "normal")
	eq(MeteorText.announce("Ana", "Nebula Heart", "Mythic", "Golden"), "Ana cracked Nebula Heart (Golden Mythic)!", "golden")
end)

test("meteor timing leaves room for the fall and the warning", function()
	assert(Tuning.Meteor.FallSeconds < Tuning.Meteor.MinorWarningSeconds, "fall must fit in the minor warning")
	assert(Tuning.Meteor.FallSeconds < Tuning.Meteor.MajorWarningSeconds, "fall must fit in the major warning")
	assert(Tuning.Meteor.MajorWarningSeconds < Tuning.Meteor.MajorIntervalSeconds, "warning shorter than the cycle")
	assert(Tuning.Meteor.DespawnSeconds > Tuning.Crack.HoldSeconds, "meteor outlives a crack")
end)

test("only Mythic and above announce and crack instantly", function()
	for _, r in Rarities.List do
		eq(r.Announce, r.Order >= 6, r.Name .. " announce")
		eq(r.InstantCrack, r.Order >= 6, r.Name .. " instant crack")
	end
end)

print("Conflict")
test("carrying slows by 35%, each Strength level removes 3 points, never below 8%", function()
	near(CarryMath.slowPercent(0), 0.35, 1e-9, "no strength")
	near(CarryMath.slowPercent(3), 0.26, 1e-9, "strength 3")
	near(CarryMath.slowPercent(9), 0.08, 1e-9, "strength 9 hits the floor")
	near(CarryMath.slowPercent(500), 0.08, 1e-9, "level is clamped")
end)

test("walk speed: base 16, +1 per Speed level, slowed when carrying and winding up, zero when ragdolled", function()
	near(CarryMath.walkSpeed(0, 0, false, false, false), 16, 1e-9, "base")
	near(CarryMath.walkSpeed(4, 0, false, false, false), 20, 1e-9, "speed 4")
	near(CarryMath.walkSpeed(0, 0, true, false, false), 16 * 0.65, 1e-9, "carrying")
	near(CarryMath.walkSpeed(0, 0, false, true, false), 8, 1e-9, "winding up")
	near(CarryMath.walkSpeed(0, 0, true, true, false), 16 * 0.65 * 0.5, 1e-9, "both")
	eq(CarryMath.walkSpeed(10, 5, true, true, true), 0, "ragdolled")
end)

test("new-player protection lasts 10 minutes of play and then ends", function()
	eq(CarryMath.protectionRemaining(0), 600, "fresh account")
	eq(CarryMath.protectionRemaining(599), 1, "one second left")
	eq(CarryMath.protectionRemaining(600), 0, "over")
	eq(CarryMath.protectionRemaining(99999), 0, "long over")
	eq(CarryMath.protectionRemaining(-5), 600, "negative play time cannot extend it")
	eq(CarryMath.protectionRemaining(0 / 0), 600, "NaN counts as new")
end)

test("tackle reach is 8 studs plus the leeway, and the target must be in front", function()
	eq(CarryMath.inTackleReach(8), true, "exactly in range")
	eq(CarryMath.inTackleReach(9.5), true, "inside the leeway")
	eq(CarryMath.inTackleReach(9.6), false, "just outside")
	eq(CarryMath.inTackleReach(0 / 0), false, "NaN")
	eq(CarryMath.isFacing(1), true, "dead ahead")
	eq(CarryMath.isFacing(-0.5), false, "behind")
	eq(CarryMath.isFacing(0 / 0), false, "NaN")
end)

test("target choice prefers carriers, then the nearest", function()
	local near1 = { Carrying = false, Distance = 2 }
	local far1 = { Carrying = false, Distance = 7 }
	local carrierFar = { Carrying = true, Distance = 8 }
	eq(CarryMath.betterTarget(near1, nil), true, "any target beats none")
	eq(CarryMath.betterTarget(near1, far1), true, "nearer wins")
	eq(CarryMath.betterTarget(far1, near1), false, "farther loses")
	eq(CarryMath.betterTarget(carrierFar, near1), true, "carrier wins over nearer non-carrier")
	eq(CarryMath.betterTarget(near1, carrierFar), false, "non-carrier loses to carrier")
end)

test("a steal hold needs 97% of 2 s", function()
	eq(CarryMath.holdSatisfied(2, Tuning.Base.StealHoldSeconds), true, "full hold")
	eq(CarryMath.holdSatisfied(1.95, Tuning.Base.StealHoldSeconds), true, "within tolerance")
	eq(CarryMath.holdSatisfied(1.5, Tuning.Base.StealHoldSeconds), false, "too short")
	eq(CarryMath.holdSatisfied(0 / 0, Tuning.Base.StealHoldSeconds), false, "NaN")
end)

test("conflict tuning matches the bible and leaves room to act", function()
	eq(Tuning.Tackle.WindupSeconds, 1.5, "windup")
	eq(Tuning.Tackle.RagdollSeconds, 2, "ragdoll")
	eq(Tuning.Tackle.CooldownSeconds, 6, "cooldown")
	eq(Tuning.Base.NewPlayerProtectionSeconds, 600, "protection")
	assert(Tuning.Carry.DropPickupDelaySeconds < Tuning.Tackle.RagdollSeconds, "a dropped Core is grabbable while the victim is down")
	assert(Tuning.Carry.DropDespawnSeconds > Tuning.Carry.DropPickupDelaySeconds, "drop outlives the pickup delay")
	assert(Tuning.Base.StealMaxDistance >= Tuning.Plot.LockPromptDistance, "steal reach covers the prompt reach")
end)

H.finish()
