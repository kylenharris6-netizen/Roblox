--!strict
-- ServerScriptService > Server > Main [Script]
-- Server entry point. Loads every service in ServerScriptService > Server > Services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loader = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Loader"))

Loader.run(script.Parent:WaitForChild("Services"), "Server")
