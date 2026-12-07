--!nocheck
-- Test harness: loads the game's ModuleScripts from disk under Lune with a fake `script` object, so
-- `require(script.Parent.X)` and `:WaitForChild("X")` resolve to files. Provides Roblox's Color3, Enum
-- (from @lune/roblox) and a seeded Random replacement.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Harness = {}

-- Deterministic Random (LCG) with the two methods the game uses.
local Random = {}
Random.__index = Random
function Random.new(seed)
	return setmetatable({ state = (seed or 1) % 2147483647 }, Random)
end
function Random:NextNumber(min, max)
	self.state = (self.state * 48271) % 2147483647
	local unit = self.state / 2147483647
	if min ~= nil then
		return min + unit * (max - min)
	end
	return unit
end
function Random:NextInteger(min, max)
	return math.floor(self:NextNumber() * (max - min + 1)) + min
end
Harness.Random = Random

local cache = {}
local makeRef

local function resolveFile(path)
	if fs.isFile(path .. ".luau") then
		return path .. ".luau"
	end
	if fs.isDir(path) and fs.isFile(path .. "/init.luau") then
		return path .. "/init.luau"
	end
	return nil
end

local function loadModule(path)
	if cache[path] ~= nil then
		return cache[path]
	end
	local file = resolveFile(path)
	assert(file, "harness: no module at " .. path)
	local env = {
		script = makeRef(path),
		require = function(target)
			if type(target) == "table" and rawget(target, "__path") then
				return loadModule(rawget(target, "__path"))
			end
			return require(target)
		end,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		Random = Random,
		typeof = function(v)
			local t = typeof(v)
			return t
		end,
	}
	local chunk = luau.load(fs.readFile(file), { debugName = file, environment = env })
	local result = chunk()
	cache[path] = result
	return result
end

function makeRef(path)
	local ref = { __path = path }
	return setmetatable(ref, {
		__index = function(_, key)
			if key == "Parent" then
				return makeRef(string.match(path, "^(.*)/[^/]+$"))
			elseif key == "WaitForChild" or key == "FindFirstChild" then
				return function(self, name)
					return makeRef(rawget(self, "__path") .. "/" .. name)
				end
			end
			return makeRef(path .. "/" .. key)
		end,
	})
end

-- Load a module by its path relative to the game folder, without the extension.
function Harness.require(relativePath)
	return loadModule(relativePath)
end

local passed, failed = 0, 0
function Harness.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  PASS  " .. name)
	else
		failed += 1
		print("  FAIL  " .. name .. "\n        " .. tostring(err))
	end
end

function Harness.eq(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label or "value", tostring(expected), tostring(actual)), 2)
	end
end

function Harness.near(actual, expected, tolerance, label)
	if math.abs(actual - expected) > tolerance then
		error(string.format("%s: expected %s ± %s, got %s", label or "value", tostring(expected), tostring(tolerance), tostring(actual)), 2)
	end
end

function Harness.finish()
	print(string.format("\n%d passed, %d failed", passed, failed))
	if failed > 0 then
		local process = require("@lune/process")
		process.exit(1)
	end
end

return Harness
