--!strict
-- StarterPlayer > StarterPlayerScripts > Client > Controllers > PingController [ModuleScript]
-- On join, measures round-trip time to the server once and prints it to the output.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local PingController = {}

function PingController.Init() end

function PingController.Start()
	local sentAt = os.clock()
	local reply = Net.invokeServer("Ping", sentAt)
	if type(reply) == "table" and reply.echo == sentAt then
		local ms = math.floor((os.clock() - sentAt) * 1000 + 0.5)
		print(`Client: server reachable, round trip {ms} ms`)
	else
		warn("Client: ping returned an unexpected reply")
	end
end

return PingController
