--[[
	Tutoriel  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Tutoriel

	Le tuto se fait DIRECTEMENT SUR LA PISTE, au volant, en 3 étapes :
	  1. ACCÉLÈRE ET TOURNE   (rouler un peu)
	  2. DRIFTE !             (un drift qui atteint ⭐)
	  3. BOOST !              (relâche le drift : les étoiles donnent un boost)
	Il se lance tout seul à la 1re venue : le serveur pose un kart dans le PARKING P1 du mall
	(petit circuit à part, script ParkingTuto) et une petite carte en haut de l'écran guide le joueur : les touches
	s'allument quand on appuie, la barre se remplit, ✔ et confettis à chaque étape.
	Au lobby, on revient au garage à la fin.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)

local joueur = Players.LocalPlayer
local K = Enum.KeyCode
local TACTILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local ROUGE = Color3.fromRGB(225, 30, 45)
local VERT = Color3.fromRGB(70, 230, 120)
local OR = Color3.fromRGB(255, 205, 80)
local POLICE_TITRE = Font.fromEnum(Enum.Font.FredokaOne)

local function enfoncee(touches: { Enum.KeyCode }): boolean
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	for _, t in ipairs(touches) do
		if UserInputService:IsKeyDown(t) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------
-- L'interface : une carte en haut de l'écran (ne cache pas la piste)
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "TutoGoldenMall"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 60
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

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
	t.Text = ""
	t.Parent = parent
	return t
end

local carte = Instance.new("Frame")
carte.AnchorPoint = Vector2.new(0.5, 0)
carte.Size = UDim2.new(0.9, 0, 0, 150)
carte.Position = UDim2.new(0.5, 0, 0, 58)
carte.BackgroundColor3 = Color3.new(1, 1, 1)
carte.BackgroundTransparency = 0.1
carte.Parent = gui
coins(carte, 12)
local tailleMax = Instance.new("UISizeConstraint")
tailleMax.MaxSize = Vector2.new(540, 150)
tailleMax.Parent = carte
local degradeCarte = Instance.new("UIGradient") -- verre fumé
degradeCarte.Color = ColorSequence.new(Color3.fromRGB(42, 42, 52), Color3.fromRGB(10, 10, 14))
degradeCarte.Rotation = 90
degradeCarte.Parent = carte
local bordCarte = Instance.new("UIStroke")
bordCarte.Color = Color3.new(1, 1, 1)
bordCarte.Transparency = 0.85
bordCarte.Thickness = 1
bordCarte.Parent = carte
local echelleCarte = Instance.new("UIScale")
echelleCarte.Parent = carte

-- Bande rouge à gauche (elle « respire »)
local bande = Instance.new("Frame")
bande.Size = UDim2.new(0, 6, 1, -24)
bande.Position = UDim2.new(0, 12, 0, 12)
bande.BackgroundColor3 = ROUGE
bande.BorderSizePixel = 0
bande.Parent = carte
coins(bande, 3)

-- Pastilles des 3 étapes (en haut à droite)
local pastilles = {}
for i = 1, 3 do
	local p = Instance.new("TextLabel")
	p.Size = UDim2.fromOffset(26, 26)
	p.Position = UDim2.new(1, -18 - (4 - i) * 32, 0, 14)
	p.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	p.TextColor3 = Color3.new(1, 1, 1)
	p.Font = Enum.Font.FredokaOne
	p.TextScaled = true
	p.Text = tostring(i)
	p.Parent = carte
	coins(p, 13)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 5)
	marge.PaddingBottom = UDim.new(0, 5)
	marge.Parent = p
	pastilles[i] = p
end

local surtitre = texte(carte, UDim2.new(0.6, 0, 0, 16), UDim2.new(0, 30, 0, 14), Color3.fromRGB(255, 120, 130), Enum.Font.FredokaOne)
local titre = texte(carte, UDim2.new(1, -150, 0, 38), UDim2.new(0, 30, 0, 32), Color3.new(1, 1, 1))
titre.FontFace = POLICE_TITRE
local consigne = texte(carte, UDim2.new(1, -60, 0, 18), UDim2.new(0, 30, 0, 74), Color3.fromRGB(205, 205, 215), Enum.Font.GothamMedium)

-- Les touches (elles s'allument quand on appuie)
local rangeeTouches = Instance.new("Frame")
rangeeTouches.AnchorPoint = Vector2.new(1, 0)
rangeeTouches.Size = UDim2.new(0.45, 0, 0, 32)
rangeeTouches.Position = UDim2.new(1, -18, 0, 102)
rangeeTouches.BackgroundTransparency = 1
rangeeTouches.Parent = carte
local dispoTouches = Instance.new("UIListLayout")
dispoTouches.FillDirection = Enum.FillDirection.Horizontal
dispoTouches.HorizontalAlignment = Enum.HorizontalAlignment.Right
dispoTouches.Padding = UDim.new(0, 5)
dispoTouches.Parent = rangeeTouches

-- La barre de progression (avec un reflet qui défile)
local fondBarre = Instance.new("Frame")
fondBarre.Size = UDim2.new(0.5, -30, 0, 10)
fondBarre.Position = UDim2.new(0, 30, 0, 106)
fondBarre.BackgroundColor3 = Color3.fromRGB(45, 45, 54)
fondBarre.BorderSizePixel = 0
fondBarre.Parent = carte
coins(fondBarre, 5)
local barre = Instance.new("Frame")
barre.Size = UDim2.fromScale(0, 1)
barre.BackgroundColor3 = ROUGE
barre.BorderSizePixel = 0
barre.Parent = fondBarre
coins(barre, 5)
local lueur = Instance.new("UIGradient")
lueur.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0),
	NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(0.55, 0), NumberSequenceKeypoint.new(1, 0),
})
lueur.Parent = barre
local pourcentage = texte(carte, UDim2.new(0, 60, 0, 14), UDim2.new(0, 30, 0, 122), Color3.fromRGB(170, 170, 180), Enum.Font.FredokaOne)

-- « PASSER » : en haut à droite de l'écran (pas sur la carte : il cachait les touches)
local boutonPasser = Instance.new("TextButton")
boutonPasser.AnchorPoint = Vector2.new(1, 0)
boutonPasser.Size = UDim2.new(0, 150, 0, 36)
boutonPasser.Position = UDim2.new(1, -16, 0, 12)
boutonPasser.BackgroundTransparency = 0.15
boutonPasser.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
boutonPasser.TextColor3 = Color3.new(1, 1, 1)
boutonPasser.Font = Enum.Font.FredokaOne
boutonPasser.TextScaled = true
boutonPasser.Text = "PASSER LE TUTO  ›"
boutonPasser.Visible = false
boutonPasser.ZIndex = 5
boutonPasser.Parent = gui
coins(boutonPasser, 8)
local margePasser = Instance.new("UIPadding")
margePasser.PaddingTop = UDim.new(0, 7)
margePasser.PaddingBottom = UDim.new(0, 7)
margePasser.PaddingLeft = UDim.new(0, 8)
margePasser.PaddingRight = UDim.new(0, 8)
margePasser.Parent = boutonPasser
do
	local trait = Instance.new("UIStroke")
	trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	trait.Color = Color3.fromRGB(120, 120, 135)
	trait.Parent = boutonPasser
	-- (visible en même temps que la carte du tuto ; à l'écart de l'encoche des téléphones)
	local function majPasser()
		boutonPasser.Visible = carte.Visible
		local ok, _, droite = pcall(function()
			return require(ReplicatedStorage:WaitForChild("Ecran")).Marges()
		end)
		local marge = math.max(16, (if ok and type(droite) == "number" then droite else 0) + 12)
		-- En haut à droite, DANS la barre Roblox s'il y a la place ; sinon (écran étroit) juste
		-- en dessous, pour ne jamais passer sous le logo, le menu ☰ ou le chat de Roblox
		local barre = game:GetService("GuiService").TopbarInset
		local ecran = workspace.CurrentCamera.ViewportSize.X
		local gauche = ecran - marge - boutonPasser.AbsoluteSize.X
		local y = if barre.Max.Y > 0 and gauche < barre.Min.X + 8 then barre.Max.Y + 8 else 12
		boutonPasser.Position = UDim2.new(1, -marge, 0, y)
	end
	carte:GetPropertyChangedSignal("Visible"):Connect(majPasser)
	game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(majPasser)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(majPasser)
	majPasser()
end

-- Écran de transition : on ne voit pas le garage, on arrive directement sur la piste
local transition = Instance.new("Frame")
transition.Size = UDim2.fromScale(1, 1)
transition.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
transition.Visible = false
transition.ZIndex = 50
transition.Parent = gui
local texteTransition = Instance.new("TextLabel")
texteTransition.AnchorPoint = Vector2.new(0.5, 0.5)
texteTransition.Size = UDim2.new(0.6, 0, 0, 60)
texteTransition.Position = UDim2.fromScale(0.5, 0.48)
texteTransition.BackgroundTransparency = 1
texteTransition.FontFace = POLICE_TITRE
texteTransition.TextScaled = true
texteTransition.TextColor3 = Color3.new(1, 1, 1)
texteTransition.Text = "📖 TUTO · EN PISTE !"
texteTransition.ZIndex = 51
texteTransition.Parent = transition
local barreTransition = Instance.new("Frame")
barreTransition.AnchorPoint = Vector2.new(0.5, 0)
barreTransition.Size = UDim2.new(0, 0, 0, 5)
barreTransition.Position = UDim2.new(0.5, 0, 0.48, 40)
barreTransition.BackgroundColor3 = ROUGE
barreTransition.BorderSizePixel = 0
barreTransition.ZIndex = 51
barreTransition.Parent = transition

-- Grand message au centre (✔ BIEN JOUÉ, TU ES PRÊT…)
local grandMessage = Instance.new("TextLabel")
grandMessage.AnchorPoint = Vector2.new(0.5, 0.5)
grandMessage.Size = UDim2.new(0.7, 0, 0, 70)
grandMessage.Position = UDim2.fromScale(0.5, 0.6) -- (sous le centre : ne croise pas les messages de drift)
grandMessage.BackgroundTransparency = 1
grandMessage.FontFace = POLICE_TITRE
grandMessage.TextScaled = true
grandMessage.TextColor3 = VERT
grandMessage.TextTransparency = 1
grandMessage.Parent = gui
local contourMessage = Instance.new("UIStroke")
contourMessage.Thickness = 4
contourMessage.Color = Color3.fromRGB(10, 20, 12)
contourMessage.Transparency = 1
contourMessage.Parent = grandMessage
local echelleMessage = Instance.new("UIScale")
echelleMessage.Parent = grandMessage

local function montrerGrandMessage(t: string, couleur: Color3, duree: number)
	grandMessage.Text = t
	grandMessage.TextColor3 = couleur
	grandMessage.TextTransparency = 0
	contourMessage.Transparency = 0
	echelleMessage.Scale = 0.4 * require(ReplicatedStorage:WaitForChild("Ecran")).Facteur()
	TweenService:Create(echelleMessage, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = require(ReplicatedStorage:WaitForChild("Ecran")).Facteur() }):Play()
	task.delay(duree, function()
		if require(ReplicatedStorage:WaitForChild("Langue")).Source(grandMessage) == t then
			TweenService:Create(grandMessage, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(contourMessage, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
	end)
end

-- Confettis qui jaillissent de la carte
local function confettis()
	local couleurs = { ROUGE, OR, VERT, Color3.fromRGB(80, 170, 255), Color3.fromRGB(255, 90, 200) }
	local centre = carte.AbsolutePosition + carte.AbsoluteSize / 2
	for i = 1, 26 do
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Size = UDim2.fromOffset(math.random(6, 11), math.random(10, 16))
		c.Position = UDim2.fromOffset(centre.X, centre.Y)
		c.BackgroundColor3 = couleurs[(i % #couleurs) + 1]
		c.BorderSizePixel = 0
		c.Rotation = math.random(0, 360)
		c.ZIndex = 10
		c.Parent = gui
		local angle = math.rad(math.random(0, 360))
		local loin = math.random(120, 300)
		local fin = UDim2.fromOffset(centre.X + math.cos(angle) * loin, centre.Y + math.sin(angle) * loin * 0.6 + 120)
		local info = TweenInfo.new(math.random(70, 110) / 100, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(c, info, { Position = fin, Rotation = c.Rotation + math.random(-360, 360), BackgroundTransparency = 1 }):Play()
		task.delay(1.2, function()
			c:Destroy()
		end)
	end
end

---------------------------------------------------------------------
-- Les touches affichées pour chaque étape
---------------------------------------------------------------------
type Touche = { t: string, test: (() -> boolean)? }
local touchesAffichees: { { cadre: Frame, lettre: TextLabel, test: () -> boolean } } = {}

local function afficherTouches(liste: { Touche })
	for _, e in ipairs(rangeeTouches:GetChildren()) do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
	touchesAffichees = {}
	for i, k in ipairs(liste) do
		local cadre = Instance.new("Frame")
		cadre.LayoutOrder = i
		cadre.Size = UDim2.new(0, if #k.t > 2 then 64 else 32, 1, 0)
		cadre.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
		cadre.BackgroundTransparency = if k.test then 0 else 1
		cadre.Parent = rangeeTouches
		coins(cadre, 6)
		if k.test then
			local ombre = Instance.new("UIStroke")
			ombre.Thickness = 2
			ombre.Color = Color3.fromRGB(120, 120, 130)
			ombre.Parent = cadre
		end
		local lettre = texte(cadre, UDim2.new(1, -8, 0.6, 0), UDim2.new(0, 4, 0.2, 0), if k.test then Color3.fromRGB(25, 25, 30) else Color3.new(1, 1, 1))
		lettre.TextXAlignment = Enum.TextXAlignment.Center
		lettre.Text = k.t
		local test = k.test
		if test then
			table.insert(touchesAffichees, { cadre = cadre, lettre = lettre, test = test })
		end
	end
end

local AVANCER = { K.W, K.Z, K.Up }
local GAUCHE = { K.A, K.Q, K.Left }
local DROITE = { K.D, K.Right }
local DRIFT = { K.LeftShift, K.RightShift }
-- La lettre écrite sur la touche, selon le clavier du joueur (Z en AZERTY, W en QWERTY…)
local function lettre(code: Enum.KeyCode, defaut: string): string
	local ok, t = pcall(function()
		return UserInputService:GetStringForKeyCode(code)
	end)
	return if ok and type(t) == "string" and #t == 1 then t:upper() else defaut
end
local L_AVANCE, L_GAUCHE, L_FREIN, L_DROITE = lettre(K.W, "W"), lettre(K.A, "A"), lettre(K.S, "S"), lettre(K.D, "D")

---------------------------------------------------------------------
-- Les 3 étapes
---------------------------------------------------------------------
local function chassisDuKart(): BasePart?
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local siege = h and h.SeatPart
	local modele = siege and siege.Parent
	return modele and modele:FindFirstChild("Chassis") :: BasePart?
end

local distance = 0
local dernierePosition: Vector3? = nil
local debutEtape = 0
local etoile1 = Config.Score.Etoiles[1]
local CIBLE_DRIFT = math.min(90, etoile1) -- (≈ 3 s de drift)
local banqueDrift, dernierDrift, meilleurDrift = 0, 0, 0

type Etape = { titre: string, consigne: string, touches: { Touche }, progres: () -> number }
local ETAPES: { Etape } = {
	{
		titre = "ACCÉLÈRE ET TOURNE",
		consigne = if TACTILE then "Touche le joystick : le kart accélère tout seul ⚡ Gauche / droite pour tourner, vers le bas pour freiner"
			else ("%s pour accélérer (%s pour freiner), %s et %s pour tourner"):format(L_AVANCE, L_FREIN, L_GAUCHE, L_DROITE),
		touches = if TACTILE then {} else {
			{ t = L_AVANCE, test = function() return enfoncee(AVANCER) end },
			{ t = L_GAUCHE, test = function() return enfoncee(GAUCHE) end },
			{ t = L_DROITE, test = function() return enfoncee(DROITE) end },
		},
		progres = function()
			local ch = chassisDuKart()
			if ch then
				local p = ch.Position
				if dernierePosition then
					distance += math.min((p - dernierePosition).Magnitude, 10)
				end
				dernierePosition = p
			end
			return distance / 70 -- (≈ 2-3 s de route)
		end,
	},
	{
		titre = "DRIFTE !",
		consigne = if TACTILE then "Bouton DRIFT + tourne pour glisser !" else "Maintiens SHIFT en tournant pour glisser !",
		touches = if TACTILE then {} else {
			{ t = "SHIFT", test = function() return enfoncee(DRIFT) end },
			{ t = "+" },
			{ t = L_GAUCHE, test = function() return enfoncee(GAUCHE) end },
			{ t = L_DROITE, test = function() return enfoncee(DROITE) end },
		},
		progres = function()
			-- (les points de TOUS les drifts s'additionnent : si un drift s'arrête, la barre ne retombe pas)
			local pts = joueur:GetAttribute("TutoDriftPoints") or 0
			if pts < dernierDrift then
				banqueDrift += dernierDrift
			end
			dernierDrift = pts
			meilleurDrift = math.max(meilleurDrift, (banqueDrift + pts) / CIBLE_DRIFT)
			return meilleurDrift
		end,
	},
	{
		titre = "BOOST ! 🔥",
		consigne = if TACTILE then "Fais un drift puis relâche le bouton DRIFT : BOOST de vitesse !"
			else "Fais un drift puis relâche SHIFT : BOOST de vitesse !",
		touches = if TACTILE then {} else { { t = "SHIFT", test = function() return enfoncee(DRIFT) end } },
		progres = function()
			local b = joueur:GetAttribute("TutoBoost")
			return if type(b) == "number" and b > debutEtape then 1 else 0 -- (tout drift réussi et relâché = un boost)
		end,
	},
}

local enCours = false
local actuelle = 0
local connexion: RBXScriptConnection? = nil
local etapeValidee = false

local function montrerEtape(n: number)
	actuelle = n
	etapeValidee = false
	-- (le drift qui valide l'étape 2 continue souvent jusqu'au boost : on garde ce boost-là)
	debutEtape = os.clock() - 1.5
	local e = ETAPES[n]
	surtitre.Text = ("TUTO  ·  ÉTAPE %d / 3"):format(n)
	titre.Text = e.titre
	consigne.Text = e.consigne
	afficherTouches(e.touches)
	barre.Size = UDim2.fromScale(0, 1)
	barre.BackgroundColor3 = ROUGE
	for i, p in ipairs(pastilles) do
		p.BackgroundColor3 = if i < n then VERT elseif i == n then ROUGE else Color3.fromRGB(40, 40, 48)
		p.Text = if i < n then "✔" else tostring(i)
	end
	titre.Position = UDim2.new(0, 60, 0, 32)
	titre.TextTransparency = 1
	TweenService:Create(titre, TweenInfo.new(0.35, Enum.EasingStyle.Quint), { Position = UDim2.new(0, 30, 0, 32), TextTransparency = 0 }):Play()
end

-- 🎯 LE BUT DU JEU : expliqué clairement à la fin du tuto (les nouveaux ne savaient pas quoi faire)
local function montrerBut()
	local fond = Instance.new("TextButton")
	fond.AutoButtonColor = false
	fond.Text = ""
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = Color3.new(0, 0, 0)
	fond.BackgroundTransparency = 0.35
	fond.ZIndex = 50
	fond.Parent = gui
	local cadre = Instance.new("Frame")
	cadre.AnchorPoint = Vector2.new(0.5, 0.5)
	cadre.Position = UDim2.fromScale(0.5, 0.5)
	cadre.Size = UDim2.fromOffset(560, 330)
	cadre.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
	cadre.ZIndex = 51
	cadre.Parent = fond
	coins(cadre, 18)
	local bord = Instance.new("UIStroke")
	bord.Color = OR
	bord.Thickness = 2
	bord.Parent = cadre
	local echelle = Instance.new("UIScale")
	local vue = workspace.CurrentCamera.ViewportSize
	echelle.Scale = math.clamp(math.min((vue.X - 30) / 560, (vue.Y - 30) / 330), 0.45, 1.3)
	echelle.Parent = cadre
	local function ligne(t: string, y: number, h: number, couleur: Color3, centre: boolean?)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -40, 0, h)
		l.Position = UDim2.fromOffset(20, y)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextWrapped = true
		l.TextColor3 = couleur
		l.TextXAlignment = if centre then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		l.ZIndex = 52
		l.Text = t
		l.Parent = cadre
	end
	ligne("LE BUT DU JEU", 14, 40, OR, true)
	ligne("🏁 DRIFTE dans le mall : chaque drift te rapporte des 💰 et de l'XP", 66, 44, Color3.new(1, 1, 1))
	ligne("🚓 La POLICE te poursuit : reste hors de sa vue 6 s pour la semer", 116, 44, Color3.new(1, 1, 1))
	ligne("🏎️ Avec tes 💰, achète des karts PLUS RAPIDES au GARAGE", 166, 44, Color3.new(1, 1, 1))
	ligne("🌐 EN LIGNE : Police contre Fugitifs, attrape-les ou échappe-toi !", 216, 44, Color3.new(1, 1, 1))
	local ok = Instance.new("TextButton")
	ok.AnchorPoint = Vector2.new(0.5, 0)
	ok.Position = UDim2.new(0.5, 0, 0, 270)
	ok.Size = UDim2.fromOffset(240, 46)
	ok.BackgroundColor3 = Color3.fromRGB(40, 160, 80)
	ok.TextColor3 = Color3.new(1, 1, 1)
	ok.Font = Enum.Font.FredokaOne
	ok.TextScaled = true
	ok.Text = "J'AI COMPRIS !"
	ok.ZIndex = 52
	ok.Parent = cadre
	coins(ok, 12)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 8)
	marge.PaddingBottom = UDim.new(0, 8)
	marge.Parent = ok
	local fini = false
	ok.Activated:Connect(function()
		fini = true
	end)
	local debut = os.clock()
	while not fini and os.clock() - debut < 25 do
		task.wait(0.1)
	end
	fond:Destroy()
end

local function terminer(vu: boolean, echec: boolean?)
	if not enCours then
		return
	end
	enCours = false
	if connexion then
		connexion:Disconnect()
		connexion = nil
	end
	if vu then
		local astuce = "Tu sais drifter : place aux vraies courses dans le mall !"
		surtitre.Text = "TUTO TERMINÉ"
		titre.Text = "TU ES PRÊT ! 🏁"
		consigne.Text = astuce
		afficherTouches({})
		montrerGrandMessage("TU ES PRÊT ! 🏁", OR, 1.6)
		task.wait(2)
		montrerBut()
	end
	TweenService:Create(echelleCarte, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
	task.wait(0.3)
	-- Écran noir pendant le retour (on ne voit ni le parking vide ni le garage)
	carte.Visible = false
	transition.Visible = true
	transition.BackgroundTransparency = 0
	texteTransition.TextTransparency = 1
	barreTransition.Size = UDim2.new(0, 0, 0, 5)
	-- Le serveur enlève le kart du parking et fait réapparaître le joueur dans le mall :
	-- on attend ce nouveau personnage AVANT d'ouvrir le menu (sinon la caméra repart au garage)
	local reapparu = false
	local attente = joueur.CharacterAdded:Connect(function()
		reapparu = true
	end)
	-- (échec technique au démarrage : on revient au menu SANS marquer le tuto comme fait,
	--  il se relancera à la prochaine venue)
	remotes:WaitForChild("TutoTermine", 120):FireServer(if echec then { echec = true } else nil)
	local typePlace = Config.TypeDePlace()
	if typePlace == "Lobby" or typePlace == "ToutEnUn" then
		local debut = os.clock()
		while not reapparu and os.clock() - debut < 8 do
			task.wait(0.05)
		end
		attente:Disconnect()
		task.wait(0.25) -- (le temps que le personnage soit posé)
		joueur:SetAttribute("RetourMenu", "direct")
		task.wait(0.15)
		joueur:SetAttribute("MontrerRecompenses", true) -- (script Cadeaux : ce qu'on peut gagner en jouant)
	end
	-- Le menu est derrière : l'écran noir s'efface
	TweenService:Create(transition, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.wait(0.4)
	transition.Visible = false
	if not enCours then
		gui.Enabled = false
	end
end

local function etapeReussie()
	etapeValidee = true
	barre.BackgroundColor3 = VERT
	barre.Size = UDim2.fromScale(1, 1)
	pourcentage.Text = "100 %"
	pastilles[actuelle].BackgroundColor3 = VERT
	pastilles[actuelle].Text = "✔"
	confettis()
	echelleCarte.Scale = 1.08 * require(ReplicatedStorage:WaitForChild("Ecran")).Facteur() -- la carte « saute » de joie
	TweenService:Create(echelleCarte, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = require(ReplicatedStorage:WaitForChild("Ecran")).Facteur() }):Play()
	local bravo = ({ "BIEN JOUÉ !", "SUPER DRIFT !", "BOOST ! 🔥" })[actuelle] or "BRAVO !"
	montrerGrandMessage("✔ " .. bravo, VERT, 0.9)
	task.delay(0.9, function()
		if not enCours then
			return
		end
		if actuelle >= #ETAPES then
			terminer(true)
		else
			montrerEtape(actuelle + 1)
		end
	end)
end

boutonPasser.Activated:Connect(function()
	task.spawn(terminer, false)
end)

local function lancer()
	if enCours then
		return
	end
	enCours = true
	distance = 0
	dernierePosition = nil
	joueur:SetAttribute("TutoDriftPoints", 0)
	joueur:SetAttribute("TutoBoost", 0)
	joueur:SetAttribute("TutoDriftFini", 0)
	banqueDrift, dernierDrift, meilleurDrift = 0, 0, 0
	-- Écran de transition tout de suite (on ne voit pas le garage)
	gui.Enabled = true
	carte.Visible = false
	transition.Visible = true
	transition.BackgroundTransparency = 0
	texteTransition.TextTransparency = 0
	barreTransition.Size = UDim2.new(0, 0, 0, 5)
	TweenService:Create(barreTransition, TweenInfo.new(0.8, Enum.EasingStyle.Quint), { Size = UDim2.new(0, 260, 0, 5) }):Play()
	-- PRÉ-CHAUFFE (derrière l'écran noir) : la caméra va DÉJÀ au parking du tuto. Roblox calcule
	-- l'éclairage, les ombres et charge les détails autour de la caméra : avant, il ne le faisait
	-- qu'au moment où le kart arrivait → les 2-3 premières secondes, lumière moins belle.
	do
		local parking = workspace:FindFirstChild("ParkingTuto")
		local dep = parking and parking:FindFirstChild("DepartTuto")
		if dep and dep:IsA("BasePart") then
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt((dep.CFrame * CFrame.new(0, 5, 13)).Position, dep.Position + Vector3.new(0, 1, 0))
			camera.Focus = dep.CFrame
			if workspace.StreamingEnabled then
				task.spawn(pcall, function()
					joueur:RequestStreamAroundAsync(dep.Position, 2)
				end)
			end
		end
	end
	-- Le serveur pose un kart dans le parking. S'il n'arrive pas (profil pas encore chargé,
	-- personnage en train d'apparaître…), on redemande une 2e fois avant d'abandonner.
	-- (on attend d'abord que le personnage soit là : sinon le serveur ne peut pas l'asseoir)
	local attentePerso = os.clock()
	while enCours and not (joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")) and os.clock() - attentePerso < 5 do
		task.wait(0.05)
	end
	for _ = 1, 3 do
		if not enCours or chassisDuKart() then
			break
		end
		remotes:WaitForChild("DebutTuto", 120):FireServer()
		local debut = os.clock()
		while enCours and not chassisDuKart() and os.clock() - debut < 3.3 do -- (le serveur accepte une demande toutes les 3 s)
			task.wait(0.03)
		end
	end
	if not enCours then
		transition.Visible = false
		return
	end
	if not chassisDuKart() then
		-- Échec : on ne laisse JAMAIS le joueur à pied au garage → retour propre au menu
		-- (même chemin que « PASSER » : écran noir, réapparition, menu + récompenses)
		warn("[Tutoriel] pas de kart reçu : retour au menu (le tuto sera reproposé)")
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom -- (fin de la pré-chauffe)
		terminer(false, true)
		return
	end
	task.wait(0.12) -- (le temps que la caméra se place derrière le kart)
	-- On n'enlève l'écran noir que quand l'image est PRÊTE (3 s de plus au maximum) :
	--   • la carte a fini d'arriver et les graphismes sont réglés (script Graphismes)
	--   • les images sont chargées en vraie qualité (script Prechargement) → pas de flou
	--   • le jeu tourne de façon fluide : 8 images de suite rapides → pas de saccades
	-- (si tout est déjà prêt, ça ne rajoute presque rien)
	do
		local limite = os.clock() + 3.5
		while enCours and os.clock() < limite
			and not (joueur:GetAttribute("GraphismesPrets") and joueur:GetAttribute("ImagesPretes")) do
			task.wait(0.05)
		end
		-- Le kart doit être À TOI (physique calculée sur ton appareil : ReceiveAge = 0) et posé
		-- au sol, immobile. Avant, on lâchait le joueur pendant que le serveur le pilotait encore
		-- → le kart réagissait bizarrement (retard, à-coups) pendant 2-3 secondes.
		local stable = 0
		while enCours and os.clock() < limite and stable < 0.3 do
			local dt = RunService.Heartbeat:Wait()
			local ch = chassisDuKart()
			local pret = ch ~= nil and ch.ReceiveAge == 0 and ch.AssemblyLinearVelocity.Magnitude < 2
			stable = if pret then stable + dt else 0
		end
		local fluides = 0
		while enCours and os.clock() < limite and fluides < 15 do
			local dt = RunService.Heartbeat:Wait()
			fluides = if dt < 1 / 24 then fluides + 1 else 0 -- (téléphones à 30 images/s compris)
		end
	end
	TweenService:Create(transition, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(texteTransition, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
	task.delay(0.35, function()
		transition.Visible = false
	end)
	if not enCours then
		return
	end
	carte.Visible = true
	echelleCarte.Scale = 0.3 * require(ReplicatedStorage:WaitForChild("Ecran")).Facteur()
	carte.Position = UDim2.new(0.5, 0, 0, 30)
	TweenService:Create(echelleCarte, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = require(ReplicatedStorage:WaitForChild("Ecran")).Facteur() }):Play()
	TweenService:Create(carte, TweenInfo.new(0.45, Enum.EasingStyle.Quint), { Position = UDim2.new(0.5, 0, 0, 58) }):Play()
	montrerEtape(1)

	local temps = 0
	local horsDuKart = 0
	local derniereRepose = os.clock()
	connexion = RunService.RenderStepped:Connect(function(dt)
		temps += dt
		for _, t in ipairs(touchesAffichees) do
			local active = t.test()
			t.cadre.BackgroundColor3 = if active then ROUGE else Color3.fromRGB(235, 235, 240)
			t.lettre.TextColor3 = if active then Color3.new(1, 1, 1) else Color3.fromRGB(25, 25, 30)
		end
		bande.BackgroundTransparency = 0.15 + math.sin(temps * 4) * 0.15
		lueur.Offset = Vector2.new((temps * 0.8) % 2 - 1, 0)
		local e = ETAPES[actuelle]
		if e and not etapeValidee then
			local p = math.clamp(e.progres(), 0, 1)
			barre.Size = barre.Size:Lerp(UDim2.fromScale(p, 1), math.clamp(dt * 10, 0, 1))
			pourcentage.Text = ("%d %%"):format(math.floor(p * 100))
			if p >= 1 then
				etapeReussie()
			end
		end
		-- Descendu du kart (touche Espace, chute…) : on lui redonne un kart dans le parking
		-- au lieu d'arrêter le tuto (pour quitter, il y a le bouton PASSER)
		horsDuKart = if chassisDuKart() then 0 else horsDuKart + dt
		if horsDuKart > 1.5 and os.clock() - derniereRepose > 4 then
			derniereRepose = os.clock()
			remotes:WaitForChild("DebutTuto", 120):FireServer()
		end
	end)
end

---------------------------------------------------------------------
-- Au démarrage : la 1re fois, PartieUI lance le tuto (attribut RevoirTuto) au lieu d'ouvrir le menu.
-- Les fois suivantes : pas de tuto, le menu s'ouvre.
---------------------------------------------------------------------
joueur:SetAttribute("IntroFinie", true) -- (les autres scripts attendent ce signal)

-- Refaire le tuto depuis le menu (bouton « 📖 TUTO »)
joueur:GetAttributeChangedSignal("RevoirTuto"):Connect(function()
	if joueur:GetAttribute("RevoirTuto") then
		joueur:SetAttribute("RevoirTuto", false)
		task.spawn(lancer)
	end
end)
-- (si PartieUI l'a demandé avant que ce script soit prêt)
if joueur:GetAttribute("RevoirTuto") then
	joueur:SetAttribute("RevoirTuto", false)
	task.spawn(lancer)
end
