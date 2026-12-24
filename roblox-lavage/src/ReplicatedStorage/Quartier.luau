--[[ QUARTIER DU LOBBY : villas de luxe mitoyennes, plage, mer, gratte-ciel. Et la vieille baraque du début. ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local Q = {}
local bloc = A.bloc
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR = rgb(250, 249, 245), rgb(30, 31, 36)
local BRONZE, OR, LED = rgb(134, 98, 62), rgb(214, 170, 84), rgb(255, 214, 150)
local VITRE, VERT = rgb(74, 112, 134), rgb(72, 122, 54)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)  -- cylindre debout
local FACE = CFrame.Angles(0, math.pi / 2, 0)    -- disque tourné vers l'avant
local ETAGE = 9.5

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

---------------------------------------------------------------
-- PALMIER, PARASOL
---------------------------------------------------------------
function Q.palmier(parent, cf, h, simple)
	h = h or 17
	local penche = (cf.Position.X * 0.37) % 1.4 - 0.7
	local bas = Vector3.zero
	for k = 1, 5 do -- tronc fin, courbé, un peu évasé au pied
		local t = k / 5
		local haut = Vector3.new(math.sin(t * 1.5) * penche * 2.2, h * t, 0)
		bloc(parent, Vector3.new((haut - bas).Magnitude + 0.25, 1.25 - t * 0.5, 1.25 - t * 0.5), cf * CFrame.lookAt((bas + haut) / 2, haut, Vector3.xAxis) * FACE, rgb(158, 134, 104):Lerp(rgb(124, 100, 74), k % 2 * 0.5), M.Wood, "Cylinder")
		bas = haut
	end
	local tete = cf * CFrame.new(bas)
	local nb = if simple then 7 else 11
	for k = 0, nb - 1 do -- grandes palmes qui montent puis retombent
		local tour = tete * CFrame.Angles(0, k * math.pi * 2 / nb + h, 0)
		local couleur = (if k % 2 == 0 then VERT else rgb(92, 142, 62)):Lerp(rgb(166, 176, 86), k % 3 * 0.1)
		local ici, pente = Vector3.new(0, 0.3, 0), 0.62 - k % 3 * 0.22
		for s = 0, 3 do
			local long = 2.5 - s * 0.15
			local bout = ici + Vector3.new(0, math.sin(pente) * long, math.cos(pente) * long)
			local place = tour * CFrame.lookAt((ici + bout) / 2, bout)
			local large = ({ 1.1, 1.7, 1.35, 0.7 })[s + 1]
			for _, c in if simple then { 0 } else { -1, 1 } do -- deux pans en V, comme une vraie palme
				local feuille = bloc(parent, Vector3.new(if c == 0 then large else large * 0.62, 0.08, long + 0.35), place * CFrame.Angles(0, 0, c * 0.5) * CFrame.new(c * large * 0.28, 0, 0), couleur:Lerp(rgb(44, 88, 38), if c == 1 then 0.18 else 0), M.LeafyGrass)
				feuille.CanCollide = false
				feuille.CastShadow = c ~= 1
			end
			ici = bout
			pente -= 0.52
		end
	end
	for k = 0, 2 do bloc(parent, Vector3.new(0.75, 0.75, 0.75), tete * CFrame.new(math.cos(k * 2.1) * 0.55, -0.35, math.sin(k * 2.1) * 0.55), rgb(116, 84, 52), M.Wood, "Ball") end
end
local palmier = Q.palmier

local function transat(parent, cf)
	local p = poseur(parent, cf)
	p(2.2, 0.4, 5, 0, 0.9, 0, BLANC, M.Fabric)
	p(2.2, 0.35, 2.4, 0, 1.6, -3.2, BLANC, M.Fabric, nil, CFrame.Angles(math.rad(40), 0, 0))
	p(1.9, 0.6, 0.3, 0, 0.4, 1.8, BRONZE, M.Wood)
	p(1.9, 0.6, 0.3, 0, 0.4, -1.8, BRONZE, M.Wood)
end
local function parasol(parent, cf, couleur)
	colonne(parent, 0.3, 7, cf * CFrame.new(0, 3.5, 0), BLANC, M.Metal)
	for k = 0, 2 do
		colonne(parent, 8 - k * 2.6, 0.35, cf * CFrame.new(0, 6.6 + k * 0.33, 0), couleur, M.Fabric)
	end
end

---------------------------------------------------------------
-- VILLA DE LUXE. Façade vers +Z, cf = milieu du bas de la façade.
-- o : l largeur, etages, style "moderne" ou "arabe", mur, accent, garage
---------------------------------------------------------------
local function baie(p, x, y, z, l, h)
	p(l + 0.5, h + 0.5, 0.3, x, y, z, NOIR, M.Metal)
	p(l, h, 0.3, x, y, z + 0.08, VITRE, M.Glass).Reflectance = 0.3
	p(0.18, h, 0.35, x, y, z + 0.1, NOIR, M.Metal)
	p(l, 1.1, 0.12, x, y + h / 2 - 0.55, z + 0.22, LED, M.Neon).Transparency = 0.35 -- lumière chaude du salon
end
local function arche(p, x, y, z, l, h, contour)
	local bas = h - l / 2
	p(l + 0.9, bas, 0.4, x, y + bas / 2, z, contour, M.Limestone)
	p(0.4, l + 0.9, l + 0.9, x, y + bas, z, contour, M.Limestone, "Cylinder", FACE)
	p(l, bas, 0.4, x, y + bas / 2, z + 0.1, VITRE, M.Glass).Reflectance = 0.25
	p(0.4, l, l, x, y + bas, z + 0.1, VITRE, M.Glass, "Cylinder", FACE).Reflectance = 0.25
	p(0.2, h - 0.5, 0.45, x, y + h / 2 - 0.2, z + 0.12, BRONZE, M.Metal)
end
local function porteDeGarage(p, x, l)
	p(l + 0.8, 8.4, 0.3, x, 4.2, 0.1, NOIR, M.Metal)
	for k = 0, 4 do
		p(l, 1.45, 0.3, x, 0.95 + k * 1.58, 0.22, rgb(150, 112, 74), M.WoodPlanks)
	end
end

function Q.villa(parent, cf, o)
	local p = poseur(parent, cf)
	local l, n, mur, accent = o.l, o.etages, C.RGB(o.mur), C.RGB(o.accent)
	local prof, H = 27, n * ETAGE
	p(l + 0.4, 0.8, prof + 0.4, 0, 0.4, -prof / 2, rgb(168, 160, 148), M.Slate)

	if o.style == "arabe" then
		-- Palais oriental : arcades, moucharabieh, dômes, tour à vent
		p(l, H, prof, 0, H / 2, -prof / 2, mur, M.Sandstone)
		for k = 1, n do
			p(l + 0.9, 0.7, prof + 0.9, 0, k * ETAGE - 0.2, -prof / 2, accent, M.Limestone)
		end
		for x = -l / 2 + 1.5, l / 2 - 1, 3.4 do -- créneaux
			p(1.7, 1.5, 1, x, H + 0.8, -0.4, mur, M.Sandstone)
		end
		local pas = l / 5
		for k = 0, 4 do
			local x = -l / 2 + pas * (k + 0.5)
			if k ~= 2 then
				if o.garage and k == 0 then
					arche(p, x, 0.6, 0.15, pas - 2.2, 7.8, accent)
				else
					arche(p, x, 1.2, 0.15, pas - 3, 7, accent)
				end
			end
			for e = 1, n - 1 do
				if k ~= 2 then
					arche(p, x, e * ETAGE + 1.4, 0.15, pas - 3.8, 6.4, accent)
				end
			end
		end
		-- Grand portail central
		p(pas + 3.4, H - 2, 2.6, 0, (H - 2) / 2, 1, accent, M.Limestone)
		arche(p, 0, 0.6, 2.35, pas - 1, 11, BRONZE)
		p(pas - 1.6, 5.2, 1.4, 0, 14.4, 2.6, rgb(116, 78, 48), M.WoodPlanks) -- moucharabieh
		for k = -2, 2 do
			p(0.16, 5, 0.2, k * 1.15, 14.4, 3.35, OR, M.Metal)
		end
		colonne(parent, 9, 1.4, cf * CFrame.new(0, H - 0.6, -6), mur, M.Sandstone)
		p(8.6, 8.6, 8.6, 0, H + 1.4, -6, OR, M.Metal, "Ball").Reflectance = 0.15
		colonne(parent, 0.35, 3.4, cf * CFrame.new(0, H + 7, -6), OR, M.Metal)
		-- Tour à vent
		local xt = l / 2 - 4
		p(6, 11, 6, xt, H + 5.4, -9, mur, M.Sandstone)
		p(6.8, 0.8, 6.8, xt, H + 11.2, -9, accent, M.Limestone)
		for k = -1, 1 do
			p(1, 6, 0.3, xt + k * 1.7, H + 6.6, -5.95, rgb(84, 62, 44), M.Wood)
		end
	else
		-- Villa moderne : grandes baies, dalles en porte-à-faux, terrasses, bronze et pierre
		p(l, ETAGE, prof, 0, ETAGE / 2, -prof / 2, mur, M.Plaster)
		p(l, ETAGE * (n - 1), prof - 5, 0, ETAGE + ETAGE * (n - 1) / 2, -prof / 2 - 2.5, mur, M.Plaster)
		p(l + 0.6, 0.8, 8, 0, ETAGE, 0.5, BLANC, M.Plaster)
		p(l, 0.12, 0.25, 0, ETAGE - 0.45, 4.2, LED, M.Neon)
		-- Bloc en avancée au premier étage
		local lb = l * 0.46
		local xb = -l / 2 + lb / 2
		p(lb, H - ETAGE - 0.4, 9, xb, ETAGE + (H - ETAGE) / 2 + 0.2, -0.5, accent, M.Limestone)
		for e = 1, n - 1 do
			baie(p, xb, e * ETAGE + 5, 4.05, lb - 3, 6.4)
			-- Terrasses vitrées à côté
			local lt = l - lb - 1
			local xt = l / 2 - lt / 2 - 0.5
			for k = 0, 1 do
				baie(p, xt + (k - 0.5) * lt / 2, e * ETAGE + 4.6, -4.9, lt / 2 - 1.4, 7)
			end
			if e > 1 then
				p(lt + 1, 0.7, 7.5, xt, e * ETAGE, -2, BLANC, M.Plaster)
				p(lt + 1, 0.12, 0.25, xt, e * ETAGE - 0.4, 1.5, LED, M.Neon)
			end
			local g = p(lt, 2.4, 0.15, xt, e * ETAGE + 1.6, if e == 1 then 4.1 else 1.5, rgb(178, 212, 224), M.Glass)
			g.Transparency = 0.55
			p(lt, 0.14, 0.24, xt, e * ETAGE + 2.85, if e == 1 then 4.1 else 1.5, BRONZE, M.Metal)
		end
		-- Rez-de-chaussée : garage, entrée double hauteur, salon vitré
		if o.garage then
			porteDeGarage(p, -l / 2 + 7.5, 11)
		else
			baie(p, -l / 2 + 7.5, 4.8, 0.1, 11, 7.2)
		end
		baie(p, l / 2 - 6, 4.8, 0.1, 9.5, 7.2)
		p(8.4, 9.2, 1, 1, 4.6, 0.3, accent, M.Limestone)
		p(5, 8, 0.5, 1, 4, 0.75, BRONZE, M.WoodPlanks)
		p(0.2, 5, 0.3, 1.9, 4, 1.1, OR, M.Metal)
		for k = 0, 6 do -- lames de bronze
			p(0.3, H - ETAGE - 1, 0.8, -l / 2 + lb + 0.7 + k * 0.85, ETAGE + (H - ETAGE) / 2, -4.4, BRONZE, M.Metal)
		end
		-- Toit terrasse avec pergola
		p(l + 1.6, 0.9, prof - 2, 0, H + 0.4, -prof / 2 - 1.6, BLANC, M.Plaster)
		p(l + 1.7, 0.14, 0.3, 0, H - 0.1, -2.3, LED, M.Neon)
		for _, x in { 2, l / 2 - 2 } do
			for _, z in { -5, -14 } do
				p(0.5, 6.5, 0.5, x, H + 4, z, BRONZE, M.Metal)
			end
		end
		for k = 0, 6 do
			p(l / 2 + 1, 0.4, 0.4, l / 4, H + 7.3, -4 - k * 1.8, BRONZE, M.Metal)
		end
		for k = 0, 1 do
			bloc(parent, Vector3.new(3, 3, 3), cf * CFrame.new(-l / 2 + 4 + k * 6, H + 1.6, -5), VERT, M.LeafyGrass, "Ball")
		end
	end
end

-- Les couleurs des villas voisines (elles se suivent, collées, jamais deux pareilles côte à côte)
local VOISINES = {
	{ l = 40, etages = 3, style = "moderne", mur = { 250, 248, 243 }, accent = { 206, 188, 160 }, garage = true },
	{ l = 40, etages = 2, style = "arabe", mur = { 226, 202, 164 }, accent = { 246, 236, 216 } },
	{ l = 40, etages = 3, style = "moderne", mur = { 236, 226, 208 }, accent = { 122, 116, 110 }, garage = true },
	{ l = 40, etages = 3, style = "arabe", mur = { 240, 226, 200 }, accent = { 252, 246, 232 } },
	{ l = 40, etages = 2, style = "moderne", mur = { 252, 252, 250 }, accent = { 168, 128, 92 }, garage = true },
}

-- Trois villas mitoyennes avec leurs jardins. cf = milieu, façades vers +Z
function Q.rangee(parent, cf, depart, socle)
	for k = 0, 2 do
		local v = VOISINES[(depart + k) % #VOISINES + 1]
		local place = cf * CFrame.new((k - 1) * 40, 0, if k == 1 then 3 else 0)
		Q.villa(parent, place, v)
		A.silhouette(socle, place * CFrame.new(0, 0, -1), v.l - 1, v.etages * ETAGE - 1, 25, C.RGB(v.mur))
		local p = poseur(parent, place)
		p(39.6, 0.24, 36, 0, 0.12, 18, rgb(228, 216, 194), M.Limestone)
		p(13, 0.28, 24, 9, 0.16, 20, rgb(104, 150, 66), M.Grass)
		-- Bassin étroit devant chaque villa, muret, plantes
		p(6, 0.5, 20, -3, 0.2, 20, BLANC, M.Marble)
		p(5, 0.54, 19, -3, 0.22, 20, rgb(52, 178, 214), M.Glass).Reflectance = 0.2
		p(20, 2.2, 1, 9, 1.1, 35, C.RGB(v.mur), M.Limestone)
		p(20, 0.16, 0.2, 9, 1.9, 35.6, LED, M.Neon)
		palmier(parent, place * CFrame.new(12, 0, 24), 15 + k * 2, true)
		for s = 0, 2 do
			bloc(parent, Vector3.new(2.6, 2.6, 2.6), place * CFrame.new(5 + s * 4.6, 1, 32.4), VERT, M.LeafyGrass, "Ball")
		end
	end
end

---------------------------------------------------------------
-- LE CABANON DE PLAGE (niveau 1) : petit, mais on a tout de suite envie d'y habiter
---------------------------------------------------------------
function Q.cabanon(parent, cf)
	local p = poseur(parent, cf)
	local blanc, bleu, bois = rgb(246, 243, 236), rgb(38, 150, 172), rgb(178, 134, 92)
	p(29, 0.7, 27, 0, 0.35, -6.5, rgb(196, 160, 118), M.WoodPlanks) -- terrasse sur toute la façade
	for k = 0, 8 do p(29, 0.03, 0.08, 0, 0.71, 0.5 + k * 0.8, rgb(140, 106, 74), M.Wood).CanCollide = false end
	p(24, 9, 16, 0, 5.2, -11, blanc, M.WoodPlanks)
	for k = 0, 8 do p(24.1, 0.07, 16.1, 0, 1.5 + k, -11, rgb(214, 210, 200), M.Wood) end -- lames de bardage
	for _, x in { -11.9, 11.9 } do p(0.6, 9.2, 0.6, x, 5.2, -3, bleu, M.Wood) end
	-- Toit à deux pentes, débordant sur la terrasse
	for _, s in { -1, 1 } do
		p(15.2, 0.5, 25, s * 6.7, 12.1, -7, rgb(74, 88, 98), M.RoofShingles, nil, CFrame.Angles(0, 0, -s * 0.42))
		p(15.2, 0.6, 0.35, s * 6.7, 12.05, 5.6, blanc, M.Wood, nil, CFrame.Angles(0, 0, -s * 0.42))
		p(0.55, 9, 0.55, s * 11.6, 5, 4.6, blanc, M.Wood) -- poteaux de la terrasse
	end
	p(24, 0.5, 0.5, 0, 9.4, 4.6, blanc, M.Wood)
	for k = 0, 8 do -- les pignons : des lames de bois de plus en plus courtes, sous la pente du toit
		local y = 9.95 + k * 0.5
		local large = 2 * (14.8 - y - 0.25) / 0.4466
		if large > 0.6 then p(math.min(24, large), 0.5, 16, 0, y, -11, if k % 2 == 0 then blanc else rgb(232, 229, 221), M.WoodPlanks) end
	end
	-- Porte vitrée, deux fenêtres à volets turquoise, jardinières
	p(4.4, 7.6, 0.3, 0, 4.5, -2.9, blanc, M.Wood)
	p(3.6, 6.8, 0.3, 0, 4.4, -2.8, bleu, M.Wood)
	p(2.5, 3.6, 0.32, 0, 5.4, -2.76, VITRE, M.Glass).Reflectance = 0.25
	p(0.2, 0.7, 0.2, 1.4, 4.2, -2.5, OR, M.Metal)
	for _, s in { -1, 1 } do
		p(5, 4.4, 0.3, s * 7, 5.6, -2.9, blanc, M.Wood)
		p(4.4, 3.8, 0.32, s * 7, 5.6, -2.86, VITRE, M.Glass).Reflectance = 0.25
		p(0.16, 3.8, 0.36, s * 7, 5.6, -2.84, blanc, M.Wood)
		p(4.4, 0.16, 0.36, s * 7, 5.6, -2.84, blanc, M.Wood)
		for _, d in { -1, 1 } do p(1.1, 4.4, 0.25, s * 7 + d * 3.1, 5.6, -2.75, bleu, M.WoodPlanks) end
		p(4.8, 0.8, 0.9, s * 7, 3, -2.4, bois, M.Wood)
		for k = -2, 2 do bloc(parent, Vector3.new(0.95, 0.95, 0.95), cf * CFrame.new(s * 7 + k * 0.85, 3.6, -2.4), if k % 2 == 0 then rgb(236, 92, 128) else VERT, M.LeafyGrass, "Ball").CanCollide = false end
	end
	-- Guirlande lumineuse, table, fauteuils, hamac, planches de surf
	for k = 0, 10 do
		local x = -11 + k * 2.2
		p(0.34, 0.34, 0.34, x, 8.9 - math.sin(k * math.pi / 5) ^ 2 * 0.7, 4.6, LED, M.Neon, "Ball").CastShadow = false
	end
	colonne(parent, 2.6, 0.2, cf * CFrame.new(-6.5, 2.9, 1.4), bois, M.Wood)
	colonne(parent, 0.35, 2.2, cf * CFrame.new(-6.5, 1.8, 1.4), NOIR, M.Metal)
	for _, s in { -1, 1 } do
		p(2, 0.4, 2, -6.5 + s * 2.8, 1.9, 1.4, blanc, M.Fabric)
		p(0.35, 2.2, 2, -6.5 + s * 3.8, 2.8, 1.4, bois, M.Wood)
		p(1.8, 1.1, 1.8, -6.5 + s * 2.8, 1.2, 1.4, bois, M.Wood)
	end
	for k = 0, 6 do p(1.05, 0.12, 2.3, 4.4 + k, 3.6 - math.sin(k * math.pi / 6) * 1.1, 2, if k % 2 == 0 then rgb(244, 240, 230) else bleu, M.Fabric, nil, CFrame.Angles(0, 0, (k - 3) * 0.16)) end
	for k, c in { rgb(244, 128, 72), rgb(64, 186, 196), rgb(248, 206, 84) } do
		p(0.24, 8.4, 1.9, 12.7 + k * 0.42, 4.8, -5.5 - k * 2, c, M.SmoothPlastic, nil, CFrame.Angles(0, 0, -0.1))
		p(0.26, 8.4, 0.16, 12.7 + k * 0.42, 4.8, -5.5 - k * 2, blanc, M.SmoothPlastic, nil, CFrame.Angles(0, 0, -0.1))
	end
	-- Jardin : pelouse, pas japonais, massifs
	p(33, 0.24, 26, 0, 0.12, 20, rgb(104, 150, 66), M.Grass)
	for k = 0, 5 do colonne(parent, 2.7, 0.12, cf * CFrame.new(math.sin(k * 1.3) * 0.8, 0.28, 9 + k * 3.6), rgb(222, 212, 192), M.Limestone) end
	for _, s in { -1, 1 } do
		for k = 0, 4 do bloc(parent, Vector3.new(2, 2, 2), cf * CFrame.new(s * (3.6 + k * 2.2), 0.9, 8.8), if k % 2 == 0 then VERT else rgb(236, 122, 150), M.LeafyGrass, "Ball").CanCollide = false end
	end
	palmier(parent, cf * CFrame.new(-13, 0, 24), 16)
	palmier(parent, cf * CFrame.new(-15, 0, 12), 13)
end

function Q.piscine(parent, cf, l, prof)
	local p = poseur(parent, cf)
	p(l + 5, 0.5, prof + 5, 0, 0.2, 0, rgb(238, 230, 214), M.Limestone)
	p(l, 0.56, prof, 0, 0.21, 0, rgb(36, 176, 216), M.Glass).Reflectance = 0.25
	for _, s in { -1, 1 } do
		p(l, 0.1, 0.2, 0, 0.48, s * (prof / 2 + 0.2), LED, M.Neon)
	end
	for k = 0, 1 do
		transat(parent, cf * CFrame.new(-3 + k * 6, 0.3, -prof / 2 - 3.6))
	end
	parasol(parent, cf * CFrame.new(0, 0.3, -prof / 2 - 4), BLANC)
end

---------------------------------------------------------------
-- LE PAYSAGE : plage, mer, yachts, gratte-ciel
---------------------------------------------------------------
local VERRES = { rgb(132, 168, 194), rgb(164, 188, 204), rgb(102, 138, 170), rgb(196, 204, 208) }
local function tour(parent, cf, genre, h, k)
	local couleur = VERRES[k % #VERRES + 1]
	local function etage(forme, l, haut, y, angle, teinte)
		local taille = if forme then Vector3.new(haut, l, l) else Vector3.new(l, haut, l)
		local t = bloc(parent, taille, cf * CFrame.new(0, y, 0) * (if forme then COUCHE else CFrame.Angles(0, angle or 0, 0)), teinte or couleur, M.Glass, forme)
		t.Reflectance, t.CastShadow = 0.2, false
	end
	if genre == 0 then -- grande flèche en gradins
		for s = 0, 5 do
			etage("Cylinder", 46 - s * 7.5, h * (0.36 + s * 0.128), h * (0.36 + s * 0.128) / 2)
		end
		etage("Cylinder", 2.5, h * 0.3, h * 1.12, nil, rgb(226, 230, 234))
	elseif genre == 1 then -- tour torsadée
		for s = 0, 9 do
			etage(nil, 32, h / 10, h / 10 * (s + 0.5), s * 0.16)
		end
	elseif genre == 2 then -- tour en forme de voile
		for s = 0, 7 do
			local prof = 44 * math.cos(s / 7.6 * math.pi / 2) + 4
			local t = bloc(parent, Vector3.new(26, h / 8, prof), cf * CFrame.new(0, h / 8 * (s + 0.5), prof / 2), BLANC, M.SmoothPlastic)
			t.CastShadow = false
		end
		bloc(parent, Vector3.new(3, h * 1.15, 3), cf * CFrame.new(0, h * 0.575, -1), rgb(210, 214, 220), M.Metal)
	else -- tour droite avec couronne
		etage(nil, 34, h, h / 2)
		etage(nil, 25, h * 0.12, h * 1.05)
		etage(nil, 35, 3, h * 0.66, nil, BLANC)
		etage(nil, 35, 3, h * 0.33, nil, BLANC)
	end
end

Q.tour = tour
local function yacht(parent, cf)
	local p = poseur(parent, cf)
	p(11, 5, 40, 0, 0.6, 0, BLANC)
	p(5, 11, 14, 0, 0.6, 27, BLANC, nil, "WedgePart", CFrame.Angles(0, math.pi, math.pi / 2))
	p(11.2, 0.7, 40, 0, 1.4, 0, rgb(24, 44, 82))
	p(9, 3.4, 26, 0, 4.8, -3, BLANC)
	p(9.2, 1.5, 24, 0, 5, -2.6, NOIR, M.Glass)
	p(7.4, 3, 15, 0, 8, -4, BLANC)
	p(7.6, 1.3, 13, 0, 8.2, -3.6, NOIR, M.Glass)
	p(8, 0.4, 13, 0, 11, -5, BLANC)
	colonne(parent, 0.4, 6, cf * CFrame.new(0, 14, -7), BLANC, M.Metal)
end

-- z = position de la rue des bases ; xs = centre de chaque terrain ; ecart entre deux terrains
function Q.paysage(parent, z, xs, ecart, socle)
	local largeur = #xs * ecart + 160
	local p = poseur(socle, CFrame.new(0, 0, z)) -- toujours chargé
	-- Sol, promenade, route claire
	p(largeur, 2, 472, 0, -1, -94, rgb(112, 152, 72), M.Grass)
	p(largeur, 0.3, 24, 0, 0.02, 56, rgb(74, 74, 80), M.Asphalt)
	for _, zt in { 41, 71 } do
		p(largeur, 0.5, 6, 0, 0.05, zt, rgb(236, 226, 206), M.Limestone)
	end
	-- Le boulevard : terre-plein fleuri avec palmiers, voies marquées, trottoirs à motifs, lampadaires
	p(largeur, 0.7, 3.4, 0, 0.3, 56, rgb(240, 234, 220), M.Limestone)
	p(largeur, 0.74, 2.7, 0, 0.32, 56, rgb(104, 150, 66), M.Grass)
	for _, z1 in { 44.9, 67.1 } do p(largeur, 0.06, 0.35, 0, 0.17, z1, BLANC).CanCollide = false end
	local rueQ = poseur(parent, CFrame.new(0, 0, z))
	for x = -largeur / 2 + 12, largeur / 2 - 12, 24 do
		local k = (x + largeur / 2) // 24
		for d = 0, 3 do
			bloc(parent, Vector3.one * (1.3 + d % 2 * 0.3), CFrame.new(x + 6 + d * 2.6, 1, z + 56 + (d % 2 - 0.5) * 0.6), ({ rgb(236, 92, 128), VERT, rgb(250, 205, 70), rgb(178, 96, 200) })[(k + d) % 4 + 1], M.LeafyGrass, "Ball").CanCollide = false
		end
		if k % 2 == 0 then palmier(parent, CFrame.new(x, 0.6, z + 56), 18 + k % 3, true) end
		for _, zt in { 41, 71 } do rueQ(5, 0.06, 6, x, 0.31, zt, rgb(214, 196, 166), M.Concrete).CanCollide = false end
	end
	for x = -largeur / 2 + 35, largeur / 2 - 35, 55 do -- lampadaires à double tête
		for _, zt in { 43.2, 68.8 } do
			local l = CFrame.new(x, 0.3, z + zt)
			colonne(parent, 0.9, 0.8, l * CFrame.new(0, 0.4, 0), NOIR, M.Metal)
			colonne(parent, 0.34, 13, l * CFrame.new(0, 6.5, 0), NOIR, M.Metal)
			rueQ(0.3, 0.25, 5, x, 13.2, zt, NOIR, M.Metal)
			for _, s in { -1, 1 } do rueQ(0.7, 0.14, 1.7, x, 13.02, zt + s * 1.9, LED, M.Neon).CastShadow = false end
		end
	end
	for x = -largeur / 2 + 30, largeur / 2 - 30, 55 do
		palmier(parent, CFrame.new(x, 0, z + 73.5), 17, true)
	end
	-- Derrière les villas : grande haie, puis l'avenue au pied des tours
	p(largeur, 8, 4, 0, 4, -62, rgb(66, 112, 50), M.LeafyGrass)
	p(largeur, 0.3, 200, 0, 0.05, -200, rgb(222, 212, 192), M.Limestone)
	p(largeur, 0.34, 30, 0, 0.07, -120, rgb(74, 74, 80), M.Asphalt)
	-- Plage et mer
	p(largeur, 0.4, 68, 0, 0.05, 108, rgb(240, 220, 176), M.Sand)
	p(largeur, 7, 34, 0, -3.3, 159, rgb(240, 220, 176), M.Sand, "WedgePart", CFrame.Angles(0, math.pi, 0))
	p(largeur, 1, 700, 0, -7.6, 480, rgb(226, 206, 164), M.Sand)
	local eau = workspace.Terrain
	eau:FillBlock(CFrame.new(0, -4.6, z + 485), Vector3.new(largeur, 5.6, 680), M.Water)
	eau.WaterColor = rgb(28, 168, 190)
	eau.WaterTransparency, eau.WaterReflectance = 0.65, 0.6
	eau.WaterWaveSize, eau.WaterWaveSpeed = 0.12, 8

	-- Villas mitoyennes : à gauche et à droite de chaque joueur, et en face
	for i = 0, #xs do
		local x = (xs[i] or xs[1] - ecart) + ecart / 2 - 6
		Q.rangee(parent, CFrame.new(x, 0, z - 16), i * 3, socle)
		if i > 0 and i < #xs then
			Q.rangee(parent, CFrame.new(x, 0, z + 112) * CFrame.Angles(0, math.pi, 0), i * 3 + 1, socle)
		end
	end
	-- En face de chaque joueur : la plage, ouverte sur la mer et la ville
	for i, x in xs do
		local plage = CFrame.new(x, 0.25, z)
		for k = -1, 1 do
			local place = plage * CFrame.new(k * 24, 0, 116 + (k % 2) * 6) * CFrame.Angles(0, math.pi, 0)
			parasol(parent, place * CFrame.new(0, 0, -4), if k == 0 then BLANC else rgb(38, 170, 190))
			transat(parent, place * CFrame.new(-2.6, 0, 0))
			transat(parent, place * CFrame.new(2.6, 0, 0))
			palmier(parent, plage * CFrame.new(k * 30 + 12, 0, 92), 14 + k * 2, true)
		end
		-- Cabane des sauveteurs, planches de surf, filet de volley
		local s = poseur(parent, plage * CFrame.new(-44, 0, 118) * CFrame.Angles(0, math.pi + 0.25, 0))
		for _, dx in { -2.6, 2.6 } do for _, dz in { -2.2, 2.2 } do s(0.4, 6, 0.4, dx, 3, dz, BLANC, M.Wood) end end
		s(8, 0.4, 7.4, 0, 6, 0, rgb(206, 176, 134), M.WoodPlanks)
		s(5.6, 5, 4.6, 0, 8.6, -0.6, rgb(38, 170, 190), M.WoodPlanks)
		s(3.6, 2.2, 0.2, 0, 9, 1.75, VITRE, M.Glass)
		s(8, 0.4, 7.6, 0, 11.5, 0, rgb(244, 128, 72), M.WoodPlanks, nil, CFrame.Angles(0.12, 0, 0))
		for k = 0, 6 do s(2.2, 0.2, 0.6, 0, 0.6 + k * 0.85, 8.4 - k * 0.7, BLANC, M.Wood) end
		for k, c in { rgb(248, 206, 84), rgb(236, 92, 128), BLANC } do s(1.6, 7, 0.24, 5 + k * 1.9, 3.3, 0, c, M.SmoothPlastic, nil, CFrame.Angles(0.12, 0, 0)) end
		local v = poseur(parent, plage * CFrame.new(44, 0, 118))
		for _, dx in { -7, 7 } do v(0.35, 7, 0.35, dx, 3.5, 0, BLANC, M.Wood) end
		for k = 0, 3 do v(14, 0.08, 0.08, 0, 4 + k * 0.8, 0, NOIR, M.Fabric).CanCollide = false end
		for k = -6, 6 do v(0.08, 2.5, 0.08, k * 1.08, 5.2, 0, NOIR, M.Fabric).CanCollide = false end
		v(1.1, 1.1, 1.1, 3, 0.7, 3, rgb(250, 240, 200), nil, "Ball")
		if i % 2 == 0 then
			yacht(socle, CFrame.new(x - 40, -1.4, z + 260) * CFrame.Angles(0, 1.1, 0))
		end
	end
	-- Gratte-ciel : de l'autre côté de la mer, et derrière les villas
	p(largeur, 6, 150, 0, -2.8, 770, rgb(232, 214, 172), M.Sand)
	local n = 0
	for x = -largeur / 2 + 60, largeur / 2 - 60, 74 do
		n += 1
		tour(socle, CFrame.new(x, 0, z + 745 + (n * 37) % 50) * CFrame.Angles(0, math.pi, 0), (n * 3) % 4, 130 + (n * 53) % 130 + (if n % 8 == 0 then 130 else 0), n)
	end
	for x = -largeur / 2 + 90, largeur / 2 - 90, 96 do
		n += 1
		tour(socle, CFrame.new(x, 0, z - 230 - (n * 31) % 60), if n % 3 == 0 then 1 else 3, 90 + (n * 47) % 110, n)
	end
end

-- Belles voitures garées devant les villas (posées quand les carrosseries sont prêtes)
function Q.voitures(parent, z, xs, ecart)
	local choix = { { "supercar", rgb(250, 190, 30) }, { "suv", rgb(20, 20, 24) }, { "sport", rgb(200, 24, 30) }, { "supercar", rgb(240, 242, 245) }, { "berline", rgb(30, 40, 70) } }
	for i, x in xs do
		local v = choix[i % #choix + 1]
		A.vehicule(parent, v[1], v[2], CFrame.new(x + ecart / 2 - 58, 0.3, z + 14), true, true)
	end
end

return Q
