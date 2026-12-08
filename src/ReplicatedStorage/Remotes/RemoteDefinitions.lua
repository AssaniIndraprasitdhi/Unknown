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

local Requests: { [string]: RequestDefinition } = {
	RequestSetReady = {
		args = { Validate.boolean },
		rateLimit = { capacity = 3, refillPerSecond = 1 },
	},
}

return table.freeze({
	Requests = table.freeze(Requests),
})
