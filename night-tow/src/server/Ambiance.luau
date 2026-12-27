--!strict
-- Ambiance : la nuit, le brouillard et la lune.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)

local Ambiance = {}

function Ambiance.installer()
	local A = Config.Ambiance
	Lighting.ClockTime = A.Heure
	Lighting.Brightness = A.Lumiere
	Lighting.Ambient = A.Ambiant
	Lighting.OutdoorAmbient = A.AmbiantExterieur
	Lighting.ExposureCompensation = A.Exposition
	Lighting.EnvironmentDiffuseScale = 0.3
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true

	local brume = Instance.new("Atmosphere")
	brume.Name = "Brume"
	brume.Density = A.Brouillard
	brume.Offset = 0
	brume.Color = A.CouleurBrouillard
	brume.Decay = A.CouleurBrouillard
	brume.Haze = 2
	brume.Glare = 0
	brume.Parent = Lighting
end

return Ambiance
