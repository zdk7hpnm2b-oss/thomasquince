--!strict
--[[
	Comptes : l'argent et les niveaux de chaque joueur présent, et le moment où on les sauvegarde.

	Etat (attribut « Sauvegarde » du joueur) :
	chargement  on lit ses données (il joue déjà : pas d'écran d'attente)
	attente     la lecture a raté : il est prévenu, on réessaie. RIEN n'est écrit. Ce qu'il gagne
	            est gardé à part et s'ajoutera à ses vraies données dès qu'elles seront lues.
	ok          tout va bien
	essai       dans Studio sans accès aux sauvegardes : on peut jouer, rien n'est gardé
	perdue      un autre serveur a repris ses données : on n'écrit plus rien ici
]]
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Coffre = require(script.Parent.Coffre)
local Profils = require(script.Parent.Profils)

local Comptes = {}

local S = Config.Sauvegarde

type Compte = {
	joueur: Player,
	id: number,
	visite: string,
	profil: Profils.Profil,
	etat: string,
	parti: boolean,
	ecrit: boolean, -- une écriture est en cours
	ferme: boolean,
}
local comptes: { [Player]: Compte } = {}
local enCours = 0 -- comptes pas encore refermés (la fermeture du serveur les attend)

local function montrer(c: Compte)
	if c.parti then
		return
	end
	local j = c.joueur
	j:SetAttribute("Argent", c.profil.argent)
	j:SetAttribute("Livraisons", c.profil.livraisons)
	for nom, niveau in c.profil.niveaux do
		j:SetAttribute("Niveau" .. nom, niveau)
	end
	j:SetAttribute("Sauvegarde", c.etat)
end

-- Écrit un compte. Vrai SEULEMENT si les données sont vraiment dans le DataStore.
local function ecrire(c: Compte, finir: boolean): boolean
	while c.ecrit do
		task.wait(0.1)
	end
	if c.ferme or c.etat ~= "ok" then
		return false
	end
	c.ecrit = true
	local resultat = "erreur"
	for essai = 1, 3 do
		resultat = Coffre.ecrire(c.id, c.visite, Profils.copie(c.profil), finir)
		if resultat ~= "erreur" then
			break
		elseif essai < 3 then
			task.wait(essai)
		end
	end
	if resultat == "perdu" then
		c.etat = "perdue"
		montrer(c)
	end
	c.ecrit = false
	return resultat == "ok"
end

local function fermer(c: Compte)
	if not c.ferme then
		if c.etat == "ok" and not ecrire(c, true) then
			warn("[Comptes] dernière sauvegarde ratée pour le joueur " .. c.id)
		end
		c.ferme = true
		enCours -= 1
	end
end

local function charger(c: Compte)
	local essai = 0
	while true do
		essai += 1
		local resultat, lu = Coffre.lire(c.id, c.visite)
		if resultat == "ok" then
			local p = Profils.nettoyer(lu)
			-- ce qui a été gagné en attendant s'ajoute, une seule fois
			p.argent = Profils.entier(p.argent + c.profil.argent, Profils.ARGENT_MAX)
			p.livraisons += c.profil.livraisons
			c.profil = p
			c.etat = "ok"
			break
		elseif resultat == "erreur" and RunService:IsStudio() then
			c.etat = "essai"
			break
		elseif c.parti then
			break
		end
		if essai >= S.EssaisDiscrets then
			c.etat = "attente"
			montrer(c)
		end
		task.wait(if essai < S.EssaisDiscrets then 2 else S.Reessai)
		if c.parti then
			break
		end
	end
	montrer(c)
	if c.parti then
		fermer(c) -- (parti pendant la lecture : on rend le verrou)
	end
end

local function arrivee(joueur: Player)
	if comptes[joueur] then
		return
	end
	local c: Compte = {
		joueur = joueur,
		id = joueur.UserId,
		visite = HttpService:GenerateGUID(false),
		profil = Profils.nettoyer(nil),
		etat = "chargement",
		parti = false,
		ecrit = false,
		ferme = false,
	}
	comptes[joueur] = c
	enCours += 1
	montrer(c)
	charger(c)
end

local function depart(joueur: Player)
	local c = comptes[joueur]
	comptes[joueur] = nil
	if c and not c.parti then
		c.parti = true
		if c.etat ~= "chargement" and c.etat ~= "attente" then
			fermer(c)
		end -- (sinon « charger » s'en occupe dès que sa lecture est finie)
	end
end

---------------------------------------------------------------------
-- Pour les autres modules
---------------------------------------------------------------------

-- Une voiture livrée : la paye et le compteur, ensemble
function Comptes.livraison(joueur: Player, montant: number)
	local c = comptes[joueur]
	if c then
		c.profil.argent = Profils.entier(c.profil.argent + montant, Profils.ARGENT_MAX)
		c.profil.livraisons += 1
		montrer(c)
	end
end

-- Achète un niveau. Renvoie rien si c'est fait, sinon la raison du refus (une clé de Textes)
function Comptes.ameliorer(joueur: Player, nom: string): string?
	local c = comptes[joueur]
	if not c or (c.etat ~= "ok" and c.etat ~= "essai") then
		return "REFUS_PROGRESSION" -- (on ne connaît pas encore ses vrais niveaux)
	end
	local p = c.profil
	local niveau = Economie.niveau(p.niveaux[nom])
	local prix = Economie.prix(nom, niveau)
	if not prix then
		return "REFUS_MAXIMUM"
	elseif p.argent < prix then
		return "REFUS_ARGENT"
	end
	p.argent -= prix
	p.niveaux[nom] = niveau + 1
	montrer(c)
	return nil
end

function Comptes.sauvegarder(joueur: Player): boolean
	local c = comptes[joueur]
	return c ~= nil and ecrire(c, false)
end

function Comptes.demarrer()
	Players.PlayerAdded:Connect(arrivee)
	Players.PlayerRemoving:Connect(depart)
	for _, j in Players:GetPlayers() do
		task.spawn(arrivee, j)
	end
	task.spawn(function()
		while true do
			task.wait(S.Intervalle)
			for joueur in comptes do
				task.spawn(Comptes.sauvegarder, joueur)
			end
		end
	end)
	-- Fermeture du serveur : tout le monde en même temps (Roblox laisse 30 secondes)
	game:BindToClose(function()
		for joueur in table.clone(comptes) do
			task.spawn(depart, joueur)
		end
		local limite = os.clock() + 25
		while enCours > 0 and os.clock() < limite do
			task.wait(0.1)
		end
	end)
end

return Comptes
