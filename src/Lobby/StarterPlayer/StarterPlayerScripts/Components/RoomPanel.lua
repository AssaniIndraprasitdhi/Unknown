--!strict
-- Room card at the bottom of the screen: "Create room" for a lift's creator, then the room itself (members,
-- countdown, leader controls). A view only: PartyController feeds it lift state and performs the actions.

local TweenService = game:GetService("TweenService")

local LobbyTheme = require(script.Parent.LobbyTheme)
local UI = require(script.Parent.Parent.Components.UI)

export type Actions = {
	create: (capacity: number, friendsOnly: boolean) -> (),
	leave: () -> (),
	startNow: () -> (),
	setFriendsOnly: (enabled: boolean) -> (),
}

export type CreateView = {
	lift: string,
	maxCapacity: number,
	setupEndsAt: number?,
}

export type Member = {
	name: string,
	leader: boolean,
}

export type RoomView = {
	lift: string,
	launching: boolean,
	members: { Member },
	capacity: number,
	friendsOnly: boolean,
	launchAt: number?,
	fillSeconds: number,
	isLeader: boolean,
}

type Slot = {
	frame: Frame,
	dot: Frame,
	name: TextLabel,
	tag: TextLabel,
}

local Color, Fonts = LobbyTheme.Color, LobbyTheme.Font
local MAX_SLOTS = 4
local WIDTH = 420
local SLIDE = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local OPEN = UDim2.new(0.5, 0, 1, -28)
local CLOSED = UDim2.new(0.5, 0, 1, 400)

local card: Frame
local createView: Frame
local roomView: Frame

local createLift: TextLabel
local capacityButtons: { TextButton } = {}
local publicButton: TextButton
local friendsChoice: TextButton
local setupLabel: TextLabel
local createButton: TextButton

local roomTitle: TextLabel
local roomCount: TextLabel
local roomAccess: TextLabel
local slots: { Slot } = {}
local countdownLabel: TextLabel
local barFill: Frame
local leaveButton: TextButton
local friendsToggle: TextButton
local startButton: TextButton
local waitingLabel: TextLabel

local mode: "hidden" | "create" | "room" = "hidden"
local shownLift: string? = nil
local selectedCapacity = MAX_SLOTS
local selectedFriends = false
local creating = false
local roomFriendsOnly = false
local isOpen = false
local barTarget: number? = nil
local barTween: Tween? = nil

local RoomPanel = {}

local function frame(props: { [string]: any }, children: { any }?): Frame
	local merged: { [string]: any } = { BackgroundTransparency = 1, BorderSizePixel = 0 }
	for key, value in props do
		merged[key] = value
	end
	return UI.create("Frame", merged, children)
end

local function list(direction: Enum.FillDirection, padding: number, align: Enum.HorizontalAlignment?): Instance
	return UI.create("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, padding),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = align or Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	})
end

local function row(order: number, height: number, children: { any }): Frame
	return frame({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, height) }, children)
end

local function stack(name: string, children: { any }): Frame
	table.insert(children, list(Enum.FillDirection.Vertical, 14))
	return frame({ Name = name, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, children)
end

local function divider(order: number): Frame
	return frame({
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color.Line,
	})
end

local function setOpen(open: boolean)
	if open == isOpen then
		return
	end
	isOpen = open
	if open and not card.Visible then
		card.Position = CLOSED
		card.Visible = true
	end
	local tween = TweenService:Create(card, SLIDE, { Position = if open then OPEN else CLOSED })
	tween.Completed:Once(function()
		if not isOpen then
			card.Visible = false
		end
	end)
	tween:Play()
end

local function secondsUntil(time: number?, now: number): number
	return if time then math.max(0, math.ceil(time - now)) else 0
end

local function renderChoices()
	for capacity, button in capacityButtons do
		LobbyTheme.setSelected(button, capacity == selectedCapacity)
	end
	LobbyTheme.setSelected(publicButton, not selectedFriends)
	LobbyTheme.setSelected(friendsChoice, selectedFriends)
	createButton.Text = if creating then "CREATING..." else "CREATE ROOM"
	createButton.AutoButtonColor = not creating
end

local function buildCreateView(actions: Actions): Frame
	createLift = LobbyTheme.caption("", { Size = UDim2.fromScale(0.4, 1), Position = UDim2.fromScale(0.6, 0) })
	createLift.TextXAlignment = Enum.TextXAlignment.Right

	local capacityGroup = frame({ Size = UDim2.fromScale(0.7, 1), Position = UDim2.fromScale(0.3, 0) }, {
		list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right),
	})
	for capacity = 1, MAX_SLOTS do
		local button = LobbyTheme.button("secondary", {
			LayoutOrder = capacity,
			Size = UDim2.fromOffset(52, 38),
			Text = tostring(capacity),
			TextSize = 15,
			Parent = capacityGroup,
		})
		button.Activated:Connect(function()
			selectedCapacity = capacity
			renderChoices()
		end)
		capacityButtons[capacity] = button
	end

	publicButton =
		LobbyTheme.button("secondary", { LayoutOrder = 1, Size = UDim2.fromOffset(112, 38), Text = "PUBLIC" })
	friendsChoice =
		LobbyTheme.button("secondary", { LayoutOrder = 2, Size = UDim2.fromOffset(112, 38), Text = "FRIENDS" })
	publicButton.Activated:Connect(function()
		selectedFriends = false
		renderChoices()
	end)
	friendsChoice.Activated:Connect(function()
		selectedFriends = true
		renderChoices()
	end)
	local accessGroup = frame({ Size = UDim2.fromScale(0.7, 1), Position = UDim2.fromScale(0.3, 0) }, {
		list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right),
		publicButton,
		friendsChoice,
	})

	setupLabel = LobbyTheme.text({ Size = UDim2.fromScale(0.4, 1), TextColor3 = Color.Muted, TextSize = 12 })
	local cancelButton =
		LobbyTheme.button("secondary", { LayoutOrder = 1, Size = UDim2.fromOffset(96, 40), Text = "CANCEL" })
	createButton =
		LobbyTheme.button("primary", { LayoutOrder = 2, Size = UDim2.fromOffset(140, 40), Text = "CREATE ROOM" })
	cancelButton.Activated:Connect(actions.leave)
	createButton.Activated:Connect(function()
		if not creating then
			creating = true
			renderChoices()
			actions.create(selectedCapacity, selectedFriends)
		end
	end)

	return stack("Create", {
		row(1, 24, {
			LobbyTheme.text({
				Text = "CREATE ROOM",
				FontFace = Fonts.Bold,
				TextSize = 18,
				Size = UDim2.fromScale(0.6, 1),
			}),
			createLift,
		}),
		row(2, 3, { LobbyTheme.accentBar({}) }),
		row(3, 16, {
			LobbyTheme.text({
				Text = "Choose the team size and who can join.",
				TextColor3 = Color.Muted,
				TextSize = 13,
				Size = UDim2.fromScale(1, 1),
			}),
		}),
		row(4, 38, { LobbyTheme.caption("PLAYERS", { Size = UDim2.fromScale(0.3, 1) }), capacityGroup }),
		row(5, 38, { LobbyTheme.caption("ACCESS", { Size = UDim2.fromScale(0.3, 1) }), accessGroup }),
		divider(6),
		row(7, 40, {
			setupLabel,
			frame({ Size = UDim2.fromScale(0.6, 1), Position = UDim2.fromScale(0.4, 0) }, {
				list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right),
				cancelButton,
				createButton,
			}),
		}),
	})
end

local function buildSlot(order: number): Slot
	local dot = frame({
		Size = UDim2.fromOffset(10, 10),
		Position = UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 0,
	})
	LobbyTheme.corner(dot, 5)
	LobbyTheme.stroke(dot, Color.Line)
	local name = LobbyTheme.text({ Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -96, 1, 0) })
	local tag = LobbyTheme.caption("LEADER", {
		Size = UDim2.new(0, 56, 1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		TextColor3 = Color.Accent,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local slot = frame(
		{ LayoutOrder = order, BackgroundTransparency = 0, BackgroundColor3 = Color.Sunken },
		{ dot :: Instance, name, tag }
	)
	LobbyTheme.corner(slot, 10)
	return { frame = slot, dot = dot, name = name, tag = tag }
end

local function buildRoomView(actions: Actions): Frame
	roomTitle = LobbyTheme.text({ FontFace = Fonts.Bold, TextSize = 18, Size = UDim2.fromScale(0.7, 1) })
	roomCount = LobbyTheme.text({
		FontFace = Fonts.Bold,
		TextSize = 18,
		TextColor3 = Color.Muted,
		Size = UDim2.fromScale(0.3, 1),
		Position = UDim2.fromScale(0.7, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	roomAccess = LobbyTheme.caption("", { Size = UDim2.fromScale(1, 1) })

	local grid = frame({ LayoutOrder = 4, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y }, {
		UI.create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -4, 0, 40),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for index = 1, MAX_SLOTS do
		local slot = buildSlot(index)
		slot.frame.Parent = grid
		slots[index] = slot
	end

	countdownLabel = LobbyTheme.text({ FontFace = Fonts.Bold, TextSize = 13, Size = UDim2.new(1, 0, 0, 16) })
	barFill = frame({ BackgroundTransparency = 0, BackgroundColor3 = Color.Accent, Size = UDim2.fromScale(0, 1) })
	LobbyTheme.corner(barFill, 2)
	local track = frame({
		BackgroundTransparency = 0,
		BackgroundColor3 = Color.Sunken,
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 1, -4),
	}, { barFill })
	LobbyTheme.corner(track, 2)

	leaveButton = LobbyTheme.button("secondary", { Size = UDim2.fromOffset(96, 40), Text = "LEAVE" })
	friendsToggle =
		LobbyTheme.button("secondary", { LayoutOrder = 1, Size = UDim2.fromOffset(132, 40), Text = "FRIENDS ONLY" })
	startButton =
		LobbyTheme.button("primary", { LayoutOrder = 2, Size = UDim2.fromOffset(120, 40), Text = "START NOW" })
	waitingLabel = LobbyTheme.text({
		Text = "Waiting for the leader",
		TextColor3 = Color.Muted,
		TextSize = 12,
		Size = UDim2.fromScale(0.6, 1),
		Position = UDim2.fromScale(0.4, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	leaveButton.Activated:Connect(actions.leave)
	friendsToggle.Activated:Connect(function()
		actions.setFriendsOnly(not roomFriendsOnly)
	end)
	startButton.Activated:Connect(actions.startNow)

	return stack("Room", {
		row(1, 24, { roomTitle, roomCount }),
		row(2, 3, { LobbyTheme.accentBar({}) }),
		row(3, 12, { roomAccess }),
		grid,
		row(5, 26, { countdownLabel, track }),
		divider(6),
		row(7, 40, {
			leaveButton,
			waitingLabel,
			frame({ Size = UDim2.fromScale(0.7, 1), Position = UDim2.fromScale(0.3, 0) }, {
				list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Right),
				friendsToggle,
				startButton,
			}),
		}),
	})
end

local function renderBar(view: RoomView, now: number)
	if view.launching or not view.launchAt then
		barTarget = nil
		if barTween then
			barTween:Cancel()
		end
		barFill.Size = UDim2.fromScale(0, 1)
		return
	end
	if view.launchAt == barTarget then
		return
	end
	barTarget = view.launchAt
	local remaining = math.max(0, view.launchAt - now)
	barFill.Size = UDim2.fromScale(math.clamp(remaining / view.fillSeconds, 0, 1), 1)
	if barTween then
		barTween:Cancel()
	end
	local tween = TweenService:Create(
		barFill,
		TweenInfo.new(remaining, Enum.EasingStyle.Linear),
		{ Size = UDim2.fromScale(0, 1) }
	)
	barTween = tween
	tween:Play()
end

function RoomPanel.mount(parent: Instance, actions: Actions)
	createView = buildCreateView(actions)
	roomView = buildRoomView(actions)
	card = LobbyTheme.card({
		Name = "RoomCard",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = CLOSED,
		Size = UDim2.fromOffset(WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = parent,
	}, {
		UI.create("UIPadding", {
			PaddingTop = UDim.new(0, 22),
			PaddingBottom = UDim.new(0, 22),
			PaddingLeft = UDim.new(0, 22),
			PaddingRight = UDim.new(0, 22),
		}),
		list(Enum.FillDirection.Vertical, 0),
		createView,
		roomView,
	})
	LobbyTheme.autoScale(card)
end

function RoomPanel.showCreate(view: CreateView, now: number)
	if mode ~= "create" or shownLift ~= view.lift then
		selectedCapacity = view.maxCapacity
		selectedFriends = false
		creating = false
	end
	mode, shownLift = "create", view.lift
	createView.Visible, roomView.Visible = true, false

	createLift.Text = string.upper(view.lift)
	for capacity, button in capacityButtons do
		button.Visible = capacity <= view.maxCapacity
	end
	local seconds = secondsUntil(view.setupEndsAt, now)
	setupLabel.Text = if view.setupEndsAt then `Closes in {seconds}s` else ""
	renderChoices()
	setOpen(true)
end

function RoomPanel.showRoom(view: RoomView, now: number)
	mode, shownLift = "room", view.lift
	createView.Visible, roomView.Visible = false, true
	roomFriendsOnly = view.friendsOnly

	roomTitle.Text = string.upper(view.lift)
	roomCount.Text = `{#view.members} / {view.capacity}`
	roomAccess.Text = if view.friendsOnly then "FRIENDS ONLY ROOM" else "PUBLIC ROOM"
	for index, slot in slots do
		local member = view.members[index]
		slot.frame.Visible = index <= view.capacity
		slot.dot.BackgroundColor3 = if member then Color.Accent else Color.Surface
		slot.name.Text = if member then member.name else "Open slot"
		slot.name.TextColor3 = if member then Color.Text else Color.Muted
		slot.tag.Visible = member ~= nil and member.leader
	end

	if view.launching then
		countdownLabel.Text = "DOORS SEALED  ·  DESCENDING"
		countdownLabel.TextColor3 = Color.Danger
	else
		countdownLabel.Text = `DESCENT IN {secondsUntil(view.launchAt, now)}s`
		countdownLabel.TextColor3 = Color.Text
	end
	renderBar(view, now)

	local leaderControls = view.isLeader and not view.launching
	leaveButton.Visible = not view.launching
	friendsToggle.Visible = leaderControls
	startButton.Visible = leaderControls
	waitingLabel.Visible = not view.isLeader and not view.launching
	LobbyTheme.setSelected(friendsToggle, view.friendsOnly)
	setOpen(true)
end

function RoomPanel.hide()
	if mode == "hidden" then
		return
	end
	mode, shownLift = "hidden", nil
	setOpen(false)
end

return RoomPanel
