--!strict

local PartyConfig = require(script.Parent.Parent.Config.PartyConfig)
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
	RequestCreateRoom = {
		args = { Validate.integerInRange(1, PartyConfig.MAX_PARTY_SIZE), Validate.boolean },
		rateLimit = { capacity = 3, refillPerSecond = 1 },
	},
	RequestStartNow = {
		args = {},
		rateLimit = { capacity = 2, refillPerSecond = 0.5 },
	},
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
		payload = "code: Full | Launching | Creating | FriendsOnly | SetupTimeout | Teleporting | Simulated | Failed",
	},
}

return table.freeze({
	Requests = table.freeze(Requests),
	Events = table.freeze(Events),
})
