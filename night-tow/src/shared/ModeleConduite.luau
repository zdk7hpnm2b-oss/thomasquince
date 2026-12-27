--!strict
--[[
	ModeleConduite : les calculs de conduite, sans aucun objet Roblox (donc faciles à tester).
	Repris de KartController (vitesse découpée en « avant » et « côté »), adapté à un véhicule lourd :
	pas de drift, pas de boost, une pédale progressive et un volant qui a du poids.
]]
local Config = require(script.Parent.Config)
local D = Config.Depanneuse

local Modele = {}

export type Etat = { pedale: number, volant: number, rotation: number }
export type Entree = {
	dt: number,
	gaz: number, -- -1 (freiner / reculer) à 1 (accélérer)
	volant: number, -- -1 (gauche) à 1 (droite)
	avant: number, -- vitesse actuelle vers l'avant
	cote: number, -- vitesse actuelle sur le côté
	auSol: boolean,
	surRoute: boolean,
	tactile: boolean,
	charge: number?, -- 1 = rien derrière ; plus bas = la voiture remorquée pèse
	vitesseMoteur: number?, -- 1 = moteur de base (voir Economie.moteur)
	forceMoteur: number?,
}

function Modele.nouveau(): Etat
	return { pedale = 0, volant = 0, rotation = 0 }
end

local function vers(valeur: number, cible: number, pas: number): number
	if valeur < cible then
		return math.min(valeur + pas, cible)
	end
	return math.max(valeur - pas, cible)
end

-- Un nombre abîmé (NaN) ne doit jamais entrer dans la physique
local function propre(n: number, limite: number): number
	return if n == n then math.clamp(n, -limite, limite) else 0
end

-- Renvoie la nouvelle vitesse avant, la nouvelle vitesse de côté et la rotation (radians par seconde)
function Modele.avancer(etat: Etat, e: Entree): (number, number, number)
	local dt = math.clamp(propre(e.dt, 1), 0, 1 / 20) -- une image qui « saute » ne donne pas un énorme coup
	local gaz, volant = propre(e.gaz, 1), propre(e.volant, 1)
	local avant, cote = propre(e.avant, 300), propre(e.cote, 300)

	-- La pédale s'enfonce doucement, mais se relâche tout de suite
	if gaz == 0 or gaz * etat.pedale < 0 then
		etat.pedale = 0
	end
	etat.pedale = if math.abs(gaz) < math.abs(etat.pedale) then gaz else vers(etat.pedale, gaz, dt / D.MonteePedale)

	local charge = math.clamp(propre(e.charge or 1, 1), 0.3, 1)
	-- (la charge se sent surtout au démarrage, un peu sur la vitesse de pointe)
	local vMax = D.VitesseMax * math.clamp(propre(e.vitesseMoteur or 1, 2), 1, 2) * (0.5 + 0.5 * charge) * (if e.tactile then Config.Tactile.Vitesse else 1) * (if e.surRoute then 1 else D.HorsRoute)
	local force = D.Acceleration * charge * math.clamp(propre(e.forceMoteur or 1, 3), 1, 3)
	if e.auSol then
		local pedale = etat.pedale
		if gaz ~= 0 and gaz * avant < 0 and math.abs(avant) > 1 then
			-- Freiner : franc tout de suite (c'est la sécurité du joueur), sans attendre la pédale
			avant = vers(avant, 0, D.Freinage * math.abs(gaz) * dt)
		elseif math.abs(pedale) < 0.02 then
			avant = vers(avant, 0, D.RoueLibre * dt)
		else
			local cible = if pedale > 0 then pedale * vMax else pedale * D.VitesseRecul
			if math.abs(avant) > math.abs(cible) and avant * cible > 0 then
				avant = vers(avant, cible, D.RoueLibre * 1.6 * dt) -- trop vite (sortie de route…)
			else
				local ratio = math.clamp(math.abs(avant) / vMax, 0, 1)
				avant = vers(avant, cible, force * math.abs(pedale) * (1.35 - 0.9 * ratio) * dt)
			end
		end
		cote *= math.exp(-D.Adherence * dt)
	end

	-- Le volant a du poids : il suit la commande, et revient plus vite qu'il ne part
	local rapidite = if math.abs(volant) > math.abs(etat.volant) then D.ReactiviteVolant else D.RetourVolant
	etat.volant += (volant - etat.volant) * (1 - math.exp(-rapidite * dt))

	-- On ne tourne pas à l'arrêt, on tourne un peu moins à pleine vitesse, et à l'envers en marche arrière
	local roule = math.clamp(math.abs(avant) / D.VitesseRotationPleine, 0, 1)
	local aFond = math.clamp(math.abs(avant) / D.VitesseMax, 0, 1)
	local cible = -etat.volant * D.Rotation * roule * (1 - (1 - D.RotationAFond) * aFond)
		* (if e.tactile then Config.Tactile.Rotation else 1)
		* (if avant < -0.5 then -1 else 1)
	if e.auSol then
		etat.rotation += (cible - etat.rotation) * (1 - math.exp(-9 * dt))
	else
		etat.rotation *= math.exp(-1.5 * dt)
	end
	return avant, cote, etat.rotation
end

--[[
	La voiture remorquée. Renvoie sa vitesse de rotation (radians par seconde).
	angle = cap de la voiture moins cap de la dépanneuse (0 = bien dans l'axe)
	attelage = distance du centre de la dépanneuse au crochet ; timon = du crochet aux roues arrière
	En avant : la vraie formule d'une remorque. En arrière, une vraie remorque se met en travers
	(très dur pour un enfant) : ici elle se remet dans l'axe toute seule.
]]
function Modele.remorque(angle: number, vitesse: number, rotation: number, attelage: number, timon: number): number
	angle = propre(angle, math.pi)
	vitesse = propre(vitesse, 300)
	rotation = propre(rotation, 20)
	local R = Config.Remorque
	local vraie = (-vitesse * math.sin(angle) - rotation * attelage * math.cos(angle)) / timon
	local aidee = rotation - angle * R.AideRecul
	local enArriere = math.clamp(-vitesse / 4, 0, 1)
	local r = vraie + (aidee - vraie) * enArriere
	-- Jamais pliée en deux
	local limite = math.rad(R.AngleMax)
	if math.abs(angle) > limite and (r - rotation) * angle > 0 then
		r = rotation - math.sign(angle) * (math.abs(angle) - limite) * 4
	end
	return math.clamp(r, -4, 4)
end

return Modele
