--!strict

local RunService = game:GetService("RunService")

local DEBUG_ENABLED = RunService:IsStudio()

local Logger = {}
Logger.__index = Logger

export type Logger = typeof(setmetatable({} :: { _prefix: string }, Logger))

function Logger.new(system: string): Logger
	return setmetatable({ _prefix = `[UNKNOWN][{system}]` }, Logger)
end

function Logger.info(self: Logger, message: string)
	print(`{self._prefix} {message}`)
end

function Logger.warn(self: Logger, message: string)
	warn(`{self._prefix} {message}`)
end

function Logger.error(self: Logger, message: string)
	task.spawn(error, `{self._prefix} {message}`, 0)
end

function Logger.debug(self: Logger, message: string)
	if DEBUG_ENABLED then
		print(`{self._prefix}[debug] {message}`)
	end
end

return Logger
