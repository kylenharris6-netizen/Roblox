--!strict
-- ServerScriptService > Server > Services > PingService [ModuleScript]
-- Round-trip check for the networking layer: validates input, rate-limits at 2/s, echoes server time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local PingService = {}
PingService.Priority = 10

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) ~= math.huge
end

function PingService.Init()
	Net.onServerInvoke("Ping", 2, function(_player: Player, clientSentAt: unknown)
		if not isFiniteNumber(clientSentAt) then
			return nil
		end
		return {
			echo = clientSentAt,
			serverTime = workspace:GetServerTimeNow(),
		}
	end)
end

function PingService.Start() end

return PingService
