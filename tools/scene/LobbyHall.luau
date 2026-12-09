-- UNKNOWN Lobby hall (L-06): the facility intake hall with five party lifts.
-- Built with Lune's roblox library by tools/scene/build.luau; Rojo syncs the result to Workspace.LobbyHall.
-- Studs; floor top is Y = 0, lift bays are on the north wall (+Z), the spawn is in the south (-Z).

local roblox = require("@lune/roblox")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Color3 = roblox.Color3
local Enum = roblox.Enum
local UDim2 = roblox.UDim2
local Font = roblox.Font

local LobbyHall = {}

LobbyHall.LIFT_NAMES = { "Lift A", "Lift B", "Lift C", "Lift D", "Lift E" }
LobbyHall.LIFT_X = { 48, 24, 0, -24, -48 }
LobbyHall.LIFT_Z = 53
LobbyHall.CAPACITY = 4
LobbyHall.SPAWN = Vector3.new(0, 0.1, -34)

local LIFT_FLOOR = 0.6
local WALL_FACE_Z = 44

local STYLE = {
	Floor = { Enum.Material.Concrete, Color3.fromRGB(44, 46, 50) },
	Seam = { Enum.Material.SmoothPlastic, Color3.fromRGB(26, 27, 30) },
	Wall = { Enum.Material.Concrete, Color3.fromRGB(74, 76, 80) },
	Trim = { Enum.Material.SmoothPlastic, Color3.fromRGB(52, 56, 62) },
	Steel = { Enum.Material.Metal, Color3.fromRGB(78, 82, 88) },
	DarkSteel = { Enum.Material.Metal, Color3.fromRGB(32, 34, 38) },
	Plate = { Enum.Material.DiamondPlate, Color3.fromRGB(86, 90, 94) },
	Hazard = { Enum.Material.SmoothPlastic, Color3.fromRGB(214, 160, 22) },
	HazardDark = { Enum.Material.SmoothPlastic, Color3.fromRGB(22, 22, 24) },
	Ceiling = { Enum.Material.SmoothPlastic, Color3.fromRGB(26, 28, 32) },
	Screen = { Enum.Material.SmoothPlastic, Color3.fromRGB(8, 12, 16) },
	Olive = { Enum.Material.SmoothPlastic, Color3.fromRGB(76, 79, 52) },
	Fluorescent = { Enum.Material.Neon, Color3.fromRGB(214, 232, 255) },
	Amber = { Enum.Material.Neon, Color3.fromRGB(255, 166, 52) },
	Alarm = { Enum.Material.Neon, Color3.fromRGB(255, 48, 36) },
	Holo = { Enum.Material.Neon, Color3.fromRGB(90, 210, 255) },
}

local TEXT = {
	Amber = Color3.fromRGB(255, 184, 80),
	Holo = Color3.fromRGB(140, 222, 255),
	Alarm = Color3.fromRGB(255, 90, 72),
	Dim = Color3.fromRGB(150, 160, 170),
}

local HEADING = Enum.Font.GothamBold
local MONO = Enum.Font.RobotoMono

local function part(parent, name, style, size, cframe, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = STYLE[style][1]
	p.Color = STYLE[style][2]
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local function block(parent, name, style, size, position)
	return part(parent, name, style, size, CFrame.new(position))
end

local function column(parent, name, style, height, diameter, position)
	return part(
		parent,
		name,
		style,
		Vector3.new(height, diameter, diameter),
		CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder
	)
end

local function ball(parent, name, style, diameter, position)
	return part(
		parent,
		name,
		style,
		Vector3.new(diameter, diameter, diameter),
		CFrame.new(position),
		Enum.PartType.Ball
	)
end

local function invisible(parent, name, size, position)
	local p = block(parent, name, "Trim", size, position)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function light(parent, className, props)
	local l = Instance.new(className)
	for key, value in props do
		l[key] = value
	end
	l.Parent = parent
	return l
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- lines: { text, color, top, height, font } with top/height as fractions of the face
local function sign(target, face, lines)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	for index, line in lines do
		local label = Instance.new("TextLabel")
		label.Name = `Line{index}`
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.04, line[3])
		label.Size = UDim2.fromScale(0.92, line[4])
		label.Text = line[1]
		label.TextColor3 = line[2]
		label.TextScaled = true
		label.FontFace = Font.fromEnum(line[5])
		label.Parent = gui
	end
	gui.Parent = target
	return gui
end

local function hazardPost(parent, position, height)
	for i = 0, math.floor(height / 2) - 1 do
		local style = if i % 2 == 0 then "Hazard" else "HazardDark"
		block(parent, "HazardPost", style, Vector3.new(1.2, 2, 0.6), position + Vector3.new(0, 1 + i * 2, 0))
	end
end

local function crate(parent, position, yaw)
	local cf = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
	part(parent, "Crate", "Olive", Vector3.new(4.4, 2.8, 3), cf * CFrame.new(0, 1.4, 0))
	part(parent, "CrateLid", "Olive", Vector3.new(4.6, 0.3, 3.2), cf * CFrame.new(0, 2.95, 0))
	for _, x in { -1.4, 1.4 } do
		part(parent, "CrateBand", "DarkSteel", Vector3.new(0.2, 2.9, 3.1), cf * CFrame.new(x, 1.45, 0))
	end
end

local function bench(parent, position, yaw)
	local cf = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
	part(parent, "BenchSeat", "Steel", Vector3.new(8, 0.5, 2.2), cf * CFrame.new(0, 1.9, 0))
	for _, x in { -3.2, 3.2 } do
		part(parent, "BenchLeg", "DarkSteel", Vector3.new(0.5, 1.65, 1.8), cf * CFrame.new(x, 0.83, 0))
	end
end

local function buildArchitecture(root)
	local m = model(root, "Architecture")
	block(m, "Floor", "Floor", Vector3.new(128, 1, 106), Vector3.new(0, -0.5, 9))
	block(m, "Ceiling", "Ceiling", Vector3.new(132, 1, 110), Vector3.new(0, 28.5, 9))
	block(m, "SouthWall", "Wall", Vector3.new(132, 30, 2), Vector3.new(0, 14, -45))
	block(m, "NorthWall", "Wall", Vector3.new(132, 30, 2), Vector3.new(0, 14, 63))
	block(m, "WestWall", "Wall", Vector3.new(2, 30, 108), Vector3.new(-65, 14, 9))
	block(m, "EastWall", "Wall", Vector3.new(2, 30, 108), Vector3.new(65, 14, 9))
	block(m, "Lintel", "Wall", Vector3.new(128, 10, 18), Vector3.new(0, 23, 53))
	for _, piece in { { -60.5, 7 }, { -36, 6 }, { -12, 6 }, { 12, 6 }, { 36, 6 }, { 60.5, 7 } } do
		block(m, "BayPillar", "Wall", Vector3.new(piece[2], 18, 18), Vector3.new(piece[1], 9, 53))
	end

	for x = -56, 56, 8 do
		block(m, "FloorSeam", "Seam", Vector3.new(0.15, 0.02, 106), Vector3.new(x, 0.01, 9))
	end
	for z = -40, 60, 8 do
		block(m, "FloorSeam", "Seam", Vector3.new(128, 0.02, 0.15), Vector3.new(0, 0.01, z))
	end

	for _, z in { -36, -6, 26 } do
		block(m, "CeilingBeam", "Steel", Vector3.new(128, 1.4, 1.6), Vector3.new(0, 27.3, z))
	end
	for _, x in { -36, 0, 36 } do
		for _, z in { -24, 12 } do
			block(m, "LightHousing", "DarkSteel", Vector3.new(15, 0.6, 4), Vector3.new(x, 27.7, z))
			local panel = block(m, "LightPanel", "Fluorescent", Vector3.new(14, 0.2, 3), Vector3.new(x, 27.3, z))
			light(panel, "SurfaceLight", {
				Face = Enum.NormalId.Bottom,
				Color = Color3.fromRGB(215, 230, 255),
				Brightness = 1.6,
				Range = 48,
				Angle = 110,
				Shadows = true,
			})
		end
	end

	for _, x in { -62.5, 62.5 } do
		for _, z in { -18, 30 } do
			block(m, "WallPillar", "Trim", Vector3.new(3, 28, 3), Vector3.new(x, 14, z))
			ball(m, "Beacon", "Alarm", 0.8, Vector3.new(x - math.sign(x) * 1.7, 20, z))
		end
	end

	local header = block(m, "LiftHeader", "Screen", Vector3.new(44, 3.4, 0.3), Vector3.new(0, 25.4, 43.85))
	sign(header, Enum.NormalId.Front, {
		{ "DESCENT LIFTS", TEXT.Amber, 0.06, 0.6, HEADING },
		{ "SECTOR B1  ·  AUTHORISED RESPONSE TEAMS ONLY", TEXT.Dim, 0.68, 0.26, MONO },
	})
end

local function buildLift(root, index)
	local name, x, z = LobbyHall.LIFT_NAMES[index], LobbyHall.LIFT_X[index], LobbyHall.LIFT_Z
	local lift = Instance.new("Model")
	lift.Name = name

	block(lift, "ShaftGap", "Seam", Vector3.new(16.4, 0.05, 16.4), Vector3.new(x, 0.03, z))
	block(lift, "Platform", "Plate", Vector3.new(14, LIFT_FLOOR, 14), Vector3.new(x, LIFT_FLOOR / 2, z))
	for _, dx in { -6.6, 6.6 } do
		for _, dz in { -6.6, 6.6 } do
			block(lift, "Post", "Steel", Vector3.new(0.8, 16, 0.8), Vector3.new(x + dx, LIFT_FLOOR + 8, z + dz))
		end
	end
	for _, dz in { -6.6, 6.6 } do
		block(lift, "Beam", "Steel", Vector3.new(14, 0.8, 0.8), Vector3.new(x, LIFT_FLOOR + 16.4, z + dz))
	end
	for _, dx in { -6.6, 6.6 } do
		block(lift, "Beam", "Steel", Vector3.new(0.8, 0.8, 14), Vector3.new(x + dx, LIFT_FLOOR + 16.4, z))
	end
	for i = 1, 7 do
		local t = -6.6 + 13.2 * i / 8
		local bar = Vector3.new(0.2, 15.2, 0.2)
		block(lift, "Bar", "DarkSteel", bar, Vector3.new(x + t, LIFT_FLOOR + 7.8, z + 6.6))
		block(lift, "Bar", "DarkSteel", bar, Vector3.new(x - 6.6, LIFT_FLOOR + 7.8, z + t))
		block(lift, "Bar", "DarkSteel", bar, Vector3.new(x + 6.6, LIFT_FLOOR + 7.8, z + t))
	end
	block(lift, "KickPlate", "Hazard", Vector3.new(13.2, 0.8, 0.3), Vector3.new(x, LIFT_FLOOR + 0.4, z + 6.6))
	for _, dx in { -6.6, 6.6 } do
		block(lift, "KickPlate", "Hazard", Vector3.new(0.3, 0.8, 13.2), Vector3.new(x + dx, LIFT_FLOOR + 0.4, z))
	end
	local lamp = block(lift, "CarLight", "Fluorescent", Vector3.new(8, 0.3, 1.2), Vector3.new(x, LIFT_FLOOR + 15.8, z))
	light(lamp, "PointLight", { Color = Color3.fromRGB(205, 225, 255), Range = 20, Brightness = 1.6, Shadows = false })

	for _, dx in { -9.6, 9.6 } do
		hazardPost(lift, Vector3.new(x + dx, 0, WALL_FACE_Z - 0.3), 18)
	end
	block(lift, "BayHeader", "Hazard", Vector3.new(20.4, 1.2, 0.6), Vector3.new(x, 18.6, WALL_FACE_Z - 0.3))
	block(lift, "Threshold", "Amber", Vector3.new(18, 0.08, 0.8), Vector3.new(x, 0.04, WALL_FACE_Z + 0.8))
	block(lift, "BoardingLine", "Hazard", Vector3.new(16, 0.04, 0.5), Vector3.new(x, 0.02, 34.25))
	for _, dx in { -7.75, 7.75 } do
		block(lift, "BoardingLine", "Hazard", Vector3.new(0.5, 0.04, 9.5), Vector3.new(x + dx, 0.02, 39))
	end

	local panel = block(lift, "SignPanel", "Screen", Vector3.new(14, 3, 0.3), Vector3.new(x, 21.2, WALL_FACE_Z - 0.15))
	sign(panel, Enum.NormalId.Front, {
		{ string.upper(name), TEXT.Amber, 0.06, 0.58, HEADING },
		{ `SHAFT 0{index}  ·  {LobbyHall.CAPACITY} OPERATIVES`, TEXT.Dim, 0.66, 0.28, MONO },
	})

	invisible(lift, "Zone", Vector3.new(12, 10, 12), Vector3.new(x, LIFT_FLOOR + 5, z))
	invisible(lift, "Exit", Vector3.new(4, 1, 4), Vector3.new(x, 0.5, 30))
	lift:SetAttribute("Capacity", LobbyHall.CAPACITY)
	lift:AddTag("PartyLift")
	lift.Parent = root
end

local function buildConsole(root)
	local m = model(root, "BriefingConsole")
	local cx, cz = 0, -4
	column(m, "DaisGlow", "Holo", 0.1, 27, Vector3.new(cx, 0.05, cz))
	column(m, "Dais", "DarkSteel", 0.8, 26, Vector3.new(cx, 0.4, cz))
	column(m, "Pedestal", "Steel", 3.2, 5, Vector3.new(cx, 2.4, cz))
	column(m, "Table", "Trim", 0.5, 14, Vector3.new(cx, 4.25, cz))
	local disk = column(m, "HoloDisk", "Holo", 0.1, 11, Vector3.new(cx, 4.55, cz))
	disk.Transparency = 0.4

	for _, b in
		{
			{ 0, 5.8, 0, 5, 0.25, 3 },
			{ -3.2, 5.8, 2.6, 2.4, 0.25, 2.2 },
			{ 3.2, 5.8, 2.6, 2.4, 0.25, 2.2 },
			{ 0, 6.7, -0.4, 0.5, 1.6, 0.5 },
			{ 0, 7.6, 1, 4, 0.25, 3.4 },
			{ -2.4, 7.6, 3.6, 1.6, 0.25, 1.6 },
		}
	do
		local p = block(m, "HoloMap", "Holo", Vector3.new(b[4], b[5], b[6]), Vector3.new(cx + b[1], b[2], cz + b[3]))
		p.Transparency = 0.55
		p.CastShadow = false
	end
	ball(m, "SignalMarker", "Alarm", 0.6, Vector3.new(cx + 1.4, 7.9, cz + 1.6))
	local glow = invisible(m, "HoloLight", Vector3.new(0.4, 0.4, 0.4), Vector3.new(cx, 7, cz))
	light(glow, "PointLight", { Color = Color3.fromRGB(90, 200, 255), Range = 18, Brightness = 1.6, Shadows = false })

	local radio = model(m, "Radio")
	block(radio, "Body", "Olive", Vector3.new(1.8, 1.1, 1.2), Vector3.new(cx + 5, 5.05, cz + 1))
	block(radio, "Face", "DarkSteel", Vector3.new(1.6, 0.8, 0.1), Vector3.new(cx + 5, 5.1, cz + 0.36))
	block(radio, "Indicator", "Alarm", Vector3.new(0.12, 0.12, 0.05), Vector3.new(cx + 5.6, 5.4, cz + 0.3))
	part(
		radio,
		"Antenna",
		"Steel",
		Vector3.new(3.2, 0.06, 0.06),
		CFrame.new(cx + 5.7, 7.1, cz + 1.2) * CFrame.Angles(0, 0, math.rad(80)),
		Enum.PartType.Cylinder
	)
	radio:AddTag("SignalSource")

	bench(m, Vector3.new(-20, 0, cz), 90)
	bench(m, Vector3.new(20, 0, cz), 90)
	bench(m, Vector3.new(-12, 0, -22), 0)
	bench(m, Vector3.new(12, 0, -22), 0)
	block(m, "GuideLine", "Holo", Vector3.new(0.4, 0.04, 10), Vector3.new(0, 0.02, -22.5))
end

local function buildArchive(root)
	local m = model(root, "EvidenceArchive")
	block(m, "Backing", "DarkSteel", Vector3.new(0.6, 16, 22), Vector3.new(-63.7, 9, 4))
	local screen = block(m, "Screen", "Screen", Vector3.new(0.4, 8, 14), Vector3.new(-63.2, 11, 4))
	sign(screen, Enum.NormalId.Right, {
		{ "EVIDENCE ARCHIVE", TEXT.Holo, 0.08, 0.2, HEADING },
		{ "ACCESS RESTRICTED", TEXT.Alarm, 0.36, 0.13, MONO },
		{ "Recovered evidence is filed here after each mission.", TEXT.Dim, 0.62, 0.1, MONO },
	})
	light(screen, "SurfaceLight", {
		Face = Enum.NormalId.Right,
		Color = Color3.fromRGB(110, 200, 255),
		Brightness = 0.8,
		Range = 14,
		Angle = 120,
		Shadows = false,
	})
	block(m, "Desk", "DarkSteel", Vector3.new(3, 3.4, 9), Vector3.new(-61, 1.7, 4))
	block(m, "Keyboard", "Steel", Vector3.new(1.4, 0.15, 3), Vector3.new(-60.6, 3.48, 4))
	for _, z in { -14, -11.2, -8.4, 16.4, 19.2, 22 } do
		block(m, "Cabinet", "Trim", Vector3.new(2.6, 6, 2.6), Vector3.new(-62.4, 3, z))
		block(m, "CabinetHandle", "Steel", Vector3.new(0.15, 0.25, 1.2), Vector3.new(-61.05, 4.6, z))
	end
end

local function buildLeaderboard(root)
	local m = model(root, "Leaderboard")
	block(m, "Backing", "DarkSteel", Vector3.new(0.6, 16, 30), Vector3.new(63.7, 10, 4))
	local screen = block(m, "Screen", "Screen", Vector3.new(0.4, 12, 26), Vector3.new(63.2, 10.5, 4))
	sign(screen, Enum.NormalId.Left, {
		{ "TOP OPERATIVES", TEXT.Amber, 0.06, 0.16, HEADING },
		{ "RANK    CALLSIGN                ESCAPES", TEXT.Dim, 0.28, 0.07, MONO },
		{ "— AWAITING DATA LINK —", TEXT.Holo, 0.52, 0.09, MONO },
	})
	light(screen, "SurfaceLight", {
		Face = Enum.NormalId.Left,
		Color = Color3.fromRGB(255, 190, 120),
		Brightness = 0.7,
		Range = 14,
		Angle = 120,
		Shadows = false,
	})
end

local function buildRequisitions(root)
	local m = model(root, "Requisitions")
	block(m, "RoomWall", "Wall", Vector3.new(12, 28, 1), Vector3.new(-58, 14, -21.5))
	block(m, "FrontWall", "Wall", Vector3.new(1, 28, 6), Vector3.new(-52, 14, -41))
	block(m, "FrontWallUpper", "Wall", Vector3.new(1, 14.4, 16), Vector3.new(-52, 20.8, -30))
	block(m, "Counter", "Steel", Vector3.new(3, 4, 16), Vector3.new(-52, 2, -30))
	block(m, "CounterTop", "DarkSteel", Vector3.new(3.8, 0.4, 16.8), Vector3.new(-52, 4.2, -30))
	block(m, "CounterStripe", "Hazard", Vector3.new(0.1, 0.5, 16), Vector3.new(-50.45, 3.4, -30))
	for i = 0, 10 do
		block(m, "CageBar", "DarkSteel", Vector3.new(0.2, 9, 0.2), Vector3.new(-52, 8.9, -37.6 + i * 1.52))
	end
	for _, y in { 3, 6.5 } do
		block(m, "Shelf", "Steel", Vector3.new(2.4, 0.3, 14), Vector3.new(-62, y, -30))
	end
	for i = 0, 2 do
		block(m, "Supply", "Olive", Vector3.new(1.8, 1.6, 2.4), Vector3.new(-62, 3.95, -35 + i * 5))
		block(m, "Supply", "Olive", Vector3.new(1.8, 1.2, 2), Vector3.new(-62, 7.25, -34 + i * 4.5))
	end
	local plate = block(m, "SignPanel", "Screen", Vector3.new(0.3, 2.6, 14), Vector3.new(-51.35, 15.2, -30))
	sign(plate, Enum.NormalId.Right, {
		{ "REQUISITIONS", TEXT.Amber, 0.06, 0.58, HEADING },
		{ "SUPPLY OFFICER  ·  OFF DUTY", TEXT.Dim, 0.66, 0.28, MONO },
	})
	local lamp = invisible(m, "RoomLight", Vector3.new(0.4, 0.4, 0.4), Vector3.new(-58, 11, -30))
	light(lamp, "PointLight", { Color = Color3.fromRGB(255, 196, 140), Range = 14, Brightness = 0.9, Shadows = false })
end

local function buildSouthEnd(root)
	local m = model(root, "Intake")
	for _, dx in { -13.6, 13.6 } do
		hazardPost(m, Vector3.new(dx, 0, -43.7), 20)
	end
	block(m, "DoorHeader", "Hazard", Vector3.new(28.4, 1.2, 0.6), Vector3.new(0, 20.6, -43.7))
	for _, dx in { -6.5, 6.5 } do
		block(m, "BlastDoor", "DarkSteel", Vector3.new(12.9, 20, 0.8), Vector3.new(dx, 10, -43.6))
	end
	block(m, "DoorSeam", "HazardDark", Vector3.new(0.2, 20, 0.9), Vector3.new(0, 10, -43.6))
	block(m, "DoorBand", "Hazard", Vector3.new(25.8, 1, 0.85), Vector3.new(0, 3, -43.6))
	local beacon = ball(m, "DoorBeacon", "Alarm", 1.2, Vector3.new(0, 22.2, -43.4))
	light(beacon, "PointLight", { Color = Color3.fromRGB(255, 60, 40), Range = 12, Brightness = 0.9, Shadows = false })
	local plate = block(m, "DoorSign", "Screen", Vector3.new(16, 2.2, 0.3), Vector3.new(0, 24.4, -43.85))
	sign(plate, Enum.NormalId.Back, {
		{ "SURFACE ACCESS  ·  SEALED", TEXT.Alarm, 0.15, 0.7, MONO },
	})

	block(m, "SpawnPad", "Plate", Vector3.new(12, 0.06, 12), Vector3.new(0, 0.03, -34))
	for _, dz in { -6.25, 6.25 } do
		block(m, "PadLine", "Hazard", Vector3.new(13, 0.05, 0.5), Vector3.new(0, 0.03, -34 + dz))
	end
	for _, dx in { -6.25, 6.25 } do
		block(m, "PadLine", "Hazard", Vector3.new(0.5, 0.05, 12), Vector3.new(dx, 0.03, -34))
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HallSpawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.CastShadow = false
	spawn.Size = Vector3.new(10, 0.2, 10)
	spawn.CFrame = CFrame.new(LobbyHall.SPAWN) * CFrame.Angles(0, math.pi, 0)
	spawn.Parent = m

	for i = 0, 7 do
		block(m, "Locker", "Trim", Vector3.new(2.4, 7.5, 2.4), Vector3.new(62.6, 3.75, -40 + i * 2.5))
		block(m, "LockerHandle", "Steel", Vector3.new(0.15, 0.6, 0.2), Vector3.new(61.35, 4, -39.4 + i * 2.5))
	end
	crate(m, Vector3.new(52, 0, -38), 0)
	crate(m, Vector3.new(52, 0, -34.4), 6)
	crate(m, Vector3.new(52, 3.1, -36.2), -4)
	crate(m, Vector3.new(-58, 0, 38), 90)
	crate(m, Vector3.new(58, 0, 38), 80)
end

function LobbyHall.build()
	local root = Instance.new("Model")
	root.Name = "LobbyHall"
	buildArchitecture(root)
	local lifts = model(root, "Lifts")
	for index in LobbyHall.LIFT_NAMES do
		buildLift(lifts, index)
	end
	buildConsole(root)
	buildArchive(root)
	buildLeaderboard(root)
	buildRequisitions(root)
	buildSouthEnd(root)
	return root
end

local function vector(v)
	return { v.X, v.Y, v.Z }
end

local function color(c)
	return { c.R, c.G, c.B }
end

-- Flat description for tools/blender/lobby_preview.py.
function LobbyHall.describe(root)
	local parts, lights, texts = {}, {}, {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, {
				name = d.Name,
				shape = if d:IsA("Part") then d.Shape.Name else "Block",
				size = vector(d.Size),
				cframe = { d.CFrame:GetComponents() },
				color = color(d.Color),
				material = d.Material.Name,
				transparency = d.Transparency,
			})
		elseif d:IsA("Light") then
			local host = d.Parent
			table.insert(lights, {
				class = d.ClassName,
				color = color(d.Color),
				brightness = d.Brightness,
				range = d.Range,
				angle = if d:IsA("PointLight") then nil else d.Angle,
				face = if d:IsA("PointLight") then nil else d.Face.Name,
				shadows = d.Shadows,
				size = vector(host.Size),
				cframe = { host.CFrame:GetComponents() },
			})
		elseif d:IsA("TextLabel") then
			local gui = d.Parent
			local host = gui.Parent
			table.insert(texts, {
				text = d.Text,
				color = color(d.TextColor3),
				face = gui.Face.Name,
				position = { d.Position.X.Scale, d.Position.Y.Scale },
				extent = { d.Size.X.Scale, d.Size.Y.Scale },
				size = vector(host.Size),
				cframe = { host.CFrame:GetComponents() },
			})
		end
	end
	return { parts = parts, lights = lights, texts = texts }
end

return LobbyHall
