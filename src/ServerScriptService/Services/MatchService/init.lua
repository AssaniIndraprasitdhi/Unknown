--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local StateMachine = require(ReplicatedStorage.Shared.StateMachine)
local MatchConfig = require(ReplicatedStorage.Config.MatchConfig)
local MatchRules = require(script.MatchRules)
local NetworkService = require(script.Parent.NetworkService)
local PlayerService = require(script.Parent.PlayerService)

type MatchState = GameState.MatchState

local log = Logger.new("MatchService")
local machine = StateMachine.new("Waiting", GameState.MATCH_TRANSITIONS)
local ready: { [Player]: true? } = {}
local phaseToken = 0

local MatchService = {}

MatchService.StateChanged = Signal.new()

local setState: (to: MatchState) -> boolean

local function isLobbyState(state: string): boolean
	return state == "Waiting" or state == "Preparing"
end

local function setReady(player: Player, isReady: boolean)
	ready[player] = if isReady then true else nil
	player:SetAttribute(Attributes.IS_READY, isReady)
end

local function applyStudioAutoReady(player: Player)
	if MatchConfig.STUDIO_AUTO_READY and RunService:IsStudio() then
		setReady(player, true)
	end
end

local function schedulePhaseEnd(seconds: number, nextState: MatchState)
	local token = phaseToken
	ReplicatedStorage:SetAttribute(Attributes.MATCH_PHASE_ENDS_AT, Workspace:GetServerTimeNow() + seconds)
	task.delay(seconds, function()
		if token == phaseToken then
			setState(nextState)
		end
	end)
end

local function evaluateReadiness()
	local state = machine:getState()
	if not isLobbyState(state) then
		return
	end

	local players = PlayerService.getPlayers()
	local readyCount = 0
	for _, player in players do
		if ready[player] then
			readyCount += 1
		end
	end

	local canStart = MatchRules.canStart(#players, readyCount, MatchConfig.MIN_PLAYERS)
	if state == "Waiting" and canStart then
		setState("Preparing")
	elseif state == "Preparing" and not canStart then
		setState("Waiting")
	end
end

local function evaluateOutcome()
	local state = machine:getState()
	if state ~= "InProgress" and state ~= "Extraction" then
		return
	end

	local playerStates = {}
	for _, player in PlayerService.getPlayers() do
		local playerState = PlayerService.getState(player)
		if playerState then
			table.insert(playerStates, playerState)
		end
	end

	local outcome = MatchRules.resolveOutcome(playerStates)
	if outcome then
		setState(outcome :: MatchState)
	end
end

local function resetPlayers()
	for _, player in PlayerService.getPlayers() do
		if PlayerService.getState(player) ~= "Alive" then
			PlayerService.transition(player, "Alive")
		end
		setReady(player, false)
		applyStudioAutoReady(player)
		PlayerService.spawnCharacter(player)
	end
end

local function onEnter(state: MatchState, previous: MatchState)
	if state == "Waiting" then
		if previous == "Completed" or previous == "Failed" then
			resetPlayers()
		end
		evaluateReadiness()
	elseif state == "Preparing" then
		schedulePhaseEnd(MatchConfig.PREPARING_SECONDS, "InProgress")
	elseif state == "InProgress" then
		for _, player in PlayerService.getPlayers() do
			setReady(player, false)
		end
		evaluateOutcome()
	elseif state == "Completed" or state == "Failed" then
		schedulePhaseEnd(MatchConfig.RESULTS_SECONDS, "Waiting")
	end
end

function setState(to: MatchState): boolean
	local ok, previous = machine:transition(to)
	if not ok then
		log:warn(`Rejected transition {previous} -> {to}`)
		return false
	end

	phaseToken += 1
	ReplicatedStorage:SetAttribute(Attributes.MATCH_STATE, to)
	ReplicatedStorage:SetAttribute(Attributes.MATCH_PHASE_ENDS_AT, nil)
	log:info(`{previous} -> {to}`)
	MatchService.StateChanged:fire(to, previous)
	onEnter(to, previous :: MatchState)
	return true
end

local function onPlayerAdded(player: Player)
	if isLobbyState(machine:getState()) then
		setReady(player, false)
		applyStudioAutoReady(player)
		PlayerService.spawnCharacter(player)
		evaluateReadiness()
	else
		PlayerService.transition(player, "Spectating")
	end
end

local function onPlayerRemoved(player: Player)
	ready[player] = nil
	evaluateReadiness()
	evaluateOutcome()
end

local function onPlayerStateChanged(player: Player, to: string)
	if to == "Dead" and isLobbyState(machine:getState()) then
		task.delay(MatchConfig.LOBBY_RESPAWN_SECONDS, function()
			if PlayerService.getState(player) == "Dead" and isLobbyState(machine:getState()) then
				PlayerService.transition(player, "Alive")
				PlayerService.spawnCharacter(player)
			end
		end)
	end
	evaluateOutcome()
end

local function onRequestSetReady(player: Player, isReady: boolean)
	local state = machine:getState()
	if not isLobbyState(state) then
		log:debug(`{player.Name} ready request ignored during {state}`)
		return
	end
	if PlayerService.getState(player) == nil then
		return
	end
	setReady(player, isReady)
	evaluateReadiness()
end

function MatchService.init()
	ReplicatedStorage:SetAttribute(Attributes.MATCH_STATE, machine:getState())
end

function MatchService.start()
	NetworkService.onRequest("RequestSetReady", onRequestSetReady)
	PlayerService.PlayerAdded:connect(onPlayerAdded)
	PlayerService.PlayerRemoved:connect(onPlayerRemoved)
	PlayerService.StateChanged:connect(onPlayerStateChanged)
	for _, player in PlayerService.getPlayers() do
		onPlayerAdded(player)
	end
end

function MatchService.getState(): MatchState
	return machine:getState() :: MatchState
end

function MatchService.requestTransition(to: MatchState): boolean
	return setState(to)
end

return MatchService
