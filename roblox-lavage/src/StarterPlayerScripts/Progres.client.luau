--[[ LE BOUTON « ALBUM ET STYLE » : collection de voitures, classement de la semaine, style du camion, coup de main, options. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local A = require(ReplicatedStorage:WaitForChild("Atelier"))
local I = require(ReplicatedStorage:WaitForChild("Images"))
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local evAction, evEtat = ReplicatedStorage:WaitForChild("Action"), ReplicatedStorage:WaitForChild("Etat")
local joueur, camera = Players.LocalPlayer, workspace.CurrentCamera
local tactile = Ecran.tactile

local rgb = Color3.fromRGB
local FOND, CARTE, TRAIT = rgb(15, 18, 27), rgb(29, 34, 48), rgb(82, 94, 120)
local CYAN, BLEU, VERT, OR, ORANGE = rgb(64, 205, 255), rgb(32, 128, 246), rgb(52, 199, 110), rgb(255, 202, 66), rgb(224, 138, 24)
local DOUX, BLANC, GRIS, CREUX = rgb(168, 184, 212), Color3.new(1, 1, 1), rgb(78, 88, 110), rgb(44, 52, 72)
local GRAS, NORMAL = Enum.Font.BuilderSansExtraBold, Enum.Font.BuilderSansMedium

---------------------------------------------------------------
-- PETITS OUTILS D'ÉCRAN
---------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "EcranAlbum", false, true, 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ClipToDeviceSafeArea = false
gui.Parent = joueur:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = gui

local function finir(o, parent, x, y, l, h, couleur, rayon)
	o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	o.BackgroundColor3, o.BorderSizePixel = couleur or FOND, 0
	if not couleur then o.BackgroundTransparency = 1 end
	o.Parent = parent
	if rayon then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, rayon)
		c.Parent = o
	end
	return o
end
local function ecrire(o, contenu, taille, couleur, police, gauche)
	o.Text, o.TextSize, o.TextColor3, o.Font, o.TextWrapped = contenu, taille, couleur or BLANC, police or GRAS, true
	o.TextXAlignment = if gauche then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	return o
end
local function cadre(parent, x, y, l, h, couleur, rayon) return finir(Instance.new("Frame"), parent, x, y, l, h, couleur, rayon) end
local function texte(parent, x, y, l, h, contenu, taille, couleur, police, gauche)
	return ecrire(finir(Instance.new("TextLabel"), parent, x, y, l, h), contenu, taille, couleur, police, gauche)
end
local function contour(o, couleur, epaisseur, transparence)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness, s.Transparency = couleur, epaisseur, transparence
	s.Parent = o
	return s
end
local function son(nom, volume)
	local id = C.Sons[nom]
	if not id then return end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = "rbxassetid://" .. (if type(id) == "table" then id[1] else id), volume
	s.SoundGroup = Ecran.groupe("Bruitages")
	s.Parent = SoundService
	s:Play()
	task.delay(4, function() s:Destroy() end)
end
local function bouton(parent, x, y, l, h, contenu, taille, couleur, action)
	local b = ecrire(finir(Instance.new("TextButton"), parent, x, y, l, h, couleur, 14), contenu, taille)
	b.Activated:Connect(function()
		if Ecran.glisse then return end
		son("bulle", 0.5)
		action()
	end)
	return b
end
local function nombre(n)
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1 %2")
	until k == 0
	return s
end

---------------------------------------------------------------
-- LES BOUTONS ET LE PANNEAU
---------------------------------------------------------------
local ouvert, permis, onglet = false, false, "album"
local etat, P = nil, nil -- P = ce que le serveur a envoyé pour cet écran
local montrer, afficher
local acces = bouton(gui, 20, 528, 268, 58, "", 22, ORANGE, function() montrer(not ouvert) end)
I.icone(acces, "etoile", 12, 7, 44)
texte(acces, 68, 0, 194, 58, if tactile then "Album" else "Album et style  [K]", 20, BLANC, GRAS, true)
acces.Visible = false
local retour = bouton(gui, 20, 596, 268, 52, "", 20, GRIS, function() evAction:FireServer("rentrer") end)
I.icone(retour, "maison", 12, 5, 42)
texte(retour, 68, 0, 194, 52, "Rentrer chez moi", 19, BLANC, GRAS, true)
retour.Visible = false

-- Un message court, en bas de l'écran
local bulle = cadre(gui, 0, 0, 640, 62, FOND, 20)
bulle.AnchorPoint, bulle.Position, bulle.Visible = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -120), false
contour(bulle, OR, 2.5, 0.1)
local tBulle = texte(bulle, 16, 0, 608, 62, "", 23)
local tourBulle = 0
local function dire(contenu, bruit, duree)
	tourBulle += 1
	local moi = tourBulle
	task.spawn(function()
		local reste, dit = duree or 3, false
		while moi == tourBulle and reste > 0 do
			local final = Ecran.final and Ecran.final.en -- pendant l'avant / après, le message attend son tour
			bulle.Visible = not final
			if not final then
				if not dit then
					dit, tBulle.Text = true, contenu
					if bruit then son(bruit, 0.45) end
				end
				reste -= 0.1
			end
			task.wait(0.1)
		end
		if moi == tourBulle then bulle.Visible = false end
	end)
end

local p = finir(Ecran.nouveauPanneau(), gui, 0, 0, 1000, 640, FOND, 28)
p.AnchorPoint, p.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
p.BackgroundTransparency, p.Active, p.Visible = 0.03, true, false
contour(p, TRAIT, 2, 0.3)
local zoom = Instance.new("UIScale")
zoom.Parent = p
local croix = bouton(p, 930, 14, 52, 52, "", 20, FOND, function() montrer(false) end)
croix.BackgroundTransparency, croix.Modal = 1, true
I.icone(croix, "fermer", 0, 0, 52)
Ecran.suivreCroix(p, croix)
local function ajuster()
	echelle.Scale = Ecran.mesurer()
	if Ecran.tel then
		Ecran.tuile(acces, 4)
		Ecran.carte(retour, 192)
	else
		acces.Position, retour.Position = UDim2.fromOffset(20, 528 + Ecran.haut), UDim2.fromOffset(20, 596 + Ecran.haut)
	end
	bulle.Position = UDim2.new(0.5, 0, 1, if Ecran.tel then -14 else -120)
	Ecran.panneau(p, 640)
end
Ecran.suivre(ajuster)

-- Les onglets
local ONGLETS = { { "album", "Album" }, { "semaine", "Classement" }, { "style", "Style" }, { "aide", "Coup de main" }, { "options", "Options" } }
local pages, bOnglets = {}, {}
for i, o in ONGLETS do
	bOnglets[o[1]] = bouton(p, 24 + (i - 1) * 178, 18, 170, 48, o[2], 19, CARTE, function()
		onglet = o[1]
		if tactile then p.CanvasPosition = Vector2.zero end
		evAction:FireServer("progres")
		afficher()
	end)
	pages[o[1]] = cadre(p, 0, 80, 1000, 560)
end

---------------------------------------------------------------
-- ALBUM
---------------------------------------------------------------
local tAlbum = texte(pages.album, 28, 0, 460, 30, "", 19, OR, GRAS, true)
for i, r in C.Rares do -- la légende des pastilles
	local x = 470 + (i - 1) * 130
	contour(cadre(pages.album, x, 8, 16, 16, C.RGB(r.couleur), 8), BLANC, 1.5, 0.4)
	texte(pages.album, x + 22, 0, 106, 30, r.nom, 16, DOUX, NORMAL, true)
end
local cartes = {}
for qi, q in C.Quartiers do
	for _, v in q.voitures do
		local k = #cartes
		local c = cadre(pages.album, 28 + k % 5 * 190, 38 + k // 5 * 172, 182, 164, CARTE, 16)
		local carte = { v = v, q = qi, trait = contour(c, TRAIT, 1.5, 0.5), points = {} }
		carte.photo = I.vitrine(c, 8, 8, 166, 84, 12, rgb(206, 218, 234), rgb(112, 130, 158))
		carte.mystere = texte(c, 8, 8, 166, 84, "?", 54, BLANC)
		carte.nom = texte(c, 6, 94, 170, 26, "", 17)
		carte.compte = texte(c, 10, 124, 60, 30, "", 16, DOUX, NORMAL, true)
		for i = 1, #C.Rares do
			local rond = cadre(c, 78 + (i - 1) * 24, 131, 18, 18, CREUX, 9)
			carte.points[i] = { rond = rond, trait = contour(rond, BLANC, 1.5, 1) }
		end
		table.insert(cartes, carte)
	end
end
local photosEnCours = false
local function photos() -- les voitures en 3D, une par une, pour ne jamais figer l'écran
	if photosEnCours then return end
	photosEnCours = true
	for _, c in cartes do
		if not (ouvert and onglet == "album") then break end
		local eu = P and P.album[c.v.nom]
		local pret = A.estPret(c.v.style)
		if I.remplir(c.photo, (if eu then "oui" else "non") .. tostring(pret), function(m)
			local teinte = if eu then C.RGB(c.v.couleur) else rgb(34, 38, 48)
			local _, peinture = A.vehicule(m, c.v.style, teinte, CFrame.identity, c.q >= 4, true)
			if eu then
				A.briller(peinture, teinte, 1, 1)
			else -- pas encore lavée : une silhouette
				for _, x in m:GetDescendants() do
					if x:IsA("BasePart") then x.Color, x.Material, x.Reflectance = teinte, Enum.Material.SmoothPlastic, 0 end
				end
			end
		end) then
			I.cadrer(c.photo, 0.7, 0.22, 1)
			task.wait()
		end
	end
	photosEnCours = false
end
local function montrerAlbum()
	local n, rares = 0, 0
	for _, c in cartes do
		local eu = P.album[c.v.nom]
		c.nom.Text = if eu then c.v.nom else "???"
		c.mystere.Visible = not eu
		c.compte.Text = if eu then "x" .. eu.n else ""
		if eu then n += 1 end
		for i, r in C.Rares do
			local a = eu and table.find(eu.rares, r.cle) ~= nil
			if a then rares += 1 end
			c.points[i].rond.BackgroundColor3 = if a then C.RGB(r.couleur) else CREUX
			c.points[i].trait.Transparency = if a then 0 else 1
		end
		c.trait.Color, c.trait.Transparency = if eu then CYAN else TRAIT, if eu then 0.3 else 0.6
	end
	tAlbum.Text = "Modèles : " .. n .. "/" .. #cartes .. "  •  Rares : " .. rares .. "/" .. #cartes * #C.Rares
	task.spawn(photos)
end

---------------------------------------------------------------
-- CLASSEMENT DE LA SEMAINE
---------------------------------------------------------------
texte(pages.semaine, 28, 0, 560, 30, "MEILLEURS DE LA SEMAINE", 20, OR, GRAS, true)
local rangees = {}
for i = 1, 10 do
	local c = cadre(pages.semaine, 28, 36 + (i - 1) * 50, 560, 46, CARTE, 12)
	local l = { cadre = c, trait = contour(c, CYAN, 2, 1), rang = texte(c, 12, 0, 50, 46, tostring(i), 21, DOUX), nom = texte(c, 74, 0, 280, 46, "", 20, BLANC, GRAS, true), gagne = texte(c, 350, 0, 196, 46, "", 20, OR) }
	if i <= 3 then
		l.rang.Visible = false
		I.icone(c, ({ "medaille_or", "medaille_argent", "medaille_bronze" })[i], 17, 3, 40)
	end
	rangees[i] = l
end
local cMoi = cadre(pages.semaine, 612, 36, 360, 246, CARTE, 18)
contour(cMoi, TRAIT, 1.5, 0.5)
texte(cMoi, 18, 14, 324, 26, "MA SEMAINE", 20, CYAN, GRAS, true)
local tMoi = texte(cMoi, 18, 46, 324, 56, "", 38, OR, GRAS, true)
local tFin = texte(cMoi, 18, 108, 324, 50, "", 18, DOUX, NORMAL, true)
texte(cMoi, 18, 164, 324, 70, "Les 3 premiers portent un titre en or au-dessus de la tête, visible par tout le monde !", 18, BLANC, NORMAL, true)
local function montrerSemaine()
	local s = P.semaine
	for i, l in rangees do
		local x = s.liste[i]
		l.nom.Text = if x then x.nom else "..."
		l.gagne.Text = if x then nombre(x.gagne) .. " $" else ""
		l.trait.Transparency = if x and x.id == joueur.UserId then 0 else 1
	end
	tMoi.Text = nombre(s.moi) .. " $"
	local jours, heures = s.fin // 86400, s.fin % 86400 // 3600
	tFin.Text = "Remise à zéro dans " .. (if jours > 0 then jours .. " j " else "") .. heures .. " h"
end

---------------------------------------------------------------
-- STYLE DU CAMION
---------------------------------------------------------------
local lignes = {}
for i, g in { { "autocollant", "AUTOCOLLANTS" }, { "mousse", "MOUSSES SPÉCIALES" }, { "neon", "NÉONS DU CAMION" } } do
	local x, k = 28 + (i - 1) * 318, 0
	texte(pages.style, x, 0, 306, 30, g[2], 19, OR, GRAS, true)
	for _, item in C.Styles do
		if item.genre ~= g[1] then continue end
		local b = bouton(pages.style, x, 34 + k * 72, 306, 66, "", 18, CARTE, function()
			if not P then return end
			if item.vip and not P.style.eus[item.cle] then
				lignes.pack()
			elseif not P.style.eus[item.cle] and etat.argent < item.prix then
				dire("Il te manque " .. nombre(item.prix - etat.argent) .. " $", nil, 2)
			else
				evAction:FireServer("style", item.cle)
			end
		end)
		local rond = cadre(b, 10, 10, 46, 46, if item.teinte then C.RGB(C.CouleurMousse[item.teinte]) elseif item.couleur then C.RGB(item.couleur) else CREUX, 14)
		if item.motif then
			texte(rond, 0, 0, 46, 46, item.motif, 28)
		elseif item.vip then -- arc-en-ciel
			rond.BackgroundColor3 = BLANC
			local d, points = Instance.new("UIGradient"), {}
			for n = 0, 5 do points[n + 1] = ColorSequenceKeypoint.new(n / 5, Color3.fromHSV(n / 6, 0.8, 1)) end
			d.Color = ColorSequence.new(points)
			d.Parent = rond
		end
		texte(b, 68, 6, 230, 28, item.nom, 18, BLANC, GRAS, true)
		table.insert(lignes, { item = item, b = b, trait = contour(b, TRAIT, 1.5, 0.5), prix = texte(b, 68, 34, 230, 24, "", 16, OR, NORMAL, true) })
		k += 1
	end
end
local cPack = cadre(pages.style, 28, 412, 944, 92, rgb(52, 34, 84), 18)
contour(cPack, rgb(180, 124, 255), 2.5, 0.1)
I.icone(cPack, "couronne", 18, 16, 60)
texte(cPack, 96, 12, 560, 34, "Pack Style VIP", 25, OR, GRAS, true)
texte(cPack, 96, 46, 560, 34, "Mousse arc-en-ciel  •  Néons arc-en-ciel  •  Couronnes", 18, BLANC, NORMAL, true)
local prixPack = "Acheter"
function lignes.pack()
	if C.STYLE.id > 0 then
		if etat.sauvegarde ~= "lecture" then MarketplaceService:PromptProductPurchase(joueur, C.STYLE.id) end
	else
		dire("Bientôt en vente", nil, 2)
	end
end
local bPack = bouton(cPack, 716, 20, 208, 52, "", 21, VERT, function() lignes.pack() end)
if C.STYLE.id > 0 then
	task.spawn(function()
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(C.STYLE.id, Enum.InfoType.Product) end)
		if ok and info and info.PriceInRobux then prixPack = info.PriceInRobux .. " Robux" end
	end)
end
local function montrerStyle()
	local enVente = C.STYLE.id > 0 or RunService:IsStudio()
	for _, l in ipairs(lignes) do
		local eu, mis = P.style.eus[l.item.cle], P.style[l.item.genre] == l.item.cle
		l.b.Visible = eu or not l.item.vip or enVente
		l.prix.Text = if mis then "En place : clique pour enlever" elseif eu then "Clique pour le mettre" elseif l.item.vip then "Pack Style VIP" else nombre(l.item.prix) .. " $"
		l.prix.TextColor3 = if mis then VERT elseif eu then CYAN elseif l.item.vip then rgb(180, 124, 255) elseif etat.argent >= l.item.prix then rgb(120, 230, 150) else OR
		l.trait.Color, l.trait.Thickness, l.trait.Transparency = if mis then VERT else TRAIT, if mis then 3 else 1.5, if mis then 0 else 0.5
	end
	cPack.Visible = enVente and not P.style.eus.arc
	bPack.Text = prixPack
end

---------------------------------------------------------------
-- COUP DE MAIN
---------------------------------------------------------------
texte(pages.aide, 28, 0, 944, 30, "AIDE UN AUTRE LAVEUR", 20, OR, GRAS, true)
texte(pages.aide, 28, 30, 944, 30, "Va le voir, approche-toi de sa voiture : chaque coup de main te rapporte de l'argent.", 18, DOUX, NORMAL, true)
local tPersonne = texte(pages.aide, 28, 200, 944, 60, "Personne ne lave de voiture en ce moment. Invite tes amis !", 22, BLANC)
local voisins = {}
for i = 1, 7 do
	local c = cadre(pages.aide, 28, 70 + (i - 1) * 64, 944, 58, CARTE, 14)
	local x = { cadre = c, nom = texte(c, 20, 0, 300, 58, "", 21, BLANC, GRAS, true), voiture = texte(c, 330, 0, 300, 58, "", 18, CYAN, NORMAL, true), fait = texte(c, 640, 0, 110, 58, "", 20, OR) }
	x.b = bouton(c, 776, 6, 154, 46, "Y aller", 20, VERT, function()
		if x.id then
			montrer(false)
			evAction:FireServer("visiter", x.id)
		end
	end)
	voisins[i] = x
end
local function montrerAide()
	for i, x in voisins do
		local v = P.voisins[i]
		x.cadre.Visible, x.id = v ~= nil, v and v.id
		if v then
			local r = C.RARE[v.rare]
			x.nom.Text, x.voiture.Text, x.fait.Text = v.nom, v.voiture .. (if r then "  •  " .. r.nom else ""), math.floor(v.fait * 100) .. " %"
			x.b.BackgroundColor3 = if etat.phase == "libre" then VERT else GRIS
		end
	end
	tPersonne.Visible = #P.voisins == 0
end

---------------------------------------------------------------
-- OPTIONS
---------------------------------------------------------------
local options = nil
local effets = {}
local function appliquer()
	Ecran.groupe("Bruitages").Volume, Ecran.groupe("Machines").Volume = options.bruits, options.machines
	Ecran.vitesse, Ecran.leger = options.camera, options.allege == true
	UserInputService.MouseDeltaSensitivity = options.camera
	Lighting.GlobalShadows = not Ecran.leger
	for _, e in Lighting:GetChildren() do
		if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") then
			if effets[e] == nil then effets[e] = e.Enabled end
			e.Enabled = effets[e] and not Ecran.leger
		end
	end
end
local function changer(cle, valeur)
	if not options then return end
	options[cle] = valeur
	appliquer()
	evAction:FireServer("options", options)
	afficher()
end
local reglages = {}
for i, o in { { "bruits", "Bruitages", 0, 1, 0.25 }, { "machines", "Machines et ambiance", 0, 1, 0.25 }, { "camera", "Vitesse de la caméra", 0.4, 2, 0.2 } } do
	local c = cadre(pages.options, 28, 8 + (i - 1) * 96, 944, 86, CARTE, 16)
	contour(c, TRAIT, 1.5, 0.5)
	texte(c, 24, 0, 380, 86, o[2], 23, BLANC, GRAS, true)
	local function pas(sens)
		if options then changer(o[1], math.clamp(math.floor((options[o[1]] + sens * o[5]) / o[5] + 0.5) * o[5], o[3], o[4])) end
	end
	bouton(c, 440, 15, 70, 56, "-", 32, GRIS, function() pas(-1) end)
	bouton(c, 850, 15, 70, 56, "+", 32, GRIS, function() pas(1) end)
	local fond = cadre(c, 530, 34, 210, 18, CREUX, 9)
	reglages[i] = { o = o, barre = cadre(fond, 0, 0, 0, 18, CYAN, 9), valeur = texte(c, 750, 0, 90, 86, "", 21, CYAN) }
end
local cLeger = cadre(pages.options, 28, 296, 944, 100, CARTE, 16)
contour(cLeger, TRAIT, 1.5, 0.5)
texte(cLeger, 24, 12, 600, 36, "Qualité des graphismes", 23, BLANC, GRAS, true)
texte(cLeger, 24, 48, 640, 40, "Au maximum dès l'ouverture. Choisis « Léger » seulement si le jeu rame.", 18, DOUX, NORMAL, true)
local bLeger = bouton(cLeger, 730, 22, 190, 56, "", 21, GRIS, function() if options then changer("allege", not options.allege) end end)
local function montrerOptions()
	if not options then return end
	for _, r in reglages do
		local v = options[r.o[1]]
		r.barre.Size = UDim2.fromOffset(210 * math.clamp((v - r.o[3]) / (r.o[4] - r.o[3]), 0, 1), 18)
		r.valeur.Text = math.floor(v * 100 + 0.5) .. " %"
	end
	bLeger.Text, bLeger.BackgroundColor3 = if options.allege then "Léger" else "Maximum", if options.allege then GRIS else VERT
end
texte(pages.options, 28, 402, 944, 28, "Image floue ? Dans le menu de Roblox, Paramètres : mets la qualité graphique en manuel, au maximum.", 18, CYAN, NORMAL, true)
bouton(pages.options, 712, 440, 260, 48, "Revoir l'histoire", 19, BLEU, function()
	if not etat or etat.phase ~= "libre" then return dire("Termine d'abord ta voiture", nil, 3) end
	montrer(false)
	Ecran.histoire()
end)
joueur:GetAttributeChangedSignal("HistoireVue"):Connect(function()
	if options and not options.vu then changer("vu", true) end
end)
texte(pages.options, 28, 440, 640, 28, "Car Wash  •  Version " .. C.VERSION, 18, DOUX, NORMAL, true)
-- Les graphismes restent au maximum : si le jeu rame, on le dit une seule fois, et c'est le joueur qui choisit
do
	local images, depuis, lent, dit = 0, os.clock(), 0, false
	RunService.RenderStepped:Connect(function()
		images += 1
		local t = os.clock()
		if t - depuis < 6 then return end
		local vitesse = images / (t - depuis)
		images, depuis = 0, t
		lent = if vitesse < 22 and etat and etat.phase == "travail" then lent + 1 else 0
		if lent >= 3 and not dit and options and options.allege == nil then
			dit = true
			dire("Le jeu rame ?  •  Choisis « Léger » dans Album, puis Options", nil, 5)
		end
	end)
end

---------------------------------------------------------------
-- MISE À JOUR
---------------------------------------------------------------
local PAGES = { album = montrerAlbum, semaine = montrerSemaine, style = montrerStyle, aide = montrerAide, options = montrerOptions }
function afficher()
	acces.Visible = permis and P ~= nil and not ouvert and not joueur:GetAttribute("Bonus") and (joueur:GetAttribute("Panneau") or "") == ""
	retour.Visible = acces.Visible and etat ~= nil and etat.phase == "libre" and etat.lieu == "client"
	p.Visible = ouvert and permis and P ~= nil
	if not p.Visible then return end
	for nom, page in pages do
		page.Visible = nom == onglet
		bOnglets[nom].BackgroundColor3 = if nom == onglet then BLEU else CARTE
	end
	PAGES[onglet]()
end
function montrer(oui)
	if ouvert == oui then return end
	ouvert = oui
	joueur:SetAttribute("Album", oui) -- les autres écrans ferment leurs panneaux
	if oui then
		if tactile then p.CanvasPosition = Vector2.zero end
		zoom.Scale = 0.85
		TweenService:Create(zoom, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		evAction:FireServer("progres")
	end
	afficher()
end

-- Chez un autre joueur : l'invite « coup de main » sur sa voiture
local invite, finAttente = Instance.new("ProximityPrompt"), 0
invite.Name, invite.ActionText, invite.ObjectText = "CoupDeMain", "Donner un coup de main", ""
invite.HoldDuration, invite.MaxActivationDistance, invite.RequiresLineOfSight, invite.Enabled = 0.5, 20, false, false
invite.Triggered:Connect(function()
	if os.clock() < finAttente then return end
	finAttente = os.clock() + C.AIDE.attente
	invite.Enabled = false
	evAction:FireServer("coupDeMain")
end)
local function suivreVisite()
	local chez = etat and etat.phase == "libre" and etat.lieu == "client" and P and P.chez
	local chantier = chez and workspace:FindFirstChild("Chantiers") and workspace.Chantiers:FindFirstChild(tostring(chez))
	local lavable = chantier and chantier:FindFirstChild("Lavable")
	local vehicule = lavable and lavable:FindFirstChild("Vehicule")
	local corps = vehicule and vehicule:FindFirstChild("peinture")
	invite.Parent = corps or nil
	invite.Enabled = corps ~= nil and os.clock() >= finAttente
end
task.spawn(function()
	while true do
		task.wait(0.5)
		suivreVisite()
	end
end)

-- Les voitures arc-en-ciel changent de couleur sans arrêt
RunService.Heartbeat:Connect(function()
	local dossier = workspace:FindFirstChild("Chantiers")
	for _, d in if dossier then dossier:GetChildren() else {} do
		local lavable = d:FindFirstChild("Lavable")
		if lavable and lavable:GetAttribute("rare") == "arc" then
			local teinte = Color3.fromHSV(os.clock() * 0.12 % 1, 0.85, 1)
			local vehicule = lavable:FindFirstChild("Vehicule")
			for _, x in if vehicule then vehicule:GetChildren() else {} do
				if x.Name == "peinture" then x.Color = teinte:Lerp(rgb(116, 100, 78), 0.6 * (1 - math.clamp(x.Reflectance / 0.25, 0, 1))) end
			end
		end
	end
end)

evEtat.OnClientEvent:Connect(function(nouveau)
	local phaseAvant = etat and etat.phase
	etat = nouveau
	if etat.progres then
		P = etat.progres
		if not options then
			options = table.clone(P.options)
			appliquer()
		end
	end
	if etat.phase == "travail" and phaseAvant ~= "travail" and C.RARE[etat.rare] then
		local r = C.RARE[etat.rare]
		dire("VOITURE RARE : " .. r.nom .. "  •  payée x" .. r.paye, "bravo", 5)
	end
	if etat.phase == "resultat" and phaseAvant and phaseAvant ~= "resultat" then
		local a = etat.resultat.album
		if a then
			dire((if a.complet then "ALBUM COMPLET !" else "Album : " .. a.nom .. (if a.rare then "  •  " .. C.RARE[a.rare].nom else "")) .. "  •  +" .. nombre(a.prime) .. " $", nil, 6)
		end
	end
	afficher()
end)
ReplicatedStorage:WaitForChild("Annonce").OnClientEvent:Connect(function(contenu, bruit) dire(contenu, bruit, 3) end)

-- « Panneau » : ce que montre l'écran principal. "cache" = en trajet ou au travail.
local function suivre()
	local autre = joueur:GetAttribute("Panneau") or "cache"
	permis = autre ~= "cache"
	if autre ~= "" then montrer(false) end
	afficher()
end
joueur:GetAttributeChangedSignal("Panneau"):Connect(suivre)
joueur:GetAttributeChangedSignal("Bonus"):Connect(function()
	if joueur:GetAttribute("Bonus") then montrer(false) end
	afficher()
end)
suivre()
UserInputService.InputBegan:Connect(function(i, dejaUtilise)
	if not dejaUtilise and permis and i.KeyCode == Enum.KeyCode.K then montrer(not ouvert) end
end)
task.spawn(function() -- panneau ouvert : le classement et les voisins restent à jour
	while true do
		task.wait(3)
		if ouvert and (onglet == "aide" or onglet == "semaine") then evAction:FireServer("progres") end
	end
end)
evAction:FireServer("pret")
