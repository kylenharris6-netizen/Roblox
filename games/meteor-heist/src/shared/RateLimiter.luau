--!strict
-- ReplicatedStorage > Shared > RateLimiter [ModuleScript]
-- Token bucket per player. Used by Net to cap how often each player may fire a remote.

local Players = game:GetService("Players")

type Bucket = {
	tokens: number,
	last: number,
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: {
		rate: number,
		burst: number,
		buckets: { [Player]: Bucket },
		connection: RBXScriptConnection?,
	},
	RateLimiter
))

function RateLimiter.new(perSecond: number, burst: number?): RateLimiter
	assert(perSecond > 0, "RateLimiter perSecond must be > 0")
	local self = setmetatable({
		rate = perSecond,
		burst = burst or math.max(1, math.ceil(perSecond)),
		buckets = {},
		connection = nil,
	}, RateLimiter)
	self.connection = Players.PlayerRemoving:Connect(function(player: Player)
		self.buckets[player] = nil
	end)
	return self
end

function RateLimiter.allow(self: RateLimiter, player: Player): boolean
	local t = os.clock()
	local bucket = self.buckets[player]
	if bucket == nil then
		bucket = { tokens = self.burst, last = t }
		self.buckets[player] = bucket
	end
	bucket.tokens = math.min(self.burst, bucket.tokens + (t - bucket.last) * self.rate)
	bucket.last = t
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

function RateLimiter.destroy(self: RateLimiter)
	if self.connection then
		self.connection:Disconnect()
		self.connection = nil
	end
	table.clear(self.buckets)
end

return RateLimiter
