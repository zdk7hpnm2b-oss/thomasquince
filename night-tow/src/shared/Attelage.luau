--!strict
--[[
	Attelage : où se place la voiture derrière la dépanneuse, et son trajet pendant le treuil.
	Partagé : le serveur décide du résultat, chaque écran dessine le mouvement.
]]
local Attelage = {}

Attelage.HAUTEUR_DEPANNEUSE = 3.1 -- centre du châssis au-dessus du sol
Attelage.HAUTEUR_VOITURE = 2.6
Attelage.CROCHET_Z = 11 -- le crochet, derrière le centre de la dépanneuse
Attelage.CROCHET_Y = 2.7 -- sa hauteur au-dessus du sol
Attelage.BARRE = 2 -- espace entre le crochet et le nez de la voiture

-- La dépanneuse bien à plat, au niveau du sol
local function auSol(depanneuse: CFrame): CFrame
	local l = depanneuse.LookVector
	local plat = Vector3.new(l.X, 0, l.Z)
	local ici = depanneuse.Position - Vector3.new(0, Attelage.HAUTEUR_DEPANNEUSE, 0)
	return if plat.Magnitude > 0.05 then CFrame.lookAt(ici, ici + plat.Unit) else CFrame.new(ici)
end

function Attelage.longueur(voiture: Model): number
	local l = voiture:GetAttribute("Longueur")
	return if type(l) == "number" then l else 14
end

-- La place de la voiture une fois accrochée (dans l'axe, même sens que la dépanneuse)
function Attelage.cible(depanneuse: CFrame, longueur: number): CFrame
	return auSol(depanneuse) * CFrame.new(0, Attelage.HAUTEUR_VOITURE, Attelage.CROCHET_Z + Attelage.BARRE + longueur / 2)
end

-- Trajet pendant le treuil, « a » de 0 à 1 : d'abord derrière la dépanneuse, puis tirée jusqu'au crochet
function Attelage.trajet(depart: CFrame, depanneuse: CFrame, longueur: number, a: number): CFrame
	local fin = Attelage.cible(depanneuse, longueur)
	local attente = fin * CFrame.new(0, 0, 11)
	if a < 0.6 then
		local t = a / 0.6
		t = t * t * (3 - 2 * t)
		return depart:Lerp(attente, t) + Vector3.new(0, 1.6 * math.sin(math.pi * t), 0) -- un petit saut au départ
	end
	local t = math.clamp((a - 0.6) / 0.4, 0, 1)
	return attente:Lerp(fin, t * t * (3 - 2 * t))
end

return Attelage
