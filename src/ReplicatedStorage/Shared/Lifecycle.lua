--!strict

local Logger = require(script.Parent.Logger)

export type BootstrapState = "Starting" | "Ready" | "Failed"

type LifecycleModule = {
	init: ((self: LifecycleModule) -> ())?,
	start: ((self: LifecycleModule) -> ())?,
	[string]: any,
}

type Entry = {
	name: string,
	module: LifecycleModule,
}

local Lifecycle = {}

local function loadModules(log: Logger.Logger, folder: Instance, order: { string }): { Entry }?
	local entries: { Entry } = {}
	local registered: { [string]: boolean } = {}

	for _, name in order do
		if registered[name] then
			log:error(`'{name}' is listed more than once in the load order`)
			return nil
		end
		registered[name] = true

		local moduleScript = folder:FindFirstChild(name)
		if not moduleScript or not moduleScript:IsA("ModuleScript") then
			log:error(`Missing ModuleScript '{name}' in {folder:GetFullName()}`)
			return nil
		end

		local ok, result = pcall(require, moduleScript)
		if not ok then
			log:error(`Failed to load '{name}': {result}`)
			return nil
		end
		if typeof(result) ~= "table" then
			log:error(`'{name}' must return a table, got {typeof(result)}`)
			return nil
		end

		table.insert(entries, { name = name, module = result })
	end

	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") and not registered[child.Name] then
			log:warn(`'{child.Name}' is not in the load order and was not started`)
		end
	end

	return entries
end

local function runPhase(log: Logger.Logger, entries: { Entry }, phase: "init" | "start"): boolean
	for _, entry in entries do
		local callback = entry.module[phase]
		if callback then
			local ok, err = xpcall(callback, debug.traceback, entry.module)
			if not ok then
				log:error(`{entry.name}.{phase} failed:\n{err}`)
				return false
			end
		end
	end
	return true
end

function Lifecycle.run(label: string, folder: Instance, order: { string }): boolean
	local log = Logger.new(`Bootstrap:{label}`)
	local startedAt = os.clock()

	local entries = loadModules(log, folder, order)
	if not entries or not runPhase(log, entries, "init") or not runPhase(log, entries, "start") then
		log:error("Startup failed")
		return false
	end

	log:info(`Ready: {#entries} module(s) in {math.round((os.clock() - startedAt) * 1000)} ms`)
	return true
end

return Lifecycle
