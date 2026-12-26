--[[ JOUEUR : écran, outil en main, effets, sons, caméra (ordinateur, téléphone, manette) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local C = require(ReplicatedStorage:WaitForChild("Config"))
local Langue = require(ReplicatedStorage:WaitForChild("Langue"))
local A = require(ReplicatedStorage:WaitForChild("Atelier"))
local L = require(ReplicatedStorage:WaitForChild("Lavage"))
local N = require(ReplicatedStorage:WaitForChild("Cabine"))
local D = require(ReplicatedStorage:WaitForChild("Decor"))
local O = require(ReplicatedStorage:WaitForChild("Objets"))
local I = require(ReplicatedStorage:WaitForChild("Images"))
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
task.spawn(require(ReplicatedStorage:WaitForChild("Matiere")).preparer) -- les formes de la mousse et de la boue
Ecran.final, Ecran.trajet, Ecran.intro = require(ReplicatedStorage:WaitForChild("Final")), require(ReplicatedStorage:WaitForChild("Trajet")), require(ReplicatedStorage:WaitForChild("Intro"))
local evEtat = ReplicatedStorage:WaitForChild("Etat")
local evOutil = ReplicatedStorage:WaitForChild("Outil")
local evAction = ReplicatedStorage:WaitForChild("Action")
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local tactile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local etat, avant = nil, nil
local ouvert = nil     -- panneau ouvert : "clients", "boutique" ou nil
local appuie = false
local rafraichir, annoncer -- définis plus bas
local lavage = false -- le jet touchait la voiture à l'image d'avant
local cabine = nil     -- l'habitacle, quand on nettoie l'intérieur
local visite = nil     -- heure de début de la visite de la nouvelle maison
local rgb = Color3.fromRGB

---------------------------------------------------------------
-- SONS
---------------------------------------------------------------
local sons, boucles = {}, {}
local function creerSon(nom, id)
	local s = Instance.new("Sound")
	s.Name = nom
	s.SoundId = "rbxassetid://" .. id
	s.Volume = 0.5
	s.SoundGroup = Ecran.groupe(if C.Boucles[nom] then "Machines" else "Bruitages") -- réglables dans les Options
	s.Parent = SoundService
	return s
end
for nom, ids in C.Sons do
	sons[nom] = {}
	for i, id in if type(ids) == "table" then ids else { ids } do sons[nom][i] = creerSon(nom, id) end
end
for nom, b in C.Boucles do
	local s = creerSon(nom, b.id)
	s.Looped, s.Volume, s.PlaybackSpeed = true, 0, b.vitesse or 1
	if b.debut then
		s.PlaybackRegionsEnabled = true
		s.LoopRegion = NumberRange.new(b.debut, b.fin)
	end
	if b.aigu then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain, eq.MidGain, eq.LowGain = b.aigu, 0, 1.5
		eq.Parent = s
	end
	boucles[nom] = { s = s, volume = b.volume, v = 0, debut = b.debut, fin = b.fin }
end
-- Un moteur ne s'allume et ne s'éteint jamais d'un coup : le volume monte et descend en douceur
local function tourner(nom, force, dt)
	local b = boucles[nom]
	b.v += (force - b.v) * (1 - math.exp(-(if force > b.v then 14 else 7) * dt))
	if b.v > 0.02 then
		b.s.Volume = b.volume * b.v
		if not b.s.IsPlaying then
			b.s:Play()
			if b.fin then b.s.TimePosition = b.debut + math.random() * (b.fin - b.debut) * 0.8 end -- jamais deux fois le même départ
		end
	elseif b.s.IsPlaying and force == 0 then
		b.s:Stop()
	end
end
local function son(nom, volume, vitesse)
	local s = sons[nom][math.random(1, #sons[nom])]
	s.Volume, s.PlaybackSpeed = volume or 0.5, vitesse or 1
	s.TimePosition = 0
	s:Play()
end
-- Les bruitages se relaient sans se couper ; l'aller est un peu plus grave et plus fort que le retour
local function frotter(cle, coup)
	local s = sons[cle][coup % #sons[cle] + 1]
	local aller = coup % 2 == 0
	s.Volume = (if cle == "brosse" then 0.55 else 0.38) * (if aller then 1 else 0.75) * (0.9 + math.random() * 0.2)
	s.PlaybackSpeed = (if cle == "brosse" then 1.12 else 1) * (if aller then 0.96 else 1.08) + math.random() * 0.05
	s.TimePosition = 0
	s:Play()
end

---------------------------------------------------------------
-- STYLE DE L'ÉCRAN
---------------------------------------------------------------
local FOND, CARTE, TRAIT = rgb(15, 18, 27), rgb(29, 34, 48), rgb(82, 94, 120)
local STUDIO_HAUT, STUDIO_BAS = rgb(206, 218, 234), rgb(112, 130, 158) -- fond des photos
local CYAN, BLEU, VERT, OR = rgb(64, 205, 255), rgb(32, 128, 246), rgb(52, 199, 110), rgb(255, 202, 66)
local DOUX, BLANC, GRIS = rgb(168, 184, 212), Color3.new(1, 1, 1), rgb(78, 88, 110)
local GRAS, NORMAL = Enum.Font.BuilderSansExtraBold, Enum.Font.BuilderSansMedium
local HAUT_GAUCHE, CENTRE = Vector2.zero, Vector2.new(0.5, 0.5)

local gui = Instance.new("ScreenGui")
gui.Name = "Ecran"
gui.ClipToDeviceSafeArea = false -- sur iPhone, l'argent et le niveau vont jusqu'au bord
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = joueur:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = gui
local function ajuster()
	echelle.Scale = Ecran.mesurer()
	if Ecran.disposer then Ecran.disposer() end -- la vraie taille peut arriver après le premier placement
end
Ecran.suivre(ajuster)

local function animer(objet, duree, but, style, sens)
	TweenService:Create(objet, TweenInfo.new(duree, style or Enum.EasingStyle.Quart, sens or Enum.EasingDirection.Out), but):Play()
end
local function arrondir(objet, rayon)
	local c = Instance.new("UICorner")
	c.CornerRadius = if rayon == "rond" then UDim.new(0.5, 0) else UDim.new(0, rayon)
	c.Parent = objet
end
local function contour(objet, couleur, epaisseur, transparence)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness, s.Transparency = couleur, epaisseur or 1.5, transparence or 0
	s.Parent = objet
	return s
end
local function degrade(objet, a, b, angle)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = angle or 90
	g.Parent = objet
end
local function cadre(parent, ancre, position, taille, couleur, rayon, transparence)
	local f = Instance.new("Frame")
	f.AnchorPoint = ancre
	f.Position, f.Size = position, taille
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	if rayon then arrondir(f, rayon) end
	return f
end
local function habiller(t, contenu, taille, couleur, police)
	t.Text, t.TextSize = contenu, taille
	t.TextColor3 = couleur or BLANC
	t.Font = police or GRAS
	t.TextWrapped = true
end
local function texte(parent, x, y, l, h, contenu, taille, couleur, police, gauche)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	habiller(t, contenu, taille, couleur, police)
	t.TextXAlignment = if gauche then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	t.Parent = parent
	return t
end
local function bouton(parent, ancre, position, taille, contenu, police, couleur, action, rayon)
	local b = Instance.new("TextButton")
	b.AnchorPoint = ancre
	b.Position, b.Size = position, taille
	b.BackgroundColor3 = couleur
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	habiller(b, contenu, police)
	b.Parent = parent
	arrondir(b, rayon or 14)
	degrade(b, BLANC, rgb(196, 204, 220))
	local taille0 = Instance.new("UIScale")
	taille0.Parent = b
	b.MouseEnter:Connect(function() animer(taille0, 0.15, { Scale = 1.05 }) end)
	b.MouseLeave:Connect(function() animer(taille0, 0.15, { Scale = 1 }) end)
	b.Activated:Connect(function()
		if Ecran.glisse then return end
		son("bulle", 0.5, 1.3)
		action()
	end)
	return b
end
local function nombre(n)
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1 %2")
		if k == 0 then return s end
	end
end

local HAUT = Vector2.new(0.5, 0)
local montrer -- ouvre / ferme un panneau

---------------------------------------------------------------
-- TOUJOURS VISIBLE : argent, niveau, boutons de gauche
---------------------------------------------------------------
local hud = cadre(gui, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), FOND, nil, 1)

local bourse = cadre(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 58), UDim2.fromOffset(268, 62), FOND, 18, 0.1)
contour(bourse, TRAIT, 1.5, 0.4)
I.icone(bourse, "argent", 8, 6, 50)
local tArgent = texte(bourse, 68, 0, 146, 62, "0", 29, BLANC, GRAS, true)
Ecran.plus = bouton(bourse, Vector2.new(1, 0.5), UDim2.new(1, -9, 0.5, 0), UDim2.fromOffset(44, 44), "+", 32, rgb(150, 92, 236), function() -- ouvre l'atelier, là où sont les packs
	montrer("boutique")
	Ecran.enBas(Ecran.boutique)
end)

local fiche = cadre(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 128), UDim2.fromOffset(268, 122), FOND, 18, 0.1)
contour(fiche, TRAIT, 1.5, 0.4)
local rondNiveau = cadre(fiche, HAUT_GAUCHE, UDim2.fromOffset(10, 10), UDim2.fromOffset(58, 58), BLEU, "rond")
degrade(rondNiveau, CYAN, BLEU, 60)
contour(rondNiveau, BLANC, 2.5, 0.15)
local tNiveau = texte(rondNiveau, 0, 0, 58, 58, "1", 30)
local tXp = texte(fiche, 80, 8, 180, 22, "", 16, DOUX, NORMAL, true)
local fondXp = cadre(fiche, HAUT_GAUCHE, UDim2.fromOffset(80, 33), UDim2.fromOffset(174, 12), rgb(44, 52, 72), 6)
local barreXp = cadre(fondXp, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), CYAN, 6)
I.icone(fiche, "etoile", 79, 49, 20)
local tNote = texte(fiche, 104, 48, 156, 22, "", 16, OR, NORMAL, true)
cadre(fiche, HAUT_GAUCHE, UDim2.fromOffset(12, 77), UDim2.fromOffset(244, 1), TRAIT, nil, 0.5)
local iRang = I.icone(fiche, "medaille_or", 12, 82, 34)
local tRang = texte(fiche, 54, 82, 206, 34, "", 16, BLANC, NORMAL, true)

local function boutonIcone(y, h, icone, contenu, police, couleur, action)
	local b = bouton(hud, HAUT_GAUCHE, UDim2.fromOffset(20, y), UDim2.fromOffset(268, h), "", police, couleur, action)
	I.icone(b, icone, 10, 5, h - 10)
	texte(b, h + 10, 0, 268 - h - 14, h, contenu, police, BLANC, GRAS, true)
	return b
end
local bClients = boutonIcone(262, 58, "clients", if tactile then "Clients" else "Clients  [T]", 22, VERT, function() montrer("clients") end)
local bBoutique = boutonIcone(328, 58, "ameliorer", if tactile then "Améliorer" else "Améliorer  [B]", 22, BLEU, function() montrer("boutique") end)
local changerPlace, entrerOuSortir
local function echelleIci()
	if etat and C.Dedans(etat.etape or 0) then return entrerOuSortir() end
	son("echelle", 0.45, 1.15)
	evAction:FireServer("echelle") -- elle apparaît contre la voiture, là où je me trouve, ou disparaît
end
local bEchelle = boutonIcone(262, 58, "ameliorer", "", 18, rgb(224, 138, 24), echelleIci)
local tEchelle = bEchelle:FindFirstChildOfClass("TextLabel")
local bPlace = boutonIcone(448, 48, "ameliorer", if tactile then "Place" else "Changer de place  [C]", 18, BLEU, function() if cabine then changerPlace() end end)
local bRentrer = boutonIcone(394, 48, "maison", if tactile then "Quitter" else "Abandonner  [R]", 18, GRIS, function() evAction:FireServer("rentrer") end)

local bCadeau = bouton(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 460), UDim2.fromOffset(268, 64), "", 20, rgb(150, 92, 236), function() evAction:FireServer("cadeau") end)
I.icone(bCadeau, "argent", 10, 8, 48)
local tCadeau = texte(bCadeau, 68, 0, 194, 64, "", 19, BLANC, GRAS, true)

---------------------------------------------------------------
-- PENDANT LE LAVAGE
---------------------------------------------------------------
local travailUI = cadre(gui, HAUT, UDim2.new(0.5, 0, 0, 54), UDim2.fromOffset(620, 170), FOND, 24, 0.1)
local chantierUI = {} -- (regroupés : Luau limite le nombre de variables)
chantierUI.trait = contour(travailUI, TRAIT, 1.5, 0.4)
chantierUI.tEtape = texte(travailUI, 20, 86, 440, 28, "", 24, BLANC, GRAS, true)
chantierUI.tConsigne = texte(travailUI, 20, 114, 460, 22, "", 17, DOUX, NORMAL, true)
chantierUI.tPourcent = texte(travailUI, 480, 90, 120, 46, "", 38, CYAN)
chantierUI.fondBarre = cadre(travailUI, HAUT_GAUCHE, UDim2.fromOffset(20, 143), UDim2.fromOffset(580, 14), rgb(44, 54, 78), 7)
local barre = cadre(chantierUI.fondBarre, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), BLANC, 7)
degrade(barre, CYAN, VERT, 0)
local pastilles = {}
for i, e in C.Etapes do
	local f = cadre(travailUI, HAUT_GAUCHE, UDim2.fromOffset(20 + (i - 1) * 118, 12), UDim2.fromOffset(108, 66), CARTE, 14)
	if i > C.EXTERIEUR then -- les étapes de l'intérieur prennent la place des autres
		f.Position, f.Size = UDim2.fromOffset(20 + (i - C.EXTERIEUR - 1) * 197, 12), UDim2.fromOffset(187, 66)
	end
	local photo = I.vitrine(f, if i > C.EXTERIEUR then 60 else 22, 3, 64, 60, 10, STUDIO_HAUT, STUDIO_BAS)
	pastilles[i] = { fond = f, trait = contour(f, CYAN, 2.5, 1), photo = photo, coche = I.icone(f, "coche", if i > C.EXTERIEUR then 130 else 74, 34, 30) }
end
local bSuivant = bouton(gui, HAUT, UDim2.new(0.5, 0, 0, 234), UDim2.fromOffset(290, 48), if tactile then "Étape suivante" else "Étape suivante  [F]", 20, VERT, function()
	evAction:FireServer("suivant")
end)
-- Ce que veut le client : liste à cocher, à droite de l'écran
local fListe = cadre(gui, Vector2.new(1, 0), UDim2.new(1, -20, 0, 58), UDim2.fromOffset(312, 100), FOND, 18, 0.1)
contour(fListe, TRAIT, 1.5, 0.4)
fListe.Visible = false
I.icone(fListe, "clients", 10, 8, 42)
local lNom = texte(fListe, 60, 6, 240, 26, "", 20, BLANC, GRAS, true)
local lCaractere = texte(fListe, 60, 31, 240, 20, "", 16, OR, NORMAL, true)
local lLignes = {}
for i = 1, 3 do
	local l = cadre(fListe, HAUT_GAUCHE, UDim2.fromOffset(10, 60 + (i - 1) * 46), UDim2.fromOffset(292, 40), CARTE, 11)
	lLignes[i] = { cadre = l, nom = texte(l, 42, 1, 184, 32, "", 16, BLANC, NORMAL, true), part = texte(l, 228, 1, 58, 32, "", 16, CYAN),
		icone = I.icone(l, "coche", 8, 6, 26), rond = contour(cadre(l, HAUT_GAUCHE, UDim2.fromOffset(12, 10), UDim2.fromOffset(18, 18), FOND, "rond"), GRIS, 2),
		barre = cadre(l, HAUT_GAUCHE, UDim2.fromOffset(42, 33), UDim2.fromOffset(0, 3), CYAN, 2) }
end
local lDefi = texte(fListe, 12, 0, 288, 24, "", 16, OR)
local viseur = cadre(gui, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(26, 26), BLANC, "rond", 1)
viseur.Interactable = false
local traitViseur = contour(viseur, BLANC, 2.5, 0.2)
local point = cadre(viseur, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(5, 5), BLANC, "rond")

local bLaver = bouton(gui, CENTRE, UDim2.new(1, -230, 1, -190), UDim2.fromOffset(140, 140), "LAVER", 28, BLEU, function() end, "rond")
bLaver.BackgroundTransparency = 0.2
contour(bLaver, BLANC, 3, 0.3)
bLaver.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.Touch then return end
	appuie, Ecran.doigt = true, i
	-- Le pouce qui lave sert aussi à viser : il glisse, la vue tourne
	local avantDoigt = i.Position
	local suivi
	suivi = i.Changed:Connect(function()
		if i.UserInputState == Enum.UserInputState.End or i.UserInputState == Enum.UserInputState.Cancel then
			appuie = false
			suivi:Disconnect()
			return
		end
		local d = i.Position - avantDoigt
		avantDoigt = i.Position
		if camera.CameraType ~= Enum.CameraType.Custom or d.Magnitude < 0.01 then return end
		local haut, tour = camera.CFrame:ToOrientation()
		camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.fromOrientation(math.clamp(haut - d.Y * 0.006 * Ecran.vitesse, -1.35, 1.35), tour - d.X * 0.006 * Ecran.vitesse, 0)
	end)
end)
-- On écoute tout l'écran, pas seulement le rond : le pouce peut glisser dehors, on lave tant qu'il reste posé
UserInputService.InputEnded:Connect(function(i)
	if i == Ecran.doigt then appuie, Ecran.doigt = false, nil end
end)

---------------------------------------------------------------
-- PANNEAUX (« Modal » libère la souris)
---------------------------------------------------------------
local function panneau(largeur, hauteur, titre, icone)
	local p = Ecran.nouveauPanneau()
	p.AnchorPoint, p.Position, p.Size = CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(largeur, hauteur)
	p.BackgroundColor3, p.BackgroundTransparency, p.BorderSizePixel = FOND, 0.03, 0
	p.Parent = gui
	arrondir(p, 28)
	contour(p, TRAIT, 2, 0.3)
	p.Visible = false
	p.Active = true
	local s = Instance.new("UIScale")
	s.Parent = p
	if titre then
		I.icone(p, icone, 24, 14, 52)
		texte(p, 88, 18, 560, 44, titre, 30, BLANC, GRAS, true)
		local croix = bouton(p, Vector2.new(1, 0), UDim2.new(1, -18, 0, 14), UDim2.fromOffset(52, 52), "", 24, FOND, function() montrer(nil) end, "rond")
		croix.BackgroundTransparency, croix.Modal = 1, true
		I.icone(croix, "fermer", 0, 0, 52)
		Ecran.suivreCroix(p, croix)
	end
	return p, s
end

-- FORMULES haut de gamme : en vente dans le jeu publié, ou visibles dans Studio pour les essayer
local formules, formuleChoisie, prixRobux = {}, 1, {}
for i, f in C.Formules do
	if f.cle and (f.id > 0 or RunService:IsStudio()) then table.insert(formules, i) end
	if f.cle and f.id > 0 then
		task.spawn(function()
			local ok, info = pcall(function() return MarketplaceService:GetProductInfo(f.id, Enum.InfoType.Product) end)
			if ok and info then prixRobux[i] = info.PriceInRobux end
		end)
	end
end
-- CLIENTS : une photo de la voiture devant la maison, la saleté, la paye
local pClients, eClients = panneau(1130, if #formules > 0 then 722 else 640, "Choisis ton prochain client", "clients")
local cartes = {}
for i = 1, 3 do
	local c = cadre(pClients, HAUT_GAUCHE, UDim2.fromOffset(28 + (i - 1) * 362, 82), UDim2.fromOffset(350, 460), CARTE, 20)
	local carte = {
		trait = contour(c, TRAIT, 1.5, 0.5),
		photo = I.vitrine(c, 10, 10, 330, 196, 14, rgb(122, 178, 232), rgb(214, 232, 246)),
		voiture = texte(c, 16, 214, 318, 34, "", 26, BLANC, GRAS, true),
		quartier = texte(c, 48, 250, 286, 26, "", 18, CYAN, NORMAL, true),
		client = texte(c, 16, 282, 200, 24, "", 17, DOUX, NORMAL, true),
		salete = {},
		paye = texte(c, 72, 318, 130, 54, "", 32, OR, GRAS, true),
		bonus = texte(c, 246, 318, 100, 54, "", 21, rgb(130, 200, 255), GRAS, true),
	}
	I.icone(c, "lieu", 16, 250, 26)
	I.icone(c, "argent", 14, 320, 50)
	I.icone(c, "eclair", 204, 324, 40)
	for k = 1, 3 do -- jauge de saleté : 3 taches de boue
		carte.salete[k] = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(234 + (k - 1) * 36, 288), UDim2.fromOffset(30, 12), GRIS, 6)
	end
	local pastille = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(18, 18), UDim2.fromOffset(150, 32), GRIS, 10)
	carte.pastille, carte.caractere = pastille, texte(pastille, 0, 0, 150, 32, "", 17)
	carte.complet = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(18, 166), UDim2.fromOffset(314, 32), CYAN, 10)
	carte.tComplet = texte(carte.complet, 0, 0, 314, 32, "", 17, FOND)
	carte.vip = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(212, 18), UDim2.fromOffset(120, 32), OR, 10)
	I.icone(carte.vip, "couronne", 6, 2, 28)
	texte(carte.vip, 36, 0, 80, 32, "VIP x" .. C.VIP.paye, 17, FOND)
	carte.rare = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(174, 18), UDim2.fromOffset(158, 32), OR, 10)
	carte.tRare = texte(carte.rare, 0, 0, 158, 32, "", 16, FOND)
	carte.partir = bouton(c, HAUT, UDim2.new(0.5, 0, 0, 388), UDim2.fromOffset(318, 58), "J'y vais !", 25, VERT, function()
		montrer(nil)
		evAction:FireServer("accepter", i, formuleChoisie)
	end)
	cartes[i] = carte
end
local bandeProchain = cadre(pClients, HAUT_GAUCHE, UDim2.fromOffset(28, if #formules > 0 then 638 else 554), UDim2.fromOffset(1074, 64), CARTE, 16)
local iProchain = I.icone(bandeProchain, "cadenas", 12, 8, 48)
local bFormules = {}
if #formules > 0 then
	table.insert(formules, 1, 1)
	for k, i in formules do
		local f = C.Formules[i]
		local b = bouton(pClients, HAUT_GAUCHE, UDim2.fromOffset(28 + (k - 1) * 362, 554), UDim2.fromOffset(350, 72), "", 18, CARTE, function()
			if not f.cle or etat.coffrets[f.cle] > 0 then
				formuleChoisie = i
				son("bulle", 0.5, 1.3)
				rafraichir()
			elseif f.id > 0 then
				if etat.sauvegarde ~= "lecture" then MarketplaceService:PromptProductPurchase(joueur, f.id) end -- jamais d'achat sans sauvegarde
			else
				annoncer("Coffrets " .. f.nom .. " : bientôt en vente", C.RGB(f.couleur), 1.4)
			end
		end)
		bFormules[i] = { b = b, trait = contour(b, if f.couleur then C.RGB(f.couleur) else BLANC, 3, 0) }
	end
end
local tProchain = texte(bandeProchain, 74, 0, 980, 64, "", 19, DOUX, NORMAL, true)

-- AMÉLIORER : le catalogue à gauche, l'article choisi en grand à droite
local packs = {}
for _, pack in C.Packs do
	if pack.id > 0 then table.insert(packs, pack) end
end
local pBoutique, eBoutique = panneau(1180, if #packs > 0 then 776 else 700, "Atelier : améliorer", "ameliorer")
Ecran.boutique = pBoutique
I.icone(pBoutique, "argent", 800, 16, 48)
local tBourse = texte(pBoutique, 856, 18, 230, 44, "", 29, OR, GRAS, true)
local choisi, choisir = "mousse", nil
local lignes, articles = {}, {}
for i, article in C.Boutique do
	articles[article.cle] = article
	local tuile = Instance.new("TextButton")
	tuile.Text, tuile.AutoButtonColor = "", true
	-- Le garage et la maison en grand, puis le matériel : 2 rangées de 4
	local l = if i <= 2 then 266 else 131
	tuile.Position = if i <= 2 then UDim2.fromOffset(28 + (i - 1) * 275, 82) else UDim2.fromOffset(28 + (i - 3) % 4 * 136.7, 278 + (i - 3) // 4 * 196)
	tuile.Size = UDim2.fromOffset(l, 188)
	tuile.BackgroundColor3, tuile.BorderSizePixel = CARTE, 0
	tuile.Parent = pBoutique
	arrondir(tuile, 18)
	local ligne = {
		trait = contour(tuile, TRAIT, 1.5, 0.5),
		photo = I.vitrine(tuile, 9, 9, l - 18, 84, 13, STUDIO_HAUT, STUDIO_BAS),
		niveau = texte(tuile, 11, 119, l - 19, 16, "", 14, DOUX, NORMAL, true),
		icone = I.icone(tuile, "argent", 8, 150, 32),
		prix = texte(tuile, 44, 149, l - 49, 34, "", 18, OR, GRAS, true),
		points = {},
	}
	for _, t in { texte(tuile, 11, 96, l - 17, 22, article.titre, 18, BLANC, GRAS, true), ligne.prix } do -- les longs mots rétrécissent
		local limite = Instance.new("UITextSizeConstraint")
		limite.MaxTextSize, t.TextScaled = 18, true
		limite.Parent = t
	end
	local large = (l - 19) / #article.niveaux
	for k = 1, #article.niveaux do
		ligne.points[k] = cadre(tuile, HAUT_GAUCHE, UDim2.fromOffset(11 + (k - 1) * large, 139), UDim2.fromOffset(large - 4, 8), GRIS, 4)
	end
	tuile.Activated:Connect(function()
		if Ecran.glisse then return end
		son("bulle", 0.5, 1.3)
		choisir(article.cle)
	end)
	lignes[article.cle] = ligne
end
local fDetail = cadre(pBoutique, HAUT_GAUCHE, UDim2.fromOffset(584, 82), UDim2.fromOffset(568, 582), CARTE, 20)
contour(fDetail, TRAIT, 1.5, 0.5)
local detail = {
	photo = I.vitrine(fDetail, 12, 12, 544, 278, 15, STUDIO_HAUT, STUDIO_BAS),
	nom = texte(fDetail, 22, 298, 524, 38, "", 29, BLANC, GRAS, true),
	effet = texte(fDetail, 22, 334, 524, 24, "", 18, DOUX, NORMAL, true),
}
local badge = cadre(detail.photo.cadre, HAUT_GAUCHE, UDim2.fromOffset(12, 12), UDim2.fromOffset(136, 34), FOND, 10, 0.1)
detail.badge = texte(badge, 0, 0, 136, 34, "", 17, CYAN)
for i, titre in { "MAINTENANT", "APRÈS L'ACHAT" } do
	local f = cadre(fDetail, HAUT_GAUCHE, UDim2.fromOffset(22 + (i - 1) * 267, 368), UDim2.fromOffset(257, 92), FOND, 14, 0.25)
	texte(f, 14, 8, 230, 18, titre, 13, DOUX, NORMAL, true)
	detail[i] = {
		cadre = f, valeur = texte(f, 14, 26, 230, 32, "", 21, if i == 1 then BLANC else VERT, GRAS, true),
		barre = cadre(cadre(f, HAUT_GAUCHE, UDim2.fromOffset(14, 68), UDim2.fromOffset(229, 10), rgb(44, 52, 72), 5), HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), if i == 1 then CYAN else VERT, 5),
	}
end
detail.packs = {}
-- Pas assez d'argent : le plus petit pack de pièces qui suffit s'entoure d'or. Rien ne s'ouvre tout seul.
function detail.conseiller(manque)
	detail.conseil = nil
	for i, pack in packs do
		if manque > 0 and pack.pieces >= manque and (not detail.conseil or pack.pieces < packs[detail.conseil].pieces) then detail.conseil = i end
	end
	for i, l in detail.packs do l.trait.Transparency = if i == detail.conseil then 0 else 1 end
	-- « Tout de suite » : le bouton violet, seulement quand on connaît le vrai prix du pack
	local l = detail.packs[detail.conseil]
	local direct = l ~= nil and l.robux ~= nil
	detail.direct.Visible = direct
	detail.achat.Size = UDim2.fromOffset(if direct then 254 else 524, 64)
	detail.achat.TextSize = if direct then 20 else 26
	if direct then detail.direct.Text = "Tout de suite !\n" .. l.robux .. " Robux" end
end
detail.achat = bouton(fDetail, HAUT_GAUCHE, UDim2.fromOffset(22, 474), UDim2.fromOffset(524, 64), "", 26, VERT, function()
	local l = detail.packs[detail.conseil]
	if l then -- il touche « Acheter » sans avoir assez : le pack conseillé fait un petit signe
		Ecran.enBas(pBoutique)
		l.zoom.Scale = 1.08
		animer(l.zoom, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	evAction:FireServer("acheter", choisi)
end)
-- Acheter tout de suite : le pack qui suffit, puis l'article choisi. Le reste de l'argent est gardé.
detail.direct = bouton(fDetail, HAUT_GAUCHE, UDim2.fromOffset(292, 474), UDim2.fromOffset(254, 64), "", 21, rgb(150, 92, 236), function()
	local pack = packs[detail.conseil]
	if not pack or etat.sauvegarde == "lecture" then return end
	detail.veut = { cle = choisi, niveau = etat.niveaux[choisi], jusque = os.clock() + 180 }
	MarketplaceService:PromptProductPurchase(joueur, pack.id)
end)
detail.direct.Name, detail.direct.Visible = "ToutDeSuite", false
MarketplaceService.PromptProductPurchaseFinished:Connect(function(qui, _, achete)
	if qui == joueur.UserId and not achete then detail.veut = nil end -- il a changé d'avis
end)
function detail.finir() -- l'argent du pack est arrivé : on prend l'article voulu
	local v = detail.veut
	if not v then return end
	if os.clock() > v.jusque or etat.niveaux[v.cle] ~= v.niveau then detail.veut = nil return end
	if etat.argent >= C.PrixDe(v.cle, v.niveau) then
		detail.veut = nil
		evAction:FireServer("acheter", v.cle)
	end
end
detail.manque = texte(fDetail, 22, 544, 524, 28, "", 17, DOUX, NORMAL)
for i, pack in packs do -- seulement quand les produits Robux existent
	local b = bouton(pBoutique, HAUT_GAUCHE, UDim2.fromOffset(28 + (i - 1) * 1134 / #packs, 686), UDim2.fromOffset(1134 / #packs - 10, 62), "+" .. nombre(pack.pieces) .. " $", 21, rgb(150, 92, 236), function()
		if etat and etat.sauvegarde ~= "lecture" then MarketplaceService:PromptProductPurchase(joueur, pack.id) end
	end)
	detail.packs[i] = { trait = contour(b, OR, 4, 1), zoom = Instance.new("UIScale") }
	detail.packs[i].zoom.Parent = b
	task.spawn(function() -- le vrai prix, tel que Roblox le connaît
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(pack.id, Enum.InfoType.Product) end)
		if ok and info and info.PriceInRobux then
			b.Text ..= "\n" .. info.PriceInRobux .. " Robux"
			detail.packs[i].robux = info.PriceInRobux
			if ouvert == "boutique" then rafraichir() end
		end
	end)
end

-- PARLER AU CLIENT : en bas de l'écran, pour voir son visage pendant qu'il parle
local pDialogue, eDialogue = panneau(860, 330)
pDialogue.AnchorPoint, pDialogue.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -24)
local dNom = texte(pDialogue, 28, 18, 340, 36, "", 28, BLANC, GRAS, true)
local dPastille = cadre(pDialogue, HAUT_GAUCHE, UDim2.fromOffset(28, 58), UDim2.fromOffset(160, 30), GRIS, 10)
local dCaractere = texte(dPastille, 0, 0, 160, 30, "", 17)
local dBonus = texte(pDialogue, 400, 20, 432, 62, "", 18, OR, NORMAL)
dBonus.TextXAlignment = Enum.TextXAlignment.Right
local dTexte = texte(pDialogue, 28, 98, 804, 136, "", 22, BLANC, NORMAL, true)
dTexte.TextYAlignment = Enum.TextYAlignment.Top
local paroles = 0
local function dire(contenu) -- le texte s'écrit lettre par lettre
	paroles += 1
	contenu = Langue.t(contenu)
	local moi = paroles
	dTexte.Text, dTexte.MaxVisibleGraphemes = contenu, 0
	task.spawn(function()
		local total = utf8.len(contenu) or #contenu
		for n = 0, total, 2 do
			if paroles ~= moi then return end
			dTexte.MaxVisibleGraphemes = n
			if n % 8 == 0 then son("bulle", 0.12, 1.5 + math.random() * 0.4) end
			task.wait(0.025)
		end
		if paroles == moi then dTexte.MaxVisibleGraphemes = -1 end
	end)
end
local function souhaits(champ, debut)
	local lignes = { debut }
	for _, dem in etat.client.demandes do table.insert(lignes, "•  " .. dem[champ]) end
	return table.concat(lignes, "\n")
end
bouton(pDialogue, HAUT_GAUCHE, UDim2.fromOffset(28, 252), UDim2.fromOffset(258, 56), if tactile then "C'est noté !" else "C'est noté !  [T]", 22, VERT, function() montrer(nil) end).Modal = true
bouton(pDialogue, HAUT_GAUCHE, UDim2.fromOffset(301, 252), UDim2.fromOffset(258, 56), "Un conseil ?", 22, BLEU, function()
	if etat.client and etat.client.demandes then dire(souhaits("conseil", "Alors, écoutez-moi bien :")) end
end)
local bDefi = bouton(pDialogue, HAUT_GAUCHE, UDim2.fromOffset(574, 252), UDim2.fromOffset(258, 56), "", 19, rgb(224, 138, 24), function()
	evAction:FireServer("defi")
end)

-- Résultat : à droite, pour laisser voir la voiture briller
local pResultat, eResultat = panneau(430, 780)
pResultat.AnchorPoint = Vector2.new(1, 0.5)
pResultat.Position = UDim2.new(1, -40, 0.5, 0)
texte(pResultat, 20, 18, 390, 40, "VOITURE TERMINÉE !", 30)
local etoilesUI = {}
for i = 1, 5 do
	local t = I.icone(pResultat, "etoile", 29 + (i - 1) * 76, 64, 68)
	local s = Instance.new("UIScale")
	s.Parent = t
	etoilesUI[i] = { image = t, echelle = s }
end
local bilan = {} -- (regroupés : Luau limite le nombre de variables)
bilan.rReaction = texte(pResultat, 26, 144, 378, 64, "", 20, BLANC, NORMAL)
bilan.rLignes = {}
for i, nom in { "Propreté", "Payé", "Pourboire", "Demandes", "Série", "Expérience" } do
	local l = cadre(pResultat, HAUT_GAUCHE, UDim2.fromOffset(26, 306 + (i - 1) * 43), UDim2.fromOffset(378, 38), CARTE, 12)
	texte(l, 14, 0, 170, 38, nom, 18, DOUX, NORMAL, true)
	bilan.rLignes[i] = texte(l, 150, 0, 214, 38, "", 21, if i == 1 then CYAN elseif i == 6 then rgb(150, 235, 180) else OR)
end
-- L'inspection : ce que le client avait demandé
bilan.rInspection = {}
for i = 1, 3 do
	local l = cadre(pResultat, HAUT_GAUCHE, UDim2.fromOffset(26, 212 + (i - 1) * 30), UDim2.fromOffset(378, 28), FOND, nil, 1)
	bilan.rInspection[i] = { cadre = l, icone = I.icone(l, "coche", 6, 1, 26), nom = texte(l, 42, 0, 330, 28, "", 18, BLANC, NORMAL, true) }
end
-- Photo « avant », en bas à gauche : la voiture propre tourne juste à côté
local fAvant = cadre(gui, Vector2.new(0, 1), UDim2.new(0, 28, 1, -28), UDim2.fromOffset(372, 252), FOND, 18, 0.08)
contour(fAvant, BLANC, 2.5, 0.1)
local photoAvant = I.vitrine(fAvant, 10, 10, 352, 196, 12, rgb(208, 222, 240), rgb(176, 190, 206))
texte(fAvant, 0, 208, 372, 38, "AVANT", 24)
bilan.rNouveau = texte(pResultat, 26, 566, 378, 54, "", 19, OR)
photoAvant.suivant = bouton(pResultat, HAUT, UDim2.new(0.5, 0, 0, 632), UDim2.fromOffset(378, 58), "Client suivant", 24, VERT, function() montrer("clients") end)
photoAvant.suivant.Modal = true
photoAvant.rentrer = bouton(pResultat, HAUT, UDim2.new(0.5, 0, 0, 706), UDim2.fromOffset(378, 46), "Rentrer chez moi", 19, GRIS, function() evAction:FireServer("rentrer") end)

-- Grande annonce (niveau supérieur, étape finie)
local annonce = texte(gui, 0, 0, 900, 90, "", 60)
annonce.AnchorPoint = CENTRE
annonce.Position = UDim2.fromScale(0.5, 0.36)
annonce.TextTransparency = 1
local traitAnnonce = Instance.new("UIStroke")
traitAnnonce.Thickness, traitAnnonce.Color, traitAnnonce.Transparency = 4, FOND, 1
traitAnnonce.Parent = annonce
local eAnnonce = Instance.new("UIScale")
eAnnonce.Parent = annonce
function annoncer(contenu, couleur, duree)
	contenu = Langue.t(contenu)
	annonce.Text, annonce.TextColor3 = contenu, couleur
	annonce.TextTransparency, traitAnnonce.Transparency = 0, 0
	eAnnonce.Scale = 0.4
	animer(eAnnonce, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(duree, function()
		if annonce.Text == contenu then
			animer(annonce, 0.4, { TextTransparency = 1 })
			animer(traitAnnonce, 0.4, { Transparency = 1 })
		end
	end)
end

-- Écran de trajet
local noir = cadre(gui, HAUT_GAUCHE, UDim2.fromOffset(-200, -100), UDim2.new(1, 400, 1, 200), rgb(10, 14, 24), nil, 1)
noir.ZIndex = 50
noir.Interactable = false
local tTrajet = texte(noir, 0, 0, 900, 140, "", 40)
tTrajet.AnchorPoint, tTrajet.Position = CENTRE, UDim2.fromScale(0.5, 0.76) -- sous le camion
tTrajet.TextTransparency = 1
contour(tTrajet, FOND, 3, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual

---------------------------------------------------------------
-- L'OUTIL EN MAIN (visible seulement par le joueur)
---------------------------------------------------------------
local mainDossier = Instance.new("Folder")
mainDossier.Name = "Main"
mainDossier.Parent = camera
local pieces, buse, particules, liquide, tete, grandeur = {}, nil, nil, nil, nil, 1

local function invisible(p)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
end
local function morceau(taille, decalage, couleur, forme, matiere)
	local p = Instance.new("Part")
	invisible(p)
	if forme then p.Shape = Enum.PartType[forme] end
	p.Size = taille * grandeur
	p.Color = couleur
	p.Material = matiere or Enum.Material.Plastic
	p.Parent = mainDossier
	table.insert(pieces, { part = p, decalage = decalage.Rotation + decalage.Position * grandeur })
	return p
end
local function emetteur(parent, reglages)
	local e = Instance.new("ParticleEmitter")
	for nom, valeur in reglages do
		e[nom] = valeur
	end
	e.Enabled = false
	e.Parent = parent
	return e
end
local FUMEE, ETINCELLE = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"

-- Point d'impact sur la voiture : éclaboussures, bulles, brillance
local impact = Instance.new("Part")
invisible(impact)
impact.Transparency = 1
impact.Size = Vector3.new(0.4, 0.4, 0.4)
impact.Parent = mainDossier.Parent
local eclats = emetteur(impact, {
	Texture = FUMEE, Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(70, 70), Rate = 70,
	Acceleration = Vector3.new(0, -18, 0), Size = NumberSequence.new(0.35, 1.1), Transparency = NumberSequence.new(0.45, 1), EmissionDirection = Enum.NormalId.Front,
})
-- Gouttelettes qui rebondissent et retombent, étirées par la vitesse ; et fine brume qui flotte
local rebond = emetteur(impact, {
	Texture = FUMEE, Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(65, 65), Rate = 170, Orientation = Enum.ParticleOrientation.VelocityParallel,
	Acceleration = Vector3.new(0, -52, 0), Size = NumberSequence.new(0.13, 0.05), Squash = NumberSequence.new(1.2), Transparency = NumberSequence.new(0.1, 0.6), EmissionDirection = Enum.NormalId.Front,
})
local brume = emetteur(impact, {
	Texture = FUMEE, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(80, 80), Rate = 26, Drag = 2,
	Acceleration = Vector3.new(0.6, -1.5, 0), Size = NumberSequence.new(0.8, 3.4), Transparency = NumberSequence.new(0.86, 1), EmissionDirection = Enum.NormalId.Front,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
})
local brille = emetteur(impact, {
	Texture = ETINCELLE, Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(80, 80), Rate = 26, LightEmission = 1,
	Size = NumberSequence.new(0.5, 0), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Front,
})
-- Petites pièces volantes réutilisées : filets d'eau, flocons de mousse, tuyau, manche du bras
local function piece(couleur, matiere, forme)
	local p = Instance.new("Part")
	invisible(p)
	p.Shape = forme
	p.Color, p.Material, p.Transparency = couleur, matiere, 1
	p.Parent = camera
	return p
end
local AXE_X = CFrame.Angles(0, math.pi / 2, 0)
local function tendre(p, a, b, epaisseur, transparence) -- un cylindre tendu entre deux points
	local longueur = (b - a).Magnitude
	if longueur < 0.02 then
		p.Transparency = 1
		return
	end
	p.Size = Vector3.new(longueur, epaisseur, epaisseur)
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -longueur / 2) * AXE_X
	p.Transparency = transparence
end
local filets, flocons, tuyau = {}, {}, {}
for i = 1, 14 do filets[i] = piece(rgb(232, 244, 255), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder) end
for i = 1, 60 do flocons[i] = { part = piece(BLANC, Enum.Material.Snow, Enum.PartType.Ball), vie = 0 } end
for i = 1, 14 do tuyau[i] = piece(rgb(24, 25, 28), Enum.Material.Rubber, Enum.PartType.Cylinder) end
-- Le bras plie au coude : manche de travail, revers, faux plis
local manche, plierBras, tendrePerche
do
local MANCHE = rgb(44, 58, 84)
manche = {
	avant = piece(MANCHE, Enum.Material.Fabric, Enum.PartType.Cylinder), haut = piece(MANCHE, Enum.Material.Fabric, Enum.PartType.Cylinder),
	coude = piece(MANCHE, Enum.Material.Fabric, Enum.PartType.Ball), revers = piece(rgb(30, 40, 60), Enum.Material.Fabric, Enum.PartType.Cylinder),
}
for k = 1, 2 do manche[k] = piece(MANCHE:Lerp(rgb(0, 0, 0), 0.12), Enum.Material.Fabric, Enum.PartType.Cylinder) end
-- Dehors, le gant, la brosse et la serviette sont au bout d'une perche télescopique : on atteint tout sans bras géant
local perche = {
	piece(rgb(196, 201, 208), Enum.Material.Metal, Enum.PartType.Cylinder), piece(rgb(150, 156, 164), Enum.Material.Metal, Enum.PartType.Cylinder),
	piece(rgb(24, 25, 29), Enum.Material.Rubber, Enum.PartType.Cylinder), piece(rgb(24, 25, 29), Enum.Material.Rubber, Enum.PartType.Cylinder),
}
function tendrePerche(outil, main, visible)
	if not visible then
		for _, p in perche do p.Transparency = 1 end
		return
	end
	local milieu, sens = outil:Lerp(main, 0.5), (main - outil).Unit
	tendre(perche[1], outil, milieu, 0.09, 0)
	tendre(perche[2], milieu, main, 0.13, 0)
	tendre(perche[3], milieu - sens * 0.16, milieu + sens * 0.1, 0.18, 0) -- bague de réglage
	tendre(perche[4], main - sens * 0.5, main + sens * 0.5, 0.17, 0) -- poignée
end
function plierBras(main, epaule, epais)
	local vers = epaule - main
	local long = vers.Magnitude
	local coude = main:Lerp(epaule, 0.46) + camera.CFrame.UpVector * -math.min(0.9, long * 0.2) + camera.CFrame.RightVector * math.min(0.5, long * 0.1)
	tendre(manche.avant, main, coude, epais * 0.92, 0)
	tendre(manche.haut, coude, epaule, epais * 1.15, 0)
	manche.coude.Size, manche.coude.CFrame, manche.coude.Transparency = Vector3.one * epais * 1.14, CFrame.new(coude), 0
	local sens = (coude - main).Unit
	tendre(manche.revers, main, main + sens * 0.2, epais * 1.08, 0)
	for k = 1, 2 do -- plis serrés vers le coude
		local p = main:Lerp(coude, 0.55 + k * 0.16)
		tendre(manche[k], p, p + sens * (0.05 + k % 2 * 0.03), epais * (0.98 + k * 0.03), 0)
	end
end
end
-- Flaque sous la voiture
local flaques = {} -- plusieurs nappes qui se rejoignent : le contour est irrégulier, comme de l'eau
for k = 1, 9 do
	local p = piece(rgb(84, 94, 106), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	p.Reflectance = 0.28
	flaques[k] = { part = p, x = if k == 1 then 0 else math.cos(k * 2.4) * 0.2, z = if k == 1 then 0 else math.sin(k * 2.4) * 0.34, d = if k == 1 then 0.62 else 0.28 + k * 0.618 % 1 * 0.26 }
end

local outilActuel = nil
local GANT = rgb(24, 25, 29)
local AXE_Z = CFrame.Angles(0, math.pi / 2, 0)
local DEBOUT = CFrame.Angles(0, 0, math.pi / 2)
local function montrerOutil(cle, niveau)
	local couleurMousse, buseJet = C.RGB(C.CouleurMousse[etat.choix.teinte]), C.Buses[etat.choix.buse]
	local signature = cle .. niveau .. "/" .. etat.choix.teinte .. "/" .. etat.choix.buse
	if outilActuel == signature then return end
	outilActuel = signature
	mainDossier:ClearAllChildren()
	pieces, buse, particules, liquide, tete = {}, nil, nil, nil, nil
	grandeur = if cle == "gant" then 1.3 elseif cle == "serviette" then 1.45 elseif cle == "brosse" then 1.2 elseif cle == "chiffon" then 0.95 else 1
	-- Poignet et main gantée avec ses doigts (la manche suit toute seule)
	morceau(Vector3.new(0.5, 0.36, 0.36), CFrame.new(0.08, -0.12, 0.55) * AXE_Z, GANT, "Cylinder", Enum.Material.Rubber)
	for k = 0, 3 do -- dos de la main arrondi, articulations, et une bande de couleur au poignet
		local haut = -0.05 - math.abs(k - 1.5) * 0.025
		morceau(Vector3.new(0.44, 0.2, 0.2), CFrame.new(-0.11 + k * 0.1, haut, 0.2) * AXE_Z, GANT, "Cylinder", Enum.Material.Rubber)
		morceau(Vector3.new(0.15, 0.15, 0.15), CFrame.new(-0.11 + k * 0.1, haut + 0.04, -0.01), GANT:Lerp(BLANC, 0.07), "Ball", Enum.Material.Rubber)
	end
	morceau(Vector3.new(0.34, 0.13, 0.13), CFrame.new(-0.2, -0.12, 0.08) * CFrame.Angles(0, 0.45, 0) * AXE_Z, GANT, "Cylinder", Enum.Material.Rubber)
	morceau(Vector3.new(0.07, 0.385, 0.385), CFrame.new(0.08, -0.12, 0.66) * AXE_Z, rgb(40, 140, 240), "Cylinder", Enum.Material.Rubber)
	for k = 0, 3 do
		morceau(Vector3.new(0.3, 0.115, 0.115), CFrame.new(-0.11 + k * 0.1, -0.02, -0.14) * AXE_Z * CFrame.Angles(0, 0, 0.35), GANT, "Cylinder", Enum.Material.Rubber)
	end
	for _, p in pieces do p.main = true end
	local teinte = ({ rgb(120, 126, 136), rgb(245, 196, 40), rgb(40, 140, 240), rgb(226, 60, 50), rgb(238, 184, 66) })[niveau]
	local metal = Enum.Material.Metal
	if cle == "mousse" or cle == "jet" then
		morceau(Vector3.new(0.2, 0.5, 0.26), CFrame.new(0, -0.18, 0.02) * CFrame.Angles(0.25, 0, 0), rgb(30, 31, 36))
		morceau(Vector3.new(0.26, 0.28, 0.7), CFrame.new(0, 0.12, -0.2), teinte)
		morceau(Vector3.new(0.06, 0.2, 0.07), CFrame.new(0, -0.08, -0.22), rgb(20, 20, 22))
		morceau(Vector3.new(2, 0.12, 0.12), CFrame.new(0.02, -0.55, 0.95) * CFrame.Angles(0.5, 0, 0) * AXE_Z, rgb(20, 20, 22), "Cylinder", Enum.Material.Rubber)
		if cle == "mousse" then
			morceau(Vector3.new(0.75, 0.46, 0.46), CFrame.new(0, -0.32, -0.62) * DEBOUT, rgb(235, 242, 248), "Cylinder", Enum.Material.Glass)
			liquide = morceau(Vector3.new(0.5, 0.42, 0.42), CFrame.new(0, -0.42, -0.62) * DEBOUT, couleurMousse, "Cylinder")
			morceau(Vector3.new(0.14, 0.3, 0.3), CFrame.new(0, 0.08, -0.62) * DEBOUT, rgb(24, 24, 28), "Cylinder")
			buse = morceau(Vector3.new(0.5, 0.22, 0.22), CFrame.new(0, 0.14, -0.9) * AXE_Z, teinte, "Cylinder")
		else
			morceau(Vector3.new(0.5, 0.2, 0.2), CFrame.new(0, 0.14, -0.75) * AXE_Z, rgb(30, 31, 36), "Cylinder")
			buse = morceau(Vector3.new(1.5, 0.09, 0.09), CFrame.new(0, 0.14, -1.6) * AXE_Z, rgb(190, 195, 202), "Cylinder", metal)
			morceau(Vector3.new(0.2, 0.19, 0.19), CFrame.new(0, 0.14, -2.38) * AXE_Z, C.RGB(buseJet.couleur), "Cylinder")
		end
	elseif cle == "gant" then
		if niveau == 1 then teinte = rgb(226, 188, 84) end -- vieille éponge
		morceau(Vector3.new(0.86, 0.26, 0.8), CFrame.new(0, -0.02, -0.28), teinte, nil, Enum.Material.Fabric)
		for x = -2, 2 do -- mèches du gant microfibre
			for z = -2, 2 do
				morceau(Vector3.new(0.22, 0.22, 0.22), CFrame.new(x * 0.18, -0.17 - (x + z) % 2 * 0.04, -0.28 + z * 0.17), teinte:Lerp(BLANC, 0.15 + (x * z) % 3 * 0.12), "Ball", Enum.Material.Fabric)
			end
		end
	elseif cle == "brosse" then
		morceau(Vector3.new(0.9, 0.14, 0.14), CFrame.new(0, 0, -0.4) * AXE_Z, rgb(28, 28, 32), "Cylinder")
		morceau(Vector3.new(0.16, 0.24, 0.24), CFrame.new(0, 0, -0.82) * AXE_Z, teinte, "Cylinder", metal)
		for k = 0, 11 do -- poils : on voit la tête tourner
			local a = k * math.pi / 6
			morceau(Vector3.new(0.4, 0.07, 0.07), CFrame.new(math.cos(a) * 0.27, math.sin(a) * 0.27, -1.1) * AXE_Z, if k % 2 == 0 then teinte else BLANC, "Cylinder", Enum.Material.Fabric)
			pieces[#pieces].tourne = true
		end
		for k = 0, 2 do
			morceau(Vector3.new(0.16, 0.5 - k * 0.06, 0.5 - k * 0.06), CFrame.new(0, 0, -0.98 - k * 0.16) * AXE_Z, teinte:Lerp(BLANC, 0.2 * k), "Cylinder", Enum.Material.Fabric)
		end
	elseif cle == "aspirateur" then -- suceur plat, tube et tuyau souple
		morceau(Vector3.new(0.9, 0.3, 0.3), CFrame.new(0, 0, -0.35) * AXE_Z, teinte, "Cylinder")
		morceau(Vector3.new(0.5, 0.2, 0.2), CFrame.new(0, 0, -0.98) * AXE_Z, rgb(30, 31, 36), "Cylinder")
		morceau(Vector3.new(0.62, 0.16, 0.24), CFrame.new(0, 0, -1.24), rgb(30, 31, 36))
		morceau(Vector3.new(0.72, 0.05, 0.1), CFrame.new(0, 0, -1.38), rgb(214, 60, 46), nil, Enum.Material.Fabric)
		for k = 0, 7 do -- anneaux du tuyau
			morceau(Vector3.new(0.13, 0.34, 0.34), CFrame.new(0.03 * k, -0.03 * k * k * 0.5, 0.2 + k * 0.17) * CFrame.Angles(k * 0.07, 0, 0) * AXE_Z, if k % 2 == 0 then rgb(52, 54, 60) else rgb(28, 29, 33), "Cylinder", Enum.Material.Rubber)
		end
	elseif cle == "shampoing" then -- brosse à sièges, pleine de mousse
		morceau(Vector3.new(0.62, 0.16, 0.86), CFrame.new(0, 0, -0.3), teinte, nil, Enum.Material.Plastic)
		for x = -2, 2 do
			for z = -3, 3 do
				morceau(Vector3.new(0.16, 0.07, 0.07), CFrame.new(x * 0.12, -0.15, -0.3 + z * 0.12) * DEBOUT, rgb(236, 238, 240), "Cylinder", Enum.Material.Fabric)
			end
		end
		for k = 0, 5 do
			morceau(Vector3.new(0.24, 0.16, 0.24), CFrame.new(math.cos(k) * 0.26, -0.2, -0.3 + math.sin(k * 1.7) * 0.36), BLANC, "Ball", Enum.Material.Snow)
		end
	else
		morceau(Vector3.new(1, 0.1, 0.8), CFrame.new(0, -0.04, -0.3), teinte, nil, Enum.Material.Fabric)
		morceau(Vector3.new(0.94, 0.09, 0.74), CFrame.new(0.02, 0.05, -0.28), teinte:Lerp(BLANC, 0.25), nil, Enum.Material.Fabric)
		morceau(Vector3.new(1, 0.55, 0.08), CFrame.new(0, -0.3, -0.7) * CFrame.Angles(0.2, 0, 0), teinte:Lerp(BLANC, 0.12), nil, Enum.Material.Fabric)
	end
	if buse then
		local sortie = Instance.new("Attachment")
		sortie.CFrame = CFrame.new(buse.Size.X / 2, 0, 0) -- bout du tube
		sortie.Parent = buse
		local mousse = cle == "mousse"
		-- Brume autour du jet, en éventail comme une vraie buse
		particules = emetteur(sortie, {
			Texture = FUMEE, Color = ColorSequence.new(if mousse then couleurMousse:Lerp(BLANC, 0.7) else rgb(232, 244, 255)),
			Size = NumberSequence.new(0.12, if mousse then 1.5 else 0.8 * buseJet.large), Transparency = NumberSequence.new(if mousse then 0.2 else 0.55, 1),
			Lifetime = NumberRange.new(0.2, 0.32), Speed = NumberRange.new(38, 48), Rate = if mousse then 120 else 80, Drag = 1.5,
			Acceleration = Vector3.new(0, -16, 0), SpreadAngle = if mousse then Vector2.new(5, 11) else Vector2.new(1, 6 * buseJet.large),
			EmissionDirection = Enum.NormalId.Right, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		})
	end
	eclats.Color = ColorSequence.new(if cle == "mousse" or cle == "gant" then couleurMousse:Lerp(BLANC, 0.7) elseif cle == "brosse" then rgb(190, 110, 210) else rgb(225, 242, 255))
end

---------------------------------------------------------------
-- METTRE L'ÉCRAN À JOUR
---------------------------------------------------------------
local guide = require(ReplicatedStorage:WaitForChild("Guide")).creer(gui, { cadre = cadre, contour = contour, texte = texte, bouton = bouton },
	{ clients = bClients, boutique = bBoutique, echelle = bEchelle, cadeau = bCadeau, laver = bLaver, partir = cartes[1].partir }, tactile)

-- LA PLACE DE CHAQUE CHOSE : ordinateur et tablette comme d'habitude, téléphone à part. Rien ne se touche.
function Ecran.disposer()
	Ecran.mesurer()
	local tel, haut, sous = Ecran.tel, Ecran.haut, Ecran.sousBarre
	hud.Position = UDim2.fromOffset(0, if tel then 0 else haut)
	Ecran.panneau(pClients, if #formules > 0 then 722 else 640)
	Ecran.panneau(pBoutique, if #packs > 0 then 776 else 700)
	Ecran.panneau(pDialogue, 330)
	pDialogue.AnchorPoint, pDialogue.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, if tel then -8 else -24)
	if tel then
		-- En haut à droite de la barre de Roblox : l'argent et le niveau, ou l'étape et la liste du client
		local bord = Ecran.droite
		bourse.Position, bourse.Size = UDim2.new(1, -212 + bord, 0, 10), UDim2.fromOffset(212, 46)
		bourse.icone_argent.Position, bourse.icone_argent.Size = UDim2.fromOffset(8, 4), UDim2.fromOffset(38, 38)
		tArgent.Position, tArgent.Size, tArgent.TextSize = UDim2.fromOffset(54, 0), UDim2.fromOffset(112, 46), 21
		Ecran.plus.Size, Ecran.plus.Position = UDim2.fromOffset(36, 36), UDim2.new(1, -5, 0.5, 0)
		fiche.Position, fiche.Size, fiche.ClipsDescendants = UDim2.new(1, -212 + bord, 0, 62), UDim2.fromOffset(212, 70), true
		rondNiveau.Size, tNiveau.Size, tNiveau.TextSize = UDim2.fromOffset(50, 50), UDim2.fromOffset(50, 50), 25
		tXp.Position, tXp.Size = UDim2.fromOffset(70, 6), UDim2.fromOffset(136, 20)
		fondXp.Position, fondXp.Size = UDim2.fromOffset(70, 29), UDim2.fromOffset(130, 10)
		fiche.icone_etoile.Position, tNote.Position, tNote.Size, tNote.TextSize = UDim2.fromOffset(69, 45), UDim2.fromOffset(92, 44), UDim2.fromOffset(120, 22), 14
		tNote.TextWrapped, iRang.Visible, tRang.Visible = false, false, false -- le rang est dans Album → Classement
		travailUI.AnchorPoint, travailUI.Position, travailUI.Size = Vector2.new(1, 0), UDim2.new(1, (if Ecran.large then -320 else 0) + bord, 0, 10), UDim2.fromOffset(412, 104)
		fListe.Position = UDim2.new(1, bord, 0, if Ecran.large then 10 else 120)
		chantierUI.tEtape.Position, chantierUI.tEtape.Size, chantierUI.tEtape.TextSize = UDim2.fromOffset(16, 6), UDim2.fromOffset(290, 30), 22
		chantierUI.tConsigne.Position, chantierUI.tConsigne.Size, chantierUI.tConsigne.TextSize = UDim2.fromOffset(16, 36), UDim2.fromOffset(300, 40), 17
		chantierUI.tPourcent.Position, chantierUI.tPourcent.Size, chantierUI.tPourcent.TextSize = UDim2.fromOffset(312, 14), UDim2.fromOffset(92, 50), 36
		chantierUI.fondBarre.Position, chantierUI.fondBarre.Size = UDim2.fromOffset(16, 82), UDim2.fromOffset(380, 12)
		-- À gauche, sous la barre : les boutons, au-dessus du pouce qui fait marcher
		-- (3 et 4 = Bonus et Album, dans leurs propres écrans)
		for b, rang in { [bClients] = 1, [bBoutique] = 2, [bEchelle] = 1, [bRentrer] = 3, [bPlace] = 4 } do Ecran.tuile(b, rang) end
		Ecran.carte(bCadeau, 138)
		if Ecran.large then -- juste sous l'étape : le milieu de l'écran reste libre
			bSuivant.AnchorPoint, bSuivant.Position, bSuivant.Size = Vector2.new(1, 0), UDim2.new(1, -320 + bord, 0, 122), UDim2.fromOffset(240, 44)
		else
			bSuivant.Position = UDim2.new(0.5, 10, 0, sous + 96)
		end
		annonce.Position, annonce.TextSize = UDim2.fromScale(0.5, 0.6), 42
		-- Fin du lavage : deux colonnes, tout tient sans glisser
		pResultat.Size = UDim2.fromOffset(824, 470)
		Ecran.panneau(pResultat, 470)
		pResultat.AnchorPoint, pResultat.Position = Vector2.new(1, 0), UDim2.new(1, -4, 0, sous)
		bilan.rNouveau.Position = UDim2.fromOffset(26, 326)
		for i, l in bilan.rLignes do l.Parent.Position = UDim2.fromOffset(424, 24 + (i - 1) * 46) end
		photoAvant.suivant.Position, photoAvant.rentrer.Position = UDim2.fromOffset(613, 316), UDim2.fromOffset(613, 392)
	else
		travailUI.Position = UDim2.new(0.5, 0, 0, 54 + haut)
		fListe.Position = UDim2.new(1, -20, 0, 58 + haut)
		bSuivant.Position = UDim2.new(0.5, 0, 0, 234 + haut)
	end
	guide.placer(if tel then sous else nil)
	-- Atelier sur téléphone : photo plus basse, pour voir le bouton « Acheter » sans glisser
	if tel and not detail.serre then
		detail.serre = true
		for _, o in fDetail:GetChildren() do
			if o:IsA("GuiObject") and o.Position.Y.Offset > 290 then o.Position -= UDim2.fromOffset(0, 146) end
		end
		detail.photo.cadre.Size, detail.photo.ratio = UDim2.fromOffset(544, 132), 544 / 132
		fDetail.Size = UDim2.fromOffset(568, 436)
	end
	-- LAVER : à gauche du bouton de saut de Roblox, où qu'il soit, sans jamais le toucher
	if tactile then
		local e, vue = Ecran.echelle, gui.AbsoluteSize
		local petit = math.min(vue.X, vue.Y) <= 500
		local cx, cy, r = vue.X - (if petit then 60 else 110), vue.Y - (if petit then 55 else 150), if petit then 35 else 60
		local saut = joueur.PlayerGui:FindFirstChild("JumpButton", true)
		if saut and saut.AbsoluteSize.X > 0 then
			local coin = saut.AbsolutePosition - gui.AbsolutePosition
			r = saut.AbsoluteSize.X / 2
			cx, cy = coin.X + r, coin.Y + r
		end
		local moi = 85 * e
		-- un vrai espace entre les deux : le pouce ne saute plus par erreur
		local x, y = cx - r - moi - 46, math.min(cy, vue.Y - moi - 10)
		bLaver.Size, bLaver.Position = UDim2.fromOffset(170, 170), UDim2.fromOffset(x / e, y / e)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Ecran.disposer)
local PANNEAUX = { dialogue = { pDialogue, eDialogue }, clients = { pClients, eClients }, boutique = { pBoutique, eBoutique } }

-- Photo d'une offre : la vraie voiture, sale, devant la maison du client
local function photographier(photo, q, v, salete, rare)
	rare = C.RARE[rare]
	local signature = q.nom .. v.nom .. salete .. (if rare then rare.cle else "") .. tostring(A.estPret(v.style))
	if not I.remplir(photo, signature, function(m)
		local h = q.maison
		D.maison(m, h, CFrame.new(h.l / 2 - 15, 0, -20))
		A.bloc(m, Vector3.new(260, 0.2, 200), CFrame.new(0, -0.1, -40), rgb(104, 146, 74), Enum.Material.Grass)
		A.bloc(m, Vector3.new(34, 0.2, 58), CFrame.new(0, 0.1, 9), C.RGB(q.sol), Enum.Material[q.matiereSol])
		for _, x in { -46, -34, 52 } do
			A.bloc(m, Vector3.new(16, 16, 16), CFrame.new(x, 9, -34), rgb(74, 116, 56), Enum.Material.LeafyGrass, "Ball")
		end
		local sol = CFrame.new(0, 0.2, 0)
		local _, peinture = A.vehicule(m, v.style, C.RGB((rare or v).couleur), sol, q.niveau >= 10 or rare ~= nil)
		A.briller(peinture, C.RGB((rare or v).couleur), if rare then 1 - salete * 0.12 else 0.75 - salete * 0.25, if rare then rare.eclat else 1)
		if salete > 0 then L.salir(m, v.style, sol, salete) end
	end) then return end
	local f = CFrame.lookAt(Vector3.new(-13.5, 6, 20), Vector3.new(0.9, 2.7, 0))
	photo.camera.FieldOfView = 34
	photo.camera.CFrame = f
end

local BOUE = rgb(150, 104, 62)
local function montrerOffres()
	local choisie = C.Formules[formuleChoisie]
	if choisie.cle and etat.coffrets[choisie.cle] <= 0 then formuleChoisie, choisie = 1, C.Formules[1] end
	for i, bf in bFormules do
		local f = C.Formules[i]
		local reste = f.cle and etat.coffrets[f.cle]
		bf.b.Text = if not f.cle then "NORMALE\nce que le client demande"
			else string.upper(f.nom) .. "  •  paye x" .. f.paye .. "\n" .. (if reste > 0 then reste .. " coffret" .. (if reste > 1 then "s" else "")
				elseif prixRobux[i] then "acheter " .. f.lot .. " coffrets : " .. prixRobux[i] .. " Robux" else "acheter " .. f.lot .. " coffrets (Robux)")
		bf.trait.Transparency = if i == formuleChoisie then 0 else 0.75
	end
	for i, o in etat.offres do
		local q = C.Quartiers[o.quartier]
		local v = q.voitures[o.modele]
		local c = cartes[i]
		local mission = C.Missions[if choisie.cle then C.MISSION_COMPLETE else o.mission]
		local duree = C.Durees[mission.duree]
		local sale = if mission.depart == 0 then o.salete else 0 -- une mission sans carrosserie montre une voiture propre
		photographier(c.photo, q, v, sale, o.rare)
		c.quartier.Text = C.Lieux[C.LIEU[o.lieu]].nom .. "  •  " .. q.nom
		c.voiture.Text = v.nom
		local car = C.Caracteres[o.caractere]
		c.pastille.BackgroundColor3, c.caractere.Text = C.RGB(car.couleur), car.nom
		c.vip.Visible = o.vip == true
		local rare = C.RARE[o.rare]
		c.rare.Visible, c.trait.Color, c.trait.Thickness, c.trait.Transparency = rare ~= nil, if rare then C.RGB(rare.couleur) else TRAIT, if rare then 4 else 1.5, if rare then 0 else 0.5
		if rare then
			c.rare.BackgroundColor3, c.tRare.Text = C.RGB(rare.couleur), string.upper(rare.nom) .. "  •  x" .. rare.paye
			c.tRare.TextColor3 = if rare.cle == "or" or rare.cle == "chrome" then FOND else BLANC
		end
		c.complet.BackgroundColor3 = if choisie.cle then C.RGB(choisie.couleur) else C.RGB(duree.couleur)
		c.tComplet.Text = if choisie.cle then choisie.nom .. " : tout + lustrage" else mission.nom .. "  •  " .. duree.nom
		c.client.Text = o.client .. (if sale > 0 then "  •  " .. C.Salete[sale].nom else "")
		for k, tache in c.salete do
			tache.BackgroundColor3 = if k <= sale then BOUE else rgb(52, 60, 80)
		end
		c.paye.Text = nombre((if choisie.cle then math.floor(o.prix * mission.paye) else o.paye) * choisie.paye) .. " $"
		c.bonus.Text = "+" .. (if choisie.cle then math.floor(o.xpBase * mission.xp) else o.xp) .. " XP"
	end
	local suivant = C.Quartiers[C.QuartierDebloque(etat.niveau) + 1]
	I.changer(iProchain, if suivant then "cadenas" else "couronne")
	tProchain.Text = if suivant
		then string.format("Prochain quartier : %s, au niveau %d. Plus la voiture est propre, plus tu gagnes d'XP et d'argent.", suivant.nom, suivant.niveau)
		else "Tu travailles pour les clients les plus riches de la ville !"
end

-- Photo d'un article à un certain niveau
local function photographierArticle(photo, cle, niveau, angle)
	local signature = cle .. niveau .. (if cle == "camion" then table.concat({ etat.niveaux.mousse, etat.niveaux.jet, etat.niveaux.cire, tostring(A.estPret("camion")) }, "-") elseif cle == "garage" then tostring(A.estPret("supercar")) else "")
	I.remplir(photo, signature, function(m)
		if cle == "maison" then
			D.logis(m, CFrame.identity, niveau)
		elseif cle == "garage" then
			D.garage(m, etat.niveaux, niveau, joueur.DisplayName)
		elseif cle == "camion" then
			local futur = table.clone(etat.niveaux)
			futur.camion = niveau
			D.camion(m, CFrame.identity, futur, joueur.DisplayName, { mousse = futur.mousse, buse = etat.choix.buse, peinture = etat.choix.peinture })
		else
			O.creer(m, cle, niveau, CFrame.identity)
		end
	end)
	local grand = cle == "maison" or cle == "garage"
	I.cadrer(photo, angle, if grand then 0.2 else 0.3, if grand then 0.86 else 1.05)
end

local function montrerBoutique()
	for _, article in C.Boutique do
		local l, n, maxi = lignes[article.cle], etat.niveaux[article.cle], #article.niveaux
		for k, p in l.points do
			p.BackgroundColor3 = if k <= n then CYAN else GRIS
		end
		local pris = article.cle == choisi
		l.trait.Color, l.trait.Thickness, l.trait.Transparency = if pris then CYAN else TRAIT, if pris then 3 else 1.5, if pris then 0 else 0.5
		l.niveau.Text = "Niveau " .. n .. " / " .. maxi
		local prix = n < maxi and C.PrixDe(article.cle, n)
		l.prix.Text = if prix then nombre(prix) else "MAXIMUM"
		l.prix.TextColor3 = if not prix then CYAN elseif etat.argent >= prix then rgb(120, 230, 150) else OR
		I.changer(l.icone, if prix then "argent" else "couronne")
		photographierArticle(l.photo, article.cle, math.min(n + 1, maxi), if article.cle == "camion" then 2.5 else 0.45)
	end
	local article, n = articles[choisi], etat.niveaux[choisi]
	local maxi = #article.niveaux
	local apres = math.min(n + 1, maxi)
	photographierArticle(detail.photo, choisi, apres, if choisi == "camion" then 2.5 else 0.45)
	detail.badge.Text = if n < maxi then "NIVEAU " .. n .. " > " .. apres else "NIVEAU MAX"
	detail.nom.Text = article.niveaux[apres]
	detail.effet.Text = article.titre .. " : " .. article.effet
	for i, niveau in { n, apres } do
		local valeur, force = C.Effet(choisi, niveau)
		detail[i].valeur.Text = valeur
		animer(detail[i].barre, 0.4, { Size = UDim2.fromScale(force, 1) })
	end
	detail[2].cadre.Visible = n < maxi
	local prix = n < maxi and C.PrixDe(choisi, n)
	detail.achat.Text = if prix then "Acheter : " .. nombre(prix) .. " $" else "Niveau maximum atteint"
	detail.achat.BackgroundColor3 = if prix and etat.argent >= prix then VERT else GRIS
	detail.manque.Text = if not prix then "" elseif etat.argent >= prix then "Tu as assez d'argent !" else "Il te manque " .. nombre(prix - etat.argent) .. " $"
	detail.conseiller(if prix then prix - etat.argent else 0)
	if detail.conseil then detail.manque.Text ..= "  •  Le pack entouré d'or suffit" end
end
function choisir(cle)
	choisi = cle
	montrerBoutique()
end

local function niveauOutil(e) -- le produit de lustrage vient du coffret, pas de la boutique
	return if e.cle == "lustrage" then 2 + math.max(2, etat.formule) else etat.niveaux[e.kit or e.cle]
end
-- « Étape suivante » : pendant la première voiture, on l'encourage à finir. Le bouton ne vient que s'il est bloqué depuis 8 secondes.
function Ecran.passer()
	return etat.phase == "travail" and not ouvert and etat.progression >= C.PASSER_DES and (etat.lavages > 0 or os.clock() - (Ecran.avance or 0) > 8)
end
function rafraichir()
	if not etat then return end
	local travail = etat.phase == "travail"
	local libre = travail and not ouvert
	local calme = etat.phase == "libre" or etat.phase == "resultat"
	joueur.CameraMode = if travail then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	-- Hors du lavage, jamais de vue « dans les yeux » : Roblox y bloque la souris au centre, et les menus ne répondent plus
	joueur.CameraMinZoomDistance = if travail then 0.5 elseif os.clock() < (Ecran.recul or 0) then 12 else 4
	local menu = ouvert ~= nil or Ecran.menu(joueur)
	hud.Visible = etat.phase ~= "trajet" and not visite and not guide.tour and not (Ecran.tel and menu) and not Ecran.final.en
	bClients.Visible = calme
	bRentrer.Visible = travail
	bEchelle.Visible = travail
	bPlace.Visible = travail and cabine ~= nil and cabine.arriere
	tEchelle.Text = (if cabine then "Sortir de la voiture" elseif travail and C.Dedans(etat.etape) then (if etat.client.parle and not etat.kit then "Prendre le kit" else "Entrer dans la voiture") elseif etat.echelle then "Ranger l'échelle" else "Sortir l'échelle") .. (if tactile then "" else "  [E]")
	if Ecran.tel then tEchelle.Text = if cabine then "Sortir" elseif travail and C.Dedans(etat.etape) then (if etat.client.parle and not etat.kit then "Le kit" else "Entrer") else "Échelle" end
	bCadeau.Visible = calme and etat.cadeau ~= nil and not (Ecran.tel and etat.phase == "resultat") -- la note prend la place
	joueur:SetAttribute("Note", etat.phase == "resultat")
	joueur:SetAttribute("CadeauJour", etat.cadeau ~= nil) -- le cadeau de présence attend son tour
	if etat.cadeau then tCadeau.Text = (if Ecran.tel then "Cadeau du jour" else "Cadeau du jour " .. etat.jours) .. "\n+" .. nombre(etat.cadeau) .. " $" end
	travailUI.Visible = libre
	viseur.Visible = libre
	bLaver.Visible = libre and tactile and not (etat.client and not etat.client.parle) and not (C.Dedans(etat.etape) and not etat.assis) -- il arrive quand on a parlé au client, et dans la voiture pour l'intérieur
	bSuivant.Visible = Ecran.passer()
	pResultat.Visible = etat.phase == "resultat" and not ouvert and not Ecran.final.en
	if tactile then -- le manche et le bouton de saut de Roblox s'effacent derrière un menu
		game:GetService("GuiService").TouchControlsEnabled = not (menu or pResultat.Visible or Ecran.intro.en or guide.tour)
	end
	fAvant.Visible = pResultat.Visible and not Ecran.tel
	bourse.Visible, fiche.Visible = calme or not Ecran.tel, etat.phase == "libre" or not Ecran.tel
	Ecran.disposer()
	for nom, p in PANNEAUX do
		p[1].Visible = ouvert == nom
	end
	if not libre then appuie = false end

	tArgent.Text = nombre(etat.argent)
	tBourse.Text = nombre(etat.argent) .. " $"
	tNiveau.Text = tostring(etat.niveau)
	local but = C.XpPour(etat.niveau)
	tXp.Text = string.format("%d / %d XP", etat.xp, but)
	animer(barreXp, 0.5, { Size = UDim2.fromScale(math.clamp(etat.xp / but, 0, 1), 1) })
	tNote.Text = if etat.lavages > 0 then string.format("%.1f  •  %d lavage%s", etat.moyenne, etat.lavages, if etat.lavages > 1 then "s" else "") .. (if etat.serie >= 2 and not Ecran.tel then "  •  série " .. etat.serie else "") else "Premier client !"

	if travail then
		local e = C.Etapes[etat.etape]
		chantierUI.tEtape.Text = e.titre .. "  " .. etat.rang .. "/" .. #etat.etapes .. "  •  " .. etat.voiture
		chantierUI.tConsigne.Text = if etat.client and not etat.client.parle and not C.Dedans(etat.etape) then "Ton client t'attend : va lui parler" elseif C.Dedans(etat.etape) and not etat.assis then (if not etat.client.parle then "Le client a les clés : va lui parler" elseif not etat.kit then "Prends le kit intérieur derrière ton camion" else "Entre dans la voiture") else e.consigne
		animer(barre, 0.15, { Size = UDim2.fromScale(etat.progression, 1) })
		chantierUI.tPourcent.Text = math.floor(etat.progression * 100) .. "%"
		local groupe = {} -- les étapes de cette mission, dehors ou dedans
		for _, k in etat.etapes do
			if (k > C.EXTERIEUR) == (etat.etape > C.EXTERIEUR) then table.insert(groupe, k) end
		end
		for i, p in pastilles do
			local k = not Ecran.tel and table.find(groupe, i) or nil -- sur téléphone, pas de photos : le texte suffit
			p.fond.Visible = k ~= nil
			if not k then continue end
			local large = 590 / math.max(3, #groupe)
			p.fond.Position, p.fond.Size = UDim2.fromOffset(20 + (k - 1) * large + (590 - large * #groupe) / 2, 12), UDim2.fromOffset(large - 10, 66)
			p.photo.cadre.Position, p.coche.Position = UDim2.fromOffset(large / 2 - 37, 3), UDim2.fromOffset(large / 2 + 18, 34)
			p.fond.BackgroundColor3 = if i < etat.etape then VERT elseif i == etat.etape then BLEU else CARTE
			p.trait.Transparency = if i == etat.etape then 0 else 1
			p.coche.Visible = i < etat.etape
			p.photo.cadre.ImageTransparency = if i > etat.etape then 0.5 else 0
			local cle = C.Etapes[i].cle
			local niveau = niveauOutil(C.Etapes[i])
			if I.remplir(p.photo, niveau, function(m) O.creer(m, cle, niveau, CFrame.identity) end) then
				I.cadrer(p.photo, 0.5, 0.3)
			end
		end
		montrerOutil(e.cle, niveauOutil(e))
	end

	-- Le client et sa liste
	local cl = etat.client
	fListe.Visible = libre and cl ~= nil
	if travail and cl then
		local car = C.Caracteres[cl.caractere]
		lNom.Text, lCaractere.Text = cl.nom, if cl.parle then car.nom .. (if cl.vip then "  •  VIP" else "") elseif tactile then "Va lui parler !" else "Va lui parler !  [T]"
		local n = 0
		for i, l in lLignes do
			local dem = cl.demandes and cl.demandes[i]
			l.cadre.Visible = dem ~= nil
			if dem then
				n = i
				local fini = dem.ok or dem.rate
				l.nom.Text = dem.court
				l.nom.TextColor3 = if dem.ok then rgb(150, 235, 180) elseif dem.rate then rgb(255, 140, 130) else BLANC
				l.icone.Visible, l.rond.Parent.Visible = fini, not fini
				if fini then I.changer(l.icone, if dem.ok then "coche" else "fermer") end
				l.part.Text = if fini or dem.reste then "" else math.floor(dem.part * 100) .. "%"
				l.barre.Size = UDim2.fromOffset(if fini or dem.reste then 0 else 184 * math.clamp(dem.part, 0, 1), 3)
			end
		end
		lDefi.Text = if cl.defi then "Défi en cours : +" .. C.DEFI * 100 .. " %" else ""
		lDefi.Position = UDim2.fromOffset(12, 60 + n * 46)
		fListe.Size = UDim2.fromOffset(312, 64 + n * 46 + if cl.defi then 26 else 0)
		dNom.Text, dCaractere.Text = cl.nom, car.nom .. (if cl.vip then " VIP" else "")
		dPastille.BackgroundColor3 = C.RGB(car.couleur)
		dBonus.Text = "+" .. math.round(car.bonus * 100) .. " % de paye pour chaque\ndemande respectée"
		bDefi.Text = if cl.defi then "Défi accepté !" else "J'accepte le défi !  (+" .. C.DEFI * 100 .. " %)"
		bDefi.Visible = cl.defi or etat.rang == 1
	end

	-- Place parmi les laveurs du serveur
	local rang, total = 1, 0
	for _, autre in Players:GetPlayers() do
		total += 1
		local stats = autre:FindFirstChild("leaderstats")
		local gagne = stats and stats:FindFirstChild("Earned")
		if autre ~= joueur and gagne and gagne.Value > etat.gagne then rang += 1 end
	end
	I.changer(iRang, if rang == 1 then "medaille_or" elseif rang == 2 then "medaille_argent" elseif rang == 3 then "medaille_bronze" else "stats")
	tRang.Text = (if rang == 1 then "1er" else rang .. "e") .. " sur " .. total .. "  •  " .. nombre(etat.gagne) .. " $ gagnés"

	if ouvert == "clients" and etat.offres then montrerOffres() end
	if ouvert == "boutique" then montrerBoutique() end
	-- Sur téléphone, le conseil s'écrit dans la barre de l'étape, en or : jamais un cadre de plus sur le jeu
	local fusion = Ecran.tel and libre
	guide.maj(etat, ouvert, cabine ~= nil, fusion)
	chantierUI.conseil = fusion and guide.contenu ~= nil
	if chantierUI.conseil then chantierUI.tConsigne.Text = guide.contenu end
	chantierUI.tConsigne.TextColor3 = if chantierUI.conseil then OR else DOUX
	chantierUI.trait.Color, chantierUI.trait.Thickness, chantierUI.trait.Transparency = if chantierUI.conseil then OR else TRAIT, if chantierUI.conseil then 2.5 else 1.5, if chantierUI.conseil then 0 else 0.4
	joueur:SetAttribute("Dialogue", ouvert == "dialogue") -- le client attend la fin du dialogue pour rentrer (Vie.client)
	joueur:SetAttribute("Panneau", if not calme or visite or guide.tour or Ecran.final.en or Ecran.intro.en then "cache" else ouvert or "") -- pour l'écran « Bonus »
end
for _, nom in { "Bonus", "Album" } do
	joueur:GetAttributeChangedSignal(nom):Connect(function()
		if Ecran.menu(joueur) and ouvert then montrer(nil) elseif etat then rafraichir() end
	end)
end

function montrer(nom)
	if Ecran.intro.en or guide.tour or etat and etat.phase == "trajet" then nom = nil end
	if nom == "clients" and etat and etat.phase == "travail" then nom = nil end
	ouvert = if ouvert == nom then nil else nom
	if ouvert then
		local s = PANNEAUX[ouvert][2]
		if tactile then PANNEAUX[ouvert][1].CanvasPosition = Vector2.zero end
		s.Scale = 0.85
		animer(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	rafraichir()
end

---------------------------------------------------------------
-- CE QUI CHANGE : sons, animations, annonces
---------------------------------------------------------------
local function voitureActuelle()
	local chantier = workspace:WaitForChild("Chantiers"):FindFirstChild(tostring(joueur.UserId))
	local lavable = chantier and chantier:FindFirstChild("Lavable")
	return lavable, lavable and lavable:FindFirstChild("Vehicule")
end

-- Les voitures sont dessinées ici : boue, mousse, eau. Celle du joueur toujours, celles des voisins seulement de près.
local rendus = {}
local oublier, trierVoitures
do
local PRES = if tactile then 180 else 230
local function dessiner(lavable, amoi)
	local v = L.rendu(lavable, lavable:GetAttribute("style"), lavable:GetAttribute("sol"), lavable:GetAttribute("salete"), C.RGB(C.CouleurMousse[lavable:GetAttribute("mousse")]), lavable:GetAttribute("zones"), if not amoi or Ecran.leger then 0 else 2)
	v.arc = lavable:GetAttribute("mousse") == C.TEINTE_ARC
	rendus[lavable] = v
	local function lire(nom)
		local valeur, t = lavable:GetAttribute(nom), os.clock()
		if nom == "roues" then
			v:recevoirRoues(valeur, t)
		elseif nom == "mousse" then
			v.couleur, v.arc = C.RGB(C.CouleurMousse[valeur]), valeur == C.TEINTE_ARC
		elseif string.sub(nom, 1, 1) == "e" then
			v:recevoir(tonumber(string.sub(nom, 2)), valeur, t)
		end
	end
	v.ecoute = lavable.AttributeChanged:Connect(lire)
	for nom in lavable:GetAttributes() do lire(nom) end
end
function oublier(lavable, v)
	rendus[lavable] = nil
	v.ecoute:Disconnect()
	v:effacer()
end
local dernierTri = -10
function trierVoitures(t) -- deux fois par seconde
	if t - dernierTri < 0.5 then return end
	dernierTri = t
	local dossier = workspace:FindFirstChild("Chantiers")
	for _, d in if dossier then dossier:GetChildren() else {} do
		local lavable = d:FindFirstChild("Lavable")
		local sol = lavable and lavable:GetAttribute("quartier") and lavable:GetAttribute("sol") -- « quartier » est écrit en dernier
		if sol then
			local amoi = d.Name == tostring(joueur.UserId)
			local loin = (sol.Position - camera.CFrame.Position).Magnitude
			if not rendus[lavable] and (amoi or loin < PRES) then
				dessiner(lavable, amoi)
			elseif rendus[lavable] and not amoi and loin > PRES + 30 then
				oublier(lavable, rendus[lavable])
			end
		end
	end
end
end

-- Objets à prendre dans le camion : on les vise, ils s'illuminent, on clique
local survol, tSurvol = nil, texte(gui, 0, 0, 640, 60, "", 23)
tSurvol.AnchorPoint, tSurvol.Position = CENTRE, UDim2.fromScale(0.5, 0.62)
contour(tSurvol, FOND, 3, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
local lueur = Instance.new("Highlight")
lueur.FillColor, lueur.FillTransparency, lueur.OutlineColor, lueur.Enabled = CYAN, 0.75, BLANC, false
lueur.Parent = gui
local function viser(objet)
	survol = objet
	lueur.Enabled, lueur.Adornee = objet ~= nil, objet
	if not objet then
		tSurvol.Text = ""
		return
	end
	local action = if objet:GetAttribute("choisi") then "déjà en place" elseif not objet:GetAttribute("ouvert") then "pas encore débloqué : clique pour voir le prix" else "clique pour prendre"
	if objet:GetAttribute("cle") == "boutique" then action = "clique pour ouvrir" end
	tSurvol.Text = objet:GetAttribute("nom") .. "  •  " .. objet:GetAttribute("detail") .. "\n" .. action
end
local function ecouterObjet(clic)
	if not clic:IsA("ClickDetector") then return end
	task.defer(function() -- le temps que le camion porte le nom de son propriétaire
		local objet = clic.Parent
		if not objet or not clic:FindFirstAncestor("Camion" .. joueur.UserId) then return end
		clic.MouseHoverEnter:Connect(function() viser(objet) end)
		clic.MouseHoverLeave:Connect(function() if survol == objet then viser(nil) end end)
		clic.MouseClick:Connect(function()
			local cle = objet:GetAttribute("cle")
			appuie = false
			if cle == "boutique" or not objet:GetAttribute("ouvert") then
				choisi = if cle == "buse" then "jet" elseif cle == "peinture" then "camion" else "mousse"
				if ouvert ~= "boutique" then montrer("boutique") end
			elseif cle ~= "kit" and not objet:GetAttribute("choisi") then
				son("etape", 0.45, 1.3)
				annoncer(objet:GetAttribute("nom") .. " !", CYAN, 0.9)
			end
		end)
	end)
end
task.spawn(function()
	local dossier = workspace:WaitForChild("Bases")
	dossier.DescendantAdded:Connect(ecouterObjet)
	for _, d in dossier:GetDescendants() do ecouterObjet(d) end
end)

-- Fin d'étape : un éclat parcourt la carrosserie
local eclair = Instance.new("Highlight")
eclair.FillColor, eclair.FillTransparency, eclair.OutlineTransparency, eclair.Enabled = BLANC, 1, 1, false
eclair.Parent = gui
local function briller()
	local _, vehicule = voitureActuelle()
	if not vehicule then return end
	eclair.Adornee, eclair.Enabled, eclair.FillTransparency = vehicule, true, 0.35
	animer(eclair, 0.7, { FillTransparency = 1 })
	task.delay(0.75, function() eclair.Enabled = false end)
end

local function finDeVoiture(r)
	eResultat.Scale = 0.85
	animer(eResultat, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	local av = r.avant
	photographier(photoAvant, C.Quartiers[av.quartier], C.Quartiers[av.quartier].voitures[av.modele], if C.Missions[av.mission].depart == 0 then av.salete else 0, r.rare)
	bilan.rReaction.Text = "« " .. r.reaction .. " »\n" .. r.client
	bilan.rLignes[1].Text = math.floor(r.proprete * 100) .. " %"
	bilan.rLignes[2].Text = nombre(r.paye) .. " $" .. (if r.formule > 1 then "  (x" .. C.Formules[r.formule].paye .. ")" else "")
	bilan.rLignes[3].Text = "+" .. nombre(r.pourboire) .. " $"
	local demande = r.bonus + r.defi
	bilan.rLignes[4].Text = if not r.parle then "pas parlé !" else (if demande < 0 then "" else "+") .. nombre(demande) .. " $"
	bilan.rLignes[4].TextColor3 = if demande < 0 then rgb(255, 110, 100) elseif r.parle then OR else DOUX
	bilan.rLignes[5].Text = if r.serie >= 2 then r.serie .. " x 5 étoiles  +" .. nombre(r.bonusSerie) .. " $" elseif r.serie == 1 then "1 x 5 étoiles" else "à refaire !"
	bilan.rLignes[5].TextSize = 17
	bilan.rLignes[6].Text = "+" .. r.xp .. " XP"
	for i, l in bilan.rInspection do
		local dem = r.inspection[i]
		l.cadre.Visible = dem ~= nil
		if dem then
			I.changer(l.icone, if dem.ok then "coche" else "fermer")
			l.nom.Text, l.nom.TextColor3 = dem.court, if dem.ok then rgb(150, 235, 180) else rgb(255, 140, 130)
		end
	end
	bilan.rNouveau.Text = if r.quartier then "Nouveau quartier : " .. r.quartier .. " !\nPrime de niveau : +" .. nombre(r.prime) .. " $"
		elseif r.niveau then "Prime de niveau : +" .. nombre(r.prime) .. " $" else ""
	local plus = {}
	if r.bonusAmis > 0 then table.insert(plus, "Amis : +" .. nombre(r.bonusAmis) .. " $") end
	if r.bonusPass > 0 then table.insert(plus, "Argent x2 : +" .. nombre(r.bonusPass) .. " $") end
	if #plus > 0 then bilan.rNouveau.Text ..= (if bilan.rNouveau.Text == "" then "" else "\n") .. table.concat(plus, "  •  ") end
	bilan.rNouveau.TextSize = if #plus > 0 and r.quartier then 16 else 19
	for _, e in etoilesUI do
		e.image.ImageColor3 = rgb(58, 64, 82)
	end
	task.spawn(function()
		task.wait(0.35)
		for i = 1, r.etoiles do
			if etat.phase ~= "resultat" then return end
			etoilesUI[i].image.ImageColor3 = BLANC
			etoilesUI[i].echelle.Scale = 1.9
			animer(etoilesUI[i].echelle, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			son("ding", 0.5, 0.8 + i * 0.12)
			task.wait(0.24)
		end
		son("argent", 0.6)
		if r.etoiles >= 4 then son("bravo", 0.35) end
		if r.niveau then
			task.wait(0.4)
			annoncer("NIVEAU " .. r.niveau .. " !", CYAN, 1.8)
			son("etape", 0.7)
		end
	end)
	-- Étincelles sur toute la carrosserie
	local _, vehicule = voitureActuelle()
	local peinture = vehicule and vehicule:FindFirstChild("peinture")
	if peinture and r.etoiles >= 4 then
		local e = emetteur(peinture, {
			Texture = ETINCELLE, Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(0, 0.5), Rate = 22, LightEmission = 1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 1.3), NumberSequenceKeypoint.new(1, 0) }),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		})
		e.Enabled = true
	end
end

-- Le client a quelque chose à dire : « ! » au-dessus de sa tête tant qu'on ne lui a pas parlé
local alerte = Instance.new("BillboardGui")
alerte.Name = "Alerte"
alerte.Size, alerte.StudsOffsetWorldSpace = UDim2.fromOffset(60, 60), Vector3.new(0, 5, 0)
alerte.AlwaysOnTop, alerte.Enabled = true, false
alerte.ResetOnSpawn = false
alerte.Parent = joueur.PlayerGui
local rondAlerte = cadre(alerte, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(46, 46), OR, "rond")
contour(rondAlerte, BLANC, 3)
texte(rondAlerte, 0, 0, 46, 46, "!", 34, FOND)
local function teteDuClient()
	local chantier = workspace.Chantiers:FindFirstChild(tostring(joueur.UserId))
	local bulle = chantier and chantier:FindFirstChild("Bulle", true)
	return bulle and bulle.Parent
end
local recuA = 0 -- heure du dernier message du serveur, pour faire avancer le chrono
local dialogueA = 0 -- la touche T ouvre et ferme : un seul des deux par appui
local function parlerAuClient()
	if not etat or etat.phase ~= "travail" or ouvert or os.clock() - dialogueA < 0.3 then return end
	dialogueA = os.clock()
	local lui, perso = teteDuClient(), joueur.Character
	if lui and perso and not etat.client.parle and (lui.Position - perso:GetPivot().Position).Magnitude > 38 then
		annoncer("Approche-toi de ton client", OR, 1.4)
		return
	end
	evAction:FireServer("parler")
	ouvert = "dialogue"
	local tete = teteDuClient()
	local invite = tete and tete:FindFirstChild("Parler")
	if invite then -- plus d'invite « Parler » tant que le dialogue est ouvert : T sert alors à le fermer
		invite.Enabled = false
		task.spawn(function()
			while ouvert == "dialogue" do task.wait(0.1) end
			task.wait(0.3)
			if invite.Parent and etat.phase == "travail" then invite.Enabled = true end
		end)
	end
	eDialogue.Scale = 0.85
	animer(eDialogue, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	son("ding", 0.35, 1.2)
	dire(if etat.client.demandes then souhaits("phrase", "Je vous rappelle ce que je veux :") else etat.client.salut)
	rafraichir()
end

-- MONTER DANS LA VOITURE : la carrosserie s'efface (sur cet écran seulement), l'habitacle apparaît à sa place
local entrer, sortir
do
local cache = {}
local function regarder(point)
	task.defer(function() camera.CFrame = CFrame.lookAt(cabine and cabine.siege.Position or camera.CFrame.Position, point) end)
end
local function fondu(duree)
	noir.BackgroundTransparency = 0
	animer(noir, duree, { BackgroundTransparency = 1 })
end
function entrer()
	local lavable = voitureActuelle()
	if not lavable then return end
	for _, p in lavable:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
			table.insert(cache, p)
		end
	end
	local peinture = lavable:FindFirstChild("peinture", true)
	cabine = N.creer(workspace, lavable:GetAttribute("style"), lavable:GetAttribute("sol"), lavable:GetAttribute("quartier"), if peinture then peinture.Color else GRIS, lavable:GetAttribute("salete"))
	cabine.lavable, cabine.liens = lavable, {}
	local moi = cabine
	local function lire(nom)
		local k = string.match(nom, "^i(%d+)$")
		if k and cabine == moi then moi:recevoir(tonumber(k), lavable:GetAttribute(nom), os.clock()) end
	end
	table.insert(cabine.liens, lavable.AttributeChanged:Connect(lire))
	for nom in lavable:GetAttributes() do lire(nom) end
	son("portiere", 0.7)
	fondu(0.8)
	SoundService.AmbientReverb = Enum.ReverbType.CarpettedHallway
	camera.FieldOfView = 80
	camera.CameraSubject = cabine.siege
	regarder(cabine:place(false))
end
function sortir()
	for _, lien in cabine.liens do lien:Disconnect() end
	cabine:detruire()
	cabine = nil
	for _, p in cache do p.LocalTransparencyModifier = 0 end
	cache = {}
	son("portiere", 0.6, 1.05)
	SoundService.AmbientReverb = Enum.ReverbType.NoReverb
	camera.FieldOfView = 70
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if humain then camera.CameraSubject = humain end
end
function changerPlace()
	if not cabine.arriere then return end
	son("shampoing", 0.3, 0.8) -- on glisse sur le siège
	fondu(0.35)
	regarder(cabine:place(not cabine.derriere))
	rafraichir()
end
end

-- La touche E devant la voiture : les clés, puis le kit, puis la portière
function entrerOuSortir()
	local perso = joueur.Character
	if cabine then return evAction:FireServer("entrer") end
	if not (perso and etat.phase == "travail" and not ouvert) then return end
	local ici = perso:GetPivot().Position
	local function pres(objet, distance)
		return objet and (objet:GetPivot().Position - ici).Magnitude < distance
	end
	local lavable, vehicule = voitureActuelle()
	if not etat.client.parle then
		annoncer("Parle d'abord au client : il a les clés !", OR, 1.4)
	elseif not etat.kit then
		local camion = workspace.Bases:FindFirstChild("Camion" .. joueur.UserId)
		if pres(camion and camion:FindFirstChild("Kit"), 13) then evAction:FireServer("kit") else annoncer("Le kit est derrière ton camion", OR, 1.4) end
	elseif pres(vehicule, 18) then
		evAction:FireServer("entrer")
	else
		annoncer("Approche-toi de la voiture", OR, 1.4)
	end
end

local dernierTic = 0
-- La visite du garage, juste après l'histoire : l'atelier, le camion, la maison, la prochaine voiture
function Ecran.visiterGarage()
	if not etat or etat.phase ~= "libre" or Ecran.intro.en or Ecran.menu(joueur) then return end
	ouvert = nil
	guide.commencerTour(function()
		camera.CameraType = Enum.CameraType.Custom
		local perso = joueur.Character
		if perso and etat.phase == "libre" and not Ecran.intro.en then
			local ici = perso:GetPivot()
			camera.CFrame = CFrame.lookAt((ici * CFrame.new(0, 5, 14)).Position, ici.Position)
		end
		rafraichir()
	end)
	rafraichir()
end
-- L'histoire du début : à la toute première partie, ou quand on la redemande dans Album > Options
function Ecran.histoire()
	if not etat or etat.phase ~= "libre" or Ecran.intro.en then return end
	guide.finirTour()
	ouvert = nil
	Ecran.intro.jouer(son, function()
		camera.CameraType = Enum.CameraType.Custom
		noir.BackgroundTransparency = 0
		animer(noir, 0.8, { BackgroundTransparency = 1 })
		joueur:SetAttribute("HistoireVue", true) -- Progres.client le fait enregistrer
		rafraichir()
		local perso = joueur.Character
		if perso then
			local ici = perso:GetPivot()
			camera.CFrame = CFrame.lookAt((ici * CFrame.new(0, 5, 14)).Position, ici.Position)
		end
	end)
	rafraichir()
end
evEtat.OnClientEvent:Connect(function(nouveau)
	avant, etat = etat, nouveau
	if not avant or etat.etape ~= avant.etape or etat.progression ~= avant.progression then Ecran.avance = os.clock() end
	detail.finir()
	recuA = os.clock()
	local phaseAvant = avant and avant.phase
	if etat.phase == "travail" and etat.assis and C.Dedans(etat.etape) then
		if not cabine then entrer() end
	elseif cabine then
		sortir()
	end
	if etat.phase ~= "travail" and ouvert == "dialogue" then ouvert = nil end
	local cl, clAvant = etat.client, avant and avant.client
	alerte.Enabled = etat.phase == "travail" and cl ~= nil and not cl.parle
	if etat.phase == "travail" and phaseAvant ~= "travail" then
		local tete = teteDuClient()
		alerte.Adornee = tete
		if tete and not cabine then -- on arrive en regardant le client
			task.defer(function() camera.CFrame = CFrame.lookAt(camera.CFrame.Position, tete.Position) end)
		end
	end
	if etat.phase == "travail" and cl and cl.demandes and clAvant then
		if not clAvant.demandes then
			dire(souhaits("phrase", cl.salut))
		else
			for i, dem in cl.demandes do
				local vieux = clAvant.demandes[i]
				if vieux and dem.ok and not vieux.ok then
					annoncer(dem.court .. " !", VERT, 1.1)
					son("ding", 0.5, 1.3)
				elseif vieux and dem.rate and not vieux.rate then
					annoncer("Raté : " .. dem.court, rgb(255, 110, 100), 1.4)
					son("passage", 0.4, 0.6)
				end
			end
		end
		if cl.defi and not clAvant.defi then son("argent", 0.5, 1.2) end
	end
	if avant and etat.kit and not avant.kit and phaseAvant == "travail" then
		annoncer("Kit intérieur !", CYAN, 0.9)
		son("seau", 0.5)
	end
	if avant and avant.cadeau and not etat.cadeau then
		annoncer("+" .. nombre(avant.cadeau) .. " $ !", OR, 1.6)
		son("argent", 0.6)
		son("bravo", 0.3)
	end
	if etat.phase == "trajet" and phaseAvant ~= "trajet" then
		ouvert = nil
		tTrajet.Text = "En route...\n" .. etat.destination
		noir.BackgroundTransparency = 0
		animer(tTrajet, 0.4, { TextTransparency = 0 })
		-- La scène du camion ; si elle ne peut pas se faire, l'écran reste noir comme avant
		local ok, erreur = pcall(Ecran.trajet.jouer, { camion = workspace.Bases:FindFirstChild("Camion" .. joueur.UserId), portes = etat.destination ~= "Ma base", lieu = etat.destination, son = son })
		if ok then animer(noir, 0.3, { BackgroundTransparency = 1 }) else warn("Trajet simple : " .. tostring(erreur)) end
	elseif etat.phase ~= "trajet" and phaseAvant == "trajet" then
		Ecran.trajet.arreter()
		camera.CameraType = Enum.CameraType.Custom
		noir.BackgroundTransparency = 0
		animer(noir, 0.6, { BackgroundTransparency = 1 })
		tTrajet.Text = "" -- le texte et son contour disparaissent ensemble
	end
	if etat.phase == "travail" and phaseAvant == "travail" then
		if etat.etape ~= avant.etape then
			annoncer(C.Etapes[avant.etape].titre .. " : TERMINÉ", VERT, 0.9)
			son("etape", 0.5)
			if C.Etapes[etat.etape] and C.Etapes[etat.etape].cle == "gant" then son("seau", 0.5) end
			if not cabine then briller() end
		elseif etat.progression > avant.progression and os.clock() - dernierTic > 0.09 then
			dernierTic = os.clock() -- petit « pop » qui monte avec la progression
			son("bulle", 0.35, 0.9 + etat.progression * 0.9)
		end
	end
	if avant and etat.argent < avant.argent then
		son("argent", 0.5)
	end
	if etat.phase == "trajet" then visite = nil end
	local agrandi = avant and (if etat.niveaux.garage > avant.niveaux.garage then "garage" elseif etat.niveaux.maison > avant.niveaux.maison then "maison" else nil)
	if agrandi then
		Ecran.agrandi = agrandi
		annoncer(C.Article(agrandi).niveaux[etat.niveaux[agrandi]] .. " !", OR, 3)
		son("bravo", 0.4)
		if etat.lieu == "base" and etat.phase == "libre" then
			ouvert, visite = nil, os.clock()
			local base = workspace.Bases:FindFirstChild("Base" .. joueur.UserId)
			local vue = base and base:FindFirstChild("Vue")
			if vue then -- nuage de poussière du chantier
				local poussiere = emetteur(vue, {
					Texture = FUMEE, Color = ColorSequence.new(rgb(226, 210, 182)), Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(2, 7), Rate = 260,
					Size = NumberSequence.new(7, 16), Transparency = NumberSequence.new(0.25, 1), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box,
				})
				poussiere.Enabled = true
				task.delay(0.8, function() poussiere.Enabled = false end)
			end
		end
	end
	if etat.lieu == "base" and etat.phase == "libre" and (not avant or phaseAvant == "trajet") then
		-- On arrive chez soi en voyant le garage, le camion et la maison
		Ecran.recul = os.clock() + 1 -- on ressort de la vue « dans les yeux », puis le zoom redevient libre
		task.delay(1.1, rafraichir)
		task.delay(if avant then 0 else 0.6, function()
			local perso = joueur.Character
			if perso and etat.phase == "libre" and camera.CameraType == Enum.CameraType.Custom then
				local ici = perso:GetPivot()
				camera.CFrame = CFrame.lookAt((ici * CFrame.new(0, 5, 14)).Position, ici.Position)
			end
		end)
	end
	if not avant and etat.lavages == 0 and etat.phase == "libre" then
		-- Tout nouveau joueur : on l'emmène laver sa première voiture, sans passer par un menu (sauf s'il en a déjà ouvert un)
		local premiere = etat.sauvegarde ~= "lecture" and not (etat.progres and etat.progres.options and etat.progres.options.vu)
		if premiere then Ecran.histoire() end
		task.spawn(function()
			local revue -- s'il revoit l'histoire pendant l'attente, l'attente recommence
			while Ecran.intro.en do task.wait(0.25) end
			if premiere then Ecran.visiterGarage() end
			repeat
				while Ecran.intro.en or guide.tour do task.wait(0.5) end
				revue = false
				for _ = 1, if premiere then 16 else 6 do
					task.wait(0.5)
					if Ecran.intro.en then revue = true break end
				end
			until not revue -- après l'histoire et la visite, on lui laisse le temps de toucher « Clients » lui-même
			if etat.phase ~= "libre" or etat.lavages > 0 or ouvert or Ecran.menu(joueur) then return end
			annoncer("Ta première voiture t'attend !", OR, 2)
			task.wait(2)
			if etat.phase == "libre" and etat.lavages == 0 and not ouvert and not Ecran.menu(joueur) then evAction:FireServer("accepter", 1) end
		end)
	end
	if etat.phase == "resultat" and phaseAvant ~= "resultat" then
		-- Le final : avant / après, puis la note
		local lavable, vehicule = voitureActuelle()
		local r = etat.resultat
		if vehicule then
			local v = C.Quartiers[r.avant.quartier].voitures[r.avant.modele]
			Ecran.final.jouer({
				vehicule = vehicule, style = v.style, sol = lavable:GetAttribute("sol"), couleur = C.RGB((C.RARE[r.rare] or v).couleur), son = son,
				salete = if C.Missions[r.avant.mission].depart == 0 and r.etoiles >= 3 then r.avant.salete else 0,
			}, function()
				if etat.resultat ~= r then return end
				briller()
				finDeVoiture(r)
				rafraichir()
			end)
			rafraichir() -- pendant le final, tous les boutons disparaissent
		else
			finDeVoiture(r)
		end
	elseif etat.phase ~= "resultat" then
		Ecran.final.arreter()
	end
	rafraichir()
end)

ProximityPromptService.PromptTriggered:Connect(function(invite)
	if invite.Name == "Parler" then
		if invite.Parent == teteDuClient() then parlerAuClient() end
	elseif invite.Name == "Clients" then
		montrer("clients")
	elseif invite.Name == "Boutique" or invite.Name == "Maison" or invite.Name == "Garage" or invite.Name == "Camion" then
		choisi = if invite.Name == "Maison" then "maison" elseif invite.Name == "Garage" then "garage" elseif invite.Name == "Camion" then "camion" else "mousse"
		montrer("boutique")
	end
end)

---------------------------------------------------------------
-- TOUCHES
---------------------------------------------------------------
UserInputService.InputBegan:Connect(function(i, dejaUtilise)
	local k = i.KeyCode
	-- Avant le test : l'invite « Parler » se sert aussi de T, Roblox croit donc la touche déjà prise
	if ouvert == "dialogue" and (k == Enum.KeyCode.T or k == Enum.KeyCode.DPadUp) and not UserInputService:GetFocusedTextBox() then
		if os.clock() - dialogueA > 0.3 then
			dialogueA = os.clock()
			montrer(nil)
		end
		return
	end
	if dejaUtilise then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		appuie = true
	elseif k == Enum.KeyCode.B or k == Enum.KeyCode.ButtonY then
		montrer("boutique")
	elseif k == Enum.KeyCode.T or k == Enum.KeyCode.DPadUp then
		montrer("clients")
	elseif (k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonX) and etat and etat.phase == "travail" then
		echelleIci()
	elseif (k == Enum.KeyCode.C or k == Enum.KeyCode.ButtonB) and cabine then
		changerPlace()
	elseif k == Enum.KeyCode.R and etat and etat.phase == "travail" then
		evAction:FireServer("rentrer")
	elseif k == Enum.KeyCode.G and RunService:IsStudio() then
		evAction:FireServer("test") -- +100 000 $ pour tester, seulement dans Studio
	elseif k == Enum.KeyCode.F or k == Enum.KeyCode.DPadRight then
		if etat and etat.phase == "travail" then
			evAction:FireServer("suivant")
		end
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonR2 then
		appuie = false
	end
end)

---------------------------------------------------------------
-- À CHAQUE IMAGE
---------------------------------------------------------------
-- (rangé dans une table : Luau accepte au plus 200 variables par script)
local geste = { dernierReste = 0, dernierEnvoi = 0, dernierFrottement = 0, debutTour = nil, recul = 0, contact = nil, melange = 0, poids = CFrame.identity, tourTete = 0, prochainFlocon = 0, sorti = 0, rappel = 0 }
local GRAVITE = Vector3.new(0, -34, 0)

-- Le tuyau part de la lance, traîne par terre et rejoint le camion
local function poserTuyau(visible, depart)
	local camion = visible and workspace.Bases:FindFirstChild("Camion" .. joueur.UserId)
	local vehicule = camion and camion:FindFirstChild("Vehicule")
	if not vehicule then
		for _, p in tuyau do p.Transparency = 1 end
		return
	end
	local fin = (vehicule:GetPivot() * CFrame.new(2.2, 2.4, -9.6)).Position
	local solY = vehicule:GetPivot().Position.Y + 0.1
	local milieu = depart:Lerp(fin, 0.4)
	milieu = Vector3.new(milieu.X, solY - 5, milieu.Z)
	local avantPoint = depart
	for i, p in tuyau do
		local a = i / #tuyau
		local point = depart:Lerp(milieu, a):Lerp(milieu:Lerp(fin, a), a)
		local ondule = math.sin(a * 9) * 0.8 * a * (1 - a) * 4
		point = Vector3.new(point.X + ondule, math.max(solY, point.Y), point.Z + ondule)
		tendre(p, avantPoint, point, 0.17, 0)
		avantPoint = point
	end
end

-- Flocons de mousse : vraie trajectoire en cloche, de la buse au point visé
local function lancerFlocon(depart, arrivee, couleur)
	for _, f in flocons do
		if f.vie <= 0 then
			local duree = math.max(0.12, (arrivee - depart).Magnitude / 38)
			f.vie, f.duree, f.pos = duree, duree, depart
			f.vitesse = (arrivee - depart) / duree - GRAVITE * duree / 2
			f.taille = 0.12 + math.random() * 0.24
			f.part.Color = couleur:Lerp(BLANC, 0.6 + math.random() * 0.3)
			return
		end
	end
end
-- Un panneau est ouvert : la souris est libre (réglé tout à la fin de l'image, après la caméra de Roblox)
RunService:BindToRenderStep("SourisLibre", Enum.RenderPriority.Last.Value + 1, function()
	if (ouvert or pResultat.Visible or Ecran.menu(joueur)) and not tactile and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local attente = etat ~= nil and etat.phase == "travail" and C.Dedans(etat.etape) and not cabine -- dehors, avant de monter dans la voiture
	local muet = etat ~= nil and etat.phase == "travail" and etat.client ~= nil and not etat.client.parle -- pas encore parlé au client : rien dans les mains
	local travail = etat ~= nil and etat.phase == "travail" and not ouvert and not muet and not (attente and not etat.kit)
	geste.sorti = if travail then math.min(1, geste.sorti + dt * 3) else 0 -- l'outil monte dans la main
	if muet and appuie and not survol and t - geste.rappel > 2.5 then
		geste.rappel = t
		annoncer("Parle d'abord à ton client !", OR, 1.4)
	end
	guide.montrer(attente and etat.client.parle and not ouvert, etat and etat.kit, t, etat, ouvert)
	if survol and not survol:IsDescendantOf(workspace) then viser(nil) end -- le camion vient d'être refait
	local actif = travail and appuie and not survol and not attente

	-- Fin du lavage : la caméra tourne autour de la voiture propre
	if Ecran.intro.en then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = Ecran.intro.image(dt) or camera.CFrame
	elseif guide.tour then
		if etat.phase ~= "libre" or ouvert then guide.finirTour() else
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = guide.vue(dt) or camera.CFrame
		end
	elseif Ecran.trajet.en then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = Ecran.trajet.image(dt)
	elseif etat and etat.phase == "resultat" then
		local _, vehicule = voitureActuelle()
		local vue = Ecran.final.image(dt)
		if vue then
			camera.CameraType, geste.debutTour = Enum.CameraType.Scriptable, t
			camera.CFrame = vue
		elseif vehicule then
			geste.debutTour = geste.debutTour or t
			local a = 0.7 + (t - geste.debutTour) * 0.35
			local centre = vehicule:GetPivot().Position + Vector3.new(0, 2, 0)
			camera.CameraType = Enum.CameraType.Scriptable
			local oeil = centre + Vector3.new(math.sin(a) * 17, 5 + math.sin(a * 0.7) * 1.5, math.cos(a) * 17)
			local vue = CFrame.lookAt(oeil, centre)
			camera.CFrame = vue * CFrame.new(3.4, 0, 0) -- la voiture à gauche, la note à droite
		end
	elseif visite then
		-- La caméra fait le tour de la nouvelle maison, ou du nouveau garage
		geste.debutTour = geste.debutTour or t
		local base = workspace.Bases:FindFirstChild("Base" .. joueur.UserId)
		local vue = base and base:FindFirstChild("Vue")
		local a = (t - visite) / 7
		if vue then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = if Ecran.agrandi == "garage" -- l'entrée de près, puis on recule et on monte jusqu'au toit
				then CFrame.lookAt(vue.Position + Vector3.new(10 + a * 8, 1 + a * a * 26, 32 + a * 30), vue.Position + Vector3.new(24, 1 + a * 9, -6))
				else CFrame.lookAt(vue.Position + Vector3.new(-52 + a * 74, 9 + a * 12, 78), vue.Position + Vector3.new(-6, 5, 0))
		end
		if a >= 1 then
			visite = nil
			rafraichir()
		end
	elseif geste.debutTour then
		geste.debutTour = nil
		camera.CameraType = Enum.CameraType.Custom
	end

	-- L'article choisi tourne doucement sur lui-même
	if ouvert == "boutique" and detail.photo.contenu then
		if choisi == "maison" or choisi == "garage" then
			I.cadrer(detail.photo, math.sin(t * 0.4) * 0.6, 0.2, 0.9)
		else
			I.cadrer(detail.photo, (if choisi == "camion" then 2.5 else 0.45) + t * 0.5, 0.3)
		end
	end

	-- Viser la voiture au centre de l'écran
	local touche, etape = nil, if travail then C.Etapes[etat.etape] else nil
	local lavable = nil
	if travail then lavable = voitureActuelle() end
	local dedans = etape ~= nil and cabine ~= nil and C.Dedans(etat.etape)
	if cabine and camera.CameraSubject ~= cabine.siege then camera.CameraSubject = cabine.siege end -- après une réapparition
	if lavable and not attente then
		local filtre = RaycastParams.new()
		filtre.FilterType = Enum.RaycastFilterType.Include
		filtre.FilterDescendantsInstances = { if dedans then cabine.modele else lavable }
		touche = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * etape.portee, filtre)
		local teinte = if touche then CYAN else BLANC
		traitViseur.Color, point.BackgroundColor3 = teinte, teinte
	end
	viseur.Visible = (travail or attente and not muet) and not ouvert and not survol
	local lave = actif and touche ~= nil
	local rendu = lavable and rendus[lavable]
	local regard, haut = camera.CFrame.LookVector, camera.CFrame.UpVector
	local axe = Vector3.yAxis -- sens de l'éventail, posé à plat sur la carrosserie
	if touche then
		local normale = touche.Normal
		impact.CFrame = CFrame.lookAt(touche.Position, touche.Position + normale)
		local a = haut - normale * haut:Dot(normale)
		if a.Magnitude > 0.05 then axe = a.Unit end
	end

	-- LA MAIN. Au repos elle suit la caméra ; en frottant elle se pose vraiment sur la carrosserie.
	geste.recul += ((if actif then 1 else 0) - geste.recul) * math.min(1, dt * 12)
	local bouge = CFrame.new(math.sin(t * 1.6) * 0.015, math.sin(t * 2.3) * 0.02, 0)
	if buse then -- la lance pousse vers l'arrière et vibre
		bouge *= CFrame.new(math.random() * 0.014 * geste.recul, math.random() * 0.014 * geste.recul, 0.16 * geste.recul) * CFrame.Angles(0.03 * geste.recul, 0, 0)
	end
	-- L'outil a du poids : il arrive un peu en retard quand on tourne la tête
	local orientation = camera.CFrame.Rotation
	geste.poids = geste.poids:Lerp(orientation, 1 - math.exp(-16 * dt))
	local base = CFrame.new(camera.CFrame.Position) * orientation:Lerp(geste.poids, 0.6) * CFrame.new(0.95, -0.8 - 1.6 * (1 - geste.sorti) ^ 2, -1.75) * CFrame.Angles(math.rad(4), math.rad(9), 0) * bouge
	local pose = lave and buse == nil
	if pose then
		local n = touche.Normal
		local cible
		if etape.cle == "brosse" then
			local vers = touche.Position + n * 1.35 + axe * math.sin(t * C.COUPS * math.pi) * 0.42 -- va-et-vient franc, un bruit par coup
			cible = CFrame.lookAt(vers, vers - n)
		elseif etape.cle == "aspirateur" then -- le suceur va et vient sur la surface
			local cote = n:Cross(regard)
			cote = if cote.Magnitude > 0.1 then cote.Unit else axe
			local vers = touche.Position + n * 1.4 + cote * math.sin(t * 6) * 0.18
			cible = CFrame.lookAt(vers, vers - n, if math.abs(n.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis)
		else
			local avantMain = regard - n * regard:Dot(n)
			avantMain = if avantMain.Magnitude > 0.15 then avantMain.Unit else axe
			local droite = avantMain:Cross(n).Unit
			-- le gant tourne en ronds, la serviette glisse en grands traits droits
			local decale = if etape.cle == "gant" or etape.cle == "shampoing" or etape.cle == "lustrage" then droite * math.cos(t * 11) * 0.5 + avantMain * math.sin(t * 11) * 0.42 else droite * math.sin(t * 5.5) * 1.1
			cible = CFrame.fromMatrix(touche.Position + n * 0.3 + decale, droite, n)
		end
		geste.contact = if geste.contact and geste.melange > 0.05 then geste.contact:Lerp(cible, 1 - math.exp(-22 * dt)) else cible
	end
	geste.melange += ((if pose then 1 else 0) - geste.melange) * (1 - math.exp(-14 * dt))
	if geste.contact and geste.melange > 0.01 then base = base:Lerp(geste.contact, geste.melange) end
	geste.tourTete += if lave then dt * 16 else 0
	local avecPerche = travail and not dedans and not attente and buse == nil
	local poignet = base
	if avecPerche then -- la main reste devant soi et serre la perche, l'outil part au bout
		local tenue = camera.CFrame * CFrame.new(0.95, -1.05 - 1.6 * (1 - geste.sorti) ^ 2, -1.7) * bouge
		local vers = base.Position + base.UpVector * 0.25
		poignet = CFrame.lookAt(tenue.Position:Lerp(base.Position, 0.06), vers, haut)
		tendrePerche(vers, poignet.Position + poignet.UpVector * -0.12 * grandeur, true)
	else
		tendrePerche(nil, nil, false)
	end
	for _, p in pieces do
		p.part.CFrame = (if p.main then poignet else base) * (if p.tourne then CFrame.Angles(0, 0, geste.tourTete) * p.decalage else p.decalage)
		p.part.Transparency = if not travail then 1 elseif p.part.Material == Enum.Material.Glass then 0.4 else 0
	end
	if travail then
		plierBras((poignet * CFrame.new(0.1 * grandeur, -0.15 * grandeur, 0.72 * grandeur)).Position, (camera.CFrame * (if dedans then CFrame.new(1.7, -1.9, -0.1) else CFrame.new(1.2, -1.7, 0.4))).Position, if dedans then 0.25 else 0.34)
		if liquide then -- le flacon se vide pendant qu'on mousse
			liquide.Size = Vector3.new(0.5 * (1 - 0.85 * etat.progression), 0.42, 0.42)
			liquide.CFrame *= CFrame.new(-0.2125 * etat.progression, 0, 0)
		end
	else
		for _, p in manche do p.Transparency = 1 end
	end
	poserTuyau(travail and buse ~= nil, (base * CFrame.new(0.02, -0.5, 0.35)).Position)

	if cabine then
		cabine.bouche = (base * CFrame.new(0, 0, -1.35)).Position
		cabine:avancer(dt, t)
	end

	-- LE JET
	local jet = travail and etape.cle == "jet"
	eclats.Enabled = lave and etape.cle ~= "serviette" and etape.cle ~= "chiffon" and etape.cle ~= "lustrage" and etape.cle ~= "aspirateur"
	rebond.Enabled, brume.Enabled = lave and jet, lave and jet
	brille.Enabled = lave and (etape.cle == "serviette" or etape.cle == "chiffon" or etape.cle == "lustrage")
	if particules then particules.Enabled = actif end
	local sortieBuse = buse and (buse.CFrame * CFrame.new(buse.Size.X / 2, 0, 0)).Position
	local arriveeJet = if touche then touche.Position elseif travail then camera.CFrame.Position + regard * etape.portee else nil
	local reglage = if dedans then N.reglage(etat.niveaux.interieur) elseif travail and etat.etape ~= 3 and not C.Dedans(etat.etape) then L.reglage(etat.etape, etat.niveaux, etat.choix.buse, if lavable then lavable:GetAttribute("salete") or 1 else 1) else nil
	for i, f in filets do
		if actif and jet and sortieBuse then -- éventail de filets d'eau qui tremblent
			local ouverture = (i - (#filets + 1) / 2) / (#filets / 2)
			local bout = arriveeJet + axe * ouverture * reglage.rayon * reglage.long * 0.95 + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.18
			tendre(f, sortieBuse, bout, 0.02 + math.random() * 0.035, 0.62 + math.random() * 0.25)
		else
			f.Transparency = 1
		end
	end
	if actif and etape.cle == "mousse" and sortieBuse and t > geste.prochainFlocon then
		geste.prochainFlocon = t + 0.009
		local r = reglage.rayon * 0.75
		local hasard = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * r
		lancerFlocon(sortieBuse, arriveeJet + hasard, C.RGB(C.CouleurMousse[etat.choix.teinte]))
	end
	for _, f in flocons do
		if f.vie > 0 then
			f.vie -= dt
			f.vitesse += GRAVITE * dt
			f.pos += f.vitesse * dt
			local d = f.taille * (0.5 + 1.1 * (1 - math.max(0, f.vie) / f.duree)) -- la mousse gonfle en vol
			f.part.Size = Vector3.new(d, d, d)
			f.part.CFrame = CFrame.new(f.pos)
			f.part.Transparency = if f.vie <= 0 then 1 else 0.05
		end
	end

	-- LA MATIÈRE
	trierVoitures(t)
	for l, v in rendus do
		if not l.Parent or not l:IsDescendantOf(workspace) then
			oublier(l, v)
		elseif not cabine or cabine.lavable ~= l then
			v:avancer(dt, t)
		end
	end
	if travail and lavable then -- la flaque grandit pendant le lavage
		local mouille = 0 -- seules les étapes avec de l'eau ou de la mousse font une flaque
		for _, e in etat.etapes do
			if e <= 4 and e < etat.etape then mouille += 1 elseif e <= 4 and e == etat.etape then mouille += etat.progression end
		end
		if C.Missions[etat.mission].depart == 2 or C.Missions[etat.mission].depart == 3 then mouille += 2 end
		local taille = math.min(mouille * 5, 20)
		local v = lavable:FindFirstChild("Vehicule")
		local teinte = if etat.etape <= 3 then C.RGB(C.CouleurMousse[etat.choix.teinte]):Lerp(rgb(70, 76, 84), 0.82) else rgb(58, 64, 72)
		for k, f in flaques do
			local d = taille * f.d
			f.part.Size = Vector3.new(0.05, math.max(0.1, d), math.max(0.1, d))
			if v then f.part.CFrame = v:GetPivot() * CFrame.new(f.x * taille, 0.03 + k * 0.002, f.z * taille) * DEBOUT end
			f.part.Color, f.part.Transparency = teinte, if taille < 0.3 then 1 elseif k == 1 then 0.74 else 0.87
		end
	elseif not (etat and etat.phase == "travail") then
		for _, f in flaques do f.part.Transparency = 1 end
	end

	-- Assis dedans : où reste-t-il de la saleté ?
	if dedans and cabine.arriere and t - geste.dernierReste > 0.3 then
		geste.dernierReste = t
		local devant, derriere = cabine:restes(etat.etape)
		if not chantierUI.conseil then chantierUI.tConsigne.Text = string.format("Avant : %d %%  •  Arrière : %d %%%s", devant * 100, derriere * 100, if tactile then "" else "  •  [C] changer de place") end
	end

	-- Le client pressé regarde sa montre
	if fListe.Visible and etat and etat.client and etat.client.demandes then
		for i, dem in etat.client.demandes do
			if dem.reste and not dem.rate then
				local reste = math.max(0, dem.reste - (t - recuA))
				lLignes[i].part.Text = string.format("%d:%02d", reste // 60, reste % 60)
				lLignes[i].part.TextColor3 = if reste < 30 then rgb(255, 110, 100) else CYAN
			elseif not dem.reste then
				lLignes[i].part.TextColor3 = CYAN
			end
		end
	end
	guide.image(t)
	if travail and etat.lavages == 0 then bSuivant.Visible = Ecran.passer() end
	if alerte.Enabled then rondAlerte.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 5) * 6) end

	-- Sons continus
	local cle = etape and etape.cle
	-- Les bruits de main suivent le geste : le tissu se tait un instant à chaque aller-retour
	local rond, trait = 0.7 + 0.3 * math.sin(t * 11), 0.12 + 0.88 * math.abs(math.cos(t * 5.5))
	tourner("jet", if actif and jet then 1 elseif actif and cle == "mousse" then 0.3 else 0, dt)
	tourner("carrosserie", if lave and jet then 1 else 0, dt)
	tourner("mousse", if actif and cle == "mousse" then 1 else 0, dt)
	tourner("petille", if travail and (cle == "gant" or cle == "mousse") then 0.35 + (if lave then 0.65 else 0) elseif lave and (cle == "shampoing" or cle == "brosse") then 0.7 else 0, dt)
	tourner("gant", if lave and cle == "gant" then rond elseif lave and cle == "shampoing" then rond * 0.45 elseif lave and cle == "brosse" then 0.25 else 0, dt)
	tourner("tissu", if not lave then 0 elseif cle == "serviette" or cle == "chiffon" then trait elseif cle == "lustrage" then rond * 0.7 else 0, dt)
	if jet and lavage and not lave then son("gouttes", 0.35, 0.95 + math.random() * 0.1) end -- on lâche la gâchette
	lavage = lave and jet
	-- L'aspirateur reste allumé pendant toute l'étape, et force quand on aspire
	tourner("aspirateur", if dedans and cle == "aspirateur" then (if actif then 1 else 0.4) else 0, dt)
	tourner("aspire", if cabine and #cabine.vols > 0 then 1 else 0, dt)
	local chezClient, sourdine = etat ~= nil and etat.lieu == "client", if cabine then 0.3 else 1 -- vitres fermées, la rue s'éloigne
	tourner("oiseaux", sourdine, dt)
	tourner("rue", if chezClient then sourdine else 0, dt)
	tourner("mer", if chezClient then 0 else 1, dt)
	tourner("mouettes", if chezClient then 0 else 1, dt)
	if lave and (cle == "brosse" or cle == "shampoing") then -- un vrai coup de brosse à chaque aller et à chaque retour
		local coup = t * (if cle == "brosse" then C.COUPS else 11 / math.pi) // 1
		if coup ~= geste.dernierFrottement then
			geste.dernierFrottement = coup
			frotter(cle, coup)
		end
	elseif lave and cle == "aspirateur" and t - geste.dernierFrottement > 1.4 then
		geste.dernierFrottement = t
		son(cle, 0.22, 0.92 + math.random() * 0.16)
	end

	if lave and t - geste.dernierEnvoi >= 0.075 then
		geste.dernierEnvoi = t
		if rendu then -- réponse immédiate, le serveur confirmera juste après
			if dedans then
				cabine:frapper(etat.etape, touche.Position, reglage, t)
			elseif etat.etape == 3 then
				rendu:frapperRoue(touche.Position, C.ForceBrosse[etat.niveaux.brosse], t)
			else
				rendu:frapper(etat.etape, touche.Position, axe, reglage, t)
			end
		end
		evOutil:FireServer(touche.Position, axe)
	end
end)

-- Quand une belle carrosserie vient d'être sculptée, les photos se mettent à jour
A.rangement.ChildAdded:Connect(function()
	if ouvert then rafraichir() end
end)
evAction:FireServer("pret")
