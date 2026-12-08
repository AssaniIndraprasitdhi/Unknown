--!strict

export type Mission = {
	codename: string,
	location: string,
	summary: string,
	objectives: { string },
}

local Missions: { [string]: Mission } = {
	ORIGIN_01 = {
		codename = "OPERATION: DEEP SIGNAL",
		location = "UNKNOWN Research Facility · Sub-level access",
		summary = "Seventy-two hours ago the facility triggered an automated lockdown and all staff communications ceased. A repeating signal is still broadcasting from below. Locate its source, recover the PROJECT: ORIGIN research data, and get out.",
		objectives = {
			"Enter the facility through the security entrance",
			"Recover the PROJECT: ORIGIN research data",
			"Restore power to the underground core",
			"Reach extraction",
		},
	},
}

return table.freeze({
	ACTIVE_MISSION = "ORIGIN_01",
	Missions = Missions,
})
