local Assert = require("../assert")
local RateLimiter = require("../../src/ReplicatedStorage/Shared/RateLimiter")

local function fakeClock()
	local now = 0
	return function()
		return now
	end, function(seconds: number)
		now += seconds
	end
end

return {
	["allows a burst up to capacity then blocks"] = function()
		local clock = fakeClock()
		local limiter = RateLimiter.new(3, 1, clock)
		Assert.isTrue(limiter:allow("p"), "1")
		Assert.isTrue(limiter:allow("p"), "2")
		Assert.isTrue(limiter:allow("p"), "3")
		Assert.isFalse(limiter:allow("p"), "4")
	end,

	["refills over time"] = function()
		local clock, advance = fakeClock()
		local limiter = RateLimiter.new(1, 2, clock)
		Assert.isTrue(limiter:allow("p"), "first")
		Assert.isFalse(limiter:allow("p"), "immediate")
		advance(0.25)
		Assert.isFalse(limiter:allow("p"), "half token")
		advance(0.25)
		Assert.isTrue(limiter:allow("p"), "full token")
	end,

	["never refills above capacity"] = function()
		local clock, advance = fakeClock()
		local limiter = RateLimiter.new(2, 1, clock)
		advance(1000)
		Assert.isTrue(limiter:allow("p"), "1")
		Assert.isTrue(limiter:allow("p"), "2")
		Assert.isFalse(limiter:allow("p"), "3")
	end,

	["keys are independent"] = function()
		local clock = fakeClock()
		local limiter = RateLimiter.new(1, 1, clock)
		Assert.isTrue(limiter:allow("a"), "a")
		Assert.isFalse(limiter:allow("a"), "a again")
		Assert.isTrue(limiter:allow("b"), "b")
	end,

	["remove resets a key"] = function()
		local clock = fakeClock()
		local limiter = RateLimiter.new(1, 1, clock)
		limiter:allow("p")
		limiter:remove("p")
		Assert.isTrue(limiter:allow("p"))
	end,

	["rejects invalid configuration"] = function()
		Assert.throws(function()
			RateLimiter.new(0, 1)
		end, "capacity")
		Assert.throws(function()
			RateLimiter.new(1, 0)
		end, "refill")
	end,
}
