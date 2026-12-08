--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AmbienceConfig = require(ReplicatedStorage.Config.AmbienceConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)

local RAIN_TEXTURE = "rbxasset://textures/particles/SquareParticle.png"

local rainPart: Part? = nil

local AmbienceController = {}

local function createRain(): Part
	local emitterPart = Instance.new("Part")
	emitterPart.Name = "ClientRain"
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(AmbienceConfig.RAIN_AREA, 1, AmbienceConfig.RAIN_AREA)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = RAIN_TEXTURE
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Rate = AmbienceConfig.RAIN_RATE
	emitter.Lifetime = NumberRange.new(0.5, 0.7)
	emitter.Speed = NumberRange.new(80, 100)
	emitter.SpreadAngle = Vector2.new(2, 2)
	emitter.Size = NumberSequence.new(0.06)
	emitter.Squash = NumberSequence.new(2.6)
	emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.55),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(170, 182, 196))
	emitter.LightInfluence = 1
	emitter.LightEmission = 0.1
	emitter.Parent = emitterPart

	emitterPart.Parent = Workspace
	return emitterPart
end

local function loopSound(id: string, volume: number, parent: Instance): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = volume
	sound.Parent = parent
	sound:Play()
	return sound
end

local function attachSignal(instance: Instance)
	local anchor = if instance:IsA("BasePart") then instance else instance:FindFirstChildWhichIsA("BasePart", true)
	if not anchor or anchor:FindFirstChild("SignalLoop") then
		return
	end
	local sound = loopSound(AmbienceConfig.SIGNAL_SOUND_ID, AmbienceConfig.SIGNAL_VOLUME, anchor)
	if sound then
		sound.Name = "SignalLoop"
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMaxDistance = AmbienceConfig.SIGNAL_MAX_DISTANCE
	end
end

function AmbienceController.start()
	if AmbienceConfig.RAIN_ENABLED then
		rainPart = createRain()
		RunService.RenderStepped:Connect(function()
			local camera = Workspace.CurrentCamera
			local emitterPart = rainPart
			if camera and emitterPart then
				emitterPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, AmbienceConfig.RAIN_HEIGHT, 0))
			end
		end)
	end

	loopSound(AmbienceConfig.RAIN_SOUND_ID, AmbienceConfig.RAIN_VOLUME, SoundService)
	loopSound(AmbienceConfig.AMBIENT_SOUND_ID, AmbienceConfig.AMBIENT_VOLUME, SoundService)

	if AmbienceConfig.SIGNAL_SOUND_ID ~= "" then
		CollectionService:GetInstanceAddedSignal(Tags.SIGNAL_SOURCE):Connect(attachSignal)
		for _, instance in CollectionService:GetTagged(Tags.SIGNAL_SOURCE) do
			attachSignal(instance)
		end
	end
end

return AmbienceController
