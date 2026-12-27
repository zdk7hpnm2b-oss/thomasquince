--!strict
-- Ameliorations : achat des niveaux au garage (contrôlé par le serveur).
-- Chaque système lit ensuite l'attribut du joueur : NiveauMoteur, NiveauTreuil, NiveauPhares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economie = require(ReplicatedStorage:WaitForChild("Partage").Economie)
local Comptes = require(script.Parent.Comptes)
local Joueurs = require(script.Parent.Joueurs)
local Remorquage = require(script.Parent.Remorquage)
local Reseau = require(script.Parent.Reseau)

local Ameliorations = {}

function Ameliorations.acheter(joueur: Player, nom: string)
	local modele = Joueurs.modele(joueur)
	local chassis = modele and modele.PrimaryPart
	if not chassis then
		return
	end
	local refus = if Remorquage.dansLaZone(chassis.CFrame.Position) then Comptes.ameliorer(joueur, nom) else "REFUS_GARAGE"
	if refus then
		Reseau.dire(joueur, "refus", refus)
		return
	end
	Reseau.dire(joueur, "ameliore", nom)
end

function Ameliorations.demarrer()
	for _, nom in Economie.NOMS do
		Reseau.quand("ameliorer_" .. nom, function(joueur)
			Ameliorations.acheter(joueur, nom)
		end)
	end
end

return Ameliorations
