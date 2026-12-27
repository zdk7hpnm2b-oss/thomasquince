--!strict
--[[
	Conduite : fait rouler MA dépanneuse. Mon écran calcule la physique (le serveur m'en a donné
	la conduite) : le volant répond sans aucun retard. Les calculs sont dans Partage/ModeleConduite.
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Attelage = require(Partage.Attelage)
local Economie = require(Partage.Economie)
local ModeleConduite = require(Partage.ModeleConduite)
local Route = require(Partage.Route)
local Commandes = require(script.Parent.Commandes)
local Ecran = require(script.Parent.Ecran)

local Conduite = {}

local joueur = Players.LocalPlayer
local HAUTEUR = Attelage.HAUTEUR_DEPANNEUSE

Conduite.modele = nil :: Model? -- ma dépanneuse, quand je suis au volant
Conduite.voiture = nil :: Model? -- la voiture que je remorque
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

local function maVoiture(): Model?
	for _, m in CollectionService:GetTagged("Voiture") do
		if m:GetAttribute("Etat") == "remorque" and m:GetAttribute("Par") == joueur.UserId and m:IsA("Model") then
			local chassis = m.PrimaryPart
			return if chassis and not chassis.Anchored then m else nil
		end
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
	if not modele or not chassis or modele:GetAttribute("Treuil") or maintenant - dernierPose < Config.Redresser.Attente then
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
	local voiture = Conduite.voiture
	local cv = voiture and voiture.PrimaryPart
	if voiture and cv then -- la voiture remorquée revient avec, bien dans l'axe
		voiture:PivotTo(Attelage.cible(cible, Attelage.longueur(voiture)))
		cv.AssemblyLinearVelocity = Vector3.zero
		cv.AssemblyAngularVelocity = Vector3.zero
	end
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	etat = ModeleConduite.nouveau()
end

-- La voiture remorquée : on lui donne exactement la vitesse du crochet. L'articulation n'a presque
-- plus rien à corriger, donc aucune secousse ; et les murs peuvent quand même l'arrêter.
local function tirer(voiture: Model, avant: Vector3, vitesse: Vector3, vAvant: number, rotation: number)
	local cv = voiture.PrimaryPart
	local nez = cv and aPlat(cv.CFrame.LookVector)
	if not cv or not nez then
		return
	end
	local longueur: number = Attelage.longueur(voiture)
	local angle = math.atan2(-nez.X, -nez.Z) - math.atan2(-avant.X, -avant.Z)
	angle = (angle + math.pi) % (2 * math.pi) - math.pi
	local timon = Attelage.BARRE + longueur - 2.5
	local r = ModeleConduite.remorque(angle, vAvant, rotation, Attelage.CROCHET_Z, timon)
	-- vitesse d'un point qui tourne : (rotation × bras)
	local bras = -avant * Attelage.CROCHET_Z
	local crochet = vitesse + Vector3.new(rotation * bras.Z, 0, -rotation * bras.X)
	local bras2 = -nez * (Attelage.BARRE + longueur / 2)
	local v = crochet + Vector3.new(r * bras2.Z, 0, -r * bras2.X)
	cv.AssemblyLinearVelocity = Vector3.new(v.X, cv.AssemblyLinearVelocity.Y, v.Z)
	cv.AssemblyAngularVelocity = Vector3.new(0, r, 0)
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
	local occupe = modele ~= nil and modele:GetAttribute("Treuil") == true
	if occupe then
		gaz, volant = 0, 0 -- le treuil travaille : on ne bouge pas
	end
	Conduite.gaz = gaz
	local voiture = if modele then maVoiture() else nil
	Conduite.voiture = voiture
	local genre = voiture and (Config.Voitures :: any)[voiture:GetAttribute("Genre") or ""]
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

	local vitesseMoteur, forceMoteur = Economie.moteur(Economie.niveau(joueur:GetAttribute("NiveauMoteur")))
	local vAvant, vCote, rotation = ModeleConduite.avancer(etat, {
		dt = dt,
		gaz = gaz,
		volant = volant,
		avant = vitesse:Dot(avant),
		cote = vitesse:Dot(cote),
		auSol = sol ~= nil,
		surRoute = sol ~= nil and sol.Instance:GetAttribute("Route") == true,
		tactile = Ecran.TACTILE,
		vitesseMoteur = vitesseMoteur,
		forceMoteur = forceMoteur,
		charge = if genre then genre.Charge else 1,
	})
	if occupe then
		vAvant *= math.exp(-8 * dt)
	end
	-- La hauteur (Y) reste à la gravité ; AlignOrientation s'occupe de garder la dépanneuse droite
	chassis.AssemblyLinearVelocity = avant * vAvant + cote * vCote + Vector3.new(0, vitesse.Y, 0)
	chassis.AssemblyAngularVelocity = Vector3.new(0, rotation, 0)
	if voiture then
		tirer(voiture, avant, avant * vAvant + cote * vCote, vAvant, rotation)
	end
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
