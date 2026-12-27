--!strict
--[[
	Route : la forme de la boucle, en maths. Tout le monde s'en sert (carte, « Remettre droit »,
	et plus tard les voitures abandonnées et les poursuites).

	« s » = la distance parcourue le long de la route, depuis le milieu du côté SUD (devant le garage).
	On roule vers l'est (X qui monte), puis le nord, l'ouest, et retour au sud :
	garage → forêt → station-service → pont → tunnel → garage.
]]
local Config = require(script.Parent.Config)
local C = Config.Carte

local Route = {}

local droiteX = C.DemiLongueur - C.RayonVirage -- demi-longueur des lignes droites sud et nord
local droiteZ = C.DemiLargeur - C.RayonVirage -- demi-longueur des lignes droites est et ouest
local quart = math.pi / 2 * C.RayonVirage

type Morceau = { longueur: number, depart: Vector3, cap: number, virage: boolean }
-- cap = angle de la direction (0 = est, puis on tourne vers le nord)
local morceaux: { Morceau } = {
	{ longueur = droiteX, depart = Vector3.new(0, 0, C.DemiLargeur), cap = 0, virage = false },
	{ longueur = quart, depart = Vector3.new(droiteX, 0, C.DemiLargeur), cap = 0, virage = true },
	{ longueur = 2 * droiteZ, depart = Vector3.new(C.DemiLongueur, 0, droiteZ), cap = math.pi / 2, virage = false },
	{ longueur = quart, depart = Vector3.new(C.DemiLongueur, 0, -droiteZ), cap = math.pi / 2, virage = true },
	{ longueur = 2 * droiteX, depart = Vector3.new(droiteX, 0, -C.DemiLargeur), cap = math.pi, virage = false },
	{ longueur = quart, depart = Vector3.new(-droiteX, 0, -C.DemiLargeur), cap = math.pi, virage = true },
	{ longueur = 2 * droiteZ, depart = Vector3.new(-C.DemiLongueur, 0, -droiteZ), cap = 3 * math.pi / 2, virage = false },
	{ longueur = quart, depart = Vector3.new(-C.DemiLongueur, 0, droiteZ), cap = 3 * math.pi / 2, virage = true },
	{ longueur = droiteX, depart = Vector3.new(-droiteX, 0, C.DemiLargeur), cap = 0, virage = false },
}

local total = 0
for _, m in morceaux do
	total += m.longueur
end
Route.LONGUEUR = total

local function direction(cap: number): Vector3
	return Vector3.new(math.cos(cap), 0, -math.sin(cap))
end

-- Position du milieu de la route et direction, à la distance s
function Route.point(s: number): (Vector3, Vector3)
	s = s % total
	for i, m in morceaux do
		if s <= m.longueur or i == #morceaux then
			local d = direction(m.cap)
			if not m.virage then
				return m.depart + d * s, d
			end
			local angle = s / C.RayonVirage
			local gauche = Vector3.new(d.Z, 0, -d.X)
			local centre = m.depart + gauche * C.RayonVirage
			return centre - gauche * (C.RayonVirage * math.cos(angle)) + d * (C.RayonVirage * math.sin(angle)), direction(m.cap + angle)
		end
		s -= m.longueur
	end
	return morceaux[1].depart, direction(0)
end

-- Repère complet : regarde dans le sens de la route, décalé de « cote » vers la droite
function Route.repere(s: number, cote: number?, hauteur: number?): CFrame
	local p, d = Route.point(s)
	local ici = p + Vector3.new(-d.Z, 0, d.X) * (cote or 0) + Vector3.new(0, hauteur or 0, 0)
	return CFrame.lookAt(ici, ici + d)
end

-- Distance de n'importe quel point au milieu de la route (formule exacte du rectangle arrondi)
function Route.distance(x: number, z: number): number
	local qx = math.abs(x) - droiteX
	local qz = math.abs(z) - droiteZ
	local dehors = math.sqrt(math.max(qx, 0) ^ 2 + math.max(qz, 0) ^ 2)
	return math.abs(dehors + math.min(math.max(qx, qz), 0) - C.RayonVirage)
end

-- Le s du point de la route le plus proche
function Route.plusProche(position: Vector3): number
	local meilleur, record = 0, math.huge
	local function essayer(s: number)
		local p = Route.point(s)
		local ecart = (p.X - position.X) ^ 2 + (p.Z - position.Z) ^ 2
		if ecart < record then
			meilleur, record = s, ecart
		end
	end
	for s = 0, total, 25 do
		essayer(s)
	end
	local centre = meilleur
	for ecart = -25, 25, 1 do
		essayer(centre + ecart)
	end
	return meilleur % total
end

-- Distance le long de la route de s1 à s2, par le plus court (négatif = en arrière)
function Route.ecart(s1: number, s2: number): number
	local e = (s2 - s1) % total
	return if e > total / 2 then e - total else e
end

-- Le nom de l'endroit (voir Textes.LIEU_…)
function Route.lieu(s: number): string
	local p = Route.point(s)
	if p.Z > C.DemiLargeur - 5 and math.abs(p.X) < 200 then
		return "garage"
	elseif p.X < -C.DemiLongueur + 40 then
		return "tunnel"
	elseif p.Z < -C.DemiLargeur + 5 then
		return if p.X > 80 then "station" else "pont"
	end
	return "foret"
end

return Route
