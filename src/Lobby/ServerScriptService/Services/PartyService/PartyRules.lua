--!strict

export type JoinRejection = "Launching" | "Creating" | "Full"

local PartyRules = {}

-- Creating: the first player in an empty lift is setting up the room; nobody else can join yet.
PartyRules.LIFT_TRANSITIONS = table.freeze({
	Idle = { "Creating" },
	Creating = { "Idle", "Filling" },
	Filling = { "Idle", "Launching" },
	Launching = { "Idle" },
})

function PartyRules.canJoin(state: string, memberCount: number, capacity: number): (boolean, JoinRejection?)
	if state == "Launching" then
		return false, "Launching"
	end
	if state == "Creating" then
		return false, "Creating"
	end
	if memberCount >= capacity then
		return false, "Full"
	end
	return true, nil
end

function PartyRules.nextLaunchAt(
	current: number?,
	now: number,
	memberCount: number,
	capacity: number,
	fillSeconds: number,
	fullSeconds: number
): number?
	if memberCount <= 0 then
		return nil
	end
	local launchAt = current or now + fillSeconds
	if memberCount >= capacity then
		launchAt = math.min(launchAt, now + fullSeconds)
	end
	return launchAt
end

function PartyRules.clampCapacity(value: unknown, maxPartySize: number): number
	if type(value) ~= "number" or value ~= value then
		return maxPartySize
	end
	return math.clamp(math.floor(value), 1, maxPartySize)
end

return table.freeze(PartyRules)
