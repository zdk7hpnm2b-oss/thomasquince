--!strict
--[[
	Joueurs : chaque joueur a SA dépanneuse et est TOUJOURS au volant.
	Règle apprise sur Mall Drift : on place d'abord le personnage, puis la dépanneuse sous lui.
	Un gardien vérifie chaque seconde que personne n'est à pied, coincé ou tombé dans le vide.
]]
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Depanneuse = require(script.Parent.Depanneuse)
local Garage = require(script.Parent.Carte.Garage)

local Joueurs = {}

local PERSONNAGE = "Personnage"

type Fiche = { place: number, modele: Model?, occupe: boolean }
local fiches: { [Player]: Fiche } = {}
local dossier: Folder

local function chassisDe(fiche: Fiche): BasePart?
	local m = fiche.modele
	return if m and m.Parent then m.PrimaryPart else nil
end

local function placeLibre(): number
	for n = 1, Config.Carte.Places do
		local prise = false
		for _, f in fiches do
			prise = prise or f.place == n
		end
		if not prise then
			return n
		end
	end
	return 1 -- (jamais avec 4 joueurs maximum ; les dépanneuses ne se cognent pas entre elles)
end

local function vivant(joueur: Player): (Model?, Humanoid?)
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	if perso and perso.Parent and perso.PrimaryPart and h and h.Health > 0 then
		return perso, h
	end
	return nil, nil
end

-- Le conducteur calcule lui-même sa dépanneuse (aucun retard dans le volant)
local function donnerConduite(joueur: Player, chassis: BasePart)
	local ok, erreur = pcall(function()
		chassis:SetNetworkOwner(joueur)
	end)
	if not ok then
		warn("[Joueurs] conduite non donnée à " .. joueur.Name .. " : " .. tostring(erreur))
	end
end

-- La dépanneuse d'un joueur (ou rien)
function Joueurs.modele(joueur: Player): Model?
	local fiche = fiches[joueur]
	return if fiche and chassisDe(fiche) then fiche.modele else nil
end

function Joueurs.auVolant(joueur: Player): boolean
	local modele = Joueurs.modele(joueur)
	local siege = modele and modele:FindFirstChild("SiegeConducteur")
	local occupant = siege and siege:IsA("Seat") and siege.Occupant
	return occupant ~= nil and occupant ~= false and occupant.Parent == joueur.Character
end

-- Appelée juste avant qu'une dépanneuse disparaisse (joueur parti, dépanneuse perdue)
local perdue: (Player) -> () = function() end
function Joueurs.quandPerdue(faire: (Player) -> ())
	perdue = faire
end

local function creer(joueur: Player, fiche: Fiche): Model
	if fiche.modele then
		perdue(joueur)
		fiche.modele:Destroy()
	end
	local modele = Depanneuse.construire(joueur, Garage.place(fiche.place), Config.Ambiance.PorteePhares, 5)
	Depanneuse.reglerPhares(modele, Economie.niveau(joueur:GetAttribute("NiveauPhares")))

	modele:AddPersistentPlayer(joueur)
	fiche.modele = modele
	local siege = modele:FindFirstChild("SiegeConducteur") :: Seat
	siege:GetPropertyChangedSignal("Occupant"):Connect(function()
		local h = siege.Occupant
		if not h then
			return
		end
		if h.Parent ~= nil and h.Parent == joueur.Character then
			donnerConduite(joueur, modele.PrimaryPart :: BasePart)
		else
			h.Sit = false -- seul le propriétaire conduit
		end
	end)
	modele.Parent = dossier
	return modele
end

-- Assoit le joueur au volant de sa dépanneuse. Plusieurs essais, un seul à la fois.
local function asseoir(joueur: Player)
	local fiche = fiches[joueur]
	local perso, humain = vivant(joueur)
	if not fiche or fiche.occupe or not perso or not humain then
		return
	end
	fiche.occupe = true
	local ok, erreur = pcall(function()
		if not chassisDe(fiche) then
			-- 1) le personnage d'abord, à sa place dans le garage (déjà chargé chez lui)…
			local place = Garage.place(fiche.place)
			perso:PivotTo(place * CFrame.new(-1.8, 6, -3.6))
			pcall(function()
				joueur:RequestStreamAroundAsync(place.Position, 3)
			end)
			if fiches[joueur] ~= fiche then
				return -- (parti pendant l'attente)
			end
			-- 2) … puis la dépanneuse sous lui
			creer(joueur, fiche)
		end
		local siege = (fiche.modele :: Model):FindFirstChild("SiegeConducteur") :: Seat?
		for _ = 1, 8 do
			if not siege or not siege.Parent or humain.Health <= 0 or not perso.Parent then
				return
			end
			if siege.Occupant == humain then
				return
			end
			if humain.SeatPart then
				humain.Sit = false
				task.wait(0.1)
			end
			perso:PivotTo(siege.CFrame * CFrame.new(0, 2.5, 0))
			task.wait(0.05)
			siege:Sit(humain)
			task.wait(0.2)
		end
	end)
	fiche.occupe = false
	if not ok then
		warn("[Joueurs] " .. joueur.Name .. " pas encore au volant : " .. tostring(erreur))
	end
end

local function nouveauPersonnage(joueur: Player, perso: Model)
	-- Le personnage ne cogne pas les dépanneuses : sinon il est éjecté au moment de s'asseoir
	local function ranger(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = PERSONNAGE
		end
	end
	perso.DescendantAdded:Connect(ranger)
	for _, d in perso:GetDescendants() do
		ranger(d)
	end
	local humain = perso:WaitForChild("Humanoid", 10)
	if humain and humain:IsA("Humanoid") and perso:WaitForChild("HumanoidRootPart", 10) then
		humain.JumpPower, humain.JumpHeight = 0, 0 -- (sauter ferait descendre de la dépanneuse)
		task.wait() -- (Roblox finit de poser le personnage)
		asseoir(joueur)
	end
end

local function arrivee(joueur: Player)
	if fiches[joueur] then
		return
	end
	fiches[joueur] = { place = placeLibre(), modele = nil, occupe = false }
	-- (les données peuvent arriver après la dépanneuse)
	joueur:GetAttributeChangedSignal("NiveauPhares"):Connect(function()
		local modele = Joueurs.modele(joueur)
		if modele then
			Depanneuse.reglerPhares(modele, Economie.niveau(joueur:GetAttribute("NiveauPhares")))
		end
	end)
	joueur.CharacterAdded:Connect(function(perso)
		nouveauPersonnage(joueur, perso)
	end)
	if joueur.Character then
		nouveauPersonnage(joueur, joueur.Character)
	end
end

local function depart(joueur: Player)
	local fiche = fiches[joueur]
	fiches[joueur] = nil
	perdue(joueur)
	if fiche and fiche.modele then
		fiche.modele:Destroy()
	end
end

-- Le gardien : personne à pied, aucune dépanneuse perdue hors de la carte
local function garder()
	for joueur, fiche in fiches do
		local chassis = chassisDe(fiche)
		if chassis then
			local p = chassis.Position
			if p ~= p or p.Y < -60 or p.Y > 400 or math.abs(p.X) > 1200 or math.abs(p.Z) > 1200 then
				creer(joueur, fiche) -- (perdue : on en refait une au garage)
			end
		end
		local _, humain = vivant(joueur)
		local assise = humain and humain.SeatPart
		if humain and not fiche.occupe and not (assise and assise:IsDescendantOf(dossier)) then
			task.spawn(asseoir, joueur)
		end
	end
end

-- Qui cogne qui (à régler avant de créer le moindre véhicule)
function Joueurs.groupes()
	PhysicsService:RegisterCollisionGroup(Depanneuse.GROUPE)
	PhysicsService:RegisterCollisionGroup(PERSONNAGE)
	PhysicsService:CollisionGroupSetCollidable(Depanneuse.GROUPE, PERSONNAGE, false)
	-- Les dépanneuses se traversent : personne ne peut bloquer la sortie du garage
	PhysicsService:CollisionGroupSetCollidable(Depanneuse.GROUPE, Depanneuse.GROUPE, false)
	-- « Voiture » = une voiture au treuil ou remorquée. (Abandonnée, elle est « Default » : solide.)
	PhysicsService:RegisterCollisionGroup("Voiture")
	for _, groupe in { Depanneuse.GROUPE, PERSONNAGE, "Voiture" } do
		PhysicsService:CollisionGroupSetCollidable("Voiture", groupe, false)
	end
end

function Joueurs.demarrer()
	dossier = Instance.new("Folder")
	dossier.Name = "Depanneuses"
	dossier.Parent = Workspace

	Players.PlayerAdded:Connect(arrivee)
	Players.PlayerRemoving:Connect(depart)
	for _, j in Players:GetPlayers() do
		task.spawn(arrivee, j)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, erreur = pcall(garder)
			if not ok then
				warn("[Joueurs] gardien : " .. tostring(erreur))
			end
		end
	end)
end

return Joueurs
