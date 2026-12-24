--[[ HORIZON : prolonge le monde dans toutes les directions pour qu'on n'en voie jamais le bout.
     Loin du joueur, les maisons sont simples (peu de pièces) : la brume cache la différence. ]]
local A = require(script.Parent:WaitForChild("Atelier"))
local Q = require(script.Parent:WaitForChild("Quartier"))
local H = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, VITRE = rgb(248, 246, 240), rgb(74, 112, 134)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)
local PORTEE = 5000 -- distance couverte de chaque côté

-- Pièce de décor lointain : pas d'ombre, pas de collision
local function loin(parent, taille, cf, couleur, matiere, forme)
	local p = A.bloc(parent, taille, cf, couleur, matiere, forme)
	p.CastShadow, p.CanCollide, p.CanTouch, p.CanQuery = false, false, false, false
	return p
end

-- Grande surface découpée en dalles (une pièce Roblox mesure 2048 au maximum)
local function etendue(parent, x1, x2, z1, z2, y, couleur, matiere, solide)
	local nx, nz = math.ceil((x2 - x1) / 2000), math.ceil((z2 - z1) / 2000)
	local lx, lz = (x2 - x1) / nx, (z2 - z1) / nz
	for i = 1, nx do
		for k = 1, nz do
			local p = loin(parent, Vector3.new(lx, 1, lz), CFrame.new(x1 + (i - 0.5) * lx, y - 0.5, z1 + (k - 0.5) * lz), couleur, matiere)
			p.CanCollide = solide == true
		end
	end
end
H.etendue = etendue

local function colline(parent, x, z, y, l, h, prof, couleur, matiere)
	local p = loin(parent, Vector3.new(l, h * 2, prof), CFrame.new(x, y, z), couleur, matiere)
	local s = Instance.new("SpecialMesh")
	s.MeshType = Enum.MeshType.Sphere
	s.Parent = p
end

-- Murs invisibles : on ne peut pas marcher jusqu'au décor lointain
local function limites(parent, x1, x2, z1, z2)
	local function mur(taille, cf)
		local p = A.bloc(parent, taille, cf, BLANC)
		p.Transparency, p.CastShadow, p.CanQuery = 1, false, false
	end
	for x = x1, x2 - 1, (x2 - x1) / 2 do
		local l = (x2 - x1) / 2
		mur(Vector3.new(l, 120, 4), CFrame.new(x + l / 2, 50, z1))
		mur(Vector3.new(l, 120, 4), CFrame.new(x + l / 2, 50, z2))
	end
	mur(Vector3.new(4, 120, z2 - z1), CFrame.new(x1, 50, (z1 + z2) / 2))
	mur(Vector3.new(4, 120, z2 - z1), CFrame.new(x2, 50, (z1 + z2) / 2))
end

---------------------------------------------------------------
-- MAISONS SIMPLES (façade vers +Z)
---------------------------------------------------------------
local MURS = { rgb(236, 226, 206), rgb(214, 196, 168), rgb(240, 236, 226), rgb(222, 206, 184), rgb(204, 208, 206) }
local TOITS = { rgb(168, 92, 66), rgb(150, 82, 62), rgb(82, 84, 92), rgb(176, 104, 74) }
local function maison(parent, cf, k)
	local l, h = 32 + k % 3 * 4, 11 + k % 2 * 7
	local toit = TOITS[k % #TOITS + 1]
	loin(parent, Vector3.new(l, h, 24), cf * CFrame.new(0, h / 2, -12), MURS[k % #MURS + 1], M.Plaster)
	loin(parent, Vector3.new(l + 3, 8, 14), cf * CFrame.new(0, h + 4, -5.5) * DEMI_TOUR, toit, M.ClayRoofTiles, "WedgePart")
	loin(parent, Vector3.new(l + 3, 8, 14), cf * CFrame.new(0, h + 4, -18.5), toit, M.ClayRoofTiles, "WedgePart")
	loin(parent, Vector3.new(10, 7.6, 0.4), cf * CFrame.new(-l / 2 + 8, 3.8, 0.1), BLANC, M.Metal)
	loin(parent, Vector3.new(4, 7.4, 0.4), cf * CFrame.new(l / 2 - 6, 3.7, 0.1), rgb(112, 70, 46), M.Wood)
	for y = 5.4, h - 4, 7.6 do
		loin(parent, Vector3.new(l * 0.2, 3.8, 0.4), cf * CFrame.new(if y < 6 then 2 else -l * 0.25, y, 0.1), VITRE, M.Glass)
		loin(parent, Vector3.new(l * 0.2, 3.8, 0.4), cf * CFrame.new(if y < 6 then 2 else l * 0.25, y, 0.1), VITRE, M.Glass)
	end
end
local function villa(parent, cf, k)
	local n = 2 + k % 2
	local h = n * 9.5
	local mur = if k % 3 == 1 then rgb(228, 206, 170) else BLANC
	loin(parent, Vector3.new(40, h, 26), cf * CFrame.new(0, h / 2, -13), mur, M.Plaster)
	loin(parent, Vector3.new(41.5, 0.9, 30), cf * CFrame.new(0, h + 0.4, -12), BLANC, M.Plaster)
	for e = 0, n - 1 do
		loin(parent, Vector3.new(36, 6.4, 0.4), cf * CFrame.new(0, e * 9.5 + 4.8, 0.1), VITRE, M.Glass)
		loin(parent, Vector3.new(41, 0.7, 4), cf * CFrame.new(0, e * 9.5 + 9.2, 1.6), BLANC, M.Plaster)
	end
	if k % 3 == 1 then
		loin(parent, Vector3.new(9, 9, 9), cf * CFrame.new(0, h + 1.5, -9), rgb(214, 170, 84), M.Metal, "Ball")
	else
		loin(parent, Vector3.new(17, h - 9, 6), cf * CFrame.new(-11.5, 9.5 + (h - 9) / 2, 0.8), rgb(196, 172, 140), M.Limestone)
	end
end
local function arbre(parent, x, z, k)
	local h = 7 + k % 4 * 1.5
	loin(parent, Vector3.new(h, 1.4, 1.4), CFrame.new(x, h / 2, z) * COUCHE, rgb(96, 70, 50), M.Wood, "Cylinder")
	local r = 3.6 + k % 3 * 0.7
	for b = 0, 5 do -- vus de loin : six bouquets suffisent
		local a, y = b * 2.4 + k, if b == 5 then 1 else b % 2 * 0.5
		local d, large = r * (1.35 + b % 3 * 0.16), if b == 5 then 0 else r * 0.72
		loin(parent, Vector3.new(d, d, d), CFrame.new(x + math.cos(a) * large, h + 1.5 + y * r * 1.1, z + math.sin(a) * large), rgb(56, 88, 42):Lerp(rgb(118, 146, 72), y * 0.6 + k % 3 * 0.12), M.LeafyGrass, "Ball")
	end
end
local function rue(parent, z, couleur)
	etendue(parent, -PORTEE, PORTEE, z - 12, z + 12, 0.12, couleur, M.Asphalt, true)
	for x = -1500, 1500, 60 do
		loin(parent, Vector3.new(22, 0.1, 0.5), CFrame.new(x, 0.14, z), rgb(232, 230, 222))
	end
end

---------------------------------------------------------------
-- LE VILLAGE DES CLIENTS. demi = moitié de la largeur déjà construite en détail
---------------------------------------------------------------
function H.village(parent, demi)
	etendue(parent, -PORTEE, PORTEE, -PORTEE, PORTEE, -0.15, rgb(98, 136, 66), M.Grass, true)
	-- La rue principale continue des deux côtés, bordée de maisons
	for _, s in { -1, 1 } do
		local a, b = if s == 1 then demi else -PORTEE, if s == 1 then PORTEE else -demi
		etendue(parent, a, b, 45, 71, 0.15, rgb(58, 58, 62), M.Asphalt, true)
		for _, z in { 41, 75 } do
			etendue(parent, a, b, z - 3, z + 3, 0.28, rgb(184, 182, 178), M.Concrete, true)
		end
		for i = 0, 13 do
			local x = s * (demi + 30 + i * 54)
			maison(parent, CFrame.new(x, 0, 14 - i % 3 * 4), i * 5 + 1)
			maison(parent, CFrame.new(x + 8, 0, 98 + i % 2 * 4) * DEMI_TOUR, i * 3 + 2)
			arbre(parent, x + 27 * s, 26, i)
			arbre(parent, x - 20 * s, 84, i + 1)
		end
	end
	-- Autres rues du village, devant et derrière
	for _, z in { -130, 184 } do
		rue(parent, z, rgb(62, 62, 66))
	end
	local n = 0
	for _, r in { { -96, true }, { -164, false }, { 152, false }, { 216, true } } do
		for x = -1300, 1300, 58 do
			n += 1
			local cote = (n * 13) % 9 - 4
			-- « true » : façade tournée vers −Z
			maison(parent, CFrame.new(x + cote, 0, r[1]) * (if r[2] then DEMI_TOUR else CFrame.identity), n)
			if n % 2 == 0 then
				arbre(parent, x + 29 + cote, r[1] + (if r[2] then 8 else -8), n)
			end
		end
	end
	-- Entre les jardins de la rue principale : des arbres ferment la vue
	for x = -demi + 15, demi - 15, 26 do
		arbre(parent, x, -62 - (x // 1 * 7) % 9, (x // 26) % 7)
	end
	-- L'église du village
	local e = CFrame.new(40, 0, 285)
	loin(parent, Vector3.new(26, 22, 50), e * CFrame.new(0, 11, 25), rgb(226, 214, 190), M.Limestone)
	loin(parent, Vector3.new(16, 58, 16), e * CFrame.new(0, 29, -6), rgb(232, 220, 196), M.Limestone)
	for _, tour in { CFrame.identity, DEMI_TOUR } do
		loin(parent, Vector3.new(16, 26, 8), e * CFrame.new(0, 71, -6) * tour * CFrame.new(0, 0, -4), rgb(74, 82, 98), M.Slate, "WedgePart")
		loin(parent, Vector3.new(29, 11, 26 / 2), e * CFrame.new(0, 27.5, 25) * CFrame.Angles(0, math.pi / 2, 0) * tour * CFrame.new(0, 0, -6.5), rgb(74, 82, 98), M.Slate, "WedgePart").Size = Vector3.new(52, 11, 14)
	end
	-- Forêt puis collines, de plus en plus hautes et bleutées
	for k = 0, 89 do
		local a = k * 2.399
		local r = 420 + (k * 97) % 420
		local x, z = math.cos(a) * r * 1.7, math.sin(a) * r + 30
		if math.abs(z - 40) > 260 then
			arbre(parent, x, z, k)
		end
	end
	for k = 0, 23 do
		local a = k * math.pi / 12
		local x, z = math.cos(a), math.sin(a)
		colline(parent, x * 2100, z * 1150 + 40, -30, 1100, 120 + (k * 53) % 90, 700, if k % 2 == 0 then rgb(92, 128, 66) else rgb(104, 138, 74), M.Grass)
		colline(parent, x * 3300, z * 2300 + 40, -60, 1900, 330 + (k * 71) % 260, 1300, rgb(108, 132, 112), M.Grass)
	end
	limites(parent, -demi - 60, demi + 60, -90, 130)
end

---------------------------------------------------------------
-- LE BORD DE MER : le quartier continue des deux côtés, la mer va jusqu'à l'horizon
---------------------------------------------------------------
function H.bordDeMer(parent, z, demi)
	-- Terre, plage et mer à perte de vue
	etendue(parent, -PORTEE, PORTEE, z - PORTEE, z + 74, -0.2, rgb(206, 190, 154), M.Sand, true)
	for _, s in { -1, 1 } do
		local a, b = if s == 1 then demi else -PORTEE, if s == 1 then PORTEE else -demi
		etendue(parent, a, b, z - 330, z + 74, 0, rgb(112, 152, 72), M.Grass, true)
		etendue(parent, a, b, z + 44, z + 68, 0.17, rgb(74, 74, 80), M.Asphalt, true)
		for _, zt in { 41, 71 } do
			etendue(parent, a, b, z + zt - 3, z + zt + 3, 0.3, rgb(236, 226, 206), M.Limestone, true)
		end
		etendue(parent, a, b, z + 74, z + 146, 0.25, rgb(240, 220, 176), M.Sand, true)
		etendue(parent, a, b, z - 135, z - 105, 0.24, rgb(74, 74, 80), M.Asphalt, true)
		for x = demi, demi + 1900, 1000 do -- pente douce de la plage
			loin(parent, Vector3.new(1000, 7, 34), CFrame.new(s * (x + 500), -3.3, z + 159) * DEMI_TOUR, rgb(240, 220, 176), M.Sand, "WedgePart")
		end
		-- Vraie eau près du joueur
		local eau = workspace.Terrain
		eau:FillBlock(CFrame.new(s * (demi + 700), -4.6, z + 485), Vector3.new(1400, 5.6, 680), M.Water)
		for i = 0, 23 do
			local x = s * (demi + 24 + i * 42 + (i // 3) * 26)
			villa(parent, CFrame.new(x, 0, z - 14 - i % 3 * 3), i)
			if i % 6 < 3 then
				villa(parent, CFrame.new(x, 0, z + 112) * DEMI_TOUR, i + 2)
			end
			if i % 3 == 0 then
				Q.palmier(parent, CFrame.new(x, 0, z + 73.5), 17, true)
				Q.palmier(parent, CFrame.new(x + 20, 0, z + 34), 15, true)
			end
		end
	end
	etendue(parent, -PORTEE, PORTEE, z + 140, z + 860, -7.2, rgb(214, 200, 160), M.Sand)
	-- Au large : mer lointaine, au même niveau que la vraie eau
	etendue(parent, -PORTEE, PORTEE, z + 820, z + PORTEE, -1.9, rgb(52, 158, 176), M.SmoothPlastic)
	for _, s in { -1, 1 } do
		local a, b = if s == 1 then demi + 1400 else -PORTEE, if s == 1 then PORTEE else -demi - 1400
		etendue(parent, a, b, z + 150, z + 820, -1.9, rgb(52, 158, 176), M.SmoothPlastic)
	end
	-- Deuxième ligne de villas, le long de l'avenue
	local n = 0
	for x = -demi - 900, demi + 900, 47 do
		n += 1
		if n % 5 ~= 0 then
			villa(parent, CFrame.new(x, 0, z - 145), n)
		else
			Q.palmier(parent, CFrame.new(x, 0, z - 142), 16, true)
		end
	end
	-- La ville continue : tours simples de plus en plus loin
	local teintes = { rgb(132, 168, 194), rgb(176, 194, 206), rgb(110, 146, 176), rgb(204, 208, 210) }
	for k = 0, 89 do
		local x = -4000 + k * 90 + (k * 37) % 50
		local h = 110 + (k * 67) % 230
		local l = 30 + (k * 13) % 22
		local devant = k % 3 == 0 and math.abs(x) > demi
		local zt = if devant then z + 770 else z - 380 - (k * 83) % 520
		loin(parent, Vector3.new(l, h, l), CFrame.new(x, h / 2, zt), teintes[k % 4 + 1], M.Glass).Reflectance = 0.15
		loin(parent, Vector3.new(l * 0.7, h * 0.14, l * 0.7), CFrame.new(x, h * 1.06, zt), teintes[(k + 1) % 4 + 1], M.Glass)
	end
	for _, s in { -1, 1 } do
		etendue(parent, if s == 1 then demi else -PORTEE, if s == 1 then PORTEE else -demi, z + 695, z + 845, 0.2, rgb(232, 214, 172), M.Sand)
	end
	-- Dunes puis montagnes au fond des terres et au bout de la côte
	for k = 0, 12 do
		local x = -4200 + k * 700
		colline(parent, x, z - 1350 - (k % 3) * 160, -40, 1300, 130 + (k * 41) % 80, 700, rgb(222, 196, 146), M.Sand)
		colline(parent, x + 300, z - 2700, -60, 1900, 250 + (k * 89) % 170, 1300, rgb(206, 194, 182), M.SmoothPlastic)
	end
	for _, s in { -1, 1 } do
		colline(parent, s * 3600, z - 260, -50, 1700, 210, 700, rgb(214, 196, 166), M.Sand)
		colline(parent, s * 4400, z + 900, -60, 1900, 240, 1500, rgb(204, 200, 194), M.SmoothPlastic)
	end
	-- Petites îles au large
	for k = 0, 5 do
		colline(parent, -2600 + k * 1050, z + 1500 + (k * 7) % 4 * 260, -14, 420, 70 + k % 3 * 40, 240, rgb(122, 144, 96), M.Grass)
	end
	limites(parent, -demi - 40, demi + 40, z - 75, z + 230)
end

return H
