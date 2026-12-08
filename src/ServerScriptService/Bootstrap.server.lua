--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Lifecycle = require(ReplicatedStorage.Shared.Lifecycle)

local SERVICE_ORDER: { string } = {
	"NetworkService",
	"PlayerService",
	"MatchService",
}

local FAILURE_KICK_MESSAGE = "This server failed to start. Please rejoin."

local function setState(state: Lifecycle.BootstrapState)
	ReplicatedStorage:SetAttribute(Attributes.BOOTSTRAP_STATE, state)
end

setState("Starting")

if Lifecycle.run("Server", ServerScriptService.Services, SERVICE_ORDER) then
	setState("Ready")
else
	setState("Failed")
	if not RunService:IsStudio() then
		Players.PlayerAdded:Connect(function(player)
			player:Kick(FAILURE_KICK_MESSAGE)
		end)
		for _, player in Players:GetPlayers() do
			player:Kick(FAILURE_KICK_MESSAGE)
		end
	end
end
