--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Tags = require(ReplicatedStorage.Shared.Tags)
local UI = require(script.Parent.Parent.Components.UI)

type Display = {
	gui: BillboardGui,
	title: TextLabel,
	status: TextLabel,
	connection: RBXScriptConnection,
}

local REFRESH_SECONDS = 0.25
local MAX_DISTANCE = 140

local displays: { [Model]: Display } = {}

local LiftDisplayController = {}

local function countMembers(lift: Model): number
	local members = lift:GetAttribute(Attributes.LIFT_MEMBERS)
	if type(members) ~= "string" or members == "" then
		return 0
	end
	return #string.split(members, ",")
end

local function render(lift: Model, display: Display)
	local state = lift:GetAttribute(Attributes.LIFT_STATE)
	local capacity = lift:GetAttribute(Attributes.LIFT_CAPACITY) or 4
	local count = countMembers(lift)
	local friendsOnly = lift:GetAttribute(Attributes.LIFT_FRIENDS_ONLY) == true
	local launchAt = lift:GetAttribute(Attributes.LIFT_LAUNCH_AT)

	display.title.Text = string.upper(lift.Name)
	if state == "Launching" then
		display.status.Text = "DESCENDING"
		display.status.TextColor3 = UI.Theme.Danger
	elseif state == "Filling" and type(launchAt) == "number" then
		local seconds = math.max(0, math.ceil(launchAt - Workspace:GetServerTimeNow()))
		display.status.Text = `{count}/{capacity}  ·  {seconds}s{if friendsOnly then "  ·  FRIENDS" else ""}`
		display.status.TextColor3 = UI.Theme.Accent
	else
		display.status.Text = `OPEN  ·  {count}/{capacity}`
		display.status.TextColor3 = UI.Theme.Text
	end
end

local function addLift(instance: Instance)
	if not instance:IsA("Model") or displays[instance] then
		return
	end
	local zone = instance:FindFirstChild("Zone")
	if not zone or not zone:IsA("BasePart") then
		return
	end

	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local title = UI.label({
		Size = UDim2.fromScale(1, 0.5),
		FontFace = UI.Theme.FontBold,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local status = UI.label({
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(1, 0.5),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local gui: BillboardGui = UI.create("BillboardGui", {
		Name = `LiftDisplay_{instance.Name}`,
		Adornee = zone,
		Size = UDim2.fromOffset(240, 64),
		StudsOffsetWorldSpace = Vector3.new(0, zone.Size.Y / 2 + 2, 0),
		MaxDistance = MAX_DISTANCE,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = playerGui,
	}, { title, status })

	local display: Display = {
		gui = gui,
		title = title,
		status = status,
		connection = instance.AttributeChanged:Connect(function()
			local current = displays[instance]
			if current then
				render(instance, current)
			end
		end),
	}
	displays[instance] = display
	render(instance, display)
end

local function removeLift(instance: Instance)
	local display = displays[instance :: Model]
	if not display then
		return
	end
	displays[instance :: Model] = nil
	display.connection:Disconnect()
	display.gui:Destroy()
end

function LiftDisplayController.start()
	CollectionService:GetInstanceAddedSignal(Tags.PARTY_LIFT):Connect(addLift)
	CollectionService:GetInstanceRemovedSignal(Tags.PARTY_LIFT):Connect(removeLift)
	for _, instance in CollectionService:GetTagged(Tags.PARTY_LIFT) do
		addLift(instance)
	end

	task.spawn(function()
		while true do
			task.wait(REFRESH_SECONDS)
			for lift, display in displays do
				if lift:GetAttribute(Attributes.LIFT_STATE) == "Filling" then
					render(lift, display)
				end
			end
		end
	end)
end

return LiftDisplayController
