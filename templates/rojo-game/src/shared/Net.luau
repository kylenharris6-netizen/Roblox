--!strict
-- ReplicatedStorage > Shared > Net [ModuleScript]
-- The only networking layer. The server creates every remote (call Net.declare in a service's Init
-- for server-to-client remotes); clients wait for them. Every client-to-server handler is rate-limited.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require(script.Parent.RateLimiter)

local IS_SERVER = RunService:IsServer()
local FOLDER_NAME = "Remotes"
local CLIENT_WAIT_SECONDS = 60
local DROP_WARN_EVERY = 25

export type Kind = "Event" | "Function" | "Unreliable"

local CLASS_BY_KIND: { [Kind]: string } = {
	Event = "RemoteEvent",
	Function = "RemoteFunction",
	Unreliable = "UnreliableRemoteEvent",
}

local Net = {}

local dropCounts: { [string]: number } = {}

local function getFolder(): Folder
	if IS_SERVER then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	end
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, CLIENT_WAIT_SECONDS)
	assert(folder and folder:IsA("Folder"), "Net: Remotes folder never appeared")
	return folder
end

local function getRemote(name: string, kind: Kind): Instance
	local className = CLASS_BY_KIND[kind]
	local folder = getFolder()
	local existing = folder:FindFirstChild(name)
	if IS_SERVER then
		if existing then
			assert(existing.ClassName == className, `Net: remote '{name}' already exists as {existing.ClassName}`)
			return existing
		end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	local remote = existing or folder:WaitForChild(name, CLIENT_WAIT_SECONDS)
	assert(remote, `Net: remote '{name}' was never declared by the server`)
	assert(remote.ClassName == className, `Net: remote '{name}' is {remote.ClassName}, expected {className}`)
	return remote
end

local function noteDrop(name: string, player: Player)
	local count = (dropCounts[name] or 0) + 1
	dropCounts[name] = count
	if count % DROP_WARN_EVERY == 1 then
		warn(`Net: rate-limited '{name}' from {player.Name} ({player.UserId}); {count} drops total`)
	end
end

-- Server ------------------------------------------------------------------------------------------

function Net.declare(name: string, kind: Kind)
	assert(IS_SERVER, "Net.declare is server-only")
	getRemote(name, kind)
end

function Net.onServerEvent(name: string, perSecond: number, handler: (Player, ...unknown) -> ())
	assert(IS_SERVER, "Net.onServerEvent is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	local limiter = RateLimiter.new(perSecond)
	remote.OnServerEvent:Connect(function(player: Player, ...: unknown)
		if not limiter:allow(player) then
			noteDrop(name, player)
			return
		end
		handler(player, ...)
	end)
end

function Net.onServerInvoke(name: string, perSecond: number, handler: (Player, ...unknown) -> ...unknown)
	assert(IS_SERVER, "Net.onServerInvoke is server-only")
	local remote = getRemote(name, "Function") :: RemoteFunction
	local limiter = RateLimiter.new(perSecond)
	remote.OnServerInvoke = function(player: Player, ...: unknown)
		if not limiter:allow(player) then
			noteDrop(name, player)
			return nil
		end
		return handler(player, ...)
	end
end

function Net.fireClient(name: string, player: Player, ...: any)
	assert(IS_SERVER, "Net.fireClient is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireClient(player, ...)
end

function Net.fireAllClients(name: string, ...: any)
	assert(IS_SERVER, "Net.fireAllClients is server-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireAllClients(...)
end

function Net.fireAllClientsUnreliable(name: string, ...: any)
	assert(IS_SERVER, "Net.fireAllClientsUnreliable is server-only")
	local remote = getRemote(name, "Unreliable") :: UnreliableRemoteEvent
	remote:FireAllClients(...)
end

-- Client ------------------------------------------------------------------------------------------

function Net.fireServer(name: string, ...: any)
	assert(not IS_SERVER, "Net.fireServer is client-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	remote:FireServer(...)
end

function Net.invokeServer(name: string, ...: any): ...any
	assert(not IS_SERVER, "Net.invokeServer is client-only")
	local remote = getRemote(name, "Function") :: RemoteFunction
	return remote:InvokeServer(...)
end

function Net.onClientEvent(name: string, handler: (...any) -> ()): RBXScriptConnection
	assert(not IS_SERVER, "Net.onClientEvent is client-only")
	local remote = getRemote(name, "Event") :: RemoteEvent
	return remote.OnClientEvent:Connect(handler)
end

function Net.onClientEventUnreliable(name: string, handler: (...any) -> ()): RBXScriptConnection
	assert(not IS_SERVER, "Net.onClientEventUnreliable is client-only")
	local remote = getRemote(name, "Unreliable") :: UnreliableRemoteEvent
	return remote.OnClientEvent:Connect(handler)
end

return Net
