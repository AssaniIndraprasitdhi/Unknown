local Assert = require("../assert")
local Signal = require("../../src/ReplicatedStorage/Shared/Signal")

return {
	["fires handlers in connection order with arguments"] = function()
		local signal = Signal.new()
		local calls = {}
		signal:connect(function(a, b)
			table.insert(calls, `first:{a}:{b}`)
		end)
		signal:connect(function(a, b)
			table.insert(calls, `second:{a}:{b}`)
		end)
		signal:fire(1, "x")
		Assert.equal(#calls, 2, "count")
		Assert.equal(calls[1], "first:1:x", "first")
		Assert.equal(calls[2], "second:1:x", "second")
	end,

	["disconnect stops delivery"] = function()
		local signal = Signal.new()
		local count = 0
		local disconnect = signal:connect(function()
			count += 1
		end)
		signal:fire()
		disconnect()
		signal:fire()
		Assert.equal(count, 1)
	end,

	["a failing handler does not block later handlers"] = function()
		local signal = Signal.new()
		local reached = false
		signal:connect(function()
			error("expected test failure")
		end)
		signal:connect(function()
			reached = true
		end)
		signal:fire()
		Assert.isTrue(reached)
	end,

	["disconnecting during fire does not skip handlers"] = function()
		local signal = Signal.new()
		local calls = 0
		local disconnectFirst
		disconnectFirst = signal:connect(function()
			calls += 1
			disconnectFirst()
		end)
		signal:connect(function()
			calls += 1
		end)
		signal:fire()
		Assert.equal(calls, 2)
	end,
}
