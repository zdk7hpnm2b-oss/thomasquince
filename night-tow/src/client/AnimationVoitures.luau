--!strict
--[[
	AnimationVoitures : le treuil, la livraison, les feux de détresse et les roues des voitures.
	Dessiné sur chaque écran, donc parfaitement fluide.
	Important : on n'écrit JAMAIS après la fin prévue. Le serveur attend un peu plus longtemps
	que nous, sinon notre dernière image effacerait la vraie position de la voiture.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attelage = require(Partage.Attelage)
local Config = require(Partage.Config)

local Animation = {}

local ALLUME, ETEINT = Color3.fromRGB(255, 160, 40), Color3.fromRGB(96, 56, 26)

type Suivi = { etat: string, depart: CFrame, tourne: number, feux: { BasePart }, lueur: Light?, allume: boolean? }
local suivis: { [Model]: Suivi } = {}

local function depanneuseDe(id: any): BasePart?
	for _, m in CollectionService:GetTagged("Depanneuse") do
		if m:IsA("Model") and m:GetAttribute("Proprietaire") == id then
			return m.PrimaryPart
		end
	end
	return nil
end

local function confettis(position: Vector3)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = position
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(14, 28)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = Vector3.new(0, -30, 0)
	e.Size = NumberSequence.new(0.9)
	e.LightEmission = 0.8
	e.Color = ColorSequence.new(Color3.fromRGB(255, 206, 84), Color3.fromRGB(110, 230, 160))
	e.Parent = p
	p.Parent = Workspace
	e:Emit(36)
	task.delay(2, function()
		p:Destroy()
	end)
end

local function animer(modele: Model, chassis: BasePart, dt: number, maintenant: number, oeil: Vector3)
	local s = suivis[modele]
	local etat = modele:GetAttribute("Etat")
	if not s then
		local nouveau: Suivi = { etat = "", depart = modele:GetPivot(), tourne = 0, feux = {}, lueur = nil, allume = nil }
		s = nouveau
		suivis[modele] = s
	end
	if etat ~= s.etat then
		s.etat = if type(etat) == "string" then etat else ""
		s.depart = modele:GetPivot()
		if s.etat == "livree" and (chassis.Position - oeil).Magnitude < 200 then
			confettis(chassis.Position + Vector3.new(0, 3, 0))
		end
	end

	local debut = modele:GetAttribute("Debut")
	if etat == "treuil" and type(debut) == "number" then
		local a = (maintenant - debut) / (tonumber(modele:GetAttribute("Duree")) or 2.4)
		local cd = depanneuseDe(modele:GetAttribute("Par"))
		if cd and a < 1 then
			modele:PivotTo(Attelage.trajet(s.depart, cd.CFrame, Attelage.longueur(modele), math.max(a, 0)))
		end
	elseif etat == "livree" and type(debut) == "number" then
		local a = (maintenant - debut) / Config.Livraison.Duree
		if a < 1 then -- elle s'envole en tournant, comme aspirée par le garage
			a = math.max(a, 0)
			modele:PivotTo(CFrame.new(0, 60 * a * a * a, 0) * s.depart * CFrame.Angles(0, a * a * 9, 0))
		end
	end

	-- Les roues tournent quand elle est tirée
	if etat == "remorque" then
		s.tourne = (s.tourne + chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector) / 1.5 * dt) % (math.pi * 2)
		for _, axe in chassis:GetChildren() do
			if axe:IsA("Motor6D") and axe.Name == "Roue" then
				axe.Transform = CFrame.Angles(-s.tourne, 0, 0)
			end
		end
	end

	-- Feux de détresse (rangés une seule fois ; refaits si la voiture revient de loin)
	if #s.feux == 0 or not s.feux[1].Parent then
		s.feux = {}
		for _, d in modele:GetChildren() do
			if d:IsA("BasePart") and d:GetAttribute("Clignote") then
				table.insert(s.feux, d)
			end
		end
		s.lueur = chassis:FindFirstChildWhichIsA("Light")
		s.allume = nil
	end
	local allume = maintenant % 1 < 0.5
	if allume ~= s.allume then
		s.allume = allume
		for _, p in s.feux do
			p.Color = if allume then ALLUME else ETEINT
		end
		if s.lueur then
			s.lueur.Enabled = allume and etat == "libre"
		end
	end
end

function Animation.demarrer()
	CollectionService:GetInstanceRemovedSignal("Voiture"):Connect(function(m)
		if m:IsA("Model") then
			suivis[m] = nil
		end
	end)
	RunService.PreSimulation:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera or not Players.LocalPlayer then
			return
		end
		local oeil, maintenant = camera.CFrame.Position, Workspace:GetServerTimeNow()
		for _, m in CollectionService:GetTagged("Voiture") do
			local chassis = m:IsA("Model") and m.PrimaryPart
			if chassis and m:IsA("Model") and (chassis.Position - oeil).Magnitude < 420 then
				animer(m, chassis, dt, maintenant, oeil)
			end
		end
	end)
end

return Animation
