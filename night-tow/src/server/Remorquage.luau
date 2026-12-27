--!strict
--[[
	Remorquage : le cœur du jeu, côté serveur.
	treuil (2,4 s) → voiture accrochée par une vraie articulation (BallSocket) → livraison au garage.
	Le joueur envoie seulement « treuil » : le serveur choisit la voiture et vérifie la distance,
	la vitesse et la place. La livraison, elle, est décidée ici sans rien demander au joueur.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attelage = require(Partage.Attelage)
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Route = require(Partage.Route)
local Comptes = require(script.Parent.Comptes)
local FabriqueVoiture = require(script.Parent.FabriqueVoiture)
local Joueurs = require(script.Parent.Joueurs)
local Reseau = require(script.Parent.Reseau)
local Voitures = require(script.Parent.Voitures)

local Remorquage = {}

type Prise = {
	fiche: Voitures.Fiche,
	paye: number,
	accrochee: boolean,
	joint: BallSocketConstraint?,
	cable: Beam?,
	depuis: Vector3, -- où et quand elle a été accrochée (contrôle anti-téléportation)
	heure: number,
}
local prises: { [Player]: Prise } = {}
local cibles: { [Player]: Voitures.Fiche } = {}

local function livraisons(joueur: Player): number
	local n = joueur:GetAttribute("Livraisons")
	return if type(n) == "number" then n else 0
end

local function positions(): { Vector3 }
	local liste = {}
	for _, j in Players:GetPlayers() do
		local m = Joueurs.modele(j)
		if m and m.PrimaryPart then
			table.insert(liste, m.PrimaryPart.CFrame.Position)
		end
	end
	return liste
end

local function defaire(prise: Prise)
	if prise.joint then
		prise.joint:Destroy()
	end
	if prise.cable then
		prise.cable:Destroy()
	end
end

local function basculer(modele: Model, longueur: number, levee: boolean)
	local chassis = modele.PrimaryPart
	local suspension = chassis and chassis:FindFirstChild("Suspension")
	if suspension and suspension:IsA("Motor6D") then
		suspension.C0 = CFrame.new(0, 0, longueur / 2 - 2.5) * CFrame.Angles(if levee then math.atan(1.5 / longueur) else 0, 0, 0)
	end
end

-- Abandon (joueur parti, dépanneuse perdue…) : la voiture retourne au bord de la route
function Remorquage.liberer(joueur: Player)
	cibles[joueur] = nil
	local prise = prises[joueur]
	if not prise then
		return
	end
	prises[joueur] = nil
	defaire(prise)
	basculer(prise.fiche.modele, prise.fiche.longueur, false)
	Voitures.poser(prise.fiche, positions())
end

-- Fin du treuil : la voiture est posée derrière, articulée, et confiée au conducteur
local function accrocher(joueur: Player, prise: Prise)
	local depanneuse = Joueurs.modele(joueur)
	local cd = depanneuse and depanneuse.PrimaryPart
	if prises[joueur] ~= prise or not depanneuse or not cd then
		return -- (« liberer » s'en est déjà occupé)
	end
	local f = prise.fiche
	local cv = f.modele.PrimaryPart :: BasePart
	f.modele:PivotTo(Attelage.cible(cd.CFrame, f.longueur))
	basculer(f.modele, f.longueur, true)

	local joint = Instance.new("BallSocketConstraint")
	joint.Name = "Attelage"
	joint.Attachment0 = cd:FindFirstChild("Crochet") :: Attachment
	joint.Attachment1 = cv:FindFirstChild("Anneau") :: Attachment
	joint.Parent = cd
	prise.joint = joint
	cv.Anchored = false
	cv.AssemblyLinearVelocity = Vector3.zero
	cv.AssemblyAngularVelocity = Vector3.zero
	for _, c in { cd, cv } do
		local ok, erreur = pcall(function()
			c:SetNetworkOwner(joueur)
		end)
		if not ok then
			warn("[Remorquage] conduite non donnée : " .. tostring(erreur))
		end
	end
	prise.accrochee = true
	prise.depuis = cd.CFrame.Position
	prise.heure = os.clock()
	f.modele:SetAttribute("Etat", "remorque")
	depanneuse:SetAttribute("Treuil", nil)
end

local parametres = OverlapParams.new()
parametres.FilterType = Enum.RaycastFilterType.Exclude
parametres.CollisionGroup = "Voiture"
parametres.RespectCanCollide = true

local function placeDerriere(depanneuse: CFrame, f: Voitures.Fiche): boolean
	parametres.FilterDescendantsInstances = { f.modele }
	local largeur: number = (Config.Voitures :: any)[f.genre].Largeur
	local zone = Attelage.cible(depanneuse, f.longueur) * CFrame.new(0, 0.6, 0)
	return #Workspace:GetPartBoundsInBox(zone, Vector3.new(largeur, 3.4, f.longueur), parametres) == 0
end

function Remorquage.treuil(joueur: Player)
	local depanneuse = Joueurs.modele(joueur)
	local cd = depanneuse and depanneuse.PrimaryPart
	if not depanneuse or not cd or prises[joueur] or not Joueurs.auVolant(joueur) then
		return
	end
	local T = Config.Treuil
	local duree, portee = Economie.treuil(Economie.niveau(joueur:GetAttribute("NiveauTreuil")))
	local f = Voitures.proche(cd.CFrame.Position, portee)
	if not f then
		Reseau.dire(joueur, "refus", "REFUS_LOIN")
		return
	elseif cd.AssemblyLinearVelocity.Magnitude > T.VitesseMax + 2 then -- (+2 : petit retard du réseau)
		Reseau.dire(joueur, "refus", "REFUS_VITE")
		return
	elseif not placeDerriere(cd.CFrame, f) then
		Reseau.dire(joueur, "refus", "REFUS_PLACE")
		return
	end

	local cable = Instance.new("Beam")
	cable.Name = "Cable"
	cable.Attachment0 = cd:FindFirstChild("Poulie") :: Attachment
	cable.Attachment1 = (f.modele.PrimaryPart :: BasePart):FindFirstChild("Nez") :: Attachment
	cable.Width0, cable.Width1 = 0.22, 0.22
	cable.Color = ColorSequence.new(Color3.fromRGB(214, 216, 222))
	cable.FaceCamera = true
	cable.Segments = 1
	cable.Transparency = NumberSequence.new(0)
	cable.Parent = cd

	local prise: Prise = { fiche = f, paye = Economie.paye(f.genre, f.s), accrochee = false, joint = nil, cable = cable, depuis = cd.CFrame.Position, heure = os.clock() }
	prises[joueur] = prise
	cibles[joueur] = nil
	FabriqueVoiture.groupe(f.modele, "Voiture")
	f.modele:SetAttribute("Par", joueur.UserId)
	f.modele:SetAttribute("Debut", Workspace:GetServerTimeNow())
	f.modele:SetAttribute("Duree", duree)
	f.modele:SetAttribute("Etat", "treuil")
	depanneuse:SetAttribute("Treuil", true) -- (le conducteur ne peut pas partir pendant ce temps)
	task.delay(duree + T.Marge, function()
		local ok, erreur = pcall(accrocher, joueur, prise)
		if not ok then
			warn("[Remorquage] treuil : " .. tostring(erreur))
			depanneuse:SetAttribute("Treuil", nil) -- jamais bloqué
			Remorquage.liberer(joueur)
		end
	end)
end

function Remorquage.dansLaZone(p: Vector3): boolean
	local C = Config.Carte
	return math.abs(p.X) < C.LivraisonDemiX and p.Z > C.LivraisonZ1 and p.Z < C.LivraisonZ2
end

local function livrer(joueur: Player, prise: Prise)
	prises[joueur] = nil
	defaire(prise)
	local f = prise.fiche
	local chassis = f.modele.PrimaryPart :: BasePart
	chassis.Anchored = true
	f.modele:SetAttribute("Debut", Workspace:GetServerTimeNow())
	f.modele:SetAttribute("Etat", "livree")
	Comptes.livraison(joueur, prise.paye)
	Reseau.dire(joueur, "livree", prise.paye)
	task.delay(Config.Livraison.Duree + Config.Treuil.Marge, function()
		basculer(f.modele, f.longueur, false)
		Voitures.poser(f, positions())
	end)
end

-- La prochaine voiture : devant soi sur la route, un peu plus loin de temps en temps pour varier
local function choisir(joueur: Player, position: Vector3): Voitures.Fiche?
	local ici = Route.plusProche(position)
	local liste: { { f: Voitures.Fiche, d: number } } = {}
	for _, f in Voitures.fiches do
		local prise = not Voitures.libre(f)
		for autre, c in cibles do
			prise = prise or (autre ~= joueur and c == f)
		end
		if not prise then
			table.insert(liste, { f = f, d = (f.s - ici) % Route.LONGUEUR })
		end
	end
	table.sort(liste, function(a: { f: Voitures.Fiche, d: number }, b: { f: Voitures.Fiche, d: number })
		return a.d < b.d
	end)
	local rang = livraisons(joueur) % 3 + 1
	local choix = liste[math.min(rang, #liste)]
	return if choix then choix.f else nil
end

local function poserObjectif(joueur: Player, sorte: string?, genre: string?, s: number?, position: Vector3?)
	joueur:SetAttribute("ObjectifGenre", genre)
	joueur:SetAttribute("ObjectifS", s)
	joueur:SetAttribute("ObjectifPosition", position)
	joueur:SetAttribute("Objectif", sorte)
end

-- Un passage (5 fois par seconde) : livraisons, voitures perdues, objectifs
function Remorquage.passage()
	for _, joueur in Players:GetPlayers() do
		local depanneuse = Joueurs.modele(joueur)
		local cd = depanneuse and depanneuse.PrimaryPart
		if cd then
			local p = cd.CFrame.Position
			local prise = prises[joueur]
			if prise and prise.accrochee then
				local cv = prise.fiche.modele.PrimaryPart
				local ecart = if cv then (cv.CFrame.Position - p).Magnitude else math.huge
				if not cv or not (ecart < 60) or cv.CFrame.Position.Y < -40 then
					Remorquage.liberer(joueur) -- décrochée ou perdue : elle retourne sur la route
				elseif Remorquage.dansLaZone(p) and cd.AssemblyLinearVelocity.Magnitude < Config.Livraison.VitesseMax then
					-- Arrivée trop tôt pour être honnête ? On attend le temps minimum, sans rien dire
					local minimum = (p - prise.depuis).Magnitude / (Config.Depanneuse.VitesseMax * 1.5)
					if os.clock() - prise.heure >= minimum then
						livrer(joueur, prise)
					end
				end
			end
			if prises[joueur] then
				poserObjectif(joueur, "garage", nil, 0, Vector3.new(0, 0, Config.Carte.LivraisonZ1 + 12))
			else
				local cible = cibles[joueur]
				if not cible or not Voitures.libre(cible) then
					cible = choisir(joueur, p)
					cibles[joueur] = cible :: any
				end
				if cible then
					poserObjectif(joueur, "voiture", cible.genre, cible.s, (cible.modele.PrimaryPart :: BasePart).CFrame.Position)
				else
					poserObjectif(joueur, nil, nil, nil, nil)
				end
			end
		end
	end
end

function Remorquage.demarrer()
	Reseau.quand("treuil", Remorquage.treuil)
	Joueurs.quandPerdue(Remorquage.liberer)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local ok, erreur = pcall(Remorquage.passage)
			if not ok then
				warn("[Remorquage] " .. tostring(erreur))
			end
		end
	end)
end

return Remorquage
