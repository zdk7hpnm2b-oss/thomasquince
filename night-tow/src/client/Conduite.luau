--!strict
--[[
	Conduite : fait rouler MA dépanneuse. Mon écran calcule la physique (le serveur m'en a donné
	la conduite) : le volant répond sans aucun retard. Les calculs sont dans Partage/ModeleConduite.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local ModeleConduite = require(Partage.ModeleConduite)
local Route = require(Partage.Route)
local Commandes = require(script.Parent.Commandes)
local Ecran = require(script.Parent.Ecran)

local Conduite = {}

local joueur = Players.LocalPlayer
local HAUTEUR = 3.1 -- (la même que dans Depanneuse, côté serveur)

Conduite.modele = nil :: Model? -- ma dépanneuse, quand je suis au volant
Conduite.vitesse = 0 -- vers l'avant (négative en marche arrière)
Conduite.gaz = 0
Conduite.volant = 0
Conduite.parcouru = 0 -- distance roulée depuis le début

local etat = ModeleConduite.nouveau()
local rayon = RaycastParams.new()
rayon.CollisionGroup = "Depanneuse" -- (ce groupe ignore les dépanneuses et les personnages)
rayon.RespectCanCollide = true
rayon.IgnoreWater = true

local function maDepanneuse(): Model?
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	local siege = humain and humain.SeatPart
	if not siege or siege:GetAttribute("Conducteur") ~= true then
		return nil
	end
	local modele = siege.Parent
	if modele and modele:IsA("Model") and modele.PrimaryPart and modele:GetAttribute("Proprietaire") == joueur.UserId then
		return modele
	end
	return nil
end

local function aPlat(v: Vector3): Vector3?
	local p = Vector3.new(v.X, 0, v.Z)
	return if p.Magnitude > 0.05 then p.Unit else nil
end

-- « Remettre droit ». Un appui : remise à plat sur place. Un 2e appui dans les 6 secondes
-- (ou trop loin de la route, ou dans l'eau) : retour sur la route.
local dernierAppui, dernierPose = -99, -99
function Conduite.redresser(surRoute: boolean?)
	local modele = Conduite.modele
	local chassis = modele and modele.PrimaryPart
	local maintenant = os.clock()
	if not modele or not chassis or maintenant - dernierPose < Config.Redresser.Attente then
		return
	end
	local p = chassis.Position
	local avant = aPlat(chassis.CFrame.LookVector) or aPlat(chassis.CFrame.UpVector) or -Vector3.zAxis
	local cible: CFrame
	if surRoute or p.Y < 0 or maintenant - dernierAppui < 6 or Route.distance(p.X, p.Z) > Config.Redresser.DistanceRoute then
		local ici = Route.repere(Route.plusProche(p), 0, HAUTEUR + 1)
		cible = if ici.LookVector:Dot(avant) < 0 then ici * CFrame.Angles(0, math.pi, 0) else ici
		dernierAppui = -99
	else
		local ici = Vector3.new(p.X, HAUTEUR + 1, p.Z)
		cible = CFrame.lookAt(ici, ici + avant)
		dernierAppui = maintenant
	end
	dernierPose = maintenant
	modele:PivotTo(cible)
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	etat = ModeleConduite.nouveau()
end

local function image(dt: number)
	local modele = maDepanneuse()
	if modele ~= Conduite.modele then
		Conduite.modele = modele
		local humain = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if modele and humain then
			humain:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) -- « Espace » ne fait pas descendre
		end
		etat = ModeleConduite.nouveau()
	end
	local gaz, volant = Commandes.lire(dt)
	Conduite.gaz = gaz
	local chassis = modele and modele.PrimaryPart
	if not chassis then
		Conduite.vitesse, Conduite.volant = 0, 0
		return
	end
	if chassis.Position.Y < Config.Redresser.HauteurChute then
		Conduite.redresser(true) -- dans la rivière : on ressort tout seul
		return
	end
	local avant = aPlat(chassis.CFrame.LookVector)
	if not avant then
		return
	end
	local cote = Vector3.new(-avant.Z, 0, avant.X)
	local vitesse = chassis.AssemblyLinearVelocity
	local sol = Workspace:Raycast(chassis.Position, Vector3.new(0, -HAUTEUR - 1.5, 0), rayon)

	local vAvant, vCote, rotation = ModeleConduite.avancer(etat, {
		dt = dt,
		gaz = gaz,
		volant = volant,
		avant = vitesse:Dot(avant),
		cote = vitesse:Dot(cote),
		auSol = sol ~= nil,
		surRoute = sol ~= nil and sol.Instance:GetAttribute("Route") == true,
		tactile = Ecran.TACTILE,
	})
	-- La hauteur (Y) reste à la gravité ; AlignOrientation s'occupe de garder la dépanneuse droite
	chassis.AssemblyLinearVelocity = avant * vAvant + cote * vCote + Vector3.new(0, vitesse.Y, 0)
	chassis.AssemblyAngularVelocity = Vector3.new(0, rotation, 0)
	Conduite.vitesse = vAvant
	Conduite.volant = etat.volant
	Conduite.parcouru += math.abs(vAvant) * math.min(dt, 0.1)
end

function Conduite.demarrer()
	Commandes.brancher(function()
		Conduite.redresser()
	end)
	RunService.Heartbeat:Connect(image)
end

return Conduite
