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
local evEtat = ReplicatedStorage:WaitForChild("Etat")
local evOutil = ReplicatedStorage:WaitForChild("Outil")
local evAction = ReplicatedStorage:WaitForChild("Action")
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local tactile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

local etat, avant = nil, nil
local ouvert = nil     -- panneau ouvert : "clients", "boutique" ou nil
local appuie = false
local visite = nil     -- heure de début de la visite de la nouvelle maison
local rgb = Color3.fromRGB

---------------------------------------------------------------
-- SONS
---------------------------------------------------------------
local sons = {}
for nom, id in C.Sons do
	local s = Instance.new("Sound")
	s.Name = nom
	s.SoundId = "rbxassetid://" .. id
	s.Volume = 0.5
	s.Parent = SoundService
	sons[nom] = s
end
local function son(nom, volume, vitesse)
	local s = sons[nom]
	s.Volume, s.PlaybackSpeed = volume or 0.5, vitesse or 1
	s.TimePosition = 0
	s:Play()
end
sons.oiseaux.Looped = true
sons.oiseaux.Volume = 0.18
sons.oiseaux:Play()
sons.jet.Looped = true
sons.jet.PlaybackSpeed = 1.7

---------------------------------------------------------------
-- STYLE DE L'ÉCRAN
---------------------------------------------------------------
local FOND, CARTE, TRAIT = rgb(16, 21, 33), rgb(30, 38, 56), rgb(70, 84, 112)
local CYAN, BLEU, VERT, OR = rgb(64, 205, 255), rgb(32, 128, 246), rgb(52, 199, 110), rgb(255, 202, 66)
local DOUX, BLANC, GRIS = rgb(168, 184, 212), Color3.new(1, 1, 1), rgb(78, 88, 110)
local GRAS, NORMAL = Enum.Font.BuilderSansExtraBold, Enum.Font.BuilderSansMedium
local HAUT_GAUCHE, CENTRE = Vector2.zero, Vector2.new(0.5, 0.5)

local gui = Instance.new("ScreenGui")
gui.Name = "Ecran"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = joueur:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = gui
local function ajuster()
	local v = camera.ViewportSize
	echelle.Scale = math.clamp(math.min(v.Y / 900, v.X / 1250), 0.42, 1.4)
end
ajuster()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajuster)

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

local bourse = cadre(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 58), UDim2.fromOffset(250, 58), FOND, 20, 0.12)
contour(bourse, TRAIT, 1.5, 0.4)
local piece = cadre(bourse, Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0), UDim2.fromOffset(36, 36), OR, "rond")
contour(piece, rgb(190, 130, 20), 3)
texte(piece, 0, 0, 36, 36, "$", 26, rgb(140, 90, 10))
local tArgent = texte(bourse, 60, 0, 180, 58, "0", 30, BLANC, GRAS, true)

local fiche = cadre(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 126), UDim2.fromOffset(250, 78), FOND, 20, 0.12)
contour(fiche, TRAIT, 1.5, 0.4)
local rondNiveau = cadre(fiche, Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(58, 58), BLEU, "rond")
degrade(rondNiveau, CYAN, BLEU, 60)
contour(rondNiveau, BLANC, 2.5, 0.15)
local tNiveau = texte(rondNiveau, 0, 0, 58, 58, "1", 30)
local tXp = texte(fiche, 80, 8, 160, 22, "", 16, DOUX, NORMAL, true)
local fondXp = cadre(fiche, HAUT_GAUCHE, UDim2.fromOffset(80, 33), UDim2.fromOffset(156, 12), rgb(44, 54, 78), 6)
local barreXp = cadre(fondXp, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), CYAN, 6)
local tNote = texte(fiche, 80, 48, 160, 22, "", 16, OR, NORMAL, true)

local bClients = bouton(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 216), UDim2.fromOffset(250, 54), if tactile then "📅  Clients" else "📅  Clients  [T]", 21, VERT, function() montrer("clients") end)
local bBoutique = bouton(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 278), UDim2.fromOffset(250, 54), if tactile then "🛒  Améliorer" else "🛒  Améliorer  [B]", 21, BLEU, function() montrer("boutique") end)
local bRentrer = bouton(hud, HAUT_GAUCHE, UDim2.fromOffset(20, 340), UDim2.fromOffset(250, 46), if tactile then "🏠  Abandonner" else "🏠  Abandonner  [R]", 18, GRIS, function() evAction:FireServer("rentrer") end)

---------------------------------------------------------------
-- PENDANT LE LAVAGE
---------------------------------------------------------------
local travailUI = cadre(gui, HAUT, UDim2.new(0.5, 0, 0, 54), UDim2.fromOffset(620, 148), FOND, 24, 0.1)
contour(travailUI, TRAIT, 1.5, 0.4)
local tEtape = texte(travailUI, 20, 66, 400, 28, "", 24, BLANC, GRAS, true)
local tConsigne = texte(travailUI, 20, 92, 460, 22, "", 17, DOUX, NORMAL, true)
local tPourcent = texte(travailUI, 480, 66, 120, 46, "", 38, CYAN)
local fondBarre = cadre(travailUI, HAUT_GAUCHE, UDim2.fromOffset(20, 120), UDim2.fromOffset(580, 14), rgb(44, 54, 78), 7)
local barre = cadre(fondBarre, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), BLANC, 7)
degrade(barre, CYAN, VERT, 0)
local pastilles = {}
for i, e in C.Etapes do
	local f = cadre(travailUI, HAUT_GAUCHE, UDim2.fromOffset(20 + (i - 1) * 118, 12), UDim2.fromOffset(108, 44), CARTE, 14)
	pastilles[i] = { fond = f, trait = contour(f, CYAN, 2.5, 1), texte = texte(f, 0, 0, 108, 44, e.icone .. " " .. i, 22) }
end
local bSuivant = bouton(gui, HAUT, UDim2.new(0.5, 0, 0, 212), UDim2.fromOffset(290, 48), if tactile then "Étape suivante ▶" else "Étape suivante  [F] ▶", 20, VERT, function()
	evAction:FireServer("suivant")
end)
local viseur = cadre(gui, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(26, 26), BLANC, "rond", 1)
viseur.Interactable = false
local traitViseur = contour(viseur, BLANC, 2.5, 0.2)
local point = cadre(viseur, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(5, 5), BLANC, "rond")

local bLaver = bouton(gui, CENTRE, UDim2.new(1, -230, 1, -190), UDim2.fromOffset(140, 140), "LAVER", 28, BLEU, function() end, "rond")
bLaver.BackgroundTransparency = 0.2
contour(bLaver, BLANC, 3, 0.3)
bLaver.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then appuie = true end
end)
bLaver.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then appuie = false end
end)

---------------------------------------------------------------
-- PANNEAUX (« Modal » libère la souris)
---------------------------------------------------------------
local function panneau(largeur, hauteur, titre)
	local p = cadre(gui, CENTRE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(largeur, hauteur), FOND, 28, 0.03)
	contour(p, TRAIT, 2, 0.3)
	p.Visible = false
	p.Active = true
	local s = Instance.new("UIScale")
	s.Parent = p
	if titre then
		texte(p, 30, 18, largeur - 130, 44, titre, 30, BLANC, GRAS, true)
		bouton(p, Vector2.new(1, 0), UDim2.new(1, -20, 0, 18), UDim2.fromOffset(46, 46), "✕", 24, rgb(222, 68, 74), function() montrer(nil) end, "rond").Modal = true
	end
	return p, s
end

-- Clients
local pClients, eClients = panneau(980, 560, "📅  Choisis ton prochain client")
local cartes = {}
for i = 1, 3 do
	local c = cadre(pClients, HAUT_GAUCHE, UDim2.fromOffset(30 + (i - 1) * 312, 82), UDim2.fromOffset(296, 372), CARTE, 22)
	contour(c, TRAIT, 1.5, 0.5)
	local bandeau = cadre(c, HAUT_GAUCHE, UDim2.fromOffset(12, 12), UDim2.fromOffset(272, 96), BLANC, 16)
	cartes[i] = {
		bandeau = bandeau,
		icone = texte(bandeau, 0, 0, 272, 96, "🚗", 58),
		quartier = texte(c, 12, 114, 272, 24, "", 17, CYAN, NORMAL),
		voiture = texte(c, 12, 138, 272, 32, "", 26),
		client = texte(c, 12, 170, 272, 24, "", 17, DOUX, NORMAL),
		paye = texte(c, 12, 200, 272, 50, "", 40, OR),
		bonus = texte(c, 12, 252, 272, 24, "", 17, rgb(150, 235, 180), NORMAL),
	}
	bouton(c, HAUT, UDim2.new(0.5, 0, 0, 298), UDim2.fromOffset(264, 56), "J'y vais !", 24, VERT, function()
		montrer(nil)
		evAction:FireServer("accepter", i)
	end)
end
local tProchain = texte(pClients, 30, 470, 920, 68, "", 20, DOUX, NORMAL)

-- Camion et matériel
local pBoutique, eBoutique = panneau(1020, 668, "🛒  Maison, camion et matériel")
local tBourse = texte(pBoutique, 640, 18, 290, 44, "", 28, OR)
local lignes = {}
local packs = {}
for _, pack in C.Packs do
	if pack.id > 0 then table.insert(packs, pack) end
end
for i, article in C.Boutique do
	local grand = i <= 2 -- la maison et le camion, en grand
	local rang = i - 2
	local l = cadre(pBoutique, HAUT_GAUCHE,
		if grand then UDim2.fromOffset(30 + (i - 1) * 486, 80) else UDim2.fromOffset(30 + ((rang - 1) % 3) * 324, 212 + math.floor((rang - 1) / 3) * 220),
		if grand then UDim2.fromOffset(474, 118) else UDim2.fromOffset(312, 206), CARTE, 20)
	contour(l, if grand then OR else TRAIT, 1.5, 0.45)
	local rond = cadre(l, HAUT_GAUCHE, UDim2.fromOffset(16, 16), if grand then UDim2.fromOffset(86, 86) else UDim2.fromOffset(60, 60), BLANC, 18)
	degrade(rond, rgb(70, 96, 150), rgb(40, 52, 82), 60)
	texte(rond, 0, 0, if grand then 86 else 60, if grand then 86 else 60, article.icone, if grand then 50 else 34)
	local x = if grand then 118 else 88
	texte(l, x, 14, if grand then 190 else 214, 28, article.titre, if grand then 24 else 19, BLANC, GRAS, true)
	texte(l, x, 42, if grand then 190 else 214, if grand then 22 else 36, article.effet, 15, DOUX, NORMAL, true)
	local detail = texte(l, if grand then 118 else 16, if grand then 66 else 84, if grand then 344 else 280, 22, "", 16, CYAN, NORMAL, true)
	local points = {}
	for k = 1, #article.niveaux do
		points[k] = cadre(l, HAUT_GAUCHE, UDim2.fromOffset((if grand then 118 else 16) + (k - 1) * 57, if grand then 94 else 114), UDim2.fromOffset(51, 9), GRIS, 5)
	end
	local achat = bouton(l, HAUT_GAUCHE, if grand then UDim2.fromOffset(312, 14) else UDim2.fromOffset(16, 138), if grand then UDim2.fromOffset(148, 50) else UDim2.fromOffset(280, 52), "", 22, VERT, function()
		evAction:FireServer("acheter", article.cle)
	end)
	lignes[article.cle] = { detail = detail, points = points, achat = achat }
end
if #packs > 0 then -- seulement quand les produits Robux existent
	pBoutique.Size = UDim2.fromOffset(1020, 750)
	for i, pack in packs do
		bouton(pBoutique, HAUT_GAUCHE, UDim2.fromOffset(30 + (i - 1) * 324, 666), UDim2.fromOffset(312, 58), pack.nom .. " : +" .. nombre(pack.pieces) .. " $", 19, rgb(150, 92, 236), function()
			MarketplaceService:PromptProductPurchase(joueur, pack.id)
		end)
	end
end

-- Résultat : à droite, pour laisser voir la voiture briller
local pResultat, eResultat = panneau(430, 600)
pResultat.AnchorPoint = Vector2.new(1, 0.5)
pResultat.Position = UDim2.new(1, -40, 0.5, 0)
texte(pResultat, 20, 18, 390, 40, "VOITURE TERMINÉE !", 30)
local etoilesUI = {}
for i = 1, 5 do
	local t = texte(pResultat, 25 + (i - 1) * 76, 62, 76, 76, "★", 70, GRIS)
	local s = Instance.new("UIScale")
	s.Parent = t
	etoilesUI[i] = { texte = t, echelle = s }
end
local rReaction = texte(pResultat, 26, 144, 378, 64, "", 20, BLANC, NORMAL)
local rLignes = {}
for i, nom in { "Propreté", "Payé", "Pourboire", "Expérience" } do
	local l = cadre(pResultat, HAUT_GAUCHE, UDim2.fromOffset(26, 214 + (i - 1) * 46), UDim2.fromOffset(378, 40), CARTE, 12)
	texte(l, 14, 0, 170, 40, nom, 18, DOUX, NORMAL, true)
	rLignes[i] = texte(l, 190, 0, 174, 40, "", 22, if i == 1 then CYAN elseif i == 4 then rgb(150, 235, 180) else OR)
end
local rNouveau = texte(pResultat, 26, 402, 378, 58, "", 19, OR)
bouton(pResultat, HAUT, UDim2.new(0.5, 0, 0, 466), UDim2.fromOffset(378, 58), "Client suivant ▶", 24, VERT, function() montrer("clients") end).Modal = true
bouton(pResultat, HAUT, UDim2.new(0.5, 0, 0, 534), UDim2.fromOffset(378, 46), "🏠  Rentrer chez moi", 19, GRIS, function() evAction:FireServer("rentrer") end)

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
local function annoncer(contenu, couleur, duree)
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
local noir = cadre(gui, HAUT_GAUCHE, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), rgb(10, 14, 24), nil, 1)
noir.ZIndex = 50
noir.Interactable = false
local tTrajet = texte(noir, 0, 0, 900, 140, "", 40)
tTrajet.AnchorPoint, tTrajet.Position = CENTRE, UDim2.fromScale(0.5, 0.5)
tTrajet.TextTransparency = 1

---------------------------------------------------------------
-- L'OUTIL EN MAIN (visible seulement par le joueur)
---------------------------------------------------------------
local mainDossier = Instance.new("Folder")
mainDossier.Name = "Main"
mainDossier.Parent = camera
local pieces, buse, particules = {}, nil, nil

local function invisible(p)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
end
local function morceau(taille, decalage, couleur, forme, matiere)
	local p = Instance.new("Part")
	invisible(p)
	if forme then p.Shape = Enum.PartType[forme] end
	p.Size = taille
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.Parent = mainDossier
	table.insert(pieces, { part = p, decalage = decalage })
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
local brille = emetteur(impact, {
	Texture = ETINCELLE, Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(80, 80), Rate = 26, LightEmission = 1,
	Size = NumberSequence.new(0.5, 0), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Front,
})
-- Filet d'eau entre la lance et la voiture
local filet = Instance.new("Part")
invisible(filet)
filet.Shape = Enum.PartType.Cylinder
filet.Material = Enum.Material.Glass
filet.Color = rgb(215, 238, 255)
filet.Transparency = 1
filet.Parent = camera
-- Flaque sous la voiture
local flaque = Instance.new("Part")
invisible(flaque)
flaque.Shape = Enum.PartType.Cylinder
flaque.Material = Enum.Material.Glass
flaque.Transparency = 1
flaque.Reflectance = 0.15
flaque.Parent = camera

local outilActuel = nil
local GANT, MANCHE = rgb(24, 25, 29), rgb(38, 62, 104)
local AXE_Z = CFrame.Angles(0, math.pi / 2, 0)
local DEBOUT = CFrame.Angles(0, 0, math.pi / 2)
local function montrerOutil(cle, niveau)
	local signature = cle .. niveau
	if outilActuel == signature then return end
	outilActuel = signature
	mainDossier:ClearAllChildren()
	pieces, buse, particules = {}, nil, nil
	-- Bras : manche, poignet, main gantée avec ses doigts
	morceau(Vector3.new(1.3, 0.5, 0.5), CFrame.new(0.14, -0.2, 1.35) * AXE_Z, MANCHE, "Cylinder", Enum.Material.Fabric)
	morceau(Vector3.new(0.5, 0.36, 0.36), CFrame.new(0.08, -0.12, 0.55) * AXE_Z, GANT, "Cylinder", Enum.Material.Rubber)
	morceau(Vector3.new(0.4, 0.26, 0.42), CFrame.new(0.04, -0.06, 0.18), GANT, nil, Enum.Material.Rubber)
	for k = 0, 3 do
		morceau(Vector3.new(0.3, 0.115, 0.115), CFrame.new(-0.11 + k * 0.1, -0.02, -0.14) * AXE_Z * CFrame.Angles(0, 0, 0.35), GANT, "Cylinder", Enum.Material.Rubber)
	end
	local teinte = ({ rgb(120, 126, 136), rgb(245, 196, 40), rgb(40, 140, 240), rgb(226, 60, 50), rgb(238, 184, 66) })[niveau]
	local metal = Enum.Material.Metal
	if cle == "mousse" or cle == "jet" then
		morceau(Vector3.new(0.2, 0.5, 0.26), CFrame.new(0, -0.18, 0.02) * CFrame.Angles(0.25, 0, 0), rgb(30, 31, 36))
		morceau(Vector3.new(0.26, 0.28, 0.7), CFrame.new(0, 0.12, -0.2), teinte)
		morceau(Vector3.new(0.06, 0.2, 0.07), CFrame.new(0, -0.08, -0.22), rgb(20, 20, 22))
		morceau(Vector3.new(2, 0.12, 0.12), CFrame.new(0.02, -0.55, 0.95) * CFrame.Angles(0.5, 0, 0) * AXE_Z, rgb(20, 20, 22), "Cylinder", Enum.Material.Rubber)
		if cle == "mousse" then
			morceau(Vector3.new(0.75, 0.46, 0.46), CFrame.new(0, -0.32, -0.62) * DEBOUT, rgb(235, 242, 248), "Cylinder", Enum.Material.Glass)
			morceau(Vector3.new(0.5, 0.42, 0.42), CFrame.new(0, -0.42, -0.62) * DEBOUT, C.RGB(C.CouleurMousse[niveau]), "Cylinder")
			morceau(Vector3.new(0.14, 0.3, 0.3), CFrame.new(0, 0.08, -0.62) * DEBOUT, rgb(24, 24, 28), "Cylinder")
			buse = morceau(Vector3.new(0.5, 0.22, 0.22), CFrame.new(0, 0.14, -0.9) * AXE_Z, teinte, "Cylinder")
		else
			morceau(Vector3.new(0.5, 0.2, 0.2), CFrame.new(0, 0.14, -0.75) * AXE_Z, rgb(30, 31, 36), "Cylinder")
			buse = morceau(Vector3.new(1.5, 0.09, 0.09), CFrame.new(0, 0.14, -1.6) * AXE_Z, rgb(190, 195, 202), "Cylinder", metal)
			morceau(Vector3.new(0.14, 0.16, 0.16), CFrame.new(0, 0.14, -2.3) * AXE_Z, teinte, "Cylinder")
		end
	elseif cle == "gant" then
		morceau(Vector3.new(0.86, 0.26, 0.8), CFrame.new(0, -0.02, -0.28), teinte, nil, Enum.Material.Fabric)
		for x = -2, 2 do -- mèches du gant microfibre
			for z = -2, 2 do
				morceau(Vector3.new(0.22, 0.22, 0.22), CFrame.new(x * 0.18, -0.17 - (x + z) % 2 * 0.04, -0.28 + z * 0.17), teinte:Lerp(BLANC, 0.15 + (x * z) % 3 * 0.12), "Ball", Enum.Material.Fabric)
			end
		end
	elseif cle == "brosse" then
		morceau(Vector3.new(0.9, 0.14, 0.14), CFrame.new(0, 0, -0.4) * AXE_Z, rgb(28, 28, 32), "Cylinder")
		morceau(Vector3.new(0.16, 0.24, 0.24), CFrame.new(0, 0, -0.82) * AXE_Z, teinte, "Cylinder", metal)
		for k = 0, 2 do
			morceau(Vector3.new(0.16, 0.5 - k * 0.06, 0.5 - k * 0.06), CFrame.new(0, 0, -0.98 - k * 0.16) * AXE_Z, teinte:Lerp(BLANC, 0.2 * k), "Cylinder", Enum.Material.Fabric)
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
		particules = emetteur(sortie, {
			Texture = FUMEE, Color = ColorSequence.new(if mousse then C.RGB(C.CouleurMousse[niveau]) else rgb(225, 242, 255)),
			Size = NumberSequence.new(0.15, if mousse then 1.7 else 0.9), Transparency = NumberSequence.new(if mousse then 0.05 else 0.35, 1),
			Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(36, 46), Rate = 110,
			SpreadAngle = if mousse then Vector2.new(9, 9) else Vector2.new(3, 3), EmissionDirection = Enum.NormalId.Right, Rotation = NumberRange.new(0, 360),
		})
	end
	eclats.Color = ColorSequence.new(if cle == "mousse" or cle == "gant" then C.RGB(C.CouleurMousse[etat.niveaux.mousse]) elseif cle == "brosse" then rgb(190, 110, 210) else rgb(225, 242, 255))
end

---------------------------------------------------------------
-- METTRE L'ÉCRAN À JOUR
---------------------------------------------------------------
local PANNEAUX = { clients = { pClients, eClients }, boutique = { pBoutique, eBoutique } }

local function rafraichir()
	if not etat then return end
	local travail = etat.phase == "travail"
	local libre = travail and not ouvert
	local calme = etat.phase == "libre" or etat.phase == "resultat"
	joueur.CameraMode = if travail then Enum.CameraMode.LockFirstPerson else Enum.CameraMode.Classic
	hud.Visible = etat.phase ~= "trajet" and not visite
	bClients.Visible = calme
	bRentrer.Visible = travail
	travailUI.Visible = libre
	viseur.Visible = libre
	bLaver.Visible = libre and tactile
	bSuivant.Visible = libre and etat.progression >= C.PASSER_DES
	pResultat.Visible = etat.phase == "resultat" and not ouvert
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
	tNote.Text = if etat.lavages > 0 then string.format("★ %.1f  •  %d lavage%s", etat.moyenne, etat.lavages, if etat.lavages > 1 then "s" else "") else "★ Premier client !"

	if travail then
		local e = C.Etapes[etat.etape]
		tEtape.Text = e.titre .. "  •  " .. etat.voiture
		tConsigne.Text = e.consigne
		animer(barre, 0.15, { Size = UDim2.fromScale(etat.progression, 1) })
		tPourcent.Text = math.floor(etat.progression * 100) .. "%"
		for i, p in pastilles do
			p.fond.BackgroundColor3 = if i < etat.etape then VERT elseif i == etat.etape then BLEU else CARTE
			p.trait.Transparency = if i == etat.etape then 0 else 1
			p.texte.Text = if i < etat.etape then "✓" else C.Etapes[i].icone
			p.texte.TextTransparency = if i > etat.etape then 0.45 else 0
		end
		montrerOutil(e.cle, etat.niveaux[e.cle])
	end

	if etat.offres then
		for i, o in etat.offres do
			local q = C.Quartiers[o.quartier]
			local v = q.voitures[o.modele]
			local c = cartes[i]
			c.bandeau.BackgroundColor3 = C.RGB(v.couleur)
			c.icone.Text = if v.style == "sport" or v.style == "supercar" then "🏎️" elseif v.style == "suv" then "🚙" elseif v.style == "fourgonnette" then "🚐" else "🚗"
			c.quartier.Text = "📍 " .. q.nom
			c.voiture.Text = v.nom
			c.client.Text = o.client .. "  •  " .. C.Salete[o.salete].nom
			c.paye.Text = nombre(o.paye) .. " $"
			c.bonus.Text = "+" .. o.xp .. " XP avec 5 étoiles"
		end
	end
	local suivant = C.Quartiers[C.QuartierDebloque(etat.niveau) + 1]
	tProchain.Text = if suivant
		then string.format("🔒 Prochain quartier : %s, au niveau %d. Plus la voiture est propre, plus tu gagnes d'XP.", suivant.nom, suivant.niveau)
		else "🏆 Tu travailles pour les clients les plus riches de la ville !"

	for _, article in C.Boutique do
		local l = lignes[article.cle]
		local n = etat.niveaux[article.cle]
		for k, p in l.points do
			p.BackgroundColor3 = if k <= n then CYAN else GRIS
		end
		if n >= #article.niveaux then
			l.detail.Text = article.niveaux[n]
			l.achat.Text, l.achat.BackgroundColor3 = "MAXIMUM", GRIS
		else
			local prix = C.PrixDe(article.cle, n)
			l.detail.Text = "➜ " .. article.niveaux[n + 1]
			l.achat.Text = nombre(prix) .. " $"
			l.achat.BackgroundColor3 = if etat.argent >= prix then VERT else GRIS
		end
	end
end

function montrer(nom)
	if etat and etat.phase == "trajet" then nom = nil end
	if nom == "clients" and etat and etat.phase == "travail" then nom = nil end
	ouvert = if ouvert == nom then nil else nom
	if ouvert then
		local s = PANNEAUX[ouvert][2]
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

local function finDeVoiture(r)
	eResultat.Scale = 0.85
	animer(eResultat, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	rReaction.Text = "« " .. r.reaction .. " »\n" .. r.client
	rLignes[1].Text = math.floor(r.proprete * 100) .. " %"
	rLignes[2].Text = nombre(r.paye) .. " $"
	rLignes[3].Text = "+" .. nombre(r.pourboire) .. " $"
	rLignes[4].Text = "+" .. r.xp .. " XP"
	rNouveau.Text = if r.quartier then "🎉 Nouveau quartier : " .. r.quartier .. " !\nPrime de niveau : +" .. nombre(r.prime) .. " $"
		elseif r.niveau then "Prime de niveau : +" .. nombre(r.prime) .. " $" else ""
	for _, e in etoilesUI do
		e.texte.TextColor3 = GRIS
	end
	task.spawn(function()
		task.wait(0.35)
		for i = 1, r.etoiles do
			if etat.phase ~= "resultat" then return end
			etoilesUI[i].texte.TextColor3 = OR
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

local dernierTic = 0
evEtat.OnClientEvent:Connect(function(nouveau)
	avant, etat = etat, nouveau
	local phaseAvant = avant and avant.phase
	if etat.phase == "trajet" and phaseAvant ~= "trajet" then
		ouvert = nil
		tTrajet.Text = "🚐  En route...\n" .. etat.destination
		animer(noir, 0.4, { BackgroundTransparency = 0 })
		animer(tTrajet, 0.4, { TextTransparency = 0 })
		son("passage", 0.4, 0.7)
	elseif etat.phase ~= "trajet" and phaseAvant == "trajet" then
		animer(noir, 0.6, { BackgroundTransparency = 1 })
		animer(tTrajet, 0.3, { TextTransparency = 1 })
	end
	if etat.phase == "travail" and phaseAvant == "travail" then
		if etat.etape ~= avant.etape then
			annoncer(C.Etapes[avant.etape].titre .. " ✓", VERT, 0.9)
			son("etape", 0.5)
		elseif etat.progression > avant.progression and os.clock() - dernierTic > 0.09 then
			dernierTic = os.clock() -- petit « pop » qui monte avec la progression
			son("bulle", 0.35, 0.9 + etat.progression * 0.9)
		end
	end
	if avant and etat.argent < avant.argent then
		son("argent", 0.5)
	end
	if etat.phase == "trajet" then visite = nil end
	if avant and etat.niveaux.maison > avant.niveaux.maison then
		annoncer("🏠 " .. C.Boutique[1].niveaux[etat.niveaux.maison] .. " !", OR, 3)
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
	if etat.phase == "resultat" and phaseAvant ~= "resultat" then
		finDeVoiture(etat.resultat)
	end
	rafraichir()
end)

ProximityPromptService.PromptTriggered:Connect(function(invite)
	if invite.Name == "Clients" then
		montrer("clients")
	elseif invite.Name == "Boutique" or invite.Name == "Maison" or invite.Name == "Camion" then
		montrer("boutique")
	end
end)

---------------------------------------------------------------
-- TOUCHES
---------------------------------------------------------------
UserInputService.InputBegan:Connect(function(i, dejaUtilise)
	if dejaUtilise then return end
	local k = i.KeyCode
	if i.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		appuie = true
	elseif k == Enum.KeyCode.B or k == Enum.KeyCode.ButtonY then
		montrer("boutique")
	elseif k == Enum.KeyCode.T or k == Enum.KeyCode.DPadUp then
		montrer("clients")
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
local dernierEnvoi, dernierFrottement, debutTour, recul = 0, 0, nil, 0
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local travail = etat ~= nil and etat.phase == "travail" and not ouvert
	local actif = travail and appuie

	-- Fin du lavage : la caméra tourne autour de la voiture propre
	if etat and etat.phase == "resultat" then
		local _, vehicule = voitureActuelle()
		if vehicule then
			debutTour = debutTour or t
			local a = 0.7 + (t - debutTour) * 0.35
			local centre = vehicule:GetPivot().Position + Vector3.new(0, 2, 0)
			camera.CameraType = Enum.CameraType.Scriptable
			local oeil = centre + Vector3.new(math.sin(a) * 17, 5 + math.sin(a * 0.7) * 1.5, math.cos(a) * 17)
			local vue = CFrame.lookAt(oeil, centre)
			camera.CFrame = vue * CFrame.new(3.4, 0, 0) -- la voiture à gauche, la note à droite
		end
	elseif visite then
		-- La caméra fait le tour de la nouvelle maison
		debutTour = debutTour or t
		local base = workspace.Bases:FindFirstChild("Base" .. joueur.UserId)
		local vue = base and base:FindFirstChild("Vue")
		local a = (t - visite) / 7
		if vue then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(vue.Position + Vector3.new(-52 + a * 74, 9 + a * 12, 78), vue.Position + Vector3.new(-6, 5, 0))
		end
		if a >= 1 then
			visite = nil
			rafraichir()
		end
	elseif debutTour then
		debutTour = nil
		camera.CameraType = Enum.CameraType.Custom
	end

	-- La main frotte, vibre, et suit les pas
	recul += ((if actif then 1 else 0) - recul) * math.min(1, dt * 12)
	local bouge = CFrame.new(math.sin(t * 1.6) * 0.015, math.sin(t * 2.3) * 0.02, 0)
	if buse then
		bouge *= CFrame.new(math.random() * 0.015 * recul, math.random() * 0.015 * recul, 0.1 * recul)
	else
		bouge *= CFrame.new((math.sin(t * 15) * 0.3 - 0.3) * recul, (math.cos(t * 15) * 0.14 + 0.1) * recul, -0.5 * recul)
	end
	local base = camera.CFrame * CFrame.new(0.95, -0.8, -1.75) * CFrame.Angles(math.rad(4), math.rad(9), 0) * bouge
	for _, p in pieces do
		p.part.CFrame = base * p.decalage
		p.part.Transparency = if not travail then 1 elseif p.part.Material == Enum.Material.Glass then 0.4 else 0
	end

	-- Viser la voiture au centre de l'écran
	local touche, etape = nil, travail and C.Etapes[etat.etape]
	local lavable = travail and voitureActuelle()
	if lavable then
		local filtre = RaycastParams.new()
		filtre.FilterType = Enum.RaycastFilterType.Include
		filtre.FilterDescendantsInstances = { lavable }
		touche = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * etape.portee, filtre)
		local teinte = if touche then CYAN else BLANC
		traitViseur.Color, point.BackgroundColor3 = teinte, teinte
	end
	local lave = actif and touche ~= nil
	if touche then
		impact.CFrame = CFrame.lookAt(touche.Position, touche.Position + touche.Normal)
	end

	-- Effets
	local jet = travail and etape.cle == "jet"
	eclats.Enabled = lave and etape.cle ~= "serviette"
	brille.Enabled = lave and etape.cle == "serviette"
	if particules then particules.Enabled = actif end
	if actif and jet then
		local depart = (buse.CFrame * CFrame.new(buse.Size.X / 2, 0, 0)).Position
		local fin = if touche then touche.Position else camera.CFrame.Position + camera.CFrame.LookVector * etape.portee
		local longueur = (fin - depart).Magnitude
		filet.Size = Vector3.new(longueur, 0.12, 0.12)
		filet.CFrame = CFrame.lookAt(depart, fin) * CFrame.new(0, 0, -longueur / 2) * AXE_Z
		filet.Transparency = 0.45
	else
		filet.Transparency = 1
	end
	if travail and lavable then -- la flaque grandit pendant le lavage
		local taille = math.clamp((etat.etape - 1 + etat.progression) * 4.5, 0.5, 20)
		flaque.Size = Vector3.new(0.06, taille, taille)
		local v = lavable:FindFirstChild("Vehicule")
		if v then
			flaque.CFrame = CFrame.new(v:GetPivot().Position + Vector3.new(0, 0.03, 0)) * DEBOUT
		end
		flaque.Color = if etat.etape <= 3 then C.RGB(C.CouleurMousse[etat.niveaux.mousse]) else rgb(150, 200, 235)
		flaque.Transparency = 0.6
	elseif not (etat and etat.phase == "travail") then
		flaque.Transparency = 1
	end

	-- Sons continus
	if actif and (jet or etape.cle == "mousse") then
		sons.jet.Volume = if jet then 0.5 else 0.25
		if not sons.jet.IsPlaying then sons.jet:Play() end
	elseif sons.jet.IsPlaying then
		sons.jet:Stop()
	end
	if lave and not buse and t - dernierFrottement > 0.32 then
		dernierFrottement = t
		son(etape.cle, 0.45, 0.9 + math.random() * 0.25)
	end

	if lave and t - dernierEnvoi >= 0.075 then
		dernierEnvoi = t
		evOutil:FireServer(touche.Position)
	end
end)

workspace:WaitForChild("Chantiers")
evAction:FireServer("pret")
