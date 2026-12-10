--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local MissionConfig = require(ReplicatedStorage.Config.MissionConfig)
local LobbyTheme = require(script.Parent.Parent.LobbyComponents.LobbyTheme)
local UI = require(script.Parent.Parent.Components.UI)

local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PANEL_WIDTH = 360

local Color, Fonts = LobbyTheme.Color, LobbyTheme.Font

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
			PaddingTop = UDim.new(0, 22),
			PaddingBottom = UDim.new(0, 22),
			PaddingLeft = UDim.new(0, 22),
			PaddingRight = UDim.new(0, 22),
		}),
		UI.create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		}),
		LobbyTheme.caption("MISSION BRIEFING  ·  CLASSIFIED", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 14),
			TextColor3 = Color.Danger,
		}),
		LobbyTheme.text({
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 22),
			Text = mission.codename,
			FontFace = Fonts.Bold,
			TextSize = 18,
		}),
		LobbyTheme.accentBar({ LayoutOrder = 3 }),
		LobbyTheme.text({
			LayoutOrder = 4,
			Size = UDim2.new(1, 0, 0, 16),
			Text = mission.location,
			TextColor3 = Color.Muted,
			TextSize = 12,
		}),
		LobbyTheme.text({
			LayoutOrder = 5,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = mission.summary,
			TextSize = 13,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			LineHeight = 1.2,
		}),
		LobbyTheme.caption("OBJECTIVES", { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 14) }),
	}
	for index, objective in mission.objectives do
		table.insert(
			children,
			LobbyTheme.text({
				LayoutOrder = 6 + index,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = `{string.format("%02d", index)}   {objective}`,
				TextSize = 13,
				TextWrapped = true,
				TextTruncate = Enum.TextTruncate.None,
			})
		)
	end

	group = UI.create("CanvasGroup", {
		Name = "Briefing",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 24),
		Size = UDim2.fromOffset(PANEL_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color.Surface,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
	}, children)
	LobbyTheme.corner(group, 14)
	LobbyTheme.stroke(group, Color.Edge, 1.5)
	LobbyTheme.autoScale(group)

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
