--!strict
-- ReplicatedStorage > Shared > Util > MeteorText [ModuleScript]
-- Player-facing strings for meteor warnings and announcements, in one place so server and client agree.

local Format = require(script.Parent.Format)

local MeteorText = {}

-- "⚠️ MYTHIC METEOR INBOUND, 0:30"
function MeteorText.banner(rarityName: string, secondsLeft: number): string
	return `⚠️ {string.upper(rarityName)} METEOR INBOUND, {Format.clock(math.ceil(math.max(0, secondsLeft)))}`
end

-- "Kyle cracked Nebula Heart (Golden Mythic)!"
function MeteorText.announce(playerName: string, coreName: string, rarityName: string, mutation: string): string
	local label = if mutation == "Normal" then rarityName else `{mutation} {rarityName}`
	return `{playerName} cracked {coreName} ({label})!`
end

return MeteorText
