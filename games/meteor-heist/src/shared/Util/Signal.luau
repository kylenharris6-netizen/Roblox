--!strict
-- ReplicatedStorage > Shared > Util > Signal [ModuleScript]
-- Minimal signal for module-to-module events. Handlers run in their own thread (task.spawn).

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

type Handler = (...any) -> ()

local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { handlers: { [Connection]: Handler } }, Signal))

function Signal.new(): Signal
	return setmetatable({ handlers = {} }, Signal)
end

function Signal.Connect(self: Signal, handler: Handler): Connection
	local handlers = self.handlers
	local connection: Connection
	connection = {
		Connected = true,
		Disconnect = function(conn: Connection)
			conn.Connected = false
			handlers[connection] = nil
		end,
	}
	handlers[connection] = handler
	return connection
end

function Signal.Once(self: Signal, handler: Handler): Connection
	local connection: Connection
	connection = self:Connect(function(...: any)
		connection:Disconnect()
		handler(...)
	end)
	return connection
end

function Signal.Fire(self: Signal, ...: any)
	for connection, handler in table.clone(self.handlers) do
		if connection.Connected then
			task.spawn(handler, ...)
		end
	end
end

function Signal.Wait(self: Signal): ...any
	local thread = coroutine.running()
	self:Once(function(...: any)
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end

function Signal.DisconnectAll(self: Signal)
	for connection in self.handlers do
		connection.Connected = false
	end
	table.clear(self.handlers)
end

return Signal
