--[[ L'AMBIANCE : la lumière, la brume et la neige changent avec le lieu, sur l'écran de ce joueur seulement. ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local air = Lighting:WaitForChild("Atmosphere")
local couleurs = Lighting:WaitForChild("ColorCorrectionEffect")
local depart = { heure = Lighting.ClockTime, teinte = couleurs.TintColor, brume = air.Color, densite = air.Density }

-- La neige : un nuage de flocons qui suit la caméra
local nuage = Instance.new("Part")
nuage.Name, nuage.Size, nuage.Transparency = "Neige", Vector3.new(90, 1, 90), 1
nuage.Anchored, nuage.CanCollide, nuage.CanQuery, nuage.CanTouch, nuage.CastShadow = true, false, false, false, false
local flocons = Instance.new("ParticleEmitter")
flocons.Texture = "rbxasset://textures/particles/sparkles_main.dds"
flocons.Color = ColorSequence.new(Color3.new(1, 1, 1))
flocons.Size, flocons.Transparency = NumberSequence.new(0.22), NumberSequence.new(0.15)
flocons.Lifetime, flocons.Speed, flocons.Rate = NumberRange.new(5, 7), NumberRange.new(5, 8), if UserInputService.TouchEnabled then 45 else 110
flocons.EmissionDirection, flocons.SpreadAngle = Enum.NormalId.Bottom, Vector2.new(18, 18)
flocons.LightInfluence, flocons.Enabled = 1, false
flocons.Parent = nuage
nuage.Parent = workspace

local ici, neige = nil, false
ReplicatedStorage:WaitForChild("Etat").OnClientEvent:Connect(function(etat)
	if etat.decor == ici then return end
	ici = etat.decor
	local l = ici and C.Lieux[C.LIEU[ici]]
	Lighting.ClockTime = l and l.heure or depart.heure
	couleurs.TintColor = if l and l.teinte then C.RGB(l.teinte) else depart.teinte
	air.Color = if l and l.brume then C.RGB(l.brume) else depart.brume
	air.Density = l and l.densite or depart.densite
	neige = l ~= nil and l.neige == true
	if not neige then flocons.Enabled = false end
end)
while true do
	task.wait(0.2)
	if neige then
		flocons.Enabled = workspace:FindFirstChild("Cabine") == nil -- il ne neige pas dans la voiture
		nuage.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 26, 0))
	end
end
