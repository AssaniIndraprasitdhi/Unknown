local Assert = require("../assert")
local GameState = require("../../src/ReplicatedStorage/Shared/GameState")
local StateMachine = require("../../src/ReplicatedStorage/Shared/StateMachine")

local function walk(initial: string, transitions, path: { string })
	local machine = StateMachine.new(initial, transitions)
	for _, state in path do
		local ok, previous = machine:transition(state)
		if not ok then
			error(`{previous} -> {state} should be allowed`, 2)
		end
	end
end

local function denied(from: string, to: string, transitions)
	Assert.isFalse(StateMachine.new(from, transitions):canTransition(to), `{from} -> {to}`)
end

return {
	["match transition table is valid"] = function()
		StateMachine.new("Waiting", GameState.MATCH_TRANSITIONS)
	end,

	["player transition table is valid"] = function()
		StateMachine.new("Alive", GameState.PLAYER_TRANSITIONS)
	end,

	["match success path"] = function()
		walk(
			"Waiting",
			GameState.MATCH_TRANSITIONS,
			{ "Preparing", "InProgress", "Extraction", "Completed", "Waiting" }
		)
	end,

	["match failure paths"] = function()
		walk("Waiting", GameState.MATCH_TRANSITIONS, { "Preparing", "InProgress", "Failed", "Waiting" })
		walk("Waiting", GameState.MATCH_TRANSITIONS, { "Preparing", "InProgress", "Extraction", "Failed", "Waiting" })
	end,

	["preparing can be cancelled"] = function()
		walk("Waiting", GameState.MATCH_TRANSITIONS, { "Preparing", "Waiting" })
	end,

	["match cannot skip phases"] = function()
		denied("Waiting", "InProgress", GameState.MATCH_TRANSITIONS)
		denied("InProgress", "Completed", GameState.MATCH_TRANSITIONS)
		denied("Preparing", "Completed", GameState.MATCH_TRANSITIONS)
		denied("Completed", "InProgress", GameState.MATCH_TRANSITIONS)
	end,

	["player downed, revived, killed, spectating, reset"] = function()
		walk("Alive", GameState.PLAYER_TRANSITIONS, { "Downed", "Alive", "Downed", "Dead", "Spectating", "Alive" })
	end,

	["player escapes"] = function()
		walk("Alive", GameState.PLAYER_TRANSITIONS, { "Escaped", "Spectating", "Alive" })
	end,

	["invalid player transitions"] = function()
		denied("Dead", "Downed", GameState.PLAYER_TRANSITIONS)
		denied("Dead", "Escaped", GameState.PLAYER_TRANSITIONS)
		denied("Spectating", "Escaped", GameState.PLAYER_TRANSITIONS)
		denied("Downed", "Escaped", GameState.PLAYER_TRANSITIONS)
		denied("Escaped", "Dead", GameState.PLAYER_TRANSITIONS)
	end,

	["tables are frozen"] = function()
		Assert.isTrue(table.isfrozen(GameState.MATCH_TRANSITIONS), "match")
		Assert.isTrue(table.isfrozen(GameState.PLAYER_TRANSITIONS), "player")
	end,
}
