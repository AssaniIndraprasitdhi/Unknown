--!strict

local MatchRules = {}

function MatchRules.canStart(playerCount: number, readyCount: number, minPlayers: number): boolean
	return playerCount >= minPlayers and readyCount >= playerCount
end

function MatchRules.resolveOutcome(playerStates: { string }): ("Completed" | "Failed")?
	local anyEscaped = false
	for _, state in playerStates do
		if state == "Alive" or state == "Downed" then
			return nil
		end
		if state == "Escaped" then
			anyEscaped = true
		end
	end
	return if anyEscaped then "Completed" else "Failed"
end

return table.freeze(MatchRules)
