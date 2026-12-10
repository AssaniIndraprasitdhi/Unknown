--!strict
-- Dark, minimal UI for the lobby hall: near-black cards with an amber edge, light text, amber for the
-- primary action and selection (same amber as the hall signs and neon).

local Workspace = game:GetService("Workspace")

local UI = require(script.Parent.Parent.Components.UI)

local REFERENCE_HEIGHT = 760
local MIN_SCALE = 0.7

local LobbyTheme = {}

LobbyTheme.Color = table.freeze({
	Surface = Color3.fromRGB(17, 17, 19),
	Sunken = Color3.fromRGB(30, 30, 34),
	Line = Color3.fromRGB(62, 62, 68),
	Edge = Color3.fromRGB(190, 120, 44),
	Text = Color3.fromRGB(238, 235, 230),
	Muted = Color3.fromRGB(138, 140, 146),
	Accent = Color3.fromRGB(255, 170, 60),
	OnAccent = Color3.fromRGB(22, 16, 8),
	Danger = Color3.fromRGB(240, 96, 78),
})

LobbyTheme.Font = table.freeze({
	Regular = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium),
	Bold = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold),
})

local Color = LobbyTheme.Color

local function merge(defaults: { [string]: any }, props: { [string]: any }): { [string]: any }
	for key, value in props do
		defaults[key] = value
	end
	return defaults
end

function LobbyTheme.corner(parent: Instance, radius: number)
	UI.create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

function LobbyTheme.stroke(parent: Instance, color: Color3, thickness: number?): UIStroke
	return UI.create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

function LobbyTheme.card(props: { [string]: any }, children: { any }?): Frame
	local card = UI.create(
		"Frame",
		merge({ BackgroundColor3 = Color.Surface, BackgroundTransparency = 0.04, BorderSizePixel = 0 }, props),
		children
	)
	LobbyTheme.corner(card, 14)
	LobbyTheme.stroke(card, Color.Edge, 1.5)
	return card
end

function LobbyTheme.text(props: { [string]: any }): TextLabel
	return UI.create(
		"TextLabel",
		merge({
			BackgroundTransparency = 1,
			FontFace = LobbyTheme.Font.Regular,
			TextColor3 = Color.Text,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, props)
	)
end

function LobbyTheme.caption(text: string, props: { [string]: any }?): TextLabel
	return LobbyTheme.text(merge({
		Text = text,
		FontFace = LobbyTheme.Font.Bold,
		TextColor3 = Color.Muted,
		TextSize = 11,
	}, props or {}))
end

function LobbyTheme.accentBar(props: { [string]: any }): Frame
	local bar = UI.create(
		"Frame",
		merge({ BackgroundColor3 = Color.Accent, BorderSizePixel = 0, Size = UDim2.fromOffset(28, 3) }, props)
	)
	LobbyTheme.corner(bar, 2)
	return bar
end

-- kind "primary": amber fill; "secondary": dark with a line border. Toggle state with setSelected.
function LobbyTheme.button(kind: string, props: { [string]: any }): TextButton
	local button = UI.create(
		"TextButton",
		merge({
			BorderSizePixel = 0,
			AutoButtonColor = true,
			FontFace = LobbyTheme.Font.Bold,
			TextSize = 13,
		}, props)
	)
	LobbyTheme.corner(button, 10)
	LobbyTheme.stroke(button, Color.Line)
	LobbyTheme.setSelected(button, kind == "primary")
	return button
end

function LobbyTheme.setSelected(button: TextButton, selected: boolean)
	button.BackgroundColor3 = if selected then Color.Accent else Color.Sunken
	button.TextColor3 = if selected then Color.OnAccent else Color.Text
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = if selected then 1 else 0
	end
end

-- Shrinks a panel on short screens (phones) so it never covers most of the view.
function LobbyTheme.autoScale(object: GuiObject)
	local scale = UI.create("UIScale", { Parent = object })
	local connection: RBXScriptConnection? = nil
	local function watch()
		if connection then
			connection:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local function update()
			scale.Scale = math.clamp(camera.ViewportSize.Y / REFERENCE_HEIGHT, MIN_SCALE, 1)
		end
		connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
		update()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	watch()
end

return LobbyTheme
