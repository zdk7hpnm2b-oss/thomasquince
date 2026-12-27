--!strict
-- Profils : ce qu'on garde d'un joueur, et le contrôle de chaque valeur relue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economie = require(ReplicatedStorage:WaitForChild("Partage").Economie)

local Profils = {}

Profils.ARGENT_MAX = 1e9

export type Profil = {
	argent: number,
	livraisons: number,
	niveaux: { [string]: number },
	[string]: any, -- (ce qu'une version plus récente du jeu aurait ajouté est gardé tel quel)
}

function Profils.entier(n: any, maximum: number): number
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, maximum) else 0
end

-- Copie complète : ce qu'on envoie à la sauvegarde ne doit plus bouger
function Profils.copie(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in t do
		c[k] = Profils.copie(v)
	end
	return c
end

-- Fabrique un profil correct à partir de ce qui a été lu (ou de rien : nouveau joueur)
function Profils.nettoyer(lu: any): Profil
	local p: any = if type(lu) == "table" then Profils.copie(lu) else {}
	p.argent = Profils.entier(p.argent, Profils.ARGENT_MAX)
	p.livraisons = Profils.entier(p.livraisons, 1e9)
	local niveaux = if type(p.niveaux) == "table" then p.niveaux else {}
	for _, nom in Economie.NOMS do
		niveaux[nom] = Economie.niveau(niveaux[nom])
	end
	p.niveaux = niveaux
	return p
end

return Profils
