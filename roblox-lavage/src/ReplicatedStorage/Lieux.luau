--[[ LES LIEUX : où habitent les clients. Le village est dans Village.luau ; ici Dubaï, la campagne, la grande ville et la montagne.
     Chaque lieu est un vrai monde à part (rue, voisins, horizon), et chaque maison de client est tirée au hasard. ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local Q = require(script.Parent:WaitForChild("Quartier"))
local X = {}
local bloc = A.bloc
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR, BOIS = rgb(248, 246, 240), rgb(34, 36, 42), rgb(140, 100, 66)
local NEIGE, VITRE, PIERRE = rgb(240, 245, 252), rgb(96, 136, 164), rgb(206, 198, 182)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)
local ECART, PORTEE = 150, 3600

local function poseur(parent, repere)
	return function(x, y, z, dx, dy, dz, couleur, matiere, forme, angle)
		local cf = repere * CFrame.new(dx, dy, dz)
		if angle then cf *= angle end
		return bloc(parent, Vector3.new(x, y, z), cf, couleur, matiere, forme)
	end
end
local function colonne(parent, d, h, cf, couleur, matiere)
	return bloc(parent, Vector3.new(h, d, d), cf * COUCHE, couleur, matiere, "Cylinder")
end
-- Décor lointain : ni ombre, ni collision
local function loin(parent, taille, cf, couleur, matiere, forme)
	local p = bloc(parent, taille, cf, couleur, matiere, forme)
	p.CastShadow, p.CanCollide, p.CanQuery = false, false, false
	return p
end
local function colline(parent, cf, l, h, prof, couleur, matiere)
	local s = Instance.new("SpecialMesh")
	s.MeshType = Enum.MeshType.Sphere
	s.Parent = loin(parent, Vector3.new(l, h * 2, prof), cf, couleur, matiere)
end

---------------------------------------------------------------
-- LA NATURE
---------------------------------------------------------------
function X.sapin(parent, cf, h, neige, simple)
	colonne(parent, 1.3, h * 0.4, cf * CFrame.new(0, h * 0.2, 0), rgb(92, 68, 50), M.Wood)
	local nb = if simple then 5 else 10
	for k = 0, nb - 1 do -- étages de branches qui tournent et rétrécissent
		local t = k / nb
		local l = h * (0.52 - t * 0.47)
		local haut = h * 0.8 / nb
		local branche = bloc(parent, Vector3.new(l, haut * 0.62, l), cf * CFrame.new(0, h * (0.2 + t * 0.8), 0) * CFrame.Angles(0.05, k * 0.72, 0.05), rgb(34, 68, 44):Lerp(rgb(74, 112, 70), t * 0.7), M.LeafyGrass)
		branche.CanCollide = false
		if neige and (simple or k % 2 == 0) then
			bloc(parent, Vector3.new(l * 0.8, haut * 0.3, l * 0.8), branche.CFrame * CFrame.new(0, haut * 0.4, 0) * CFrame.Angles(0, 0.3, 0), NEIGE, M.Snow).CanCollide = false
		end
	end
end
local function arbreLoin(parent, cf, k)
	local h = 8 + k % 4 * 1.6
	loin(parent, Vector3.new(h, 1.4, 1.4), cf * CFrame.new(0, h / 2, 0) * COUCHE, rgb(96, 70, 50), M.Wood, "Cylinder")
	for b = 0, 4 do
		local a, d = b * 1.9 + k, 6 + b % 3
		loin(parent, Vector3.new(d, d, d), cf * CFrame.new(math.cos(a) * 2.6, h + 1 + b, math.sin(a) * 2.6), rgb(62, 98, 44):Lerp(rgb(132, 152, 70), (b + k % 3) * 0.13), M.LeafyGrass, "Ball")
	end
end
-- Une montagne : un cube posé sur la pointe, dont on ne voit que le sommet
local POINTE = CFrame.Angles(-0.6155, 0, 0) * CFrame.Angles(0, 0, math.pi / 4)
local function pic(parent, x, z, h, tour, neige)
	local s = h * 1.85
	loin(parent, Vector3.new(s, s, s), CFrame.new(x, h - s * 0.866, z) * CFrame.Angles(0, tour, 0) * POINTE, rgb(112, 118, 132):Lerp(rgb(146, 158, 178), (math.abs(tour) * 3) % 1 * 0.5), M.Rock)
	local n = s * neige
	loin(parent, Vector3.new(n, n, n), CFrame.new(x, h + 5 - n * 0.866, z) * CFrame.Angles(0, tour, 0) * POINTE, NEIGE, M.Snow)
end
local function rocher(parent, cf, d, neige)
	bloc(parent, Vector3.new(d, d * 0.8, d * 0.9), cf * CFrame.new(0, d * 0.2, 0) * CFrame.Angles(0.4, d, 0.5), rgb(122, 124, 130), M.Rock)
	if neige then bloc(parent, Vector3.new(d * 0.8, d * 0.3, d * 0.8), cf * CFrame.new(0, d * 0.68, 0) * CFrame.Angles(0.1, d, 0.1), NEIGE, M.Snow) end
end

---------------------------------------------------------------
-- PETITES CHOSES POSÉES PRÈS DE LA ROUTE ET DANS LES JARDINS
---------------------------------------------------------------
local function lampe(parent, cf, couleur, moderne)
	colonne(parent, 0.4, 13, cf * CFrame.new(0, 6.5, 0), couleur, M.Metal)
	bloc(parent, Vector3.new(0.35, 0.35, 4), cf * CFrame.new(0, 13, 1.8), couleur, M.Metal)
	bloc(parent, Vector3.new(0.9, 0.25, 2), cf * CFrame.new(0, 12.75, if moderne then 3 else 3.4), rgb(255, 238, 200), M.Neon)
end
local function botte(parent, cf) -- botte de paille ronde
	bloc(parent, Vector3.new(4, 4.6, 4.6), cf * CFrame.new(0, 2.3, 0), rgb(216, 182, 100), M.Grass, "Cylinder")
	bloc(parent, Vector3.new(4.1, 3, 3), cf * CFrame.new(0, 2.3, 0), rgb(188, 152, 78), M.Grass, "Cylinder")
end
local function vache(parent, cf, k)
	local p = poseur(parent, cf)
	local robe = if k % 3 == 0 then rgb(134, 84, 54) else BLANC
	p(2.2, 2.2, 4.4, 0, 3, 0, robe, M.SmoothPlastic)
	p(1.3, 1.5, 1.7, 0, 3.7, -2.8, robe, M.SmoothPlastic)
	p(1.1, 0.8, 0.6, 0, 3.3, -3.8, rgb(232, 180, 168), M.SmoothPlastic)
	for _, s in { -1, 1 } do
		p(0.6, 0.25, 0.4, s * 0.9, 4.2, -2.5, robe, M.SmoothPlastic)
		for _, z in { -1.6, 1.6 } do p(0.55, 2, 0.55, s * 0.75, 1, z, robe, M.SmoothPlastic) end
	end
	if k % 3 ~= 0 then
		p(2.24, 1.2, 1.4, 0, 3.4, 0.8, NOIR, M.SmoothPlastic)
		p(1.34, 0.7, 0.8, 0, 4.1, -2.5, NOIR, M.SmoothPlastic)
	end
end
local function tracteur(parent, cf, couleur)
	local p = poseur(parent, cf)
	p(2.6, 2.2, 5, 0, 3, -2, couleur, M.Metal)
	p(3.4, 0.6, 3.6, 0, 2.6, 2, couleur, M.Metal)
	p(3.4, 0.3, 3.4, 0, 7.2, 2, couleur, M.Metal)
	p(3, 3.6, 3, 0, 5, 2, VITRE, M.Glass).Transparency = 0.4
	colonne(parent, 0.35, 3, cf * CFrame.new(0.8, 5.4, -3), NOIR, M.Metal)
	for _, s in { -1, 1 } do
		p(1.3, 5, 5, s * 2.5, 2.5, 2.4, NOIR, M.Rubber, "Cylinder")
		p(1.4, 2.6, 2.6, s * 2.5, 2.5, 2.4, rgb(240, 196, 60), M.Metal, "Cylinder")
		p(0.9, 2.8, 2.8, s * 1.9, 1.4, -3.4, NOIR, M.Rubber, "Cylinder")
		p(1, 1.4, 1.4, s * 1.9, 1.4, -3.4, rgb(240, 196, 60), M.Metal, "Cylinder")
	end
end
local JARDINS = {
	village = {
		function(parent, cf) -- trampoline
			colonne(parent, 11, 0.3, cf * CFrame.new(0, 2.6, 0), rgb(44, 92, 170), M.Fabric)
			colonne(parent, 9.4, 0.34, cf * CFrame.new(0, 2.61, 0), NOIR, M.Fabric)
			for k = 0, 5 do colonne(parent, 0.3, 7.5, cf * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(5.3, 3.7, 0), rgb(180, 184, 190), M.Metal) end
		end,
		function(parent, cf) -- niche du chien
			local p = poseur(parent, cf)
			p(4, 3, 5, 0, 1.5, 0, rgb(186, 74, 60), M.WoodPlanks)
			p(1.8, 2.2, 0.1, 0, 1.1, 2.52, NOIR)
			p(3.4, 0.35, 5.8, -1.2, 3.7, 0, BLANC, M.WoodPlanks, nil, CFrame.Angles(0, 0, 0.6))
			p(3.4, 0.35, 5.8, 1.2, 3.7, 0, BLANC, M.WoodPlanks, nil, CFrame.Angles(0, 0, -0.6))
		end,
		function(parent, cf) -- potager
			local p = poseur(parent, cf)
			for k = -1, 1 do
				p(12, 0.8, 2.4, 0, 0.4, k * 3.6, BOIS, M.WoodPlanks)
				p(11.4, 0.3, 1.8, 0, 0.75, k * 3.6, rgb(84, 60, 42), M.Ground)
				for i = -2, 2 do p(1.3, 1.3, 1.3, i * 2.3, 1.2, k * 3.6, if k == 0 then rgb(206, 60, 44) else rgb(110, 164, 70), M.LeafyGrass, "Ball") end
			end
		end,
	},
	dubai = {
		function(parent, cf) -- salon d'été sous une voile
			local p = poseur(parent, cf)
			p(15, 0.3, 11, 0, 0.15, 0, rgb(228, 216, 194), M.Limestone)
			for _, s in { -1, 1 } do
				p(3, 1.3, 8, s * 4.6, 0.9, 0, BLANC, M.Fabric)
				p(0.8, 2.6, 8, s * 6.2, 1.6, 0, rgb(206, 188, 160), M.Fabric)
				for _, z in { -5, 5 } do colonne(parent, 0.35, 9, cf * CFrame.new(s * 7, 4.5, z), rgb(134, 98, 62), M.Metal) end
			end
			p(3, 0.9, 5, 0, 0.8, 0, rgb(214, 170, 84), M.Marble)
			p(15, 0.15, 11, 0, 9, 0, BLANC, M.Fabric, nil, CFrame.Angles(0.06, 0, 0.05))
		end,
		function(parent, cf) -- bassin à jets et cyprès taillés
			local p = poseur(parent, cf)
			p(14, 0.9, 6, 0, 0.45, 0, BLANC, M.Marble)
			p(13, 0.92, 5, 0, 0.5, 0, rgb(52, 178, 214), M.Glass)
			for k = -2, 2 do colonne(parent, 0.4, 3, cf * CFrame.new(k * 2.5, 2.2, 0), rgb(214, 240, 250), M.Glass).Transparency = 0.45 end
			for _, s in { -1, 1 } do p(2.6, 9, 2.6, s * 9, 4.5, 0, rgb(58, 100, 50), M.LeafyGrass, "Ball") p(2.4, 2.4, 2.4, s * 9, 1.2, 0, rgb(214, 170, 84), M.Metal) end
		end,
		function(parent, cf) -- deux palmiers et des boules de buis
			Q.palmier(parent, cf * CFrame.new(-4, 0, 0), 14)
			Q.palmier(parent, cf * CFrame.new(4, 0, 2), 19)
			for k = -1, 1 do bloc(parent, Vector3.new(3, 3, 3), cf * CFrame.new(k * 4.4, 1, 5), rgb(72, 122, 54), M.LeafyGrass, "Ball") end
		end,
	},
	campagne = {
		function(parent, cf) tracteur(parent, cf * CFrame.Angles(0, 0.6, 0), rgb(56, 132, 62)) end,
		function(parent, cf)
			for k = 0, 2 do botte(parent, cf * CFrame.new(k * 4.4 - 4.4, 0, 0)) end
			for k = 0, 1 do botte(parent, cf * CFrame.new(k * 4.4 - 2.2, 4, 0)) end
		end,
		function(parent, cf) -- poules et poulailler
			local p = poseur(parent, cf)
			p(6, 4, 4, 0, 3.4, -3, rgb(176, 60, 50), M.WoodPlanks)
			p(7, 0.4, 5.4, 0, 5.9, -3, rgb(92, 78, 70), M.WoodPlanks, nil, CFrame.Angles(0.22, 0, 0))
			for _, s in { -2.6, 2.6 } do p(0.4, 1.4, 0.4, s, 0.7, -3, BOIS, M.Wood) end
			for k = 0, 4 do
				local c = cf * CFrame.new(k * 2.6 - 5, 0, 1.5 + k % 3 * 1.6) * CFrame.Angles(0, k * 1.9, 0)
				bloc(parent, Vector3.new(1, 1.1, 1.4), c * CFrame.new(0, 0.9, 0), if k % 2 == 0 then BLANC else rgb(170, 98, 54), M.Fabric, "Ball")
				bloc(parent, Vector3.new(0.6, 0.6, 0.6), c * CFrame.new(0, 1.6, -0.55), if k % 2 == 0 then BLANC else rgb(170, 98, 54), M.Fabric, "Ball")
				bloc(parent, Vector3.new(0.12, 0.35, 0.4), c * CFrame.new(0, 1.95, -0.55), rgb(210, 40, 36))
			end
		end,
	},
	ville = {
		function(parent, cf) -- panier de basket
			local p = poseur(parent, cf)
			p(18, 0.12, 15, 0, 0.1, 2, rgb(58, 104, 150), M.Concrete)
			p(8, 0.14, 8, 0, 0.11, -1, rgb(196, 84, 58), M.Concrete)
			colonne(parent, 0.5, 10, cf * CFrame.new(0, 5, -6), NOIR, M.Metal)
			p(6, 4, 0.25, 0, 10.6, -5.4, BLANC, M.SmoothPlastic)
			p(2, 1.5, 0.3, 0, 10, -5.3, rgb(226, 90, 50), M.SmoothPlastic)
			colonne(parent, 1.8, 0.15, cf * CFrame.new(0, 9, -4.2), rgb(226, 90, 50), M.Metal)
		end,
		function(parent, cf) -- vélos et bacs à fleurs
			local p = poseur(parent, cf)
			for k = 0, 2 do
				p(3.4, 1.8, 1.8, k * 5 - 5, 0.9, -3, rgb(74, 78, 86), M.Concrete)
				for i = -1, 1 do p(1.5, 1.5, 1.5, k * 5 - 5 + i, 2.2, -3, ({ rgb(226, 88, 120), rgb(96, 142, 66), rgb(246, 200, 80) })[(i + k) % 3 + 1], M.LeafyGrass, "Ball") end
				for _, z in { 0.6, 3.4 } do p(0.2, 2.3, 2.3, k * 2.6 - 3, 1.15, z, NOIR, M.Rubber, "Cylinder") end
				p(0.2, 0.25, 2.8, k * 2.6 - 3, 1.9, 2, ({ rgb(220, 60, 50), rgb(50, 140, 210), rgb(240, 190, 50) })[k + 1], M.Metal)
				p(0.5, 0.2, 0.9, k * 2.6 - 3, 2.8, 3, NOIR)
				p(1.5, 0.15, 0.15, k * 2.6 - 3, 3, 0.7, NOIR, M.Metal)
			end
		end,
		function(parent, cf) -- terrasse en bois
			local p = poseur(parent, cf)
			p(15, 0.7, 11, 0, 0.35, 0, rgb(150, 108, 72), M.WoodPlanks)
			colonne(parent, 4, 0.3, cf * CFrame.new(0, 3.4, 0), NOIR, M.Metal)
			colonne(parent, 0.4, 3, cf * CFrame.new(0, 1.9, 0), NOIR, M.Metal)
			for k = 0, 3 do bloc(parent, Vector3.new(1.7, 1.8, 1.7), cf * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(3.6, 1.6, 0), rgb(236, 176, 60), M.Fabric) end
			for _, s in { -6, 6 } do p(1.6, 5, 1.6, s, 3, -4, rgb(70, 116, 54), M.LeafyGrass) end
		end,
	},
	montagne = {
		function(parent, cf) -- bonhomme de neige
			local p = poseur(parent, cf)
			p(4.4, 4.4, 4.4, 0, 1.8, 0, NEIGE, M.Snow, "Ball")
			p(3.2, 3.2, 3.2, 0, 4.7, 0, NEIGE, M.Snow, "Ball")
			p(2.2, 2.2, 2.2, 0, 6.8, 0, NEIGE, M.Snow, "Ball")
			p(0.35, 0.35, 1.3, 0, 6.8, 1.5, rgb(240, 130, 40))
			p(2.6, 0.5, 2.6, 0, 5.8, 0, rgb(206, 50, 46), M.Fabric)
			p(0.7, 2, 0.4, 0.7, 5, 1.5, rgb(206, 50, 46), M.Fabric)
			colonne(parent, 2.5, 0.25, cf * CFrame.new(0, 7.7, 0), NOIR, M.Fabric)
			colonne(parent, 1.7, 1.6, cf * CFrame.new(0, 8.5, 0), NOIR, M.Fabric)
			for _, s in { -1, 1 } do
				p(0.3, 0.3, 0.3, s * 0.4, 7.2, 1, NOIR, nil, "Ball")
				p(3, 0.2, 0.2, s * 2.6, 5.3, 0, rgb(92, 68, 50), M.Wood, nil, CFrame.Angles(0, 0, s * 0.5))
			end
		end,
		function(parent, cf) -- tas de bois sous la neige
			for r = 0, 3 do
				for k = 0, 6 - r do bloc(parent, Vector3.new(5, 1.5, 1.5), cf * CFrame.new(0, 0.75 + r * 1.3, (k - (6 - r) / 2) * 1.5), if (k + r) % 2 == 0 then rgb(150, 108, 72) else rgb(116, 82, 56), M.Wood, "Cylinder") end
			end
			bloc(parent, Vector3.new(5.6, 0.6, 7), cf * CFrame.new(0, 5.7, 0), NEIGE, M.Snow)
		end,
		function(parent, cf) -- luges et skis plantés dans la neige
			local p = poseur(parent, cf)
			for k = 0, 3 do
				p(0.6, 7.5, 0.2, k * 1.1 - 6, 3.6, 0, if k < 2 then rgb(226, 60, 60) else rgb(50, 140, 220), M.SmoothPlastic, nil, CFrame.Angles(0.12, 0, k % 2 * 0.1 - 0.05))
			end
			p(3, 0.4, 6, 3, 1.1, 0, rgb(176, 120, 70), M.WoodPlanks)
			for _, s in { -1.2, 1.2 } do p(0.25, 0.3, 7.4, 3 + s, 0.3, -0.3, rgb(200, 50, 44), M.Metal) p(0.25, 0.8, 0.25, 3 + s, 0.7, 2, rgb(200, 50, 44), M.Metal) p(0.25, 0.8, 0.25, 3 + s, 0.7, -2, rgb(200, 50, 44), M.Metal) end
		end,
	},
}
-- Deux surprises différentes dans le jardin, jamais au même endroit
function X.jardin(parent, cle, sol, graine, plein)
	local a = Random.new(graine)
	local liste = JARDINS[cle]
	local k = a:NextInteger(1, #liste)
	liste[k](parent, sol * CFrame.new(if plein then 38 else a:NextNumber(29, 33), 0, if plein then 26 else a:NextNumber(12, 18)))
	if not plein then
		liste[(k + a:NextInteger(0, #liste - 2)) % #liste + 1](parent, sol * CFrame.new(a:NextNumber(45, 49), 0, a:NextNumber(-3, 5)))
	end
end

---------------------------------------------------------------
-- LA MAISON DU CLIENT : le quartier donne la richesse, le lieu et le hasard donnent le style
---------------------------------------------------------------
local STYLES = {
	village = {
		murs = { { 214, 196, 168 }, { 240, 232, 214 }, { 236, 208, 196 }, { 206, 220, 224 }, { 232, 200, 158 }, { 214, 222, 196 }, { 246, 242, 232 }, { 196, 112, 86 } }, matMurs = { "Plaster", "Plaster", "Brick", "Limestone" },
		toits = { { 158, 88, 64 }, { 176, 92, 66 }, { 74, 78, 88 }, { 112, 90, 84 } }, matToits = { "ClayRoofTiles", "RoofShingles" },
		volets = { { 92, 116, 92 }, { 60, 96, 140 }, { 156, 74, 62 }, { 52, 56, 64 }, { 74, 112, 132 } },
	},
	campagne = {
		murs = { { 198, 182, 154 }, { 176, 166, 150 }, { 222, 210, 184 }, { 170, 74, 58 }, { 236, 230, 214 } }, matMurs = { "Limestone", "Cobblestone", "Brick" },
		toits = { { 150, 82, 58 }, { 92, 80, 74 }, { 176, 104, 74 } }, matToits = { "ClayRoofTiles", "Slate" },
		volets = { { 74, 112, 84 }, { 88, 130, 160 }, { 134, 58, 50 }, { 236, 234, 224 } },
	},
	ville = {
		murs = { { 150, 78, 62 }, { 196, 190, 182 }, { 92, 96, 104 }, { 226, 222, 214 }, { 122, 66, 56 }, { 168, 142, 116 } }, matMurs = { "Brick", "Concrete", "Brick" },
		toits = { { 48, 50, 56 }, { 78, 82, 90 }, { 34, 36, 42 } }, matToits = { "Concrete" }, volets = {},
	},
	montagne = {
		murs = { { 150, 100, 62 }, { 118, 78, 50 }, { 176, 124, 80 }, { 98, 66, 46 } }, matMurs = { "WoodPlanks" },
		toits = { { 84, 88, 98 }, { 96, 70, 54 } }, matToits = { "Slate" },
		volets = { { 170, 52, 44 }, { 58, 100, 70 }, { 236, 232, 222 }, { 52, 84, 130 } },
	},
}
local VILLAS = {
	{ style = "moderne", mur = { 250, 248, 243 }, accent = { 206, 188, 160 } }, { style = "arabe", mur = { 226, 202, 164 }, accent = { 246, 236, 216 } },
	{ style = "moderne", mur = { 236, 226, 208 }, accent = { 122, 116, 110 } }, { style = "arabe", mur = { 240, 226, 200 }, accent = { 252, 246, 232 } },
	{ style = "moderne", mur = { 252, 252, 250 }, accent = { 168, 128, 92 } }, { style = "moderne", mur = { 216, 196, 168 }, accent = { 250, 246, 238 } },
	{ style = "arabe", mur = { 206, 168, 128 }, accent = { 238, 220, 190 } },
}
function X.maison(cle, q, graine)
	local a = Random.new(graine)
	local function tirer(liste) return liste[a:NextInteger(1, #liste)] end
	local h = table.clone(q.maison)
	if cle == "dubai" then
		h.villa = table.clone(tirer(VILLAS))
		h.villa.l, h.villa.etages, h.villa.garage = math.max(40, math.min(52, h.l)), if q.niveau >= 10 then 3 else 2, true
		h.l, h.mur, h.matMur, h.fontaine = h.villa.l, h.villa.mur, "Limestone", h.fontaine
		return h
	end
	local s = STYLES[cle]
	h.mur, h.matMur, h.toit, h.matToit = tirer(s.murs), tirer(s.matMurs), tirer(s.toits), tirer(s.matToits)
	h.volets = if #s.volets > 0 then tirer(s.volets) else nil
	h.l += a:NextInteger(0, 3) * 2
	if cle == "ville" then
		h.plat, h.accent, h.h, h.l = true, tirer({ "WoodPlanks", "Slate", "Concrete" }), math.max(h.h, 19) + a:NextInteger(0, 2) * 2, math.max(h.l, 40)
		h.balcon, h.colonnes, h.fontaine, h.piscine = a:NextInteger(1, 2) == 1, nil, nil, nil
	else
		if cle ~= "village" then h.plat, h.balcon = nil, nil end
		if h.plat then h.matToit, h.volets = "Concrete", nil elseif a:NextInteger(1, 2) == 1 then h.h = math.max(h.h, 18) end -- un étage ou pas
		if cle == "montagne" then
			h.neige, h.colonnes, h.fontaine, h.piscine = true, nil, nil, nil
			h.h = math.max(h.h, 18)
		end
	end
	return h
end
-- Ce qui change autour de la maison : l'allée et les plantes
X.STYLE = {
	dubai = { sol = { 226, 214, 192 }, matiereSol = "Concrete", arbre = "palmier", bord = { 236, 224, 200 } },
	campagne = { sol = { 176, 158, 130 }, matiereSol = "Concrete", arbre = "arbre", herbe = true },
	ville = { sol = { 120, 122, 128 }, matiereSol = "Concrete", arbre = "haie" },
	montagne = { sol = { 150, 152, 160 }, matiereSol = "Concrete", arbre = "sapin", bord = { 240, 245, 252 }, neige = true },
}

---------------------------------------------------------------
-- LES QUATRE MONDES. o = milieu du lieu, x = place du client, i = son numéro
---------------------------------------------------------------
local MONDES = {}

-- Une villa vue de loin : deux volumes décalés, étages vitrés, toits débordants, porte et piscine
local function grandeVilla(parent, cf, k)
	local mur = ({ BLANC, rgb(228, 206, 170), rgb(214, 190, 158) })[k % 3 + 1]
	local s, etages = if k % 2 == 0 then 1 else -1, 2 + k % 3 // 2
	local function q(l, h, prof, x, y, z, couleur, matiere) return loin(parent, Vector3.new(l, h, prof), cf * CFrame.new(x, y, z), couleur, matiere) end
	q(26, etages * 9, 22, -s * 8, etages * 4.5, -11, mur, M.Plaster)
	q(20, 9.4, 26, s * 14, 4.7, -9, mur:Lerp(BOIS, 0.35), M.Limestone)
	q(29, 1, 25, -s * 8, etages * 9 + 0.4, -10.4, BLANC, M.Concrete)
	q(22, 0.9, 28, s * 14, 9.7, -8.6, BLANC, M.Concrete)
	for e = 0, etages - 1 do
		q(20, 5.4, 0.6, -s * 8, e * 9 + 4.6, 0.1, VITRE, M.Glass)
		if e > 0 then q(24, 1.8, 0.3, -s * 8, e * 9 + 1, 2, rgb(170, 206, 220), M.Glass) end
	end
	q(12, 6.6, 0.5, s * 15, 3.5, 4.1, rgb(112, 78, 52), M.WoodPlanks)
	q(16, 0.5, 8, -s * 8, 0.24, 11, rgb(44, 178, 214), M.Glass)
end
MONDES.dubai = {
	terre = rgb(226, 206, 166), matiere = M.Sand, trottoir = rgb(236, 226, 206), route = rgb(66, 66, 70),
	place = function(parent, o, x, i, socle, scene)
		local function villa(cf, k)
			local v = table.clone(VILLAS[k % #VILLAS + 1])
			v.l, v.etages, v.garage = 40, 2 + k % 2, true
			Q.villa(parent, cf, v)
			A.silhouette(socle, cf * CFrame.new(0, 0, -1), 39, v.etages * 9.5 - 1, 25, C.RGB(v.mur))
		end
		villa(o * CFrame.new(x - 49, 0, -10), i * 2)
		for k = 0, 2 do villa(o * CFrame.new(x - 50 + k * 50, 0, 108) * DEMI_TOUR, i * 3 + k) end
		local p = poseur(parent, o * CFrame.new(x, 0, 0))
		p(44, 0.24, 44, -49, 0.12, 14, rgb(228, 216, 194), M.Limestone)
		p(20, 0.3, 26, -42, 0.16, 18, rgb(112, 158, 72), M.Grass)
		for _, z in { 40, 78 } do
			for k = -2, 2 do Q.palmier(parent, o * CFrame.new(x + (if z == 40 then ({ -68, -46, -23, 24, 58 })[k + 3] else k * 30 + 14), 0, if z == 40 then 36 else 81), 16 + (k + i) % 3 * 2, true) end
		end
		p(148, 0.3, 14, 0, 0.1, 86, rgb(118, 162, 76), M.Grass)
		-- Derrière les villas : un parc, une allée et des palmiers au lieu du sable vide
		p(150, 0.2, 18, 0, 0.06, -62, rgb(118, 162, 76), M.Grass)
		p(150, 0.24, 5, 0, 0.08, -73.5, rgb(228, 216, 194), M.Limestone)
		for k = -2, 2 do p(20, 1.8, 1.8, k * 30, 0.9, -69.6, rgb(66, 112, 52), M.LeafyGrass) end
		for k = -1, 1 do Q.palmier(parent, o * CFrame.new(x + k * 50 + 12, 0, -61 - k % 2 * 4), 17 + (k + i) % 3 * 2, true) end
		for k = -3, 3 do p(12, 1.8, 1.8, k * 20, 0.9, 82, rgb(66, 112, 52), M.LeafyGrass) end
		for _, dx in { -55, 0, 55 } do lampe(parent, o * CFrame.new(x + dx, 0.3, 73.5) * DEMI_TOUR, rgb(134, 98, 62), true) end
		scene(o * CFrame.new(x - 30, 0.3, 41), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" } }, { "Quelle vue !", "Tu as vu ce garage ?", "J'adore ce quartier." })
	end,
	horizon = function(m, o)
		for k = 0, 15 do -- d'autres villas derrière, puis les tours
			grandeVilla(m, o * CFrame.new(-860 + k * 115, 0, -112 - k % 2 * 22), k)
			grandeVilla(m, o * CFrame.new(-840 + k * 115, 0, 190 + k % 2 * 24) * DEMI_TOUR, k + 1)
		end
		for k = 0, 22 do -- les palmiers entre les villas
			Q.palmier(m, o * CFrame.new(-820 + k * 74, 0, if k % 3 == 2 then 172 else -88 - k % 2 * 8), 15 + k % 4 * 2, true)
		end
		for _, z in { -106, 192 } do loin(m, Vector3.new(1800, 0.3, 44), o * CFrame.new(0, -0.02, z), rgb(124, 164, 82), M.Grass) end
		for k = 0, 33 do
			local a = k * 2.399
			local cote = if k % 4 == 0 then 1 else -1 -- la plupart derrière les clients
			Q.tour(m, o * CFrame.new(math.cos(a) * 1300, 0, cote * (430 + (k * 137) % 620)), k % 4, if k == 5 then 760 else 190 + (k * 83) % 260, k)
		end
		for k = 0, 17 do
			local a = k * math.pi / 9
			colline(m, o * CFrame.new(math.cos(a) * 2300, -20, math.sin(a) * 1900), 1300, 90 + (k * 37) % 80, 800, rgb(222, 192, 140), M.Sand)
		end
	end,
}

MONDES.campagne = {
	terre = rgb(116, 152, 72), matiere = M.Grass, trottoir = rgb(132, 158, 84), matTrottoir = M.Grass, route = rgb(92, 88, 84), etroite = true,
	place = function(parent, o, x, i, socle, scene, D)
		local p = poseur(parent, o * CFrame.new(x, 0, 0))
		local genre = i % 4
		if genre == 0 or genre == 2 then -- la ferme : grange rouge, silo
			local rouge = if genre == 0 then rgb(164, 52, 44) else rgb(134, 92, 60)
			p(30, 15, 34, -50, 7.5, -20, rouge, M.WoodPlanks)
			for _, s in { -1, 1 } do
				p(18.6, 0.7, 37, -50 + s * 7.8, 19.4, -20, rgb(112, 116, 124), M.CorrodedMetal, nil, CFrame.Angles(0, 0, -s * 0.52))
				bloc(parent, Vector3.new(34, 8.4, 15), o * CFrame.new(x - 50 + s * 7.5, 19.2, -20) * CFrame.Angles(0, -s * math.pi / 2, 0), rouge, M.WoodPlanks, "WedgePart")
			end
			p(11, 11, 0.4, -50, 5.5, -2.8, BLANC, M.WoodPlanks)
			p(9.6, 10, 0.5, -50, 5.2, -2.7, rouge, M.WoodPlanks)
			for _, s in { -1, 1 } do p(0.6, 13.4, 0.6, -50, 5.4, -2.5, BLANC, M.WoodPlanks, nil, CFrame.Angles(0, 0, s * 0.76)) end
			p(3.4, 3.4, 0.5, -50, 16, -2.7, BLANC, M.WoodPlanks)
			colonne(parent, 11, 30, o * CFrame.new(x - 28, 15, -26), rgb(190, 194, 198), M.Metal)
			p(11, 9, 11, -28, 30, -26, rgb(160, 166, 174), M.Metal, "Ball")
			tracteur(parent, o * CFrame.new(x - 62, 0, 8) * CFrame.Angles(0, 0.5, 0), if genre == 0 then rgb(196, 48, 40) else rgb(40, 110, 170))
			for k = 0, 2 do botte(parent, o * CFrame.new(x - 34 + k * 5, 0, 6 + k % 2 * 3) * CFrame.Angles(0, k, 0)) end
			scene(o * CFrame.new(x - 48, 0, 14), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" } }, { "Bonjour, voisin !", "Quel beau temps !", "Vous avez vu ce lavage ?" })
		elseif genre == 1 then -- une maison de campagne voisine
			local h = X.maison("campagne", C.Quartiers[2], i * 7)
			D.maison(parent, h, o * CFrame.new(x - 48, 0, -12))
			A.silhouette(socle, o * CFrame.new(x - 48, 0, -12), h.l, h.h, 26, C.RGB(h.mur), C.RGB(h.toit))
			p(5, 0.16, 48, -48 + h.l / 2 - 6.5, 0.08, 14, rgb(190, 172, 140), M.Pebble)
			scene(o * CFrame.new(x - 50, 0, 4), "arrose", { { 0, 0, 0, "debout" } }, { "Elles ont soif, mes fleurs !", "Bonjour, voisin !", "Quel beau temps !" })
		else -- le pré des vaches
			for k = 0, 4 do vache(parent, o * CFrame.new(x - 64 + k * 9, 0, -14 + (k * 17) % 38) * CFrame.Angles(0, k * 1.7, 0), k + i) end
			p(6, 1.6, 2.4, -46, 0.8, 24, rgb(130, 136, 142), M.Metal)
			p(5.4, 0.2, 1.8, -46, 1.55, 24, rgb(84, 160, 200), M.Glass)
		end
		for dx = -72, -24, 6 do -- clôture en bois de la ferme voisine
			p(0.6, 3.4, 0.6, dx, 1.7, 33, rgb(150, 122, 88), M.Wood)
			if dx < -24 then for _, y in { 1.4, 2.8 } do p(6, 0.45, 0.25, dx + 3, y, 33, rgb(164, 136, 100), M.Wood) end end
		end
		-- De l'autre côté : les champs
		local BLES = { rgb(222, 186, 92), rgb(120, 156, 62), rgb(236, 206, 74), rgb(150, 120, 176) } -- blé, maïs, colza, lavande
		for c = 0, 1 do
			local couleur, cx = BLES[(i + c * 2) % 4 + 1], -38 + c * 76
			p(72, 0.3, 66, cx, 0.1, 116, rgb(112, 84, 58), M.Ground)
			for r = 0, 12 do p(71, if (i + c) % 4 == 1 then 5 else 2.4, 2.6, cx, 1.2, 86 + r * 5, couleur:Lerp(rgb(120, 100, 50), r % 2 * 0.12), M.Grass).CanCollide = false end
		end
		for dx = -70, 70, 28 do A.arbre(parent, o * CFrame.new(x + dx, 0, 80 + (dx * 3) % 3), 8 + (dx + i) % 3, i * 9 + dx + 80, rgb(84, 128, 52), 9) end
		for k = -2, 1 do -- poteaux électriques
			colonne(parent, 0.7, 20, o * CFrame.new(x + k * 37.5 + 18, 10, 75), rgb(112, 88, 66), M.Wood)
			p(6, 0.4, 0.4, k * 37.5 + 18, 18.6, 75, rgb(112, 88, 66), M.Wood, nil, CFrame.Angles(0, math.pi / 2, 0))
			for _, z in { -2.4, 2.4 } do p(37.5, 0.08, 0.08, k * 37.5 + 36.75, 18.8, 75 + z, NOIR).CanCollide = false end
		end
	end,
	horizon = function(m, o)
		local TEINTES = { rgb(214, 182, 96), rgb(126, 160, 70), rgb(232, 206, 84), rgb(96, 134, 58), rgb(166, 138, 92), rgb(150, 124, 172) }
		local n = 0
		for gx = -5, 5 do -- le patchwork des champs
			for _, gz in { -330, -190, 230, 380, 540 } do
				n += 1
				loin(m, Vector3.new(170, 0.8, if gz == -190 then 110 else 130), o * CFrame.new(gx * 178 + n % 3 * 8, 0.1, gz), TEINTES[(n * 7) % 6 + 1], M.Grass)
				arbreLoin(m, o * CFrame.new(gx * 178 + 88, 0, gz + (n * 31) % 90 - 45), n)
			end
		end
		for k = 0, 7 do -- fermes au loin
			local cf = o * CFrame.new(-900 + k * 260, 0, if k % 2 == 0 then -250 else 300)
			loin(m, Vector3.new(34, 14, 22), cf * CFrame.new(0, 7, 0), if k % 3 == 0 then rgb(164, 52, 44) else rgb(222, 210, 184), M.Plaster)
			for _, t in { CFrame.identity, DEMI_TOUR } do loin(m, Vector3.new(36, 8, 12), cf * CFrame.new(0, 18, 0) * t * CFrame.new(0, 0, -6), rgb(150, 82, 58), M.ClayRoofTiles, "WedgePart") end
		end
		for k = 0, 2 do -- éoliennes
			local cf = o * CFrame.new(-420 + k * 330, 0, -560 - k * 40)
			loin(m, Vector3.new(170, 7, 7), cf * CFrame.new(0, 85, 0) * COUCHE, BLANC, M.SmoothPlastic, "Cylinder")
			for b = 0, 2 do loin(m, Vector3.new(5, 74, 1.6), cf * CFrame.new(0, 170, 6) * CFrame.Angles(0, 0, b * 2.094 + k) * CFrame.new(0, 37, 0), BLANC, M.SmoothPlastic) end
		end
		for k = 0, 21 do
			local a = k * math.pi / 11
			colline(m, o * CFrame.new(math.cos(a) * 1500, -20, math.sin(a) * 1150), 1000, 70 + (k * 53) % 80, 620, if k % 2 == 0 then rgb(110, 146, 74) else rgb(134, 160, 82), M.Grass)
			if k % 2 == 0 then colline(m, o * CFrame.new(math.cos(a) * 2500, -40, math.sin(a) * 2200), 1700, 200 + (k * 71) % 120, 1100, rgb(120, 146, 116), M.Grass) end
		end
	end,
}

local ENSEIGNES = { rgb(206, 60, 52), rgb(44, 122, 190), rgb(238, 176, 48), rgb(54, 142, 92), rgb(132, 82, 170) }
local BRIQUES = { rgb(150, 78, 62), rgb(196, 190, 182), rgb(110, 114, 124), rgb(178, 128, 96), rgb(222, 214, 200), rgb(124, 68, 58) }
-- Des noms compris dans toutes les langues
local MAGASINS = { "PIZZA", "SUSHI", "BURGER", "TACOS", "DONUTS", "SNEAKERS", "GAMING" }
local function immeuble(parent, cf, l, n, k, socle, D)
	local p = poseur(parent, cf)
	local h, mur = 11 + n * 9, BRIQUES[k % #BRIQUES + 1]
	p(l, h, 26, 0, h / 2, -13, mur, if k % 2 == 0 then M.Brick else M.Concrete)
	A.silhouette(socle, cf, l, h, 26, mur)
	p(l + 0.8, 1.4, 27, 0, h + 0.4, -13, mur:Lerp(NOIR, 0.35), M.Concrete)
	-- Boutique au rez-de-chaussée
	local teinte = ENSEIGNES[k % #ENSEIGNES + 1]
	p(l - 1, 8, 0.4, 0, 4, 0, teinte:Lerp(NOIR, 0.55), M.SmoothPlastic)
	local lueur = p(l * 0.58, 6.2, 0.1, -l * 0.16, 4.2, 0.22, rgb(255, 222, 164), M.Neon) -- l'intérieur éclairé
	lueur.Transparency, lueur.CastShadow = 0.3, false
	for m = -1, 1 do -- les produits en vitrine
		local h = 1.6 + (m + k) % 3 * 0.7
		p(l * 0.13, h, 0.3, -l * 0.16 + m * l * 0.18, 1.1 + h / 2, 0.36, ENSEIGNES[(k + m + 1) % #ENSEIGNES + 1]:Lerp(BLANC, 0.25), M.SmoothPlastic)
	end
	local vitre = p(l * 0.58, 6.2, 0.12, -l * 0.16, 4.2, 0.6, VITRE, M.Glass)
	vitre.Transparency, vitre.Reflectance = 0.6, 0.12
	D.ecriteau(p(l - 1, 2, 1.2, 0, 9, 0.5, teinte:Lerp(NOIR, 0.12), M.SmoothPlastic), Enum.NormalId.Back, MAGASINS[k % #MAGASINS + 1], BLANC)
	p(l - 1, 0.25, 4, 0, 7.7, 2, ENSEIGNES[k % #ENSEIGNES + 1]:Lerp(BLANC, 0.3), M.Fabric, nil, CFrame.Angles(0.35, 0, 0))
	p(4.6, 7.4, 0.3, l * 0.3, 3.7, 0.25, teinte:Lerp(BLANC, 0.75), M.SmoothPlastic)
	p(3.7, 6.7, 0.3, l * 0.3, 3.4, 0.35, VITRE, M.Glass).Reflectance = 0.2
	p(0.2, 1.8, 0.3, l * 0.3 + 1.3, 3.6, 0.55, rgb(214, 216, 220), M.Metal)
	for e = 1, n do
		local y = 11 + (e - 1) * 9 + 4.6
		if k % 3 == 0 then -- grandes baies
			p(l - 4, 5.4, 0.3, 0, y, 0.1, VITRE, M.Glass).Reflectance = 0.25
		else
			for f = -1, 1 do
				p(l * 0.2, 5.6, 0.3, f * l * 0.3, y, 0.05, BLANC)
				p(l * 0.17, 5, 0.3, f * l * 0.3, y, 0.15, VITRE, M.Glass).Reflectance = 0.25
			end
		end
		for _, s in { -1, 1 } do -- fenêtres sur les côtés
			for _, z in { -7, -19 } do p(0.3, 5, 6, s * l / 2, y, z, VITRE, M.Glass) end
		end
		p(l + 0.3, 0.5, 0.8, 0, y - 4.2, 0.2, mur:Lerp(BLANC, 0.35), M.Concrete)
	end
	if k % 3 == 0 then for f = -2, 2 do p(0.7, h - 11, 0.8, f * (l - 4) / 4, 11 + (h - 11) / 2, 0.25, mur, M.Concrete) end end
	if k % 2 == 0 then -- réservoir d'eau, posé sur son socle
		p(5.6, 2.2, 5.6, l * 0.2, h + 2, -14, rgb(74, 78, 86), M.Metal)
		colonne(parent, 7, 8, cf * CFrame.new(l * 0.2, h + 7, -14), rgb(140, 100, 70), M.WoodPlanks)
		colonne(parent, 7.5, 0.6, cf * CFrame.new(l * 0.2, h + 11.2, -14), rgb(74, 78, 86), M.Metal)
	end
	p(5, 3, 4, -l * 0.25, h + 2.4, -12, rgb(176, 180, 186), M.Metal)
end
MONDES.ville = {
	-- passage piéton au milieu de x + 34 : Vie.client y arrête les voitures au feu rouge
	terre = rgb(146, 146, 148), matiere = M.Concrete, trottoir = rgb(188, 186, 182), route = rgb(52, 52, 56),
	place = function(parent, o, x, i, socle, scene, D)
		immeuble(parent, o * CFrame.new(x - 60, 0, 30), 27, 3 + i % 3, i * 2, socle, D)
		immeuble(parent, o * CFrame.new(x - 33, 0, 30), 26, 5 - i % 3, i * 2 + 1, socle, D)
		for k = 0, 4 do immeuble(parent, o * CFrame.new(x - 60 + k * 30, 0, 84) * DEMI_TOUR, 30, 3 + (i * 3 + k * 2) % 4, i * 5 + k, socle, D) end
		local p = poseur(parent, o * CFrame.new(x, 0, 0))
		p(42, 0.24, 60, 39, 0.1, 4, rgb(120, 152, 80), M.Grass) -- le jardin du client, au milieu des immeubles
		for _, dx in { -56, -24, 24, 56 } do
			lampe(parent, o * CFrame.new(x + dx, 0.3, 43.6), NOIR)
			p(3.6, 0.4, 3.6, dx + 12, 0.35, 77, rgb(92, 70, 52), M.Ground)
			A.arbre(parent, o * CFrame.new(x + dx + 12, 0.3, 77), 9, i * 5 + dx + 60, rgb(82, 126, 56), 9)
		end
		for k = 0, 6 do p(5.5, 0.06, 1.9, 34, 0.2, 47 + k * 3.7, BLANC) end -- passage piéton
		for _, z in { 43.4, 73 } do -- feux tricolores
			colonne(parent, 0.4, 11, o * CFrame.new(x + 29.5, 5.5, z), NOIR, M.Metal)
			p(1.3, 3.6, 1.2, 29.5, 11.4, z, NOIR, M.Metal)
			for c = 0, 2 do
				local feu = p(0.8, 0.8, 0.3, 29.5, 12.5 - c * 1.1, z + (if z < 50 then 0.6 else -0.6), ({ rgb(120, 40, 36), rgb(120, 96, 36), rgb(70, 230, 120) })[c + 1], if c == 2 then M.Neon else M.SmoothPlastic)
				feu:SetAttribute("lampe", c + 1) -- animé sur l'écran du joueur (Vie.client)
				feu:AddTag("Feu")
			end
		end
		-- Arrêt de bus, bouche d'incendie, poubelles
		p(12, 0.3, 4, -46, 9, 42, rgb(60, 64, 72), M.Metal)
		p(12, 7, 0.2, -46, 5, 40.2, VITRE, M.Glass).Transparency = 0.5
		for _, dx in { -51.6, -40.4 } do p(0.3, 9, 0.3, dx, 4.5, 43.6, NOIR, M.Metal) end
		p(7, 0.3, 1.6, -46, 1.9, 41.2, BOIS, M.WoodPlanks)
		colonne(parent, 1, 2.4, o * CFrame.new(x + 20, 1.4, 43.6), rgb(206, 44, 40), M.Metal)
		p(1.2, 1.2, 1.2, 20, 2.6, 43.6, rgb(206, 44, 40), M.Metal, "Ball")
		for k = 0, 1 do p(2, 3.2, 2, -20.8, 1.9, 36 + k * 2.4, if k == 0 then rgb(54, 122, 74) else rgb(224, 180, 50), M.SmoothPlastic) end
		scene(o * CFrame.new(x - 46, 0.3, 41.2), "banc", { { -1.5, 0, 180, "assis" }, { 1.5, 0, 180, "assis" } }, { "Il paraît qu'il est doué.", "On se retrouve à 18 h ?", "Ha ha, trop drôle !" })
		scene(o * CFrame.new(x + 4, 0.3, 77.5), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" }, { 0, -2.4, 180, "debout" } }, { "Tu as vu cette voiture ?", "Moi, je veux la même !", "Bonne journée !" })
	end,
	horizon = function(m, o)
		local VERRES = { rgb(92, 128, 156), rgb(70, 88, 110), rgb(130, 154, 170), rgb(176, 170, 160), rgb(120, 82, 70), rgb(60, 104, 120) }
		local n = 0
		for _, gz in { -70, -150, -260, -400, -580, 170, 260, 390, 560 } do
			for gx = -8, 8 do
				n += 1
				local recul = math.abs(gz - 50)
				local h = 46 + (n * 67) % 60 + recul * 0.42 * ((n * 29) % 10) / 10
				local l = 34 + (n * 13) % 16
				local cf = o * CFrame.new(gx * (62 + recul * 0.06) + (n * 11) % 14, 0, gz)
				loin(m, Vector3.new(l, h, l * 0.8), cf * CFrame.new(0, h / 2, 0), VERRES[n % 6 + 1], if n % 6 > 1 and n % 6 < 5 then M.Concrete else M.Glass)
				local nb = if gz == -70 or gz == -150 then 8 else 4 -- étages vitrés, plus fins de près
				for b = 1, nb do loin(m, Vector3.new(l + 0.8, h * 0.45 / nb, l * 0.8 + 0.8), cf * CFrame.new(0, h * (b - 0.35) / nb, 0), VERRES[n % 6 + 1]:Lerp(rgb(36, 50, 68), 0.45), M.Glass) end
				if h > 170 then loin(m, Vector3.new(l * 0.5, h * 0.14, l * 0.4), cf * CFrame.new(0, h * 1.07, 0), BLANC, M.Metal) end
			end
		end
	end,
}

MONDES.montagne = {
	terre = NEIGE, matiere = M.Snow, trottoir = rgb(226, 232, 242), matTrottoir = M.Snow, route = rgb(84, 88, 98), etroite = true,
	place = function(parent, o, x, i, socle, scene, D)
		local p = poseur(parent, o * CFrame.new(x, 0, 0))
		for k = 0, 1 do -- chalets voisins, d'un côté et en face
			local h = X.maison("montagne", C.Quartiers[2], i * 11 + k * 5)
			local cf = if k == 0 then o * CFrame.new(x - 49, 0, -12) else o * CFrame.new(x + 30, 0, 106) * DEMI_TOUR
			D.maison(parent, h, cf)
			A.silhouette(socle, cf, h.l, h.h, 26, C.RGB(h.mur), NEIGE)
			bloc(parent, Vector3.new(5, 0.2, 34), cf * CFrame.new(h.l / 2 - 6.5, 0.1, 20), rgb(150, 152, 160), M.Cobblestone)
		end
		for k = 0, 11 do -- la forêt de sapins
			local dx, dz = -74 + (k * 37 + i * 11) % 90, 86 + (k * 23) % 44
			X.sapin(parent, o * CFrame.new(x + dx, 0, dz), 17 + (k * 7) % 12, true, dz > 104)
		end
		for k = 0, 2 do X.sapin(parent, o * CFrame.new(x - 74 + k * 24.5, 0, 26 + k % 2 * 4), 13 + k * 3, true) end
		for k = -4, 4 do -- congères le long de la route
			for _, z in if math.abs(k * 17) < 30 then { 79 } else { 37, 79 } do p(20, 3 + (k + i) % 3, 6, k * 17, 0, z + 1, NEIGE, M.Snow, "Ball") end
		end
		for dx = -70, 70, 14 do -- piquets de neige
			p(0.35, 5, 0.35, dx, 2.5, 72.4, rgb(226, 60, 46), M.SmoothPlastic)
			p(0.4, 1, 0.4, dx, 4, 72.4, BLANC, M.SmoothPlastic)
		end
		rocher(parent, o * CFrame.new(x - 20, 0, 92), 7, true)
		rocher(parent, o * CFrame.new(x + 66, 0, 88), 5, true)
		for _, dx in { -40, 30 } do lampe(parent, o * CFrame.new(x + dx, 0.2, 40), rgb(92, 68, 50)) end
		-- Le télésiège passe au-dessus de la forêt
		colonne(parent, 1.6, 44, o * CFrame.new(x - 10, 22, 142), rgb(110, 118, 130), M.Metal)
		p(1, 1, 12, -10, 44, 142, rgb(110, 118, 130), M.Metal)
		for _, z in { -5, 5 } do
			p(150, 0.2, 0.2, 0, 44.4, 142 + z, NOIR, M.Metal)
			for k = 0, 2 do
				local dx = -60 + k * 50 + z * 3
				for _, morceau in {
					p(0.2, 7, 0.2, dx, 41, 142 + z, NOIR, M.Metal),
					p(5.4, 5, 4.4, dx, 36, 142 + z, ({ rgb(222, 60, 52), rgb(48, 130, 206), rgb(244, 184, 50) })[k + 1], M.Metal),
					p(5.5, 2, 3.4, dx, 36.8, 142 + z, VITRE, M.Glass),
				} do -- avance le long du câble, sur l'écran du joueur (Vie.client) : une boucle par terrain
					morceau.CanCollide, morceau.CanQuery = false, false
					morceau:SetAttribute("place", morceau.CFrame)
					morceau:SetAttribute("milieu", x)
					morceau:SetAttribute("sens", if z < 0 then 1 else -1)
					morceau:AddTag("Telecabine")
				end
			end
		end
		scene(o * CFrame.new(x - 30, 0.3, 40.4), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" } }, { "Quelle vue !", "On est bien, ici.", "Bonjour, voisin !" })
	end,
	horizon = function(m, o)
		for k = 0, 59 do
			local a = k * 2.399
			local z = math.sin(a) * (210 + (k * 97) % 330) + 45
			if math.abs(z - 45) > 125 then X.sapin(m, o * CFrame.new(math.cos(a) * (300 + (k * 61) % 700), -1, z), 26 + (k * 13) % 14, true, true) end
		end
		for k = 0, 13 do -- premières pentes
			local a = k * math.pi / 7
			colline(m, o * CFrame.new(math.cos(a) * 1150, -30, math.sin(a) * 760 + 45), 760, 90 + (k * 53) % 70, 420, rgb(226, 234, 246), M.Snow)
		end
		for k = 0, 27 do
			local a = k * math.pi / 14
			local pres = k % 2 == 0
			local r = if pres then 1250 else 1950
			local q = o * CFrame.new(math.cos(a) * r * 1.15, 0, math.sin(a) * r)
			pic(m, q.Position.X, q.Position.Z, (if pres then 330 else 640) + (k * 89) % 190, k * 1.3, 0.34 + k % 3 * 0.07)
		end
	end,
}

-- Construit un lieu entier. scene = pour y mettre des habitants. Renvoie l'horizon, à montrer seulement à ceux qui y vont.
function X.construire(cle, parent, socle, D, scene)
	local w, o = MONDES[cle], CFrame.new(0, 0, C.Lieux[C.LIEU[cle]].z)
	local n = C.NOMBRE_TERRAINS
	local demi = n * ECART / 2 + 80
	-- Le sol et la route : toujours chargés
	for i = 0, 3 do
		for k = 0, 3 do
			local d = PORTEE / 2
			local s = loin(socle, Vector3.new(d, 1, d), o * CFrame.new((i - 1.5) * d, -0.5, (k - 1.5) * d), w.terre, w.matiere)
			s.CanCollide, s.CanQuery = true, true
		end
	end
	local large = if w.etroite then 24 else 26
	for _, x in { -1, 1 } do
		bloc(socle, Vector3.new(1800, 0.3, large), o * CFrame.new(x * 900, 0.02, 58), w.route, M.Asphalt)
		for _, z in { 41.5, 74.5 } do bloc(socle, Vector3.new(1800, 0.5, 7), o * CFrame.new(x * 900, 0.05, z), w.trottoir, w.matTrottoir or M.Concrete) end
	end
	for x = -demi, demi, 18 do bloc(parent, Vector3.new(8, 0.1, 0.5), o * CFrame.new(x, 0.16, 53.2), rgb(236, 236, 230)) end
	local m = Instance.new("Model")
	m.Name = "Horizon_" .. cle
	for i = 1, n do w.place(parent, o, (i - (n + 1) / 2) * ECART, i, m, scene, D) end
	-- Murs invisibles au bout de la partie construite
	for _, b in { { Vector3.new(4, 120, 240), -demi, 20 }, { Vector3.new(4, 120, 240), demi, 20 }, { Vector3.new(demi * 2, 120, 4), 0, -90 }, { Vector3.new(demi * 2, 120, 4), 0, 130 } } do
		local mur = bloc(socle, b[1], o * CFrame.new(b[2], 50, b[3]), BLANC)
		mur.Transparency, mur.CastShadow, mur.CanQuery = 1, false, false
	end
	w.horizon(m, o)
	return m
end

-- Terrain sans laveur : une maison du même lieu, habitée
function X.maisonVide(cle, D, sol, i)
	local m = Instance.new("Folder")
	m.Name = "Vide"
	local q = C.Quartiers[2 + i % 2]
	local h = X.maison(cle, q, i * 13 + 5)
	if h.villa then Q.villa(m, sol * CFrame.new(h.l / 2 - 15, 0, -20), h.villa) else D.maison(m, h, sol * CFrame.new(h.l / 2 - 15, 0, -20)) end
	local s = X.STYLE[cle]
	bloc(m, Vector3.new(24, 0.2, 56), sol * CFrame.new(-3, 0.1, 9), C.RGB(s.sol), M[s.matiereSol])
	X.jardin(m, cle, sol, i * 3 + 1, false)
	return m
end

return X
