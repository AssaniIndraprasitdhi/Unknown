local Assert = require("../assert")
local PartyRules = require("../../src/Lobby/ServerScriptService/Services/PartyService/PartyRules")
local StateMachine = require("../../src/ReplicatedStorage/Shared/StateMachine")

local FILL, FULL = 20, 5

return {
	["lift transition table is valid"] = function()
		local machine = StateMachine.new("Idle", PartyRules.LIFT_TRANSITIONS)
		Assert.isTrue((machine:transition("Creating")), "Idle -> Creating")
		Assert.isTrue((machine:transition("Filling")), "Creating -> Filling")
		Assert.isTrue((machine:transition("Launching")), "Filling -> Launching")
		Assert.isTrue((machine:transition("Idle")), "Launching -> Idle")
	end,

	["a room being created can be abandoned but not launched"] = function()
		local machine = StateMachine.new("Creating", PartyRules.LIFT_TRANSITIONS)
		Assert.isFalse(machine:canTransition("Launching"), "Creating -> Launching")
		Assert.isTrue((machine:transition("Idle")), "Creating -> Idle")
		Assert.isFalse(machine:canTransition("Filling"), "Idle -> Filling skips room creation")
	end,

	["lift cannot launch from idle or refill while launching"] = function()
		Assert.isFalse(StateMachine.new("Idle", PartyRules.LIFT_TRANSITIONS):canTransition("Launching"), "Idle")
		Assert.isFalse(StateMachine.new("Launching", PartyRules.LIFT_TRANSITIONS):canTransition("Filling"), "Launching")
	end,

	["canJoin rejects launching, creating and full lifts"] = function()
		Assert.isTrue((PartyRules.canJoin("Idle", 0, 4)), "idle")
		Assert.isTrue((PartyRules.canJoin("Filling", 3, 4)), "one slot left")
		local ok, reason = PartyRules.canJoin("Filling", 4, 4)
		Assert.isFalse(ok, "full")
		Assert.equal(reason, "Full", "full reason")
		ok, reason = PartyRules.canJoin("Launching", 1, 4)
		Assert.isFalse(ok, "launching")
		Assert.equal(reason, "Launching", "launching reason")
		ok, reason = PartyRules.canJoin("Creating", 1, 4)
		Assert.isFalse(ok, "creating")
		Assert.equal(reason, "Creating", "creating reason")
	end,

	["first member starts the fill countdown"] = function()
		Assert.equal(PartyRules.nextLaunchAt(nil, 100, 1, 4, FILL, FULL), 120)
	end,

	["additional members keep the existing countdown"] = function()
		Assert.equal(PartyRules.nextLaunchAt(120, 105, 2, 4, FILL, FULL), 120)
	end,

	["full party shortens the countdown"] = function()
		Assert.equal(PartyRules.nextLaunchAt(120, 105, 4, 4, FILL, FULL), 110)
	end,

	["full party never extends an earlier countdown"] = function()
		Assert.equal(PartyRules.nextLaunchAt(112, 110, 4, 4, FILL, FULL), 112)
	end,

	["empty party has no countdown"] = function()
		Assert.equal(PartyRules.nextLaunchAt(120, 105, 0, 4, FILL, FULL), nil)
	end,

	["clampCapacity"] = function()
		Assert.equal(PartyRules.clampCapacity(nil, 4), 4, "missing")
		Assert.equal(PartyRules.clampCapacity("3", 4), 4, "string")
		Assert.equal(PartyRules.clampCapacity(0 / 0, 4), 4, "nan")
		Assert.equal(PartyRules.clampCapacity(2.7, 4), 2, "fraction")
		Assert.equal(PartyRules.clampCapacity(10, 4), 4, "too high")
		Assert.equal(PartyRules.clampCapacity(-1, 4), 1, "too low")
	end,
}
