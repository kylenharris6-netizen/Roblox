--!strict
-- StarterPlayer > StarterPlayerScripts > Client > Controllers > ConflictController [ModuleScript]
-- The conflict HUD: Tackle button (Q, gamepad X, or tap) with wind-up and cooldown, carry status, carrier markers with
-- distance, steal feed, new-player protection timer, and which pedestal prompts each player sees. Display and input
-- only: the one thing it sends is an argument-free "Tackle" request, and the server decides everything else.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))
local Tuning = require(Shared.Config:WaitForChild("Tuning"))
local Net = require(Shared:WaitForChild("Net"))
local CarryMath = require(Shared:WaitForChild("Util"):WaitForChild("CarryMath"))
local Format = require(Shared.Util:WaitForChild("Format"))

local ConflictController = {}

local PROMPT_TAG = "PedestalPrompt"
local FEED_MAX_LINES = 4
local FEED_SECONDS = 6
local MARKER_REFRESH_SECONDS = 0.1
local PROMPT_REFRESH_SECONDS = 0.4
local BUTTON_SIZE = 76
local TACKLE_ACTION = "MeteorHeistTackle"

local DANGER_TOP = Color3.fromHex("FF8A00")
local DANGER_BOTTOM = Color3.fromHex("FF2E2E")
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

local localPlayer = Players.LocalPlayer

local tackleButton: TextButton
local tackleScale: UIScale
local tackleLabel: TextLabel
local cooldownFill: Frame
local statusLabel: TextLabel
local knockedLabel: TextLabel
local protectionLabel: TextLabel
local feedFrame: Frame
local markers: { [Player]: BillboardGui } = {}
local feedToken = 0

local function addStroke(parent: Instance, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = BLACK
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = parent
end

local function textStroke(label: TextLabel, thickness: number)
	local stroke = Instance.new("UIStroke")
	stroke.Color = BLACK
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = label
end

local function makeLabel(name: string, anchor: Vector2, position: UDim2, size: UDim2, maxText: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = anchor
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = WHITE
	textStroke(label, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxText
	limit.MinTextSize = 10
	limit.Parent = label
	return label
end

local function buildGui(): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "ConflictHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- Tackle button, right side.
	tackleButton = Instance.new("TextButton")
	tackleButton.Name = "TackleButton"
	tackleButton.AnchorPoint = Vector2.new(1, 0.5)
	tackleButton.Position = UDim2.new(1, -16, 0.5, 0)
	tackleButton.Size = UDim2.fromOffset(BUTTON_SIZE, BUTTON_SIZE)
	tackleButton.BackgroundColor3 = WHITE
	tackleButton.AutoButtonColor = false
	tackleButton.Text = ""
	tackleButton.ClipsDescendants = true
	tackleButton.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = tackleButton
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(DANGER_TOP, DANGER_BOTTOM)
	gradient.Rotation = 90
	gradient.Parent = tackleButton
	addStroke(tackleButton, 3)
	tackleScale = Instance.new("UIScale")
	tackleScale.Parent = tackleButton
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.Parent = tackleButton

	cooldownFill = Instance.new("Frame")
	cooldownFill.Name = "Cooldown"
	cooldownFill.AnchorPoint = Vector2.new(0, 1)
	cooldownFill.Position = UDim2.fromScale(0, 1)
	cooldownFill.Size = UDim2.fromScale(1, 0)
	cooldownFill.BackgroundColor3 = BLACK
	cooldownFill.BackgroundTransparency = 0.45
	cooldownFill.BorderSizePixel = 0
	cooldownFill.ZIndex = 2
	cooldownFill.Parent = tackleButton

	tackleLabel = makeLabel("Label", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.9, 0.34), 20)
	tackleLabel.Text = "TACKLE"
	tackleLabel.ZIndex = 3
	tackleLabel.Parent = tackleButton
	local hint = makeLabel("Hint", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.74), UDim2.fromScale(0.6, 0.22), 14)
	hint.Text = if UserInputService.TouchEnabled then "TAP" else "Q"
	hint.ZIndex = 3
	hint.Parent = tackleButton

	-- Bottom-centre status line.
	statusLabel = makeLabel("Status", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -96), UDim2.new(0.8, 0, 0, 34), 26)
	statusLabel.Visible = false
	statusLabel.Parent = gui
	local statusWidth = Instance.new("UISizeConstraint")
	statusWidth.MaxSize = Vector2.new(560, 40)
	statusWidth.Parent = statusLabel

	knockedLabel = makeLabel("Knocked", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.35), UDim2.new(0.6, 0, 0, 56), 44)
	knockedLabel.Text = "KNOCKED DOWN!"
	knockedLabel.TextColor3 = DANGER_BOTTOM
	knockedLabel.Visible = false
	knockedLabel.Parent = gui

	protectionLabel = makeLabel("Protection", Vector2.new(0, 0), UDim2.fromOffset(12, 56), UDim2.new(0.5, 0, 0, 26), 20)
	protectionLabel.TextXAlignment = Enum.TextXAlignment.Left
	protectionLabel.TextColor3 = Color3.fromHex("4CFF7A")
	protectionLabel.Visible = false
	protectionLabel.Parent = gui

	-- Steal feed, bottom right.
	feedFrame = Instance.new("Frame")
	feedFrame.Name = "Feed"
	feedFrame.AnchorPoint = Vector2.new(1, 1)
	feedFrame.Position = UDim2.new(1, -12, 1, -12)
	feedFrame.Size = UDim2.new(0.42, 0, 0, 130)
	feedFrame.BackgroundTransparency = 1
	feedFrame.Parent = gui
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = feedFrame
	local feedWidth = Instance.new("UISizeConstraint")
	feedWidth.MaxSize = Vector2.new(420, 130)
	feedWidth.Parent = feedFrame
	return gui
end

-- Button animation: hover 1.06 in 0.12 s, press 0.9 then back with Back Out 0.2 s.
local function wireButtonTweens()
	tackleButton.MouseEnter:Connect(function()
		TweenService:Create(tackleScale, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
	end)
	tackleButton.MouseLeave:Connect(function()
		TweenService:Create(tackleScale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
end

local function pressTween()
	tackleScale.Scale = 0.9
	TweenService:Create(tackleScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- Local state read from attributes the server sets (server clock) ---------------------------------

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function untilAttribute(name: string): number
	local value = localPlayer:GetAttribute(name)
	if type(value) == "number" then
		return value
	end
	return 0
end

local function isRagdolled(): boolean
	return untilAttribute("RagdollUntil") > serverNow()
end

local function isWinding(): boolean
	return untilAttribute("TackleWindupUntil") > serverNow()
end

local function cooldownFraction(): number
	local readyAt = untilAttribute("TackleReadyAt")
	local now = serverNow()
	if readyAt <= now then
		return 0
	end
	local total = Tuning.Tackle.WindupSeconds + Tuning.Tackle.CooldownSeconds
	return math.clamp((readyAt - now) / total, 0, 1)
end

local function requestTackle()
	if isRagdolled() or isWinding() or cooldownFraction() > 0 then
		return
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Health <= 0 then
		return
	end
	pressTween()
	Net.fireServer("Tackle")
end

-- Feed ----------------------------------------------------------------------------------------------

local function addFeedLine(text: string, color: Color3)
	feedToken += 1
	local line = makeLabel(`Line{feedToken}`, Vector2.new(1, 1), UDim2.new(), UDim2.new(1, 0, 0, 22), 18)
	line.LayoutOrder = feedToken
	line.TextXAlignment = Enum.TextXAlignment.Right
	line.TextColor3 = color
	line.Text = text
	line.Parent = feedFrame
	local lines = feedFrame:GetChildren()
	local count = 0
	for _, child in lines do
		if child:IsA("TextLabel") then
			count += 1
		end
	end
	if count > FEED_MAX_LINES then
		local oldest: TextLabel? = nil
		for _, child in lines do
			if child:IsA("TextLabel") and (oldest == nil or child.LayoutOrder < oldest.LayoutOrder) then
				oldest = child
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(FEED_SECONDS, function()
		if line.Parent then
			line:Destroy()
		end
	end)
end

-- Per-frame display -------------------------------------------------------------------------------------

local function refreshHud()
	local winding = isWinding()
	local ragdolled = isRagdolled()
	local fraction = cooldownFraction()
	cooldownFill.Size = UDim2.fromScale(1, if winding then 1 else fraction)
	tackleLabel.Text = if winding then "..." else "TACKLE"
	knockedLabel.Visible = ragdolled

	local carryName = localPlayer:GetAttribute("CarryCoreName")
	local carryRarity = localPlayer:GetAttribute("CarryRarity")
	if type(carryName) == "string" and type(carryRarity) == "string" and Rarities.ByName[carryRarity] then
		statusLabel.Visible = true
		statusLabel.Text = `Carrying {carryName}: take it to your base!`
		statusLabel.TextColor3 = Rarities.get(carryRarity).Color
	else
		statusLabel.Visible = false
	end

	local playSeconds = localPlayer:GetAttribute("PlaySeconds")
	local remaining = if type(playSeconds) == "number" then CarryMath.protectionRemaining(playSeconds) else 0
	protectionLabel.Visible = remaining > 0
	if remaining > 0 then
		protectionLabel.Text = `Protected from raids: {Format.clock(remaining)}`
	end
end

local function removeMarker(player: Player)
	local marker = markers[player]
	if marker then
		marker:Destroy()
		markers[player] = nil
	end
end

local function makeMarker(root: BasePart, rarityName: string): BillboardGui
	local marker = Instance.new("BillboardGui")
	marker.Name = "CarrierMarker"
	marker.Adornee = root
	marker.AlwaysOnTop = true
	marker.Size = UDim2.fromOffset(190, 52)
	marker.StudsOffset = Vector3.new(0, 7, 0)
	marker.ResetOnSpawn = false
	marker.Parent = localPlayer:WaitForChild("PlayerGui")
	local label = makeLabel("Text", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), 22)
	label.TextColor3 = Rarities.get(rarityName).Color
	label.Parent = marker
	return marker
end

local function refreshMarkers()
	local myCharacter = localPlayer.Character
	local myRoot = myCharacter and myCharacter:FindFirstChild("HumanoidRootPart")
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer then
			local coreName = player:GetAttribute("CarryCoreName")
			local rarityName = player:GetAttribute("CarryRarity")
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				type(coreName) == "string"
				and type(rarityName) == "string"
				and Rarities.ByName[rarityName]
				and root
				and root:IsA("BasePart")
			then
				local marker = markers[player]
				if marker == nil or marker.Adornee ~= root then
					removeMarker(player)
					marker = makeMarker(root, rarityName)
					markers[player] = marker
				end
				local label = marker:FindFirstChild("Text")
				if label and label:IsA("TextLabel") then
					local distance = if myRoot and myRoot:IsA("BasePart")
						then (myRoot.Position - root.Position).Magnitude
						else 0
					label.Text = `{coreName}\n{math.floor(distance)} studs`
				end
			else
				removeMarker(player)
			end
		end
	end
end

-- Which pedestal prompts this player sees: Place on own empty pedestals while carrying, Steal on other bases.
local function refreshPrompts()
	local carrying = localPlayer:GetAttribute("CarryCoreId") ~= nil
	for _, instance in CollectionService:GetTagged(PROMPT_TAG) do
		if instance:IsA("ProximityPrompt") then
			local plot = instance:FindFirstAncestorWhichIsA("Model")
			local mine = plot ~= nil and plot:GetAttribute("OwnerUserId") == localPlayer.UserId
			local active = instance:GetAttribute("Active") == true
			local role = instance:GetAttribute("Role")
			local show = false
			if role == "Place" then
				show = active and mine and carrying
			elseif role == "Steal" then
				show = active and not mine and not carrying
			end
			instance.Enabled = show
		end
	end
end

function ConflictController.Init() end

function ConflictController.Start()
	buildGui()
	wireButtonTweens()
	tackleButton.Activated:Connect(requestTackle)
	ContextActionService:BindAction(TACKLE_ACTION, function(_name: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			requestTackle()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)

	Net.onClientEvent("StealFeed", function(text: unknown, color: unknown)
		if typeof(text) == "string" and typeof(color) == "Color3" then
			addFeedLine(string.sub(text, 1, 100), color)
		end
	end)

	RunService.RenderStepped:Connect(refreshHud)
	task.spawn(function()
		while true do
			refreshMarkers()
			task.wait(MARKER_REFRESH_SECONDS)
		end
	end)
	task.spawn(function()
		while true do
			refreshPrompts()
			task.wait(PROMPT_REFRESH_SECONDS)
		end
	end)
	Players.PlayerRemoving:Connect(removeMarker)
end

return ConflictController
