--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Tags = require(ReplicatedStorage.Shared.Tags)
local UI = require(script.Parent.Parent.Components.UI)

local NOTICE_TEXT: { [string]: string } = {
	Full = "That lift is full.",
	Launching = "That lift is already descending.",
	FriendsOnly = "That party is friends only.",
	Teleporting = "Descending into the facility...",
	Simulated = "Descent simulated: teleport is disabled in Studio or until place IDs are set.",
	Failed = "Descent failed. Step back in to try again.",
}

local NOTICE_SECONDS = 4
local REFRESH_SECONDS = 0.2

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local panel: Frame
local titleLabel: TextLabel
local membersLabel: TextLabel
local countdownLabel: TextLabel
local leaveButton: TextButton
local friendsButton: TextButton
local noticeLabel: TextLabel

local currentLift: Model? = nil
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

local function memberIds(lift: Model): { string }
	local members = lift:GetAttribute(Attributes.LIFT_MEMBERS)
	if type(members) ~= "string" or members == "" then
		return {}
	end
	return string.split(members, ",")
end

local function refresh()
	local lift = currentLift
	panel.Visible = lift ~= nil
	if not lift then
		return
	end

	local ids = memberIds(lift)
	local names = {}
	for _, id in ids do
		local member = Players:GetPlayerByUserId(tonumber(id) or 0)
		table.insert(names, if member then member.DisplayName else "...")
	end

	local state = lift:GetAttribute(Attributes.LIFT_STATE)
	local launchAt = lift:GetAttribute(Attributes.LIFT_LAUNCH_AT)
	local capacity = lift:GetAttribute(Attributes.LIFT_CAPACITY) or 4
	local isLeader = lift:GetAttribute(Attributes.LIFT_LEADER) == player.UserId
	local friendsOnly = lift:GetAttribute(Attributes.LIFT_FRIENDS_ONLY) == true

	titleLabel.Text = `{string.upper(lift.Name)}  ·  {#ids}/{capacity}`
	membersLabel.Text = table.concat(names, "   ")
	if state == "Launching" then
		countdownLabel.Text = "DOORS SEALED  ·  DESCENDING"
		countdownLabel.TextColor3 = UI.Theme.Danger
	elseif type(launchAt) == "number" then
		local seconds = math.max(0, math.ceil(launchAt - Workspace:GetServerTimeNow()))
		countdownLabel.Text = `DESCENT IN {seconds}s`
		countdownLabel.TextColor3 = UI.Theme.Accent
	else
		countdownLabel.Text = ""
	end

	leaveButton.Visible = state == "Filling"
	friendsButton.Visible = state == "Filling" and isLeader
	friendsButton.Text = if friendsOnly then "FRIENDS ONLY: ON" else "FRIENDS ONLY: OFF"
end

local function showNotice(code: unknown)
	if type(code) ~= "string" or not NOTICE_TEXT[code] then
		return
	end
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = NOTICE_TEXT[code]
	noticeLabel.Visible = true
	task.delay(NOTICE_SECONDS, function()
		if token == noticeToken then
			noticeLabel.Visible = false
		end
	end)
end

function PartyController.init()
	titleLabel = UI.label({
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -32, 0, 22),
		FontFace = UI.Theme.FontBold,
		TextSize = 18,
	})
	membersLabel = UI.label({
		Position = UDim2.fromOffset(16, 38),
		Size = UDim2.new(1, -32, 0, 20),
		TextColor3 = UI.Theme.Muted,
		TextSize = 14,
	})
	countdownLabel = UI.label({
		Position = UDim2.fromOffset(16, 62),
		Size = UDim2.new(1, -32, 0, 24),
		FontFace = UI.Theme.FontBold,
		TextSize = 20,
	})
	leaveButton = UI.button({
		Position = UDim2.new(1, -16, 1, -12),
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(110, 30),
		Text = "LEAVE",
	})
	friendsButton = UI.button({
		Position = UDim2.new(0, 16, 1, -12),
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(190, 30),
		Text = "FRIENDS ONLY: OFF",
	})
	local panelChildren: { Instance } = { titleLabel, membersLabel, countdownLabel, leaveButton, friendsButton }
	panel = UI.panel({
		Name = "PartyPanel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(440, 140),
		Visible = false,
	}, panelChildren)
	noticeLabel = UI.label({
		Name = "Notice",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 72),
		Size = UDim2.fromOffset(560, 28),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.4,
		Visible = false,
	})

	local guiChildren: { Instance } = { panel, noticeLabel }
	UI.create("ScreenGui", {
		Name = "PartyGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		Parent = player:FindFirstChildOfClass("PlayerGui"),
	}, guiChildren)
end

function PartyController.start()
	local leaveRemote = remotes:WaitForChild("RequestLeaveParty") :: RemoteEvent
	local friendsRemote = remotes:WaitForChild("RequestSetFriendsOnly") :: RemoteEvent
	local noticeRemote = remotes:WaitForChild("PartyNotice") :: RemoteEvent

	leaveButton.Activated:Connect(function()
		leaveRemote:FireServer()
	end)
	friendsButton.Activated:Connect(function()
		local lift = currentLift
		if lift then
			friendsRemote:FireServer(lift:GetAttribute(Attributes.LIFT_FRIENDS_ONLY) ~= true)
		end
	end)
	noticeRemote.OnClientEvent:Connect(showNotice)

	player:GetAttributeChangedSignal(Attributes.PARTY_LIFT):Connect(function()
		currentLift = findLift(player:GetAttribute(Attributes.PARTY_LIFT))
		refresh()
	end)
	currentLift = findLift(player:GetAttribute(Attributes.PARTY_LIFT))
	refresh()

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
