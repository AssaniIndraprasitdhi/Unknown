local Assert = require("../assert")
local MatchRules = require("../../src/ServerScriptService/Services/MatchService/MatchRules")

return {
	["canStart requires minimum players"] = function()
		Assert.isFalse(MatchRules.canStart(0, 0, 1), "empty server")
		Assert.isTrue(MatchRules.canStart(1, 1, 1), "solo ready")
		Assert.isFalse(MatchRules.canStart(1, 1, 2), "below min")
	end,

	["canStart requires everyone ready"] = function()
		Assert.isFalse(MatchRules.canStart(4, 3, 1), "one unready")
		Assert.isTrue(MatchRules.canStart(4, 4, 1), "all ready")
	end,

	["outcome is undecided while anyone is alive or downed"] = function()
		Assert.equal(MatchRules.resolveOutcome({ "Dead", "Alive" }), nil, "alive")
		Assert.equal(MatchRules.resolveOutcome({ "Dead", "Downed" }), nil, "downed")
		Assert.equal(MatchRules.resolveOutcome({ "Escaped", "Alive" }), nil, "escaped + alive")
	end,

	["outcome completed when someone escaped"] = function()
		Assert.equal(MatchRules.resolveOutcome({ "Escaped" }), "Completed", "solo")
		Assert.equal(MatchRules.resolveOutcome({ "Dead", "Escaped", "Spectating" }), "Completed", "mixed")
	end,

	["outcome failed when nobody can continue"] = function()
		Assert.equal(MatchRules.resolveOutcome({ "Dead", "Dead" }), "Failed", "wipe")
		Assert.equal(MatchRules.resolveOutcome({ "Spectating" }), "Failed", "only spectators")
		Assert.equal(MatchRules.resolveOutcome({}), "Failed", "everyone left")
	end,
}
