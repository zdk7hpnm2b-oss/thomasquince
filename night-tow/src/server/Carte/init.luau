--!strict
--[[
	Carte : construit tout le décor au démarrage du serveur.
	Tout est ancré (aucun calcul de physique) et plat : la route est à la même hauteur partout,
	c'est la rivière qui est creusée sous le pont. La dépanneuse et sa remorque restent donc stables.
]]
local Workspace = game:GetService("Workspace")
local Fabrique = require(script.Parent.Fabrique)
local Sol = require(script.Sol)
local Lieux = require(script.Lieux)
local Garage = require(script.Garage)
local Foret = require(script.Foret)

local Carte = {}

function Carte.construire(): Folder
	local carte = Fabrique.dossier("Carte", Workspace)
	Sol.construire(Fabrique.dossier("Sol", carte))
	Garage.construire(Fabrique.dossier("Garage", carte))
	local lieux = Fabrique.dossier("Lieux", carte)
	Lieux.pont(lieux)
	Lieux.tunnel(lieux)
	Lieux.station(lieux)
	Foret.construire(Fabrique.dossier("Foret", carte))
	return carte
end

return Carte
