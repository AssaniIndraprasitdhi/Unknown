local process = require("@lune/process")

local SUITES: { [string]: { [string]: () -> () } } = {
	StateMachine = require("./unit/StateMachine.spec"),
	GameState = require("./unit/GameState.spec"),
	RateLimiter = require("./unit/RateLimiter.spec"),
	Validate = require("./unit/Validate.spec"),
	Signal = require("./unit/Signal.spec"),
	MatchRules = require("./unit/MatchRules.spec"),
	PartyRules = require("./unit/PartyRules.spec"),
	LobbyHall = require("./unit/LobbyHall.spec"),
}

local passed, failed = 0, 0

for suiteName, suite in SUITES do
	for testName, test in suite do
		local ok, err = pcall(test)
		if ok then
			passed += 1
		else
			failed += 1
			print(`FAIL  {suiteName} > {testName}\n      {err}`)
		end
	end
end

print(`\n{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
