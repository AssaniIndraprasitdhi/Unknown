--!strict

export type MatchState = "Waiting" | "Preparing" | "InProgress" | "Extraction" | "Completed" | "Failed"
export type PlayerState = "Alive" | "Downed" | "Dead" | "Spectating" | "Escaped"

local GameState = {}

GameState.MATCH_TRANSITIONS = table.freeze({
	Waiting = { "Preparing" },
	Preparing = { "Waiting", "InProgress" },
	InProgress = { "Extraction", "Failed" },
	Extraction = { "Completed", "Failed" },
	Completed = { "Waiting" },
	Failed = { "Waiting" },
})

GameState.PLAYER_TRANSITIONS = table.freeze({
	Alive = { "Downed", "Dead", "Escaped", "Spectating" },
	Downed = { "Alive", "Dead" },
	Dead = { "Spectating", "Alive" },
	Spectating = { "Alive" },
	Escaped = { "Spectating", "Alive" },
})

return table.freeze(GameState)
