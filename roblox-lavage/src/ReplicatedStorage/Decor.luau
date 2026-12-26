--[[ DÉCOR : le camion du laveur, sa base, les maisons des clients ]]
local Players = game:GetService("Players")
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local G = require(script.Parent:WaitForChild("Garage"))
local Q = require(script.Parent:WaitForChild("Quartier"))
local O = require(script.Parent:WaitForChild("Objets"))
local P = require(script.Parent:WaitForChild("Personnages"))
local X = require(script.Parent:WaitForChild("Lieux"))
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
-- Une surface où écrire. Roblox limite un texte à 100 pixels de haut : on choisit la finesse selon la taille des lignes.
local function surface(part, face, ligne)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	local largeur = if face == Enum.NormalId.Left or face == Enum.NormalId.Right then part.Size.Z else part.Size.X
	g.PixelsPerStud = if ligne then math.clamp(math.min(72 / ligne, 1900 / largeur), 10, 150) else 50
	g.Parent = part
	return g
end
local function etiquette(parent, x, y, l, h, texte, couleur, police)
	local t = Instance.new("TextLabel")
	t.Position, t.Size = UDim2.fromScale(x, y), UDim2.fromScale(l, h)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.RichText = true
	t.Font = police or Enum.Font.BuilderSansExtraBold
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = parent
	return t
end
-- Une ligne écrite <font size=...>comme ceci</font> est plus petite que les autres. Chaque ligne a sa propre étiquette :
-- une taille fixe au milieu d'un texte qui s'adapte donnait des écritures déformées.
local function ecriteau(part, face, texte, couleur, police)
	local lignes = string.split(texte, "\n")
	local petites = string.find(texte, "<font size=", 1, true) ~= nil
	local g = surface(part, face, if texte == "" then nil else part.Size.Y / #lignes)
	if not petites then return etiquette(g, 0.03, 0.04, 0.94, 0.92, texte, couleur, police) end
	local total, premiere, y = 0, nil, 0.06
	for _, l in lignes do total += if string.find(l, "<font size=", 1, true) then 0.62 else 1 end
	for _, l in lignes do
		local h = (if string.find(l, "<font size=", 1, true) then 0.62 else 1) / total * 0.88
		local t = etiquette(g, 0.05, y, 0.9, h * 0.94, (string.gsub(l, "<[^>]+>", "")), couleur, police)
		premiere, y = premiere or t, y + h
	end
	return premiere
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
-- L'ÉCHELLE : plateforme de laveur. cf = au sol, sous la plateforme ; la voiture est vers −X, on grimpe par +X.
D.HAUT_ECHELLE = 4
function D.echelle(parent, cf)
	local m = Instance.new("Model")
	m.Name = "Echelle"
	local p, h = poseur(m, cf), D.HAUT_ECHELLE
	p(2.4, 0.2, 3.6, 0, h - 0.1, 0, rgb(120, 126, 134), M.DiamondPlate)
	for _, z in { -1.8, 1.8 } do
		p(2.5, 0.26, 0.12, 0, h - 0.12, z, rgb(250, 176, 32), M.Metal)
		for _, x in { -1.1, 1.1 } do
			p(0.18, h, 0.18, x, h / 2, z * 0.94, ACIER, M.Metal)
			p(0.34, 0.2, 0.34, x, 0.1, z * 0.94, NOIR, M.Rubber)
		end
		p(2.2, 0.12, 0.12, 0, 1.1, z * 0.94, ACIER, M.Metal)
		-- Garde-corps sur les côtés, ouvert vers la voiture
		for _, x in { -1.1, 1.1 } do p(0.12, 2, 0.12, x, h + 1, z, rgb(250, 176, 32), M.Metal) end
		p(2.3, 0.14, 0.14, 0, h + 2, z, rgb(250, 176, 32), M.Metal)
	end
	-- L'échelle : montants, barreaux, et la partie invisible où le personnage grimpe
	for _, z in { -0.85, 0.85 } do p(0.16, h, 0.16, 2.1, h / 2, z, ACIER, M.Metal).CanCollide = false end
	for y = 0.5, h - 0.3, 0.7 do p(0.14, 0.14, 1.7, 2.1, y, 0, rgb(250, 176, 32), M.Metal).CanCollide = false end
	local barreaux = Instance.new("TrussPart")
	barreaux.Anchored, barreaux.Transparency = true, 1
	barreaux.Size = Vector3.new(2, h, 2)
	barreaux.CFrame = cf * CFrame.new(2.2, h / 2, 0)
	barreaux.Parent = m
	m.Parent = parent
	return m
end

-- Un objet du camion sur lequel le joueur clique pour le prendre
local function aPrendre(parent, cle, valeur, nom, detail, ouvert, choisi)
	local m = Instance.new("Model")
	m.Name = "Choix"
	m:SetAttribute("cle", cle)
	m:SetAttribute("valeur", valeur)
	m:SetAttribute("nom", nom)
	m:SetAttribute("detail", detail)
	m:SetAttribute("ouvert", ouvert)
	m:SetAttribute("choisi", choisi)
	local clic = Instance.new("ClickDetector")
	clic.MaxActivationDistance = 15
	clic.Parent = m
	m.Parent = parent
	return m
end

-- LA DÉCORATION DU CAMION : posée sur une plaque invisible, elle a l'air peinte sur la carrosserie
local function clarte(c) return c.R * 0.3 + c.G * 0.59 + c.B * 0.11 end
local function rond(parent, x, y, l, h, couleur, rayon)
	local f = Instance.new("Frame")
	f.Position, f.Size, f.BackgroundColor3, f.BorderSizePixel = UDim2.fromScale(x, y), UDim2.fromScale(l, h), couleur, 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(rayon or 0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end
-- Le logo : une éponge dans un rond, cote = largeur du rond (en part de la plaque), l et h = taille de la plaque
local function logo(g, x, y, diametre, l, h, encre, accent)
	local dl, dh = diametre / l, diametre / h
	local clair = clarte(accent) > 0.55 -- l'éponge est jaune : sur une décoration claire, elle va sur un fond sombre
	rond(g, x, y, dl, dh, if clair then accent else encre)
	rond(g, x + dl * 0.05, y + dh * 0.05, dl * 0.9, dh * 0.9, if clair then rgb(22, 34, 62) else accent)
	etiquette(g, x + dl * 0.2, y + dh * 0.2, dl * 0.6, dh * 0.6, "🧽", BLANC)
end
local function livree(plaque, face, nom, corps, accent)
	local l, h = plaque.Size.Z, plaque.Size.Y
	plaque.Transparency, plaque.CastShadow = 1, false
	local encre = if clarte(corps) > 0.45 then rgb(22, 34, 62) else BLANC
	if math.abs(clarte(accent) - clarte(corps)) < 0.12 then accent = if clarte(corps) > 0.45 then rgb(24, 120, 220) else rgb(255, 202, 66) end
	local g = surface(plaque, face, 1.2)
	logo(g, 0.01, 0.04, h * 0.92, l, h, encre, accent)
	local x = h / l + 0.02
	etiquette(g, x, 0.02, 0.99 - x, 0.5, "LAVAGE PREMIUM", encre)
	rond(g, x, 0.58, 0.99 - x, 0.37, accent, 0.5)
	etiquette(g, x + 0.03, 0.62, 0.93 - x, 0.29, nom .. " • à domicile", if clarte(accent) > 0.55 then rgb(22, 34, 62) else BLANC)
	return encre, accent
end

D.PLACE_KIT = CFrame.new(1.2, 0, -14.4) -- par terre, derrière le camion
function D.camion(parent, cf, niveaux, nomJoueur, choix)
	choix = choix or { mousse = niveaux.mousse, buse = C.BUSE_DEPART, peinture = 1 }
	local dossier = Instance.new("Model")
	dossier.Name = "Camion"
	dossier:SetAttribute("place", cf) -- pour la petite scène du trajet (Trajet.luau)
	local n = niveaux.camion
	local corps, bande = C.RGB(C.Peintures[choix.peinture].couleur or C.CouleurCamion[n]), C.RGB(C.CouleurBande[n])
	if n == 1 then bande = rgb(24, 120, 220) end -- le premier camion : blanc et bleu
	A.vehicule(dossier, "camion", corps, cf, n >= 4)
	local p = poseur(dossier, cf)

	-- Habillage extérieur : bandes et logo des deux côtés
	for _, cote in { -1, 1 } do
		for _, z in { { 1.5, -8.35 }, { 8.1, 0.4 } } do -- les bandes s'arrêtent aux passages de roue
			p(0.06, 0.35, z[1], cote * 3.92, 2.1, z[2], bande)
			if n >= 2 then p(0.06, 0.16, z[1], cote * 3.92, 2.55, z[2], bande) end
		end
		local face = if cote == 1 then Enum.NormalId.Right else Enum.NormalId.Left
		local encre, accent = livree(p(0.05, 2.5, 10.2, cote * 3.93, 4.85, -3.7, corps), face, nomJoueur, corps, bande)
		-- Portes arrière ouvertes, avec rangement
		local charniere = cf * CFrame.new(cote * 3.75, 0, -9.45) * CFrame.Angles(0, cote * math.rad(-18), 0)
		local q = poseur(dossier, charniere)
		q(0.22, 6.5, 3.2, 0, 4.95, -1.6, corps)
		q(0.06, 5.6, 2.7, -cote * 0.13, 4.95, -1.6, rgb(52, 55, 62))
		-- Dehors : le logo, une vitre sombre, la poignée et les charnières
		q(0.06, 1.7, 2.3, cote * 0.12, 6.95, -1.6, rgb(26, 30, 38), M.Glass)
		q(0.12, 0.9, 0.2, cote * 0.16, 4.1, -2.85, NOIR, M.Metal)
		for _, y in { 2.6, 7.4 } do q(0.14, 0.5, 0.3, cote * 0.14, y, -0.15, ACIER, M.Metal) end
		q(0.06, 0.35, 3.2, cote * 0.12, 2.1, -1.6, bande)
		local blason = q(0.05, 2, 2, cote * 0.14, 4.7, -1.5, corps)
		blason.Transparency, blason.CastShadow = 1, false
		logo(surface(blason, face, 1.2), 0, 0, 2, 2, 2, encre, accent)
		for k = 0, 1 do
			q(0.55, 0.12, 2.3, -cote * 0.4, 3 + k * 1.7, -1.6, ACIER, M.Metal)
			q(0.08, 0.4, 2.3, -cote * 0.66, 3.25 + k * 1.7, -1.6, ACIER, M.Metal)
			for i = 0, if cote == -1 or k == 1 then -1 else 2 do
				flacon(dossier, charniere * CFrame.new(-cote * 0.38, 3.06 + k * 1.7, -0.9 - i * 0.7), Color3.fromHSV((i * 0.17 + k * 0.4 + (cote + 1) * 0.12) % 1, 0.75, 0.95), true)
			end
		end
		if cote == -1 then
			-- Porte gauche : les bombes de peinture du camion
			for i, peinture in C.Peintures do
				local ouvert = i <= C.PeinturesOuvertes(n)
				local teinte = C.RGB(peinture.couleur or C.CouleurCamion[n])
				local m = aPrendre(dossier, "peinture", i, peinture.nom, "couleur du camion", ouvert, choix.peinture == i)
				local place = charniere * CFrame.new(0.4, 3.06 + (i - 1) // 5 * 1.7, -0.68 - (i - 1) % 5 * 0.46)
				colonne(m, 0.4, 0.72, place * CFrame.new(0, 0.36, 0), if ouvert then teinte else teinte:Lerp(rgb(70, 72, 78), 0.8), M.Metal)
				colonne(m, 0.3, 0.12, place * CFrame.new(0, 0.77, 0), if choix.peinture == i then rgb(90, 240, 130) else ACIER, if choix.peinture == i then M.Neon else M.Metal)
				colonne(m, 0.14, 0.14, place * CFrame.new(0, 0.9, 0), if ouvert then BLANC else NOIR)
			end
		else
			-- Porte droite : la tablette pour acheter du matériel
			local m = aPrendre(dossier, "boutique", 0, "Tablette", "acheter du matériel", true, false)
			local ecran = bloc(m, Vector3.new(0.1, 1.5, 2.2), charniere * CFrame.new(-0.24, 6.2, -1.6), rgb(28, 110, 220), M.Neon)
			bloc(m, Vector3.new(0.08, 1.7, 2.4), charniere * CFrame.new(-0.2, 6.2, -1.6), NOIR)
			ecriteau(ecran, Enum.NormalId.Left, "BOUTIQUE\n<font size=\"26\">clique ici</font>", BLANC)
		end
	end

	-- Le tiroir coulissant à l'arrière : mousses et buses à portée de main
	p(6, 0.14, 2.5, 0, 2.2, -10.9, rgb(58, 62, 70), M.DiamondPlate)
	for _, x in { -3, 3 } do p(0.1, 0.4, 2.7, x, 2.3, -10.85, ACIER, M.Metal) end
	ecriteau(p(6.1, 0.8, 0.12, 0, 2, -12.2, NOIR), Enum.NormalId.Front, "MOUSSES ET BUSES", rgb(255, 214, 90))
	for i, nom in C.Article("mousse").niveaux do
		local ouvert, choisi = i <= niveaux.mousse, choix.mousse == i
		local teinte = C.RGB(C.CouleurMousse[i])
		local m = aPrendre(dossier, "mousse", i, nom, "couleur de ta mousse", ouvert, choisi)
		local place = cf * CFrame.new((3 - i) * 1.15, 2.27, -10.35)
		colonne(m, 1.02, 0.06, place * CFrame.new(0, 0.03, 0), if choisi then rgb(90, 240, 130) else NOIR, if choisi then M.Neon else nil)
		O.bidon(m, place * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, math.pi, 0), if ouvert then teinte else teinte:Lerp(rgb(70, 72, 78), 0.85), 0.72)
	end
	p(5.7, 0.3, 0.7, 0, 2.4, -11.6, rgb(36, 38, 44))
	for i, buse in C.Buses do
		local ouvert, choisi = buse.jet <= niveaux.jet, choix.buse == i
		local teinte = C.RGB(buse.couleur)
		local m = aPrendre(dossier, "buse", i, buse.nom, buse.effet, ouvert, choisi)
		local place = cf * CFrame.new((3 - i) * 1.15, 2.55, -11.6)
		colonne(m, 0.56, 0.06, place * CFrame.new(0, 0.03, 0), if choisi then rgb(90, 240, 130) else ACIER, if choisi then M.Neon else M.Metal)
		colonne(m, 0.22, 0.34, place * CFrame.new(0, 0.2, 0), rgb(206, 164, 82), M.Metal)
		colonne(m, 0.44, 0.34, place * CFrame.new(0, 0.5, 0), if ouvert then teinte else teinte:Lerp(rgb(70, 72, 78), 0.85))
		bloc(m, Vector3.new(0.3, 0.14, 0.12), place * CFrame.new(0, 0.72, 0), NOIR)
	end

	-- Le kit intérieur, posé par terre quand un client le demande
	if choix.kit then
		local m = aPrendre(dossier, "kit", 1, "Kit intérieur", "aspirateur, brosse et chiffon", true, false)
		m.Name = "Kit"
		local place = cf * D.PLACE_KIT
		m.WorldPivot = place
		bloc(m, Vector3.new(5.6, 0.1, 3.6), place * CFrame.new(0, 0.06, 0), rgb(36, 40, 50), M.Rubber)
		for _, z in { -1.8, 1.8 } do bloc(m, Vector3.new(5.6, 0.12, 0.1), place * CFrame.new(0, 0.07, z), rgb(64, 205, 255), M.Neon) end
		O.creer(m, "interieur", niveaux.interieur, place * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.pi, 0))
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

	-- LE STYLE choisi par le joueur : autocollants sur les côtés, néons sous la caisse
	local style = choix.style or {}
	local collant, neon = C.STYLE_PAR_CLE[style.autocollant], C.STYLE_PAR_CLE[style.neon]
	if collant then
		for _, cote in { -1, 1 } do
			local plaque = p(0.05, 1, 10.2, cote * 3.93, 6.75, -3.7, corps)
			plaque.Transparency, plaque.CastShadow = 1, false
			local g = surface(plaque, if cote == 1 then Enum.NormalId.Right else Enum.NormalId.Left, 1)
			for k = 0, 6 do etiquette(g, 0.02 + k * 0.14, 0, 0.12, 1, collant.motif, BLANC) end
		end
	end
	if neon then
		for i = 0, 5 do
			local teinte = if neon.couleur then C.RGB(neon.couleur) else Color3.fromHSV(i / 6, 0.85, 1)
			for _, x in { -3.98, 3.98 } do -- au ras du bas de caisse, entre les roues
				local tube = p(0.16, 0.2, 1.3, x, 0.95, -3.25 + i * 1.3, teinte, M.Neon)
				if i % 3 == 1 then lumiere(tube, teinte, 5, 14) end
			end
		end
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
	if n >= 5 and not neon then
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
	if genre == "sapin" then return X.sapin(parent, cf, (h or 9) * 2.2, true) end
	local a = Random.new(math.floor(math.abs(cf.Position.X * 7 + cf.Position.Z * 3)))
	h = h or 9
	local graine = a:NextInteger(1, 900)
	A.arbre(parent, cf, h, graine, VERTS[graine % 3 + 1])
end
local function buisson(parent, cf, fleur)
	for k = 0, 5 do -- petits bouquets de feuilles, plus clairs en haut
		local t = k * 2.1 + cf.Position.X
		boule(parent, 1.1 + k % 3 * 0.25, cf * CFrame.new(math.cos(t) * 1.05, 0.45 + k % 2 * 0.6, math.sin(t) * 0.6) * CFrame.Angles(t, t, 0), VERTS[k % 3 + 1]:Lerp(rgb(140, 164, 80), k % 2 * 0.3), M.LeafyGrass)
	end
	for k = -1, 1 do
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
			if h.neige then -- une bonne couche de neige sur le toit
				bloc(parent, Vector3.new(h.l + 3.4, 0.9, math.sqrt(ht * ht + demi * demi) + 1.6), cf * CFrame.new(0, h.h + ht / 2 + 0.05, -demi + s * demi / 2) * CFrame.Angles(s * pente, 0, 0) * CFrame.new(0, 0.95, s * 0.9), rgb(240, 245, 252), M.Snow)
			end
		end
		p(2.4, 7, 2.4, h.l * 0.3, h.h + 7, -demi - 3, rgb(150, 92, 74), M.Brick)
		p(2.9, 0.4, 2.9, h.l * 0.3, h.h + 10.6, -demi - 3, rgb(120, 116, 110), M.Concrete)
	end

	-- Descentes d'eau, faîtage, joints de façade
	for _, s in { -1, 1 } do
		colonne(parent, 0.42, h.h - 1, cf * CFrame.new(s * (h.l / 2 - 0.35), h.h / 2 - 0.3, 0.32), rgb(196, 194, 190), M.Metal)
		for k = 0, 2 do p(0.6, 0.12, 0.6, s * (h.l / 2 - 0.35), 2.5 + k * h.h * 0.3, 0.32, rgb(150, 148, 146), M.Metal) end
	end
	if h.plat then
		p(h.l * 0.6, 0.06, 0.06, -h.l * 0.14, 9.4, 0.02, rgb(120, 118, 114))
	else
		bloc(parent, Vector3.new(h.l + 3, 0.9, 0.9), cf * CFrame.new(0, h.h + 8.35, -13), toit:Lerp(NOIR, 0.12), matToit, "Cylinder")
		colonne(parent, 0.9, 1.3, cf * CFrame.new(h.l * 0.3, h.h + 11.3, -16), rgb(166, 92, 66), M.Brick)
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
		if h.neige then
			bloc(parent, Vector3.new(3.8, 1.8, 2.6), cf * CFrame.new(x, 0.2, 2), rgb(240, 245, 252), M.Snow, "Ball")
		else
			buisson(parent, cf * CFrame.new(x, 0, 2), fleurs[math.floor(x) % 3 + 1])
		end
	end
end

-- Un vrai personnage Roblox (corps R15) pour le client
function D.personnage(parent, cf, riche)
	local m = P.creer(math.random(1, 1000), riche, false)
	if not m then return nil end
	m.Name = "Client"
	m:PivotTo(cf * CFrame.new(0, m:GetAttribute("haut"), 0))
	m.Parent = parent
	return m:FindFirstChild("Head"), m
end

---------------------------------------------------------------
-- CHEZ LE CLIENT : la voiture est au milieu (0, 0, 0)
---------------------------------------------------------------
function D.chezClient(parent, q, sol, lieu, graine)
	local p = poseur(parent, sol)
	local h, cle = X.maison(lieu, q, graine), lieu -- une maison différente à chaque fois
	local style = X.STYLE[lieu] or { sol = q.sol, matiereSol = q.matiereSol, arbre = q.arbre, herbe = true }
	q = setmetatable({ sol = style.sol, matiereSol = style.matiereSol, arbre = style.arbre }, { __index = q })
	-- Allée, bordures, chemin vers la porte
	p(34, 0.2, 58, 0, 0.1, 9, C.RGB(q.sol), M[q.matiereSol])
	for _, x in { -17.3, 17.3 } do
		p(0.7, 0.4, 58, x, 0.2, 9, rgb(196, 192, 184), M.Concrete)
	end
	-- Une vraie allée : joints entre les dalles, caniveau, traces du temps, herbe sur les bords
	local ombre = C.RGB(q.sol):Lerp(NOIR, 0.45)
	for k = 0, 6 do p(33.2, 0.02, 0.1, 0, 0.205, -20 + (k + 0.5) * 8.3, ombre, M.Concrete).CanCollide = false end
	for _, x in { -8.4, 0, 8.4 } do p(0.1, 0.02, 58, x, 0.205, 9, ombre, M.Concrete).CanCollide = false end
	p(33.2, 0.03, 1, 0, 0.21, 36.6, rgb(58, 60, 64), M.Metal)
	for k = 0, 26 do p(0.16, 0.04, 0.8, -16.2 + k * 1.25, 0.22, 36.6, NOIR, M.Metal).CanCollide = false end
	local hasard = Random.new(math.floor(sol.Position.X))
	for k = 1, 9 do
		local d = hasard:NextNumber(1.2, 4)
		local tache = colonne(parent, d, 0.02, sol * CFrame.new(hasard:NextNumber(-14, 14), 0.212 + k * 0.001, hasard:NextNumber(-15, 33)), ombre, M.Concrete)
		tache.Transparency, tache.CanCollide = hasard:NextNumber(0.88, 0.95), false
	end
	for k = 1, if style.herbe then 26 else 0 do
		A.touffe(parent, sol * CFrame.new((if k % 2 == 0 then 1 else -1) * hasard:NextNumber(17.8, 18.6), 0, hasard:NextNumber(-18, 36)), k)
	end
	for k = 1, if style.herbe then 16 else 0 do A.touffe(parent, sol * CFrame.new(hasard:NextNumber(20, 57), 0, hasard:NextNumber(-12, 31)), 40 + k) end
	if h.villa then Q.villa(parent, sol * CFrame.new(h.l / 2 - 15, 0, -20), h.villa) else D.maison(parent, h, sol * CFrame.new(h.l / 2 - 15, 0, -20)) end
	X.jardin(parent, cle, sol, graine, h.piscine or h.fontaine)
	p(h.l - 32, 0.16, 5, h.l / 2 + 2, 0.08, -15, rgb(196, 192, 184), M.Concrete)

	-- Jardin
	plante(parent, sol * CFrame.new(52, 0, -24), q.arbre, 10)
	plante(parent, sol * CFrame.new(50, 0, 23), q.arbre, 8)
	local bois = q.arbre == "arbre" or q.arbre == "sapin"
	local haut = if bois then 2.6 else 5
	do
		p(2.6, haut, 70, 60, haut / 2, -2, if style.bord then C.RGB(style.bord) else VERTS[1], if style.neige then M.Snow elseif style.bord then M.Limestone else M.LeafyGrass)
	end
	if bois then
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
	local place = sol * CFrame.lookAt(Vector3.new(13.6, 0.2, 5), Vector3.new(8, 0.2, 12)) -- près de l'arrivée du laveur
	local tete, client = D.personnage(parent, place, q.niveau >= 10)
	if client then -- il sort de chez lui, vient voir le laveur, rentre, puis revient dire merci : tout est animé dans Vie.client
		client:SetAttribute("place", place)
		client:SetAttribute("sol", sol)
		client:SetAttribute("porte", Vector3.new(if h.villa then h.l / 2 - 14 else h.l - 21.5, 0.6, -22))
	end
	if not tete then
		tete = bloc(parent, Vector3.new(1.2, 1.2, 1.2), place * CFrame.new(0, 4.6, 0), rgb(224, 172, 132))
		bloc(parent, Vector3.new(2, 4, 1), place * CFrame.new(0, 2, 0), rgb(50, 80, 130))
	end
	local bulle = Instance.new("BillboardGui")
	bulle.Name = "Bulle"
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
	local parler = Instance.new("ProximityPrompt")
	parler.Name = "Parler"
	parler.ActionText, parler.ObjectText = "Parler", "Client"
	parler.MaxActivationDistance, parler.RequiresLineOfSight = 14, false
	parler.KeyboardKeyCode, parler.GamepadKeyCode = Enum.KeyCode.T, Enum.KeyCode.DPadUp
	parler.Enabled = false -- ouvert quand le laveur est arrivé
	parler.Parent = tete
	return texte, client, parler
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
	return i
end

-- Sol de la cour et murs selon le niveau de la maison (l'atelier a ses propres niveaux : Garage.luau)
local BASES = {
	{ cour = rgb(222, 212, 194), matCour = M.Concrete, mur = rgb(240, 238, 230), matMur = M.WoodPlanks, toit = rgb(66, 78, 88), matToit = M.Metal },
	{ cour = rgb(214, 206, 192), matCour = M.Concrete, mur = rgb(232, 228, 218), matMur = M.Concrete, toit = rgb(110, 112, 116), matToit = M.Metal },
	{ cour = rgb(196, 190, 180), matCour = M.Concrete, mur = rgb(212, 206, 194), matMur = M.Brick, toit = rgb(52, 56, 64), matToit = M.Metal },
	{ cour = rgb(168, 160, 148), matCour = M.Concrete, mur = rgb(240, 240, 238), matMur = M.Plaster, toit = rgb(44, 46, 52), matToit = M.Metal },
	{ cour = rgb(214, 204, 186), matCour = M.Concrete, mur = rgb(250, 248, 243), matMur = M.Plaster, toit = rgb(250, 249, 245), matToit = M.Plaster },
	{ cour = rgb(236, 226, 206), matCour = M.Marble, mur = rgb(250, 248, 243), matMur = M.Limestone, toit = rgb(250, 249, 245), matToit = M.Marble },
}
local VILLA5 = { l = 40, etages = 2, style = "moderne", mur = { 250, 248, 243 }, accent = { 190, 160, 126 }, garage = true }
local VILLA6 = { l = 40, etages = 3, style = "moderne", mur = { 252, 250, 246 }, accent = { 222, 204, 172 }, garage = true }

---------------------------------------------------------------
-- L'ATELIER : 32 × 26, ouvert vers l'avant. Pauvre au départ, mais équipé comme un vrai garage.
---------------------------------------------------------------
local function affiche(parent, taille, cf, face, contenu, fond, encre)
	return ecriteau(bloc(parent, taille, cf, fond), face, contenu, encre)
end

local function atelier(parent, a, niveaux, nomJoueur, photo)
	local niveau = niveaux.garage
	local b = G.STYLES[niveau]
	local q = poseur(parent, a)
	local vieux = niveau <= 2
	local metal = b.metal
	local matMetal = M.Metal

	-- Dalle : béton usé avec joints et taches d'huile, sol peint en bleu, puis carrelage, puis marbre et or
	q(32, 0.3, 26, 0, 0.15, 0, ({ rgb(190, 194, 198), rgb(70, 108, 164), rgb(158, 160, 164), rgb(36, 38, 48), rgb(248, 245, 238), rgb(30, 30, 36) })[niveau], if niveau >= 5 then M.Marble else M.Concrete).Reflectance = ({ 0, 0.05, 0.03, 0.15, 0.15, 0.2 })[niveau]
	if niveau >= 4 then
		for x = -12, 12, 6 do q(0.12, 0.03, 25.6, x, 0.31, 0, b.neon, if niveau == 4 then M.Neon else M.Metal) end
		for z = -9, 9, 6 do q(31, 0.03, 0.12, 0, 0.31, z, b.neon, if niveau == 4 then M.Neon else M.Metal) end
	elseif niveau == 3 then
		for x = -12, 12, 8 do
			for z = -8, 8, 8 do
				q(4, 0.32, 4, x, 0.15, z, rgb(66, 70, 78), M.CeramicTiles)
				q(4, 0.32, 4, x + 4 - (if x == 12 then 8 else 0), 0.15, z + 4 - (if z == 8 then 8 else 0), rgb(66, 70, 78), M.CeramicTiles)
			end
		end
	else
		for _, x in { -5.3, 5.3 } do q(0.1, 0.02, 25, x, 0.31, 0, rgb(92, 90, 86), M.Slate) end
		for _, z in { -4, 5 } do q(31, 0.02, 0.1, 0, 0.31, z, rgb(92, 90, 86), M.Slate) end
		for _, x in { -7.5, 7.5 } do q(0.5, 0.03, 23, x, 0.32, 1, rgb(38, 170, 190), M.SmoothPlastic) end -- bandes de couleur au sol
	end
	q(9, 0.03, 1, 0, 0.32, 10, rgb(58, 60, 64), M.DiamondPlate) -- caniveau d'évacuation
	for k = -10, 10 do q(0.12, 0.04, 0.9, k * 0.42, 0.33, 10, rgb(26, 27, 30), M.Metal) end

	-- Murs : tôle nervurée, soubassement en parpaings, poteaux et fermes en acier
	q(32, 13, 0.8, 0, 6.5, -12.6, b.mur, b.matMur)
	for _, x in { -15.6, 15.6 } do q(0.8, 13, 26, x, 6.5, 0, b.mur, b.matMur) end
	if vieux then
		local clair = b.mur:Lerp(BLANC, 0.14)
		for x = -14, 14, 2 do q(0.45, 11, 0.18, x, 7.4, -12.14, clair, b.matMur) end
		for z = -11, 12, 2 do
			for _, x in { -15.14, 15.14 } do q(0.18, 11, 0.45, x, 7.4, z, clair, b.matMur) end
		end
	end
	local parpaing = if niveau >= 5 then rgb(226, 220, 208) else rgb(146, 143, 137)
	q(31, 2, 0.5, 0, 1.2, -12, parpaing, M.Brick)
	for _, x in { -15, 15 } do q(0.5, 2, 25, x, 1.2, 0, parpaing, M.Brick) end
	for _, x in { -14.8, 14.8 } do
		for _, z in { -11.6, 0.4, 12.4 } do
			q(0.7, 12.6, 0.2, x, 6.5, z - 0.3, metal, matMetal)
			q(0.7, 12.6, 0.2, x, 6.5, z + 0.3, metal, matMetal)
			q(0.2, 12.6, 0.6, x, 6.5, z, metal, matMetal)
		end
	end
	for _, z in { -11.6, -3.6, 4.4, 12.4 } do
		q(30, 0.25, 0.7, 0, 12.8, z, metal, matMetal)
		q(30, 0.25, 0.7, 0, 11.7, z, metal, matMetal)
		for x = -13.5, 13.5, 3 do
			q(0.16, 1.45, 0.16, x, 12.25, z, metal, matMetal, nil, CFrame.Angles(0, 0, if (x + 13.5) % 6 == 0 then 0.8 else -0.8))
		end
	end
	q(34, 0.9, 29, 0, 13.4, 0.6, b.toit, b.matToit)
	if vieux then
		for x = -16, 16, 2 do q(0.5, 0.2, 29, x, 13.95, 0.6, b.toit:Lerp(NOIR, 0.12), b.matToit) end
	end

	-- Rideau métallique enroulé, rails, enseigne
	bloc(parent, Vector3.new(29.4, 1.7, 1.7), a * CFrame.new(0, 11.9, 12.2), rgb(206, 208, 212), matMetal, "Cylinder")
	for _, x in { -14.6, 14.6 } do q(0.35, 11.5, 0.5, x, 6, 13, rgb(70, 72, 78), M.Metal) end
	q(33, 2.6, 0.5, 0, 14.4, 15.4, rgb(22, 26, 36), M.Metal)
	for _, y in { 13.02, 15.78 } do q(33, 0.14, 0.2, 0, y, 15.75, b.neon, M.Neon) end -- enseigne lumineuse
	affiche(parent, Vector3.new(30, 2.1, 0.1), a * CFrame.new(0, 14.4, 15.72), Enum.NormalId.Back, "CAR WASH  •  " .. nomJoueur, rgb(22, 26, 36), BLANC)
	if vieux then
		for _, x in { -9, 9 } do -- projecteurs de façade
			q(0.14, 0.14, 1.4, x, 16, 16.2, NOIR, M.Metal)
			lumiere(q(1.1, 0.6, 0.6, x, 15.8, 16.9, rgb(255, 236, 196), M.Neon), rgb(255, 214, 150), 0.8, 12)
		end
	end

	-- Néons suspendus à des chaînes
	for i, x in { -8, 8 } do
		for _, z in { -6, 5 } do
			q(0.9, 0.24, 7, x, 10.7, z, rgb(214, 216, 218), M.Metal)
			for _, dx in { -0.22, 0.22 } do
				q(0.16, 0.12, 6.6, x + dx, 10.54, z, rgb(255, 250, 236), M.Neon)
			end
			for _, dz in { -2.6, 2.6 } do q(0.06, 1.1, 0.06, x, 11.3, z + dz, ACIER, M.Metal) end
			if (z > 0) == (i == 1) or not vieux then
				lumiere(q(0.1, 0.1, 0.1, x, 10.3, z, BLANC, M.Neon), rgb(255, 242, 220), 2, 26)
			end
		end
	end

	-- ÉTABLI À GAUCHE = BOUTIQUE. Plateau épais, étau, servante rouge, panneau à outils
	local bois = if vieux then rgb(134, 98, 64) else rgb(176, 132, 88)
	local etabli = q(11, 0.45, 3.2, -8.9, 3.6, -10.3, bois, M.WoodPlanks)
	invite(etabli, "Améliorer mon matériel", "Établi", "Boutique")
	for _, x in { -14, -3.9 } do
		for _, z in { -11.5, -9.1 } do q(0.45, 3.3, 0.45, x, 1.85, z, bois:Lerp(NOIR, 0.25), M.Wood) end
	end
	q(10, 0.25, 2.4, -8.9, 1.1, -10.3, bois:Lerp(NOIR, 0.2), M.WoodPlanks)
	O.bidon(parent, a * CFrame.new(-12.8, 1.22, -10.2), rgb(210, 60, 44))
	O.bidon(parent, a * CFrame.new(-11.2, 1.22, -10.4), rgb(40, 110, 200))
	q(1.8, 1.3, 1.5, -9, 1.9, -10.3, rgb(168, 130, 88), M.Cardboard)
	q(0.4, 0.03, 1.52, -9, 2.56, -10.3, rgb(206, 178, 130), M.SmoothPlastic)
	q(1, 0.6, 0.9, -13.2, 4.1, -9.4, rgb(44, 82, 128), M.Metal) -- étau
	q(0.9, 0.7, 0.3, -13.2, 4.7, -9, rgb(44, 82, 128), M.Metal)
	q(0.9, 0.7, 0.3, -13.2, 4.7, -9.7, rgb(44, 82, 128), M.Metal)
	q(1.2, 0.16, 0.16, -13.2, 4.3, -8.4, ACIER, M.Metal, "Cylinder")
	q(4.6, 2.5, 0.18, -11, 8, -11.9, rgb(196, 160, 112), M.WoodPlanks) -- panneau perforé
	q(5, 2.5, 0.18, -6.2, 8, -11.9, rgb(196, 160, 112), M.WoodPlanks)
	for k = 0, 4 do -- clés plates, de la plus grande à la plus petite
		local x, h = -12.8 + k * 0.62, 1.7 - k * 0.22
		q(0.18, h, 0.08, x, 8.1, -11.75, ACIER, M.Metal)
		for _, s in { -1, 1 } do
			q(0.1, 0.42, 0.42, x, 8.1 + s * h / 2, -11.75, ACIER, M.Metal, "Cylinder", TRAVERS)
		end
	end
	for k = 0, 4 do -- tournevis
		local x = -8.2 + k * 0.5
		colonne(parent, 0.22, 0.6, a * CFrame.new(x, 8.6, -11.72), if k % 2 == 0 then rgb(214, 52, 40) else rgb(240, 180, 40))
		colonne(parent, 0.09, 0.8, a * CFrame.new(x, 7.9, -11.72), ACIER, M.Metal)
	end
	q(0.22, 1.7, 0.2, -5.2, 8, -11.72, bois, M.Wood) -- marteau, scie
	q(1, 0.4, 0.36, -5.2, 8.85, -11.72, rgb(70, 72, 78), M.Metal)
	q(0.24, 1.5, 0.1, -4.3, 8, -11.75, ACIER, M.Metal)
	q(0.5, 0.6, 0.2, -4.3, 7.1, -11.75, rgb(214, 52, 40))
	for k = 0, 3 do O.spray(parent, a * CFrame.new(-7.7 + k * 0.85, 3.82, -11.2), Color3.fromHSV((0.02 + k * 0.17) % 1, 0.72, 0.85), 0.85) end
	q(1.7, 1, 0.7, -10.6, 4.35, -11.2, rgb(60, 58, 54)) -- vieille radio
	q(0.08, 0.7, 0.7, -11, 4.35, -10.83, rgb(28, 28, 30), M.Fabric, "Cylinder", TRAVERS)
	q(0.7, 0.24, 0.05, -10.2, 4.6, -10.83, rgb(255, 190, 90), M.Neon)
	q(0.05, 1.3, 0.05, -9.9, 5.4, -11.2, ACIER, M.Metal, nil, CFrame.Angles(0, 0, -0.4))
	-- Servante d'atelier à tiroirs
	local sv = a * CFrame.new(-13, 0.3, -5.4)
	local v = poseur(parent, sv)
	v(2.4, 3.1, 3.4, 0, 2, 0, rgb(186, 34, 30), M.Metal)
	v(2.5, 0.15, 3.5, 0, 3.62, 0, NOIR, M.Rubber)
	for k = 0, 4 do
		v(0.1, 0.5, 3.1, 1.22, 0.85 + k * 0.58, 0, rgb(206, 44, 38), M.Metal)
		v(0.12, 0.1, 2.6, 1.3, 1.02 + k * 0.58, 0, ACIER, M.Metal)
	end
	for _, z in { -1.3, 1.3 } do v(0.3, 0.5, 0.5, 0.8, 0.25, z, NOIR, M.Rubber, "Cylinder") end
	v(1.3, 0.14, 0.24, 0, 3.78, -0.6, ACIER, M.Metal, nil, CFrame.Angles(0, 0.5, 0))
	v(0.9, 0.2, 0.7, 0.1, 3.8, 0.7, rgb(60, 110, 190), M.Fabric, nil, CFrame.Angles(0, 0.3, 0)) -- chiffon

	-- LE MATÉRIEL DU JOUEUR, exposé sur un rayonnage : il change à chaque achat
	local r = a * CFrame.new(2, 0.3, -10.5)
	local e = poseur(parent, r)
	local couleurRayon = if vieux then rgb(56, 92, 142) else rgb(40, 44, 54)
	for _, x in { -5, 5 } do
		for _, z in { -1.4, 1.4 } do e(0.25, 9, 0.25, x, 4.5, z, couleurRayon, M.Metal) end
	end
	for _, y in { 0.6, 4.7, 8.7 } do
		e(10.2, 0.2, 3, 0, y, 0, if vieux then rgb(168, 132, 92) else rgb(70, 76, 88), if vieux then M.WoodPlanks else M.Metal)
		e(10.2, 0.35, 0.12, 0, y, 1.5, rgb(232, 116, 34), M.Metal)
	end
	for i, cle in { "jet", "mousse", "cire", "gant", "brosse", "serviette" } do
		O.creer(parent, cle, niveaux[cle], r * CFrame.new(-3.3 + (i - 1) % 3 * 3.3, if i <= 3 then 0.7 else 4.8, 0), 0.95)
	end
	O.creer(parent, "interieur", niveaux.interieur, r * CFrame.new(-0.2, 8.8, 0), 0.9)
	lumiere(e(9, 0.1, 0.2, 0, 8.5, 1.3, rgb(255, 246, 226), M.Neon), rgb(255, 240, 214), 0.9, 10)
	for k = 0, 2, 2 do e(2.6, 1.5, 2.2, -3.4 + k * 3.2, 9.55, 0, rgb(172 - k * 8, 134 - k * 8, 92), M.Cardboard, nil, CFrame.Angles(0, (k - 1) * 0.12, 0)) end

	-- BUREAU À DROITE = CLIENTS
	local bureau = q(5.6, 0.3, 3.2, 11.6, 3.2, -9.9, if vieux then rgb(150, 112, 74) else rgb(238, 238, 236), if vieux then M.Wood else M.SmoothPlastic)
	invite(bureau, "Choisir un client", "Ordinateur", "Clients")
	for _, x in { 9.2, 14 } do q(0.3, 3, 2.8, x, 1.7, -9.9, metal, M.Metal) end
	q(1.6, 2.6, 2.6, 13, 1.7, -9.9, rgb(120, 126, 130), M.Metal)
	for k = 0, 2 do q(1, 0.1, 0.1, 13, 1.1 + k * 0.8, -8.56, NOIR, M.Metal) end
	if vieux then -- vieil écran épais
		q(3, 2.4, 1.6, 11, 4.65, -10.8, rgb(206, 198, 178))
		q(1.4, 0.3, 1.3, 11, 3.45, -10.8, rgb(190, 182, 162))
	else
		q(4, 2.4, 0.15, 11, 5.2, -10.2, NOIR)
		q(0.3, 1.2, 0.3, 11, 3.9, -10.4, NOIR)
	end
	local ecran = q(2.5, 1.8, 0.05, 11, if vieux then 4.75 else 5.2, if vieux then -9.97 else -10.1, rgb(24, 104, 190), M.Neon)
	ecriteau(ecran, Enum.NormalId.Back, "CLIENTS\n<font size=\"30\">3 demandes</font>", BLANC)
	lumiere(ecran, rgb(110, 180, 255), 0.6, 7)
	q(2, 0.1, 0.7, 11, 3.4, -9, rgb(188, 182, 166))
	q(0.36, 0.14, 0.55, 12.4, 3.42, -9, rgb(188, 182, 166))
	colonne(parent, 0.42, 0.5, a * CFrame.new(9.5, 3.6, -9.3), rgb(214, 60, 46)) -- tasse, papiers
	q(1.1, 0.05, 1.5, 13.4, 3.38, -9.4, BLANC, nil, nil, CFrame.Angles(0, 0.3, 0))
	q(2, 0.35, 2, 11, 2, -7, rgb(44, 46, 52), M.Leather)
	q(2, 2.2, 0.3, 11, 3.4, -6.1, rgb(44, 46, 52), M.Leather)
	colonne(parent, 0.3, 1.6, a * CFrame.new(11, 1.1, -7), ACIER, M.Metal)
	for k = 0, 4 do q(0.2, 0.14, 1.1, 11, 0.42, -7, NOIR, M.Metal, nil, CFrame.Angles(0, k * 1.257, 0) * CFrame.new(0, 0, 0.55)) end
	affiche(parent, Vector3.new(2, 2.4, 0.08), a * CFrame.new(13.6, 8, -11.95), Enum.NormalId.Back, os.date("%d/%m"), BLANC, rgb(196, 40, 36))
	-- Horloge
	q(0.16, 1.9, 1.9, 10, 9.3, -11.95, NOIR, nil, "Cylinder", TRAVERS)
	q(0.18, 1.65, 1.65, 10, 9.3, -11.93, BLANC, nil, "Cylinder", TRAVERS)
	q(0.09, 0.6, 0.05, 10.1, 9.52, -11.8, NOIR, nil, nil, CFrame.Angles(0, 0, -0.5))
	q(0.07, 0.75, 0.05, 9.75, 9.45, -11.8, NOIR, nil, nil, CFrame.Angles(0, 0, 0.8))

	-- MUR DE DROITE : carrière, compresseur, pneus, extincteur, tableau électrique
	local cadre = q(0.2, 4.6, 7, 14.9, 7.2, -3.4, rgb(24, 28, 40))
	local carriere = ecriteau(cadre, Enum.NormalId.Left, "", BLANC, Enum.Font.BuilderSansBold)
	for _, y in { 4.85, 9.55 } do q(0.3, 0.2, 7.3, 14.85, y, -3.4, bois, M.Wood) end
	local k0 = a * CFrame.new(12.7, 0.3, -2.6)
	local w = poseur(parent, k0)
	w(4.4, 1.9, 1.9, 0, 1.5, 0, rgb(196, 40, 34), M.Metal, "Cylinder", TRAVERS) -- compresseur
	for _, z in { -2.1, 2.1 } do w(1.8, 1.8, 1.8, 0, 1.5, z, rgb(196, 40, 34), M.Metal, "Ball") end
	w(1.3, 1.1, 1.5, 0, 2.9, -0.7, NOIR, M.Metal)
	for k = 0, 3 do w(1.5, 0.07, 1.6, 0, 2.7 + k * 0.24, -0.7, rgb(60, 62, 68), M.Metal) end
	w(0.2, 1.5, 1.5, -0.8, 2.9, 0.9, rgb(50, 52, 56), M.Metal, "Cylinder")
	w(0.12, 0.45, 0.45, -0.4, 2.65, 1.9, BLANC, nil, "Cylinder")
	for _, z in { -1.5, 1.5 } do w(1.6, 0.6, 0.25, 0, 0.35, z, NOIR, M.Metal) end
	for k = 0, 3 do O.pneu(parent, a * CFrame.new(12.9 + k % 2 * 0.15, 0.3 + k * 0.88, 3), 2.9) end
	for k = 0, 1 do O.pneu(parent, a * CFrame.new(13.1, 0.3 + k * 0.88, 6.3), 2.7) end
	colonne(parent, 0.75, 1.9, a * CFrame.new(14.4, 4.4, 1.2), rgb(206, 30, 28), M.Metal)
	colonne(parent, 0.3, 0.4, a * CFrame.new(14.4, 5.5, 1.2), NOIR)
	q(0.05, 0.7, 0.45, 14, 4.4, 1.2, BLANC)
	q(0.35, 2, 1.5, 14.8, 7.6, 3.4, rgb(150, 156, 160), M.Metal)
	q(0.1, 0.5, 0.5, 14.6, 7.7, 3.4, rgb(250, 204, 40), nil, "WedgePart")
	colonne(parent, 0.16, 4, a * CFrame.new(14.8, 10.5, 3.4), ACIER, M.Metal)
	-- Fenêtre d'atelier
	q(0.3, 3, 5, 14.95, 7.6, 8, rgb(70, 72, 76), M.Metal)
	q(0.32, 2.6, 4.6, 14.9, 7.6, 8, rgb(196, 222, 232), M.Glass).Transparency = 0.2
	q(0.4, 2.6, 0.14, 14.85, 7.6, 8, rgb(70, 72, 76), M.Metal)

	-- MUR DE GAUCHE : rayonnage de produits, enrouleur, échelle, balais
	local g = a * CFrame.new(-13.4, 0.3, 1.6)
	local z = poseur(parent, g)
	for _, dz in { -3.2, 3.2 } do
		for _, dx in { -0.9, 0.9 } do z(0.2, 7.4, 0.2, dx, 3.7, dz, metal, M.Metal) end
	end
	for etage = 0, 2 do
		local y = 0.7 + etage * 2.5
		z(2.1, 0.16, 6.6, 0, y, 0, metal:Lerp(BLANC, 0.15), M.Metal)
		for k = 0, 3 do
			local place = g * CFrame.new(0, y + 0.08, -2.4 + k * 1.6) * CFrame.Angles(0, math.pi / 2, 0)
			if etage == 1 then
				O.spray(parent, place * CFrame.new(-0.4, 0, 0), Color3.fromHSV((0.55 + k * 0.12) % 1, 0.7, 0.85))
				O.spray(parent, place * CFrame.new(0.4, 0, 0), Color3.fromHSV((0.05 + k * 0.1) % 1, 0.75, 0.9))
			elseif (etage + k) % 3 == 0 then
				z(1.5, 1.2, 1.3, 0, y + 0.68, -2.4 + k * 1.6, rgb(170, 132, 90), M.Cardboard)
			else
				O.bidon(parent, place, ({ rgb(28, 120, 214), rgb(230, 226, 214), rgb(60, 160, 80), rgb(236, 176, 40) })[(k + etage) % 4 + 1])
			end
		end
	end
	for k = -1, 1 do -- tuyau enroulé au mur
		q(0.24, 2.6 - math.abs(k) * 0.2, 2.6 - math.abs(k) * 0.2, -14.5 + k * 0.22, 6.4, 7.6, rgb(36, 110, 62), M.Rubber, "Cylinder")
	end
	q(0.9, 1.1, 1.1, -14.4, 6.4, 7.6, metal, M.Metal, "Cylinder")
	for _, dz in { -0.7, 0.7 } do q(0.2, 9, 0.35, -14.1, 4.9, 10.6 + dz, rgb(196, 200, 206), M.Metal, nil, CFrame.Angles(0, 0, 0.1)) end
	for k = 0, 6 do q(0.24, 0.16, 1.4, -13.7 - k * 0.12, 1.4 + k * 1.15, 10.6, rgb(196, 200, 206), M.Metal) end
	-- Balai et raclette
	for k = 0, 1 do
		q(0.16, 5.6, 0.16, -13.6, 3.4, 5.6 + k * 0.7, bois, M.Wood, nil, CFrame.Angles(0, 0, 0.14))
		q(0.4, 0.5, 1.4 - k * 0.4, -13.2, 0.65, 5.6 + k * 0.7, if k == 0 then rgb(190, 60, 46) else NOIR, M.Fabric)
	end

	G.construire(parent, a, niveau, photo)
	-- AU SOL : cric rouleur, seaux avec mousse, jerrican, cônes
	if niveau == 1 then -- la place est ensuite prise par la voiture exposée
	local cr = poseur(parent, a * CFrame.new(-3, 0.3, 2) * CFrame.Angles(0, 0.7, 0))
	for _, dx in { -0.75, 0.75 } do cr(0.2, 0.7, 4, dx, 0.6, 0, rgb(206, 40, 34), M.Metal) end
	cr(1.4, 0.24, 1.8, 0, 0.75, -0.8, rgb(206, 40, 34), M.Metal)
	cr(0.5, 0.4, 2.4, 0, 1.05, 0.8, ACIER, M.Metal, nil, CFrame.Angles(-0.2, 0, 0))
	cr(0.3, 1, 1, 0, 1.4, 1.8, NOIR, M.Rubber, "Cylinder", COUCHE)
	cr(0.18, 0.18, 4, 0, 2.2, -3, ACIER, M.Metal, nil, CFrame.Angles(0.7, 0, 0))
	for _, dz in { -1.8, 1.8 } do cr(1.8, 0.55, 0.55, 0, 0.28, dz, NOIR, M.Metal, "Cylinder") end
	for i, couleur in { rgb(35, 95, 215), rgb(236, 236, 238) } do
		local seau = a * CFrame.new(5.4 + i * 1.9, 0.3, 6.6 - i * 0.5)
		colonne(parent, 1.7, 1.8, seau * CFrame.new(0, 0.9, 0), couleur)
		colonne(parent, 1.84, 0.2, seau * CFrame.new(0, 1.76, 0), couleur:Lerp(NOIR, 0.15))
		for k = 0, 5 do
			bloc(parent, Vector3.new(0.7, 0.5, 0.7), seau * CFrame.new(math.cos(k * 1.05) * 0.45, 1.85, math.sin(k * 1.05) * 0.45), BLANC, M.Snow, "Ball").Size = Vector3.new(0.65, 0.65, 0.65)
		end
	end
	end
	O.creer(parent, "gant", math.max(2, niveaux.gant), a * CFrame.new(9.3, 0.3, 4.4), 0.5)
	for _, x in { -10, 11 } do -- cônes de chantier
		local cone = a * CFrame.new(x, 0, 15)
		bloc(parent, Vector3.new(1.4, 0.14, 1.4), cone * CFrame.new(0, 0.27, 0), rgb(232, 92, 30))
		for k = 0, 4 do
			colonne(parent, 1 - k * 0.18, 0.4, cone * CFrame.new(0, 0.5 + k * 0.38, 0), if k == 2 then BLANC else rgb(232, 92, 30))
		end
	end
	return carriere
end

-- La maison du joueur, à chaque niveau (sert aussi d'image dans la boutique)
function D.logis(parent, place, niveau)
	if niveau == 1 then
		Q.cabanon(parent, place)
	elseif niveau == 2 then
		D.maison(parent, { l = 32, h = 11, mur = { 226, 216, 196 }, matMur = "Plaster", toit = { 150, 88, 66 }, matToit = "ClayRoofTiles", garages = 1 }, place)
	elseif niveau == 3 then
		D.maison(parent, { l = 36, h = 18, mur = { 242, 234, 218 }, matMur = "Plaster", toit = { 170, 92, 66 }, matToit = "ClayRoofTiles", garages = 1, volets = { 48, 92, 128 } }, place)
	elseif niveau == 4 then
		D.maison(parent, { l = 38, h = 20, mur = { 246, 245, 242 }, matMur = "Plaster", toit = { 48, 50, 56 }, matToit = "Concrete", plat = true, garages = 1, accent = "WoodPlanks", balcon = true }, place)
	else
		Q.villa(parent, place, if niveau == 5 then VILLA5 else VILLA6)
	end
end

-- Le garage seul, pour la photo de la boutique
function D.garage(parent, niveaux, niveau, nomJoueur)
	local futur = table.clone(niveaux)
	futur.garage = niveau
	atelier(parent, CFrame.identity, futur, nomJoueur, true)
end

-- L'AIRE DES EMPLOYÉS : une place de lavage devant le garage, le panneau pour engager, la caisse. La voiture et les laveurs sont animés par Vie.client.
local function aire(parent, sol, niveauJoueur)
	local a = sol * CFrame.new(3.5, 0, 13.5)
	local q = poseur(parent, a)
	q(18.6, 0.06, 10.4, 0, 0.24, 0, rgb(58, 96, 128), M.Concrete)
	for _, z in { -5.2, 5.2 } do q(18.8, 0.08, 0.3, 0, 0.25, z, rgb(255, 202, 66)) end
	for _, x in { -9.3, 9.3 } do q(0.3, 0.08, 10.4, x, 0.25, 0, rgb(255, 202, 66)) end
	q(9, 0.05, 0.9, 0, 0.26, 0, rgb(58, 60, 64), M.DiamondPlate) -- évacuation de l'eau
	local quartier = C.QuartierDebloque(niveauJoueur or 1)
	local voiture = C.Quartiers[quartier].voitures[1]
	local repere = q(1, 1, 1, 0, 0.3, 0, BLANC)
	repere.Name, repere.Transparency, repere.CanCollide, repere.CanQuery = "Poste", 1, false, false
	repere:SetAttribute("style", voiture.style)
	repere:SetAttribute("couleur", C.RGB(voiture.couleur))
	repere:SetAttribute("quartier", quartier)
	repere:SetAttribute("place", a * CFrame.new(0, 0.27, 0) * CFrame.Angles(0, math.pi / 2, 0))
	repere:SetAttribute("fixe", true)
	repere:SetAttribute("employes", 0)
	-- Le panneau
	local panneau = q(6, 2.3, 0.3, 8.4, 3, 7.4, rgb(66, 104, 164))
	q(6.2, 0.12, 0.34, 8.4, 4.21, 7.4, rgb(255, 202, 66), M.Neon)
	for _, x in { 6.2, 10.6 } do q(0.3, 2, 0.3, x, 1, 7.4, NOIR, M.Metal) end
	local tEquipe = ecriteau(panneau, Enum.NormalId.Back, "MES EMPLOYÉS\n...", BLANC)
	-- La caisse : une borne verte avec sa fente à billets
	local borne = q(3.4, 3.4, 1.6, -8.4, 1.9, 7.4, rgb(34, 128, 74), M.Metal)
	q(3.6, 0.25, 1.8, -8.4, 3.7, 7.4, rgb(255, 202, 66), M.Metal)
	q(1.8, 0.14, 0.1, -8.4, 0.9, 8.22, NOIR)
	q(1.3, 0.06, 0.7, -8.4, 0.9, 8.4, rgb(140, 214, 140), M.Fabric)
	local fond = q(3, 1.7, 0.1, -8.4, 2.6, 8.22, rgb(18, 24, 38))
	local tCaisse = ecriteau(fond, Enum.NormalId.Back, "CAISSE\n0 $", rgb(120, 240, 150))
	local engager, caisse = invite(panneau, "Engager", "Employés", "Engager"), invite(borne, "Prendre", "Caisse", "Caisse")
	for i, i2 in { engager, caisse } do -- la bulle s'affiche sous le texte, sans le cacher
		local point = Instance.new("Attachment")
		point.Position = Vector3.new(0, if i == 1 then -2.9 else -2.2, 1)
		point.Parent = i2.Parent
		i2.Parent = point
	end
	return { repere = repere, tEquipe = tEquipe, tCaisse = tCaisse, engager = engager, caisse = caisse }
end

function D.base(parent, sol, nomJoueur, niveaux, niveauJoueur)
	local niveau = niveaux.maison
	local p = poseur(parent, sol)
	local b = BASES[niveau]
	local vue = p(80, 1, 40, -8, 6, -22, BLANC) -- repère de la caméra quand la maison s'agrandit
	vue.Name, vue.Transparency, vue.CanCollide, vue.CanQuery = "Vue", 1, false, false
	p(62, 0.2, 48, 4, 0.1, 10, b.cour:Lerp(NOIR, 0.4), M.Concrete) -- sombre : on le voit entre les dalles, comme de vrais joints

	-- LA MAISON
	local place = sol * CFrame.new(-34, 0, -16)
	D.logis(parent, place, niveau)
	-- LA COUR : grandes dalles claires, joints, bordures lumineuses, massifs, guirlande
	for ix = 0, 7 do
		for iz = 0, 5 do
			local x, z = -23.1 + ix * 7.75, -10 + iz * 8
			p(7.6, 0.06, 7.85, x, 0.2, z, b.cour:Lerp(if (ix + iz) % 2 == 0 then BLANC else rgb(176, 160, 136), 0.1), b.matCour)
		end
	end
	for _, x in { -26.8, 34.8 } do p(0.14, 0.1, 47, x, 0.3, 10, rgb(255, 214, 150), M.Neon).CastShadow = false end
	for k = 0, 5 do
		local z = -10 + k * 8
		p(1.5, 0.5, 6.4, 36.8, 0.25, z, rgb(104, 150, 66), M.Grass)
		buisson(parent, sol * CFrame.new(36.8, 0.1, z), ({ rgb(235, 90, 130), rgb(250, 205, 70), rgb(250, 246, 240) })[k % 3 + 1])
		colonne(parent, 0.34, 2.6, sol * CFrame.new(34.2, 1.3, z + 4), NOIR, M.Metal) -- bornes de jardin
		colonne(parent, 0.42, 0.36, sol * CFrame.new(34.2, 2.5, z + 4), rgb(255, 226, 170), M.Neon)
	end
	for k = 0, 18 do -- guirlande entre la maison et l'atelier
		local s = k / 18
		local ampoule = p(0.4, 0.4, 0.4, -20 + s * 20, 11.8 - math.sin(s * math.pi) * 2.2, -11, rgb(255, 224, 160), M.Neon, "Ball")
		ampoule.CastShadow, ampoule.CanCollide = false, false
	end
	-- LE PODIUM : la voiture des prochains clients, à débloquer. Elle tourne sur l'écran de chaque joueur (Vie.client).
	local prochain = C.Quartiers[math.min(#C.Quartiers, C.QuartierDebloque(niveauJoueur or 1) + 1)]
	local reve = prochain.voitures[1]
	local pod = sol * CFrame.new(-7, 0, -3)
	colonne(parent, 18.4, 0.5, pod * CFrame.new(0, 0.3, 0), rgb(28, 32, 42), M.Metal)
	colonne(parent, 18.7, 0.16, pod * CFrame.new(0, 0.36, 0), rgb(64, 205, 255), M.Neon).CastShadow = false
	local plateau = colonne(parent, 17.4, 0.3, pod * CFrame.new(0, 0.7, 0), rgb(214, 220, 228), M.Glass)
	plateau.Name, plateau.Reflectance = "Podium", 0.25
	plateau:SetAttribute("style", reve.style)
	plateau:SetAttribute("couleur", C.RGB(reve.couleur))
	plateau:SetAttribute("place", pod * CFrame.new(0, 0.86, 0))
	local pancarte = p(8.6, 1.5, 0.25, -7, 1.5, 6.8, rgb(66, 104, 164), M.SmoothPlastic, nil, CFrame.Angles(-0.3, 0, 0))
	ecriteau(pancarte, Enum.NormalId.Back, string.upper(reve.nom) .. "\n<font size=\"30\">" .. (if (niveauJoueur or 1) >= prochain.niveau then "Débloquée !" else "À laver dès le niveau " .. prochain.niveau) .. "</font>", BLANC)
	if niveau >= 5 then
		-- L'atelier est relié à la villa et gagne un étage : tout devient une seule grande maison
		local h = if niveau == 5 then 19 else 28.5
		p(15, h, 20, -7, h / 2, -28, C.RGB(VILLA6.accent), M.Limestone)
		p(11, h - 5, 0.3, -7, h / 2 + 1, -17.9, rgb(74, 112, 134), M.Glass).Reflectance = 0.3
		for k = 1, 3 do
			p(11.4, 0.3, 0.4, -7, (h - 5) * k / 4 + 3.5, -17.8, NOIR, M.Metal)
		end
		for e = G.ETAGES[niveaux.garage], niveau - 5 do -- au-dessus des étages du garage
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
		local f = sol * CFrame.new(-14, 0, 20)
		local pierre = rgb(248, 242, 228)
		colonne(parent, 11, 1.5, f * CFrame.new(0, 0.75, 0), pierre, M.Marble)
		colonne(parent, 9.8, 0.3, f * CFrame.new(0, 1.45, 0), rgb(52, 178, 214), M.Glass)
		colonne(parent, 4.4, 0.5, f * CFrame.new(0, 4.2, 0), rgb(214, 170, 84), M.Metal)
		colonne(parent, 1, 7, f * CFrame.new(0, 3.5, 0), pierre, M.Marble)
	end
	-- Panneau « ma maison »
	local panneau = p(3.4, 2.4, 0.3, -21, 3, 4, rgb(66, 104, 164), M.SmoothPlastic)
	p(3.6, 0.12, 0.34, -21, 4.26, 4, rgb(64, 205, 255), M.Neon)
	p(0.4, 2, 0.3, -21, 1, 4, NOIR, M.Metal)
	ecriteau(panneau, Enum.NormalId.Back, "MA\nMAISON", BLANC)
	invite(panneau, "Agrandir ma maison", "Maison", "Maison")
	-- Panneau « mon garage », à l'entrée
	local plaque = p(3.6, 2.4, 0.3, 1.6, 3, -10, rgb(66, 104, 164), M.SmoothPlastic)
	p(3.8, 0.12, 0.34, 1.6, 4.26, -10, rgb(255, 202, 66), M.Neon)
	p(0.4, 2, 0.3, 1.6, 1, -10, NOIR, M.Metal)
	ecriteau(plaque, Enum.NormalId.Back, "MON\nGARAGE", BLANC)
	invite(plaque, "Agrandir mon garage", "Garage", "Garage")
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

	local carriere = atelier(parent, sol * CFrame.new(16, 0, -26), niveaux, nomJoueur)

	-- Jardin
	if niveau >= 2 then
		for x = -48, -30, 4 do
			buisson(parent, sol * CFrame.new(x, 0, 32), rgb(250, 205, 70))
		end
	end
	if niveau >= 4 then
		for _, pos in { { 39, 27, 15 }, { -55, 29, 15 }, { -24, -11, 12 } } do
			Q.palmier(parent, sol * CFrame.new(pos[1], 0, pos[2]), pos[3])
		end
	elseif niveau >= 2 then
		plante(parent, sol * CFrame.new(-50, 0, 18), "arbre", 7)
	end

	-- Panneau du camion
	local borne = p(3.6, 2.4, 0.5, 14.8, 1.5, 3, rgb(66, 104, 164), M.SmoothPlastic) -- assez large pour « CAMINHÃO » ou « FURGONE »
	ecriteau(borne, Enum.NormalId.Back, "MON\nCAMION", BLANC)
	invite(borne, "Améliorer mon camion", "Camion", "Camion")

	p(3.8, 0.12, 0.54, 14.8, 2.76, 3, rgb(64, 205, 255), M.Neon)
	-- Classement mondial des laveurs, au bord de la cour
	local tableau = p(0.4, 8, 11, -26.4, 6.2, 14, rgb(18, 24, 38), M.Metal)
	p(0.6, 0.3, 11.6, -26.4, 10.3, 14, rgb(255, 202, 66), M.Neon)
	p(0.6, 0.3, 11.6, -26.4, 2.1, 14, rgb(255, 202, 66), M.Neon)
	for _, z in { 9.4, 18.6 } do p(0.5, 2.2, 0.5, -26.4, 1.1, z, ACIER, M.Metal) end
	p(0.1, 7.6, 10.6, -26.64, 6.2, 14, rgb(178, 134, 92), M.WoodPlanks) -- dos du panneau
	return {
		poste = aire(parent, sol, niveauJoueur),
		carriere = carriere,
		tableau = ecriteau(tableau, Enum.NormalId.Right, "", BLANC, Enum.Font.BuilderSansBold),
		placeCamion = sol * CFrame.new(23, 0.2, 13),
		-- Le joueur arrive face à son garage, son camion et sa maison
		placeBase = sol * CFrame.lookAt(Vector3.new(5, 3.4, 27), Vector3.new(0, 3.4, 0)),
	}
end

return D
