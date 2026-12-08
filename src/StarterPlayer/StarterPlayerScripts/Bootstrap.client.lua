--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Attributes = require(Shared:WaitForChild("Attributes"))
local Lifecycle = require(Shared:WaitForChild("Lifecycle"))
local Logger = require(Shared:WaitForChild("Logger"))

local CONTROLLER_ORDER: { string } = require(script.Parent:WaitForChild("LoadOrder"))
local SERVER_WAIT_WARNING_SECONDS = 10
local SERVER_POLL_INTERVAL_SECONDS = 0.25

local log = Logger.new("Bootstrap:Client")

local function waitForServer(): Lifecycle.BootstrapState
	local startedAt = os.clock()
	local warned = false
	local state = ReplicatedStorage:GetAttribute(Attributes.BOOTSTRAP_STATE)

	while state ~= "Ready" and state ~= "Failed" do
		if not warned and os.clock() - startedAt > SERVER_WAIT_WARNING_SECONDS then
			warned = true
			log:warn(`Still waiting for server (state: {state})`)
		end
		task.wait(SERVER_POLL_INTERVAL_SECONDS)
		state = ReplicatedStorage:GetAttribute(Attributes.BOOTSTRAP_STATE)
	end

	return state
end

if waitForServer() == "Ready" then
	Players.LocalPlayer:WaitForChild("PlayerGui")
	ReplicatedStorage:WaitForChild("Remotes")
	Lifecycle.run("Client", script.Parent:WaitForChild("Controllers"), CONTROLLER_ORDER)
else
	log:error("Server bootstrap failed; controllers not started")
end
