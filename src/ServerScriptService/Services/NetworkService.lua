--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)
local RateLimiter = require(ReplicatedStorage.Shared.RateLimiter)
local RemoteDefinitions = require(ReplicatedStorage.Remotes.RemoteDefinitions)

type Handler = (player: Player, ...any) -> ...any

type Endpoint = {
	definition: RemoteDefinitions.RequestDefinition,
	limiter: RateLimiter.RateLimiter,
	handler: Handler?,
}

local REJECTION_LOG_INTERVAL_SECONDS = 5

local log = Logger.new("NetworkService")
local endpoints: { [string]: Endpoint } = {}
local events: { [string]: RemoteEvent } = {}
local rejectionLogLimiter = RateLimiter.new(1, 1 / REJECTION_LOG_INTERVAL_SECONDS)

local NetworkService = {}

local function reject(player: Player, name: string, reason: string)
	if rejectionLogLimiter:allow(player) then
		log:warn(`Rejected {name} from {player.Name} ({player.UserId}): {reason}`)
	end
end

local function dispatch(name: string, endpoint: Endpoint, player: Player, ...: any)
	if player.Parent ~= Players then
		return
	end
	if not endpoint.limiter:allow(player) then
		reject(player, name, "rate limited")
		return
	end

	local args = table.pack(...)
	local validators = endpoint.definition.args
	if args.n ~= #validators then
		reject(player, name, `expected {#validators} argument(s), got {args.n}`)
		return
	end
	for index, validator in validators do
		if not validator(args[index]) then
			reject(player, name, `invalid argument #{index} ({typeof(args[index])})`)
			return
		end
	end

	local handler = endpoint.handler
	if not handler then
		reject(player, name, "no handler bound")
		return
	end

	local ok, err = xpcall(handler, debug.traceback, player, table.unpack(args, 1, args.n))
	if not ok then
		log:error(`{name} handler failed for {player.Name}:\n{err}`)
	end
end

function NetworkService.init()
	local folder = ReplicatedStorage.Remotes
	for name, definition in RemoteDefinitions.Requests do
		local endpoint: Endpoint = {
			definition = definition,
			limiter = RateLimiter.new(definition.rateLimit.capacity, definition.rateLimit.refillPerSecond),
			handler = nil,
		}
		endpoints[name] = endpoint

		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.OnServerEvent:Connect(function(player, ...)
			dispatch(name, endpoint, player, ...)
		end)
		remote.Parent = folder
	end

	for name in RemoteDefinitions.Events do
		assert(endpoints[name] == nil, `'{name}' is defined as both a request and an event`)
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		events[name] = remote
	end
end

function NetworkService.start()
	Players.PlayerRemoving:Connect(function(player)
		for _, endpoint in endpoints do
			endpoint.limiter:remove(player)
		end
		rejectionLogLimiter:remove(player)
	end)
end

function NetworkService.onRequest(name: string, handler: Handler)
	local endpoint = endpoints[name]
	assert(endpoint, `Unknown request '{name}'`)
	assert(endpoint.handler == nil, `Request '{name}' already has a handler`)
	endpoint.handler = handler
end

function NetworkService.fireClient(name: string, player: Player, ...: any)
	local remote = events[name]
	assert(remote, `Unknown event '{name}'`)
	if player.Parent == Players then
		remote:FireClient(player, ...)
	end
end

return NetworkService
