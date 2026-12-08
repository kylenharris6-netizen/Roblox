--!strict
-- StarterPlayer > StarterPlayerScripts > Client > Main [LocalScript]
-- Client entry point. Loads every controller in StarterPlayerScripts > Client > Controllers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Loader = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Loader"))

Loader.run(script.Parent:WaitForChild("Controllers"), "Client")
