local roblox = require("@lune/roblox")

local Assert = require("../assert")
local LobbyHall = require("../../tools/scene/LobbyHall")

local function roundTrip()
	return roblox.deserializeModel(roblox.serializeModel({ LobbyHall.build() }))[1]
end

local function tagged(root, tag)
	local found = {}
	for _, d in root:GetDescendants() do
		if d:HasTag(tag) then
			table.insert(found, d)
		end
	end
	return found
end

local function inside(part, point)
	local localPoint = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2
	return math.abs(localPoint.X) <= half.X and math.abs(localPoint.Y) <= half.Y and math.abs(localPoint.Z) <= half.Z
end

local function zones(root)
	local result = {}
	for _, lift in tagged(root, "PartyLift") do
		table.insert(result, lift:FindFirstChild("Zone"))
	end
	return result
end

return {
	["builds five uniquely named party lifts that survive serialization"] = function()
		local lifts = tagged(roundTrip(), "PartyLift")
		Assert.equal(#lifts, #LobbyHall.LIFT_NAMES, "lift count")
		local seen = {}
		for _, lift in lifts do
			Assert.equal(lift.ClassName, "Model", `{lift.Name} class`)
			Assert.isTrue(table.find(LobbyHall.LIFT_NAMES, lift.Name) ~= nil, `{lift.Name} expected name`)
			Assert.isTrue(seen[lift.Name] == nil, `{lift.Name} unique`)
			seen[lift.Name] = true
		end
	end,

	["every lift satisfies the PartyService lift contract"] = function()
		for _, lift in tagged(roundTrip(), "PartyLift") do
			local zone, exit = lift:FindFirstChild("Zone"), lift:FindFirstChild("Exit")
			Assert.isTrue(zone ~= nil and zone:IsA("BasePart"), `{lift.Name} Zone`)
			Assert.isTrue(exit ~= nil and exit:IsA("BasePart"), `{lift.Name} Exit`)
			Assert.equal(lift:GetAttribute("Capacity"), LobbyHall.CAPACITY, `{lift.Name} Capacity`)
			for _, property in { "CanCollide", "CanQuery", "CanTouch" } do
				Assert.isFalse(zone[property], `{lift.Name} Zone.{property}`)
			end
			Assert.equal(zone.Transparency, 1, `{lift.Name} Zone transparency`)
		end
	end,

	["every lift has an invisible counter anchor outside its zone"] = function()
		for _, lift in tagged(roundTrip(), "PartyLift") do
			local counter = lift:FindFirstChild("Counter")
			Assert.isTrue(counter ~= nil and counter:IsA("BasePart"), `{lift.Name} Counter`)
			Assert.equal(counter.Transparency, 1, `{lift.Name} Counter transparency`)
			Assert.isFalse(counter.CanCollide, `{lift.Name} Counter.CanCollide`)
			Assert.isFalse(inside(lift.Zone, counter.CFrame.Position), `{lift.Name} Counter inside Zone`)
		end
	end,

	["lift exits are outside every boarding zone"] = function()
		local root = LobbyHall.build()
		for _, lift in tagged(root, "PartyLift") do
			local exit = lift:FindFirstChild("Exit")
			for _, zone in zones(root) do
				Assert.isFalse(inside(zone, exit.CFrame.Position), `{lift.Name} Exit inside {zone.Parent.Name} Zone`)
			end
		end
	end,

	["has one spawn facing the lifts and outside every zone"] = function()
		local root = LobbyHall.build()
		local spawns = {}
		for _, d in root:GetDescendants() do
			if d:IsA("SpawnLocation") then
				table.insert(spawns, d)
			end
		end
		Assert.equal(#spawns, 1, "spawn count")
		local spawn = spawns[1]
		Assert.isTrue(spawn.Neutral, "spawn neutral")
		Assert.isTrue(spawn.CFrame.LookVector.Z > 0.99, "spawn faces +Z toward the lifts")
		for _, zone in zones(root) do
			Assert.isFalse(inside(zone, spawn.CFrame.Position), `spawn inside {zone.Parent.Name} Zone`)
		end
	end,

	["exposes the radio signal source and future feature screens"] = function()
		local root = roundTrip()
		Assert.equal(#tagged(root, "SignalSource"), 1, "SignalSource count")
		for _, name in { "Leaderboard", "EvidenceArchive", "Requisitions" } do
			Assert.isTrue(root:FindFirstChild(name) ~= nil, `{name} model`)
		end
		Assert.isTrue(root.Leaderboard:FindFirstChild("Screen") ~= nil, "Leaderboard.Screen")
		Assert.isTrue(root.EvidenceArchive:FindFirstChild("Screen") ~= nil, "EvidenceArchive.Screen")
	end,

	["every part is anchored"] = function()
		for _, d in roundTrip():GetDescendants() do
			if d:IsA("BasePart") then
				Assert.isTrue(d.Anchored, `{d:GetFullName()} anchored`)
			end
		end
	end,
}
