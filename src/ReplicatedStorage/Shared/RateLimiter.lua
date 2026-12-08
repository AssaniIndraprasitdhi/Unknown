--!strict

type Bucket = {
	tokens: number,
	updatedAt: number,
}

type Fields = {
	_capacity: number,
	_refillPerSecond: number,
	_clock: () -> number,
	_buckets: { [any]: Bucket },
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable({} :: Fields, RateLimiter))

function RateLimiter.new(capacity: number, refillPerSecond: number, clock: (() -> number)?): RateLimiter
	assert(capacity >= 1, "capacity must be at least 1")
	assert(refillPerSecond > 0, "refillPerSecond must be positive")
	return setmetatable({
		_capacity = capacity,
		_refillPerSecond = refillPerSecond,
		_clock = clock or os.clock,
		_buckets = {},
	}, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self._clock()
	local bucket = self._buckets[key]
	if bucket then
		bucket.tokens = math.min(self._capacity, bucket.tokens + (now - bucket.updatedAt) * self._refillPerSecond)
		bucket.updatedAt = now
	else
		bucket = { tokens = self._capacity, updatedAt = now }
		self._buckets[key] = bucket
	end

	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

function RateLimiter.remove(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

return RateLimiter
