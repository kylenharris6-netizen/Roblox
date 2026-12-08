--!strict
-- ServerScriptService > Server > Util > Ragdoll [ModuleScript]
-- Server-side ragdoll for R6 and R15 characters. Every Motor6D is switched off and replaced by a BallSocketConstraint
-- built from the same attachment frames, so the body goes limp but stays joined. release() undoes all of it.

local Ragdoll = {}

type State = {
	Humanoid: Humanoid,
	Motors: { Motor6D },
	Added: { Instance },
	RequiredNeck: boolean,
	PlatformStand: boolean,
}

local states: { [Model]: State } = {}

local TWIST_LIMIT_DEGREES = 45
local SWING_LIMIT_DEGREES = 70
local ATTACHMENT_NAME = "RagdollAttachment"

function Ragdoll.isRagdolled(character: Model): boolean
	return states[character] ~= nil
end

local function socketFor(motor: Motor6D, added: { Instance })
	local part0 = motor.Part0
	local part1 = motor.Part1
	if part0 == nil or part1 == nil then
		return
	end
	local attachment0 = Instance.new("Attachment")
	attachment0.Name = ATTACHMENT_NAME
	attachment0.CFrame = motor.C0
	attachment0.Parent = part0
	local attachment1 = Instance.new("Attachment")
	attachment1.Name = ATTACHMENT_NAME
	attachment1.CFrame = motor.C1
	attachment1.Parent = part1
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket"
	socket.Attachment0 = attachment0
	socket.Attachment1 = attachment1
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true
	socket.TwistLowerAngle = -TWIST_LIMIT_DEGREES
	socket.TwistUpperAngle = TWIST_LIMIT_DEGREES
	socket.UpperAngle = SWING_LIMIT_DEGREES
	socket.Parent = part0
	table.insert(added, attachment0)
	table.insert(added, attachment1)
	table.insert(added, socket)
end

-- Ragdolls `character`. `knockback` (studs per second, world space) is applied to the root part.
-- Returns false when the character cannot be ragdolled (dead, missing parts, or already ragdolled).
function Ragdoll.apply(character: Model, knockback: Vector3?): boolean
	if states[character] ~= nil then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return false
	end
	local state: State = {
		Humanoid = humanoid,
		Motors = {},
		Added = {},
		RequiredNeck = humanoid.RequiresNeck,
		PlatformStand = humanoid.PlatformStand,
	}
	states[character] = state
	humanoid.RequiresNeck = false
	humanoid.PlatformStand = true
	for _, descendant in character:GetDescendants() do
		-- The root joint (or R6 "RootJoint") keeps the root attached to the torso; it is ragdolled too.
		if descendant:IsA("Motor6D") and descendant.Enabled then
			socketFor(descendant, state.Added)
			descendant.Enabled = false
			table.insert(state.Motors, descendant)
		end
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	if knockback ~= nil and knockback.Magnitude == knockback.Magnitude and knockback.Magnitude < math.huge then
		root:ApplyImpulse(knockback * root.AssemblyMass)
	end
	return true
end

-- Stands the character back up. Safe to call when it is not ragdolled or already dead.
function Ragdoll.release(character: Model)
	local state = states[character]
	if state == nil then
		return
	end
	states[character] = nil
	for _, instance in state.Added do
		instance:Destroy()
	end
	local humanoid = state.Humanoid
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid.Health > 0 and root and root:IsA("BasePart") then
		-- Stand the root upright (keeping its heading) before the joints snap the body back together.
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 1e-3 then
			flat = Vector3.new(0, 0, -1)
		end
		character:PivotTo(
			CFrame.lookAt(root.Position + Vector3.new(0, 2, 0), root.Position + Vector3.new(0, 2, 0) + flat)
		)
	end
	for _, motor in state.Motors do
		motor.Enabled = true
	end
	humanoid.RequiresNeck = state.RequiredNeck
	humanoid.PlatformStand = state.PlatformStand
	if humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

-- Forgets a character that was destroyed or died while ragdolled (its parts are gone or should stay limp).
function Ragdoll.forget(character: Model)
	states[character] = nil
end

return Ragdoll
