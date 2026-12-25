--[[
	Cadeaux  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Cadeaux

	Ce qui fait revenir les joueurs (comme dans les gros jeux Roblox) :
	  🎁 CADEAU GRATUIT : des cadeaux selon le temps de jeu (3, 10, 20, 35, 60 min)
	  📅 SÉRIE DU JOUR  : 1 cadeau par jour, de plus en plus gros jusqu'au jour 7
	  👥 INVITER DES AMIS : invitation Roblox (bonus quand vous jouez ensemble)
	  🔔 M'AVERTIR : notifications Roblox quand il y a du nouveau
	  👪 GROUPE : bonus unique si on rejoint le groupe (si Config.Cadeaux.GroupeId est réglé)
	Les cartes s'affichent à droite du menu. Une pastille rouge « ! » = cadeau prêt.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Cadeaux = remotes:WaitForChild("Cadeaux", 120) :: RemoteFunction

local joueur = Players.LocalPlayer
local hud = joueur:WaitForChild("PlayerGui"):WaitForChild("PartieHUD", 120)
local menu = hud:WaitForChild("Menu", 120) :: Frame

local POLICE = Font.fromEnum(Enum.Font.FredokaOne)
local ROUGE = Color3.fromRGB(225, 30, 45)
local VERT = Color3.fromRGB(50, 170, 90)

local function coins(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function texte(parent: Instance, taille: UDim2, position: UDim2, couleur: Color3, police: Enum.Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = taille
	t.Position = position
	t.BackgroundTransparency = 1
	t.TextColor3 = couleur
	t.Font = police or Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 24
	t.Parent = parent
	return t
end

---------------------------------------------------------------------
-- Les cartes à droite du menu
---------------------------------------------------------------------
-- (rangées dans la colonne de droite du menu, entre « EN DIRECT » et l'offre exclusive)
local colonne = Instance.new("Frame")
colonne.Name = "Cadeaux"
colonne.LayoutOrder = 3
colonne.Size = UDim2.new(1, 0, 0, 0)
colonne.AutomaticSize = Enum.AutomaticSize.Y
colonne.BackgroundTransparency = 1
colonne.ZIndex = 22
colonne.Parent = menu:WaitForChild("ColonneDroite", 120)
local dispo = Instance.new("UIListLayout")
dispo.Padding = UDim.new(0, 8)
dispo.SortOrder = Enum.SortOrder.LayoutOrder
dispo.Parent = colonne

local function carte(ordre: number, icone: string, titre: string, couleur: Color3?): (TextButton, TextLabel, Frame)
	local b = Instance.new("TextButton")
	b.LayoutOrder = ordre
	b.Size = UDim2.new(1, 0, 0, 60)
	b.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	b.BackgroundTransparency = 0.05
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 23
	b.Parent = colonne
	coins(b, 4)
	local bord = Instance.new("UIStroke")
	bord.Color = Color3.fromRGB(60, 60, 70)
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = b
	local fondIcone = Instance.new("Frame")
	fondIcone.Size = UDim2.fromOffset(44, 44)
	fondIcone.Position = UDim2.new(0, 8, 0.5, -22)
	fondIcone.BackgroundColor3 = Color3.new(1, 1, 1)
	local teinte = couleur or Color3.fromRGB(120, 120, 140)
	local degradeIcone = Instance.new("UIGradient") -- pastille colorée, style bonbon
	degradeIcone.Color = ColorSequence.new(teinte:Lerp(Color3.new(1, 1, 1), 0.35), teinte:Lerp(Color3.new(0, 0, 0), 0.15))
	degradeIcone.Rotation = 90
	degradeIcone.Parent = fondIcone
	local contourIcone = Instance.new("UIStroke")
	contourIcone.Color = Color3.new(1, 1, 1)
	contourIcone.Transparency = 0.55
	contourIcone.Thickness = 2
	contourIcone.Parent = fondIcone
	fondIcone.ZIndex = 24
	fondIcone.Parent = b
	coins(fondIcone, 4)
	local i = texte(fondIcone, UDim2.new(1, -10, 1, -10), UDim2.new(0, 5, 0, 5), Color3.new(1, 1, 1))
	i.TextXAlignment = Enum.TextXAlignment.Center
	i.Text = icone
	i.ZIndex = 25
	local image = Config.ImageIcone(icone)
	if image then
		i.Visible = false
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -14, 1, -14)
		img.Position = UDim2.fromOffset(7, 7)
		img.BackgroundTransparency = 1
		Config.PoserIcone(img, image)
		img.ZIndex = 25
		img.Parent = fondIcone
	end
	local t = texte(b, UDim2.new(1, -70, 0, 22), UDim2.new(0, 62, 0, 9), Color3.new(1, 1, 1))
	t.FontFace = POLICE
	t.Text = titre
	local sous = texte(b, UDim2.new(1, -70, 0, 16), UDim2.new(0, 62, 0, 34), Color3.fromRGB(190, 190, 200), Enum.Font.GothamMedium)
	-- Pastille rouge « ! »
	local pastille = Instance.new("Frame")
	pastille.AnchorPoint = Vector2.new(0.5, 0.5)
	pastille.Size = UDim2.fromOffset(16, 16)
	pastille.Position = UDim2.new(1, -4, 0, 4)
	pastille.BackgroundColor3 = Color3.fromRGB(240, 40, 50)
	pastille.Visible = false
	pastille.ZIndex = 26
	pastille.Parent = b
	coins(pastille, 8)
	local e = Instance.new("UIScale")
	e.Parent = b
	b.MouseEnter:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1.04 }):Play()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(38, 38, 46) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1 }):Play()
		TweenService:Create(b, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(20, 20, 24) }):Play()
	end)
	-- La pastille « respire »
	task.spawn(function()
		while b.Parent do
			if pastille.Visible then
				TweenService:Create(pastille, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Size = UDim2.fromOffset(20, 20) }):Play()
				task.wait(0.5)
				TweenService:Create(pastille, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Size = UDim2.fromOffset(16, 16) }):Play()
			end
			task.wait(0.5)
		end
	end)
	return b, sous, pastille
end

local carteCadeau, sousCadeau, pastilleCadeau = carte(1, "🎁", "Cadeau gratuit", Color3.fromRGB(170, 70, 255))
local carteSerie, sousSerie, pastilleSerie = carte(2, "📅", "Série du jour", Color3.fromRGB(0, 200, 170))
local carteAmis, sousAmis = carte(3, "👥", "Inviter des amis", Color3.fromRGB(50, 140, 255))
-- 👥 +10 % de pièces par ami présent (comme dans Car Wash)
local function majAmis()
	local n = tonumber(joueur:GetAttribute("AmisIci")) or 0
	local pct = Config.Cadeaux.BonusAmisPourcent or 10
	sousAmis.Text = if n > 0
		then ("%d ami%s ici : +%d %% 💰"):format(n, if n > 1 then "s" else "", math.min(n, Config.Cadeaux.AmisMax or 4) * pct)
		else ("+%d %% de pièces par ami"):format(pct)
end
majAmis()
joueur:GetAttributeChangedSignal("AmisIci"):Connect(majAmis)
local carteNotif, sousNotif = carte(4, "🔔", "M'avertir", Color3.fromRGB(255, 190, 0))
sousNotif.Text = "Ne rate aucune mise à jour"
local carteGroupe, sousGroupe, pastilleGroupe = carte(5, "👪", "Rejoins le groupe", Color3.fromRGB(40, 210, 100))
sousGroupe.Text = ("+%d 💰 une seule fois"):format(Config.Cadeaux.BonusGroupe or 500)
carteGroupe.Visible = false
local carteCodes, sousCodes = carte(6, "🎟️", "Codes", Color3.fromRGB(255, 120, 40))
sousCodes.Text = "Entre un code cadeau"

---------------------------------------------------------------------
-- Le panneau qui détaille les cadeaux
---------------------------------------------------------------------
local panneau = Instance.new("Frame")
panneau.Name = "PageCadeaux"
panneau.AnchorPoint = Vector2.new(0.5, 0.5)
panneau.Size = UDim2.fromScale(1, 1) -- page entière
panneau.Position = UDim2.fromScale(0.5, 0.5)
panneau.BackgroundColor3 = Color3.new(1, 1, 1)
panneau.BackgroundTransparency = 0.03
panneau.Visible = false
panneau.ZIndex = 40
panneau.Parent = menu
local degradePage = Instance.new("UIGradient")
degradePage.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 14)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(16, 14, 20)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 12, 20)),
})
degradePage.Rotation = 25
degradePage.Parent = panneau
local margesPage = Instance.new("UIPadding")
margesPage.PaddingLeft = UDim.new(0.12, 0)
margesPage.PaddingRight = UDim.new(0.12, 0)
margesPage.PaddingTop = UDim.new(0, 40)
margesPage.PaddingBottom = UDim.new(0, 30)
margesPage.Parent = panneau
local lisere = Instance.new("Frame")
lisere.Size = UDim2.new(0, 140, 0, 5)
lisere.Position = UDim2.new(0, 20, 0, 62)
lisere.BackgroundColor3 = ROUGE
lisere.BorderSizePixel = 0
lisere.ZIndex = 41
lisere.Parent = panneau
local titrePanneau = texte(panneau, UDim2.new(1, -220, 0, 50), UDim2.new(0, 20, 0, 6), Color3.new(1, 1, 1))
titrePanneau.FontFace = POLICE
titrePanneau.ZIndex = 41
local fermer = Instance.new("TextButton")
fermer.AnchorPoint = Vector2.new(1, 0)
fermer.Size = UDim2.fromOffset(150, 46)
fermer.Position = UDim2.new(1, -10, 0, 8)
fermer.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
fermer.TextColor3 = Color3.new(1, 1, 1)
fermer.Font = Enum.Font.FredokaOne
fermer.TextSize = 20
fermer.Text = "← RETOUR"
fermer.ZIndex = 42
fermer.Parent = panneau
coins(fermer, 6)
fermer.Activated:Connect(function()
	panneau.Visible = false
end)
local liste = Instance.new("Frame")
liste.Size = UDim2.new(1, -40, 1, -110)
liste.Position = UDim2.new(0, 20, 0, 96)
liste.BackgroundTransparency = 1
liste.ZIndex = 41
liste.Parent = panneau
local dispoListe = Instance.new("UIGridLayout")
dispoListe.CellPadding = UDim2.fromOffset(8, 8)
dispoListe.SortOrder = Enum.SortOrder.LayoutOrder
dispoListe.Parent = liste

local etat: any = nil
local vue = "" -- "temps", "serie" ou "tout" (après le tuto)
local remplir: () -> () -- (définie plus bas)

local function formatTemps(s: number): string
	return ("%d:%02d"):format(s // 60, s % 60)
end

-- Les cadeaux de TEMPS DE JEU (dans un conteneur avec une grille)
local function construireTemps(conteneur: Instance)
	for i, c in ipairs(etat.temps or {}) do
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.BackgroundColor3 = if c.pret then VERT elseif c.pris then Color3.fromRGB(30, 30, 36) else Color3.fromRGB(26, 26, 32)
		b.AutoButtonColor = c.pret
		b.Text = ""
		b.ZIndex = 42
		b.Parent = conteneur
		coins(b, 4)
		local t = texte(b, UDim2.new(0.6, 0, 0, 24), UDim2.new(0, 14, 0, 8), Color3.new(1, 1, 1))
		t.FontFace = POLICE
		t.Text = c.texte
		t.ZIndex = 43
		local sous = texte(b, UDim2.new(0.6, 0, 0, 16), UDim2.new(0, 14, 0, 34), Color3.fromRGB(200, 200, 210), Enum.Font.GothamMedium)
		sous.Text = ("Après %d min de jeu"):format(c.minutes)
		sous.ZIndex = 43
		local d = texte(b, UDim2.new(0.35, 0, 0, 26), UDim2.new(0.62, 0, 0, 16), Color3.new(1, 1, 1))
		d.TextXAlignment = Enum.TextXAlignment.Right
		d.Text = if c.pris then "✔ PRIS" elseif c.pret then "RÉCUPÉRER" else "⏳ " .. formatTemps(c.reste)
		d.ZIndex = 43
		if c.pret then
			b.Activated:Connect(function()
				etat = Cadeaux:InvokeServer("temps", i)
				remplir()
			end)
		end
	end
end

-- La SÉRIE DU JOUR (7 jours, le jour 7 = le gros cadeau)
local function construireSerie(conteneur: Instance)
	for i, c in ipairs(Config.Cadeaux.Serie or {}) do
		local aujourdhui = i == etat.serieJour
		local passe = i < (etat.serieJour or 1) or (aujourdhui and not etat.seriePrete)
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.BackgroundColor3 = if aujourdhui and etat.seriePrete then ROUGE elseif passe then VERT
			elseif i == #Config.Cadeaux.Serie then Color3.fromRGB(120, 85, 10) else Color3.fromRGB(28, 28, 34)
		b.AutoButtonColor = aujourdhui and etat.seriePrete
		b.Text = ""
		b.ZIndex = 42
		b.Parent = conteneur
		coins(b, 4)
		local j = texte(b, UDim2.new(1, -10, 0, 20), UDim2.new(0, 5, 0, 8), Color3.new(1, 1, 1))
		j.TextXAlignment = Enum.TextXAlignment.Center
		j.FontFace = POLICE
		j.Text = if i == #Config.Cadeaux.Serie then "🏆 JOUR " .. i else "JOUR " .. i
		j.ZIndex = 43
		local ic = texte(b, UDim2.new(1, -10, 0.25, 0), UDim2.new(0, 5, 0, 32), Color3.new(1, 1, 1))
		ic.TextXAlignment = Enum.TextXAlignment.Center
		ic.Text = if passe then "✔" elseif c.Tours then "🎡" else "💰"
		ic.ZIndex = 43
		if c.Pieces and c.Tours then
			-- (2 cadeaux : une ligne chacun. Sur une seule ligne coupée en deux, les icônes 💰 🎡
			-- se posaient par-dessus le texte)
			local t1 = texte(b, UDim2.new(1, -10, 0.17, 0), UDim2.new(0, 5, 0.58, 0), Color3.fromRGB(230, 230, 235), Enum.Font.FredokaOne)
			t1.TextXAlignment = Enum.TextXAlignment.Center
			t1.Text = ("%d 💰"):format(c.Pieces)
			t1.ZIndex = 43
			local t2 = texte(b, UDim2.new(1, -10, 0.17, 0), UDim2.new(0, 5, 0.78, 0), Color3.fromRGB(230, 230, 235), Enum.Font.FredokaOne)
			t2.TextXAlignment = Enum.TextXAlignment.Center
			t2.Text = ("+%d 🎡"):format(c.Tours)
			t2.ZIndex = 43
		else
			local t = texte(b, UDim2.new(1, -10, 0.3, 0), UDim2.new(0, 5, 0.6, 0), Color3.fromRGB(230, 230, 235), Enum.Font.FredokaOne)
			t.TextXAlignment = Enum.TextXAlignment.Center
			t.TextWrapped = true
			t.Text = Config.TexteCadeau(c)
			t.ZIndex = 43
		end
		if aujourdhui and etat.seriePrete then
			b.Activated:Connect(function()
				etat = Cadeaux:InvokeServer("serie")
				remplir()
			end)
		end
	end
end

-- ⚡ JACKPOT DIRECT (payant) : tous les jours restants de la série tout de suite
local function boutonJackpot(conteneur: Instance, position: UDim2, taille: UDim2)
	local serie = Config.Cadeaux.Serie or {}
	local debut = if etat.seriePrete then (etat.serieJour or 1) else (etat.serieJour or 1) + 1
	local pieces, tours = 0, 0
	for i = debut, #serie do
		pieces += serie[i].Pieces or 0
		tours += serie[i].Tours or 0
	end
	if pieces == 0 and tours == 0 then
		return -- (série déjà complète)
	end
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = position
	b.BackgroundColor3 = Color3.fromRGB(255, 190, 30)
	b.Text = ""
	b.ZIndex = 42
	b.Parent = conteneur
	coins(b, 8)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(Color3.fromRGB(255, 225, 90), Color3.fromRGB(255, 150, 20))
	degrade.Rotation = 90
	degrade.Parent = b
	local t = texte(b, UDim2.new(0.62, 0, 0.5, 0), UDim2.new(0, 14, 0.08, 0), Color3.fromRGB(40, 25, 0))
	t.FontFace = POLICE
	t.Text = "⚡ JACKPOT DIRECT"
	t.ZIndex = 43
	local s = texte(b, UDim2.new(0.62, 0, 0.32, 0), UDim2.new(0, 14, 0.58, 0), Color3.fromRGB(70, 45, 0), Enum.Font.GothamBold)
	s.Text = ("Tous les jours restants d'un coup : %s"):format(Config.TexteCadeau({ Pieces = if pieces > 0 then pieces else nil, Tours = if tours > 0 then tours else nil }))
	s.ZIndex = 43
	local prix = texte(b, UDim2.new(0.3, 0, 0.6, 0), UDim2.new(0.68, 0, 0.2, 0), Color3.fromRGB(40, 25, 0))
	prix.FontFace = POLICE
	prix.TextXAlignment = Enum.TextXAlignment.Right
	prix.Text = Config.Cadeaux.PrixJackpot or "R$ 49"
	prix.ZIndex = 43
	b.Activated:Connect(function()
		local id = Config.Cadeaux.ProduitJackpot or 0
		if id ~= 0 then
			game:GetService("MarketplaceService"):PromptProductPurchase(joueur, id)
		else
			pcall(function() -- (pas encore de produit Roblox : gratuit dans Studio pour tester)
				remotes:WaitForChild("Acheter", 120):InvokeServer({ type = "test", nom = "JackpotSerie" })
			end)
			etat = Cadeaux:InvokeServer("etat")
			remplir()
		end
	end)
end

local function grille(nom: string, position: UDim2, taille: UDim2, cellule: UDim2): Frame
	local f = Instance.new("Frame")
	f.Name = nom
	f.Position = position
	f.Size = taille
	f.BackgroundTransparency = 1
	f.ZIndex = 41
	f.Parent = liste
	local g = Instance.new("UIGridLayout")
	g.CellPadding = UDim2.fromOffset(8, 8)
	g.CellSize = cellule
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	return f
end

remplir = function()
	for _, e in ipairs(liste:GetChildren()) do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
	if not etat then
		return
	end
	dispoListe.Parent = if vue == "temps" then liste else nil
	if vue == "temps" then
		titrePanneau.Text = "CADEAUX"
		dispoListe.CellSize = UDim2.new(1, 0, 0, 70)
		construireTemps(liste)
	elseif vue == "serie" then
		titrePanneau.Text = ("SÉRIE · JOUR %d"):format(etat.serieJour or 1)
		construireSerie(grille("Serie", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 170), UDim2.new(1 / 7, -7, 0, 170)))
		boutonJackpot(liste, UDim2.new(0, 0, 0, 186), UDim2.new(1, 0, 0, 66))
	else
		-- APRÈS LE TUTO : tout ce qu'on peut gagner en jouant, sur une seule page
		titrePanneau.Text = "🎁 CE QUE TU PEUX GAGNER"
		local t1 = texte(liste, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 0), Color3.fromRGB(0, 220, 180))
		t1.FontFace = POLICE
		t1.Text = "📅 SÉRIE DU JOUR · reviens chaque jour, le jour 7 est énorme"
		t1.ZIndex = 42
		construireSerie(grille("Serie", UDim2.new(0, 0, 0, 30), UDim2.new(1, 0, 0, 130), UDim2.new(1 / 7, -7, 0, 130)))
		boutonJackpot(liste, UDim2.new(0, 0, 0, 170), UDim2.new(1, 0, 0, 62))
		local t2 = texte(liste, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 246), Color3.fromRGB(190, 120, 255))
		t2.FontFace = POLICE
		t2.Text = "🎁 CADEAUX EN JOUANT · plus tu restes, plus c'est gros"
		t2.ZIndex = 42
		construireTemps(grille("Temps", UDim2.new(0, 0, 0, 276), UDim2.new(1, 0, 1, -276), UDim2.new(0.5, -4, 0, 64)))
	end
end

local function ouvrir(v: string)
	vue = v
	-- Une seule page à la fois : on ferme le magasin, la roue, l'aperçu
	for _, nom in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageClassement" }) do
		local autre = menu:FindFirstChild(nom)
		if autre and autre:IsA("GuiObject") then
			autre.Visible = false
		end
	end
	panneau.Visible = true
	-- La page arrive en glissant depuis la droite
	panneau.Position = UDim2.fromScale(1.5, 0.5)
	TweenService:Create(panneau, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	lisere.Size = UDim2.new(0, 0, 0, 5)
	TweenService:Create(lisere, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(0, 140, 0, 5) }):Play()
	task.spawn(function()
		etat = Cadeaux:InvokeServer("etat")
		remplir()
	end)
	remplir()
end
carteCadeau.Activated:Connect(function()
	ouvrir("temps")
end)
carteSerie.Activated:Connect(function()
	ouvrir("serie")
end)
carteAmis.Activated:Connect(function()
	pcall(function()
		SocialService:PromptGameInvite(joueur)
	end)
end)
carteNotif.Activated:Connect(function()
	local ok = pcall(function()
		local ens = game:GetService("ExperienceNotificationService")
		if ens:CanPromptOptInAsync() then
			ens:PromptOptIn()
		end
	end)
	sousNotif.Text = if ok then "✔ Merci ! Tu seras averti" else "Pas disponible ici"
end)
---------------------------------------------------------------------
-- 🎟️ CODES CADEAUX : une petite fenêtre avec une zone de texte
---------------------------------------------------------------------
local fenetreCode = Instance.new("Frame")
fenetreCode.Name = "FenetreCode"
fenetreCode.AnchorPoint = Vector2.new(0.5, 0.5)
fenetreCode.Size = UDim2.fromOffset(340, 190)
fenetreCode.Position = UDim2.fromScale(0.5, 0.5)
fenetreCode.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
fenetreCode.Visible = false
fenetreCode.ZIndex = 60
fenetreCode.Parent = menu
coins(fenetreCode, 10)
local bordCode = Instance.new("UIStroke")
bordCode.Color = Color3.fromRGB(255, 120, 40)
bordCode.Thickness = 2
bordCode.Parent = fenetreCode
local titreCode = texte(fenetreCode, UDim2.new(1, -60, 0, 32), UDim2.fromOffset(16, 12), Color3.new(1, 1, 1))
titreCode.FontFace = POLICE
titreCode.Text = "🎟️ CODE CADEAU"
titreCode.ZIndex = 61
local fermerCode = Instance.new("TextButton")
fermerCode.Size = UDim2.fromOffset(36, 36)
fermerCode.Position = UDim2.new(1, -46, 0, 10)
fermerCode.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
fermerCode.TextColor3 = Color3.new(1, 1, 1)
fermerCode.Font = Enum.Font.FredokaOne
fermerCode.TextSize = 20
fermerCode.Text = "X"
fermerCode.ZIndex = 61
fermerCode.Parent = fenetreCode
coins(fermerCode, 6)
local zoneCode = Instance.new("TextBox")
zoneCode.Size = UDim2.new(1, -32, 0, 44)
zoneCode.Position = UDim2.fromOffset(16, 54)
zoneCode.BackgroundColor3 = Color3.fromRGB(35, 35, 44)
zoneCode.TextColor3 = Color3.new(1, 1, 1)
zoneCode.PlaceholderText = "Ton code ici"
zoneCode.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
zoneCode.Font = Enum.Font.FredokaOne
zoneCode.TextSize = 22
zoneCode.Text = ""
zoneCode.ClearTextOnFocus = false
zoneCode.ZIndex = 61
zoneCode.Parent = fenetreCode
coins(zoneCode, 6)
local valider = Instance.new("TextButton")
valider.Size = UDim2.new(0, 110, 0, 40)
valider.Position = UDim2.new(1, -126, 0, 108)
valider.BackgroundColor3 = VERT
valider.TextColor3 = Color3.new(1, 1, 1)
valider.Font = Enum.Font.FredokaOne
valider.TextSize = 20
valider.Text = "OK"
valider.ZIndex = 61
valider.Parent = fenetreCode
coins(valider, 6)
local reponseCode = texte(fenetreCode, UDim2.new(1, -160, 0, 40), UDim2.fromOffset(16, 108), Color3.fromRGB(220, 220, 230), Enum.Font.GothamMedium)
reponseCode.TextWrapped = true
reponseCode.Text = ""
reponseCode.ZIndex = 61
local enCours = false
local function envoyerCode()
	if enCours or zoneCode.Text == "" then
		return
	end
	enCours = true
	reponseCode.Text = "…"
	local ok, r = pcall(function()
		return Cadeaux:InvokeServer("code", zoneCode.Text)
	end)
	if ok and r then
		etat = r
		reponseCode.Text = r.reponseCode or ""
		if r.reponseCode and string.sub(r.reponseCode, 1, 4) == "🎁" then
			zoneCode.Text = ""
		end
	else
		reponseCode.Text = "Réessaie dans un instant"
	end
	task.wait(0.4)
	enCours = false
end
valider.Activated:Connect(envoyerCode)
zoneCode.FocusLost:Connect(function(entree)
	if entree then
		envoyerCode()
	end
end)
fermerCode.Activated:Connect(function()
	fenetreCode.Visible = false
end)
carteCodes.Activated:Connect(function()
	reponseCode.Text = ""
	fenetreCode.Visible = true
end)

carteGroupe.Activated:Connect(function()
	if (Config.Cadeaux.GroupeId or 0) ~= 0 then
		pcall(function()
			game:GetService("GroupService"):PromptJoinAsync(Config.Cadeaux.GroupeId)
		end)
		task.wait(1)
		etat = Cadeaux:InvokeServer("groupe")
	end
end)

---------------------------------------------------------------------
-- Mise à jour toutes les secondes (compte à rebours, pastilles)
---------------------------------------------------------------------
task.spawn(function()
	local depuis = 0
	while true do
		if menu.Visible then
			depuis += 1
			if not etat or depuis >= 15 then
				depuis = 0
				local ok, r = pcall(function()
					return Cadeaux:InvokeServer("etat")
				end)
				if ok and r then
					etat = r
				end
			elseif etat then
				for _, c in ipairs(etat.temps or {}) do
					if c.reste > 0 then
						c.reste -= 1
						if c.reste == 0 and not c.pris then
							c.pret = true
						end
					end
				end
			end
			if etat then
				local prochain = nil
				local pret = false
				for _, c in ipairs(etat.temps or {}) do
					if c.pret then
						pret = true
					elseif not c.pris and not prochain then
						prochain = c
					end
				end
				pastilleCadeau.Visible = pret
				sousCadeau.Text = if pret then "Prêt à récupérer !" elseif prochain then ("Prochain dans %s"):format(formatTemps(prochain.reste)) else "Tout récupéré, bravo !"
				pastilleSerie.Visible = etat.seriePrete == true
				sousSerie.Text = if etat.seriePrete then ("Jour %d · cadeau prêt !"):format(etat.serieJour or 1) else ("Jour %d · reviens demain"):format(etat.serieJour or 1)
				carteGroupe.Visible = etat.groupe == true
				pastilleGroupe.Visible = etat.groupe == true
				if panneau.Visible and vue == "temps" then
					remplir()
				end
			end
		end
		task.wait(1)
	end
end)

-- Achat terminé (Jackpot direct…) : la page se met à jour toute seule
remotes:WaitForChild("ProfilMisAJour", 120).OnClientEvent:Connect(function()
	if panneau.Visible then
		task.spawn(function()
			etat = Cadeaux:InvokeServer("etat")
			remplir()
		end)
	end
end)

-- Juste après le tuto : on montre tout ce qu'on peut gagner (au lieu du menu nu)
joueur:GetAttributeChangedSignal("MontrerRecompenses"):Connect(function()
	if not joueur:GetAttribute("MontrerRecompenses") then
		return
	end
	joueur:SetAttribute("MontrerRecompenses", nil)
	local debut = os.clock()
	while not menu.Visible and os.clock() - debut < 8 do
		task.wait(0.1)
	end
	if menu.Visible then
		ouvrir("tout")
	end
end)

-- ❤️ FAVORI : après quelques minutes de jeu, Roblox propose (UNE fois par session) d'ajouter
-- le jeu aux favoris. Pas de récompense (interdit par Roblox), et jamais pendant une manche
-- ou le tuto. Les favoris aident le jeu à remonter dans les recherches et les recommandations.
task.spawn(function()
	task.wait((Config.MinutesAvantFavori or 12) * 60)
	local AvatarEditorService = game:GetService("AvatarEditorService")
	local okLu, dejaFavori = pcall(function()
		return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset)
	end)
	if okLu and dejaFavori then
		return
	end
	-- (on attend un moment calme : pas en manche, pas au tuto, pas en recherche)
	-- (et pas pendant le podium / les stats de fin : il faut 2 vérifications calmes de suite)
	-- La fenêtre de Roblox bloque les clics un moment AVANT de s'afficher : on la propose donc
	-- seulement en conduite libre, menu fermé (au clavier, on ne clique pas). Sur téléphone
	-- (écran tactile sans clavier), jamais automatiquement : elle bloquerait les boutons de conduite.
	local UIS = game:GetService("UserInputService")
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		return
	end
	local function menuOuvert(): boolean
		local hud = joueur.PlayerGui:FindFirstChild("PartieHUD")
		local menu = hud and hud:FindFirstChild("Menu")
		return (menu ~= nil and (menu :: GuiObject).Visible) or joueur:GetAttribute("MenuGarage") == true
	end
	local function enConduiteLibre(): boolean
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		local siege = h and h.SeatPart
		return siege ~= nil and siege.Parent ~= nil and siege.Parent:GetAttribute("KartType") ~= nil
	end
	local limite = os.clock() + 20 * 60
	local calme = 0
	while os.clock() < limite do
		if not joueur:GetAttribute("Role") and not joueur:GetAttribute("EnTuto") and not joueur:GetAttribute("Pret")
			and not joueur:GetAttribute("Arrete") and not joueur:GetAttribute("EnCeremonie") and not joueur:GetAttribute("EnSalle")
			and not joueur:GetAttribute("CacherBoutons") and not menuOuvert() and enConduiteLibre() then
			calme += 1
			if calme >= 2 then
				break
			end
		else
			calme = 0
		end
		task.wait(5)
	end
	if os.clock() < limite then
		pcall(function()
			AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
		end)
	end
end)
