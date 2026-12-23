--[[ DÉCOR : le camion du laveur, sa base, les maisons des clients ]]
local Players = game:GetService("Players")
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local Q = require(script.Parent:WaitForChild("Quartier"))
local D = {}
local bloc = A.bloc
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR, ACIER = Color3.new(1, 1, 1), rgb(26, 27, 31), rgb(150, 155, 164)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)   -- cylindre debout
local TRAVERS = CFrame.Angles(0, math.pi / 2, 0)  -- cylindre vers l'avant

-- Renvoie une fonction qui pose des pièces autour d'un repère
local function poseur(parent, repere)
	return function(x, y, z, dx, dy, dz, couleur, matiere, forme, angle)
		local cf = repere * CFrame.new(dx, dy, dz)
		if angle then cf *= angle end
		return bloc(parent, Vector3.new(x, y, z), cf, couleur, matiere, forme)
	end
end
-- Cylindre debout : diamètre, hauteur
local function colonne(parent, d, h, cf, couleur, matiere)
	return bloc(parent, Vector3.new(h, d, d), cf * COUCHE, couleur, matiere, "Cylinder")
end
local function lumiere(part, couleur, force, portee)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range = couleur, force, portee
	l.Parent = part
end
local function ecriteau(part, face, texte, couleur, police)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.RichText = true
	t.Font = police or Enum.Font.BuilderSansExtraBold
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = g
	return t
end
D.ecriteau = ecriteau

---------------------------------------------------------------
-- PRODUITS
---------------------------------------------------------------
local function flacon(parent, cf, couleur, spray)
	colonne(parent, 0.46, 0.8, cf * CFrame.new(0, 0.4, 0), couleur, M.SmoothPlastic)
	bloc(parent, Vector3.new(0.48, 0.34, 0.34), cf * CFrame.new(0, 0.4, 0), BLANC)
	colonne(parent, 0.2, 0.2, cf * CFrame.new(0, 0.9, 0), NOIR)
	if spray then
		bloc(parent, Vector3.new(0.2, 0.18, 0.42), cf * CFrame.new(0, 1.05, -0.08), rgb(230, 60, 50))
		bloc(parent, Vector3.new(0.1, 0.28, 0.08), cf * CFrame.new(0, 0.9, -0.2), rgb(230, 60, 50))
	end
end
local function bidon(parent, cf, couleur)
	bloc(parent, Vector3.new(0.95, 1.15, 0.75), cf * CFrame.new(0, 0.58, 0), couleur)
	bloc(parent, Vector3.new(0.97, 0.6, 0.5), cf * CFrame.new(0, 0.5, 0), BLANC)
	colonne(parent, 0.3, 0.22, cf * CFrame.new(-0.25, 1.25, 0), NOIR)
	bloc(parent, Vector3.new(0.45, 0.14, 0.2), cf * CFrame.new(0.2, 1.24, 0), couleur)
end

---------------------------------------------------------------
-- LE CAMION. L'arrière (−Z) est ouvert et montre tout le matériel acheté.
---------------------------------------------------------------
function D.camion(parent, cf, niveaux, nomJoueur)
	local dossier = Instance.new("Folder")
	dossier.Name = "Camion"
	local n = niveaux.camion
	local corps, bande = C.RGB(C.CouleurCamion[n]), C.RGB(C.CouleurBande[n])
	A.vehicule(dossier, "camion", corps, cf, n >= 4)
	local p = poseur(dossier, cf)

	-- Habillage extérieur : bandes et logo des deux côtés
	for _, cote in { -1, 1 } do
		p(0.06, 0.35, 11.6, cote * 3.92, 2.1, -3.6, bande)
		if n >= 2 then
			p(0.06, 0.16, 11.6, cote * 3.92, 2.55, -3.6, bande)
		end
		local plaque = p(0.05, 2, 9.4, cote * 3.92, 3.75, -4.6, corps)
		ecriteau(plaque, if cote == 1 then Enum.NormalId.Right else Enum.NormalId.Left,
			"LAVAGE PREMIUM\n<font size=\"38\">" .. nomJoueur .. " • à domicile</font>", if n == 1 then rgb(60, 80, 110) else bande)
		-- Portes arrière ouvertes, avec rangement
		local charniere = cf * CFrame.new(cote * 3.75, 0, -9.45) * CFrame.Angles(0, cote * math.rad(-18), 0)
		local q = poseur(dossier, charniere)
		q(0.22, 6.5, 3.2, 0, 4.95, -1.6, corps)
		q(0.06, 5.6, 2.7, -cote * 0.13, 4.95, -1.6, rgb(52, 55, 62))
		for k = 0, 1 do
			q(0.55, 0.12, 2.3, -cote * 0.4, 3 + k * 1.7, -1.6, ACIER, M.Metal)
			q(0.08, 0.4, 2.3, -cote * 0.66, 3.25 + k * 1.7, -1.6, ACIER, M.Metal)
			for i = 0, 2 do
				flacon(dossier, charniere * CFrame.new(-cote * 0.38, 3.06 + k * 1.7, -0.9 - i * 0.7), Color3.fromHSV((i * 0.17 + k * 0.4 + (cote + 1) * 0.12) % 1, 0.75, 0.95), true)
			end
		end
	end

	-- Intérieur : sol antidérapant, parois, éclairage
	p(6.4, 0.1, 11.8, 0, 1.85, -4.1, rgb(74, 78, 86), M.DiamondPlate)
	p(6.4, 6.1, 0.1, 0, 4.95, 1.8, rgb(62, 66, 74), M.Metal)
	for _, x in { -1.1, 1.1 } do
		local led = p(0.22, 0.1, 10.5, x, 7.98, -4.2, rgb(255, 250, 238), if n >= 2 then M.Neon else M.SmoothPlastic)
		if n >= 2 then lumiere(led, rgb(255, 246, 230), 1.6, 12) end
	end

	-- ÉTAGÈRES À GAUCHE : mousses, savons, cires (plus le niveau monte, plus c'est rempli)
	local bois = if n >= 4 then rgb(44, 46, 52) else rgb(176, 138, 96)
	local matBois = if n >= 4 then M.Metal else M.WoodPlanks
	for etage = 0, 2 do
		local y = 2.5 + etage * 1.75
		p(1.7, 0.14, 9, -2.35, y, -5.4, bois, matBois)
		p(0.08, 0.3, 9, -1.52, y + 0.2, -5.4, ACIER, M.Metal)
	end
	for _, z in { -9.8, -5.4, -1 } do
		p(0.16, 6, 0.16, -1.55, 4.9, z, ACIER, M.Metal)
	end
	local mousse = C.RGB(C.CouleurMousse[niveaux.mousse])
	for i = 1, 2 + niveaux.mousse do
		bidon(dossier, cf * CFrame.new(-2.3, 2.57, -9.9 + i * 1.15), mousse:Lerp(Color3.fromHSV(i * 0.13 % 1, 0.7, 0.9), 0.35))
	end
	for i = 1, 3 + niveaux.cire * 2 do
		flacon(dossier, cf * CFrame.new(-2.1, 4.32, -9.9 + i * 0.66), Color3.fromHSV((0.08 + i * 0.11) % 1, 0.8, 0.95), i % 2 == 0)
	end
	-- Piles de microfibres, gants et brosses
	local tissus = { rgb(150, 140, 125), rgb(70, 150, 230), rgb(255, 205, 60), rgb(160, 90, 220), rgb(240, 90, 80) }
	for pile = 1, 1 + niveaux.serviette do
		for k = 0, 3 do
			p(1.15, 0.17, 0.95, -2.3, 6.17 + k * 0.18, -10.2 + pile * 1.2, tissus[(pile + k - 1) % niveaux.serviette + 1], M.Fabric)
		end
	end
	for i = 1, niveaux.gant do
		p(0.7, 0.4, 0.6, -2.3, 6.3, -2.4 + i * 0.7 - 0.9, rgb(40 + i * 30, 200 - i * 20, 90), M.Fabric)
	end

	-- À DROITE : cuve d'eau, nettoyeur haute pression, enrouleur, aspirateur, brosses
	local jet = niveaux.jet
	local hCuve = 1.9 + jet * 0.45
	p(2, hCuve, 3, 2.1, 1.9 + hCuve / 2, 0, rgb(205, 230, 245), M.Glass).Transparency = 0.45
	p(1.85, hCuve * 0.8, 2.85, 2.1, 1.95 + hCuve * 0.4, 0, rgb(70, 160, 225), M.Glass).Transparency = 0.25
	p(2.1, 0.12, 3.1, 2.1, 1.9 + hCuve, 0, ACIER, M.Metal)
	local jaune = ({ rgb(120, 125, 130), rgb(245, 200, 40), rgb(245, 200, 40), rgb(230, 60, 40), rgb(240, 185, 60) })[jet]
	p(1.7, 0.2, 2.4, 2.15, 2.15, -3.3, NOIR)
	p(1.45, 1.1, 1.3, 2.15, 2.85, -2.9, jaune)
	p(1.2, 0.95, 0.95, 2.15, 2.75, -4.05, NOIR, M.Metal, "Cylinder")
	p(0.12, 0.45, 0.45, 1.4, 3, -2.9, BLANC, nil, "Cylinder")
	p(0.12, 1.1, 0.12, 1.45, 3.4, -4.4, NOIR)
	-- Enrouleur de tuyau
	p(1.2, 1.9, 1.9, 2.3, 5.6, -3.4, rgb(30, 34, 40), M.Rubber, "Cylinder")
	for _, x in { 1.62, 2.98 } do
		p(0.1, 2.3, 2.3, x, 5.6, -3.4, jaune, M.Metal, "Cylinder")
	end
	-- Aspirateur
	colonne(dossier, 1.5, 1.6, cf * CFrame.new(2.2, 2.7, -6.2), rgb(200, 40, 36))
	colonne(dossier, 1.6, 0.4, cf * CFrame.new(2.2, 3.7, -6.2), NOIR)
	p(1.5, 0.3, 0.3, 1.9, 4.2, -6.4, rgb(60, 62, 68), M.Rubber, "Cylinder", CFrame.Angles(0, 0.6, 0.5))
	-- Panneau d'outils : brosses et pistolets accrochés
	p(0.12, 3, 5, 3.1, 5.9, -7.6, rgb(58, 62, 70), M.Metal)
	for i = 1, 1 + niveaux.brosse do
		local z = -9.9 + i * 0.8
		p(0.18, 1.5, 0.18, 2.9, 5.9, z, rgb(25, 25, 28))
		colonne(dossier, 0.5, 0.75, cf * CFrame.new(2.85, 6.7, z), ({ rgb(230, 230, 230), rgb(60, 170, 90), rgb(40, 130, 230), rgb(240, 110, 40), rgb(240, 190, 60) })[math.min(i, 5)], M.Fabric)
	end
	-- Seaux au bord du camion
	for k, couleur in { rgb(35, 95, 215), rgb(215, 50, 46) } do
		colonne(dossier, 1.35, 1.35, cf * CFrame.new(1.2 + (k - 1) * 1.45, 2.6, -8.6), couleur)
		colonne(dossier, 1.2, 0.1, cf * CFrame.new(1.2 + (k - 1) * 1.45, 3.26, -8.6), BLANC, M.Snow)
	end

	-- Améliorations du camion
	if n >= 3 then -- galerie et store
		for _, x in { -2.6, 2.6 } do
			p(0.16, 0.16, 11, x, 9.05, -3.6, NOIR, M.Metal)
		end
		for z = -8.6, 1.4, 2.5 do
			p(5.4, 0.12, 0.2, 0, 9.05, z, NOIR, M.Metal)
		end
		local store = CFrame.Angles(0, 0, math.rad(-10))
		for k = 0, 7 do
			bloc(dossier, Vector3.new(5, 0.1, 1.25), cf * CFrame.new(3.7, 8.2, -8.4 + k * 1.25) * store * CFrame.new(2.5, 0, 0), if k % 2 == 0 then bande else BLANC, M.Fabric).CanCollide = false
		end
	end
	if n >= 4 then
		p(4.6, 0.35, 0.8, 0, 8.75, 2.1, NOIR)
		for x = -2, 2, 0.5 do
			p(0.4, 0.25, 0.1, x, 8.78, 2.52, if n == 5 then rgb(255, 205, 90) else rgb(120, 220, 255), M.Neon)
		end
	end
	if n >= 5 then
		for _, x in { -3.4, 3.4 } do
			lumiere(p(0.15, 0.12, 9, x, 0.75, -0.5, rgb(255, 190, 60), M.Neon), rgb(255, 180, 60), 2, 9)
		end
	end
	dossier.Parent = parent
	return dossier
end

---------------------------------------------------------------
-- VÉGÉTATION ET MAISONS
---------------------------------------------------------------
local VERTS = { rgb(70, 112, 48), rgb(84, 128, 56), rgb(60, 100, 44) }
local function boule(parent, d, cf, couleur, matiere)
	local b = bloc(parent, Vector3.new(d, d, d), cf, couleur, matiere, "Ball")
	return b
end
local function plante(parent, cf, genre, h)
	if genre == "palmier" then return Q.palmier(parent, cf, 17) end
	local a = Random.new(math.floor(math.abs(cf.Position.X * 7 + cf.Position.Z * 3)))
	h = h or 9
	colonne(parent, 1.5, h, cf * CFrame.new(0, h / 2, 0), rgb(96, 70, 50), M.Wood)
	for k = 1, 9 do
		local t = k * 2.4
		boule(parent, a:NextNumber(4.5, 7), cf * CFrame.new(math.cos(t) * a:NextNumber(1, 3), h + a:NextNumber(-0.5, 5), math.sin(t) * a:NextNumber(1, 3)), VERTS[k % 3 + 1], M.LeafyGrass).CanCollide = false
	end
end
local function buisson(parent, cf, fleur)
	for k = -1, 1 do
		boule(parent, 2 - math.abs(k) * 0.4, cf * CFrame.new(k * 0.95, 0.55, 0), VERTS[k + 2], M.LeafyGrass)
		if fleur then
			boule(parent, 0.35, cf * CFrame.new(k * 0.8, 1.45, 0.4), fleur)
			boule(parent, 0.3, cf * CFrame.new(k * 0.8 + 0.4, 1.1, 0.85), fleur)
		end
	end
end

local function fenetre(parent, cf, l, h, volets)
	local p = poseur(parent, cf)
	p(l, h, 0.15, 0, 0, 0, rgb(238, 232, 220), M.Fabric)
	local v = p(l, h, 0.1, 0, 0, 0.16, rgb(120, 160, 185), M.Glass)
	v.Transparency, v.Reflectance = 0.35, 0.25
	for _, s in { -1, 1 } do
		p(0.28, h + 0.5, 0.45, s * (l / 2 + 0.08), 0, 0.12, BLANC)
		p(l + 0.4, 0.28, 0.45, 0, s * (h / 2 + 0.08), 0.12, BLANC)
	end
	p(0.14, h, 0.3, 0, 0, 0.14, BLANC)
	p(l, 0.12, 0.3, 0, h * 0.12, 0.14, BLANC)
	p(l + 1, 0.22, 0.8, 0, -h / 2 - 0.3, 0.3, rgb(214, 210, 202), M.Concrete)
	if volets then
		for _, s in { -1, 1 } do
			p(l * 0.44, h + 0.3, 0.2, s * (l * 0.72 + 0.3), 0, 0.12, volets, M.WoodPlanks)
		end
	end
end
local function garage(parent, cf, l, h, couleur)
	local p = poseur(parent, cf)
	p(l + 0.9, h + 0.45, 0.3, 0, h / 2 + 0.2, 0, rgb(236, 234, 228))
	for k = 0, 3 do
		p(l, h / 4 - 0.08, 0.3, 0, h / 4 * (k + 0.5), 0.12, couleur, M.Metal)
		for c = -1, 1 do
			p(l * 0.27, h / 4 - 0.7, 0.1, c * l * 0.32, h / 4 * (k + 0.5), 0.3, couleur:Lerp(NOIR, 0.08), if k == 3 then M.Glass else M.Metal)
		end
	end
	p(1.1, 0.12, 0.2, 0, 0.9, 0.35, NOIR, M.Metal)
end
local function applique(parent, cf)
	bloc(parent, Vector3.new(0.4, 0.9, 0.4), cf, NOIR, M.Metal)
	lumiere(bloc(parent, Vector3.new(0.3, 0.5, 0.3), cf * CFrame.new(0, -0.05, 0.12), rgb(255, 226, 170), M.Neon), rgb(255, 214, 150), 0.8, 10)
end

-- La façade est tournée vers +Z ; cf = milieu du bas de la façade
function D.maison(parent, h, cf)
	local p = poseur(parent, cf)
	local mur, toit = C.RGB(h.mur), C.RGB(h.toit)
	local matMur, matToit = M[h.matMur], M[h.matToit]
	local volets = h.volets and C.RGB(h.volets)
	local prof = 26
	p(h.l, h.h, prof, 0, h.h / 2, -prof / 2, mur, matMur)
	p(h.l + 0.5, 1.2, prof + 0.5, 0, 0.6, -prof / 2, rgb(140, 136, 130), M.Slate)
	if h.plat then
		p(h.l + 4, 0.9, prof + 5, 0, h.h + 0.45, -prof / 2 + 0.6, toit, matToit)
		p(h.l + 4.2, 0.25, prof + 5.2, 0, h.h + 0.1, -prof / 2 + 0.6, rgb(232, 230, 226))
		p(h.l * 0.28, h.h, 1.2, h.l * 0.33, h.h / 2, 0.2, if h.accent == "WoodPlanks" then rgb(142, 100, 66) else rgb(74, 76, 82), M[h.accent])
		p(h.l * 0.55, 0.7, 5, -h.l * 0.14, 10.2, 1.8, toit, matToit)
	else
		local ht, demi = 8, prof / 2
		for _, s in { 1, -1 } do
			local tour = if s == 1 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
			bloc(parent, Vector3.new(h.l, ht, demi), cf * CFrame.new(0, h.h + ht / 2, -demi + s * demi / 2) * tour, mur, matMur, "WedgePart")
			local pente = math.atan2(ht, demi)
			bloc(parent, Vector3.new(h.l + 3, 0.55, math.sqrt(ht * ht + demi * demi) + 2), cf * CFrame.new(0, h.h + ht / 2 + 0.05, -demi + s * demi / 2) * CFrame.Angles(s * pente, 0, 0) * CFrame.new(0, 0.25, s * 0.8), toit, matToit)
			p(h.l + 3.2, 0.4, 0.45, 0, h.h - 0.85, -demi + s * (demi + 1.35), rgb(232, 230, 226))
		end
		p(2.4, 7, 2.4, h.l * 0.3, h.h + 7, -demi - 3, rgb(150, 92, 74), M.Brick)
		p(2.9, 0.4, 2.9, h.l * 0.3, h.h + 10.6, -demi - 3, rgb(120, 116, 110), M.Concrete)
	end

	-- Garages à gauche, porte d'entrée à droite
	local premier = -h.l / 2 + 8.5
	for i = 1, h.garages do
		garage(parent, cf * CFrame.new(premier + (i - 1) * 12.5, 0, 0.15), 10.5, 8, if h.plat then rgb(62, 65, 72) else rgb(228, 226, 220))
	end
	applique(parent, cf * CFrame.new(premier - 6.3, 6.5, 0.4))
	local xp = h.l / 2 - 6.5
	p(4.6, 8.3, 0.4, xp, 4.7, 0.9, rgb(240, 238, 232))
	p(3.8, 7.6, 0.4, xp, 4.5, 1.05, if h.plat then rgb(40, 42, 48) else rgb(110, 66, 42), M.Wood)
	for k = 0, 2 do
		p(2.6, 1.7, 0.15, xp, 2.4 + k * 2.2, 1.28, if h.plat then rgb(56, 58, 66) else rgb(128, 80, 52), M.Wood)
	end
	p(0.25, 0.9, 0.3, xp - 1.4, 4.4, 1.45, rgb(210, 180, 110), M.Metal)
	p(7, 0.6, 4, xp, 0.3, 2.4, rgb(186, 182, 174), M.Concrete)
	p(5.6, 0.3, 5, xp, 0.15, 3.4, rgb(186, 182, 174), M.Concrete)
	p(3, 0.06, 1.6, xp, 0.63, 2.6, rgb(90, 70, 52), M.Carpet)
	if not h.plat then
		p(7.6, 0.4, 4.6, xp, 9.4, 2.2, toit, matToit, nil, CFrame.Angles(math.rad(12), 0, 0))
		for _, s in { -3.2, 3.2 } do
			colonne(parent, 0.5, 8.7, cf * CFrame.new(xp + s, 4.7, 3.7), BLANC)
		end
	end
	applique(parent, cf * CFrame.new(xp - 3, 6.5, 1.1))

	-- Fenêtres
	local milieu = premier + (h.garages - 1) * 12.5 + 6
	for x = milieu + 3.6, xp - 5, 8 do
		fenetre(parent, cf * CFrame.new(x, 5.4, 0.1), 3.6, 4, volets)
	end
	if h.h >= 17 then
		local pas = if h.plat then 9 else 8.5
		for x = -h.l / 2 + 6, h.l / 2 - 5, pas do
			fenetre(parent, cf * CFrame.new(x, h.h - 4.2, if h.plat and x > h.l * 0.19 then 0.85 else 0.1), if h.plat then 6 else 3.4, 4.6, volets)
		end
	end
	if h.balcon then
		local g = p(h.l * 0.55, 2.6, 0.15, -h.l * 0.14, 11.9, 4.2, rgb(170, 205, 220), M.Glass)
		g.Transparency = 0.55
		p(h.l * 0.55, 0.15, 0.25, -h.l * 0.14, 13.2, 4.2, ACIER, M.Metal)
	end
	if h.colonnes then
		for k = -1, 1, 2 do
			for s = 0, 1 do
				colonne(parent, 1.6, h.h - 1, cf * CFrame.new(xp + k * (4.2 + s * 0.01), h.h / 2, 3.8), rgb(250, 244, 230), M.Marble)
			end
		end
		p(12, 1.2, 6, xp, h.h - 0.4, 2.6, rgb(250, 244, 230), M.Marble)
	end
	-- Buissons fleuris au pied du mur
	local fleurs = { rgb(235, 90, 130), rgb(250, 205, 70), rgb(180, 120, 230) }
	for x = milieu + 2, xp - 5, 3.4 do
		buisson(parent, cf * CFrame.new(x, 0, 2), fleurs[math.floor(x) % 3 + 1])
	end
end

-- Un vrai personnage Roblox (corps R15) pour le client
local PEAUX = { rgb(244, 208, 178), rgb(224, 172, 132), rgb(160, 108, 76), rgb(104, 68, 50) }
local CHEVEUX = { rgb(40, 30, 26), rgb(96, 62, 40), rgb(196, 152, 90), rgb(120, 120, 124) }
function D.personnage(parent, cf, riche)
	local desc = Instance.new("HumanoidDescription")
	local peau = PEAUX[math.random(#PEAUX)]
	local haut = if riche then rgb(32, 36, 52) else Color3.fromHSV(math.random(), 0.5, 0.7)
	local bas = if riche then rgb(24, 26, 34) else rgb(52, 68, 100)
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = peau, peau, peau
	desc.TorsoColor, desc.LeftLegColor, desc.RightLegColor = haut, bas, bas
	desc.BodyTypeScale, desc.ProportionScale, desc.HeightScale = 0.35, 0.2, 1
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok then return nil end
	m.Name = "Client"
	local humanoide = m:FindFirstChildOfClass("Humanoid")
	humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local racine, tete = m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Head")
	racine.Anchored = true
	m:PivotTo(cf * CFrame.new(0, 3, 0))
	local cheveux = bloc(m, tete.Size * Vector3.new(1.12, 0.72, 1.12), tete.CFrame * CFrame.new(0, 0.32, 0.08), CHEVEUX[math.random(#CHEVEUX)], M.Fabric)
	cheveux.Anchored, cheveux.CanCollide, cheveux.Massless = false, false, true
	local sphere = Instance.new("SpecialMesh")
	sphere.MeshType = Enum.MeshType.Sphere
	sphere.Parent = cheveux
	local lien = Instance.new("WeldConstraint")
	lien.Part0, lien.Part1 = tete, cheveux
	lien.Parent = cheveux
	m.Parent = parent
	local function jouer(id, boucle)
		pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. id
			local piste = humanoide:FindFirstChildOfClass("Animator"):LoadAnimation(a)
			piste.Looped = boucle
			piste:Play()
		end)
	end
	jouer(507766388, true)
	return tete, jouer
end

---------------------------------------------------------------
-- CHEZ LE CLIENT : la voiture est au milieu (0, 0, 0)
---------------------------------------------------------------
function D.chezClient(parent, q, sol)
	local p = poseur(parent, sol)
	local h = q.maison
	-- Allée, bordures, chemin vers la porte
	p(34, 0.2, 58, 0, 0.1, 9, C.RGB(q.sol), M[q.matiereSol])
	for _, x in { -17.3, 17.3 } do
		p(0.7, 0.4, 58, x, 0.2, 9, rgb(196, 192, 184), M.Concrete)
	end
	D.maison(parent, h, sol * CFrame.new(h.l / 2 - 15, 0, -20))
	p(h.l - 32, 0.16, 5, h.l / 2 + 2, 0.08, -15, rgb(196, 192, 184), M.Concrete)

	-- Jardin
	for _, x in { -46, 50 } do
		plante(parent, sol * CFrame.new(x, 0, -22), q.arbre, 10)
		plante(parent, sol * CFrame.new(x * 0.95, 0, 16), q.arbre, 8)
	end
	local haut = if q.arbre == "arbre" then 2.6 else 5
	for _, x in { -58, 60 } do
		p(2.6, haut, 84, x, haut / 2, -8, VERTS[1], M.LeafyGrass)
	end
	if q.arbre == "arbre" then
		for x = 20, 56, 2 do -- clôture en bois
			p(0.9, 2.6, 0.2, x, 1.3, 33, BLANC, M.WoodPlanks)
		end
		p(37, 0.3, 0.15, 38, 1.9, 32.85, BLANC, M.WoodPlanks)
	else
		for _, x in { -19.5, 19.5 } do
			p(2, 6, 2, x, 3, 34, C.RGB(h.mur), M[h.matMur])
			p(2.4, 0.4, 2.4, x, 6.2, 34, rgb(60, 62, 68), M.Concrete)
			lumiere(boule(parent, 1.2, sol * CFrame.new(x, 7, 34), rgb(255, 236, 200), M.Neon), rgb(255, 220, 160), 1, 14)
		end
		p(37, 2.4, 1.2, 39, 1.2, 34, C.RGB(h.mur), M[h.matMur])
		p(37, 2.4, 1.2, -39, 1.2, 34, C.RGB(h.mur), M[h.matMur])
	end
	if h.piscine then
		p(22, 0.3, 14, 38, 0.1, 10, rgb(224, 220, 210), M.Limestone)
		p(18, 0.32, 10, 38, 0.14, 10, rgb(56, 180, 220), M.Glass).Reflectance = 0.2
		for k = 0, 1 do
			p(2.2, 0.4, 5, 34 + k * 6, 0.9, 1, BLANC, M.Fabric)
			p(2.2, 0.35, 2, 34 + k * 6, 1.6, -2, BLANC, M.Fabric, nil, CFrame.Angles(math.rad(40), 0, 0))
		end
	end
	if h.fontaine then
		local f = sol * CFrame.new(38, 0, 12)
		local pierre = rgb(238, 230, 214)
		colonne(parent, 14, 1.6, f * CFrame.new(0, 0.8, 0), pierre, M.Limestone)
		colonne(parent, 12.6, 0.3, f * CFrame.new(0, 1.55, 0), rgb(80, 180, 215), M.Glass)
		colonne(parent, 1.4, 5, f * CFrame.new(0, 3, 0), pierre, M.Marble)
		colonne(parent, 6, 0.6, f * CFrame.new(0, 5, 0), pierre, M.Marble)
		colonne(parent, 0.9, 3, f * CFrame.new(0, 6.6, 0), pierre, M.Marble)
		colonne(parent, 3, 0.4, f * CFrame.new(0, 8, 0), pierre, M.Marble)
	end
	p(0.3, 3.4, 0.3, 21, 1.7, 30.5, rgb(90, 66, 48), M.Wood)
	p(1.1, 1, 1.8, 21, 3.7, 30.5, rgb(180, 40, 40), M.Metal)

	-- Seaux posés près de la voiture
	for k, couleur in { rgb(35, 95, 215), rgb(215, 50, 46) } do
		colonne(parent, 1.7, 1.7, sol * CFrame.new(-9, 1.05, -2 + k * 2.3), couleur)
		colonne(parent, 1.5, 0.12, sol * CFrame.new(-9, 1.9, -2 + k * 2.3), BLANC, M.Snow)
	end

	-- Le client et sa bulle
	local place = sol * CFrame.new(11.5, 0.2, -9) * CFrame.Angles(0, math.rad(215), 0)
	local tete, jouer = D.personnage(parent, place, q.niveau >= 10)
	if not tete then
		tete = bloc(parent, Vector3.new(1.2, 1.2, 1.2), place * CFrame.new(0, 4.6, 0), PEAUX[1])
		bloc(parent, Vector3.new(2, 4, 1), place * CFrame.new(0, 2, 0), rgb(50, 80, 130))
	end
	local bulle = Instance.new("BillboardGui")
	bulle.Size = UDim2.fromOffset(280, 60)
	bulle.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	bulle.MaxDistance = 60
	bulle.Parent = tete
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundColor3 = BLANC
	texte.TextColor3 = rgb(28, 32, 44)
	texte.TextScaled = true
	texte.Font = Enum.Font.BuilderSansBold
	texte.Text = ""
	texte.Parent = bulle
	local rond = Instance.new("UICorner")
	rond.CornerRadius = UDim.new(0, 16)
	rond.Parent = texte
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 9), UDim.new(0, 9)
	marge.Parent = texte
	return texte, jouer
end

---------------------------------------------------------------
-- LA BASE DU LAVEUR (le lobby) : maison (6 niveaux), atelier ouvert, bureau, camion garé
---------------------------------------------------------------
local function invite(part, action, objet, nom)
	local i = Instance.new("ProximityPrompt")
	i.Name = nom
	i.ActionText, i.ObjectText = action, objet
	i.HoldDuration = 0
	i.MaxActivationDistance = 11
	i.RequiresLineOfSight = false
	i.Parent = part
end

-- Sol de la cour, murs et toit de l'atelier selon le niveau de la maison
local BASES = {
	{ cour = rgb(128, 112, 88), matCour = M.Ground, mur = rgb(136, 104, 82), matMur = M.CorrodedMetal, toit = rgb(122, 84, 62), matToit = M.CorrodedMetal },
	{ cour = rgb(150, 146, 138), matCour = M.Concrete, mur = rgb(196, 188, 172), matMur = M.Concrete, toit = rgb(110, 112, 116), matToit = M.Metal },
	{ cour = rgb(104, 104, 108), matCour = M.Asphalt, mur = rgb(212, 206, 194), matMur = M.Brick, toit = rgb(52, 56, 64), matToit = M.Metal },
	{ cour = rgb(168, 160, 148), matCour = M.Cobblestone, mur = rgb(240, 240, 238), matMur = M.Plaster, toit = rgb(44, 46, 52), matToit = M.Metal },
	{ cour = rgb(214, 204, 186), matCour = M.Pavement, mur = rgb(250, 248, 243), matMur = M.Plaster, toit = rgb(250, 249, 245), matToit = M.Plaster },
	{ cour = rgb(236, 226, 206), matCour = M.Limestone, mur = rgb(250, 248, 243), matMur = M.Limestone, toit = rgb(250, 249, 245), matToit = M.Marble },
}
local VILLA5 = { l = 40, etages = 2, style = "moderne", mur = { 250, 248, 243 }, accent = { 190, 160, 126 }, garage = true }
local VILLA6 = { l = 40, etages = 3, style = "moderne", mur = { 252, 250, 246 }, accent = { 222, 204, 172 }, garage = true }

function D.base(parent, sol, nomJoueur, niveau)
	local p = poseur(parent, sol)
	local b = BASES[niveau]
	local vue = p(80, 1, 40, -8, 6, -22, BLANC) -- repère de la caméra quand la maison s'agrandit
	vue.Name, vue.Transparency, vue.CanCollide, vue.CanQuery = "Vue", 1, false, false
	p(62, 0.2, 48, 4, 0.1, 10, b.cour, b.matCour)

	-- LA MAISON
	local place = sol * CFrame.new(-34, 0, -16)
	if niveau == 1 then
		Q.baraque(parent, place)
		p(30, 0.14, 48, -42, 0.07, 10, rgb(140, 126, 82), M.Ground)
	elseif niveau == 2 then
		D.maison(parent, { l = 32, h = 11, mur = { 226, 216, 196 }, matMur = "Plaster", toit = { 150, 88, 66 }, matToit = "ClayRoofTiles", garages = 1 }, place)
	elseif niveau == 3 then
		D.maison(parent, { l = 36, h = 18, mur = { 242, 234, 218 }, matMur = "Plaster", toit = { 170, 92, 66 }, matToit = "ClayRoofTiles", garages = 1, volets = { 48, 92, 128 } }, place)
	elseif niveau == 4 then
		D.maison(parent, { l = 38, h = 20, mur = { 246, 245, 242 }, matMur = "Plaster", toit = { 48, 50, 56 }, matToit = "Concrete", plat = true, garages = 1, accent = "WoodPlanks", balcon = true }, place)
	else
		Q.villa(parent, place, if niveau == 5 then VILLA5 else VILLA6)
	end
	if niveau >= 5 then
		-- L'atelier est relié à la villa et gagne un étage : tout devient une seule grande maison
		local h = if niveau == 5 then 19 else 28.5
		p(15, h, 20, -7, h / 2, -28, C.RGB(VILLA6.accent), M.Limestone)
		p(11, h - 5, 0.3, -7, h / 2 + 1, -17.9, rgb(74, 112, 134), M.Glass).Reflectance = 0.3
		for k = 1, 3 do
			p(11.4, 0.3, 0.4, -7, (h - 5) * k / 4 + 3.5, -17.8, NOIR, M.Metal)
		end
		for e = 0, niveau - 5 do
			local y, recule = 15.4 + e * 9.5, e * 4
			p(32, 9, 23 - recule, 16, y + 4.5, -27.5 - recule / 2, b.mur, M.Plaster)
			p(34, 0.8, 27 - recule, 16, y + 9.4, -26.5 - recule / 2, BLANC, M.Plaster)
			p(34, 0.14, 0.3, 16, y + 8.95, -13.1 - recule, rgb(255, 214, 150), M.Neon)
			for k = -1, 1 do
				p(9.4, 7, 0.3, 16 + k * 10.4, y + 4.6, -15.9 - recule, NOIR, M.Metal)
				p(8.9, 6.6, 0.3, 16 + k * 10.4, y + 4.6, -15.8 - recule, rgb(74, 112, 134), M.Glass).Reflectance = 0.3
			end
			p(32, 2.2, 0.15, 16, y + 0.8, -12.4 - recule, rgb(178, 212, 224), M.Glass).Transparency = 0.55
		end
	end
	if niveau >= 5 then
		Q.piscine(parent, sol * CFrame.new(-42, 0, 16), if niveau == 5 then 15 else 20, if niveau == 5 then 10 else 16)
	end
	if niveau == 6 then
		local f = sol * CFrame.new(-10, 0, 18)
		local pierre = rgb(248, 242, 228)
		colonne(parent, 11, 1.5, f * CFrame.new(0, 0.75, 0), pierre, M.Marble)
		colonne(parent, 9.8, 0.3, f * CFrame.new(0, 1.45, 0), rgb(52, 178, 214), M.Glass)
		colonne(parent, 4.4, 0.5, f * CFrame.new(0, 4.2, 0), rgb(214, 170, 84), M.Metal)
		colonne(parent, 1, 7, f * CFrame.new(0, 3.5, 0), pierre, M.Marble)
	end
	-- Panneau « ma maison »
	local panneau = p(3, 2.4, 0.3, -12.5, 3, 3, if niveau == 1 then rgb(140, 108, 74) else rgb(28, 32, 42), if niveau == 1 then M.WoodPlanks else M.Metal)
	p(0.4, 2, 0.3, -12.5, 1, 3, rgb(90, 70, 52), M.Wood)
	ecriteau(panneau, Enum.NormalId.Back, "🏠", BLANC)
	invite(panneau, "Agrandir ma maison", "Maison", "Maison")
	-- Bordures, place du camion peinte au sol, bacs à fleurs
	for _, x in { -27.4, 35.4 } do
		p(0.8, 0.5, 48, x, 0.25, 10, rgb(196, 192, 184), M.Concrete)
	end
	for _, x in { 17.6, 28.4 } do
		p(0.35, 0.06, 23, x, 0.22, 13, rgb(240, 240, 236))
	end
	p(11.1, 0.06, 0.35, 23, 0.22, 24.4, rgb(240, 240, 236))
	if niveau >= 2 then
		for _, x in { -22, -12, -2 } do
			p(6, 1.3, 2, x, 0.85, 31, rgb(70, 74, 82), M.Concrete)
			buisson(parent, sol * CFrame.new(x - 1.2, 1.2, 31), rgb(235, 90, 130))
			buisson(parent, sol * CFrame.new(x + 1.2, 1.2, 31), rgb(250, 205, 70))
		end
	end

	-- ATELIER : 30 × 24, ouvert vers l'avant
	local a = sol * CFrame.new(16, 0, -26)
	local q = poseur(parent, a)
	q(32, 0.3, 26, 0, 0.15, 0, rgb(142, 144, 150), M.Concrete)
	if niveau >= 3 then
		for x = -12, 12, 8 do -- damier du sol
			for z = -8, 8, 8 do
				q(4, 0.32, 4, x, 0.15, z, rgb(66, 70, 78), M.CeramicTiles)
				q(4, 0.32, 4, x + 4 - (if x == 12 then 8 else 0), 0.15, z + 4 - (if z == 8 then 8 else 0), rgb(66, 70, 78), M.CeramicTiles)
			end
		end
	end
	q(32, 13, 0.8, 0, 6.5, -12.6, b.mur, b.matMur)
	q(0.8, 13, 26, -15.6, 6.5, 0, b.mur, b.matMur)
	q(0.8, 13, 26, 15.6, 6.5, 0, b.mur, b.matMur)
	q(34, 0.9, 29, 0, 13.4, 0.6, b.toit, b.matToit)
	q(33, 2.6, 0.8, 0, 14, 13.4, rgb(28, 32, 42), M.Metal)
	ecriteau(q(30, 2.2, 0.1, 0, 14, 13.86, rgb(28, 32, 42)), Enum.NormalId.Back, "LAVAGE PREMIUM  •  " .. nomJoueur, rgb(90, 205, 255))
	for _, x in if niveau == 1 then { 0 } else { -9, 0, 9 } do
		lumiere(q(0.5, 0.2, 18, x, 12.8, 0, rgb(255, 252, 244), M.Neon), rgb(255, 246, 232), 1.4, 22)
	end

	-- Établi + panneau à outils = BOUTIQUE
	local etabli = q(12, 0.4, 3, -8, 3.6, -10.6, rgb(168, 124, 82), M.WoodPlanks)
	invite(etabli, "Améliorer mon matériel", "Établi", "Boutique")
	for _, x in { -13.5, -2.5 } do
		q(0.5, 3.4, 2.6, x, 1.8, -10.6, rgb(60, 64, 72), M.Metal)
	end
	q(10, 2.6, 2.2, -8, 1.6, -10.8, rgb(200, 46, 42), M.Metal)
	for x = -11.5, -4.5, 3.5 do
		for y = 0, 2 do
			q(3, 0.12, 0.2, x, 0.9 + y * 0.8, -9.62, ACIER, M.Metal)
		end
	end
	q(12, 5, 0.2, -8, 7.6, -12.1, rgb(64, 68, 78), M.Metal)
	for i = 0, 6 do
		q(0.2, 2.2, 0.2, -13 + i * 1.65, 7.6, -11.9, ACIER, M.Metal)
		q(0.8, 0.8, 0.3, -13 + i * 1.65, 8.8, -11.9, Color3.fromHSV(i / 7, 0.7, 0.9))
	end
	for i = 0, 5 do
		flacon(parent, a * CFrame.new(-12.6 + i * 0.8, 3.8, -11.4), Color3.fromHSV((0.5 + i * 0.13) % 1, 0.75, 0.95), i % 2 == 0)
	end
	for i = 0, 2 do
		bidon(parent, a * CFrame.new(-6.4 + i * 1.2, 3.8, -11.3), C.RGB(C.CouleurMousse[i + 2]))
	end

	-- Bureau + ordinateur = CLIENTS
	local bureau = q(7, 0.3, 3.4, 9, 3.2, -9.8, rgb(238, 238, 236))
	invite(bureau, "Choisir un client", "Ordinateur", "Clients")
	for _, x in { 5.8, 12.2 } do
		q(0.3, 3, 3, x, 1.7, -9.8, rgb(48, 50, 56), M.Metal)
	end
	local ecran = q(4.2, 2.4, 0.15, 9, 5.2, -10.6, NOIR)
	q(0.3, 1, 0.3, 9, 3.8, -10.7, NOIR)
	q(1.6, 0.1, 1, 9, 3.4, -10.6, NOIR)
	local vue = q(4, 2.2, 0.05, 9, 5.2, -10.5, rgb(24, 120, 215), M.Neon)
	ecriteau(vue, Enum.NormalId.Back, "📅 CLIENTS", BLANC)
	lumiere(ecran, rgb(110, 180, 255), 0.6, 7)
	q(2.6, 0.12, 0.9, 9, 3.42, -9.1, rgb(60, 62, 70))
	q(2.2, 0.35, 2.2, 9, 2, -6.8, rgb(40, 42, 50), M.Leather)
	q(2.2, 2.6, 0.35, 9, 3.4, -5.8, rgb(40, 42, 50), M.Leather)
	colonne(parent, 0.4, 1.7, a * CFrame.new(9, 1, -6.8), ACIER, M.Metal)

	-- Tableau de carrière (mis à jour par le serveur)
	local cadre = q(0.2, 6, 9, 15.1, 7, -2, rgb(24, 28, 40))
	local carriere = ecriteau(cadre, Enum.NormalId.Left, "", BLANC, Enum.Font.BuilderSansBold)
	-- Coin détente et pneus
	q(2.8, 1.4, 7, 13.4, 1, 6, rgb(66, 74, 92), M.Fabric)
	q(0.8, 2.2, 7, 14.8, 2.4, 6, rgb(66, 74, 92), M.Fabric)
	q(6, 0.06, 9, 9, 0.35, 6, rgb(150, 60, 54), M.Carpet)
	for pile = 0, 1 do
		for k = 0, 3 do
			colonne(parent, 2.7, 0.85, a * CFrame.new(-13.4, 0.75 + k * 0.88, -3 + pile * 3.2), rgb(30, 30, 32), M.Rubber)
		end
	end
	-- Jardin
	if niveau >= 2 then
		for x = -48, -30, 4 do
			buisson(parent, sol * CFrame.new(x, 0, 32), rgb(250, 205, 70))
		end
	end
	if niveau >= 4 then
		for _, pos in { { 39, 27, 15 }, { -55, 29, 15 }, { -17, -9, 12 } } do
			Q.palmier(parent, sol * CFrame.new(pos[1], 0, pos[2]), pos[3])
		end
	elseif niveau >= 2 then
		plante(parent, sol * CFrame.new(-50, 0, 18), "arbre", 7)
	end

	-- Panneau du camion
	local borne = p(1.4, 3.4, 0.5, 14.8, 1.8, 3, rgb(28, 32, 42), M.Metal)
	ecriteau(borne, Enum.NormalId.Front, "🚐", BLANC)
	invite(borne, "Améliorer mon camion", "Camion", "Camion")
	return carriere, sol * CFrame.new(23, 0.2, 13), sol * CFrame.new(6, 3.4, 12)
end

return D
