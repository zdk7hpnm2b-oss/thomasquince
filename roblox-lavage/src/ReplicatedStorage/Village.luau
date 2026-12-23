--[[ VILLAGE DES CLIENTS : maisons mitoyennes, commerces, placettes, mobilier de rue.
     V.SCENES dit où se trouvent les habitants (Habitants.luau les anime sur l'écran de chaque joueur). ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local D = require(script.Parent:WaitForChild("Decor"))
local V = {}
local bloc = A.bloc
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR, BOIS = rgb(248, 246, 240), rgb(34, 36, 42), rgb(140, 100, 66)
local VITRE, FEUILLE, PIERRE = rgb(116, 156, 182), rgb(78, 122, 54), rgb(206, 198, 182)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)
local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)
V.ECART = 150          -- distance entre deux clients
V.FACADES = 87         -- ligne des commerces, de l'autre côté de la rue
V.SCENES = {}          -- { cf, genre, gens = { { x, z, angle, pose, enfant } }, phrases }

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
local function scene(cf, genre, gens, phrases)
	table.insert(V.SCENES, { cf = cf, genre = genre, gens = gens, phrases = phrases })
end

---------------------------------------------------------------
-- MAISONS ET COMMERCES. Façade vers +Z, cf = milieu du bas de la façade.
---------------------------------------------------------------
local ENDUITS = { rgb(240, 226, 198), rgb(232, 200, 158), rgb(236, 208, 196), rgb(206, 220, 224), rgb(246, 240, 226), rgb(222, 206, 172), rgb(214, 222, 196) }
local VOLETS = { rgb(74, 112, 132), rgb(92, 122, 86), rgb(156, 74, 62), rgb(66, 82, 120), rgb(120, 96, 74) }
local TUILES = { rgb(178, 96, 68), rgb(160, 84, 62), rgb(112, 90, 84), rgb(188, 108, 76) }

local function fenetre(p, x, y, volet, fleurie)
	p(3.7, 4.7, 0.3, x, y, 0, BLANC)
	p(4.6, 0.7, 0.35, x, y + 2.65, 0.03, PIERRE, M.Limestone) -- linteau et appui en pierre
	p(4.4, 0.3, 0.8, x, y - 2.45, 0.2, PIERRE, M.Limestone)
	p(3.1, 0.14, 0.34, x, y + 0.6, 0.1, BLANC)
	p(3.1, 4.1, 0.3, x, y, 0.08, VITRE, M.Glass).Reflectance = 0.25
	p(0.18, 4.1, 0.34, x, y, 0.1, BLANC)
	for _, s in { -1, 1 } do
		p(1.5, 4.6, 0.25, x + s * 2.7, y, 0.08, volet, M.WoodPlanks)
	end
	if fleurie then
		p(3.6, 0.7, 0.9, x, y - 2.7, 0.5, rgb(150, 84, 60), M.Slate)
		for k = -1, 1 do
			p(1.2, 1.2, 1.2, x + k * 1.1, y - 2.1, 0.5, if k == 0 then rgb(236, 88, 112) else rgb(244, 130, 150), M.Grass, "Ball").CanCollide = false
		end
	end
end

local function toiture(parent, cf, l, h, prof, tuile, mur)
	local ht, demi = 7, prof / 2
	local pente = math.atan2(ht, demi)
	for _, s in { 1, -1 } do
		bloc(parent, Vector3.new(l, ht, demi), cf * CFrame.new(0, h + ht / 2, -demi + s * demi / 2) * (if s == 1 then DEMI_TOUR else CFrame.identity), mur, M.Plaster, "WedgePart")
		bloc(parent, Vector3.new(l + 0.6, 0.55, math.sqrt(ht * ht + demi * demi) + 1.6), cf * CFrame.new(0, h + ht / 2, -demi + s * demi / 2) * CFrame.Angles(s * pente, 0, 0) * CFrame.new(0, 0.3, s * 0.6), tuile, M.ClayRoofTiles)
	end
	local p = poseur(parent, cf)
	local zinc = rgb(170, 174, 178)
	bloc(parent, Vector3.new(l + 0.4, 0.55, 0.55), cf * CFrame.new(0, h - 0.45, 0.95), zinc, M.Metal, "Cylinder") -- gouttière et descente
	colonne(parent, 0.36, h - 0.8, cf * CFrame.new(l / 2 - 1.5, h / 2 - 0.4, 0.45), zinc, M.Metal)
	bloc(parent, Vector3.new(l + 0.6, 0.9, 0.9), cf * CFrame.new(0, h + ht + 0.3, -demi), tuile:Lerp(NOIR, 0.12), M.ClayRoofTiles, "Cylinder") -- faîtage
	p(2.7, 0.35, 2.7, l * 0.3, h + 9.1, -demi - 2.5, PIERRE, M.Limestone)
	for _, s in { -0.55, 0.55 } do colonne(parent, 0.7, 1.1, cf * CFrame.new(l * 0.3 + s, h + 9.7, -demi - 2.5), rgb(172, 98, 70), M.Brick) end
	p(2.2, 6, 2.2, l * 0.3, h + 6, -demi - 2.5, rgb(160, 104, 82), M.Brick)
end

function V.maison(parent, cf, l, n, socle)
	local p = poseur(parent, cf)
	local mur, volet = ENDUITS[n % #ENDUITS + 1], VOLETS[n % #VOLETS + 1]
	local h, prof = if n % 3 == 0 then 13 else 19, 22
	p(l, h, prof, 0, h / 2, -prof / 2, mur, if n % 4 == 0 then M.Limestone else M.Plaster)
	p(l + 0.1, 1.3, prof + 0.2, 0, 0.65, -prof / 2, rgb(150, 144, 134), M.Slate)
	toiture(parent, cf, l, h, prof, TUILES[n % #TUILES + 1], mur)
	if socle then A.silhouette(socle, cf, l, h, prof, mur, TUILES[n % #TUILES + 1]) end
	for _, s in { -1, 1 } do -- chaînes d'angle en pierre
		p(1.1, h, 0.4, s * (l / 2 - 0.5), h / 2, 0.05, PIERRE, M.Limestone)
	end
	local xp = if n % 2 == 0 then -l / 2 + 6 else l / 2 - 6
	p(4.6, 8, 0.35, xp, 4, 0.1, PIERRE, M.Limestone)
	p(3.5, 7.2, 0.35, xp, 3.7, 0.22, volet:Lerp(NOIR, 0.15), M.WoodPlanks)
	p(5, 0.5, 2.4, xp, 0.25, 1.2, PIERRE, M.Limestone)
	local sens = if xp < 0 then 1 else -1
	for k = 1, 2 do
		fenetre(p, xp + sens * k * 8.6, 5.4, volet, k == 1)
	end
	if h > 14 then
		for k = -1, 1 do
			fenetre(p, k * l * 0.31, 14, volet, k == 0)
		end
	end
	-- Jardin de devant : allée, clôture, buissons, boîte aux lettres
	local prof2 = 38 - (cf.Position.Z)
	if prof2 > 14 then
		p(3.6, 0.16, prof2 - 1, xp, 0.09, prof2 / 2, PIERRE, M.Cobblestone)
		for x = -l / 2 + 0.6, l / 2 - 0.5, 1.9 do
			if math.abs(x - xp) > 2.6 then p(0.9, 2.5, 0.22, x, 1.25, prof2 - 1.4, BLANC, M.WoodPlanks) end
		end
		for _, s in { -1, 1 } do
			local bord = xp + s * 2.5
			local long = if s == 1 then l / 2 - bord else bord + l / 2
			if long > 2 then p(long, 0.25, 0.3, bord + s * long / 2, 1.7, prof2 - 1.55, BLANC, M.WoodPlanks) end
		end
		for k = 0, 3 do
			local x = xp + sens * (4 + k * 5)
			p(2.6, 2.2, 2.6, x, 0.9, 2.6, FEUILLE:Lerp(rgb(120, 160, 70), k * 0.15), M.LeafyGrass, "Ball")
		end
		p(1, 0.9, 1.4, xp - sens * 3.2, 3, prof2 - 1.4, VOLETS[(n + 2) % #VOLETS + 1], M.Metal)
		p(0.3, 2.6, 0.3, xp - sens * 3.2, 1.3, prof2 - 1.4, BOIS, M.Wood)
	end
	return xp, sens
end

local COMMERCES = {
	{ nom = "BOULANGERIE", couleur = rgb(150, 92, 48) }, { nom = "CAFÉ DE LA PLACE", couleur = rgb(160, 44, 48) }, { nom = "ÉPICERIE", couleur = rgb(54, 122, 74) },
	{ nom = "FLEURISTE", couleur = rgb(186, 84, 132) }, { nom = "PIZZERIA", couleur = rgb(190, 62, 42) }, { nom = "LIBRAIRIE", couleur = rgb(46, 78, 126) },
	{ nom = "COIFFEUR", couleur = rgb(52, 56, 68) }, { nom = "FROMAGERIE", couleur = rgb(206, 150, 50) }, { nom = "GLACIER", couleur = rgb(70, 160, 176) },
}
function V.commerce(parent, cf, l, n, lequel, socle)
	local p = poseur(parent, cf)
	local o = COMMERCES[lequel]
	local mur, volet = ENDUITS[(n * 3) % #ENDUITS + 1], VOLETS[(n * 2) % #VOLETS + 1]
	local h, prof = if n % 2 == 0 then 19 else 21, 22
	p(l, h, prof, 0, h / 2, -prof / 2, mur, M.Plaster)
	toiture(parent, cf, l, h, prof, TUILES[(n + 1) % #TUILES + 1], mur)
	A.silhouette(socle, cf, l, h, prof, mur, TUILES[(n + 1) % #TUILES + 1])
	-- Devanture en bois peint, vitrine éclairée, porte, enseigne
	p(l - 1, 9.6, 0.5, 0, 4.8, 0.1, o.couleur, M.WoodPlanks)
	p(l * 0.56, 6, 0.3, -l * 0.16, 4.4, 0.3, rgb(255, 226, 170), M.Neon).Transparency = 0.35
	local v = p(l * 0.56, 6, 0.2, -l * 0.16, 4.4, 0.5, VITRE, M.Glass)
	v.Transparency, v.Reflectance = 0.45, 0.2
	for k = 0, 4 do -- marchandises en vitrine
		p(1.7, 1.2 + k % 3 * 0.5, 0.6, -l * 0.16 + (k - 2) * 2.6, 2.1 + k % 3 * 0.25, 0.42, o.couleur:Lerp(ENDUITS[k + 1], 0.75), M.Fabric)
	end
	p(3.8, 7.4, 0.3, l * 0.3, 3.8, 0.35, BLANC)
	p(3, 6.6, 0.3, l * 0.3, 3.6, 0.45, VITRE, M.Glass).Reflectance = 0.2
	local enseigne = p(l - 2, 1.7, 0.4, 0, 8.7, 0.5, o.couleur:Lerp(NOIR, 0.35), M.SmoothPlastic)
	D.ecriteau(enseigne, Enum.NormalId.Back, o.nom, rgb(255, 240, 206))
	for k = 0, 7 do -- store rayé
		local lb = (l - 2) / 8
		p(lb, 0.2, 4.4, -l / 2 + 1 + lb * (k + 0.5), 7, 2.4, if k % 2 == 0 then o.couleur else BLANC, M.Fabric, nil, CFrame.Angles(math.rad(16), 0, 0)).CanCollide = false
	end
	for k = -1, 1 do
		fenetre(p, k * l * 0.31, 14.6, volet, k ~= 0)
	end
	-- Devant : bacs, cageots, ardoise
	if lequel == 3 or lequel == 4 then
		for k = 0, 3 do
			p(2.4, 1.2, 1.8, -l * 0.4 + k * 3, 1.1, 2.6, BOIS, M.WoodPlanks)
			for s = 0, 2 do
				p(1, 1, 1, -l * 0.4 + k * 3 + (s - 1) * 0.7, 1.95, 2.6, Color3.fromHSV((k * 0.21 + s * 0.05 + lequel * 0.3) % 1, 0.75, 0.85), M.SmoothPlastic, "Ball")
			end
		end
	else
		local a = p(1.9, 2.8, 0.2, l * 0.08, 1.4, 4, NOIR, M.Slate, nil, CFrame.Angles(math.rad(-10), 0, 0))
		D.ecriteau(a, Enum.NormalId.Back, "OUVERT", BLANC, Enum.Font.PatrickHand)
	end
end

---------------------------------------------------------------
-- MOBILIER
---------------------------------------------------------------
local function banc(parent, cf)
	local p = poseur(parent, cf)
	p(6, 0.3, 1.8, 0, 1.6, 0, BOIS, M.WoodPlanks)
	p(6, 1.4, 0.25, 0, 2.7, -0.95, BOIS, M.WoodPlanks, nil, CFrame.Angles(math.rad(-10), 0, 0))
	for _, s in { -1, 1 } do p(0.3, 1.6, 1.7, s * 2.5, 0.8, 0, NOIR, M.Metal) end
end
local function lampadaire(parent, cf)
	colonne(parent, 0.9, 1, cf * CFrame.new(0, 0.5, 0), NOIR, M.Metal)
	colonne(parent, 0.35, 11, cf * CFrame.new(0, 5.5, 0), NOIR, M.Metal)
	bloc(parent, Vector3.new(1.3, 1.7, 1.3), cf * CFrame.new(0, 11.8, 0), rgb(255, 232, 184), M.Neon).Transparency = 0.2
	bloc(parent, Vector3.new(1.8, 0.4, 1.8), cf * CFrame.new(0, 12.8, 0), NOIR, M.Metal)
	for _, s in { -1, 1 } do -- paniers fleuris
		local fleur = if s == 1 then rgb(226, 88, 120) else rgb(240, 180, 66)
		for k = 0, 4 do
			bloc(parent, Vector3.one * (0.75 + k % 2 * 0.2), cf * CFrame.new(s * 1.2 + math.cos(k * 1.26) * 0.42, 8.5 + k % 2 * 0.35, math.sin(k * 1.26) * 0.42), if k % 3 == 0 then FEUILLE else fleur:Lerp(BLANC, k * 0.06), M.LeafyGrass, "Ball").CanCollide = false
		end
	end
end
local function arbre(parent, cf, n)
	A.arbre(parent, cf, 8 + n % 3, n * 7 + 3, FEUILLE:Lerp(rgb(110, 146, 70), n % 4 * 0.12), 13)
end
local function fanions(parent, x, z1, z2)
	local TEINTES = { rgb(232, 80, 72), rgb(250, 200, 70), rgb(70, 160, 210), rgb(110, 184, 104) }
	for _, z in { z1, z2 } do
		colonne(parent, 0.4, 17, CFrame.new(x, 8.5, z), NOIR, M.Metal)
	end
	for k = 1, 13 do
		local a = k / 14
		local y = 17 - math.sin(a * math.pi) * 3
		local f = bloc(parent, Vector3.new(0.08, 1.5, 1.3), CFrame.new(x, y - 0.7, z1 + (z2 - z1) * a), TEINTES[k % 4 + 1], M.Fabric)
		f.CanCollide = false
	end
end

---------------------------------------------------------------
-- LES PLACETTES (4 sortes). cf = milieu, la rue est vers +Z
---------------------------------------------------------------
local PLACES = {}
PLACES[0] = function(parent, cf) -- terrasse du café
	local p = poseur(parent, cf)
	for k = 0, 3 do
		local x, z = -11 + (k % 2) * 20, if k < 2 then 1 else -14
		local t = cf * CFrame.new(x, 0, z)
		colonne(parent, 3.4, 0.25, t * CFrame.new(0, 2.7, 0), BLANC, M.Marble)
		colonne(parent, 0.35, 10, t * CFrame.new(0, 5, 0), BLANC, M.Metal)
		for s = 0, 2 do
			colonne(parent, 9 - s * 2.8, 0.35, t * CFrame.new(0, 9.4 + s * 0.35, 0), if s % 2 == 0 then rgb(176, 48, 50) else BLANC, M.Fabric)
		end
		for _, s in { -1, 1 } do
			p(1.7, 0.25, 1.7, x + s * 3.4, 1.7, z, BOIS, M.WoodPlanks)
			p(0.22, 2.2, 1.7, x + s * 4.2, 2.8, z, BOIS, M.WoodPlanks)
			p(1.4, 1.6, 1.4, x + s * 3.4, 0.8, z, NOIR, M.Metal).Transparency = 0.4
			colonne(parent, 0.4, 0.5, t * CFrame.new(s * 0.8, 3.1, 0.3 * s), BLANC, M.SmoothPlastic)
		end
		if k ~= 3 then
			scene(t, "table", { { -3.4, 0, -90, "assis" }, { 3.4, 0, 90, "assis" } }, { "Un café, s'il vous plaît !", "Il fait bon aujourd'hui.", "Tu as vu cette voiture ?", "Ha ha ha !", "Et toi, le travail ?", "On prend un dessert ?" })
		end
	end
	scene(cf * CFrame.new(-1, 0, -6), "serveur", { { 0, 0, 0, "debout" } }, { "Et voilà !", "Ça sera tout ?", "J'arrive tout de suite !" })
end
PLACES[1] = function(parent, cf) -- fontaine, bancs, pigeons
	local f = cf * CFrame.new(0, 0, -7)
	colonne(parent, 14, 1.8, f * CFrame.new(0, 0.9, 0), PIERRE, M.Limestone)
	colonne(parent, 12.4, 0.3, f * CFrame.new(0, 1.75, 0), rgb(84, 176, 206), M.Glass)
	colonne(parent, 1.6, 6, f * CFrame.new(0, 3, 0), PIERRE, M.Limestone)
	colonne(parent, 6, 0.7, f * CFrame.new(0, 5, 0), PIERRE, M.Limestone)
	local jet = bloc(parent, Vector3.new(1.2, 1.2, 1.2), f * CFrame.new(0, 6.6, 0), PIERRE, M.Limestone, "Ball")
	local eau = Instance.new("ParticleEmitter")
	eau.Texture = "rbxasset://textures/particles/smoke_main.dds"
	eau.Color = ColorSequence.new(rgb(214, 238, 250))
	local bruit = Instance.new("Sound")
	bruit.SoundId, bruit.Volume, bruit.Looped = "rbxassetid://" .. C.SonFontaine, 0.5, true
	bruit.RollOffMinDistance, bruit.RollOffMaxDistance, bruit.Playing = 8, 80, true
	bruit.Parent = jet
	eau.Lifetime, eau.Speed, eau.Rate = NumberRange.new(0.9, 1.2), NumberRange.new(8, 11), 45
	eau.SpreadAngle, eau.Acceleration = Vector2.new(24, 24), Vector3.new(0, -20, 0)
	eau.Size, eau.Transparency = NumberSequence.new(0.3, 0.8), NumberSequence.new(0.35, 1)
	eau.Parent = jet
	for _, s in { -1, 1 } do
		local b = cf * CFrame.new(s * 15, 0, -7) * CFrame.Angles(0, -s * math.pi / 2, 0)
		banc(parent, b)
		if s == 1 then
			scene(b, "banc", { { -1.5, 0, 180, "assis" }, { 1.5, 0, 180, "assis" } }, { "On est bien, ici.", "Regarde les pigeons !", "Mon petit-fils adore ce village.", "Ah, le soleil..." })
		end
	end
	scene(cf * CFrame.new(-7, 0, 6), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" }, { 0, -2.4, 180, "debout" } }, { "Tu viens au marché ?", "Non, c'est pas vrai ?!", "Ha ha, trop drôle !", "On se retrouve à 18 h ?", "Le village est animé !" })
	scene(cf * CFrame.new(8, 0, 6), "pigeons", {}, {})
end
PLACES[2] = function(parent, cf) -- marché
	local TOILES = { rgb(206, 70, 60), rgb(64, 138, 88), rgb(236, 176, 60) }
	for k = 0, 2 do
		local e = cf * CFrame.new(-14 + k * 14, 0, -5)
		local p = poseur(parent, e)
		p(9.6, 2.6, 3.6, 0, 1.3, 0, BOIS, M.WoodPlanks)
		for c = 0, 3 do
			p(2.1, 0.7, 3, -3.5 + c * 2.35, 2.9, 0.1, rgb(188, 150, 104), M.Wood)
			for s = 0, 3 do
				p(0.95, 0.95, 0.95, -3.95 + c * 2.35 + s % 2 * 0.9, 3.4, -0.6 + s // 2 * 1.3, Color3.fromHSV((c * 0.11 + k * 0.27) % 1, 0.8, 0.88), M.SmoothPlastic, "Ball").CanCollide = false
			end
		end
		for _, x in { -4.6, 4.6 } do
			for _, z in { -2.4, 2.4 } do p(0.3, 8.4, 0.3, x, 4.2, z, BLANC, M.Metal) end
		end
		for s = 0, 5 do
			p(1.7, 0.2, 7, -4.25 + s * 1.7, 8.6, 0.2, if s % 2 == 0 then TOILES[k + 1] else BLANC, M.Fabric, nil, CFrame.Angles(math.rad(12), 0, 0))
		end
		scene(e, "etal", { { 0, -3, 180, "debout" }, { -1 + k, 4.4, 0, "debout" } }, { "Elles sont belles, mes tomates !", "Goûtez-moi ça !", "Un kilo, s'il vous plaît.", "C'est tout frais de ce matin !", "Merci, bonne journée !" })
	end
end
PLACES[3] = function(parent, cf) -- jeux pour enfants
	local p = poseur(parent, cf)
	p(40, 0.12, 22, 0, 0.32, -9, rgb(120, 162, 84), M.Grass)
	-- Toboggan
	p(4, 0.3, 4, -12, 5.6, -14, rgb(238, 186, 56), M.SmoothPlastic)
	for _, x in { -13.8, -10.2 } do
		for _, z in { -15.8, -12.2 } do p(0.35, 8, 0.35, x, 4, z, rgb(214, 66, 58), M.Metal) end
	end
	p(2.6, 0.3, 10, -12, 2.9, -7.6, rgb(60, 142, 214), M.SmoothPlastic, nil, CFrame.Angles(math.rad(32), 0, 0))
	for k = 0, 4 do p(3, 0.25, 0.35, -12, 0.9 + k * 1.1, -16.2, rgb(214, 66, 58), M.Metal) end
	-- Balançoire
	p(12, 0.4, 0.4, 10, 8, -14, rgb(66, 142, 88), M.Metal)
	for _, x in { 4.2, 15.8 } do
		for _, s in { -1, 1 } do p(0.35, 8.6, 0.35, x, 4, -14 + s * 1.6, rgb(66, 142, 88), M.Metal, nil, CFrame.Angles(s * 0.38, 0, 0)) end
	end
	for _, x in { 7.5, 12.5 } do
		p(1.8, 0.2, 0.9, x, 2, -14, BOIS, M.Wood)
		for _, s in { -0.8, 0.8 } do p(0.08, 6, 0.08, x + s, 5, -14, NOIR, M.Metal) end
	end
	banc(parent, cf * CFrame.new(14, 0, -3))
	scene(cf * CFrame.new(14, 0, -3), "banc", { { -1.4, 0, 180, "assis" } }, { "Doucement, les enfants !", "Pas sur la route !", "Encore cinq minutes !" })
	scene(cf * CFrame.new(-1, 0.38, -4), "ballon", { { -7, 0, -90, "debout", true }, { 7, 0, 90, "debout", true } }, { "À toi !", "Ouais !", "Trop fort !", "Passe !", "But !!" })
end

---------------------------------------------------------------
-- TOUT LE VILLAGE. n terrains, largeur = longueur de la rue
---------------------------------------------------------------
function V.centre(i, n)
	return (i - (n + 1) / 2) * V.ECART
end

function V.construire(parent, n, largeur, socle)
	-- Côté clients : deux maisons mitoyennes entre chaque client
	for i = 1, n + 1 do
		local x = V.centre(i, n)
		for k = 0, 1 do
			local l = if k == 0 then 34 else 32
			local cf = CFrame.new(x + (if k == 0 then -71 else -38), 0, if (i + k) % 2 == 0 then -6 else -10)
			local xp, sens = V.maison(parent, cf, l, i * 2 + k, socle)
			if (i + k) % 3 == 0 then
				scene(cf * CFrame.new(xp + sens * 10, 0, 6), "arrose", { { 0, 0, 0, "debout" } }, { "Elles ont soif, mes fleurs !", "Bonjour, voisin !", "Quel beau temps !" })
			elseif (i + k) % 3 == 1 then
				scene(cf * CFrame.new(xp, 0, 40 - 2 * k), "causerie", { { -1.9, 0, -90, "debout" }, { 1.9, 0, 90, "debout" } }, { "Vous avez vu ce lavage ?", "Moi, je veux la même !", "Et les enfants, ça va ?", "Bonne journée !", "Il paraît qu'il est doué." })
			end
		end
	end
	-- En face : commerces, placette, commerce…
	bloc(socle, Vector3.new(largeur, 0.5, 11), CFrame.new(0, 0.03, 83.5), rgb(196, 184, 164), M.Cobblestone)
	for i = 1, n do
		local place = CFrame.new(V.centre(i, n), 0, V.FACADES) * DEMI_TOUR
		for k = 0, 2 do
			V.commerce(parent, place * CFrame.new(-28 + k * 27, 0, 0), 27, i * 3 + k, if i % 4 == 0 and k == 0 then 2 else ({ 1, 3, 4, 5, 6, 7, 8, 9 })[(i * 3 + k) % 8 + 1], socle)
		end
		V.maison(parent, place * CFrame.new(-59, 0, 0), 34, i * 5 + 1, socle)
		local p = place * CFrame.new(49, 0, 0)
		bloc(parent, Vector3.new(49, 0.5, 44), p * CFrame.new(0, 0.05, -18), rgb(204, 192, 170), M.Cobblestone)
		for _, s in { -1, 1 } do arbre(parent, p * CFrame.new(s * 20, 0.2, -18), i + s) end
		PLACES[i % 4](parent, p * CFrame.new(0, 0.3, 0))
		V.maison(parent, p * CFrame.new(0, 0, -38), 46, i * 7 + 3, socle) -- la place est fermée au fond
	end
	-- La chaussée : caniveaux, réparations, plaques d'égout
	local usure = Random.new(12)
	for _, z in { 45.4, 70.6 } do bloc(socle, Vector3.new(largeur, 0.05, 0.9), CFrame.new(0, 0.165, z), rgb(112, 110, 106), M.Concrete) end
	for i = 1, n do
		local x = V.centre(i, n)
		for k = 1, 5 do
			bloc(parent, Vector3.new(usure:NextNumber(4, 16), 0.04, usure:NextNumber(1.5, 4)), CFrame.new(x + usure:NextNumber(-70, 70), 0.165 + k * 0.001, usure:NextNumber(48, 61)), rgb(46, 46, 50), M.Asphalt).CanCollide = false
		end
		for _, dx in { -44, 14 } do
			colonne(parent, 2.4, 0.05, CFrame.new(x + dx, 0.18, 54), rgb(78, 78, 80), M.DiamondPlate).CanCollide = false
			colonne(parent, 2.8, 0.04, CFrame.new(x + dx, 0.172, 54), rgb(40, 40, 43), M.Concrete).CanCollide = false
		end
	end
	-- Mobilier de la rue
	for i = 1, n do
		local x = V.centre(i, n)
		for _, dx in { -62, -26, 26, 62 } do
			lampadaire(parent, CFrame.new(x + dx, 0.3, if math.abs(dx) == 26 then 45 - 1.4 else 72.6))
		end
		arbre(parent, CFrame.new(x + 50, 0, 34), i)
		fanions(parent, x - 74, 43.4, 73)
		fanions(parent, x - 21, 43.4, 73)
		for k = 0, 6 do -- passage piéton
			bloc(parent, Vector3.new(5.5, 0.06, 1.9), CFrame.new(x + 34, 0.2, 47 + k * 3.7), BLANC)
		end
	end
	bloc(socle, Vector3.new(largeur, 0.06, 0.3), CFrame.new(0, 0.18, 63.4), BLANC) -- places de parking
end

-- Maison habitée posée sur un terrain où personne ne travaille : jamais de trou dans la rue
function V.maisonVide(sol, i)
	local m = Instance.new("Folder")
	m.Name = "Vide" .. i
	V.maison(m, sol * CFrame.new(3, 0, -8), 34, i * 4 + 2)
	V.maison(m, sol * CFrame.new(38, 0, -10), 36, i * 4 + 5)
	return m
end

-- Voitures des habitants, garées devant les commerces
V.scene = scene
function V.garer(parent, n)
	local choix = { { "citadine", rgb(70, 130, 170) }, { "break", rgb(200, 200, 196) }, { "compacte", rgb(170, 50, 44) }, { "fourgonnette", rgb(236, 232, 220) }, { "suv", rgb(60, 72, 62) } }
	for i = 1, n do
		local v = choix[i % #choix + 1]
		local m = A.vehicule(parent, v[1], v[2], CFrame.new(V.centre(i, n) + 8 + i % 3 * 6, 0.18, 67.4) * CFrame.Angles(0, math.pi / 2, 0), false, true)
		m.Name = "Garee"
	end
end

-- Le bord de mer du lobby est vivant lui aussi
function V.scenesPlage(z, xs)
	for i, x in xs do
		scene(CFrame.new(x - 14, 0.3, z + 72), "causerie", { { -2, 0, -90, "debout" }, { 2, 0, 90, "debout" } }, { "Quelle vue !", "On va se baigner ?", "Tu as vu ce garage ?", "J'adore ce quartier." })
		if i % 2 == 0 then
			scene(CFrame.new(x + 2, 0.25, z + 88), "ballon", { { -7, 0, -90, "debout", true }, { 7, 0, 90, "debout", true } }, { "À toi !", "Attrape !", "Trop bien !" })
		end
	end
end

-- Les scènes sont rangées dans ReplicatedStorage : l'écran de chaque joueur les lit pour animer les habitants
function V.publier(parent)
	local dossier = Instance.new("Folder")
	dossier.Name = "Scenes"
	for i, s in V.SCENES do
		local f, gens = Instance.new("Folder"), {}
		f.Name = "Scene" .. i
		for _, g in s.gens do
			table.insert(gens, table.concat({ g[1], g[2], g[3], g[4], if g[5] then 1 else 0 }, ","))
		end
		f:SetAttribute("cf", s.cf)
		f:SetAttribute("genre", s.genre)
		f:SetAttribute("gens", table.concat(gens, ";"))
		f:SetAttribute("phrases", table.concat(s.phrases, "|"))
		f.Parent = dossier
	end
	dossier.Parent = parent
end

return V
