--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartyConfig = require(ReplicatedStorage.Config.PartyConfig)
local PlaceConfig = require(ReplicatedStorage.Config.PlaceConfig)

export type LaunchResult = "Teleporting" | "Simulated" | "Failed"

local Launcher = {}

function Launcher.launch(_members: { Player }): LaunchResult
	if RunService:IsStudio() or PlaceConfig.GAME_PLACE_ID == 0 then
		task.wait(PartyConfig.SIMULATED_LAUNCH_SECONDS)
		return "Simulated"
	end
	return "Failed"
end

return Launcher
