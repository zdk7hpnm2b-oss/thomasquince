--[[
	Reglages (LocalScript, dans StarterPlayerScripts)

	⚙️ La page RÉGLAGES (bouton « ⚙️ RÉGLAGES » en haut à droite du menu, à côté de 🎵) :
	  • 3 niveaux en un clic : 🧒 Facile / 🙂 Normal / 🏆 Pro
	  • onglets 🎮 Conduite (aide IA, accélération, volant, caméra) · 📱 Tactile (façon de tourner,
	    côté des pédales, taille des boutons, drift) · 🔊 Son · ✨ Image
	Les choix sont des attributs du joueur (lus par les autres scripts) et sont sauvegardés
	par le serveur (ils suivent le joueur la prochaine fois).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local DEFAUT = Config.ReglagesParDefaut or {}

-- (le joueur fait-il son 1er tuto pendant CETTE session ? → la flèche vers ⚙️ RÉGLAGES après)
local tutoCetteSession = joueur:GetAttribute("EnTuto") == true
joueur:GetAttributeChangedSignal("EnTuto"):Connect(function()
	if joueur:GetAttribute("EnTuto") == true then
		tutoCetteSession = true
	end
end)

local OR = Color3.fromRGB(255, 205, 70)
local FOND = Color3.fromRGB(22, 22, 28)
local CASE = Color3.fromRGB(38, 38, 48)

local function valeur(cle: string): any
	local v = joueur:GetAttribute(cle)
	if v == nil then
		return DEFAUT[cle]
	end
	return v
end

-- Volumes : appliqués aux groupes de sons (musique / effets)
local function appliquerVolumes()
	Config.GroupeSon("Musique").Volume = valeur("VolumeMusique") or 1
	Config.GroupeSon("Effets").Volume = valeur("VolumeEffets") or 1
end
joueur:GetAttributeChangedSignal("VolumeMusique"):Connect(appliquerVolumes)
joueur:GetAttributeChangedSignal("VolumeEffets"):Connect(appliquerVolumes)
appliquerVolumes()

-- Sauvegarde (regroupée : un envoi 1 s après le dernier changement)
local envoiPrevu = false
local function sauver()
	if envoiPrevu then
		return
	end
	envoiPrevu = true
	task.delay(1, function()
		envoiPrevu = false
		local t = {}
		for cle in pairs(DEFAUT) do
			t[cle] = valeur(cle)
		end
		local remotes = ReplicatedStorage:FindFirstChild("MallDriftRemotes")
		local e = remotes and remotes:FindFirstChild("SauverReglages")
		if e and e:IsA("RemoteEvent") then
			e:FireServer(t)
		end
	end)
end
local montrerEnregistre: () -> () = function() end -- (définie avec la fenêtre)
local function changer(cle: string, v: any)
	joueur:SetAttribute(cle, v)
	sauver()
	montrerEnregistre()
end

---------------------------------------------------------------------
-- LA FENÊTRE : simple et lisible
--   • en haut : 3 PRÉRÉGLAGES en un clic (🧒 Facile / 🙂 Normal / 🏆 Pro)
--   • des ONGLETS (🎮 Conduite · 📱 Tactile · 🔊 Son · ✨ Image) : peu de lignes par page
--   • chaque option a une petite phrase qui explique à quoi elle sert
--   • gros boutons (faciles à toucher sur téléphone) + « ↺ Par défaut »
---------------------------------------------------------------------
local LARGEUR, HAUTEUR = 600, 570
local GRIS = Color3.fromRGB(175, 175, 192)

local gui = Instance.new("ScreenGui")
gui.Name = "PageReglages"
gui.ResetOnSpawn = false
gui.DisplayOrder = 36 -- (au-dessus du menu)
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

local voile = Instance.new("TextButton") -- (clic à côté = fermer)
voile.Size = UDim2.fromScale(1, 1)
voile.BackgroundColor3 = Color3.new(0, 0, 0)
voile.BackgroundTransparency = 0.45
voile.Text = ""
voile.AutoButtonColor = false
voile.Parent = gui

local fenetre = Instance.new("Frame")
fenetre.AnchorPoint = Vector2.new(0.5, 0.5)
fenetre.Position = UDim2.fromScale(0.5, 0.5)
fenetre.Size = UDim2.fromOffset(LARGEUR, HAUTEUR)
fenetre.BackgroundColor3 = FOND
fenetre.Active = true
fenetre.Parent = gui
Instance.new("UICorner", fenetre).CornerRadius = UDim.new(0, 18)
do
	local bord = Instance.new("UIStroke")
	bord.Color = OR
	bord.Thickness = 2
	bord.Parent = fenetre
end
local echelle = Instance.new("UIScale")
echelle.Parent = fenetre
local function majEchelle()
	local vue = workspace.CurrentCamera.ViewportSize
	-- (tient toujours dans l'écran, même sur un petit téléphone en paysage)
	echelle.Scale = math.clamp(math.min((vue.X - 30) / LARGEUR, (vue.Y - 20) / HAUTEUR), 0.45, 1.2)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(majEchelle)
majEchelle()

local function texte(parent: Instance, t: string, taille: UDim2, position: UDim2, couleur: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = taille
	l.Position = position
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = couleur or Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = t
	l.Parent = parent
	return l
end
local function bouton(parent: Instance, t: string, taille: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = position
	b.BackgroundColor3 = CASE
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = t
	b.AutoButtonColor = true
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 8)
	marge.PaddingBottom = UDim.new(0, 8)
	marge.PaddingLeft = UDim.new(0, 6)
	marge.PaddingRight = UDim.new(0, 6)
	marge.Parent = b
	return b
end
local function colorer(b: TextButton, choisi: boolean)
	b.BackgroundColor3 = if choisi then OR else CASE
	b.TextColor3 = if choisi then Color3.fromRGB(20, 20, 25) else Color3.new(1, 1, 1)
	-- (une coche ✔ en plus de la couleur : on voit tout de suite ce qui est choisi)
	local coche = b:FindFirstChild("Coche") :: TextLabel?
	if not coche then
		local c = Instance.new("TextLabel")
		c.Name = "Coche"
		-- (DANS le coin du bouton, plus jamais à cheval sur le bouton voisin, OK ou la croix ✕)
		c.AnchorPoint = Vector2.new(1, 0)
		c.Position = UDim2.new(1, -3, 0, 3)
		c.Size = UDim2.fromOffset(16, 16)
		c.BackgroundColor3 = Color3.fromRGB(40, 170, 80)
		c.TextColor3 = Color3.new(1, 1, 1)
		c.Font = Enum.Font.FredokaOne
		c.TextScaled = true
		c.Text = "✔"
		c.ZIndex = b.ZIndex + 1
		c:SetAttribute("SansTraduction", true)
		Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
		c.Parent = b
		coche = c
	end
	(coche :: TextLabel).Visible = choisi
end

texte(fenetre, "⚙️ RÉGLAGES", UDim2.fromOffset(300, 38), UDim2.fromOffset(22, 14), OR)
local fermer = bouton(fenetre, "✕", UDim2.fromOffset(50, 50), UDim2.new(1, -64, 0, 10))
fermer.BackgroundColor3 = Color3.fromRGB(200, 40, 50)

local majs: { () -> () } = {}

-- 1) LES PRÉRÉGLAGES (un clic = tout est réglé)
local PRESETS = {
	{
		nom = "🧒 Facile", aide = "Facile : l'aide évite les murs, accélération et drift automatiques.",
		valeurs = { AssistanceConduite = "forte", GazAuto = true, DriftTactile = "auto", SensibiliteVolant = 0.8 },
	},
	{
		nom = "🙂 Normal", aide = "Normal : un peu d'aide sur téléphone, accélération automatique.",
		valeurs = { AssistanceConduite = "auto", GazAuto = true, DriftTactile = "maintenir", SensibiliteVolant = 1 },
	},
	{
		nom = "Pro 🏆", aide = "Pro : aucune aide, tu gères tout toi-même.",
		valeurs = { AssistanceConduite = "aucune", GazAuto = false, DriftTactile = "maintenir", SensibiliteVolant = 1.2 },
	},
}
do
	texte(fenetre, "① Choisis ton niveau (ça règle tout d'un coup) :", UDim2.fromOffset(LARGEUR - 44, 24), UDim2.fromOffset(22, 64), GRIS)
	local boutons = {}
	local largeur = math.floor((LARGEUR - 44 - 2 * 8) / 3)
	for i, p in ipairs(PRESETS) do
		local b = bouton(fenetre, p.nom, UDim2.fromOffset(largeur, 52), UDim2.fromOffset(22 + (i - 1) * (largeur + 8), 92))
		boutons[i] = b
		b.Activated:Connect(function()
			for cle, v in pairs(p.valeurs) do
				joueur:SetAttribute(cle, v)
			end
			sauver()
			montrerEnregistre()
		end)
	end
	local aidePreset = texte(fenetre, "", UDim2.fromOffset(LARGEUR - 44, 22), UDim2.fromOffset(22, 148), GRIS)
	local function maj()
		local actif = nil
		for i, p in ipairs(PRESETS) do
			local ok = true
			for cle, v in pairs(p.valeurs) do
				if valeur(cle) ~= v then
					ok = false
				end
			end
			colorer(boutons[i], ok)
			if ok then
				actif = p
			end
		end
		aidePreset.Text = if actif then actif.aide else "Réglages personnalisés (choisis un niveau pour tout régler d'un coup)."
	end
	for cle in pairs(PRESETS[1].valeurs) do -- (les 3 niveaux règlent les mêmes options)
		joueur:GetAttributeChangedSignal(cle):Connect(maj)
	end
	table.insert(majs, maj)
end

-- 2) LES ONGLETS
local HAUT_PAGES = 252
local pages: { [string]: ScrollingFrame } = {}
local ongletsBoutons: { [string]: TextButton } = {}
local ONGLETS = { { "conduite", "🎮 Conduite" }, { "tactile", "📱 Téléphone" }, { "son", "🔊 Son" }, { "image", "✨ Image" } }
local ongletActif = "conduite"
texte(fenetre, "② Ou règle chaque option toi-même :", UDim2.fromOffset(LARGEUR - 44, 24), UDim2.fromOffset(22, 174), GRIS)
local function montrerOnglet(id: string)
	ongletActif = id
	for cle, page in pairs(pages) do
		page.Visible = cle == id
		colorer(ongletsBoutons[cle], cle == id)
	end
end
do
	local largeur = math.floor((LARGEUR - 44 - 3 * 6) / 4)
	for i, o in ipairs(ONGLETS) do
		local b = bouton(fenetre, o[2], UDim2.fromOffset(largeur, 46), UDim2.fromOffset(22 + (i - 1) * (largeur + 6), 202))
		ongletsBoutons[o[1]] = b
		b.Activated:Connect(function()
			montrerOnglet(o[1])
		end)
		local page = Instance.new("ScrollingFrame")
		page.Name = "Page_" .. o[1]
		page.Position = UDim2.fromOffset(0, HAUT_PAGES)
		page.Size = UDim2.new(1, -6, 1, -HAUT_PAGES - 64)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 8
		page.ScrollBarImageColor3 = OR
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.CanvasSize = UDim2.new()
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = false
		page.Parent = fenetre
		pages[o[1]] = page
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0, 8)
		marge.PaddingBottom = UDim.new(0, 8)
		marge.PaddingLeft = UDim.new(0, 22)
		marge.PaddingRight = UDim.new(0, 16)
		marge.Parent = page
		local liste = Instance.new("UIListLayout")
		liste.Padding = UDim.new(0, 10)
		liste.SortOrder = Enum.SortOrder.LayoutOrder
		liste.Parent = page
	end
end

-- Une « carte » par option : titre + phrase d'explication, puis les boutons en dessous
local ordre = 0
local function carte(page: ScrollingFrame, titre: string, explication: string): Frame
	ordre += 1
	local c = Instance.new("Frame")
	c.LayoutOrder = ordre
	c.Size = UDim2.new(1, 0, 0, 112)
	c.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	c.Parent = page
	Instance.new("UICorner", c).CornerRadius = UDim.new(0, 12)
	texte(c, titre, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 6))
	local e = texte(c, explication, UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 33), GRIS)
	e.Name = "Explication"
	e.TextWrapped = true
	return c
end

local function ligneChoix(page: ScrollingFrame, titre: string, explication: string, cle: string, choix: { { any } })
	local c = carte(page, titre, explication)
	local n = #choix
	local boutons = {}
	for i, ch in ipairs(choix) do
		local b = bouton(c, ch[2], UDim2.new(1 / n, -10, 0, 50), UDim2.new((i - 1) / n, 8, 0, 56))
		b.Activated:Connect(function()
			changer(cle, ch[1])
		end)
		boutons[i] = b
	end
	local function maj()
		for i, ch in ipairs(choix) do
			colorer(boutons[i], valeur(cle) == ch[1])
		end
	end
	joueur:GetAttributeChangedSignal(cle):Connect(maj)
	table.insert(majs, maj)
	return c
end

-- Curseur : [ − ]  ██████░░░░ 60 %  [ + ]   (on peut aussi toucher la barre)
local function ligneCurseur(page: ScrollingFrame, titre: string, explication: string, cle: string, mini: number, maxi: number, pas: number)
	local c = carte(page, titre, explication)
	local moins = bouton(c, "−", UDim2.fromOffset(60, 50), UDim2.fromOffset(8, 56))
	local plus = bouton(c, "+", UDim2.fromOffset(60, 50), UDim2.new(1, -68, 0, 56))
	local fond = Instance.new("TextButton")
	fond.Text = ""
	fond.AutoButtonColor = false
	fond.BackgroundColor3 = CASE
	fond.Position = UDim2.fromOffset(78, 62)
	fond.Size = UDim2.new(1, -156, 0, 38)
	fond.Parent = c
	Instance.new("UICorner", fond).CornerRadius = UDim.new(0, 10)
	local rempli = Instance.new("Frame")
	rempli.BackgroundColor3 = OR
	rempli.BorderSizePixel = 0
	rempli.Size = UDim2.fromScale(0.5, 1)
	rempli.Parent = fond
	Instance.new("UICorner", rempli).CornerRadius = UDim.new(0, 10)
	local chiffre = texte(fond, "", UDim2.new(1, 0, 0.7, 0), UDim2.fromScale(0, 0.15), Color3.new(1, 1, 1))
	chiffre.TextXAlignment = Enum.TextXAlignment.Center
	chiffre.TextStrokeTransparency = 0.4
	local function regler(v: number)
		local arrondi = math.floor(math.floor(v / pas + 0.5) * pas * 100 + 0.5) / 100
		changer(cle, math.clamp(arrondi, mini, maxi))
	end
	local function maj()
		local v = valeur(cle) or 1
		rempli.Size = UDim2.fromScale(math.clamp((v - mini) / (maxi - mini), 0.03, 1), 1)
		chiffre.Text = ("%d %%"):format(math.floor(v * 100 + 0.5))
	end
	moins.Activated:Connect(function()
		regler((valeur(cle) or 1) - pas)
	end)
	plus.Activated:Connect(function()
		regler((valeur(cle) or 1) + pas)
	end)
	fond.Activated:Connect(function(entree: InputObject?)
		local x = if entree then entree.Position.X else nil
		if x and fond.AbsoluteSize.X > 0 then
			local f = math.clamp((x - fond.AbsolutePosition.X) / fond.AbsoluteSize.X, 0, 1)
			regler(mini + f * (maxi - mini))
		end
	end)
	joueur:GetAttributeChangedSignal(cle):Connect(maj)
	table.insert(majs, maj)
end

-- 🎮 CONDUITE
do
	local p = pages.conduite
	ligneChoix(p, "🤖 Aide à la conduite", "Évite les murs et ralentit avant les virages.", "AssistanceConduite", {
		{ "aucune", "Aucune" }, { "auto", "📱 Auto" }, { "legere", "Légère" }, { "forte", "Forte" },
	})
	ligneChoix(p, "⚡ Accélération", "Auto : le kart accélère tout seul (sur téléphone).", "GazAuto", { { true, "Auto" }, { false, "Manuelle" } })
	ligneCurseur(p, "🎮 Sensibilité du volant", "Moins = le kart tourne plus doucement.", "SensibiliteVolant", 0.5, 1.5, 0.1)
	ligneChoix(p, "🎥 Caméra au départ", "Arrière : derrière le kart. GoPro : vue du pilote.", "CameraDefaut", { { "derriere", "Arrière" }, { "gopro", "GoPro" } })
end

-- 📱 TACTILE (téléphone / tablette)
do
	local p = pages.tactile
	if not Ecran.Tactile() then
		ordre += 1
		local note = texte(p, "(S'applique quand tu joues sur un écran tactile.)", UDim2.new(1, 0, 0, 20), UDim2.new(), GRIS)
		note.LayoutOrder = ordre
	end
	local carteTourner = ligneChoix(p, "🕹️ Pour tourner", "", "ModeTactile", {
		{ "joystick", "🕹️ Joystick" }, { "fleches", "◀ ▶ Flèches" }, { "volant", "🛞 Volant" }, { "inclinaison", "📱 Pencher" },
	})
	do
		-- (la phrase d'explication change selon le choix)
		local aide = carteTourner:FindFirstChild("Explication") :: TextLabel?
		local AIDES = {
			joystick = "Joystick pour tourner (et accélérer en mode manuel).",
			fleches = "Boutons ◀ ▶ pour tourner, GAZ et FREIN de l'autre côté.",
			volant = "Pose ton pouce sur le volant et fais-le tourner.",
			inclinaison = "Penche le téléphone comme un volant.",
		}
		local function majAide()
			if aide and aide:IsA("TextLabel") then
				aide.Text = AIDES[valeur("ModeTactile") or "joystick"] or ""
			end
		end
		joueur:GetAttributeChangedSignal("ModeTactile"):Connect(majAide)
		table.insert(majs, majAide)
	end
	ligneChoix(p, "🔄 Côté des pédales", "Mets GAZ, FREIN et DRIFT à gauche si tu préfères.", "CommandesInversees", { { false, "À droite" }, { true, "À gauche" } })
	ligneChoix(p, "🔘 Taille des boutons", "Plus grands = plus faciles à toucher.", "TailleBoutons", { { 0.8, "Petits" }, { 1, "Normaux" }, { 1.25, "Grands" } })
	ligneChoix(p, "💨 Drift", "Maintenir : garde le doigt. Appui : ON/OFF. Auto : en braquant fort.", "DriftTactile", {
		{ "maintenir", "Maintenir" }, { "appui", "Appui" }, { "auto", "Auto" },
	})
	if game:GetService("UserInputService").AccelerometerEnabled then
		ligneChoix(p, "↔️ Inverser l'inclinaison", "Si le kart tourne à l'envers en penchant.", "InverserInclinaison", { { false, "Non" }, { true, "Oui" } })
	end
end

-- 🔊 SON
do
	local p = pages.son
	ligneCurseur(p, "🎵 Musique", "Le volume de la musique.", "VolumeMusique", 0, 1, 0.1)
	ligneCurseur(p, "🔊 Effets et ambiance", "Moteur, drift et bruits du mall.", "VolumeEffets", 0, 1, 0.1)
end

-- ✨ IMAGE
do
	local p = pages.image
	ligneChoix(p, "✨ Graphismes", "Fluide : pour les téléphones qui rament. Beau : plus de détails.", "Graphismes", {
		{ "auto", "Auto" }, { "beau", "Beau" }, { "fluide", "Fluide" },
	})
end

-- EN BAS : « ↺ Par défaut » et « ✅ OK »
local defaut = bouton(fenetre, "↺ Par défaut", UDim2.fromOffset(200, 48), UDim2.new(0, 22, 1, -58))
defaut.Activated:Connect(function()
	for cle, v in pairs(DEFAUT) do
		if cle ~= "AstuceReglagesVue" then -- (la flèche du 1er jour ne revient pas)
			joueur:SetAttribute(cle, v)
		end
	end
	sauver()
	montrerEnregistre()
end)
local ok = bouton(fenetre, "✅ OK", UDim2.fromOffset(160, 48), UDim2.new(1, -182, 1, -58))
ok.BackgroundColor3 = Color3.fromRGB(40, 160, 80)
do
	-- « ✅ Enregistré ! » s'affiche un instant après chaque changement (c'est gardé pour la prochaine fois)
	local note = texte(fenetre, "✅ Enregistré !", UDim2.fromOffset(150, 26), UDim2.new(0.5, -75, 1, -46), Color3.fromRGB(110, 230, 140))
	note.TextXAlignment = Enum.TextXAlignment.Center
	note.Visible = false
	local jeton = 0
	montrerEnregistre = function()
		jeton += 1
		local moi = jeton
		note.Visible = true
		task.delay(1.6, function()
			if jeton == moi then
				note.Visible = false
			end
		end)
	end
end

local function majTout()
	for _, f in ipairs(majs) do
		f()
	end
end

local function ouvrir(ouverte: boolean)
	gui.Enabled = ouverte
	if ouverte then
		montrerOnglet(ongletActif)
		majTout()
		majEchelle()
		local base = echelle.Scale
		echelle.Scale = base * 0.85
		TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	end
end
-- (sur téléphone, on ouvre directement l'onglet Tactile la première fois)
if Ecran.Tactile() then
	ongletActif = "tactile"
end
fermer.Activated:Connect(function()
	ouvrir(false)
end)
ok.Activated:Connect(function()
	ouvrir(false)
end)
voile.Activated:Connect(function()
	ouvrir(false)
end)

---------------------------------------------------------------------
-- 👉 LA FLÈCHE « ⚙️ RÉGLAGES » (1re partie seulement)
-- Après le tuto et la pop-up du tour de roue : une flèche qui saute au-dessus du
-- bouton RÉGLAGES + une bulle « règle la difficulté et les commandes ici ».
-- Montrée UNE fois : c'est gardé dans les réglages sauvegardés (AstuceReglagesVue).
---------------------------------------------------------------------
local function astuceReglages(boutonReglages: TextButton, menu: GuiObject)
	local playerGui = joueur:WaitForChild("PlayerGui")
	local function dejaVue(): boolean
		return joueur:GetAttribute("AstuceReglagesVue") == true
	end
	-- 1) Seulement pour un joueur qui vient de faire son 1er tuto
	while not tutoCetteSession or joueur:GetAttribute("EnTuto") == true do
		if dejaVue() then
			return
		end
		task.wait(0.5)
	end
	-- 2) Attendre la pop-up du tour de roue (et la roue elle-même si on l'a tournée)
	local popupVue = false
	local debut = os.clock()
	local calme = 0
	while true do
		task.wait(0.25)
		if dejaVue() then
			return
		end
		local popup = playerGui:FindFirstChild("PopupRoue") :: ScreenGui?
		if popup and popup.Enabled then
			popupVue = true
		end
		local autrePage = false
		for _, nom in ipairs({ "PageCadeaux", "Magasin", "RoueDuJour", "Apercu", "PageClassement" }) do
			local pg = menu:FindFirstChild(nom)
			if pg and pg:IsA("GuiObject") and pg.Visible then
				autrePage = true
			end
		end
		local libre = menu.Visible and boutonReglages.Visible and not gui.Enabled and not autrePage
			and not (popup and popup.Enabled) and joueur:GetAttribute("EnTuto") ~= true
		calme = if libre then calme + 0.25 else 0
		-- (pop-up vue puis fermée, ou pas de pop-up du tout au bout de 8 s)
		if calme >= 1.5 and (popupVue or os.clock() - debut > 8) then
			break
		end
	end

	-- 3) La flèche et la bulle
	local hud = boutonReglages:FindFirstAncestorOfClass("ScreenGui")
	local g = Instance.new("ScreenGui")
	g.Name = "AstuceReglages"
	g.ResetOnSpawn = false
	g.DisplayOrder = 35 -- (au-dessus du menu, sous la page Réglages)
	if hud then
		g.IgnoreGuiInset = hud.IgnoreGuiInset
		g.ScreenInsets = hud.ScreenInsets
	end
	g.Parent = playerGui

	local fleche = Instance.new("TextLabel")
	fleche.AnchorPoint = Vector2.new(0.5, 0)
	fleche.Size = UDim2.fromOffset(56, 56)
	fleche.BackgroundTransparency = 1
	fleche.Font = Enum.Font.FredokaOne
	fleche.TextScaled = true
	fleche.Text = "⬆️"
	fleche:SetAttribute("SansTraduction", true)
	fleche.Parent = g

	local bulle = Instance.new("Frame")
	bulle.AnchorPoint = Vector2.new(1, 0)
	bulle.Size = UDim2.fromOffset(300, 128)
	bulle.BackgroundColor3 = FOND
	bulle.Parent = g
	Instance.new("UICorner", bulle).CornerRadius = UDim.new(0, 14)
	do
		local bord = Instance.new("UIStroke")
		bord.Color = OR
		bord.Thickness = 2
		bord.Parent = bulle
	end
	local echelleBulle = Instance.new("UIScale")
	echelleBulle.Scale = Ecran.Facteur()
	echelleBulle.Parent = bulle
	local titre = texte(bulle, "⚙️ RÉGLAGES", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 8), OR)
	titre.TextXAlignment = Enum.TextXAlignment.Center
	local phrase = texte(bulle, "Règle ici la difficulté (Facile, Normal, Pro) et les commandes du kart !", UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 36))
	phrase.TextWrapped = true
	phrase.TextXAlignment = Enum.TextXAlignment.Center
	local okAstuce = bouton(bulle, "👍 Compris", UDim2.fromOffset(140, 38), UDim2.new(0.5, -70, 1, -46))
	okAstuce.BackgroundColor3 = Color3.fromRGB(40, 160, 80)

	-- Le bouton RÉGLAGES clignote en or pour attirer l'œil
	local trait = boutonReglages:FindFirstChildOfClass("UIStroke")
	local epaisseurAvant = trait and trait.Thickness or 2

	local fini = false
	local function terminer()
		if fini then
			return
		end
		fini = true
		g:Destroy()
		if trait then
			trait.Thickness = epaisseurAvant
			trait.Transparency = 0.3
		end
		changer("AstuceReglagesVue", true) -- (sauvegardé : plus jamais la flèche)
	end
	okAstuce.Activated:Connect(terminer)
	boutonReglages.Activated:Connect(terminer)

	local t = 0
	while not fini and g.Parent do
		t += task.wait()
		-- (la flèche suit le bouton, même si l'écran tourne ou change de taille)
		local pos, taille = boutonReglages.AbsolutePosition, boutonReglages.AbsoluteSize
		local saut = math.abs(math.sin(t * 4)) * 10
		fleche.Position = UDim2.fromOffset(pos.X + taille.X / 2, pos.Y + taille.Y + 4 + saut)
		local s = echelleBulle.Scale
		bulle.Position = UDim2.fromOffset(math.max(pos.X + taille.X, 300 * s + 8), pos.Y + taille.Y + 64)
		local visible = menu.Visible and not gui.Enabled
		fleche.Visible = visible
		bulle.Visible = visible
		if trait then
			trait.Thickness = 2 + 2 * math.abs(math.sin(t * 4))
			trait.Transparency = 0
		end
	end
end

---------------------------------------------------------------------
-- LE BOUTON ⚙️ DANS LE MENU (même rangée que 🎵 et les langues)
---------------------------------------------------------------------
task.spawn(function()
	local playerGui = joueur:WaitForChild("PlayerGui")
	local hud = playerGui:WaitForChild("PartieHUD", 60)
	local menu = hud and hud:WaitForChild("Menu", 30)
	local colonne = menu and menu:WaitForChild("ColonneDroite", 30)
	local barre = colonne and colonne:WaitForChild("ChoixLangue", 30)
	if not barre then
		return
	end
	local b = Instance.new("TextButton")
	b.Name = "BoutonReglages"
	b.LayoutOrder = -2 -- (tout à gauche de la rangée)
	b.Size = UDim2.new(0, 150, 0, 36) -- (bien visible : les boutons de langue ne sont plus là)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = "⚙️ RÉGLAGES"
	b.ZIndex = 22
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local trait = Instance.new("UIStroke")
	trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	trait.Color = OR
	trait.Thickness = 2
	trait.Transparency = 0.3
	trait.Parent = b
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 5)
	marge.PaddingBottom = UDim.new(0, 5)
	marge.Parent = b
	b.Activated:Connect(function()
		ouvrir(true)
	end)
	b.Parent = barre
	task.spawn(function()
		astuceReglages(b, menu :: GuiObject)
	end)
	-- (le menu se ferme : la page aussi)
	if menu:IsA("GuiObject") then
		menu:GetPropertyChangedSignal("Visible"):Connect(function()
			if not menu.Visible then
				ouvrir(false)
			end
		end)
	end
end)

---------------------------------------------------------------------
-- ⚙️ LE PETIT BOUTON EN JEU (en haut à droite, à gauche de « ☰ MENU ») :
-- on change ses réglages sans quitter la partie (aussi pendant une manche ou un chrono,
-- là où le bouton MENU est caché : il prend alors sa place).
---------------------------------------------------------------------
task.spawn(function()
	local playerGui = joueur:WaitForChild("PlayerGui")
	local hud = playerGui:WaitForChild("PartieHUD", 60) :: ScreenGui?
	if not hud then
		return
	end
	local menu = hud:WaitForChild("Menu", 30) :: GuiObject?
	local boutonMenu = hud:WaitForChild("BoutonMenu", 30) :: GuiObject?
	local g = Instance.new("ScreenGui")
	g.Name = "ReglagesEnJeu"
	g.ResetOnSpawn = false
	g.DisplayOrder = hud.DisplayOrder
	g.IgnoreGuiInset = hud.IgnoreGuiInset
	g.ScreenInsets = hud.ScreenInsets
	g.Parent = playerGui

	local b = Instance.new("TextButton")
	b.Name = "BoutonReglagesJeu"
	b.AnchorPoint = Vector2.new(1, 0)
	b.Size = UDim2.fromOffset(46, 46)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	b.BackgroundTransparency = 0.15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = "⚙️"
	b:SetAttribute("SansTraduction", true)
	b.Parent = g
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local trait = Instance.new("UIStroke")
	trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	trait.Color = OR
	trait.Thickness = 2
	trait.Parent = b
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 8)
	marge.PaddingBottom = UDim.new(0, 8)
	marge.PaddingLeft = UDim.new(0, 8)
	marge.PaddingRight = UDim.new(0, 8)
	marge.Parent = b
	b.Activated:Connect(function()
		ouvrir(true)
	end)

	game:GetService("RunService").RenderStepped:Connect(function()
		local montrer = joueur:GetAttribute("IntroFinie") == true
			and not (menu and menu.Visible)
			and not gui.Enabled
			and joueur:GetAttribute("EnTuto") ~= true
			and joueur:GetAttribute("MenuGarage") ~= true
			and joueur:GetAttribute("EnSalle") ~= true
			and joueur:GetAttribute("Spectateur") ~= true
			and joueur:GetAttribute("EnCeremonie") ~= true
			and joueur:GetAttribute("CacherBoutons") ~= true -- (fin de partie : rien par-dessus la carte du score)
			and not Ecran.InterfaceTactile() -- (📱 sur téléphone : les réglages sont dans le menu ☰, un seul bouton en haut)
		b.Visible = montrer
		if not montrer then
			return
		end
		-- (même taille et même hauteur que le bouton MENU ; juste à sa gauche s'il est là)
		local f = Ecran.Facteur()
		local cote = math.floor(46 * f + 0.5)
		b.Size = UDim2.fromOffset(cote, cote)
		if boutonMenu and boutonMenu.Visible and boutonMenu.AbsoluteSize.X > 0 then
			local p, t = boutonMenu.AbsolutePosition, boutonMenu.AbsoluteSize
			local origine = g.AbsolutePosition
			b.Position = UDim2.fromOffset(p.X - origine.X - 10, p.Y - origine.Y + (t.Y - cote) / 2)
		else
			b.Position = UDim2.new(1, -16, 0, 128) -- (la place du bouton MENU, caché pendant une manche)
		end
	end)
end)
