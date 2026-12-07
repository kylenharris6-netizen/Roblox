--!strict
-- ReplicatedStorage > Shared > Util > Format [ModuleScript]
-- Number and time formatting for UI. Pure functions, safe on client and server.

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local Format = {}

-- 999 -> "999", 1234 -> "1.23K", 15300000 -> "15.3M". Keeps three significant digits.
function Format.abbreviate(value: number): string
	if value ~= value then
		return "0"
	end
	if value == math.huge then
		return "∞"
	end
	local negative = value < 0
	local n = math.abs(value)
	if n < 1000 then
		local whole = math.floor(n)
		return (negative and "-" or "") .. tostring(whole)
	end
	local tier = math.min(math.floor(math.log10(n) / 3), #SUFFIXES - 1)
	local scaled = n / 10 ^ (tier * 3)
	local text: string
	if scaled >= 100 then
		text = string.format("%d", math.floor(scaled))
	elseif scaled >= 10 then
		text = string.format("%.1f", math.floor(scaled * 10) / 10)
	else
		text = string.format("%.2f", math.floor(scaled * 100) / 100)
	end
	if string.find(text, ".", 1, true) then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return (negative and "-" or "") .. text .. SUFFIXES[tier + 1]
end

-- 1234567 -> "1,234,567"
function Format.commas(value: number): string
	local whole = tostring(math.floor(math.abs(value)))
	local formatted = string.reverse((string.gsub(string.reverse(whole), "(%d%d%d)", "%1,")))
	formatted = string.gsub(formatted, "^,", "")
	return (value < 0 and "-" or "") .. formatted
end

-- 75 -> "1:15", 3725 -> "1:02:05"
function Format.clock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = s // 3600
	local m = (s % 3600) // 60
	local sec = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, sec)
	end
	return string.format("%d:%02d", m, sec)
end

-- 45 -> "45s", 125 -> "2m 5s", 7300 -> "2h 1m"
function Format.duration(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s < 60 then
		return `{s}s`
	elseif s < 3600 then
		return `{s // 60}m {s % 60}s`
	end
	return `{s // 3600}h {(s % 3600) // 60}m`
end

-- Formats a per-second income: 1500 -> "1.5K/s"
function Format.rate(perSecond: number): string
	return Format.abbreviate(perSecond) .. "/s"
end

-- 0.0005 -> "1 in 2,000"
function Format.oneIn(probability: number): string
	if probability <= 0 then
		return "never"
	end
	return "1 in " .. Format.commas(math.floor(1 / probability + 0.5))
end

return Format
