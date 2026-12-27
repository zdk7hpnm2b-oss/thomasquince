--!strict
--[[
	Animation : roues, cabine qui penche et gyrophares, pour toutes les dépanneuses proches.
	Seulement pour les yeux : calculé sur chaque écran, rien ne passe par le serveur.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Conduite = require(script.Parent.Conduite)

local Animation = {}

local D = Config.Depanneuse
local PORTEE, RAYON, EMPATTEMENT = 260, 1.8, 13.4
local ALLUME, ETEINT = Color3.fromRGB(255, 160, 40), Color3.fromRGB(110, 58, 20)

type Suivi = {
	tourne: number, braquage: number, roulis: number, tangage: number, vitesse: number,
	gyros: { BasePart }, cote: number,
}
local suivis: { [Model]: Suivi } = {}

local function suivre(m: Instance)
	if m:IsA("Model") then
		suivis[m] = { tourne = 0, braquage = 0, roulis = 0, tangage = 0, vitesse = 0, gyros = {}, cote = -1 }
	end
end

local function animer(modele: Model, s: Suivi, chassis: BasePart, dt: number)
	local cf = chassis.CFrame
	local vitesse = chassis.AssemblyLinearVelocity:Dot(cf.LookVector)
	local rotation = chassis.AssemblyAngularVelocity.Y
	local acceleration = (vitesse - s.vitesse) / math.max(dt, 1 / 240)
	s.vitesse = vitesse
	s.tourne = (s.tourne + vitesse / RAYON * dt) % (math.pi * 2)

	-- Mes roues suivent mon volant ; celles des autres se devinent d'après leur virage
	local braquage = if modele == Conduite.modele then -Conduite.volant * 0.5
		elseif math.abs(vitesse) > 2 then math.clamp(math.atan(rotation * EMPATTEMENT / vitesse), -0.5, 0.5)
		else 0
	local doux = 1 - math.exp(-10 * dt)
	s.braquage += (braquage - s.braquage) * doux
	local mou = 1 - math.exp(-5 * dt)
	-- Dans un virage à gauche (rotation positive), la cabine penche vers la droite
	s.roulis += (math.clamp(-rotation * vitesse / 45, -1, 1) * math.rad(D.Roulis) - s.roulis) * mou
	s.tangage += (math.clamp(acceleration / 45, -1, 1) * math.rad(D.Tangage) - s.tangage) * mou

	for _, axe in chassis:GetChildren() do
		if axe:IsA("Motor6D") then
			if axe.Name == "Suspension" then
				axe.Transform = CFrame.Angles(s.tangage, 0, s.roulis)
			elseif string.sub(axe.Name, 1, 6) == "RoueAv" then
				axe.Transform = CFrame.Angles(0, s.braquage, 0) * CFrame.Angles(-s.tourne, 0, 0)
			else
				axe.Transform = CFrame.Angles(-s.tourne, 0, 0)
			end
		end
	end

	-- Les deux gyrophares s'allument chacun leur tour
	if #s.gyros == 0 then
		for _, d in modele:GetChildren() do
			if d.Name == "Gyrophare" and d:IsA("BasePart") then
				table.insert(s.gyros, d)
			end
		end
	end
	local cote = math.floor(os.clock() * 3) % 2
	if cote ~= s.cote then
		s.cote = cote
		for _, g in s.gyros do
			g.Color = if g:GetAttribute("Cote") == cote then ALLUME else ETEINT
		end
	end
end

function Animation.demarrer()
	CollectionService:GetInstanceAddedSignal("Depanneuse"):Connect(suivre)
	CollectionService:GetInstanceRemovedSignal("Depanneuse"):Connect(function(m)
		if m:IsA("Model") then
			suivis[m] = nil
		end
	end)
	for _, m in CollectionService:GetTagged("Depanneuse") do
		suivre(m)
	end
	RunService.PreSimulation:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local oeil = camera.CFrame.Position
		for modele, s in suivis do
			local chassis = modele.PrimaryPart
			if chassis and (chassis.Position - oeil).Magnitude < PORTEE then
				animer(modele, s, chassis, dt)
			end
		end
	end)
end

return Animation
