--!strict
-- StarterPlayer > StarterPlayerScripts > Client > Controllers > MeteorController [ModuleScript]
-- Shows the meteor warning banner and countdown, server-wide announcements, and a short camera shake on impact.
-- Display only: it never sends anything but an argument-free sync request.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))
local Tuning = require(Shared.Config:WaitForChild("Tuning"))
local Net = require(Shared:WaitForChild("Net"))
local MeteorText = require(Shared:WaitForChild("Util"):WaitForChild("MeteorText"))

local MeteorController = {}

local ANNOUNCE_SECONDS = 4
local IMPACT_TEXT_SECONDS = 1.5
local SHAKE_SECONDS = 0.5
local SHAKE_STUDS = 0.6

type Warning = {
	Id: number,
	Rarity: string,
	LandingTime: number,
}

local localPlayer = Players.LocalPlayer
local active: { [number]: Warning } = {}
local bannerFrame: Frame
local bannerLabel: TextLabel
local announceLabel: TextLabel
local impactUntil = 0
local announceToken = 0

local function makeLabel(name: string, position: UDim2, height: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = position
	label.Size = UDim2.new(0.8, 0, 0, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 34
	limit.MinTextSize = 12
	limit.Parent = label
	local width = Instance.new("UISizeConstraint")
	width.MaxSize = Vector2.new(640, height)
	width.Parent = label
	return label
end

local function buildGui()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MeteorHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 5
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	bannerFrame = Instance.new("Frame")
	bannerFrame.Name = "Banner"
	bannerFrame.BackgroundTransparency = 1
	bannerFrame.Size = UDim2.fromScale(1, 1)
	bannerFrame.Visible = false
	bannerFrame.Parent = gui
	bannerLabel = makeLabel("Warning", UDim2.new(0.5, 0, 0, 8), 48)
	bannerLabel.Parent = bannerFrame

	announceLabel = makeLabel("Announcement", UDim2.new(0.5, 0, 0, 64), 36)
	announceLabel.TextTransparency = 1
	announceLabel.TextStrokeTransparency = 1
	announceLabel.Parent = gui
end

-- The soonest-landing warning drives the banner.
local function soonest(): Warning?
	local best: Warning? = nil
	for _, warning in active do
		if best == nil or warning.LandingTime < best.LandingTime then
			best = warning
		end
	end
	return best
end

local function refreshBanner()
	local now = workspace:GetServerTimeNow()
	for id, warning in active do
		if warning.LandingTime + 1 < now then
			active[id] = nil
		end
	end
	local warning = soonest()
	if warning and warning.LandingTime > now then
		local rarity = Rarities.get(warning.Rarity)
		bannerFrame.Visible = true
		bannerLabel.TextColor3 = rarity.Color
		bannerLabel.Text = MeteorText.banner(warning.Rarity, warning.LandingTime - now)
	elseif os.clock() < impactUntil then
		bannerFrame.Visible = true
		bannerLabel.Text = "💥 IMPACT!"
	else
		bannerFrame.Visible = false
	end
end

local function showAnnouncement(text: string, color: Color3)
	announceToken += 1
	local token = announceToken
	announceLabel.Text = text
	announceLabel.TextColor3 = color
	announceLabel.TextTransparency = 0
	announceLabel.TextStrokeTransparency = 0
	task.delay(ANNOUNCE_SECONDS, function()
		if token ~= announceToken then
			return
		end
		local info = TweenInfo.new(0.4)
		TweenService:Create(announceLabel, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end

local function shake(position: Vector3)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		return
	end
	local distance = (root.Position - position).Magnitude
	local strength = SHAKE_STUDS * math.clamp(1 - distance / Tuning.Meteor.ShakeRadius, 0, 1)
	if strength <= 0.02 then
		return
	end
	task.spawn(function()
		local rng = Random.new()
		local startedAt = os.clock()
		while os.clock() - startedAt < SHAKE_SECONDS and humanoid.Parent do
			local fade = 1 - (os.clock() - startedAt) / SHAKE_SECONDS
			humanoid.CameraOffset = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * strength * fade
			RunService.RenderStepped:Wait()
		end
		if humanoid.Parent then
			humanoid.CameraOffset = Vector3.zero
		end
	end)
end

function MeteorController.Init() end

function MeteorController.Start()
	buildGui()
	Net.onClientEvent(
		"MeteorWarning",
		function(id: unknown, rarityName: unknown, _major: unknown, landingTime: unknown, _position: unknown)
			if typeof(id) ~= "number" or typeof(rarityName) ~= "string" or typeof(landingTime) ~= "number" then
				return
			end
			if not Rarities.ByName[rarityName] then
				return
			end
			active[id] = { Id = id, Rarity = rarityName, LandingTime = landingTime }
		end
	)
	Net.onClientEvent("MeteorImpact", function(position: unknown, _rarityName: unknown)
		impactUntil = os.clock() + IMPACT_TEXT_SECONDS
		if typeof(position) == "Vector3" then
			shake(position)
		end
	end)
	Net.onClientEvent("Announcement", function(text: unknown, color: unknown)
		if typeof(text) == "string" and typeof(color) == "Color3" then
			showAnnouncement(string.sub(text, 1, 120), color)
		end
	end)
	-- Ask for warnings that began before this client connected.
	Net.fireServer("MeteorSync")
	RunService.RenderStepped:Connect(refreshBanner)
end

return MeteorController
