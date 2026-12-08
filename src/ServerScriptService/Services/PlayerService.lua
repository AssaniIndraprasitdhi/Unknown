--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Signal = require(ReplicatedStorage.Shared.Signal)
local StateMachine = require(ReplicatedStorage.Shared.StateMachine)

type PlayerState = GameState.PlayerState

type PlayerRecord = {
	machine: StateMachine.StateMachine,
	connections: { RBXScriptConnection },
}

local HUMANOID_WAIT_SECONDS = 10

local log = Logger.new("PlayerService")
local records: { [Player]: PlayerRecord } = {}

local PlayerService = {}

PlayerService.PlayerAdded = Signal.new()
PlayerService.PlayerRemoved = Signal.new()
PlayerService.StateChanged = Signal.new()

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
		or character:WaitForChild("Humanoid", HUMANOID_WAIT_SECONDS)
	if not humanoid or not humanoid:IsA("Humanoid") then
		log:warn(`{player.Name}: character has no Humanoid`)
		return
	end

	humanoid.Died:Connect(function()
		if player.Character ~= character then
			return
		end
		local state = PlayerService.getState(player)
		if state == "Alive" or state == "Downed" then
			PlayerService.transition(player, "Dead")
		end
	end)
end

local function onPlayerAdded(player: Player)
	if records[player] then
		return
	end

	local record: PlayerRecord = {
		machine = StateMachine.new("Alive", GameState.PLAYER_TRANSITIONS),
		connections = {},
	}
	records[player] = record

	table.insert(
		record.connections,
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
	)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end

	player:SetAttribute(Attributes.PLAYER_STATE, record.machine:getState())
	log:debug(`{player.Name} joined`)
	PlayerService.PlayerAdded:fire(player)
end

local function onPlayerRemoving(player: Player)
	local record = records[player]
	if not record then
		return
	end

	records[player] = nil
	for _, connection in record.connections do
		connection:Disconnect()
	end
	log:debug(`{player.Name} left`)
	PlayerService.PlayerRemoved:fire(player)
end

function PlayerService.init()
	Players.CharacterAutoLoads = false
end

function PlayerService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

function PlayerService.getPlayers(): { Player }
	local players = {}
	for player in records do
		table.insert(players, player)
	end
	return players
end

function PlayerService.getState(player: Player): PlayerState?
	local record = records[player]
	return if record then record.machine:getState() :: PlayerState else nil
end

function PlayerService.transition(player: Player, to: PlayerState): boolean
	local record = records[player]
	if not record then
		return false
	end

	local ok, previous = record.machine:transition(to)
	if not ok then
		log:warn(`Rejected {player.Name} transition {previous} -> {to}`)
		return false
	end

	player:SetAttribute(Attributes.PLAYER_STATE, to)
	log:debug(`{player.Name}: {previous} -> {to}`)
	PlayerService.StateChanged:fire(player, to, previous)
	return true
end

function PlayerService.spawnCharacter(player: Player)
	task.spawn(function()
		if not records[player] then
			return
		end
		local ok, err = pcall(player.LoadCharacterAsync, player)
		if not ok then
			log:warn(`Failed to spawn {player.Name}: {err}`)
		end
	end)
end

return PlayerService
