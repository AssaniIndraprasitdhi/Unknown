--!strict

export type Transitions = { [string]: { string } }

type Fields = {
	_state: string,
	_allowed: { [string]: { [string]: boolean } },
}

local StateMachine = {}
StateMachine.__index = StateMachine

export type StateMachine = typeof(setmetatable({} :: Fields, StateMachine))

function StateMachine.new(initial: string, transitions: Transitions): StateMachine
	local allowed: { [string]: { [string]: boolean } } = {}
	for from, targets in transitions do
		local set: { [string]: boolean } = {}
		for _, to in targets do
			set[to] = true
		end
		allowed[from] = set
	end

	for from, targets in allowed do
		for to in targets do
			assert(allowed[to], `Transition {from} -> {to} targets an unknown state`)
		end
	end
	assert(allowed[initial], `Unknown initial state '{initial}'`)

	return setmetatable({ _state = initial, _allowed = allowed }, StateMachine)
end

function StateMachine.getState(self: StateMachine): string
	return self._state
end

function StateMachine.canTransition(self: StateMachine, to: string): boolean
	return self._allowed[self._state][to] == true
end

function StateMachine.transition(self: StateMachine, to: string): (boolean, string)
	local previous = self._state
	if not self:canTransition(to) then
		return false, previous
	end
	self._state = to
	return true, previous
end

return StateMachine
