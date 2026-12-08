--!strict

export type Validator = (value: unknown) -> boolean

local Validate = {}

local function isFiniteNumber(value: unknown): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function Validate.boolean(value: unknown): boolean
	return type(value) == "boolean"
end

function Validate.finiteNumber(value: unknown): boolean
	return isFiniteNumber(value)
end

function Validate.numberInRange(min: number, max: number): Validator
	return function(value)
		return isFiniteNumber(value) and (value :: number) >= min and (value :: number) <= max
	end
end

function Validate.integerInRange(min: number, max: number): Validator
	return function(value)
		return isFiniteNumber(value)
			and (value :: number) % 1 == 0
			and (value :: number) >= min
			and (value :: number) <= max
	end
end

function Validate.stringMaxLength(maxLength: number): Validator
	return function(value)
		return type(value) == "string" and #value <= maxLength and utf8.len(value) ~= nil
	end
end

function Validate.oneOf(options: { string }): Validator
	local set: { [string]: boolean } = {}
	for _, option in options do
		set[option] = true
	end
	return function(value)
		return type(value) == "string" and set[value] == true
	end
end

function Validate.instanceOf(className: string): Validator
	return function(value)
		return typeof(value) == "Instance" and (value :: any):IsA(className)
	end
end

return table.freeze(Validate)
