-- Paste into the Studio Command Bar (Edit mode) in the Lobby place.
-- Creates Workspace.LobbyBlockout with a floor, spawn, and three PartyLift models.
-- Safe to re-run: replaces the previous blockout. Replace with the real base camp (L-06).

local CollectionService = game:GetService("CollectionService")

local existing = workspace:FindFirstChild("LobbyBlockout")
if existing then
	existing:Destroy()
end

local root = Instance.new("Folder")
root.Name = "LobbyBlockout"

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		p[key] = value
	end
	return p
end

part({
	Name = "Ground",
	Size = Vector3.new(220, 2, 220),
	Position = Vector3.new(0, -1, 0),
	Material = Enum.Material.Mud,
	Color = Color3.fromRGB(46, 42, 36),
	Parent = root,
})

local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(8, 1, 8)
spawn.Position = Vector3.new(0, 0.5, -30)
spawn.Neutral = true
spawn.Duration = 0
spawn.Transparency = 0.5
spawn.Parent = root

local LIFT_NAMES = { "Lift A", "Lift B", "Lift C" }
for index, name in LIFT_NAMES do
	local x = (index - 2) * 32
	local base = Vector3.new(x, 0, 30)

	local lift = Instance.new("Model")
	lift.Name = name

	local platform = part({
		Name = "Platform",
		Size = Vector3.new(14, 1, 14),
		Position = base + Vector3.new(0, 0.5, 0),
		Material = Enum.Material.DiamondPlate,
		Color = Color3.fromRGB(70, 74, 78),
		Parent = lift,
	})
	lift.PrimaryPart = platform

	for _, wall in
		{
			{ Vector3.new(14, 12, 1), Vector3.new(0, 7, 7) },
			{ Vector3.new(1, 12, 14), Vector3.new(-7, 7, 0) },
			{ Vector3.new(1, 12, 14), Vector3.new(7, 7, 0) },
			{ Vector3.new(14, 1, 14), Vector3.new(0, 13.5, 0) },
		}
	do
		part({
			Name = "Frame",
			Size = wall[1],
			Position = base + wall[2],
			Material = Enum.Material.CorrodedMetal,
			Color = Color3.fromRGB(92, 84, 70),
			Parent = lift,
		})
	end

	part({
		Name = "Zone",
		Size = Vector3.new(12, 10, 12),
		Position = base + Vector3.new(0, 6, 0),
		Transparency = 0.85,
		Color = Color3.fromRGB(226, 172, 62),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = lift,
	})

	part({
		Name = "Exit",
		Size = Vector3.new(4, 1, 4),
		Position = base + Vector3.new(0, 0.5, -12),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = lift,
	})

	lift:SetAttribute("Capacity", 4)
	CollectionService:AddTag(lift, "PartyLift")
	lift.Parent = root
end

root.Parent = workspace
print("[LobbyBlockout] Created Workspace.LobbyBlockout with", #LIFT_NAMES, "lifts")
