local Assert = require("../assert")
local StateMachine = require("../../src/ReplicatedStorage/Shared/StateMachine")

local TRANSITIONS = {
	A = { "B" },
	B = { "A", "C" },
	C = {},
}

return {
	["starts in the initial state"] = function()
		Assert.equal(StateMachine.new("A", TRANSITIONS):getState(), "A")
	end,

	["applies an allowed transition and returns the previous state"] = function()
		local machine = StateMachine.new("A", TRANSITIONS)
		local ok, previous = machine:transition("B")
		Assert.isTrue(ok, "ok")
		Assert.equal(previous, "A", "previous")
		Assert.equal(machine:getState(), "B", "state")
	end,

	["rejects a disallowed transition without changing state"] = function()
		local machine = StateMachine.new("A", TRANSITIONS)
		local ok, current = machine:transition("C")
		Assert.isFalse(ok, "ok")
		Assert.equal(current, "A", "returned state")
		Assert.equal(machine:getState(), "A", "state")
	end,

	["rejects a self transition that is not listed"] = function()
		Assert.isFalse((StateMachine.new("A", TRANSITIONS):transition("A")))
	end,

	["rejects transitions into unknown states"] = function()
		Assert.isFalse(StateMachine.new("A", TRANSITIONS):canTransition("Z"))
	end,

	["terminal state allows nothing"] = function()
		local machine = StateMachine.new("C", TRANSITIONS)
		Assert.isFalse(machine:canTransition("A"))
		Assert.isFalse(machine:canTransition("B"))
	end,

	["errors on unknown initial state"] = function()
		Assert.throws(function()
			StateMachine.new("Z", TRANSITIONS)
		end)
	end,

	["errors when a transition targets an undeclared state"] = function()
		Assert.throws(function()
			StateMachine.new("A", { A = { "Missing" } })
		end)
	end,
}
