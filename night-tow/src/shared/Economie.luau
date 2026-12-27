--!strict
--[[
	Economie : les prix, les payes et l'effet de chaque amélioration. Uniquement des calculs.
	Partagé : l'écran affiche les mêmes nombres que ceux que le serveur utilise.
]]
local Config = require(script.Parent.Config)
local Route = require(script.Parent.Route)

local Economie = {}

Economie.NOMS = { "Moteur", "Treuil", "Phares" }

local function arrondir(n: number): number
	return math.floor(n / 5 + 0.5) * 5
end

-- Un niveau toujours correct, même si on nous donne n'importe quoi
function Economie.niveau(n: any): number
	if type(n) ~= "number" or n ~= n then
		return 1
	end
	return math.clamp(math.floor(n), 1, Config.NiveauMax)
end

-- Le prix pour passer du niveau actuel au suivant (rien si on est au maximum)
function Economie.prix(nom: string, niveau: number): number?
	local a = (Config.Ameliorations :: any)[nom]
	if not a or niveau >= Config.NiveauMax then
		return nil
	end
	return arrondir(a.Prix * a.Hausse ^ (niveau - 1))
end

-- Ce que rapporte une voiture : plus elle était loin du garage, plus elle paye
function Economie.paye(genre: string, s: number): number
	local base = (Config.Argent.Paye :: any)[genre] or 0
	local loin = math.clamp(math.abs(Route.ecart(0, s)) / (Route.LONGUEUR / 2), 0, 1)
	return arrondir(base * (1 + Config.Argent.BonusDistance * loin))
end

-- La progression d'une amélioration : 0 au niveau 1, 1 au niveau maximum
local function part(niveau: number): number
	return (niveau - 1) / (Config.NiveauMax - 1)
end
local function entre(couple: { number }, niveau: number): number
	return couple[1] + (couple[2] - couple[1]) * part(niveau)
end

function Economie.moteur(niveau: number): (number, number)
	local a = Config.Ameliorations.Moteur
	return entre(a.Vitesse, niveau), entre(a.Acceleration, niveau)
end
function Economie.treuil(niveau: number): (number, number)
	local a = Config.Ameliorations.Treuil
	return entre(a.Duree, niveau), entre(a.Portee, niveau)
end
function Economie.phares(niveau: number): (number, number, number)
	local a = Config.Ameliorations.Phares
	return entre(a.Force, niveau), entre(a.Angle, niveau), entre(a.Brouillard, niveau)
end

return Economie
