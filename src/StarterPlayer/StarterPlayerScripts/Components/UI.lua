--!strict

local UI = {}

UI.Theme = table.freeze({
	Panel = Color3.fromRGB(14, 17, 19),
	PanelTransparency = 0.15,
	Stroke = Color3.fromRGB(58, 66, 70),
	Text = Color3.fromRGB(222, 228, 230),
	Muted = Color3.fromRGB(128, 140, 146),
	Accent = Color3.fromRGB(226, 172, 62),
	Danger = Color3.fromRGB(204, 70, 60),
	Font = Font.fromEnum(Enum.Font.RobotoMono),
	FontBold = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold),
})

function UI.create(className: string, props: { [string]: any }, children: { any }?): any
	local instance = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(instance :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function UI.panel(props: { [string]: any }, children: { any }?): Frame
	local merged = {
		BackgroundColor3 = UI.Theme.Panel,
		BackgroundTransparency = UI.Theme.PanelTransparency,
		BorderSizePixel = 0,
	}
	for key, value in props do
		merged[key] = value
	end
	local frame = UI.create("Frame", merged, children)
	UI.create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = frame })
	UI.create("UIStroke", { Color = UI.Theme.Stroke, Thickness = 1, Parent = frame })
	return frame
end

function UI.label(props: { [string]: any }): TextLabel
	local merged = {
		BackgroundTransparency = 1,
		FontFace = UI.Theme.Font,
		TextColor3 = UI.Theme.Text,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}
	for key, value in props do
		merged[key] = value
	end
	return UI.create("TextLabel", merged)
end

function UI.button(props: { [string]: any }): TextButton
	local merged = {
		BackgroundColor3 = UI.Theme.Stroke,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		FontFace = UI.Theme.FontBold,
		TextColor3 = UI.Theme.Text,
		TextSize = 14,
	}
	for key, value in props do
		merged[key] = value
	end
	local button = UI.create("TextButton", merged)
	UI.create("UICorner", { CornerRadius = UDim.new(0, 3), Parent = button })
	return button
end

return UI
