-- Primitives for the scene generators (Lune, @lune/roblox): parts, lights, SurfaceGui panels, and a flat
-- description of the result for tools/blender/lobby_preview.py. A style is { Enum.Material, Color3 }.

local roblox = require("@lune/roblox")

local Instance = roblox.Instance
local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local Enum = roblox.Enum
local UDim = roblox.UDim
local UDim2 = roblox.UDim2
local Font = roblox.Font

local Kit = {}

Kit.PIXELS_PER_STUD = 40

function Kit.part(parent, name, style, size, cframe, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = style[1]
	p.Color = style[2]
	if shape then
		p.Shape = shape
	end
	if style[1] == Enum.Material.Neon then
		p.CastShadow = false
	end
	p.Size = size
	p.CFrame = cframe
	p.Parent = parent
	return p
end

function Kit.block(parent, name, style, size, position)
	return Kit.part(parent, name, style, size, CFrame.new(position))
end

function Kit.column(parent, name, style, height, diameter, position)
	local size = Vector3.new(height, diameter, diameter)
	return Kit.part(
		parent,
		name,
		style,
		size,
		CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.PartType.Cylinder
	)
end

function Kit.pipe(parent, name, style, length, diameter, position)
	local size = Vector3.new(length, diameter, diameter)
	return Kit.part(
		parent,
		name,
		style,
		size,
		CFrame.new(position) * CFrame.Angles(0, math.rad(90), 0),
		Enum.PartType.Cylinder
	)
end

function Kit.ball(parent, name, style, diameter, position)
	local size = Vector3.new(diameter, diameter, diameter)
	return Kit.part(parent, name, style, size, CFrame.new(position), Enum.PartType.Ball)
end

-- A flat strip on the floor from a to b (XZ plane, Y from a).
function Kit.floorStrip(parent, name, style, a, b, width, thickness)
	local dx, dz = b.X - a.X, b.Z - a.Z
	local cframe = CFrame.new((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2) * CFrame.Angles(0, math.atan2(dx, dz), 0)
	return Kit.part(parent, name, style, Vector3.new(width, thickness, math.sqrt(dx * dx + dz * dz) + width), cframe)
end

function Kit.invisible(parent, name, size, position)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = CFrame.new(position)
	p.Parent = parent
	return p
end

function Kit.light(parent, className, props)
	local l = Instance.new(className)
	for key, value in props do
		l[key] = value
	end
	l.Parent = parent
	return l
end

function Kit.model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Kit.surface(target, face)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Display"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = Kit.PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Parent = target
	return gui
end

-- box = { x, y, width, height } as fractions of the face; options: fill, transparency, stroke, thickness, corner.
function Kit.panel(gui, box, options)
	local frame = Instance.new("Frame")
	frame.Name = "Panel"
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromScale(box[1], box[2])
	frame.Size = UDim2.fromScale(box[3], box[4])
	frame.BackgroundColor3 = options.fill
	frame.BackgroundTransparency = options.transparency or 0
	if options.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = options.stroke
		stroke.Thickness = options.thickness or 3
		stroke.Parent = frame
	end
	if options.corner then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, options.corner)
		corner.Parent = frame
	end
	frame.Parent = gui
	return frame
end

function Kit.label(gui, text, color, box, font, align)
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(box[1], box[2])
	label.Size = UDim2.fromScale(box[3], box[4])
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.FontFace = Font.fromEnum(font)
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	label.ZIndex = 2
	label.Parent = gui
	return label
end

local function vector(v)
	return { v.X, v.Y, v.Z }
end

local function color(c)
	return { c.R, c.G, c.B }
end

local function placement(element)
	local gui = element.Parent
	local host = gui.Parent
	return {
		face = gui.Face.Name,
		position = { element.Position.X.Scale, element.Position.Y.Scale },
		extent = { element.Size.X.Scale, element.Size.Y.Scale },
		size = vector(host.Size),
		cframe = { host.CFrame:GetComponents() },
	}
end

function Kit.describe(root)
	local parts, lights, texts, panels = {}, {}, {}, {}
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
			local entry = placement(d)
			entry.text = d.Text
			entry.color = color(d.TextColor3)
			entry.align = d.TextXAlignment.Name
			table.insert(texts, entry)
		elseif d:IsA("Frame") then
			local entry = placement(d)
			local stroke = d:FindFirstChildOfClass("UIStroke")
			entry.fill = color(d.BackgroundColor3)
			entry.transparency = d.BackgroundTransparency
			entry.stroke = if stroke then color(stroke.Color) else nil
			entry.thickness = if stroke then stroke.Thickness / Kit.PIXELS_PER_STUD else nil
			table.insert(panels, entry)
		end
	end
	return { parts = parts, lights = lights, texts = texts, panels = panels }
end

return Kit
