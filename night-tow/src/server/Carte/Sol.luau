--!strict
-- Sol : l'herbe, la rivière, la route, ses marquages et les murs invisibles du bord de la carte.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Route = require(Partage.Route)
local Fabrique = require(script.Parent.Parent.Fabrique)

local C = Config.Carte
local Sol = {}

local HERBE = Color3.fromRGB(44, 62, 46)
local GOUDRON = Color3.fromRGB(58, 61, 70)
local BORD_X, BORD_NORD, BORD_SUD = 660, -460, 480

local function herbe(x1: number, x2: number, z1: number, z2: number, parent: Instance)
	Fabrique.decor(Vector3.new(x2 - x1, 24, z2 - z1), CFrame.new((x1 + x2) / 2, -12, (z1 + z2) / 2), {
		nom = "Herbe", couleur = HERBE, matiere = Enum.Material.Grass, parent = parent,
	})
end

-- Un bout de route entre s1 et s2
local function goudron(s1: number, s2: number, marge: number, haut: number, parent: Instance)
	local p = Fabrique.decor(Vector3.new(C.LargeurRoute, 1, s2 - s1 + marge), Route.repere((s1 + s2) / 2, 0, haut - 0.5), {
		nom = "Route", couleur = GOUDRON, matiere = Enum.Material.Asphalt, parent = parent,
	})
	p:SetAttribute("Route", true)
end

local function dansTunnel(p: Vector3): boolean
	return p.X < -400 and math.abs(p.Z) < C.TunnelDemiLongueur + 6
end
local function surPont(p: Vector3): boolean
	return p.Z < -200 and math.abs(p.X - C.RiviereX) < C.RiviereLargeur / 2 + 8
end
local function entree(p: Vector3): boolean -- devant le garage et la station : pas de borne au milieu du passage
	return (p.Z > 300 and math.abs(p.X) < 50) or (p.Z < -300 and math.abs(p.X - C.StationX) < 50)
end

function Sol.construire(parent: Instance)
	-- L'herbe, avec un trou pour la rivière et le lac
	local r1, r2 = C.RiviereX - C.RiviereLargeur / 2, C.RiviereX + C.RiviereLargeur / 2
	herbe(-900, r1, -700, 700, parent)
	herbe(r2, 900, -700, 700, parent)
	herbe(r1, r2, C.LacZ, 700, parent)
	local longueur = C.LacZ + 700
	Fabrique.decor(Vector3.new(C.RiviereLargeur, 4, longueur), CFrame.new(C.RiviereX, -22, C.LacZ - longueur / 2), {
		nom = "FondRiviere", couleur = Color3.fromRGB(30, 38, 44), matiere = Enum.Material.Slate, parent = parent,
	})
	Fabrique.decor(Vector3.new(C.RiviereLargeur, 1, longueur), CFrame.new(C.RiviereX, -12, C.LacZ - longueur / 2), {
		nom = "Eau", couleur = Color3.fromRGB(26, 54, 78), matiere = Enum.Material.Glass, transparence = 0.15, collision = false, parent = parent,
	})

	-- La route : longs morceaux en ligne droite, petits morceaux dans les virages.
	-- (Un morceau sur deux est 2 centièmes plus haut dans les virages : sinon les bords se
	--  superposent exactement et l'image clignote.)
	local s, pair = 0, false
	while s < Route.LONGUEUR - 0.01 do
		local _, d1 = Route.point(s)
		local _, d2 = Route.point(s + 10)
		local virage = d1:Dot(d2) < 0.99999
		local pas = math.min(10, Route.LONGUEUR - s)
		if virage then
			pair = not pair
			goudron(s, s + pas, 1.8, if pair then 0.15 else 0.17, parent)
		else
			-- on allonge tant que c'est droit (60 au maximum, pour que Roblox charge la route par morceaux)
			while pas < 60 and s + pas < Route.LONGUEUR do
				local suite = math.min(10, Route.LONGUEUR - s - pas)
				local _, d3 = Route.point(s + pas + suite)
				if d1:Dot(d3) < 0.99999 then
					break
				end
				pas += suite
			end
			goudron(s, s + pas, 0, 0.16, parent)
		end
		s += pas
	end

	-- Les tirets au milieu, et les bornes qui brillent dans le brouillard
	for t = 0, Route.LONGUEUR - 20, 36 do
		Fabrique.decor(Vector3.new(0.7, 0.1, 12), Route.repere(t, 0, 0.2), {
			nom = "Tiret", couleur = Color3.fromRGB(214, 200, 130), collision = false, parent = parent,
		})
	end
	for t = 0, Route.LONGUEUR - 20, 48 do
		local p = Route.point(t)
		if not (dansTunnel(p) or surPont(p) or entree(p)) then
			for _, cote in { -1, 1 } do
				local cf = Route.repere(t, cote * (C.LargeurRoute / 2 + 2.5), 1.4)
				Fabrique.decor(Vector3.new(0.5, 2.8, 0.5), cf, { nom = "Borne", couleur = Color3.fromRGB(190, 194, 200), collision = false, parent = parent })
				Fabrique.decor(Vector3.new(0.6, 0.5, 0.6), cf * CFrame.new(0, 1.2, 0), {
					nom = "Reflecteur", couleur = if cote > 0 then Color3.fromRGB(255, 176, 74) else Color3.fromRGB(235, 90, 80),
					matiere = Enum.Material.Neon, collision = false, parent = parent,
				})
			end
		end
	end

	-- Les murs invisibles au bord
	local largeurZ, milieuZ = BORD_SUD - BORD_NORD, (BORD_SUD + BORD_NORD) / 2
	for _, m in {
		{ Vector3.new(4, 120, largeurZ), Vector3.new(-BORD_X, 30, milieuZ) },
		{ Vector3.new(4, 120, largeurZ), Vector3.new(BORD_X, 30, milieuZ) },
		{ Vector3.new(BORD_X * 2, 120, 4), Vector3.new(0, 30, BORD_NORD) },
		{ Vector3.new(BORD_X * 2, 120, 4), Vector3.new(0, 30, BORD_SUD) },
	} do
		Fabrique.decor(m[1], CFrame.new(m[2]), { nom = "MurInvisible", transparence = 1, parent = parent })
	end
end

return Sol
