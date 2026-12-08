--!strict
-- ReplicatedStorage > Shared > Loader [ModuleScript]
-- Requires every ModuleScript in a folder, then calls Init() on each (in order, no yielding allowed),
-- then Start() on each in its own thread. Modules may set `Priority` (lower runs first, default 100).

type Module = {
	Priority: number?,
	Init: (() -> ())?,
	Start: (() -> ())?,
}

type Entry = {
	name: string,
	module: Module,
}

local Loader = {}

function Loader.run(folder: Instance, label: string): { [string]: Module }
	local entries: { Entry } = {}
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			local ok, result = pcall(require, child)
			if not ok then
				error(`{label}: failed to require {child.Name}: {result}`)
			end
			if type(result) ~= "table" then
				error(`{label}: {child.Name} must return a table`)
			end
			table.insert(entries, { name = child.Name, module = result :: Module })
		end
	end

	table.sort(entries, function(a: Entry, b: Entry): boolean
		local pa = a.module.Priority or 100
		local pb = b.module.Priority or 100
		if pa == pb then
			return a.name < b.name
		end
		return pa < pb
	end)

	for _, entry in entries do
		local init = entry.module.Init
		if init then
			local thread = coroutine.create(init)
			local ok, err = coroutine.resume(thread)
			if not ok then
				error(`{label}: {entry.name}.Init errored: {err}`)
			end
			if coroutine.status(thread) ~= "dead" then
				error(`{label}: {entry.name}.Init yielded; move yielding work to Start()`)
			end
		end
	end

	for _, entry in entries do
		local start = entry.module.Start
		if start then
			task.spawn(function()
				local ok, err = pcall(start)
				if not ok then
					warn(`{label}: {entry.name}.Start errored: {err}`)
				end
			end)
		end
	end

	local byName: { [string]: Module } = {}
	for _, entry in entries do
		byName[entry.name] = entry.module
	end
	print(`{label}: loaded {#entries} modules`)
	return byName
end

return Loader
