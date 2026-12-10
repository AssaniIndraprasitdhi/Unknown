-- UNKNOWN Lobby hall (L-06): the facility intake hall with five party lifts.
-- Built by tools/scene/build.luau; Rojo syncs the result to Workspace.LobbyHall.
-- Studs. Floor top is Y = 0. Players spawn at -Z facing the lifts (+Z); seen from the spawn, +X is on the left.

local roblox = require("@lune/roblox")

local Kit = require("./Kit")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum

local LobbyHall = {}

LobbyHall.LIFT_NAMES = { "Lift A", "Lift B", "Lift C", "Lift D", "Lift E" }
LobbyHall.LIFT_X = { 48, 24, 0, -24, -48 }
LobbyHall.LIFT_Z = 50
LobbyHall.CAPACITY = 4
LobbyHall.SPAWN = Vector3.new(0, 0.1, -13)

local HALF_WIDTH = 64
local SOUTH_Z = -22
local NORTH_Z = 62
local WALL_FACE_Z = 44
local CEILING_Y = 28
local STRIP_Y = 21
local CONSOLE_Z = 10
local TILE = 4

local LIFT_FLOOR = 0.6
local CAR = 10
local CAR_HEIGHT = 10
local BAY = 12
local BAY_HEIGHT = 11
local SIGN = Vector3.new(9, 3.6, 0.3)
local SIGN_Y = BAY_HEIGHT + 1.2 + SIGN.Y / 2
-- Matches DISPLAY_SIZE in LiftDisplayController: the counter fills the top half of the sign.
local COUNTER_SIZE = { 6, 1.8, 0.2 }

local DOOR_HALF = 10
local DOOR_HEIGHT = 13

local rgb = Color3.fromRGB
local M = Enum.Material

-- Dark minimal facility: near-black surfaces, white ceiling lines, amber neon on the walls and lifts.
local STYLE = {
	Grout = { M.SmoothPlastic, rgb(12, 12, 14) },
	Wall = { M.SmoothPlastic, rgb(72, 68, 64) },
	Panel = { M.SmoothPlastic, rgb(42, 43, 48) },
	Ceiling = { M.SmoothPlastic, rgb(16, 16, 18) },
	Steel = { M.SmoothPlastic, rgb(60, 62, 67) },
	Plate = { M.DiamondPlate, rgb(46, 48, 52) },
	Graphite = { M.SmoothPlastic, rgb(20, 21, 24) },
	Screen = { M.SmoothPlastic, rgb(10, 10, 12) },
	Foliage = { M.Grass, rgb(70, 104, 62) },
	Accent = { M.Neon, rgb(255, 110, 20) },
	Light = { M.Neon, rgb(255, 240, 226) },
	LampGlow = { M.Neon, rgb(255, 186, 120) },
}

local TEXT = {
	Title = rgb(246, 242, 236),
	Accent = rgb(255, 170, 60),
	Alarm = rgb(255, 92, 72),
	Dim = rgb(150, 150, 156),
	Silver = rgb(205, 208, 214),
	Bronze = rgb(214, 136, 80),
}

local LIGHT = {
	Ceiling = rgb(255, 240, 224),
	Accent = rgb(255, 140, 50),
	Lamp = rgb(255, 196, 140),
}

local PANEL_FILL = rgb(14, 14, 16)

local HEADING = Enum.Font.GothamBold
local BODY = Enum.Font.GothamMedium
local MONO = Enum.Font.RobotoMono
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right

local block, part = Kit.block, Kit.part

local function bench(parent, position, yaw)
	local cf = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
	part(parent, "BenchSeat", STYLE.Steel, Vector3.new(8, 0.5, 2.2), cf * CFrame.new(0, 1.9, 0))
	for _, x in { -3.2, 3.2 } do
		part(parent, "BenchLeg", STYLE.Graphite, Vector3.new(0.5, 1.65, 1.8), cf * CFrame.new(x, 0.83, 0))
	end
end

local function lamp(parent, position)
	block(parent, "LampBase", STYLE.Graphite, Vector3.new(1.4, 0.4, 1.4), position + Vector3.new(0, 0.2, 0))
	Kit.column(parent, "LampPost", STYLE.Graphite, 6.6, 0.4, position + Vector3.new(0, 3.5, 0))
	block(parent, "LampCap", STYLE.Graphite, Vector3.new(1.4, 0.3, 1.4), position + Vector3.new(0, 7.95, 0))
	local glass =
		block(parent, "LampGlass", STYLE.LampGlow, Vector3.new(0.8, 1, 0.8), position + Vector3.new(0, 7.3, 0))
	Kit.light(glass, "PointLight", { Color = LIGHT.Lamp, Range = 14, Brightness = 1.2, Shadows = false })
end

local function planter(parent, position)
	block(parent, "Planter", STYLE.Panel, Vector3.new(3, 2.4, 3), position + Vector3.new(0, 1.2, 0))
	block(parent, "PlanterRim", STYLE.Graphite, Vector3.new(3.2, 0.2, 3.2), position + Vector3.new(0, 2.5, 0))
	for _, b in { { 0, 3.9, 0, 3.2 }, { -0.8, 3.4, 0.5, 2.3 }, { 0.8, 3.6, -0.5, 2.5 }, { 0.1, 5, 0.2, 2 } } do
		Kit.ball(parent, "Foliage", STYLE.Foliage, b[4], position + Vector3.new(b[1], b[2], b[3]))
	end
end

-- Dark display panel with an amber border inside a SurfaceGui (box in face fractions).
local function framedPanel(gui, box, corner)
	return Kit.panel(gui, box, { fill = PANEL_FILL, stroke = TEXT.Accent, thickness = 3, corner = corner })
end

-- Standing screen turned by yaw; its Front face carries the SurfaceGui. Returns the screen part.
local function standingScreen(parent, position, yaw, size)
	local cf = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
	local frame = Vector3.new(size.X + 0.6, size.Y + 0.6, 0.5)
	part(parent, "ScreenFrame", STYLE.Graphite, frame, cf * CFrame.new(0, 0, 0.4))
	local glow = Vector3.new(size.X, 0.15, 0.15)
	part(parent, "ScreenGlow", STYLE.Accent, glow, cf * CFrame.new(0, -size.Y / 2 - 0.45, 0.1))
	local legHeight = position.Y - size.Y / 2 - 0.3
	for _, x in { -size.X / 2 + 2, size.X / 2 - 2 } do
		local leg = cf * CFrame.new(x, -position.Y + legHeight / 2, 0.4)
		part(parent, "ScreenLeg", STYLE.Graphite, Vector3.new(0.5, legHeight, 0.5), leg)
	end
	return part(parent, "Screen", STYLE.Screen, Vector3.new(size.X, size.Y, 0.3), cf)
end

local function buildFloor(m)
	local depth = NORTH_Z - SOUTH_Z
	local midZ = (NORTH_Z + SOUTH_Z) / 2
	block(m, "Floor", STYLE.Grout, Vector3.new(HALF_WIDTH * 2, 1, depth), Vector3.new(0, -0.54, midZ))
	for ix = 0, HALF_WIDTH * 2 / TILE - 1 do
		for iz = 0, depth / TILE - 1 do
			local shade = 36 + (ix * 7 + iz * 13) % 4 * 2
			local style = { M.SmoothPlastic, rgb(shade, shade, shade + 3) }
			local position = Vector3.new(-HALF_WIDTH + TILE * (ix + 0.5), -0.05, SOUTH_Z + TILE * (iz + 0.5))
			block(m, "Tile", style, Vector3.new(TILE - 0.1, 0.1, TILE - 0.1), position)
		end
	end
end

-- Ceiling panels over the open hall; the lintel hides the ceiling above the lift bays. The ceiling gets only
-- Ambient light, so a mid-grey albedo reads as dark grey with black seams.
local function buildCeiling(m)
	local rows = math.ceil((WALL_FACE_Z - SOUTH_Z) / TILE)
	for ix = 0, HALF_WIDTH * 2 / TILE - 1 do
		for iz = 0, rows - 1 do
			local shade = 104 + (ix * 7 + iz * 13) % 4 * 4
			local style = { M.SmoothPlastic, rgb(shade, shade, shade + 4) }
			local x, z = -HALF_WIDTH + TILE * (ix + 0.5), SOUTH_Z + TILE * (iz + 0.5)
			block(
				m,
				"CeilingPanel",
				style,
				Vector3.new(TILE - 0.1, 0.1, TILE - 0.1),
				Vector3.new(x, CEILING_Y - 0.05, z)
			)
		end
	end
end

-- Wall pieces between the lift openings and at both ends: { centre x, width }.
local function bayPillars()
	local edges = { HALF_WIDTH }
	for _, x in LobbyHall.LIFT_X do
		table.insert(edges, x + BAY / 2)
		table.insert(edges, x - BAY / 2)
	end
	table.insert(edges, -HALF_WIDTH)
	local pillars = {}
	for i = 1, #edges, 2 do
		table.insert(pillars, { (edges[i] + edges[i + 1]) / 2, edges[i] - edges[i + 1] })
	end
	return pillars
end

local function buildShell(m)
	local depth = NORTH_Z - SOUTH_Z
	local midZ = (NORTH_Z + SOUTH_Z) / 2
	local height = CEILING_Y + 2
	local span = HALF_WIDTH * 2 + 4
	block(m, "Ceiling", STYLE.Ceiling, Vector3.new(span, 1, depth + 4), Vector3.new(0, CEILING_Y + 0.5, midZ))
	block(m, "SouthWall", STYLE.Wall, Vector3.new(span, height, 2), Vector3.new(0, CEILING_Y / 2, SOUTH_Z - 1))
	block(m, "NorthWall", STYLE.Wall, Vector3.new(span, height, 2), Vector3.new(0, CEILING_Y / 2, NORTH_Z + 1))
	for _, side in { -1, 1 } do
		local x = side * (HALF_WIDTH + 1)
		block(m, "SideWall", STYLE.Wall, Vector3.new(2, height, depth + 4), Vector3.new(x, CEILING_Y / 2, midZ))
	end

	local bayDepth = NORTH_Z - WALL_FACE_Z
	local bayZ = (NORTH_Z + WALL_FACE_Z) / 2
	local lintel = Vector3.new(HALF_WIDTH * 2, CEILING_Y - BAY_HEIGHT, bayDepth)
	block(m, "Lintel", STYLE.Wall, lintel, Vector3.new(0, (CEILING_Y + BAY_HEIGHT) / 2, bayZ))
	for _, pillar in bayPillars() do
		local size = Vector3.new(pillar[2], BAY_HEIGHT, bayDepth)
		block(m, "BayPillar", STYLE.Wall, size, Vector3.new(pillar[1], BAY_HEIGHT / 2, bayZ))
	end

	-- Recessed rectangular light panels in rows across the hall, each two ceiling tiles wide in a dark bezel.
	for _, z in { -12, 0, 12, 24, 36 } do
		for _, x in { -36, -12, 12, 36 } do
			block(m, "LightBezel", STYLE.Graphite, Vector3.new(8.8, 0.12, 2.4), Vector3.new(x, CEILING_Y - 0.16, z))
			local panel =
				block(m, "LightPanel", STYLE.Light, Vector3.new(8, 0.06, 1.6), Vector3.new(x, CEILING_Y - 0.24, z))
			Kit.light(panel, "SurfaceLight", {
				Face = Enum.NormalId.Bottom,
				Color = LIGHT.Ceiling,
				Brightness = 1.1,
				Range = 36,
				Angle = 120,
				Shadows = math.abs(x) == 12 and (z == 0 or z == 12),
			})
		end
	end

	local headerPosition = Vector3.new(0, SIGN_Y + SIGN.Y / 2 + 1.9, WALL_FACE_Z - 0.1)
	local header = block(m, "LiftHeader", STYLE.Screen, Vector3.new(26, 2.2, 0.2), headerPosition)
	local gui = Kit.surface(header, Enum.NormalId.Front)
	Kit.label(gui, "///     DESCENT LIFTS     ///", TEXT.Title, { 0, 0.04, 1, 0.56 }, HEADING)
	Kit.panel(gui, { 0.3, 0.68, 0.4, 0.04 }, { fill = TEXT.Accent })
	Kit.label(gui, "STEP IN TO FORM A PARTY", TEXT.Dim, { 0, 0.78, 1, 0.18 }, BODY)

	local width = HALF_WIDTH * 2
	block(m, "LightBox", STYLE.Graphite, Vector3.new(width, 1, 0.5), Vector3.new(0, STRIP_Y, WALL_FACE_Z - 0.25))
	block(
		m,
		"WallStrip",
		STYLE.Accent,
		Vector3.new(width - 1.2, 0.35, 0.12),
		Vector3.new(0, STRIP_Y, WALL_FACE_Z - 0.56)
	)
end

local function buildSideWall(m, side)
	local inner = side * HALF_WIDTH
	local intoRoom = if side > 0 then Enum.NormalId.Left else Enum.NormalId.Right
	local length = WALL_FACE_Z - SOUTH_Z
	local midZ = (WALL_FACE_Z + SOUTH_Z) / 2

	block(m, "Baseboard", STYLE.Graphite, Vector3.new(0.3, 0.8, length), Vector3.new(inner - side * 0.15, 0.4, midZ))
	block(m, "FloorGlow", STYLE.Accent, Vector3.new(0.12, 0.15, length), Vector3.new(inner - side * 0.15, 0.875, midZ))
	block(m, "LightBox", STYLE.Graphite, Vector3.new(0.5, 1, length), Vector3.new(inner - side * 0.25, STRIP_Y, midZ))
	local segments = 3
	local span = length / segments
	for i = 0, segments - 1 do
		local position = Vector3.new(inner - side * 0.56, STRIP_Y, SOUTH_Z + span * (i + 0.5))
		local strip = block(m, "WallStrip", STYLE.Accent, Vector3.new(0.12, 0.35, span), position)
		Kit.light(strip, "SurfaceLight", {
			Face = intoRoom,
			Color = LIGHT.Accent,
			Brightness = 1.2,
			Range = 16,
			Angle = 150,
			Shadows = false,
		})
	end
end

-- Amber strip and baseboard either side of the intake door, meeting the side-wall strips at the corners.
local function buildSouthWall(m)
	local from, to = DOOR_HALF + 1.6, HALF_WIDTH
	for _, side in { -1, 1 } do
		local function run(name, style, inset, height, thickness, y, offset)
			local length = to - from - inset
			local position = Vector3.new(side * (from + length / 2), y, SOUTH_Z + offset)
			block(m, name, style, Vector3.new(length, height, thickness), position)
		end
		run("Baseboard", STYLE.Graphite, 0, 0.8, 0.3, 0.4, 0.15)
		run("FloorGlow", STYLE.Accent, 0, 0.15, 0.12, 0.875, 0.15)
		run("LightBox", STYLE.Graphite, 0.5, 1, 0.5, STRIP_Y, 0.25)
		run("WallStrip", STYLE.Accent, 0.6, 0.35, 0.12, STRIP_Y, 0.56)
	end
end

local function buildLift(root, index)
	local name, x, z = LobbyHall.LIFT_NAMES[index], LobbyHall.LIFT_X[index], LobbyHall.LIFT_Z
	local lift = Instance.new("Model")
	lift.Name = name

	local half = CAR / 2
	local post = half - 0.4
	local wallHeight = CAR_HEIGHT - 0.8
	local wallY = LIFT_FLOOR + 0.2 + wallHeight / 2

	block(lift, "ShaftGap", STYLE.Grout, Vector3.new(CAR + 1, 0.05, CAR + 1), Vector3.new(x, 0.03, z))
	block(lift, "Platform", STYLE.Plate, Vector3.new(CAR, LIFT_FLOOR, CAR), Vector3.new(x, LIFT_FLOOR / 2, z))
	local glowSize = Vector3.new(CAR - 2, 0.04, CAR - 2)
	local glow = block(lift, "FloorGlow", STYLE.Accent, glowSize, Vector3.new(x, LIFT_FLOOR + 0.02, z))
	glow.Transparency = 0.72
	for _, dx in { -post, post } do
		for _, dz in { -post, post } do
			local position = Vector3.new(x + dx, LIFT_FLOOR + CAR_HEIGHT / 2, z + dz)
			block(lift, "Post", STYLE.Graphite, Vector3.new(0.8, CAR_HEIGHT, 0.8), position)
		end
	end
	local beamY = LIFT_FLOOR + CAR_HEIGHT + 0.4
	for _, dz in { -post, post } do
		block(lift, "Beam", STYLE.Graphite, Vector3.new(CAR, 0.8, 0.8), Vector3.new(x, beamY, z + dz))
	end
	for _, dx in { -post, post } do
		block(lift, "Beam", STYLE.Graphite, Vector3.new(0.8, 0.8, CAR), Vector3.new(x + dx, beamY, z))
		block(lift, "SidePanel", STYLE.Panel, Vector3.new(0.3, wallHeight, CAR - 1.6), Vector3.new(x + dx, wallY, z))
	end
	block(
		lift,
		"BackPanel",
		STYLE.Panel,
		Vector3.new(CAR - 0.8, wallHeight, 0.3),
		Vector3.new(x, wallY, z + half - 0.1)
	)
	for _, dx in { -0.22 * CAR, 0.22 * CAR } do
		local position = Vector3.new(x + dx, wallY, z + half - 0.3)
		block(lift, "BackStrip", STYLE.Accent, Vector3.new(0.3, wallHeight - 2.2, 0.1), position)
	end
	local kickY = LIFT_FLOOR + 0.1
	block(lift, "KickPlate", STYLE.Accent, Vector3.new(CAR - 1.6, 0.2, 0.2), Vector3.new(x, kickY, z + post))
	for _, dx in { -(half - 0.65), half - 0.65 } do
		block(lift, "KickPlate", STYLE.Accent, Vector3.new(0.2, 0.2, CAR - 1.6), Vector3.new(x + dx, kickY, z))
	end
	local lightY = LIFT_FLOOR + CAR_HEIGHT - 0.2
	block(lift, "CarLight", STYLE.Light, Vector3.new(0.55 * CAR, 0.3, 1.2), Vector3.new(x, lightY, z))
	local glowPosition = Vector3.new(x, LIFT_FLOOR + 0.6 * CAR_HEIGHT, z - 1)
	local carGlow = Kit.invisible(lift, "CarGlow", Vector3.new(0.4, 0.4, 0.4), glowPosition)
	Kit.light(carGlow, "PointLight", { Color = LIGHT.Accent, Range = CAR + 2, Brightness = 2, Shadows = false })

	local face = WALL_FACE_Z - 0.2
	local edge = BAY / 2 - 0.3
	local frameHeight, trimHeight = BAY_HEIGHT - 0.3, BAY_HEIGHT - 0.6
	for _, dx in { -edge, edge } do
		local framePosition = Vector3.new(x + dx, frameHeight / 2, face)
		block(lift, "BayFrame", STYLE.Graphite, Vector3.new(0.6, frameHeight, 0.4), framePosition)
		local trimPosition = Vector3.new(x + dx, trimHeight / 2, face - 0.25)
		block(lift, "BayTrim", STYLE.Accent, Vector3.new(0.2, trimHeight, 0.1), trimPosition)
	end
	block(lift, "BayFrame", STYLE.Graphite, Vector3.new(BAY, 0.6, 0.4), Vector3.new(x, frameHeight, face))
	block(lift, "BayTrim", STYLE.Accent, Vector3.new(BAY - 0.4, 0.2, 0.1), Vector3.new(x, frameHeight, face - 0.25))
	local threshold = Vector3.new(x, 0.03, WALL_FACE_Z + 0.4)
	block(lift, "Threshold", STYLE.Accent, Vector3.new(BAY - 0.6, 0.06, 0.3), threshold)
	-- Amber light pooling on the hall floor in front of the opening.
	local pad = block(lift, "BayPad", STYLE.Accent, Vector3.new(BAY, 0.03, 7), Vector3.new(x, 0.02, WALL_FACE_Z - 3.6))
	pad.Transparency = 0.5
	local bayGlow = Kit.invisible(lift, "BayGlow", Vector3.new(0.4, 0.4, 0.4), Vector3.new(x, 2.5, WALL_FACE_Z - 2))
	Kit.light(bayGlow, "PointLight", { Color = LIGHT.Accent, Range = 16, Brightness = 3, Shadows = false })

	-- The top half stays empty for the client counter (Counter part); the name sits below it.
	local panel = block(lift, "SignPanel", STYLE.Screen, SIGN, Vector3.new(x, SIGN_Y, face))
	local gui = Kit.surface(panel, Enum.NormalId.Front)
	framedPanel(gui, { 0.01, 0.02, 0.98, 0.96 }, 14)
	Kit.panel(gui, { 0.42, 0.55, 0.16, 0.015 }, { fill = TEXT.Accent })
	Kit.label(gui, string.upper(name), TEXT.Title, { 0.05, 0.62, 0.9, 0.26 }, HEADING)

	local counterY = SIGN_Y + SIGN.Y / 4
	Kit.invisible(lift, "Counter", Vector3.new(1, 1, 1), Vector3.new(x, counterY, WALL_FACE_Z - 0.8))
	Kit.invisible(lift, "Zone", Vector3.new(CAR - 2, 10, CAR - 2), Vector3.new(x, LIFT_FLOOR + 5, z))
	Kit.invisible(lift, "Exit", Vector3.new(4, 1, 4), Vector3.new(x, 0.5, WALL_FACE_Z - 14))
	lift:SetAttribute("Capacity", LobbyHall.CAPACITY)
	lift:AddTag("PartyLift")
	lift.Parent = root
end

local function buildConsole(root)
	local m = Kit.model(root, "BriefingConsole")
	local cx, cz = 0, CONSOLE_Z
	local top = 3
	Kit.column(m, "DaisGlow", STYLE.Accent, 0.06, 16.6, Vector3.new(cx, 0.03, cz))
	Kit.column(m, "Dais", STYLE.Graphite, 0.4, 16, Vector3.new(cx, 0.2, cz))
	Kit.column(m, "Pedestal", STYLE.Panel, top - 0.8, 3, Vector3.new(cx, (top + 0.4) / 2 - 0.2, cz))
	Kit.column(m, "Table", STYLE.Graphite, 0.4, 9, Vector3.new(cx, top - 0.2, cz))
	local disk = Kit.column(m, "HoloDisk", STYLE.Accent, 0.06, 7.5, Vector3.new(cx, top + 0.03, cz))
	disk.Transparency = 0.8

	local radio = Kit.model(m, "Radio")
	block(radio, "Body", STYLE.Steel, Vector3.new(1.8, 1.1, 1.2), Vector3.new(cx + 2.6, top + 0.55, cz + 1))
	block(radio, "Face", STYLE.Screen, Vector3.new(1.6, 0.8, 0.1), Vector3.new(cx + 2.6, top + 0.6, cz + 0.36))
	block(radio, "Indicator", STYLE.Accent, Vector3.new(0.12, 0.12, 0.05), Vector3.new(cx + 3.2, top + 0.9, cz + 0.3))
	local antenna = CFrame.new(cx + 3.3, top + 2.6, cz + 1.2) * CFrame.Angles(0, 0, math.rad(80))
	part(radio, "Antenna", STYLE.Steel, Vector3.new(3.2, 0.06, 0.06), antenna, Enum.PartType.Cylinder)
	radio:AddTag("SignalSource")

	bench(m, Vector3.new(-15, 0, cz), 90)
	bench(m, Vector3.new(15, 0, cz), 90)
	for _, x in { -13, 13 } do
		for _, z in { cz - 12, cz + 12 } do
			lamp(m, Vector3.new(x, 0, z))
		end
	end
end

local function buildArchive(root)
	local m = Kit.model(root, "EvidenceArchive")
	local position = Vector3.new(-(HALF_WIDTH - 4.5), 8, 24)
	local screen = standingScreen(m, position, -70, Vector3.new(14, 8, 0))
	local gui = Kit.surface(screen, Enum.NormalId.Front)
	framedPanel(gui, { 0.01, 0.02, 0.98, 0.96 }, 14)
	Kit.label(gui, "EVIDENCE ARCHIVE", TEXT.Title, { 0.05, 0.06, 0.9, 0.13 }, HEADING)
	Kit.label(gui, "RECOVERED FILES   0 / 12", TEXT.Dim, { 0.05, 0.21, 0.9, 0.07 }, MONO)
	for row = 0, 1 do
		for column = 0, 5 do
			local box = { 0.06 + column * 0.148, 0.33 + row * 0.27, 0.12, 0.22 }
			Kit.panel(gui, box, { fill = rgb(28, 25, 22), corner = 8 })
			Kit.label(gui, "?", rgb(120, 98, 72), { box[1], box[2] + 0.05, box[3], 0.12 }, HEADING)
		end
	end
	Kit.label(
		gui,
		"ACCESS RESTRICTED  ·  COMPLETE A MISSION TO FILE EVIDENCE",
		TEXT.Alarm,
		{ 0.05, 0.88, 0.9, 0.06 },
		MONO
	)
end

local function buildLeaderboard(root)
	local m = Kit.model(root, "Leaderboard")
	local position = Vector3.new(HALF_WIDTH - 4.5, 8, 16)
	local screen = standingScreen(m, position, 70, Vector3.new(15, 8.5, 0))
	local gui = Kit.surface(screen, Enum.NormalId.Front)
	framedPanel(gui, { 0.01, 0.02, 0.98, 0.96 }, 14)
	Kit.label(gui, "TOP OPERATIVES", TEXT.Accent, { 0.05, 0.05, 0.9, 0.11 }, HEADING)
	Kit.panel(gui, { 0.42, 0.175, 0.16, 0.008 }, { fill = TEXT.Accent })
	Kit.label(gui, "#", TEXT.Dim, { 0.06, 0.21, 0.06, 0.05 }, MONO)
	Kit.label(gui, "CALLSIGN", TEXT.Dim, { 0.16, 0.21, 0.5, 0.05 }, MONO, LEFT)
	Kit.label(gui, "ESCAPES", TEXT.Dim, { 0.7, 0.21, 0.24, 0.05 }, MONO, RIGHT)
	local rankColor = { TEXT.Accent, TEXT.Silver, TEXT.Bronze }
	for i = 1, 8 do
		local y = 0.28 + (i - 1) * 0.075
		if i % 2 == 1 then
			Kit.panel(gui, { 0.04, y, 0.92, 0.066 }, { fill = rgb(30, 25, 20), corner = 8 })
		end
		Kit.label(gui, tostring(i), rankColor[i] or TEXT.Dim, { 0.06, y + 0.012, 0.06, 0.044 }, HEADING)
		Kit.label(gui, "— — —", TEXT.Dim, { 0.16, y + 0.012, 0.5, 0.044 }, MONO, LEFT)
		Kit.label(gui, "—", TEXT.Dim, { 0.7, y + 0.012, 0.24, 0.044 }, MONO, RIGHT)
	end
	Kit.label(gui, "AWAITING DATA LINK", TEXT.Accent, { 0.05, 0.9, 0.9, 0.055 }, MONO)
end

-- Supply desk against the right-hand wall by the spawn; the wall screen above it faces the room (+X).
local function buildRequisitions(root)
	local m = Kit.model(root, "Requisitions")
	local wall, mid = -HALF_WIDTH, SOUTH_Z + 10
	block(m, "Desk", STYLE.Panel, Vector3.new(3, 2.8, 10), Vector3.new(wall + 5, 1.4, mid))
	block(m, "DeskTop", STYLE.Graphite, Vector3.new(3.4, 0.3, 10.4), Vector3.new(wall + 5, 2.95, mid))
	block(m, "DeskGlow", STYLE.Accent, Vector3.new(0.1, 0.15, 10), Vector3.new(wall + 6.55, 2.5, mid))
	local plate = block(m, "SignPanel", STYLE.Screen, Vector3.new(0.3, 3, 10), Vector3.new(wall + 0.15, 7, mid))
	local gui = Kit.surface(plate, Enum.NormalId.Right)
	framedPanel(gui, { 0.01, 0.03, 0.98, 0.94 }, 12)
	Kit.label(gui, "REQUISITIONS", TEXT.Title, { 0.05, 0.14, 0.9, 0.36 }, HEADING)
	Kit.panel(gui, { 0.44, 0.56, 0.12, 0.02 }, { fill = TEXT.Accent })
	Kit.label(gui, "SUPPLY OFFICER  ·  OFF DUTY", TEXT.Dim, { 0.05, 0.64, 0.9, 0.18 }, BODY)
end

local function buildIntake(root)
	local m = Kit.model(root, "Intake")
	local face = SOUTH_Z + 0.3
	local doorZ = SOUTH_Z + 0.4
	local doorY = DOOR_HEIGHT / 2
	for _, dx in { -(DOOR_HALF + 0.6), DOOR_HALF + 0.6 } do
		block(m, "DoorFrame", STYLE.Graphite, Vector3.new(1.2, DOOR_HEIGHT, 0.6), Vector3.new(dx, doorY, face))
	end
	local header = Vector3.new(DOOR_HALF * 2 + 2.4, 1.2, 0.6)
	block(m, "DoorHeader", STYLE.Graphite, header, Vector3.new(0, DOOR_HEIGHT + 0.6, face))
	for _, dx in { -DOOR_HALF / 2, DOOR_HALF / 2 } do
		block(
			m,
			"BlastDoor",
			STYLE.Steel,
			Vector3.new(DOOR_HALF - 0.1, DOOR_HEIGHT, 0.8),
			Vector3.new(dx, doorY, doorZ)
		)
	end
	block(m, "DoorSeam", STYLE.Graphite, Vector3.new(0.2, DOOR_HEIGHT, 0.9), Vector3.new(0, doorY, doorZ))
	block(m, "DoorBand", STYLE.Accent, Vector3.new(DOOR_HALF * 2 - 0.2, 0.2, 0.85), Vector3.new(0, 3, doorZ))
	local signPosition = Vector3.new(0, DOOR_HEIGHT + 3.6, SOUTH_Z + 0.15)
	local plate = block(m, "DoorSign", STYLE.Screen, Vector3.new(16, 2.2, 0.3), signPosition)
	Kit.label(
		Kit.surface(plate, Enum.NormalId.Back),
		"SURFACE ACCESS  ·  SEALED",
		TEXT.Alarm,
		{ 0.04, 0.15, 0.92, 0.7 },
		MONO
	)

	local location = Instance.new("SpawnLocation")
	location.Name = "HallSpawn"
	location.Anchored = true
	location.Neutral = true
	location.Duration = 0
	location.Transparency = 1
	location.CanCollide = false
	location.CanQuery = false
	location.CastShadow = false
	location.Size = Vector3.new(10, 0.2, 10)
	location.CFrame = CFrame.new(LobbyHall.SPAWN) * CFrame.Angles(0, math.pi, 0)
	location.Parent = m

	planter(m, Vector3.new(-(HALF_WIDTH - 6), 0, WALL_FACE_Z - 6))
	planter(m, Vector3.new(HALF_WIDTH - 6, 0, WALL_FACE_Z - 6))
end

function LobbyHall.build()
	local root = Instance.new("Model")
	root.Name = "LobbyHall"
	local architecture = Kit.model(root, "Architecture")
	buildFloor(architecture)
	buildCeiling(architecture)
	buildShell(architecture)
	buildSideWall(architecture, 1)
	buildSideWall(architecture, -1)
	buildSouthWall(architecture)
	local lifts = Kit.model(root, "Lifts")
	for index in LobbyHall.LIFT_NAMES do
		buildLift(lifts, index)
	end
	buildConsole(root)
	buildArchive(root)
	buildLeaderboard(root)
	buildRequisitions(root)
	buildIntake(root)
	return root
end

-- Matches the BillboardGui LiftDisplayController draws at each lift's Counter part.
local function counterText(counter, text, color, top, height)
	return {
		text = text,
		color = { color.R, color.G, color.B },
		align = "Center",
		face = "Front",
		position = { 0, top },
		extent = { 1, height },
		size = COUNTER_SIZE,
		cframe = { counter.CFrame:GetComponents() },
	}
end

-- Flat description for tools/blender/lobby_preview.py, with a stand-in for each lift's client counter.
function LobbyHall.describe(root)
	local description = Kit.describe(root)
	for _, lift in root.Lifts:GetChildren() do
		local counter = lift:FindFirstChild("Counter")
		table.insert(description.texts, counterText(counter, `0/{LobbyHall.CAPACITY}`, TEXT.Accent, 0, 0.64))
		table.insert(description.texts, counterText(counter, "OPEN", TEXT.Dim, 0.66, 0.3))
	end
	return description
end

return LobbyHall
