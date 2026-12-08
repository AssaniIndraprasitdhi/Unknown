--!strict

local Validate = require(script.Parent.Parent.Shared.Validate)

export type RateLimit = {
	capacity: number,
	refillPerSecond: number,
}

export type RequestDefinition = {
	args: { Validate.Validator },
	rateLimit: RateLimit,
}

export type EventDefinition = {
	payload: string,
}

local Requests: { [string]: RequestDefinition } = {
	RequestLeaveParty = {
		args = {},
		rateLimit = { capacity = 3, refillPerSecond = 1 },
	},
	RequestSetFriendsOnly = {
		args = { Validate.boolean },
		rateLimit = { capacity = 3, refillPerSecond = 1 },
	},
}

local Events: { [string]: EventDefinition } = {
	PartyNotice = {
		payload = "code: Full | Launching | FriendsOnly | Teleporting | Simulated | Failed",
	},
}

return table.freeze({
	Requests = table.freeze(Requests),
	Events = table.freeze(Events),
})
