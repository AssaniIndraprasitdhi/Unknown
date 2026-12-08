--!strict

type Handler = (...any) -> ...any

local Signal = {}
Signal.__index = Signal

export type Signal = typeof(setmetatable({} :: { _handlers: { Handler } }, Signal))

function Signal.new(): Signal
	return setmetatable({ _handlers = {} }, Signal)
end

function Signal.connect(self: Signal, handler: Handler): () -> ()
	table.insert(self._handlers, handler)
	return function()
		local index = table.find(self._handlers, handler)
		if index then
			table.remove(self._handlers, index)
		end
	end
end

function Signal.fire(self: Signal, ...: any)
	for _, handler in table.clone(self._handlers) do
		local ok, err = xpcall(handler, debug.traceback, ...)
		if not ok then
			warn(`[UNKNOWN][Signal] Handler failed:\n{err}`)
		end
	end
end

return Signal
