--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Logger = require(ReplicatedStorage.Shared.Logger)
local StateMachine = require(ReplicatedStorage.Shared.StateMachine)
local Tags = require(ReplicatedStorage.Shared.Tags)
local PartyConfig = require(ReplicatedStorage.Config.PartyConfig)
local Launcher = require(script.Launcher)
local PartyRules = require(script.PartyRules)
local NetworkService = require(script.Parent.NetworkService)

type Lift = {
	name: string,
	model: Model,
	zone: BasePart,
	exit: BasePart,
	capacity: number,
	maxCapacity: number,
	machine: StateMachine.StateMachine,
	members: { Player },
	friendsOnly: boolean,
	launchAt: number?,
	setupEndsAt: number?,
	timerToken: number,
}

local EXIT_HEIGHT_OFFSET = Vector3.new(0, 3, 0)

local log = Logger.new("PartyService")
local lifts: { [Model]: Lift } = {}
local partyOf: { [Player]: Lift } = {}
local blockedFrom: { [Player]: Lift } = {}
local pendingFriendCheck: { [Player]: boolean } = {}
local departing: { [Player]: boolean } = {}

local PartyService = {}

local launch: (lift: Lift) -> ()

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function isInside(zone: BasePart, position: Vector3): boolean
	local offset = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(offset.X) <= half.X and math.abs(offset.Y) <= half.Y and math.abs(offset.Z) <= half.Z
end

local function rootPosition(player: Player): Vector3?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root.Position
end

local function sync(lift: Lift)
	local userIds = {}
	for _, member in lift.members do
		table.insert(userIds, member.UserId)
	end
	local leader = lift.members[1]

	local model = lift.model
	model:SetAttribute(Attributes.LIFT_STATE, lift.machine:getState())
	model:SetAttribute(Attributes.LIFT_MEMBERS, table.concat(userIds, ","))
	model:SetAttribute(Attributes.LIFT_CAPACITY, lift.capacity)
	model:SetAttribute(Attributes.LIFT_LAUNCH_AT, lift.launchAt)
	model:SetAttribute(Attributes.LIFT_FRIENDS_ONLY, lift.friendsOnly)
	model:SetAttribute(Attributes.LIFT_LEADER, if leader then leader.UserId else nil)
	model:SetAttribute(Attributes.LIFT_SETUP_ENDS_AT, lift.setupEndsAt)
end

local function setLiftState(lift: Lift, to: string): boolean
	local ok, previous = lift.machine:transition(to)
	if not ok then
		log:warn(`{lift.name}: rejected {previous} -> {to}`)
	end
	return ok
end

local function moveToExit(player: Player, lift: Lift)
	local character = player.Character
	if character then
		character:PivotTo(lift.exit.CFrame + EXIT_HEIGHT_OFFSET)
	end
end

local function clearMembers(lift: Lift)
	for _, member in lift.members do
		if partyOf[member] == lift then
			partyOf[member] = nil
			member:SetAttribute(Attributes.PARTY_LIFT, nil)
		end
	end
	table.clear(lift.members)
	lift.friendsOnly = false
	lift.launchAt = nil
	lift.setupEndsAt = nil
	lift.capacity = lift.maxCapacity
	lift.timerToken += 1
end

local function scheduleLaunch(lift: Lift)
	lift.timerToken += 1
	lift.launchAt = PartyRules.nextLaunchAt(
		lift.launchAt,
		serverNow(),
		#lift.members,
		lift.capacity,
		PartyConfig.FILL_SECONDS,
		PartyConfig.FULL_SECONDS
	)

	local launchAt = lift.launchAt
	if not launchAt then
		return
	end
	local token = lift.timerToken
	task.delay(math.max(0, launchAt - serverNow()), function()
		if lift.timerToken == token and lift.machine:getState() == "Filling" then
			launch(lift)
		end
	end)
end

local function removeMember(player: Player, lift: Lift)
	local index = table.find(lift.members, player)
	if not index then
		return
	end
	table.remove(lift.members, index)
	partyOf[player] = nil
	player:SetAttribute(Attributes.PARTY_LIFT, nil)

	local state = lift.machine:getState()
	if #lift.members == 0 and (state == "Filling" or state == "Creating") then
		setLiftState(lift, "Idle")
		clearMembers(lift)
	end
	sync(lift)
	log:debug(`{player.Name} left {lift.name}`)
end

local function reject(player: Player, lift: Lift, reason: string)
	blockedFrom[player] = lift
	moveToExit(player, lift)
	NetworkService.fireClient("PartyNotice", player, reason)
end

-- The creator has SETUP_SECONDS to create the room; otherwise they are moved out and the lift frees up.
local function beginSetup(lift: Lift)
	lift.timerToken += 1
	local token = lift.timerToken
	lift.setupEndsAt = serverNow() + PartyConfig.SETUP_SECONDS
	task.delay(PartyConfig.SETUP_SECONDS, function()
		local creator = lift.members[1]
		if lift.timerToken ~= token or lift.machine:getState() ~= "Creating" or not creator then
			return
		end
		removeMember(creator, lift)
		reject(creator, lift, "SetupTimeout")
	end)
end

local function completeJoin(player: Player, lift: Lift)
	if player.Parent ~= Players or partyOf[player] or departing[player] or not lifts[lift.model] then
		return
	end
	local position = rootPosition(player)
	if not position or not isInside(lift.zone, position) then
		return
	end

	local ok, reason = PartyRules.canJoin(lift.machine:getState(), #lift.members, lift.capacity)
	if not ok then
		reject(player, lift, reason :: string)
		return
	end

	table.insert(lift.members, player)
	partyOf[player] = lift
	player:SetAttribute(Attributes.PARTY_LIFT, lift.name)
	if lift.machine:getState() == "Idle" then
		setLiftState(lift, "Creating")
		beginSetup(lift)
	else
		scheduleLaunch(lift)
	end
	sync(lift)
	log:debug(`{player.Name} joined {lift.name} ({#lift.members}/{lift.capacity})`)
end

local function tryJoin(player: Player, lift: Lift)
	local leader = lift.members[1]
	if not lift.friendsOnly or not leader then
		completeJoin(player, lift)
		return
	end
	if pendingFriendCheck[player] then
		return
	end

	pendingFriendCheck[player] = true
	task.spawn(function()
		local ok, isFriend = pcall(player.IsFriendsWithAsync, player, leader.UserId)
		pendingFriendCheck[player] = nil
		if (ok and isFriend) or not lift.friendsOnly then
			completeJoin(player, lift)
		elseif player.Parent == Players then
			reject(player, lift, "FriendsOnly")
		end
	end)
end

local function scan()
	for _, player in Players:GetPlayers() do
		if departing[player] then
			continue
		end
		local current = partyOf[player]
		if current and current.machine:getState() == "Launching" then
			continue
		end

		local position = rootPosition(player)
		local found: Lift? = nil
		if position then
			for _, lift in lifts do
				if isInside(lift.zone, position) then
					found = lift
					break
				end
			end
		end

		if blockedFrom[player] and blockedFrom[player] ~= found then
			blockedFrom[player] = nil
		end
		if found == current then
			continue
		end
		if current then
			removeMember(player, current)
		end
		if found and blockedFrom[player] ~= found then
			tryJoin(player, found)
		end
	end
end

function launch(lift: Lift)
	if not setLiftState(lift, "Launching") then
		return
	end
	lift.launchAt = nil
	lift.timerToken += 1
	sync(lift)

	local members = table.clone(lift.members)
	log:info(`{lift.name} launching with {#members} player(s)`)

	task.spawn(function()
		local ok, result = pcall(Launcher.launch, members)
		local outcome = if ok then result else "Failed"
		if not ok then
			log:error(`{lift.name} launch errored: {result}`)
		end

		for _, member in members do
			if member.Parent ~= Players then
				continue
			end
			if outcome == "Teleporting" then
				departing[member] = true
			else
				moveToExit(member, lift)
			end
			NetworkService.fireClient("PartyNotice", member, outcome)
		end

		setLiftState(lift, "Idle")
		clearMembers(lift)
		sync(lift)
	end)
end

local function registerLift(instance: Instance)
	if lifts[instance :: Model] then
		return
	end
	if not instance:IsA("Model") then
		log:warn(`{instance:GetFullName()} is tagged {Tags.PARTY_LIFT} but is not a Model`)
		return
	end

	local zone = instance:FindFirstChild("Zone")
	local exit = instance:FindFirstChild("Exit")
	if not zone or not zone:IsA("BasePart") or not exit or not exit:IsA("BasePart") then
		log:warn(`{instance:GetFullName()} needs BasePart children 'Zone' and 'Exit'`)
		return
	end
	for _, other in lifts do
		if other.name == instance.Name then
			log:warn(`Duplicate lift name '{instance.Name}'; lift names must be unique`)
			return
		end
	end

	local capacity = PartyRules.clampCapacity(instance:GetAttribute("Capacity"), PartyConfig.MAX_PARTY_SIZE)
	local lift: Lift = {
		name = instance.Name,
		model = instance,
		zone = zone,
		exit = exit,
		capacity = capacity,
		maxCapacity = capacity,
		machine = StateMachine.new("Idle", PartyRules.LIFT_TRANSITIONS),
		members = {},
		friendsOnly = false,
		launchAt = nil,
		setupEndsAt = nil,
		timerToken = 0,
	}
	lifts[instance] = lift
	sync(lift)
	log:debug(`Registered {lift.name} (capacity {lift.capacity})`)
end

local function unregisterLift(instance: Instance)
	local lift = lifts[instance :: Model]
	if not lift then
		return
	end
	lifts[instance :: Model] = nil
	clearMembers(lift)
end

local function onPlayerRemoving(player: Player)
	local lift = partyOf[player]
	if lift then
		removeMember(player, lift)
	end
	blockedFrom[player] = nil
	pendingFriendCheck[player] = nil
	departing[player] = nil
end

local function onRequestLeaveParty(player: Player)
	local lift = partyOf[player]
	local state = if lift then lift.machine:getState() else nil
	if not lift or (state ~= "Filling" and state ~= "Creating") then
		return
	end
	removeMember(player, lift)
	moveToExit(player, lift)
end

local function onRequestCreateRoom(player: Player, capacity: number, friendsOnly: boolean)
	local lift = partyOf[player]
	if not lift or lift.members[1] ~= player or lift.machine:getState() ~= "Creating" then
		return
	end
	if not setLiftState(lift, "Filling") then
		return
	end
	lift.capacity = PartyRules.clampCapacity(capacity, lift.maxCapacity)
	lift.friendsOnly = friendsOnly
	lift.setupEndsAt = nil
	scheduleLaunch(lift)
	sync(lift)
	log:debug(`{player.Name} created a room in {lift.name} ({lift.capacity} players, friends only: {friendsOnly})`)
end

local function onRequestStartNow(player: Player)
	local lift = partyOf[player]
	if not lift or lift.members[1] ~= player or lift.machine:getState() ~= "Filling" then
		return
	end
	launch(lift)
end

local function onRequestSetFriendsOnly(player: Player, enabled: boolean)
	local lift = partyOf[player]
	if not lift or lift.members[1] ~= player or lift.machine:getState() ~= "Filling" then
		return
	end
	lift.friendsOnly = enabled
	sync(lift)
end

function PartyService.start()
	NetworkService.onRequest("RequestCreateRoom", onRequestCreateRoom)
	NetworkService.onRequest("RequestStartNow", onRequestStartNow)
	NetworkService.onRequest("RequestLeaveParty", onRequestLeaveParty)
	NetworkService.onRequest("RequestSetFriendsOnly", onRequestSetFriendsOnly)

	CollectionService:GetInstanceAddedSignal(Tags.PARTY_LIFT):Connect(registerLift)
	CollectionService:GetInstanceRemovedSignal(Tags.PARTY_LIFT):Connect(unregisterLift)
	for _, instance in CollectionService:GetTagged(Tags.PARTY_LIFT) do
		registerLift(instance)
	end
	if next(lifts) == nil then
		log:warn(`No valid {Tags.PARTY_LIFT} models found; run tools/scene/build and sync lobby.project.json`)
	end

	Players.PlayerRemoving:Connect(onPlayerRemoving)

	task.spawn(function()
		while true do
			task.wait(PartyConfig.ZONE_POLL_SECONDS)
			local ok, err = xpcall(scan :: () -> ...any, debug.traceback)
			if not ok then
				log:error(`Zone scan failed:\n{err}`)
			end
		end
	end)
end

return PartyService
