--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local MissionConfig = require(ReplicatedStorage.Config.MissionConfig)
local UI = require(script.Parent.Parent.Components.UI)

local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PANEL_WIDTH = 380

local player = Players.LocalPlayer

local group: CanvasGroup

local BriefingController = {}

local function setVisible(visible: boolean)
	if visible then
		group.Visible = true
	end
	local tween = TweenService:Create(group, FADE, { GroupTransparency = if visible then 0 else 1 })
	tween.Completed:Once(function()
		if group.GroupTransparency >= 1 then
			group.Visible = false
		end
	end)
	tween:Play()
end

function BriefingController.init()
	local mission = MissionConfig.Missions[MissionConfig.ACTIVE_MISSION]
	assert(mission, `Unknown mission '{MissionConfig.ACTIVE_MISSION}'`)

	local children: { Instance } = {
		UI.create("UIPadding", {
			PaddingTop = UDim.new(0, 18),
			PaddingBottom = UDim.new(0, 18),
			PaddingLeft = UDim.new(0, 18),
			PaddingRight = UDim.new(0, 18),
		}),
		UI.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}),
		UI.label({
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 16),
			Text = "MISSION BRIEFING  //  CLASSIFIED",
			TextColor3 = UI.Theme.Danger,
			TextSize = 13,
		}),
		UI.label({
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 24),
			Text = mission.codename,
			FontFace = UI.Theme.FontBold,
			TextSize = 20,
		}),
		UI.label({
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 16),
			Text = mission.location,
			TextColor3 = UI.Theme.Muted,
			TextSize = 13,
		}),
		UI.label({
			LayoutOrder = 4,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = mission.summary,
			TextSize = 14,
			LineHeight = 1.15,
		}),
		UI.label({
			LayoutOrder = 5,
			Size = UDim2.new(1, 0, 0, 18),
			Text = "OBJECTIVES",
			TextColor3 = UI.Theme.Accent,
			FontFace = UI.Theme.FontBold,
			TextSize = 14,
		}),
	}
	for index, objective in mission.objectives do
		table.insert(
			children,
			UI.label({
				LayoutOrder = 5 + index,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = `{string.format("%02d", index)}   {objective}`,
				TextSize = 14,
			})
		)
	end

	group = UI.create("CanvasGroup", {
		Name = "Briefing",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -24, 0.5, 0),
		Size = UDim2.fromOffset(PANEL_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = UI.Theme.Panel,
		BackgroundTransparency = UI.Theme.PanelTransparency,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
	}, children)
	UI.create("UICorner", { CornerRadius = UDim.new(0, 4), Parent = group })
	UI.create("UIStroke", { Color = UI.Theme.Stroke, Thickness = 1, Parent = group })

	UI.create("ScreenGui", {
		Name = "BriefingGui",
		ResetOnSpawn = false,
		Parent = player:FindFirstChildOfClass("PlayerGui"),
	}, { group })
end

function BriefingController.start()
	player:GetAttributeChangedSignal(Attributes.PARTY_LIFT):Connect(function()
		setVisible(player:GetAttribute(Attributes.PARTY_LIFT) ~= nil)
	end)
	if player:GetAttribute(Attributes.PARTY_LIFT) ~= nil then
		setVisible(true)
	end
end

return BriefingController
