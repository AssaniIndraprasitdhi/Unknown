--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local PartyConfig = require(ReplicatedStorage.Config.PartyConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)
local LobbyTheme = require(script.Parent.Parent.LobbyComponents.LobbyTheme)
local RoomPanel = require(script.Parent.Parent.LobbyComponents.RoomPanel)
local UI = require(script.Parent.Parent.Components.UI)

local NOTICE_TEXT: { [string]: string } = {
	Full = "That lift is full.",
	Launching = "That lift is already descending.",
	Creating = "Someone is setting up that lift.",
	FriendsOnly = "That room is friends only.",
	SetupTimeout = "Room setup timed out.",
	Teleporting = "Descending into the facility...",
	Simulated = "Descent simulated: teleport is disabled in Studio or until place IDs are set.",
	Failed = "Descent failed. Step back in to try again.",
}

local NOTICE_SECONDS = 4
local REFRESH_SECONDS = 0.2

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local toast: Frame
local toastLabel: TextLabel
local currentLift: Model? = nil
local liftConnection: RBXScriptConnection? = nil
local noticeToken = 0

local PartyController = {}

local function findLift(name: unknown): Model?
	if type(name) ~= "string" then
		return nil
	end
	for _, instance in CollectionService:GetTagged(Tags.PARTY_LIFT) do
		if instance:IsA("Model") and instance.Name == name then
			return instance
		end
	end
	return nil
end

local function members(lift: Model): { RoomPanel.Member }
	local ids = lift:GetAttribute(Attributes.LIFT_MEMBERS)
	local result: { RoomPanel.Member } = {}
	if type(ids) ~= "string" or ids == "" then
		return result
	end
	for index, id in string.split(ids, ",") do
		local member = Players:GetPlayerByUserId(tonumber(id) or 0)
		table.insert(result, { name = if member then member.DisplayName else "...", leader = index == 1 })
	end
	return result
end

local function number(lift: Model, attribute: string): number?
	local value = lift:GetAttribute(attribute)
	return if type(value) == "number" then value else nil
end

local function refresh()
	local lift = currentLift
	if not lift then
		RoomPanel.hide()
		return
	end
	local state = lift:GetAttribute(Attributes.LIFT_STATE)
	local isLeader = lift:GetAttribute(Attributes.LIFT_LEADER) == player.UserId
	local capacity = number(lift, Attributes.LIFT_CAPACITY) or PartyConfig.MAX_PARTY_SIZE
	local now = Workspace:GetServerTimeNow()

	if state == "Creating" and isLeader then
		RoomPanel.showCreate({
			lift = lift.Name,
			maxCapacity = capacity,
			setupEndsAt = number(lift, Attributes.LIFT_SETUP_ENDS_AT),
		}, now)
	elseif state == "Filling" or state == "Launching" then
		RoomPanel.showRoom({
			lift = lift.Name,
			launching = state == "Launching",
			members = members(lift),
			capacity = capacity,
			friendsOnly = lift:GetAttribute(Attributes.LIFT_FRIENDS_ONLY) == true,
			launchAt = number(lift, Attributes.LIFT_LAUNCH_AT),
			fillSeconds = PartyConfig.FILL_SECONDS,
			isLeader = isLeader,
		}, now)
	else
		RoomPanel.hide()
	end
end

local function setLift(lift: Model?)
	if liftConnection then
		liftConnection:Disconnect()
		liftConnection = nil
	end
	currentLift = lift
	if lift then
		liftConnection = lift.AttributeChanged:Connect(refresh)
	end
	refresh()
end

local function showNotice(code: unknown)
	if type(code) ~= "string" or not NOTICE_TEXT[code] then
		return
	end
	noticeToken += 1
	local token = noticeToken
	toastLabel.Text = NOTICE_TEXT[code]
	toast.Visible = true
	task.delay(NOTICE_SECONDS, function()
		if token == noticeToken then
			toast.Visible = false
		end
	end)
end

local function buildToast(): Frame
	toastLabel = LobbyTheme.text({
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 18),
		TextTruncate = Enum.TextTruncate.None,
	})
	local frame = LobbyTheme.card({
		Name = "Notice",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 42),
		Visible = false,
	}, {
		UI.create("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
		UI.create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		LobbyTheme.accentBar({ LayoutOrder = 1, Size = UDim2.fromOffset(3, 16) }),
		toastLabel,
	})
	toastLabel.LayoutOrder = 2
	LobbyTheme.autoScale(frame)
	return frame
end

function PartyController.init()
	local gui = UI.create("ScreenGui", {
		Name = "PartyGui",
		ResetOnSpawn = false,
		Parent = player:FindFirstChildOfClass("PlayerGui"),
	})
	toast = buildToast()
	toast.Parent = gui

	local createRemote = remotes:WaitForChild("RequestCreateRoom") :: RemoteEvent
	local startRemote = remotes:WaitForChild("RequestStartNow") :: RemoteEvent
	local leaveRemote = remotes:WaitForChild("RequestLeaveParty") :: RemoteEvent
	local friendsRemote = remotes:WaitForChild("RequestSetFriendsOnly") :: RemoteEvent
	RoomPanel.mount(gui, {
		create = function(capacity, friendsOnly)
			createRemote:FireServer(capacity, friendsOnly)
		end,
		leave = function()
			leaveRemote:FireServer()
		end,
		startNow = function()
			startRemote:FireServer()
		end,
		setFriendsOnly = function(enabled)
			friendsRemote:FireServer(enabled)
		end,
	})
end

function PartyController.start()
	local noticeRemote = remotes:WaitForChild("PartyNotice") :: RemoteEvent
	noticeRemote.OnClientEvent:Connect(showNotice)

	player:GetAttributeChangedSignal(Attributes.PARTY_LIFT):Connect(function()
		setLift(findLift(player:GetAttribute(Attributes.PARTY_LIFT)))
	end)
	setLift(findLift(player:GetAttribute(Attributes.PARTY_LIFT)))

	task.spawn(function()
		while true do
			task.wait(REFRESH_SECONDS)
			if currentLift then
				refresh()
			end
		end
	end)
end

return PartyController
