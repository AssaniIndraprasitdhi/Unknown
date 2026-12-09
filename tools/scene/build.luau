-- Generates the Lobby hall for Rojo and the Blender preview. Run from the repo root:
--   lune run tools/scene/build
-- Outputs build/LobbyHall.rbxm (synced to Workspace.LobbyHall by lobby.project.json) and build/lobby_hall.json.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local LobbyHall = require("./LobbyHall")

if not fs.isDir("build") then
	fs.writeDir("build")
end

local hall = LobbyHall.build()
local description = LobbyHall.describe(hall)
fs.writeFile("build/LobbyHall.rbxm", roblox.serializeModel({ hall }))
fs.writeFile("build/lobby_hall.json", serde.encode("json", description, false))

print(
	`[LobbyHall] build/LobbyHall.rbxm: {#hall:GetDescendants()} instances, {#description.parts} visible parts, {#description.lights} lights, {#LobbyHall.LIFT_NAMES} lifts`
)
