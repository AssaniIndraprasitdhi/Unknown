--!strict

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local AmbienceConfig = require(ReplicatedStorage.Config.AmbienceConfig)
local Tags = require(ReplicatedStorage.Shared.Tags)

local AmbienceController = {}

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
	loopSound(AmbienceConfig.AMBIENT_SOUND_ID, AmbienceConfig.AMBIENT_VOLUME, SoundService)

	if AmbienceConfig.SIGNAL_SOUND_ID ~= "" then
		CollectionService:GetInstanceAddedSignal(Tags.SIGNAL_SOURCE):Connect(attachSignal)
		for _, instance in CollectionService:GetTagged(Tags.SIGNAL_SOURCE) do
			attachSignal(instance)
		end
	end
end

return AmbienceController
