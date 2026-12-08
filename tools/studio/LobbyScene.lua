-- Paste into the Studio Command Bar (Edit mode) in the Lobby place.
-- Builds Workspace.LobbyScene (surface base camp, party lifts, lights) and night lighting.
-- Props use imported meshes from ServerStorage.Assets.Camp.<ASSET> when present, otherwise Part placeholders.
-- Re-running replaces Workspace.LobbyScene and removes Workspace.LobbyBlockout.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Terrain = workspace.Terrain

local M = 1 / 0.28
local PAD_TOP = 0.3

local MATERIAL = {
	Metal = { Enum.Material.Metal, Color3.fromRGB(44, 46, 49) },
	Paint = { Enum.Material.SmoothPlastic, Color3.fromRGB(76, 79, 52) },
	Hazard = { Enum.Material.SmoothPlastic, Color3.fromRGB(199, 140, 16) },
	Canvas = { Enum.Material.Fabric, Color3.fromRGB(57, 62, 44) },
	Concrete = { Enum.Material.Concrete, Color3.fromRGB(92, 89, 84) },
	Rubber = { Enum.Material.Rubber, Color3.fromRGB(14, 14, 14) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(88, 64, 42) },
	Glass = { Enum.Material.Glass, Color3.fromRGB(14, 18, 20) },
	Lamp = { Enum.Material.Neon, Color3.fromRGB(255, 212, 150) },
	Indicator = { Enum.Material.Neon, Color3.fromRGB(230, 40, 28) },
}

local EXPECTED_WIDTH_METRES = {
	ENV_CAMP_LIFT_A = 3.92,
	ENV_CAMP_SHAFTRIM_A = 5.6,
	PROP_CAMP_TENT_A = 5.24,
	PROP_CAMP_TRUCK_A = 2.5,
	PROP_CAMP_CRATE_A = 1.28,
	PROP_CAMP_BARRIER_A = 2.0,
	PROP_CAMP_TABLE_A = 1.9,
}

local function v(x, y, z)
	return Vector3.new(-x, z, y) * M
end

local function s(x, y, z)
	return Vector3.new(x, z, y) * M
end

local function part(parent, mat, size, position, rotation, shape)
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	p.Name = mat
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape and shape ~= "Wedge" then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = CFrame.new(position) * (rotation or CFrame.identity)
	p.Material = MATERIAL[mat][1]
	p.Color = MATERIAL[mat][2]
	p.Parent = parent
	return p
end

local function rod(parent, mat, radius, a, b)
	local length = (b - a).Magnitude
	local p = part(parent, mat, Vector3.new(length, radius * 2, radius * 2), (a + b) / 2, nil, Enum.PartType.Cylinder)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	return p
end

local BUILDERS = {}

BUILDERS.ENV_CAMP_LIFT_A = function(m)
	local w, h, post = 3.92, 3.64, 0.14
	local e = w / 2 - post / 2
	part(m, "Metal", s(w, w, 0.15), v(0, 0, 0.075))
	for _, x in { -e, e } do
		for _, y in { -e, e } do
			part(m, "Paint", s(post, post, h), v(x, y, h / 2))
		end
	end
	part(m, "Paint", s(w, post, post), v(0, -e, h - post / 2))
	part(m, "Paint", s(w, post, post), v(0, e, h - post / 2))
	part(m, "Paint", s(post, w, post), v(-e, 0, h - post / 2))
	part(m, "Paint", s(post, w, post), v(e, 0, h - post / 2))
	part(m, "Hazard", s(w, 0.2, 0.3), v(0, -e, h - 0.15 - post))
	for i = 1, 10 do
		local t = -e + 2 * e * i / 11
		local barHeight = h - 0.45
		part(m, "Metal", s(0.035, 0.035, barHeight), v(t, e, barHeight / 2 + 0.3))
		part(m, "Metal", s(0.035, 0.035, barHeight), v(-e, t, barHeight / 2 + 0.3))
		part(m, "Metal", s(0.035, 0.035, barHeight), v(e, t, barHeight / 2 + 0.3))
	end
	for _, z in { 1.1, 2.3 } do
		part(m, "Paint", s(w, 0.08, 0.08), v(0, e, z))
		part(m, "Paint", s(0.08, w, 0.08), v(-e, 0, z))
		part(m, "Paint", s(0.08, w, 0.08), v(e, 0, z))
	end
	part(m, "Hazard", s(w, 0.04, 0.28), v(0, e, 0.29))
	part(m, "Hazard", s(0.04, w, 0.28), v(-e, 0, 0.29))
	part(m, "Hazard", s(0.04, w, 0.28), v(e, 0, 0.29))
	part(m, "Metal", s(1.3, 0.9, 0.6), v(0, 0.3, h + 0.3))
	part(m, "Lamp", s(0.3, 0.12, 0.12), v(0, -e - 0.08, h - 0.45))
end

BUILDERS.ENV_CAMP_SHAFTRIM_A = function(m)
	local outer, inner, height = 5.6, 4.2, 0.3
	local band = (outer - inner) / 2
	local off = inner / 2 + band / 2
	part(m, "Concrete", s(outer, band, height), v(0, -off, height / 2))
	part(m, "Concrete", s(outer, band, height), v(0, off, height / 2))
	part(m, "Concrete", s(band, inner, height), v(-off, 0, height / 2))
	part(m, "Concrete", s(band, inner, height), v(off, 0, height / 2))
	part(m, "Hazard", s(inner, 0.12, 0.02), v(0, -inner / 2 - 0.08, height + 0.01))
end

BUILDERS.PROP_CAMP_TENT_A = function(m)
	local w, d, wall, ridge, door, t = 5.0, 4.0, 1.7, 3.0, 1.3, 0.04
	part(m, "Canvas", s(w, t, wall), v(0, d / 2, wall / 2))
	part(m, "Canvas", s(t, d, wall), v(-w / 2, 0, wall / 2))
	part(m, "Canvas", s(t, d, wall), v(w / 2, 0, wall / 2))
	local side = (w - door) / 2
	part(m, "Canvas", s(side, t, wall), v(-(door / 2 + side / 2), -d / 2, wall / 2))
	part(m, "Canvas", s(side, t, wall), v(door / 2 + side / 2, -d / 2, wall / 2))
	local slope = math.atan2(ridge - wall, w / 2)
	local roofLength = math.sqrt((w / 2) ^ 2 + (ridge - wall) ^ 2) + 0.25
	for _, sign in { -1, 1 } do
		part(
			m,
			"Canvas",
			s(roofLength, d + 0.4, t),
			v(sign * w / 4, 0, (wall + ridge) / 2),
			CFrame.Angles(0, 0, sign * slope)
		)
	end
	local gableHeight = (ridge - wall) * M
	local halfWidth = (w / 2) * M
	for _, y in { -d / 2, d / 2 } do
		local centre = v(0, y, wall) + Vector3.new(0, gableHeight / 2, 0)
		for _, sign in { -1, 1 } do
			part(
				m,
				"Canvas",
				Vector3.new(t * M, gableHeight, halfWidth),
				centre + Vector3.new(sign * halfWidth / 2, 0, 0),
				CFrame.Angles(0, -sign * math.rad(90), 0),
				"Wedge"
			)
		end
	end
	for _, y in { -d / 2, d / 2 } do
		rod(m, "Metal", 0.03 * M, v(0, y, 0), v(0, y, ridge))
	end
	rod(m, "Metal", 0.03 * M, v(0, -d / 2, ridge), v(0, d / 2, ridge))
end

BUILDERS.PROP_CAMP_FLOODLIGHT_A = function(m)
	local mast = 4.4
	for i = 0, 2 do
		local angle = i * 2 * math.pi / 3 + math.pi / 2
		rod(m, "Metal", 0.035 * M, v(math.cos(angle) * 0.95, math.sin(angle) * 0.95, 0), v(0, 0, 1.3))
	end
	rod(m, "Metal", 0.055 * M, v(0, 0, 0.9), v(0, 0, mast))
	part(m, "Metal", s(1.5, 0.08, 0.08), v(0, 0, mast))
	for _, x in { -0.45, 0.45 } do
		local tilt = CFrame.Angles(math.rad(-35), 0, 0)
		part(m, "Paint", s(0.6, 0.28, 0.45), v(x, -0.12, mast + 0.05), tilt)
		part(m, "Lamp", s(0.5, 0.02, 0.36), v(x, -0.27, mast - 0.03), tilt)
	end
	part(m, "Paint", s(0.4, 0.3, 0.25), v(0, 0.15, 1.0))
end

BUILDERS.PROP_CAMP_TRUCK_A = function(m)
	local length, width = 6.4, 2.4
	local cabY = -length / 2 + 1.1
	local bedY = cabY + 2.7
	part(m, "Metal", s(width - 0.3, length - 0.4, 0.35), v(0, 0, 0.75))
	part(m, "Paint", s(width, 2.0, 1.5), v(0, cabY, 1.65))
	part(m, "Paint", s(width, 1.2, 0.6), v(0, -length / 2 + 0.6, 1.2))
	part(m, "Glass", s(width - 0.2, 0.06, 0.6), v(0, cabY - 1.0, 2.05), CFrame.Angles(math.rad(12), 0, 0))
	part(m, "Paint", s(width, 3.4, 0.15), v(0, bedY, 1.0))
	part(m, "Paint", s(0.08, 3.4, 0.7), v(-width / 2 + 0.04, bedY, 1.42))
	part(m, "Paint", s(0.08, 3.4, 0.7), v(width / 2 - 0.04, bedY, 1.42))
	part(m, "Paint", s(width, 0.08, 0.7), v(0, bedY + 1.66, 1.42))
	part(m, "Canvas", s(width - 0.1, 3.3, 0.06), v(0, bedY, 2.45))
	for _, y in { -length / 2 + 1.0, length / 2 - 1.9, length / 2 - 0.9 } do
		for _, x in { -width / 2 + 0.2, width / 2 - 0.2 } do
			part(m, "Rubber", Vector3.new(0.36, 1.0, 1.0) * M, v(x, y, 0.5), nil, Enum.PartType.Cylinder)
		end
	end
	for _, x in { -0.8, 0.8 } do
		part(m, "Lamp", s(0.25, 0.04, 0.18), v(x, -length / 2 - 0.01, 1.25))
	end
end

BUILDERS.PROP_CAMP_GENERATOR_A = function(m)
	part(m, "Paint", s(1.6, 0.9, 0.85), v(0, 0, 0.6))
	for _, y in { -0.38, 0.38 } do
		part(m, "Metal", s(1.8, 0.1, 0.12), v(0, y, 0.06))
	end
	part(m, "Metal", s(0.5, 0.02, 0.35), v(-0.45, -0.46, 0.7))
	part(m, "Indicator", s(0.05, 0.02, 0.05), v(-0.3, -0.48, 0.8))
	rod(m, "Metal", 0.05 * M, v(0.55, 0.2, 1.0), v(0.55, 0.2, 1.45))
	part(m, "Hazard", s(1.6, 0.02, 0.08), v(0, -0.46, 0.95))
end

BUILDERS.PROP_CAMP_CRATE_A = function(m)
	part(m, "Paint", s(1.2, 0.8, 0.75), v(0, 0, 0.375))
	part(m, "Paint", s(1.24, 0.84, 0.08), v(0, 0, 0.79))
	for _, x in { -0.4, 0.4 } do
		part(m, "Metal", s(0.06, 0.82, 0.77), v(x, 0, 0.385))
	end
end

BUILDERS.PROP_CAMP_BARRIER_A = function(m)
	part(m, "Concrete", s(2.0, 0.6, 0.3), v(0, 0, 0.15))
	part(m, "Concrete", s(2.0, 0.22, 0.5), v(0, 0, 0.55))
	part(m, "Hazard", s(2.0, 0.23, 0.12), v(0, 0, 0.58))
end

BUILDERS.PROP_CAMP_TABLE_A = function(m)
	part(m, "Paint", s(1.9, 0.8, 0.04), v(0, 0, 0.74))
	for _, x in { -0.85, 0.85 } do
		rod(m, "Metal", 0.02 * M, v(x, -0.33, 0), v(x, 0.33, 0.72))
		rod(m, "Metal", 0.02 * M, v(x, 0.33, 0), v(x, -0.33, 0.72))
	end
	part(m, "Wood", s(1.1, 0.7, 0.01), v(0.2, 0.02, 0.765))
end

BUILDERS.PROP_CAMP_RADIO_A = function(m)
	part(m, "Paint", s(0.5, 0.32, 0.3), v(0, 0, 0.15))
	part(m, "Metal", s(0.44, 0.02, 0.22), v(0, -0.165, 0.16))
	part(m, "Indicator", s(0.03, 0.01, 0.03), v(0.18, -0.18, 0.24))
	rod(m, "Metal", 0.006 * M, v(0.2, 0.1, 0.3), v(0.26, 0.12, 1.25))
end

local function library()
	local assets = ServerStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Camp")
end

local function applyMaterials(model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			local suffix = descendant.Name:match("_(%a+)$")
			local material = suffix and MATERIAL[suffix]
			if material then
				descendant.Material = material[1]
				descendant.Color = material[2]
			end
		end
	end
end

local warned = {}
local function prop(name, parent, position, yaw)
	local target = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	local source = library() and library():FindFirstChild(name)
	local model
	if source then
		model = source:Clone()
		model.Name = name
		applyMaterials(model)
		local cf, size = model:GetBoundingBox()
		local expected = EXPECTED_WIDTH_METRES[name]
		if expected and not warned[name] and math.abs(size.X / (expected * M) - 1) > 0.15 then
			warned[name] = true
			warn(
				`[LobbyScene] {name} is {math.round(size.X * 10) / 10} studs wide, expected {math.round(
					expected * M * 10
				) / 10}. Re-import with Scale Unit = Meter.`
			)
		end
		local bottom = cf * CFrame.new(0, -size.Y / 2, 0)
		model:PivotTo(target * bottom:Inverse() * model:GetPivot())
	else
		model = Instance.new("Model")
		model.Name = name
		BUILDERS[name](model)
		model.WorldPivot = CFrame.identity
		model:PivotTo(target)
	end
	model.Parent = parent
	return model
end

local function lightRig(parent, name, position, target, kind, props)
	local rig = Instance.new("Part")
	rig.Name = name
	rig.Anchored = true
	rig.CanCollide = false
	rig.CanQuery = false
	rig.CanTouch = false
	rig.Transparency = 1
	rig.Size = Vector3.new(0.4, 0.4, 0.4)
	rig.CFrame = if target then CFrame.lookAt(position, target) else CFrame.new(position)
	local light = Instance.new(kind)
	for key, value in props do
		light[key] = value
	end
	light.Parent = rig
	rig.Parent = parent
	return rig
end

local function hidden(parent, name, size, cframe)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cframe
	p.Parent = parent
	return p
end

for _, name in { "LobbyScene", "LobbyBlockout" } do
	local existing = workspace:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
end

local scene = Instance.new("Model")
scene.Name = "LobbyScene"
local props = Instance.new("Folder")
props.Name = "Props"
props.Parent = scene
local lights = Instance.new("Folder")
lights.Name = "Lights"
lights.Parent = scene
local lifts = Instance.new("Folder")
lifts.Name = "Lifts"
lifts.Parent = scene

Terrain:FillBlock(CFrame.new(0, -6, 0), Vector3.new(560, 12, 560), Enum.Material.Mud)
local random = Random.new(1972)
for _ = 1, 40 do
	local x, z = random:NextNumber(-200, 200), random:NextNumber(-200, 200)
	Terrain:FillBlock(
		CFrame.new(x, -1, z) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
		Vector3.new(random:NextNumber(10, 30), 2, random:NextNumber(10, 30)),
		Enum.Material.Ground
	)
end
Terrain:FillBlock(CFrame.new(70, -1, -120), Vector3.new(18, 2, 220), Enum.Material.Ground)

local pad = part(scene, "Concrete", Vector3.new(130, 0.6, 44), Vector3.new(0, 0, 46))
pad.Name = "LiftPad"

for i = 1, 14 do
	local onPad = i <= 6
	local x = if onPad then random:NextNumber(-55, 55) else random:NextNumber(-60, 60)
	local z = if onPad then random:NextNumber(26, 32) else random:NextNumber(-40, 20)
	local diameter = random:NextNumber(4, 10)
	local puddle = part(
		scene,
		"Glass",
		Vector3.new(0.05, diameter, diameter),
		Vector3.new(x, if onPad then PAD_TOP + 0.02 else 0.03, z),
		CFrame.Angles(0, random:NextNumber(0, math.pi), math.rad(90)),
		Enum.PartType.Cylinder
	)
	puddle.Name = "Puddle"
	puddle.Transparency = 0.25
	puddle.Reflectance = 0.15
	puddle.CanCollide = false
end

for index, x in { -36, 0, 36 } do
	local base = Vector3.new(x, PAD_TOP, 46)
	local lift = Instance.new("Model")
	lift.Name = `Lift {string.char(64 + index)}`
	prop("ENV_CAMP_SHAFTRIM_A", lift, base, 0)
	prop("ENV_CAMP_LIFT_A", lift, base, 0)
	hidden(lift, "Zone", Vector3.new(12, 10, 12), CFrame.new(base + Vector3.new(0, 0.15 * M + 5, 0)))
	hidden(lift, "Exit", Vector3.new(4, 1, 4), CFrame.new(base + Vector3.new(0, 0.5, -14)))
	lightRig(lift, "CageLight", base + Vector3.new(0, 3.2 * M, 0), nil, "PointLight", {
		Color = Color3.fromRGB(255, 176, 90),
		Range = 16,
		Brightness = 1.4,
		Shadows = false,
	})
	lift:SetAttribute("Capacity", 4)
	CollectionService:AddTag(lift, "PartyLift")
	lift.Parent = lifts
end

for _, x in { -60, -48, -24, -12, 12, 24, 48, 60 } do
	prop("PROP_CAMP_BARRIER_A", props, Vector3.new(x, PAD_TOP, 26), 0)
end

local FLOOD = {
	{ Vector3.new(-62, 0, 19), Vector3.new(-36, 4, 46) },
	{ Vector3.new(62, 0, 19), Vector3.new(36, 4, 46) },
	{ Vector3.new(-16, 0, 17), Vector3.new(0, 4, 46) },
	{ Vector3.new(30, 0, -36), Vector3.new(0, 0, -12) },
}
for _, entry in FLOOD do
	local position, target = entry[1], entry[2]
	local flat = Vector3.new(target.X, position.Y, target.Z)
	local yaw = math.deg(math.atan2(-(flat - position).X, -(flat - position).Z))
	local light = prop("PROP_CAMP_FLOODLIGHT_A", props, position, yaw)
	local head = light:GetPivot() * CFrame.new(0, 4.4 * M, -0.3 * M)
	lightRig(lights, "Floodlight", head.Position, target, "SpotLight", {
		Color = Color3.fromRGB(255, 196, 128),
		Range = 60,
		Angle = 65,
		Brightness = 3.5,
		Shadows = true,
		Face = Enum.NormalId.Front,
	})
end

local TENTS = { { -44, -24, -90 }, { -44, -2, -90 }, { 44, -24, 90 } }
for _, entry in TENTS do
	local position = Vector3.new(entry[1], 0, entry[2])
	prop("PROP_CAMP_TENT_A", props, position, entry[3])
	lightRig(lights, "TentLight", position + Vector3.new(0, 6, 0), nil, "PointLight", {
		Color = Color3.fromRGB(255, 160, 90),
		Range = 14,
		Brightness = 0.9,
		Shadows = false,
	})
end

local canopy = Instance.new("Model")
canopy.Name = "BriefingCanopy"
for _, x in { -11, 11 } do
	for _, z in { -14, -2 } do
		rod(canopy, "Metal", 0.2, Vector3.new(x, 0, z), Vector3.new(x, 10, z))
	end
end
part(canopy, "Canvas", Vector3.new(25, 0.3, 15), Vector3.new(0, 10.2, -8))
canopy.Parent = props
prop("PROP_CAMP_TABLE_A", props, Vector3.new(0, 0, -8), 180)
local radio = prop("PROP_CAMP_RADIO_A", props, Vector3.new(1.5, 0.77 * M, -8), 200)
CollectionService:AddTag(radio, "SignalSource")
lightRig(lights, "CanopyLight", Vector3.new(0, 9.5, -8), nil, "PointLight", {
	Color = Color3.fromRGB(255, 186, 110),
	Range = 18,
	Brightness = 1.1,
	Shadows = true,
})

prop("PROP_CAMP_GENERATOR_A", props, Vector3.new(-58, 0, -12), 90)
local truck = prop("PROP_CAMP_TRUCK_A", props, Vector3.new(60, 0, 8), 150)
for _, x in { -0.8, 0.8 } do
	local lamp = truck:GetPivot() * CFrame.new(x * M, 1.25 * M, -3.3 * M)
	lightRig(lights, "Headlight", lamp.Position, (lamp * CFrame.new(0, -2, -30)).Position, "SpotLight", {
		Color = Color3.fromRGB(235, 240, 255),
		Range = 45,
		Angle = 45,
		Brightness = 2.5,
		Shadows = true,
		Face = Enum.NormalId.Front,
	})
end

for _, entry in { { 50, -6, 10 }, { 54, -4, 35 }, { 52, -8, 80 }, { -60, 40, 0 }, { 60, 40, 15 }, { -20, -20, 30 } } do
	prop("PROP_CAMP_CRATE_A", props, Vector3.new(entry[1], if entry[2] > 30 then PAD_TOP else 0, entry[2]), entry[3])
end
prop("PROP_CAMP_CRATE_A", props, Vector3.new(50, 0.83 * M, -6), 25)

local trees = Instance.new("Folder")
trees.Name = "TreeLine"
trees.Parent = scene
for _ = 1, 80 do
	local angle = random:NextNumber(0, 2 * math.pi)
	local radius = random:NextNumber(115, 190)
	local base = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
	local height = random:NextNumber(38, 62)
	local tree = Instance.new("Model")
	tree.Name = "Pine"
	local trunk = part(tree, "Wood", Vector3.new(height * 0.5, 2, 2), base + Vector3.new(0, height * 0.25, 0))
	trunk.Shape = Enum.PartType.Cylinder
	trunk.CFrame = CFrame.new(trunk.Position) * CFrame.Angles(0, 0, math.rad(90))
	for layer = 1, 3 do
		local size = height * (0.42 - layer * 0.09)
		local foliage = part(
			tree,
			"Canvas",
			Vector3.new(size, size * 1.3, size),
			base + Vector3.new(0, height * (0.3 + layer * 0.17), 0)
		)
		foliage.Shape = Enum.PartType.Ball
		foliage.Color = Color3.fromRGB(18, 26, 20)
		foliage.Material = Enum.Material.Grass
	end
	tree.Parent = trees
end

local spawnLocation = Instance.new("SpawnLocation")
spawnLocation.Name = "CampSpawn"
spawnLocation.Anchored = true
spawnLocation.Neutral = true
spawnLocation.Duration = 0
spawnLocation.Transparency = 1
spawnLocation.CanCollide = false
spawnLocation.Size = Vector3.new(10, 0.2, 10)
spawnLocation.CFrame = CFrame.new(0, 0.1, -26) * CFrame.Angles(0, math.pi, 0)
for _, child in spawnLocation:GetChildren() do
	if child:IsA("Decal") then
		child:Destroy()
	end
end
spawnLocation.Parent = scene

scene.Parent = workspace

pcall(function()
	Lighting.Technology = Enum.Technology.Future
end)
Lighting.ClockTime = 0.5
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(16, 18, 24)
Lighting.OutdoorAmbient = Color3.fromRGB(36, 40, 52)
Lighting.EnvironmentDiffuseScale = 0.25
Lighting.EnvironmentSpecularScale = 0.6
Lighting.GlobalShadows = true
Lighting.ExposureCompensation = 0.2

local function ensure(className, parent)
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local instance = Instance.new(className)
	instance.Parent = parent
	return instance
end

local atmosphere = ensure("Atmosphere", Lighting)
atmosphere.Density = 0.42
atmosphere.Offset = 0.08
atmosphere.Color = Color3.fromRGB(58, 64, 76)
atmosphere.Decay = Color3.fromRGB(28, 30, 38)
atmosphere.Glare = 0
atmosphere.Haze = 2.2

local sky = ensure("Sky", Lighting)
sky.CelestialBodiesShown = false
sky.StarCount = 0

local clouds = ensure("Clouds", Terrain)
clouds.Cover = 0.85
clouds.Density = 0.7
clouds.Color = Color3.fromRGB(38, 42, 50)

local grade = ensure("ColorCorrectionEffect", Lighting)
grade.Saturation = -0.3
grade.Contrast = 0.12
grade.Brightness = -0.02
grade.TintColor = Color3.fromRGB(226, 232, 255)

local bloom = ensure("BloomEffect", Lighting)
bloom.Intensity = 0.6
bloom.Size = 24
bloom.Threshold = 1.6

local meshCount = 0
if library() then
	for _, child in library():GetChildren() do
		if BUILDERS[child.Name] then
			meshCount += 1
		end
	end
end
print(`[LobbyScene] Built Workspace.LobbyScene: 3 lifts, {meshCount} imported mesh asset(s), placeholders for the rest`)
