--[[
	PartieUI  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : PartieUI

	Ce que le joueur voit du mode en ligne « Police contre Fugitifs » :
	  • la barre d'état en haut (attente, prochaine manche, temps restant, fugitifs libres)
	  • l'animation du TIRAGE AU SORT (roulette 🚓 / 🏃, puis ta carte d'équipe)
	  • le fil des arrestations, l'écran « TU ES ARRÊTÉ », l'écran de victoire
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
-- 📱 Téléphone / tablette : bouton ☰ rond en haut à droite, bandeau plus petit qui s'efface tout seul
local UI_TACTILE = require(ReplicatedStorage:WaitForChild("Ecran")).InterfaceTactile()
local controles = require(joueur:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Partie = remotes:WaitForChild("Partie", 30)
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local TYPE = Config.TypeDePlace() -- "ToutEnUn", "Lobby", "Entrainement", "PoliceFugitifs", "DriftBattle"…
local Voyage = remotes:WaitForChild("Voyage", 10) -- (matchmaking entre les places)
local EN_LOBBY = TYPE == "Lobby"
local DANS_UNE_PLACE_DE_JEU = TYPE ~= "Lobby" and TYPE ~= "ToutEnUn"
if not Partie then
	return
end

local BLEU = Color3.fromRGB(70, 140, 255)
local ORANGE = Color3.fromRGB(255, 150, 40)
local FOND = Color3.fromRGB(15, 15, 20)

local gui = Instance.new("ScreenGui")
gui.Name = "PartieHUD"
-- Chaque élément s'affiche AU-DESSUS de son conteneur (sinon une page peut passer
-- sous son propre fond : contenu délavé, boutons du menu visibles au travers)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Parent = joueur:WaitForChild("PlayerGui")

local function texte(parent: Instance, taille: UDim2, position: UDim2, couleur: Color3, police: Enum.Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = taille
	t.Position = position
	t.BackgroundTransparency = 1
	t.TextColor3 = couleur
	t.Font = police or Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = ""
	local c = Instance.new("UIStroke")
	c.Thickness = 2
	c.Color = Color3.fromRGB(10, 10, 14)
	c.Parent = t
	t.Parent = parent
	return t
end

---------------------------------------------------------------------
-- Barre d'état (en haut au centre)
---------------------------------------------------------------------
local barre = Instance.new("Frame")
barre.AnchorPoint = Vector2.new(0.5, 0)
barre.Size = UDim2.new(0, 440, 0, 40)
barre.Position = UDim2.new(0.5, 0, 0, 8)
barre.BackgroundColor3 = FOND
barre.BackgroundTransparency = 1 -- (plus de bande noire en haut de l'écran : juste le texte, avec un contour)
barre.Parent = gui
Instance.new("UICorner", barre).CornerRadius = UDim.new(0, 10)
local texteBarre = texte(barre, UDim2.new(1, -20, 1, -10), UDim2.new(0, 10, 0, 5), Color3.new(1, 1, 1))
do
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Color = Color3.new(0, 0, 0)
	contour.Transparency = 0.2
	contour.Parent = texteBarre
end
-- 📱 Le bandeau se montre 4 s quand la situation change (arrivée, retour du menu, file d'attente…),
-- puis s'efface. (On ne regarde PAS le texte : il est réécrit toutes les secondes par le serveur.)
local derniereMajBarre = os.clock()
for _, nomAttr in ipairs({ "Role", "Pret", "EnTuto", "MenuGarage", "IntroFinie" }) do
	joueur:GetAttributeChangedSignal(nomAttr):Connect(function()
		derniereMajBarre = os.clock()
	end)
end
if UI_TACTILE then
	-- (440 px, c'était la moitié du haut d'un téléphone)
	local function tailleBarre()
		barre.Size = UDim2.fromOffset(math.floor(math.min(camera.ViewportSize.X * 0.36, 340)), 32)
	end
	tailleBarre()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(tailleBarre)
end

local function formatTemps(s: number): string
	return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

---------------------------------------------------------------------
-- Fil des arrestations (en bas à gauche)
---------------------------------------------------------------------
local fil = Instance.new("Frame")
fil.Size = UDim2.new(0, 380, 0, 140)
fil.Position = UDim2.new(0, 16, 1, -300)
fil.BackgroundTransparency = 1
fil.Parent = gui
local listeFil = Instance.new("UIListLayout")
listeFil.VerticalAlignment = Enum.VerticalAlignment.Bottom
listeFil.Padding = UDim.new(0, 4)
listeFil.Parent = fil
require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(fil) -- (réduit sur petit écran)

local function ajouterAuFil(message: string, couleur: Color3)
	if joueur:GetAttribute("EnTuto") then
		return -- (pendant le tuto : rien d'autre à lire que le tuto)
	end
	local l = texte(fil, UDim2.new(1, 0, 0, 26), UDim2.new(), couleur, Enum.Font.FredokaOne)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = message
	task.delay(6, function()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		task.wait(0.55)
		l:Destroy()
	end)
end

---------------------------------------------------------------------
-- Grand écran central (tirage, arrestation, victoire)
---------------------------------------------------------------------
local carte = Instance.new("Frame")
carte.Name = "CarteCentre" -- (le podium la cache en arrivant)
carte.AnchorPoint = Vector2.new(0.5, 0.5)
carte.Size = UDim2.new(0, 520, 0, 260)
carte.Position = UDim2.fromScale(0.5, 0.45)
carte.BackgroundColor3 = FOND
carte.BackgroundTransparency = 0.1
carte.Visible = false
carte.Parent = gui
Instance.new("UICorner", carte).CornerRadius = UDim.new(0, 18)
local bordCarte = Instance.new("UIStroke")
bordCarte.Thickness = 4
bordCarte.Parent = carte
local echelleCarte = Instance.new("UIScale")
echelleCarte.Parent = carte
local petitTitre = texte(carte, UDim2.new(1, -30, 0, 34), UDim2.new(0, 15, 0, 18), Color3.fromRGB(200, 200, 210), Enum.Font.FredokaOne)
local grandTitre = texte(carte, UDim2.new(1, -30, 0, 90), UDim2.new(0, 15, 0, 60), Color3.new(1, 1, 1))
local sousTitre = texte(carte, UDim2.new(1, -40, 0, 60), UDim2.new(0, 20, 0, 170), Color3.fromRGB(230, 230, 235), Enum.Font.GothamMedium)

local function montrerCarte(petit: string, grand: string, sous: string, couleur: Color3, duree: number?)
	petitTitre.Text = petit
	grandTitre.Text = grand
	grandTitre.TextColor3 = couleur
	sousTitre.Text = sous
	bordCarte.Color = couleur
	carte.Visible = true
	echelleCarte.Scale = 0.4 * require(ReplicatedStorage.Ecran).Facteur()
	TweenService:Create(echelleCarte, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = require(ReplicatedStorage.Ecran).Facteur() }):Play()
	if duree then
		local moi = grand
		task.delay(duree, function()
			if require(ReplicatedStorage:WaitForChild("Langue")).Source(grandTitre) == moi then -- (texte d'origine, même traduit)
				carte.Visible = false
			end
		end)
	end
end

---------------------------------------------------------------------
-- LE TABLEAU DE CLASSEMENT (fin de manche) : total de drift et meilleur drift
---------------------------------------------------------------------
local tableau = Instance.new("Frame")
tableau.AnchorPoint = Vector2.new(0.5, 0)
tableau.Size = UDim2.new(0, 520, 0, 300)
tableau.Position = UDim2.new(0.5, 0, 0.45, 140)
tableau.BackgroundColor3 = FOND
tableau.BackgroundTransparency = 0.1
tableau.Visible = false
tableau.ZIndex = 2
tableau.Parent = gui
Instance.new("UICorner", tableau).CornerRadius = UDim.new(0, 16)
local bordTableau = Instance.new("UIStroke")
bordTableau.Thickness = 3
bordTableau.Color = Color3.fromRGB(255, 205, 70)
bordTableau.Parent = tableau
local titreTableau = texte(tableau, UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 0, 8), Color3.fromRGB(255, 205, 70))
local lignesTableau = Instance.new("Frame")
lignesTableau.Size = UDim2.new(1, -24, 1, -54)
lignesTableau.Position = UDim2.new(0, 12, 0, 48)
lignesTableau.BackgroundTransparency = 1
lignesTableau.Parent = tableau
local dispositionLignes = Instance.new("UIListLayout")
dispositionLignes.Padding = UDim.new(0, 4)
dispositionLignes.SortOrder = Enum.SortOrder.LayoutOrder
dispositionLignes.Parent = lignesTableau
require(ReplicatedStorage.Ecran).Adapter(tableau)
do
	-- Quand la grande carte centrale (ou le classement) est affichée, les messages
	-- de drift et les autres textes du centre se cachent : rien ne se superpose
	local function majCentre()
		joueur:SetAttribute("CarteCentrale", (carte.Visible or tableau.Visible) or nil)
	end
	carte:GetPropertyChangedSignal("Visible"):Connect(majCentre)
	tableau:GetPropertyChangedSignal("Visible"):Connect(majCentre)
end

local function montrerClassement(titre: string, classement, duree: number)
	titreTableau.Text = titre
	for _, enfant in ipairs(lignesTableau:GetChildren()) do
		if enfant:IsA("TextLabel") then
			enfant:Destroy()
		end
	end
	local medailles = { "🥇", "🥈", "🥉" }
	for i, ligne in ipairs(classement or {}) do
		if i > 8 then
			break
		end
		local l = texte(lignesTableau, UDim2.new(1, 0, 0, 26), UDim2.new(), if ligne.nom == joueur.DisplayName then Color3.fromRGB(255, 230, 120) else Color3.new(1, 1, 1), Enum.Font.FredokaOne)
		l.LayoutOrder = i
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = ("%s %d. %s   ·   %d pts   ·   meilleur drift %d"):format(medailles[i] or "  ", i, ligne.nom, ligne.total, ligne.meilleur)
	end
	tableau.Visible = true
	task.delay(duree, function()
		tableau.Visible = false
	end)
end

---------------------------------------------------------------------
-- LA PAGE D'ATTENTE (avant chaque manche) : on ne roule pas, on attend
-- le tirage au sort pendant que la caméra survole le mall
---------------------------------------------------------------------
local page = Instance.new("Frame")
page.Name = "PageAttente"
page.Size = UDim2.fromScale(1, 1)
page.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
page.BackgroundTransparency = 0.35
page.Visible = false
page.ZIndex = 0
page.Parent = gui
local degradePage = Instance.new("UIGradient")
degradePage.Rotation = 90
degradePage.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 0.1) })
degradePage.Parent = page
local titrePage = texte(page, UDim2.new(0.8, 0, 0, 70), UDim2.new(0.1, 0, 0.12, 0), Color3.fromRGB(255, 205, 70))
titrePage.Text = "MALL DRIFT"
local sousTitrePage = texte(page, UDim2.new(0.8, 0, 0, 40), UDim2.new(0.1, 0, 0.12, 78), Color3.new(1, 1, 1))
sousTitrePage.Text = "🚓 POLICE  vs  FUGITIFS 🏃"
local comptePage = texte(page, UDim2.new(0.6, 0, 0, 46), UDim2.new(0.2, 0, 0.72, 0), Color3.fromRGB(255, 215, 80))
local listePage = texte(page, UDim2.new(0.7, 0, 0, 30), UDim2.new(0.15, 0, 0.8, 0), Color3.fromRGB(220, 220, 230), Enum.Font.FredokaOne)
local aidePage = texte(page, UDim2.new(0.7, 0, 0, 24), UDim2.new(0.15, 0, 0.86, 0), Color3.fromRGB(180, 180, 190), Enum.Font.GothamMedium)
aidePage.Text = "Le tirage au sort décide de ton équipe. Les fugitifs partent au sud, la police au nord !"

local enSalle = false
local angleSalle = 0
local nombreBots = 0

local function majListe()
	local noms = {}
	for _, j in ipairs(Players:GetPlayers()) do
		table.insert(noms, j.DisplayName)
	end
	listePage.Text = "Joueurs : " .. table.concat(noms, ", ") .. (if nombreBots > 0 then ("  (+%d bot de test 🤖)"):format(nombreBots) else "")
end

local function surSalle()
	local doitEtreEnSalle = joueur:GetAttribute("EnSalle") == true and joueur:GetAttribute("IntroFinie") == true
	if doitEtreEnSalle == enSalle then
		return
	end
	enSalle = doitEtreEnSalle
	-- (pendant la recherche de partie, c'est l'écran de recherche qui s'affiche, pas cette page)
	page.Visible = enSalle and not (joueur:GetAttribute("Pret") == true and joueur:GetAttribute("Role") == nil)
	if enSalle then
		controles:Disable()
		camera.CameraType = Enum.CameraType.Scriptable
		majListe()
	else
		controles:Enable()
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if not (h and h.SeatPart) then
			camera.CameraType = Enum.CameraType.Custom -- (au volant, c'est la caméra du kart qui commande)
		end
	end
end
joueur:GetAttributeChangedSignal("EnSalle"):Connect(surSalle)
joueur:GetAttributeChangedSignal("Role"):Connect(function()
	if enSalle then -- (tirage au sort : la page revient sous l'animation de l'équipe)
		page.Visible = not (joueur:GetAttribute("Pret") == true and joueur:GetAttribute("Role") == nil)
	end
end)
joueur:GetAttributeChangedSignal("IntroFinie"):Connect(surSalle)
Players.PlayerAdded:Connect(majListe)
Players.PlayerRemoving:Connect(function()
	task.defer(majListe)
end)

-- La caméra survole l'atrium du mall pendant l'attente
RunService.RenderStepped:Connect(function(dt)
	if not enSalle then
		return
	end
	angleSalle += dt * 0.15
	local pos = Vector3.new(math.cos(angleSalle) * 24, 34, math.sin(angleSalle) * 95)
	camera.CFrame = CFrame.lookAt(pos, Vector3.new(0, 8, 0))
end)

---------------------------------------------------------------------
-- L'ÉCRAN DE CHARGEMENT (voyage entre le lobby et les places de jeu)
---------------------------------------------------------------------
local function creerEcranChargement(parent: Instance): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
	f.ZIndex = 100
	f.Parent = parent
	local t1 = Instance.new("TextLabel")
	t1.AnchorPoint = Vector2.new(0.5, 0.5)
	t1.Size = UDim2.new(0.8, 0, 0, 70)
	t1.Position = UDim2.fromScale(0.5, 0.42)
	t1.BackgroundTransparency = 1
	t1.Font = Enum.Font.FredokaOne
	t1.TextScaled = true
	t1.TextColor3 = Color3.fromRGB(255, 205, 70)
	t1.Text = "MALL DRIFT"
	t1.ZIndex = 101
	t1.Parent = f
	local t2 = Instance.new("TextLabel")
	t2.AnchorPoint = Vector2.new(0.5, 0.5)
	t2.Size = UDim2.new(0.7, 0, 0, 36)
	t2.Position = UDim2.fromScale(0.5, 0.54)
	t2.BackgroundTransparency = 1
	t2.Font = Enum.Font.FredokaOne
	t2.TextScaled = true
	t2.TextColor3 = Color3.new(1, 1, 1)
	t2.Text = "Chargement…"
	t2.ZIndex = 101
	t2.Parent = f
	return f, t2
end
local ecranVoyage, texteVoyage = creerEcranChargement(gui)
ecranVoyage.Name = "EcranVoyage" -- (KartController cache le bouton CONDUIRE pendant ce chargement)
ecranVoyage.Visible = false
-- (le même écran reste affiché pendant la téléportation)
local guiTeleport = Instance.new("ScreenGui")
guiTeleport.Name = "ChargementVoyage"
guiTeleport.IgnoreGuiInset = true
creerEcranChargement(guiTeleport)
pcall(function()
	TeleportService:SetTeleportGui(guiTeleport)
end)

---------------------------------------------------------------------
-- LE MENU : choisir son mode de jeu
--   🏁 ENTRAÎNEMENT : drift libre, la police du mall (bots) te poursuit
--   🌐 JOUER EN LIGNE : Police contre Fugitifs avec de vrais joueurs
--   🎨 GARAGE VIP : personnaliser son kart
-- Il s'ouvre après l'intro, puis avec le bouton « ☰ MENU » (en bas à droite).
---------------------------------------------------------------------
local VIOLET = Color3.fromRGB(110, 60, 220)

local boutonMenu = Instance.new("TextButton")
boutonMenu.Name = "BoutonMenu"
boutonMenu.AnchorPoint = Vector2.new(1, 0) -- en haut à droite, sous le score (en bas, il y a les boutons tactiles)
boutonMenu.Size = UDim2.new(0, 170, 0, 46)
boutonMenu.Position = UDim2.new(1, -16, 0, 128)
boutonMenu.Font = Enum.Font.FredokaOne
boutonMenu.TextScaled = true
boutonMenu.TextColor3 = Color3.new(1, 1, 1)
boutonMenu.BackgroundColor3 = VIOLET
boutonMenu.Text = "☰ MENU"
boutonMenu.ZIndex = 5
boutonMenu.Parent = gui
Instance.new("UICorner", boutonMenu).CornerRadius = UDim.new(0, 14)
if UI_TACTILE then
	-- 📱 un seul bouton ☰ rond de 46 px (la taille d'un doigt), dans la rangée de la barre Roblox
	-- (le caractère ☰ n'existe pas dans la police du jeu : le bouton était vide → 3 traits dessinés)
	boutonMenu.Text = ""
	boutonMenu.Size = UDim2.fromOffset(46, 46)
	local traits = Instance.new("Frame")
	traits.Name = "Traits"
	traits.AnchorPoint = Vector2.new(0.5, 0.5)
	traits.Position = UDim2.fromScale(0.5, 0.5)
	traits.Size = UDim2.fromOffset(22, 18)
	traits.BackgroundTransparency = 1
	traits.ZIndex = 6
	traits.Parent = boutonMenu
	for k = 0, 2 do
		local trait = Instance.new("Frame")
		trait.Size = UDim2.new(1, 0, 0, 3)
		trait.Position = UDim2.fromOffset(0, k * 7.5)
		trait.BackgroundColor3 = Color3.new(1, 1, 1)
		trait.BorderSizePixel = 0
		trait.ZIndex = 6
		trait.Parent = traits
		Instance.new("UICorner", trait).CornerRadius = UDim.new(0.5, 0)
	end
	local coche = Instance.new("TextLabel")
	coche.Name = "EnFile"
	coche.AnchorPoint = Vector2.new(1, 0)
	coche.Position = UDim2.new(1, 6, 0, -6)
	coche.Size = UDim2.fromOffset(20, 20)
	coche.BackgroundColor3 = Color3.fromRGB(40, 190, 90)
	coche.Text = "✓"
	coche.Font = Enum.Font.GothamBold
	coche.TextScaled = true
	coche.TextColor3 = Color3.new(1, 1, 1)
	coche.Visible = false
	coche.ZIndex = 7
	coche.Parent = boutonMenu
	coche:SetAttribute("SansTraduction", true)
	Instance.new("UICorner", coche).CornerRadius = UDim.new(0.5, 0)
	boutonMenu:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	local GuiServiceMenu = game:GetService("GuiService")
	local function placerBoutonMenu()
		local _, droite = require(ReplicatedStorage.Ecran).Marges()
		local barreRoblox = GuiServiceMenu.TopbarInset
		local y = if barreRoblox.Height > 0 then barreRoblox.Min.Y + (barreRoblox.Height - 46) / 2 else 6
		boutonMenu.Position = UDim2.new(1, -droite - 10, 0, math.max(2, y))
	end
	placerBoutonMenu()
	GuiServiceMenu:GetPropertyChangedSignal("TopbarInset"):Connect(placerBoutonMenu)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerBoutonMenu)
else
	require(ReplicatedStorage.Ecran).Adapter(boutonMenu)
end
local bordMenu = Instance.new("UIStroke")
bordMenu.Thickness = 3
bordMenu.Color = Color3.new(1, 1, 1)
bordMenu.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bordMenu.Parent = boutonMenu
local margeMenu = Instance.new("UIPadding")
margeMenu.PaddingTop = UDim.new(0, 10)
margeMenu.PaddingBottom = UDim.new(0, 10)
margeMenu.Parent = boutonMenu

local fondMenu = Instance.new("Frame")
fondMenu.Name = "Menu"
fondMenu.Size = UDim2.fromScale(1, 1)
fondMenu.BackgroundColor3 = Color3.fromRGB(5, 5, 10)
fondMenu.BackgroundTransparency = 0
fondMenu.Visible = false
fondMenu.ZIndex = 20
fondMenu.Parent = gui
-- 📷 Les 3 boutons « Captures » de Roblox (vidéo, photo, galerie) se posaient par-dessus
-- le menu et ses pages (ex. l'aperçu 3D du magasin) : on les cache tant que le menu est ouvert.
do
	local StarterGuiCaptures = game:GetService("StarterGui")
	local function majCaptures()
		pcall(function()
			StarterGuiCaptures:SetCoreGuiEnabled(Enum.CoreGuiType.Captures, not fondMenu.Visible)
		end)
	end
	fondMenu:GetPropertyChangedSignal("Visible"):Connect(majCaptures)
	task.defer(majCaptures)
end
-- Dégradé : sombre à gauche (sous les boutons), transparent à droite (on voit la carte)
local degradeMenu = Instance.new("UIGradient")
degradeMenu.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.15),
	NumberSequenceKeypoint.new(0.42, 0.55),
	NumberSequenceKeypoint.new(0.7, 1),
	NumberSequenceKeypoint.new(1, 1),
})
degradeMenu.Parent = fondMenu

local colonne = Instance.new("Frame")
colonne.Name = "Colonne"
colonne.Size = UDim2.new(0, 470, 1, 0)
colonne.Position = UDim2.new(0, 46, 0, 0)
colonne.BackgroundTransparency = 1
colonne.ZIndex = 21
colonne.Parent = fondMenu

-- (la colonne rétrécit un peu sur les petits écrans)
local echelleColonne = Instance.new("UIScale")
echelleColonne.Parent = colonne
local function ajusterColonne()
	echelleColonne.Scale = math.clamp(camera.ViewportSize.Y / 920, 0.5, 1)
end
ajusterColonne() -- (ensuite, c'est ajusterDroite qui règle les 2 colonnes selon leur contenu)

local POLICE_COURSE = Font.fromEnum(Enum.Font.FredokaOne)
local ROUGE_MENU = Color3.fromRGB(225, 30, 45)

-- Le titre : GOLDEN MALL en blanc, DRIFT en rouge
local titreMenu = texte(colonne, UDim2.new(1, 0, 0, 72), UDim2.new(0, 0, 0.05, 0), Color3.new(1, 1, 1))
titreMenu.RichText = true
titreMenu.Text = 'MALL <font color="#E11E2D">DRIFT</font>'
titreMenu.FontFace = POLICE_COURSE
titreMenu.TextXAlignment = Enum.TextXAlignment.Left
titreMenu.ZIndex = 22
local slogan = texte(colonne, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0.05, 82), Color3.new(1, 1, 1))
slogan.Text = ""
slogan.Visible = false
slogan.FontFace = POLICE_COURSE
slogan.TextXAlignment = Enum.TextXAlignment.Left
slogan.ZIndex = 22
local sousTitreMenu = texte(colonne, UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0.05, 80), Color3.fromRGB(215, 215, 222), Enum.Font.GothamMedium)
sousTitreMenu.Text = "Le plus grand mall de " .. Config.Lieu
sousTitreMenu.TextXAlignment = Enum.TextXAlignment.Left
sousTitreMenu.ZIndex = 22

local listeBoutons = Instance.new("Frame")
listeBoutons.Size = UDim2.new(1, 0, 0, 0)
listeBoutons.AutomaticSize = Enum.AutomaticSize.Y
listeBoutons.Position = UDim2.new(0, 0, 0.05, 116)
listeBoutons.BackgroundTransparency = 1
listeBoutons.ZIndex = 21
listeBoutons.Parent = colonne
local dispositionBoutons = Instance.new("UIListLayout")
dispositionBoutons.Padding = UDim.new(0, 8)
dispositionBoutons.SortOrder = Enum.SortOrder.LayoutOrder
dispositionBoutons.Parent = listeBoutons

local boutonsMenu = {} -- (pour l'animation d'arrivée)
local ordreMenu = 0

-- Une carte du menu : icône + titre + description + flèche.
-- principal = le gros bouton rouge (JOUER) ; petit = les modes sous JOUER
local function carteMode(icone: string, titre: string, description: string, couleur: Color3, principal: boolean?, parent: Instance?, petit: boolean?): (TextButton, TextLabel, TextLabel)
	local hauteur = if principal then 90 elseif petit then 48 else 58
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, hauteur)
	ordreMenu += 1
	b.LayoutOrder = ordreMenu
	b.BackgroundColor3 = if principal then ROUGE_MENU elseif petit then Color3.fromRGB(32, 30, 36) else Color3.fromRGB(20, 20, 24)
	b.BackgroundTransparency = if principal then 0 else 0.08
	b.Text = ""
	b.AutoButtonColor = false
	b.ZIndex = 22
	b.Parent = parent or listeBoutons
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
	local bord = Instance.new("UIStroke")
	bord.Thickness = 1
	bord.Color = if principal then Color3.fromRGB(255, 110, 120) else Color3.fromRGB(60, 60, 70)
	bord.Transparency = if principal then 0.3 else 0.4
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = b
	-- Relief : un bord épais en bas, plus foncé (comme un vrai bouton de jeu)
	local relief = Instance.new("Frame")
	relief.AnchorPoint = Vector2.new(0, 1)
	relief.Size = UDim2.new(1, 0, 0, 5)
	relief.Position = UDim2.new(0, 0, 1, 0)
	relief.BackgroundColor3 = if principal then Color3.fromRGB(140, 10, 25) else couleur:Lerp(Color3.new(0, 0, 0), 0.35)
	relief.BorderSizePixel = 0
	relief.ZIndex = 23
	relief.Parent = b
	local decalage = if principal then 26 else 64
	-- Pastille d'icône bien colorée (style bonbon : dégradé clair → vif, contour blanc)
	local pastille = Instance.new("Frame")
	pastille.Size = UDim2.fromOffset(if petit then 38 else 44, if petit then 38 else 44)
	pastille.Position = UDim2.new(0, 12, 0.5, if petit then -19 else -22)
	pastille.BackgroundColor3 = Color3.new(1, 1, 1)
	pastille.Visible = not principal
	pastille.ZIndex = 23
	pastille.Parent = b
	Instance.new("UICorner", pastille).CornerRadius = UDim.new(0, 10)
	local degradePastille = Instance.new("UIGradient")
	degradePastille.Color = ColorSequence.new(couleur:Lerp(Color3.new(1, 1, 1), 0.35), couleur:Lerp(Color3.new(0, 0, 0), 0.15))
	degradePastille.Rotation = 90
	degradePastille.Parent = pastille
	local contourPastille = Instance.new("UIStroke")
	contourPastille.Color = Color3.new(1, 1, 1)
	contourPastille.Transparency = 0.55
	contourPastille.Thickness = 2
	contourPastille.Parent = pastille
	local i = texte(pastille, UDim2.new(1, -12, 1, -12), UDim2.fromOffset(6, 6), Color3.new(1, 1, 1))
	i.Text = icone
	i.ZIndex = 24
	-- Vraie icône (image) si elle est réglée dans Config.Icones
	local image = Config.ImageIcone(icone)
	if image then
		i.Visible = false
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -12, 1, -12)
		img.Position = UDim2.fromOffset(6, 6)
		img.BackgroundTransparency = 1
		Config.PoserIcone(img, image)
		img.ZIndex = 24
		img.Parent = pastille
	end
	local t = texte(b, UDim2.new(1, -decalage - 70, 0, if principal then 40 elseif petit then 21 else 24), UDim2.new(0, decalage, 0, if principal then 12 elseif petit then 5 else 8), Color3.new(1, 1, 1))
	t.Text = titre
	t.FontFace = POLICE_COURSE
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 23
	local d = texte(b, UDim2.new(1, -decalage - 70, 0, if principal then 18 elseif petit then 14 else 15), UDim2.new(0, decalage, 0, if principal then 58 elseif petit then 28 else 34), Color3.fromRGB(220, 220, 228), Enum.Font.GothamMedium)
	d.Text = description
	d.TextXAlignment = Enum.TextXAlignment.Left
	d.ZIndex = 23
	local fleche = texte(b, UDim2.new(0, if principal then 48 else 24, 0, if principal then 48 else 24), UDim2.new(1, if principal then -74 else -40, 0.5, if principal then -24 else -12), Color3.new(1, 1, 1))
	fleche.Text = if principal then "»" else "›"
	fleche.ZIndex = 23
	-- Reflet qui balaie le gros bouton rouge
	if principal then
		local reflet = Instance.new("UIGradient")
		reflet.Color = ColorSequence.new(Color3.new(1, 1, 1))
		reflet.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0),
			NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(0.55, 0), NumberSequenceKeypoint.new(1, 0),
		})
		reflet.Rotation = 20
		reflet.Parent = b
		task.spawn(function()
			while b.Parent do
				reflet.Offset = Vector2.new(-1, 0)
				TweenService:Create(reflet, TweenInfo.new(1.2, Enum.EasingStyle.Sine), { Offset = Vector2.new(1, 0) }):Play()
				task.wait(3)
			end
		end)
	end
	-- Survol : la carte s'éclaire et la flèche avance
	local echelle = Instance.new("UIScale")
	echelle.Parent = b
	local couleurFond = b.BackgroundColor3
	local positionFleche = fleche.Position
	b.MouseEnter:Connect(function()
		TweenService:Create(echelle, TweenInfo.new(0.15), { Scale = 1.03 }):Play()
		TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = if principal then Color3.fromRGB(245, 50, 65) else Color3.fromRGB(40, 40, 48) }):Play()
		TweenService:Create(fleche, TweenInfo.new(0.15), { Position = positionFleche + UDim2.fromOffset(8, 0) }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(echelle, TweenInfo.new(0.15), { Scale = 1 }):Play()
		TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = couleurFond }):Play()
		TweenService:Create(fleche, TweenInfo.new(0.15), { Position = positionFleche }):Play()
	end)
	if not petit then
		table.insert(boutonsMenu, b)
	end
	return b, t, d
end

-- ⭐ LA VEDETTE DU MENU : le mode EN LIGNE (de vrais joueurs, 4 contre 4)
-- Grande carte aux couleurs des gyrophares, tout en haut : c'est ce qui donne envie de jouer
local carteVedette = Instance.new("TextButton")
do
	ordreMenu += 1
	carteVedette.Name = "CarteVedetteEnLigne"
	carteVedette.LayoutOrder = ordreMenu
	carteVedette.Size = UDim2.new(1, 0, 0, 88)
	carteVedette.BackgroundColor3 = Color3.new(1, 1, 1)
	carteVedette.AutoButtonColor = false
	carteVedette.Text = ""
	carteVedette.ZIndex = 22
	carteVedette.Parent = listeBoutons
	Instance.new("UICorner", carteVedette).CornerRadius = UDim.new(0, 6)
	local degrade = Instance.new("UIGradient")
	degrade.Name = "Gyrophare"
	degrade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 60, 230)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(25, 25, 45)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(25, 25, 45)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(230, 25, 45)),
	})
	degrade.Parent = carteVedette
	local contour = Instance.new("UIStroke")
	contour.Name = "Contour"
	contour.Thickness = 2
	contour.Color = Color3.new(1, 1, 1)
	contour.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	contour.Parent = carteVedette
	Instance.new("UIScale", carteVedette)
	local icone = Instance.new("TextLabel")
	icone.BackgroundTransparency = 1
	icone.Size = UDim2.fromOffset(64, 64)
	icone.Position = UDim2.new(0, 10, 0.5, -32)
	icone.Text = "🚓"
	icone.TextScaled = true
	icone.ZIndex = 23
	icone.Parent = carteVedette
	-- (s'arrête avant le badge « ● EN LIGNE » : 92 px + marges)
	local titre = texte(carteVedette, UDim2.new(1, -196, 0, 32), UDim2.fromOffset(82, 10), Color3.new(1, 1, 1))
	titre.Text = "POLICE vs FUGITIFS"
	titre.FontFace = POLICE_COURSE
	titre.TextXAlignment = Enum.TextXAlignment.Left
	titre.TextStrokeTransparency = 0.4
	titre.ZIndex = 23
	local sous = texte(carteVedette, UDim2.new(1, -180, 0, 22), UDim2.fromOffset(82, 44), Color3.fromRGB(255, 225, 120), Enum.Font.FredokaOne)
	sous.Name = "SousTitre"
	sous.Text = "⚔️ 4 CONTRE 4 · de VRAIS joueurs !"
	sous.TextXAlignment = Enum.TextXAlignment.Left
	sous.ZIndex = 23
	local connectes = texte(carteVedette, UDim2.new(1, -180, 0, 16), UDim2.fromOffset(82, 66), Color3.fromRGB(220, 225, 240), Enum.Font.GothamMedium)
	connectes.Name = "Connectes"
	connectes.Text = ""
	connectes.TextXAlignment = Enum.TextXAlignment.Left
	connectes.ZIndex = 23
	-- Badge « EN LIGNE » qui clignote
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Size = UDim2.fromOffset(92, 24)
	badge.Position = UDim2.new(1, -10, 0, 10)
	badge.BackgroundColor3 = Color3.fromRGB(230, 25, 45)
	badge.Font = Enum.Font.FredokaOne
	badge.TextScaled = true
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Text = "● EN LIGNE"
	badge.ZIndex = 24
	badge.Parent = carteVedette
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0.5, 0)
	local margeBadge = Instance.new("UIPadding")
	margeBadge.PaddingTop = UDim.new(0, 3)
	margeBadge.PaddingBottom = UDim.new(0, 3)
	margeBadge.Parent = badge
	local jouer = Instance.new("TextLabel")
	jouer.AnchorPoint = Vector2.new(1, 1)
	jouer.Size = UDim2.fromOffset(78, 30)
	jouer.Position = UDim2.new(1, -10, 1, -10)
	jouer.BackgroundColor3 = Color3.new(1, 1, 1)
	jouer.Font = Enum.Font.FredokaOne
	jouer.TextScaled = true
	jouer.TextColor3 = Color3.fromRGB(20, 20, 30)
	jouer.Text = "GO ▶"
	jouer.ZIndex = 24
	jouer.Parent = carteVedette
	Instance.new("UICorner", jouer).CornerRadius = UDim.new(0, 6)
	local margeJouer = Instance.new("UIPadding")
	margeJouer.PaddingTop = UDim.new(0, 5)
	margeJouer.PaddingBottom = UDim.new(0, 5)
	margeJouer.Parent = jouer
	table.insert(boutonsMenu, carteVedette)
end

-- JOUER : ouvre / ferme la liste des 3 modes juste en dessous
local carteJouer, _, descJouer = carteMode("", "JOUER", "Choisis ton mode", ROUGE_MENU, true)
local listeModes = Instance.new("Frame")
ordreMenu += 1
listeModes.LayoutOrder = ordreMenu
listeModes.Size = UDim2.new(1, -24, 0, 0)
listeModes.BackgroundTransparency = 1
listeModes.ClipsDescendants = true
listeModes.ZIndex = 21
listeModes.Parent = listeBoutons
local margeModes = Instance.new("UIPadding")
margeModes.PaddingLeft = UDim.new(0, 24)
margeModes.Parent = listeModes
local dispoModes = Instance.new("UIListLayout")
dispoModes.Padding = UDim.new(0, 6)
dispoModes.SortOrder = Enum.SortOrder.LayoutOrder
dispoModes.Parent = listeModes
local carteEntrainement = carteMode("🏁", "ENTRAÎNEMENT", "Drift libre", Color3.fromRGB(40, 220, 110), false, listeModes, true)
local carteEnLigne, titreEnLigne, descEnLigne = carteMode("🌐", "EN LIGNE", "Police contre Fugitifs", Color3.fromRGB(50, 140, 255), false, listeModes, true)
local carteBattle = carteMode("🔥", "DRIFT BATTLE", "1 minute, meilleur score", Color3.fromRGB(255, 60, 130), false, listeModes, true)
local carteChrono = carteMode("⏱️", "CHRONO", "Solo ou course en ligne", Color3.fromRGB(255, 200, 40), false, listeModes, true)
do -- 🔒 PARTIE PRIVÉE (la page est gérée par le script « PartiePrivee »)
	local cartePrivee, _, descPrivee = carteMode("🔒", "PARTIE PRIVÉE", "Joue seulement avec tes amis", Color3.fromRGB(150, 90, 255), false, listeModes, true)
	cartePrivee.Name = "CartePrivee"
	descPrivee.Name = "Description"
	cartePrivee.Activated:Connect(function()
		joueur:SetAttribute("OuvrirPartiePrivee", true)
	end)
end
local HAUTEUR_MODES = 5 * 48 + 4 * 6 + 2
local modesOuverts = false
local function ouvrirModes(ouvert: boolean)
	modesOuverts = ouvert
	TweenService:Create(listeModes, TweenInfo.new(0.3, Enum.EasingStyle.Quint), { Size = UDim2.new(1, -24, 0, if ouvert then HAUTEUR_MODES else 0) }):Play()
	descJouer.Text = if ouvert then "Choisis ton mode" else "Choisis ton mode"
end
carteJouer.Activated:Connect(function()
	ouvrirModes(not modesOuverts)
end)

local carteLobby = carteMode("", "RETOUR AU LOBBY", "Change de mode ou personnalise ton kart", ROUGE_MENU, true)
local carteGarage = carteMode("🔧", "GARAGE", "Personnalise ton kart", Color3.fromRGB(255, 130, 20))
local carteRoue = carteMode("🎡", "ROUE DU JOUR", "1 tour gratuit par jour", Color3.fromRGB(255, 195, 0))
local carteMagasin = carteMode("🛒", "MAGASIN", "Karts, traînées, packs", Color3.fromRGB(240, 50, 200))
local carteClassement = carteMode("🏆", "CLASSEMENT", "Top 10 de la semaine", Color3.fromRGB(255, 170, 0))
local carteTuto = carteMode("📖", "TUTO", "Apprends à drifter", Color3.fromRGB(0, 200, 230))
-- Dans une place de jeu (entraînement, partie, défi) : « retour au lobby » à la place de JOUER
-- (le menu d'accueil est le même partout : JOUER marche aussi depuis un mode de jeu)
carteLobby.Visible = false

-- En bas à droite : l'offre du moment (le kart exclusif)
local offrePromo = nil
for _, offre in ipairs(Config.Boutique or {}) do
	if offre.Promo and not offrePromo then
		offrePromo = offre -- (la 1re offre « Promo » : le kart exclusif)
	end
end
local cartePromo = Instance.new("TextButton")
cartePromo.AnchorPoint = Vector2.new(1, 1)
cartePromo.Size = UDim2.new(0, 430, 0, 120)
cartePromo.Position = UDim2.new(1, -40, 1, -40)
cartePromo.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
cartePromo.BackgroundTransparency = 0.05
cartePromo.AutoButtonColor = false
cartePromo.Text = ""
cartePromo.ZIndex = 22
cartePromo.Visible = offrePromo ~= nil
cartePromo.Parent = fondMenu
Instance.new("UICorner", cartePromo).CornerRadius = UDim.new(0, 4)
local bordPromo = Instance.new("UIStroke")
bordPromo.Thickness = 2
bordPromo.Color = Color3.fromRGB(255, 120, 230)
bordPromo.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bordPromo.Parent = cartePromo
local degradeBordPromo = Instance.new("UIGradient") -- contour arc-en-ciel qui tourne
degradeBordPromo.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 200)),
	ColorSequenceKeypoint.new(0.33, Color3.fromRGB(120, 200, 255)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 230, 90)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 90, 200)),
})
degradeBordPromo.Parent = bordPromo
local barrePromo = Instance.new("Frame")
barrePromo.Size = UDim2.new(0, 5, 1, 0)
barrePromo.BackgroundColor3 = ROUGE_MENU
barrePromo.BorderSizePixel = 0
barrePromo.ZIndex = 23
barrePromo.Parent = cartePromo
local etiquettePromo = Instance.new("TextLabel")
etiquettePromo.Size = UDim2.new(0, 150, 0, 22)
etiquettePromo.Position = UDim2.new(0, 22, 0, 14)
etiquettePromo.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
etiquettePromo.TextColor3 = Color3.new(1, 1, 1)
etiquettePromo.Font = Enum.Font.FredokaOne
etiquettePromo.TextScaled = true
etiquettePromo.Text = "EXCLUSIF"
etiquettePromo.ZIndex = 23
etiquettePromo.Parent = cartePromo
Instance.new("UICorner", etiquettePromo).CornerRadius = UDim.new(0, 4)
local textePromo = texte(cartePromo, UDim2.new(1, -190, 0, 30), UDim2.new(0, 22, 0, 44), Color3.new(1, 1, 1))
textePromo.Text = offrePromo and offrePromo.Nom or ""
textePromo.FontFace = POLICE_COURSE
textePromo.TextXAlignment = Enum.TextXAlignment.Left
textePromo.ZIndex = 23
local prixPromo = texte(cartePromo, UDim2.new(1, -190, 0, 30), UDim2.new(0, 22, 0, 78), Color3.fromRGB(210, 210, 220), Enum.Font.GothamMedium)
prixPromo.Text = offrePromo and offrePromo.Description or ""
prixPromo.TextXAlignment = Enum.TextXAlignment.Left
prixPromo.TextYAlignment = Enum.TextYAlignment.Top
prixPromo.TextWrapped = true
prixPromo.ZIndex = 23
local boutonVoirPromo = Instance.new("TextLabel")
boutonVoirPromo.AnchorPoint = Vector2.new(1, 0.5)
boutonVoirPromo.Size = UDim2.new(0, 140, 0, 50)
boutonVoirPromo.Position = UDim2.new(1, -16, 0.5, 0)
boutonVoirPromo.BackgroundColor3 = ROUGE_MENU
boutonVoirPromo.TextColor3 = Color3.new(1, 1, 1)
boutonVoirPromo.FontFace = POLICE_COURSE
boutonVoirPromo.TextScaled = true
boutonVoirPromo.Text = offrePromo and offrePromo.PrixAffiche or "VOIR"
boutonVoirPromo.ZIndex = 23
boutonVoirPromo.Parent = cartePromo
Instance.new("UICorner", boutonVoirPromo).CornerRadius = UDim.new(0, 4)
local margeVoir = Instance.new("UIPadding")
margeVoir.PaddingTop = UDim.new(0, 12)
margeVoir.PaddingBottom = UDim.new(0, 12)
margeVoir.Parent = boutonVoirPromo
task.spawn(function()
	while cartePromo.Parent do
		degradeBordPromo.Rotation = (degradeBordPromo.Rotation + 3) % 360
		task.wait(0.03)
	end
end)

-- En haut à droite : pièces et niveau
local piecesMenu = texte(fondMenu, UDim2.new(0, 300, 0, 26), UDim2.new(1, -400, 0, 74), Color3.fromRGB(255, 220, 90), Enum.Font.FredokaOne)
piecesMenu.TextXAlignment = Enum.TextXAlignment.Right
piecesMenu.ZIndex = 22
piecesMenu.Text = "💰 0 pièces"


local boutonFermerMenu = Instance.new("TextButton")
boutonFermerMenu.AnchorPoint = Vector2.new(1, 0)
boutonFermerMenu.Size = UDim2.new(0, 54, 0, 54)
boutonFermerMenu.Position = UDim2.new(1, -24, 0, 60)
boutonFermerMenu.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
boutonFermerMenu.TextColor3 = Color3.new(1, 1, 1)
boutonFermerMenu.Font = Enum.Font.FredokaOne
boutonFermerMenu.TextScaled = true
boutonFermerMenu.Text = "✕"
boutonFermerMenu.ZIndex = 22
boutonFermerMenu.Parent = fondMenu
Instance.new("UICorner", boutonFermerMenu).CornerRadius = UDim.new(0, 12)

-- LA COLONNE DE DROITE : tout est rangé dedans, l'un sous l'autre (rien ne se chevauche) :
--   [💰 pièces · niveau] [✕]   puis 🔴 EN DIRECT, les cadeaux (script Cadeaux), l'offre exclusive
local colonneDroite = Instance.new("Frame")
colonneDroite.Name = "ColonneDroite"
colonneDroite.AnchorPoint = Vector2.new(1, 0)
colonneDroite.Size = UDim2.new(0, 300, 0, 0)
colonneDroite.AutomaticSize = Enum.AutomaticSize.Y
colonneDroite.Position = UDim2.new(1, -30, 0, 50)
colonneDroite.BackgroundTransparency = 1
colonneDroite.ZIndex = 21
colonneDroite.Parent = fondMenu
local dispoDroite = Instance.new("UIListLayout")
dispoDroite.Padding = UDim.new(0, 10)
dispoDroite.SortOrder = Enum.SortOrder.LayoutOrder
dispoDroite.HorizontalAlignment = Enum.HorizontalAlignment.Right
dispoDroite.Parent = colonneDroite
local echelleDroite = Instance.new("UIScale")
echelleDroite.Parent = colonneDroite
local function ajusterDroite()
	-- Les 2 colonnes rétrécissent selon la hauteur de l'écran ET selon leur contenu :
	-- tout doit tenir à l'écran, sans jamais se chevaucher (téléphone compris)
	local ecran = camera.ViewportSize
	local base = math.clamp(ecran.Y / 920, 0.5, 1)
	-- (sous la barre Roblox du haut : logo, menu ☰, chat… jamais par-dessus le titre)
	local hautBarre = math.max(game:GetService("GuiService").TopbarInset.Max.Y + 8, 0)
	-- Droite : hauteur réelle du contenu (sans l'échelle), sous les 50 px du haut
	local hautDroite = dispoDroite.AbsoluteContentSize.Y / math.max(echelleDroite.Scale, 0.01)
	local sDroite = if hautDroite > 10 then math.min(base, (ecran.Y - math.max(50, hautBarre) - 14) / hautDroite) else base
	-- Gauche : titre + boutons, en comptant la liste JOUER ouverte (pas de saut quand on l'ouvre)
	local hautBoutons = dispositionBoutons.AbsoluteContentSize.Y / math.max(echelleColonne.Scale, 0.01)
		- listeModes.AbsoluteSize.Y / math.max(echelleColonne.Scale, 0.01) + HAUTEUR_MODES
	local sGauche = math.min(base, (ecran.Y - hautBarre - 12) / (0.05 * ecran.Y + 116 + hautBoutons))
	-- (téléphone avec encoche : les colonnes sortent de la zone de l'encoche)
	local g, d = require(ReplicatedStorage.Ecran).Marges()
	local xGauche, margeDroite = math.max(46, g + 16), math.max(30, d + 12)
	-- Écran étroit : les colonnes ne doivent pas se toucher (20 px d'écart au moins)
	local largeurDispo = ecran.X - xGauche - margeDroite - 20
	local largeurVoulue = 470 * sGauche + 300 * sDroite
	if largeurVoulue > largeurDispo and largeurVoulue > 0 then
		local f = largeurDispo / largeurVoulue
		sGauche *= f
		sDroite *= f
	end
	sGauche, sDroite = math.max(sGauche, 0.3), math.max(sDroite, 0.3)
	if math.abs(echelleDroite.Scale - sDroite) > 0.004 then
		echelleDroite.Scale = sDroite
	end
	if math.abs(echelleColonne.Scale - sGauche) > 0.004 then
		echelleColonne.Scale = sGauche
	end
	colonne.Position = UDim2.new(0, xGauche, 0, hautBarre)
	colonneDroite.Position = UDim2.new(1, -margeDroite, 0, math.max(50, hautBarre))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajusterDroite)
game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(ajusterDroite)
-- (une carte apparaît ou disparaît dans une colonne : on réajuste)
dispoDroite:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	task.defer(ajusterDroite)
end)
dispositionBoutons:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	task.defer(ajusterDroite)
end)
task.delay(1, ajusterDroite) -- (la zone sûre est connue un peu après le lancement)
ajusterDroite()
-- Ligne du haut : pièces + bouton fermer
local ligneHaut = Instance.new("Frame")
ligneHaut.LayoutOrder = 1
ligneHaut.Size = UDim2.new(1, 0, 0, 50)
ligneHaut.BackgroundTransparency = 1
ligneHaut.ZIndex = 21
ligneHaut.Parent = colonneDroite
piecesMenu.Parent = ligneHaut
piecesMenu.AnchorPoint = Vector2.new(0, 0.5)
piecesMenu.Size = UDim2.new(1, -64, 0, 24)
piecesMenu.Position = UDim2.new(0, 0, 0.5, 0)
boutonFermerMenu.Parent = ligneHaut
boutonFermerMenu.AnchorPoint = Vector2.new(1, 0)
boutonFermerMenu.Size = UDim2.new(0, 50, 0, 50)
boutonFermerMenu.Position = UDim2.new(1, 0, 0, 0)
-- L'offre exclusive, tout en bas de la colonne
cartePromo.Parent = colonneDroite
cartePromo.LayoutOrder = 4
cartePromo.AnchorPoint = Vector2.new(0, 0)
cartePromo.Size = UDim2.new(1, 0, 0, 150)
textePromo.Size = UDim2.new(1, -34, 0, 28)
prixPromo.Size = UDim2.new(1, -34, 0, 22)
prixPromo.Position = UDim2.new(0, 22, 0, 76)
boutonVoirPromo.AnchorPoint = Vector2.new(1, 1)
boutonVoirPromo.Size = UDim2.new(0, 130, 0, 42)
boutonVoirPromo.Position = UDim2.new(1, -12, 1, -12)

---------------------------------------------------------------------
-- LE MAGASIN (Robux) : onglets Offres / Traînées / Roue / Pièces
---------------------------------------------------------------------
local MarketplaceService = game:GetService("MarketplaceService")
local profilMenu: any = nil -- (le profil, pour savoir ce qui est déjà acheté)
local majMagasin: { () -> () } = {}

-- Une PAGE ENTIÈRE (magasin, roue…) : fond animé, grand titre, arrivée en glissant.
-- (largeur / hauteur ne servent plus : la page prend tout l'écran)
local flouPages = Instance.new("BlurEffect")
flouPages.Name = "FlouPages"
flouPages.Size = 0
flouPages.Parent = camera
local pagesListe: { Frame } = {}
-- Le flou n'est là que si le menu est ouvert ET qu'une page y est affichée
local function majFlouPages()
	local ouverte = false
	for _, page in ipairs(pagesListe) do
		if page.Visible and page.Name ~= "Apercu" then -- (l'aperçu montre le showroom 3D : pas de flou)
			ouverte = true
		end
	end
	TweenService:Create(flouPages, TweenInfo.new(0.35), { Size = if ouverte and fondMenu.Visible then 8 else 0 }):Play()
end
fondMenu:GetPropertyChangedSignal("Visible"):Connect(majFlouPages)
-- Pendant le menu (et sa cinématique), aucune invite « Personnaliser mon kart » / « Conduire »
-- ne doit apparaître : le personnage attend au garage pendant que la caméra filme le mall
fondMenu:GetPropertyChangedSignal("Visible"):Connect(function()
	game:GetService("ProximityPromptService").Enabled = not fondMenu.Visible
end)
game:GetService("ProximityPromptService").Enabled = not fondMenu.Visible
local function fenetre(nom: string, titreFenetre: string, _largeur: number, _hauteur: number, couleurBord: Color3): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Name = nom
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0.03
	f.Visible = false
	f.ZIndex = 30
	f.Parent = fondMenu
	local degradeFond = Instance.new("UIGradient")
	degradeFond.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 14)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(16, 14, 20)),
		ColorSequenceKeypoint.new(1, couleurBord:Lerp(Color3.new(0, 0, 0), 0.72)),
	})
	degradeFond.Rotation = 25
	degradeFond.Parent = f
	-- Décor : grand titre en filigrane + traits lumineux qui défilent en diagonale
	local filigrane = Instance.new("TextLabel")
	filigrane.AnchorPoint = Vector2.new(1, 1)
	filigrane.Size = UDim2.new(0.9, 0, 0.32, 0)
	filigrane.Position = UDim2.new(1, 40, 1, 30)
	filigrane.BackgroundTransparency = 1
	filigrane.Text = string.upper((titreFenetre:gsub("^[^%w]+ ", "")))
	filigrane.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	filigrane.TextScaled = true
	filigrane.TextColor3 = Color3.new(1, 1, 1)
	filigrane.TextTransparency = 0.95
	filigrane.TextXAlignment = Enum.TextXAlignment.Right
	filigrane.ZIndex = 30
	filigrane.Parent = f
	local traits = {}
	for k = 1, 7 do
		local t = Instance.new("Frame")
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Size = UDim2.new(0, 6 + (k % 3) * 4, 2.2, 0)
		t.Rotation = 28
		t.BackgroundColor3 = if k % 2 == 0 then couleurBord else Color3.new(1, 1, 1)
		t.BackgroundTransparency = 0.9
		t.BorderSizePixel = 0
		t.ZIndex = 30
		t.Parent = f
		traits[k] = { cadre = t, x = k / 7, vitesse = 0.04 + (k % 4) * 0.015 }
	end
	task.spawn(function()
		while f.Parent do
			if f.Visible then
				for _, t in ipairs(traits) do
					t.x = (t.x + t.vitesse * 0.03) % 1.4
					t.cadre.Position = UDim2.new(t.x - 0.2, 0, 0.5, 0)
				end
			end
			task.wait(0.03)
		end
	end)
	-- Le contenu est dans une zone centrée (marges autour)
	local marges = Instance.new("UIPadding")
	marges.PaddingLeft = UDim.new(0.07, 0)
	marges.PaddingRight = UDim.new(0.07, 0)
	marges.PaddingTop = UDim.new(0, 40)
	marges.PaddingBottom = UDim.new(0, 30)
	marges.Parent = f
	-- (sur téléphone, les boutons Roblox du haut recouvraient le titre : on descend sous la barre Roblox)
	local GuiServiceFenetre = game:GetService("GuiService")
	local function majMargeHaut()
		local barreRoblox = GuiServiceFenetre.TopbarInset.Max.Y
		marges.PaddingTop = UDim.new(0, math.max(40, barreRoblox + 4))
	end
	majMargeHaut()
	GuiServiceFenetre:GetPropertyChangedSignal("TopbarInset"):Connect(majMargeHaut)
	-- Barre de couleur sous le titre
	local soulignement = Instance.new("Frame")
	soulignement.Name = "Soulignement"
	soulignement.Size = UDim2.new(0, 140, 0, 5)
	soulignement.Position = UDim2.new(0, 20, 0, 62)
	soulignement.BackgroundColor3 = couleurBord
	soulignement.BorderSizePixel = 0
	soulignement.ZIndex = 31
	soulignement.Parent = f
	-- (titre sur la moitié gauche seulement : à droite, il y a le solde 💰 et ← RETOUR)
	local t = texte(f, UDim2.new(0.5, -30, 0, 50), UDim2.new(0, 20, 0, 6), Color3.new(1, 1, 1))
	t.Text = titreFenetre
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 31
	local fermer = Instance.new("TextButton")
	fermer.AnchorPoint = Vector2.new(1, 0)
	fermer.Size = UDim2.new(0, 150, 0, 46)
	fermer.Position = UDim2.new(1, -10, 0, 8)
	fermer.BackgroundColor3 = Color3.fromRGB(34, 34, 42)
	fermer.TextColor3 = Color3.new(1, 1, 1)
	fermer.Font = Enum.Font.FredokaOne
	fermer.TextScaled = true
	fermer.Text = "← RETOUR"
	fermer.ZIndex = 33
	fermer.Parent = f
	Instance.new("UICorner", fermer).CornerRadius = UDim.new(0, 6)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 12)
	marge.PaddingBottom = UDim.new(0, 12)
	marge.Parent = fermer
	fermer.Activated:Connect(function()
		f.Visible = false
	end)
	-- Flou de l'arrière-plan tant qu'une page est ouverte
	table.insert(pagesListe, f)
	f:GetPropertyChangedSignal("Visible"):Connect(majFlouPages)
	return f, t
end

-- Arrivée de la page : elle glisse depuis la droite, un éclair de couleur la balaie,
-- le titre et la barre arrivent juste après
local function apparaitre(f: Frame)
	for _, autre in ipairs(pagesListe) do
		if autre ~= f then
			autre.Visible = false -- (une seule page à la fois)
		end
	end
	for _, nomPage in ipairs({ "PageCadeaux", "PageClassement" }) do
		local autrePage = fondMenu:FindFirstChild(nomPage)
		if autrePage and autrePage:IsA("GuiObject") then
			autrePage.Visible = false
		end
	end
	f.Visible = true
	f.Position = UDim2.fromScale(1.5, 0.5)
	TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	local eclair = Instance.new("Frame")
	eclair.AnchorPoint = Vector2.new(0.5, 0.5)
	eclair.Size = UDim2.new(0, 160, 3, 0)
	eclair.Position = UDim2.fromScale(-0.2, 0.5)
	eclair.Rotation = 20
	eclair.BackgroundColor3 = Color3.new(1, 1, 1)
	eclair.BackgroundTransparency = 0.75
	eclair.BorderSizePixel = 0
	eclair.ZIndex = 60
	eclair.Parent = f
	local tw = TweenService:Create(eclair, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(1.3, 0.5), BackgroundTransparency = 1 })
	task.delay(0.25, function()
		tw:Play()
	end)
	tw.Completed:Connect(function()
		eclair:Destroy()
	end)
	local soulignement = f:FindFirstChild("Soulignement") :: Frame?
	if soulignement then
		soulignement.Size = UDim2.new(0, 0, 0, 5)
		TweenService:Create(soulignement, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(0, 140, 0, 5) }):Play()
	end
end

local panneauMagasin = fenetre("Magasin", "MAGASIN", 560, 520, Color3.fromRGB(225, 30, 45))
local soldeMagasin = texte(panneauMagasin, UDim2.new(0, 200, 0, 28), UDim2.new(1, -370, 0, 16), Color3.fromRGB(255, 220, 90), Enum.Font.FredokaOne) -- (juste à gauche de ← RETOUR)
soldeMagasin.TextXAlignment = Enum.TextXAlignment.Right
soldeMagasin.ZIndex = 31

-- Onglets
local ongletsMagasin = Instance.new("Frame")
ongletsMagasin.Size = UDim2.new(1, -40, 0, 48)
ongletsMagasin.Position = UDim2.new(0, 20, 0, 86)
ongletsMagasin.BackgroundTransparency = 1
ongletsMagasin.ZIndex = 31
ongletsMagasin.Parent = panneauMagasin
local dispoOnglets = Instance.new("UIListLayout")
dispoOnglets.FillDirection = Enum.FillDirection.Horizontal
dispoOnglets.Padding = UDim.new(0, 6)
dispoOnglets.Parent = ongletsMagasin

local listeMagasin = Instance.new("ScrollingFrame")
listeMagasin.Size = UDim2.new(1, -30, 1, -156)
listeMagasin.Position = UDim2.new(0, 20, 0, 150)
listeMagasin.BackgroundTransparency = 1
listeMagasin.BorderSizePixel = 0
listeMagasin.ScrollBarThickness = 5
listeMagasin.ScrollBarImageColor3 = Color3.fromRGB(225, 30, 45)
listeMagasin.AutomaticCanvasSize = Enum.AutomaticSize.Y
listeMagasin.CanvasSize = UDim2.new()
listeMagasin.ZIndex = 31
listeMagasin.Parent = panneauMagasin
local dispoMagasin = Instance.new("UIGridLayout") -- 2 colonnes de grandes cartes
dispoMagasin.CellSize = UDim2.new(0.5, -10, 0, 132)
dispoMagasin.CellPadding = UDim2.fromOffset(12, 12)
dispoMagasin.SortOrder = Enum.SortOrder.LayoutOrder
dispoMagasin.Parent = listeMagasin
-- 📱 Écran peu haut (téléphone en paysage) : toute la page du magasin est réduite d'un
-- bloc pour qu'on voie DEUX rangées de cartes (4 offres) sans avoir à défiler
do
	local echellePage = Instance.new("UIScale")
	echellePage.Parent = panneauMagasin
	local HAUTEUR_UTILE = 150 + 2 * 132 + 12 + 26 -- (en-tête + 2 rangées de cartes + marges)
	local function ajusterMagasin()
		local h = fondMenu.AbsoluteSize.Y
		if h < 10 then
			return
		end
		local s = math.clamp(h / HAUTEUR_UTILE, 0.5, 1)
		echellePage.Scale = s
		panneauMagasin.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	fondMenu:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajusterMagasin)
	task.defer(ajusterMagasin)
end

local function dejaAchete(offre): boolean
	local p = profilMenu and profilMenu.Possessions
	if not p then
		return false
	end
	if offre.Pack then
		return p.Produits ~= nil and p.Produits[offre.Id] == true
	end
	if offre.Kart then
		return p.Karts ~= nil and p.Karts[offre.Kart] == true
	end
	if (offre.Categorie == "Traînées" or offre.Categorie == "Noël") and offre.Trainee then
		return p.Trainees ~= nil and p.Trainees[offre.Trainee] == true
	end
	if offre.Tenue then
		return p.Produits ~= nil and p.Produits["Tenue" .. offre.Tenue] == true
	end
	return offre.Unique == true and p.Produits ~= nil and p.Produits[offre.Id] == true
end

local ouvrirApercu: (any) -> () -- (définie plus bas : la page d'aperçu)
-- Achat d'une offre. Renvoie (réussi ?, message à afficher) : le message est montré
-- dans la page d'aperçu (le fil en bas à gauche est caché sous le menu).
local achatEnCours = false
local function acheterOffre(offre): (boolean?, string)
	if dejaAchete(offre) then
		return true, "✔ Tu l'as déjà !"
	end
	if achatEnCours then
		return nil, "Patiente un instant…"
	end
	if offre.Id == "PassVIP" and (Config.GamePassVIP or 0) ~= 0 then
		MarketplaceService:PromptGamePassPurchase(joueur, Config.GamePassVIP) -- (👑 VIP = vrai Game Pass)
		return nil, "Fenêtre d'achat Roblox ouverte…"
	end
	if (offre.ProduitId or 0) ~= 0 then
		MarketplaceService:PromptProductPurchase(joueur, offre.ProduitId)
		return nil, "Fenêtre d'achat Roblox ouverte…"
	end
	achatEnCours = true
	local ok, resultat = pcall(function()
		return remotes:WaitForChild("Acheter", 120):InvokeServer({ type = "test", nom = offre.Id })
	end)
	achatEnCours = false
	if not ok or type(resultat) ~= "table" then
		return false, "Oups, réessaie !"
	end
	if resultat.profil then
		profilMenu = resultat.profil
		for _, f in ipairs(majMagasin) do
			f()
		end
	end
	return resultat.ok == true, tostring(resultat.message or "")
end

local cartesParCategorie: { [string]: { GuiObject } } = {}
for ordre, offre in ipairs(Config.Boutique or {}) do
	local grande = offre.Promo == true
	local b = Instance.new("TextButton")
	b.LayoutOrder = ordre
	b.Size = UDim2.new(1, -8, 0, if grande then 110 else 78)
	b.BackgroundColor3 = if grande then Color3.fromRGB(40, 22, 50) else Color3.fromRGB(26, 26, 32)
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 32
	b.Parent = listeMagasin
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	local bord = Instance.new("UIStroke")
	bord.Thickness = if grande then 2 else 1
	bord.Color = if grande then Color3.fromRGB(255, 140, 230) else Color3.fromRGB(60, 60, 72)
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = b
	if grande then
		local degradeBord = Instance.new("UIGradient")
		degradeBord.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 200)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 200, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 230, 90)),
		})
		degradeBord.Parent = bord
		task.spawn(function()
			while b.Parent do
				degradeBord.Rotation = (degradeBord.Rotation + 3) % 360
				task.wait(0.03)
			end
		end)
	end
	-- Fond de la carte légèrement teinté de la couleur de l'objet
	local couleurObjet: Color3 = offre.Couleur or Color3.fromRGB(120, 120, 140)
	b.BackgroundColor3 = Color3.fromRGB(24, 24, 30):Lerp(couleurObjet, 0.12)
	-- GROSSE ICÔNE sur une pastille colorée (style bonbon), bien mise en avant à gauche
	local tuile = Instance.new("Frame")
	tuile.AnchorPoint = Vector2.new(0, 0.5)
	tuile.Size = UDim2.fromOffset(100, 100)
	tuile.Position = UDim2.new(0, 14, 0.5, 0)
	tuile.BackgroundColor3 = Color3.new(1, 1, 1)
	tuile.ZIndex = 33
	tuile.Parent = b
	Instance.new("UICorner", tuile).CornerRadius = UDim.new(0, 18)
	local degradeTuile = Instance.new("UIGradient")
	local trainee = offre.Trainee and Config.Trainee(offre.Trainee)
	if offre.Categorie == "Traînées" and trainee and trainee.Couleurs then
		degradeTuile.Color = trainee.Couleurs -- (les vraies couleurs de la traînée)
		degradeTuile.Rotation = 45
	else
		degradeTuile.Color = ColorSequence.new(couleurObjet:Lerp(Color3.new(1, 1, 1), 0.4), couleurObjet:Lerp(Color3.new(0, 0, 0), 0.2))
		degradeTuile.Rotation = 90
	end
	degradeTuile.Parent = tuile
	local contourTuile = Instance.new("UIStroke")
	contourTuile.Color = Color3.new(1, 1, 1)
	contourTuile.Thickness = 3
	contourTuile.Parent = tuile
	local brillance = Instance.new("Frame") -- reflet en haut de la pastille
	brillance.Size = UDim2.new(1, -14, 0.32, 0)
	brillance.Position = UDim2.fromOffset(7, 6)
	brillance.BackgroundColor3 = Color3.new(1, 1, 1)
	brillance.BackgroundTransparency = 0.78
	brillance.BorderSizePixel = 0
	brillance.ZIndex = 34
	brillance.Parent = tuile
	Instance.new("UICorner", brillance).CornerRadius = UDim.new(0, 12)
	local image = Config.ImageIcone(offre.Icone or "")
	if image then
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -26, 1, -26)
		img.Position = UDim2.fromOffset(13, 13)
		img.BackgroundTransparency = 1
		Config.PoserIcone(img, image)
		img.ZIndex = 35
		img.Parent = tuile
	else
		local ic = texte(tuile, UDim2.new(1, -24, 1, -24), UDim2.fromOffset(12, 12), Color3.new(1, 1, 1))
		ic.Text = offre.Icone or (trainee and trainee.Icone) or "⭐"
		ic.ZIndex = 35
	end
	-- Bandeau (EXCLUSIF, MEILLEURE OFFRE…) en haut à droite
	if offre.Badge then
		local bandeau = Instance.new("TextLabel")
		bandeau.AnchorPoint = Vector2.new(1, 0)
		bandeau.Size = UDim2.fromOffset(130, 24)
		bandeau.Position = UDim2.new(1, -10, 0, 10)
		bandeau.BackgroundColor3 = if offre.Badge == "EXCLUSIF" or offre.Badge == "LÉGENDAIRE" then Color3.fromRGB(255, 190, 30) else Color3.fromRGB(225, 30, 45)
		bandeau.TextColor3 = if offre.Badge == "EXCLUSIF" or offre.Badge == "LÉGENDAIRE" then Color3.fromRGB(30, 20, 0) else Color3.new(1, 1, 1)
		bandeau.Font = Enum.Font.FredokaOne
		bandeau.TextScaled = true
		bandeau.Text = offre.Badge
		bandeau.ZIndex = 35
		bandeau.Parent = b
		Instance.new("UICorner", bandeau).CornerRadius = UDim.new(0, 12)
		local margeBandeau = Instance.new("UIPadding")
		margeBandeau.PaddingTop = UDim.new(0, 4)
		margeBandeau.PaddingBottom = UDim.new(0, 4)
		margeBandeau.Parent = bandeau
	end
	local gauche = 128
	local n = texte(b, UDim2.new(1, -gauche - (if offre.Badge then 150 else 16), 0, 26), UDim2.new(0, gauche, 0, 14), Color3.new(1, 1, 1))
	n.Text = (offre.Nom:gsub("^[^%w%s]+%s*", "")) -- (le nom sans l'emoji : l'icône est déjà là)
	n.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	n.TextXAlignment = Enum.TextXAlignment.Left
	n.ZIndex = 33
	local dsc = texte(b, UDim2.new(1, -gauche - 16, 0, 34), UDim2.new(0, gauche, 0, 44), Color3.fromRGB(205, 205, 215), Enum.Font.GothamMedium)
	dsc.Text = offre.Description
	dsc.TextWrapped = true
	dsc.TextXAlignment = Enum.TextXAlignment.Left
	dsc.TextYAlignment = Enum.TextYAlignment.Top
	dsc.ZIndex = 33
	local prix = Instance.new("TextLabel")
	prix.AnchorPoint = Vector2.new(1, 1)
	prix.Size = UDim2.new(0, 130, 0, 40)
	prix.Position = UDim2.new(1, -12, 1, -12)
	prix.BackgroundColor3 = Color3.fromRGB(225, 30, 45)
	prix.TextColor3 = Color3.new(1, 1, 1)
	prix.Font = Enum.Font.FredokaOne
	prix.TextScaled = true
	prix.Text = offre.PrixAffiche
	prix.ZIndex = 33
	prix.Parent = b
	Instance.new("UICorner", prix).CornerRadius = UDim.new(0, 6)
	local margePrix = Instance.new("UIPadding")
	margePrix.PaddingTop = UDim.new(0, 10)
	margePrix.PaddingBottom = UDim.new(0, 10)
	margePrix.Parent = prix
	local vraiPrix = offre.PrixAffiche
	if offre.Id == "PassVIP" and (Config.GamePassVIP or 0) ~= 0 then
		task.spawn(function()
			local ok, infos = pcall(function()
				return MarketplaceService:GetProductInfo(Config.GamePassVIP, Enum.InfoType.GamePass)
			end)
			if ok and infos and infos.PriceInRobux then
				vraiPrix = "R$ " .. tostring(infos.PriceInRobux)
				prix.Text = vraiPrix
			end
		end)
	elseif (offre.ProduitId or 0) ~= 0 then
		task.spawn(function()
			local ok, infos = pcall(function()
				return MarketplaceService:GetProductInfo(offre.ProduitId, Enum.InfoType.Product)
			end)
			if ok and infos and infos.PriceInRobux then
				vraiPrix = "R$ " .. tostring(infos.PriceInRobux)
				prix.Text = vraiPrix
			end
		end)
	end
	-- 💰 Packs de pièces : pastille « 1er ACHAT x2 » tant que le joueur n'a jamais acheté de pièces
	local pastilleX2: TextLabel? = nil
	if offre.Categorie == "Pièces" then
		local px = Instance.new("TextLabel")
		px.Size = UDim2.fromOffset(104, 22) -- (autocollant sous l'icône : ne gêne pas le texte, même sur téléphone)
		px.Position = UDim2.new(0, 12, 0.5, 38) -- (l'icône est centrée en hauteur, 100 px de haut)
		px.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
		px.TextColor3 = Color3.fromRGB(40, 25, 0)
		px.Font = Enum.Font.FredokaOne
		px.TextScaled = true
		px.Text = "1er ACHAT x2"
		px.ZIndex = 37
		px.Visible = false
		px.Parent = b
		Instance.new("UICorner", px).CornerRadius = UDim.new(0, 11)
		local margePx = Instance.new("UIPadding")
		margePx.PaddingTop = UDim.new(0, 3)
		margePx.PaddingBottom = UDim.new(0, 3)
		margePx.Parent = px
		pastilleX2 = px
	end
	table.insert(majMagasin, function()
		local achete = dejaAchete(offre)
		if pastilleX2 then
			local p = profilMenu and profilMenu.Possessions
			pastilleX2.Visible = p ~= nil and not (p.Produits and p.Produits.PremierAchatPieces)
		end
		prix.Text = if achete then "✔ ACHETÉ" else vraiPrix
		prix.BackgroundColor3 = if achete then Color3.fromRGB(40, 140, 70) else Color3.fromRGB(225, 30, 45)
	end)
	local echelle = Instance.new("UIScale")
	echelle.Parent = b
	b.MouseEnter:Connect(function()
		TweenService:Create(echelle, TweenInfo.new(0.12), { Scale = 1.02 }):Play()
		TweenService:Create(tuile, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Rotation = -6 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(echelle, TweenInfo.new(0.12), { Scale = 1 }):Play()
		TweenService:Create(tuile, TweenInfo.new(0.18), { Rotation = 0 }):Play()
	end)
	b.Activated:Connect(function()
		ouvrirApercu(offre) -- d'abord l'aperçu, puis le bouton ACHETER
	end)
	local cat = offre.Categorie or "Offres"
	cartesParCategorie[cat] = cartesParCategorie[cat] or {}
	table.insert(cartesParCategorie[cat], b)
	if offre.AleatoirePayant then
		-- (pays où les objets aléatoires payants sont interdits : on retire l'offre)
		local function verifier()
			if joueur:GetAttribute("AleatoirePayantInterdit") and b.Parent then
				local liste = cartesParCategorie[cat]
				local i = table.find(liste, b)
				if i then
					table.remove(liste, i)
				end
				b:Destroy()
			end
		end
		joueur:GetAttributeChangedSignal("AleatoirePayantInterdit"):Connect(verifier)
		verifier()
	end
end

local boutonsOnglets: { [string]: TextButton } = {}
local function montrerCategorie(cat: string)
	for c, cartes in pairs(cartesParCategorie) do
		for _, carte in ipairs(cartes) do
			carte.Visible = c == cat
		end
	end
	for c, bouton in pairs(boutonsOnglets) do
		bouton.BackgroundColor3 = if c == cat then Color3.fromRGB(225, 30, 45) else Color3.fromRGB(34, 34, 40)
	end
	listeMagasin.CanvasPosition = Vector2.zero
end
local ICONES_CATEGORIES = { ["Noël"] = "🎄 NOËL", Offres = "OFFRES", ["Traînées"] = "TRAÎNÉES", Roue = "ROUE", ["Pièces"] = "PIÈCES" }
for i, cat in ipairs(Config.CategoriesBoutique or {}) do
	local o = Instance.new("TextButton")
	o.LayoutOrder = i
	o.Size = UDim2.new(1 / #Config.CategoriesBoutique, -6, 1, 0)
	o.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
	o.TextColor3 = Color3.new(1, 1, 1)
	o.Font = Enum.Font.FredokaOne
	o.TextScaled = true
	o.Text = ICONES_CATEGORIES[cat] or cat
	o.ZIndex = 32
	o.Parent = ongletsMagasin
	Instance.new("UICorner", o).CornerRadius = UDim.new(0, 5)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 9)
	marge.PaddingBottom = UDim.new(0, 9)
	marge.Parent = o
	boutonsOnglets[cat] = o
	o.Activated:Connect(function()
		montrerCategorie(cat)
	end)
end
montrerCategorie(Config.CategoriesBoutique[1] or "Offres") -- (à Noël : l'onglet 🎄 NOËL d'abord)

local function majProfilMenu(p)
	if type(p) ~= "table" then
		return
	end
	profilMenu = p
	soldeMagasin.Text = ("💰 %d"):format(p.Pieces or 0)
	for _, f in ipairs(majMagasin) do
		f()
	end
end

local function ouvrirMagasin(categorie: string?)
	montrerCategorie(categorie or "Offres")
	apparaitre(panneauMagasin)
end

-- 👀 APERÇU AVANT D'ACHETER : on clique sur une offre → page avec ton kart équipé
-- de l'objet, qui tourne en 3D, et le gros bouton ACHETER.
do
	local KartBuilderApercu = require(ReplicatedStorage:WaitForChild("KartBuilder"))
	local pageApercu = fenetre("Apercu", "APERÇU", 0, 0, Color3.fromRGB(225, 30, 45))
	pageApercu.ZIndex = 35
	-- « ← RETOUR » de l'aperçu : on revient au magasin (pas au menu)
	for _, b in ipairs(pageApercu:GetChildren()) do
		if b:IsA("TextButton") and require(ReplicatedStorage:WaitForChild("Langue")).Source(b) == "← RETOUR" then
			b.Activated:Connect(function()
				apparaitre(panneauMagasin)
			end)
		end
	end

	-- La scène 3D (à gauche)
	local scene = Instance.new("ViewportFrame")
	scene.Size = UDim2.new(0.58, 0, 1, -100)
	scene.Position = UDim2.new(0, 10, 0, 90)
	scene.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
	scene.BackgroundTransparency = 0.2
	scene.Ambient = Color3.fromRGB(150, 150, 160)
	scene.LightColor = Color3.fromRGB(255, 245, 230)
	scene.LightDirection = Vector3.new(-1, -1.5, -0.6)
	scene.ZIndex = 32
	scene.Parent = pageApercu
	scene.Visible = false -- (remplacé par le vrai showroom 3D, plus bas : les traînées et effets y sont visibles)
	Instance.new("UICorner", scene).CornerRadius = UDim.new(0, 8)
	local degradeScene = Instance.new("UIGradient")
	degradeScene.Color = ColorSequence.new(Color3.fromRGB(70, 70, 90), Color3.fromRGB(20, 20, 28))
	degradeScene.Rotation = 90
	degradeScene.Parent = scene
	local cameraScene = Instance.new("Camera")
	cameraScene.FieldOfView = 40
	cameraScene.Parent = scene
	scene.CurrentCamera = cameraScene
	-- Ruban de couleur de la traînée (les traînées 3D ne s'affichent pas dans un aperçu)
	local ruban = Instance.new("Frame")
	ruban.AnchorPoint = Vector2.new(0, 0.5)
	ruban.Size = UDim2.new(0.55, 0, 0, 34)
	ruban.Position = UDim2.new(0, 10, 0.62, 0)
	ruban.BackgroundColor3 = Color3.new(1, 1, 1)
	ruban.Visible = false
	ruban.ZIndex = 31
	ruban.Parent = pageApercu
	Instance.new("UICorner", ruban).CornerRadius = UDim.new(0, 17)
	local degradeRuban = Instance.new("UIGradient")
	degradeRuban.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.15), NumberSequenceKeypoint.new(1, 0) })
	degradeRuban.Parent = ruban
	local degradeRubanCouleur = Instance.new("UIGradient")
	degradeRubanCouleur.Parent = ruban
	-- Grosse icône pour ce qui n'est pas un objet sur le kart (pièces, tours, VIP)
	local grosseIcone = Instance.new("TextLabel")
	grosseIcone.AnchorPoint = Vector2.new(0.5, 0.5)
	grosseIcone.Size = UDim2.fromScale(0.5, 0.5)
	grosseIcone.Position = UDim2.fromScale(0.5, 0.5)
	grosseIcone.BackgroundTransparency = 1
	grosseIcone.TextScaled = true
	grosseIcone.Font = Enum.Font.FredokaOne
	grosseIcone.Visible = false
	grosseIcone.ZIndex = 33
	grosseIcone.Parent = scene

	-- Les infos (à droite)
	local nomApercu = texte(pageApercu, UDim2.new(0.38, 0, 0, 50), UDim2.new(0.62, 0, 0, 100), Color3.new(1, 1, 1))
	nomApercu.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	nomApercu.TextXAlignment = Enum.TextXAlignment.Left
	nomApercu.ZIndex = 32
	local descApercu = texte(pageApercu, UDim2.new(0.38, 0, 0, 90), UDim2.new(0.62, 0, 0, 160), Color3.fromRGB(215, 215, 222), Enum.Font.GothamMedium)
	descApercu.TextWrapped = true
	descApercu.TextXAlignment = Enum.TextXAlignment.Left
	descApercu.TextYAlignment = Enum.TextYAlignment.Top
	descApercu.ZIndex = 32
	local boutonAcheter = Instance.new("TextButton")
	boutonAcheter.Size = UDim2.new(0.38, 0, 0, 74)
	boutonAcheter.Position = UDim2.new(0.62, 0, 0, 280)
	boutonAcheter.BackgroundColor3 = Color3.fromRGB(225, 30, 45)
	boutonAcheter.TextColor3 = Color3.new(1, 1, 1)
	boutonAcheter.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	boutonAcheter.TextScaled = true
	boutonAcheter.ZIndex = 33
	boutonAcheter.Parent = pageApercu
	Instance.new("UICorner", boutonAcheter).CornerRadius = UDim.new(0, 8)
	local margeAcheter = Instance.new("UIPadding")
	margeAcheter.PaddingTop = UDim.new(0, 16)
	margeAcheter.PaddingBottom = UDim.new(0, 16)
	margeAcheter.Parent = boutonAcheter
	local reflet = Instance.new("UIGradient")
	reflet.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0),
		NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.55, 0), NumberSequenceKeypoint.new(1, 0),
	})
	reflet.Rotation = 20
	reflet.Parent = boutonAcheter

	local statutAchat = texte(pageApercu, UDim2.new(0.38, 0, 0, 30), UDim2.new(0.62, 0, 0, 366), Color3.fromRGB(200, 200, 210), Enum.Font.FredokaOne)
	statutAchat.TextXAlignment = Enum.TextXAlignment.Left
	statutAchat.ZIndex = 33
	statutAchat.Text = ""
	-- (sur téléphone, l'écran est moins haut : le bouton ACHETER était coupé en bas → il remonte)
	local function placerAchat()
		local k = 1
		local o: Instance? = pageApercu
		while o and not o:IsA("LayerCollector") do
			local u = o:FindFirstChildOfClass("UIScale")
			if u then
				k *= u.Scale
			end
			o = o.Parent
		end
		local hauteur = pageApercu.AbsoluteSize.Y / math.max(k, 0.01)
		if hauteur < 10 then
			return
		end
		local y = math.clamp(hauteur - 74 - 50, 170, 280)
		boutonAcheter.Position = UDim2.new(0.62, 0, 0, y)
		statutAchat.Position = UDim2.new(0.62, 0, 0, y + 80)
		descApercu.Size = UDim2.new(0.38, 0, 0, math.max(40, y - 170))
	end
	pageApercu:GetPropertyChangedSignal("AbsoluteSize"):Connect(placerAchat)
	pageApercu:GetPropertyChangedSignal("Visible"):Connect(placerAchat)
	task.defer(placerAchat)
	-- Résultat d'un vrai achat Robux (fenêtre Roblox)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(idJoueur, _, achete)
		if idJoueur == joueur.UserId and pageApercu.Visible then
			statutAchat.Text = if achete then "✔ Merci ! C'est à toi" else "Achat annulé"
			statutAchat.TextColor3 = if achete then Color3.fromRGB(140, 255, 160) else Color3.fromRGB(255, 160, 160)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(qui, _, achete)
		if qui == joueur and pageApercu.Visible then
			statutAchat.Text = if achete then "✔ Merci ! C'est à toi" else "Achat annulé"
			statutAchat.TextColor3 = if achete then Color3.fromRGB(140, 255, 160) else Color3.fromRGB(255, 160, 160)
		end
	end)

	local kartApercu: Model? = nil
	local offreAffichee = nil
	local angle = 0
	local arcEnCiel = false

	-- 🎬 LE SHOWROOM 3D (chez le joueur seulement) : un grand podium dans le ciel,
	-- ton kart y fait des drifts en cercle → on voit VRAIMENT la traînée, la fumée,
	-- les couleurs animées, la couronne VIP, la pluie de pièces…
	local CENTRE = Vector3.new(0, 900, 0)
	local showroom = Instance.new("Folder")
	showroom.Name = "ShowroomApercu"
	local extras = Instance.new("Folder")
	extras.Name = "Extras"
	extras.Parent = showroom
	local function piece(nom: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material, parent: Instance?): Part
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = cf
		p.Color = couleur
		p.Material = matiere
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent or showroom
		return p
	end
	local A_PLAT = CFrame.Angles(0, 0, math.rad(90)) -- (un cylindre posé à plat)
	do
		local sol = piece("Podium", Vector3.new(1, 64, 64), CFrame.new(CENTRE - Vector3.new(0, 0.5, 0)) * A_PLAT, Color3.fromRGB(18, 18, 24), Enum.Material.SmoothPlastic)
		sol.Shape = Enum.PartType.Cylinder
		sol.Reflectance = 0.3
		local bord = piece("BordPodium", Vector3.new(0.9, 65.5, 65.5), CFrame.new(CENTRE - Vector3.new(0, 0.55, 0)) * A_PLAT, Color3.fromRGB(255, 200, 70), Enum.Material.Neon)
		bord.Shape = Enum.PartType.Cylinder
		for k, info in ipairs({ { 34, Color3.fromRGB(255, 200, 70) }, { 33, Color3.fromRGB(18, 18, 24) }, { 6, Color3.fromRGB(255, 80, 200) }, { 5, Color3.fromRGB(18, 18, 24) } }) do
			local d = piece("Cercle", Vector3.new(0.04, info[1], info[1]), CFrame.new(CENTRE + Vector3.new(0, 0.01 * k, 0)) * A_PLAT, info[2], if k % 2 == 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
			d.Shape = Enum.PartType.Cylinder
			d.Reflectance = if k % 2 == 0 then 0.3 else 0
		end
		-- Colonnes de lumière tout autour
		local COULEURS = { Color3.fromRGB(255, 200, 70), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 80, 200) }
		for i = 0, 7 do
			local a = i * math.pi / 4 + math.pi / 8
			local pos = CENTRE + Vector3.new(math.cos(a) * 36, 7, math.sin(a) * 36)
			local colonne = piece("ColonneLumiere", Vector3.new(14, 0.8, 0.8), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), COULEURS[i % 3 + 1], Enum.Material.Neon)
			colonne.Shape = Enum.PartType.Cylinder
			local l = Instance.new("PointLight")
			l.Color = colonne.Color
			l.Range = 18
			l.Brightness = 1.5
			l.Parent = colonne
		end
		local projo = piece("ProjecteurShowroom", Vector3.new(1, 1, 1), CFrame.new(CENTRE + Vector3.new(0, 34, 6)), Color3.new(), Enum.Material.SmoothPlastic)
		projo.Transparency = 1
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Bottom
		spot.Angle = 70
		spot.Range = 60
		spot.Brightness = 4
		spot.Color = Color3.fromRGB(255, 245, 230)
		spot.Parent = projo
	end

	-- Particules du drift (fumée + étincelles), ajoutées sur le kart du showroom
	local function fumeeDrift(chassis: BasePart)
		for _, cote in ipairs({ -1, 1 }) do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(cote * 1.6, -0.5, 2.6)
			a.Parent = chassis
			local fumee = Instance.new("ParticleEmitter")
			fumee.Texture = "rbxasset://textures/particles/smoke_main.dds"
			fumee.Color = ColorSequence.new(Color3.fromRGB(235, 235, 240))
			fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4.5) })
			fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
			fumee.Lifetime = NumberRange.new(0.8, 1.4)
			fumee.Speed = NumberRange.new(0.5, 2)
			fumee.Acceleration = Vector3.new(0, 2, 0)
			fumee.Rate = 30
			fumee.RotSpeed = NumberRange.new(-40, 40)
			fumee.Parent = a
			local etincelles = Instance.new("ParticleEmitter")
			etincelles.Color = ColorSequence.new(Color3.fromRGB(255, 190, 60))
			etincelles.LightEmission = 1
			etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
			etincelles.Lifetime = NumberRange.new(0.2, 0.4)
			etincelles.Speed = NumberRange.new(6, 12)
			etincelles.SpreadAngle = Vector2.new(40, 40)
			etincelles.Rate = 25
			etincelles.Parent = a
		end
	end

	-- Ce qui tombe du ciel (pièces, confettis) et la couronne VIP
	local tombants: { { part: BasePart, vitesse: number, rotation: number, phase: number } } = {}
	local couronne: { { part: BasePart, decalage: CFrame } } = {}
	local function pluie(nombre: number, piecesOr: boolean)
		for _ = 1, nombre do
			local p
			if piecesOr then
				p = piece("PieceOr", Vector3.new(0.25, 1.6, 1.6), CFrame.new(), Color3.fromRGB(255, 200, 50), Enum.Material.Foil, extras)
				p.Shape = Enum.PartType.Cylinder
				p.Reflectance = 0.3
			else
				p = piece("Confetti", Vector3.new(0.7, 0.05, 0.45), CFrame.new(), Color3.fromHSV(math.random(), 0.8, 1), Enum.Material.SmoothPlastic, extras)
			end
			p.CastShadow = false
			p.CFrame = CFrame.new(CENTRE + Vector3.new(math.random(-22, 22), math.random(5, 30), math.random(-16, 16)))
			table.insert(tombants, { part = p, vitesse = if piecesOr then math.random(9, 14) else math.random(4, 7), rotation = math.random() * 6, phase = math.random() * 6 })
		end
	end
	local function poserCouronne()
		local OR_C = Color3.fromRGB(255, 200, 50)
		local bande = piece("Couronne", Vector3.new(0.9, 2.6, 2.6), CFrame.new(), OR_C, Enum.Material.Foil, extras)
		bande.Shape = Enum.PartType.Cylinder
		table.insert(couronne, { part = bande, decalage = CFrame.Angles(0, 0, math.rad(90)) })
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			local pointe = piece("Couronne", Vector3.new(0.35, 1.1, 0.35), CFrame.new(), OR_C, Enum.Material.Foil, extras)
			table.insert(couronne, { part = pointe, decalage = CFrame.new(math.cos(a) * 1.15, 0.9, math.sin(a) * 1.15) })
			local gemme = piece("Couronne", Vector3.new(0.45, 0.45, 0.45), CFrame.new(), Color3.fromRGB(230, 30, 70), Enum.Material.Neon, extras)
			gemme.Shape = Enum.PartType.Ball
			table.insert(couronne, { part = gemme, decalage = CFrame.new(math.cos(a) * 1.15, 1.55, math.sin(a) * 1.15) })
		end
	end
	-- Grand panneau flottant (pour ce qui ne se voit pas sur le kart : pièces, tours, VIP)
	local porteBulle = piece("PorteBulle", Vector3.new(1, 1, 1), CFrame.new(CENTRE + Vector3.new(0, 12, 0)), Color3.new(), Enum.Material.SmoothPlastic)
	porteBulle.Transparency = 1
	local bulle = Instance.new("BillboardGui")
	bulle.Size = UDim2.new(16, 0, 8, 0)
	bulle.LightInfluence = 0
	bulle.Enabled = false
	bulle.Parent = porteBulle
	local bulleIcone = Instance.new("TextLabel")
	bulleIcone.BackgroundTransparency = 1
	bulleIcone.Size = UDim2.fromScale(1, 0.68)
	bulleIcone.TextScaled = true
	bulleIcone.Font = Enum.Font.FredokaOne
	bulleIcone.Parent = bulle
	local bulleTexte = Instance.new("TextLabel")
	bulleTexte.BackgroundTransparency = 1
	bulleTexte.Position = UDim2.fromScale(0, 0.68)
	bulleTexte.Size = UDim2.fromScale(1, 0.32)
	bulleTexte.TextScaled = true
	bulleTexte.Font = Enum.Font.FredokaOne
	bulleTexte.TextColor3 = Color3.fromRGB(255, 215, 80)
	bulleTexte.TextStrokeTransparency = 0.2
	bulleTexte.Parent = bulle

	-- Pendant l'aperçu : pas de flou, le menu derrière est caché, la caméra filme le showroom
	pageApercu.BackgroundTransparency = 1
	local panneauInfos = Instance.new("Frame")
	panneauInfos.Size = UDim2.new(0.5, 0, 1, 90)
	panneauInfos.Position = UDim2.new(0.58, 0, 0, -50)
	panneauInfos.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
	panneauInfos.BackgroundTransparency = 0.12
	panneauInfos.BorderSizePixel = 0
	panneauInfos.ZIndex = 31
	panneauInfos.Parent = pageApercu
	local degradeInfos = Instance.new("UIGradient")
	degradeInfos.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0), NumberSequenceKeypoint.new(1, 0) })
	degradeInfos.Parent = panneauInfos
	local aide = texte(pageApercu, UDim2.new(0.55, 0, 0, 26), UDim2.new(0, 10, 1, -30), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
	aide.Text = "👀 Ton kart EN VRAI, avec l'objet : regarde-le drifter !"
	aide.TextXAlignment = Enum.TextXAlignment.Left
	aide.TextStrokeTransparency = 0.3
	aide.ZIndex = 33
	local caches: { [GuiObject]: boolean } = {}
	local actif = false
	local function viderExtras()
		extras:ClearAllChildren()
		table.clear(tombants)
		table.clear(couronne)
		bulle.Enabled = false
	end
	local function majShowroom()
		local doitEtreActif = pageApercu.Visible and fondMenu.Visible
		if doitEtreActif == actif then
			return
		end
		actif = doitEtreActif
		joueur:SetAttribute("Showroom", actif)
		if actif then
			showroom.Parent = workspace
			for _, c in ipairs(fondMenu:GetChildren()) do
				if c:IsA("GuiObject") and c ~= pageApercu and c.Visible then
					caches[c] = true
					c.Visible = false
				end
			end
			camera.CameraType = Enum.CameraType.Scriptable
		else
			for c in pairs(caches) do
				if c.Parent then
					c.Visible = true
				end
			end
			table.clear(caches)
			if kartApercu then
				kartApercu:Destroy()
				kartApercu = nil
			end
			viderExtras()
			showroom.Parent = nil
		end
		majFlouPages()
	end
	pageApercu:GetPropertyChangedSignal("Visible"):Connect(majShowroom)
	fondMenu:GetPropertyChangedSignal("Visible"):Connect(majShowroom)

	local function majBouton()
		if not offreAffichee then
			return
		end
		local achete = dejaAchete(offreAffichee)
		boutonAcheter.Text = if achete then "✔ DÉJÀ À TOI" else ("ACHETER · %s"):format(offreAffichee.PrixAffiche or "R$")
		boutonAcheter.BackgroundColor3 = if achete then Color3.fromRGB(40, 140, 70) else Color3.fromRGB(225, 30, 45)
	end
	table.insert(majMagasin, majBouton)

	ouvrirApercu = function(offre)
		offreAffichee = offre
		if kartApercu then
			kartApercu:Destroy()
			kartApercu = nil
		end
		viderExtras()
		nomApercu.Text = offre.Nom
		descApercu.Text = offre.Description or ""
		statutAchat.Text = ""
		majBouton()
		-- Ton kart, équipé de TOUT ce que contient l'offre (kart, peinture, traînée)
		local perso = table.clone(profilMenu and profilMenu.Perso or Config.PersoParDefaut)
		if offre.Kart then
			perso.Kart = offre.Kart
			perso.Premium = nil
		end
		local premium = offre.Premium or (offre.Premiums and offre.Premiums[1])
		if premium then
			perso.Premium = premium
		end
		if offre.Trainee then
			perso.Trainee = offre.Trainee
		end
		local ok, modele = pcall(KartBuilderApercu.Construire, perso, CFrame.new(CENTRE + Vector3.new(0, 2, 0)), true)
		if ok and modele and offre.Tenue then
			-- 🎅 Un pilote sur le kart pour montrer la tenue (bonnet + écharpe)
			local ch = modele:FindFirstChild("Chassis") :: BasePart?
			if ch then
				local function corps(nom: string, taille: Vector3, decalage: CFrame, couleur: Color3, boule: boolean?): Part
					local p = Instance.new("Part")
					p.Name = nom
					p.Size = taille
					p.Shape = if boule then Enum.PartType.Ball else Enum.PartType.Block
					p.CFrame = ch.CFrame * decalage
					p.Color = couleur
					p.Anchored = true
					p.CanCollide = false
					p.Parent = modele
					return p
				end
				corps("CorpsPilote", Vector3.new(1.7, 1.6, 0.9), CFrame.new(0, 1.65, 1.35), Color3.fromRGB(190, 20, 35))
				local tete = corps("TetePilote", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, 3.05, 1.25), Color3.fromRGB(240, 200, 160), true)
				pcall(KartBuilderApercu.HabillerNoel, tete)
			end
		end
		if ok and modele then
			kartApercu = modele
			modele.Parent = showroom
			local chassis = modele:FindFirstChild("Chassis")
			if chassis and chassis:IsA("BasePart") then
				fumeeDrift(chassis)
			end
		end
		local pp = premium and Config.PeinturePremium(premium)
		arcEnCiel = perso.Kart == "Galaxie" or (pp ~= nil and pp.ArcEnCiel == true)
		-- Ce qui ne se voit pas sur le kart : on le montre en grand
		if offre.Pieces then
			pluie(30, true)
		end
		if offre.Tours or (offre.Unique and offre.Categorie == "Offres") then
			pluie(60, false)
		end
		if offre.Id == "PassVIP" then
			poserCouronne()
		end
		if offre.Pieces or offre.Tours or offre.Id == "PassVIP" then
			bulle.Enabled = true
			bulleIcone.Text = offre.Icone or "🎁"
			bulleTexte.Text = if offre.Id == "PassVIP" then "PIÈCES x2 À VIE"
				elseif offre.Pieces then ("+%d 💰"):format(offre.Pieces)
				else ("+%d TOURS 🎡"):format(offre.Tours)
		end
		apparaitre(pageApercu)
		majShowroom()
	end

	boutonAcheter.Activated:Connect(function()
		if offreAffichee then
			statutAchat.Text = "…"
			statutAchat.TextColor3 = Color3.fromRGB(200, 200, 210)
			local ok, message = acheterOffre(offreAffichee)
			statutAchat.Text = message
			statutAchat.TextColor3 = if ok == true then Color3.fromRGB(140, 255, 160) elseif ok == false then Color3.fromRGB(255, 160, 160) else Color3.fromRGB(220, 220, 230)
			if ok == true and actif then
				pluie(80, false) -- 🎉 c'est à toi !
			end
			majBouton()
		end
	end)

	-- Animation : le kart drifte en cercle, la caméra le filme, les objets tombent
	local tempsShowroom = 0
	RunService.RenderStepped:Connect(function(dt)
		if not pageApercu.Visible then
			return
		end
		angle += dt * 0.6
		reflet.Offset = Vector2.new((angle * 0.5) % 2 - 1, 0)
		if not actif then
			return
		end
		for c in pairs(caches) do
			c.Visible = false -- (si un autre script les réaffiche pendant l'aperçu)
		end
		tempsShowroom += dt
		local t = tempsShowroom
		local k = kartApercu
		local cfKart = CFrame.new(CENTRE + Vector3.new(0, 2, 0))
		if k then
			-- Drift en cercle : le nez rentre vers le centre, l'arrière glisse dehors
			local theta = t * 1.1
			local rayon = 12
			local pos = CENTRE + Vector3.new(math.cos(theta) * rayon, 2, math.sin(theta) * rayon)
			local tangente = Vector3.new(-math.sin(theta), 0, math.cos(theta))
			local versCentre = Vector3.new(-math.cos(theta), 0, -math.sin(theta))
			local regard = (tangente * math.cos(math.rad(32)) + versCentre * math.sin(math.rad(32))).Unit
			cfKart = CFrame.lookAt(pos, pos + regard) * CFrame.Angles(0, 0, math.rad(-4))
			k:PivotTo(cfKart)
			if arcEnCiel then
				for i, d in ipairs(k:GetDescendants()) do
					if d:IsA("BasePart") and (d:GetAttribute("Peinture") == "Carrosserie" or d:GetAttribute("ArcEnCiel")) then
						d.Color = Color3.fromHSV((os.clock() * 0.25 + i * 0.03) % 1, 0.85, 1)
					end
				end
			end
		end
		-- La couronne VIP flotte au-dessus du kart
		local cfCouronne = CFrame.new(cfKart.Position + Vector3.new(0, 4.2 + 0.3 * math.sin(t * 3), 0)) * CFrame.Angles(0, t * 1.5, 0)
		for _, c in ipairs(couronne) do
			c.part.CFrame = cfCouronne * c.decalage
		end
		porteBulle.CFrame = CFrame.new(CENTRE + Vector3.new(0, 12 + 0.6 * math.sin(t * 1.5), 0))
		-- Pluie de pièces / confettis
		for _, o in ipairs(tombants) do
			local p = o.part.Position - Vector3.new(0, o.vitesse * dt, 0)
			if p.Y < CENTRE.Y + 0.3 then
				p = CENTRE + Vector3.new(math.random(-22, 22), math.random(24, 32), math.random(-16, 16))
			end
			o.rotation += dt * 3
			o.part.CFrame = CFrame.new(p + Vector3.new(math.sin(t * 2 + o.phase) * 0.03, 0, 0)) * CFrame.Angles(o.rotation, o.phase, o.rotation * 0.6)
		end
		-- La caméra : le kart à gauche de l'écran (les infos sont à droite)
		local balayage = math.sin(t * 0.25) * 4
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(CENTRE + Vector3.new(15 + balayage, 11, 36), CENTRE + Vector3.new(15, 1, 0))
	end)
end

local ouvrirMenu: (boolean) -> () -- (définie plus bas)
do
---------------------------------------------------------------------
-- 🎡 LA ROUE DU JOUR
---------------------------------------------------------------------
local panneauRoue = fenetre("RoueDuJour", "ROUE DU JOUR", 560, 600, Color3.fromRGB(255, 200, 40))
do -- (bloc de la roue : ses variables restent ici)
local TAILLE_ROUE = 430
local N = #Config.Roue
local ANGLE = 360 / N

local cadreRoue = Instance.new("Frame") -- l'anneau doré autour
cadreRoue.AnchorPoint = Vector2.new(0.5, 0.5)
cadreRoue.Size = UDim2.fromOffset(TAILLE_ROUE + 24, TAILLE_ROUE + 24)
cadreRoue.Position = UDim2.new(0.3, 0, 0.55, 0) -- (la roue à gauche, les infos à droite)
cadreRoue.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
cadreRoue.ZIndex = 31
cadreRoue.Parent = panneauRoue
Instance.new("UICorner", cadreRoue).CornerRadius = UDim.new(0.5, 0)
local degradeAnneau = Instance.new("UIGradient")
degradeAnneau.Color = ColorSequence.new(Color3.fromRGB(255, 235, 150), Color3.fromRGB(200, 130, 20))
degradeAnneau.Rotation = 45
degradeAnneau.Parent = cadreRoue
-- Les petites ampoules qui clignotent autour
local ampoules = {}
for i = 1, 24 do
	local a = math.rad(i * 15)
	local amp = Instance.new("Frame")
	amp.AnchorPoint = Vector2.new(0.5, 0.5)
	amp.Size = UDim2.fromOffset(9, 9)
	amp.Position = UDim2.new(0.5, math.sin(a) * (TAILLE_ROUE / 2 + 6), 0.5, -math.cos(a) * (TAILLE_ROUE / 2 + 6))
	amp.BackgroundColor3 = Color3.new(1, 1, 1)
	amp.ZIndex = 33
	amp.Parent = cadreRoue
	Instance.new("UICorner", amp).CornerRadius = UDim.new(0.5, 0)
	ampoules[i] = amp
end

-- La roue elle-même (CanvasGroup : découpée en rond, et elle peut tourner)
local roue = Instance.new("CanvasGroup")
roue.AnchorPoint = Vector2.new(0.5, 0.5)
roue.Size = UDim2.fromOffset(TAILLE_ROUE, TAILLE_ROUE)
roue.Position = UDim2.fromScale(0.5, 0.5)
roue.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
roue.ZIndex = 32
roue.Parent = cadreRoue
Instance.new("UICorner", roue).CornerRadius = UDim.new(0.5, 0)
-- Les parts : construites en fines tranches de 2° (des parts nettes jusqu'au centre,
-- sans rectangles qui se chevauchent), plus claires au bord et plus sombres au centre
do
	local PAS = 2
	local largeurTranche = 2 * (TAILLE_ROUE / 2) * math.tan(math.rad(PAS / 2)) + 1.5
	for a = 0, 360 - PAS, PAS do
		local i = math.floor(((a + ANGLE / 2) % 360) / ANGLE) + 1
		local case = Config.Roue[i]
		local support = Instance.new("Frame")
		support.Size = UDim2.fromScale(1, 1)
		support.BackgroundTransparency = 1
		support.Rotation = a
		support.ZIndex = 33
		support.Parent = roue
		local tranche = Instance.new("Frame")
		tranche.AnchorPoint = Vector2.new(0.5, 0)
		tranche.Size = UDim2.new(0, largeurTranche, 0.5, 0)
		tranche.Position = UDim2.fromScale(0.5, 0)
		tranche.BackgroundColor3 = case.Couleur
		tranche.BorderSizePixel = 0
		tranche.ZIndex = 33
		tranche.Parent = support
		local relief = Instance.new("UIGradient")
		relief.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(215, 215, 215)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 120, 120)),
		})
		relief.Rotation = 90
		relief.Parent = tranche
	end
end
for i, case in ipairs(Config.Roue) do
	-- Le nom du cadeau, au milieu de sa part (lisible depuis le bord)
	local support = Instance.new("Frame")
	support.Size = UDim2.fromScale(1, 1)
	support.BackgroundTransparency = 1
	support.Rotation = (i - 1) * ANGLE
	support.ZIndex = 50
	support.Parent = roue
	local nom = Instance.new("TextLabel")
	nom.AnchorPoint = Vector2.new(0.5, 0)
	nom.Size = UDim2.new(0, 2 * (TAILLE_ROUE / 2 - 40) * math.tan(math.rad(ANGLE / 2)) * 0.82, 0, 30)
	nom.Position = UDim2.new(0.5, 0, 0, 30)
	nom.BackgroundTransparency = 1
	nom.TextColor3 = Color3.new(1, 1, 1)
	nom.Font = Enum.Font.FredokaOne
	nom.TextScaled = true
	nom.Text = case.Nom
	nom.ZIndex = 50
	nom.Parent = support
	local contourNom = Instance.new("UIStroke")
	contourNom.Thickness = 2.5
	contourNom.Color = Color3.fromRGB(20, 20, 26)
	contourNom.Parent = nom
	-- Séparation dorée entre deux parts
	local supportTrait = Instance.new("Frame")
	supportTrait.Size = UDim2.fromScale(1, 1)
	supportTrait.BackgroundTransparency = 1
	supportTrait.Rotation = (i - 1) * ANGLE + ANGLE / 2
	supportTrait.ZIndex = 45
	supportTrait.Parent = roue
	local trait = Instance.new("Frame")
	trait.AnchorPoint = Vector2.new(0.5, 0)
	trait.Size = UDim2.new(0, 4, 0.5, 0)
	trait.Position = UDim2.fromScale(0.5, 0)
	trait.BackgroundColor3 = Color3.fromRGB(255, 215, 90)
	trait.BorderSizePixel = 0
	trait.ZIndex = 45
	trait.Parent = supportTrait
	-- Un clou doré au bord, sur chaque séparation (c'est lui qui fait « tic » sur la flèche)
	local clou = Instance.new("Frame")
	clou.AnchorPoint = Vector2.new(0.5, 0.5)
	clou.Size = UDim2.fromOffset(12, 12)
	clou.Position = UDim2.new(0.5, 0, 0, 9)
	clou.BackgroundColor3 = Color3.fromRGB(255, 235, 160)
	clou.ZIndex = 46
	clou.Parent = supportTrait
	Instance.new("UICorner", clou).CornerRadius = UDim.new(0.5, 0)
end
-- Moyeu : anneau sombre autour du bouton central
do
	local moyeu = Instance.new("Frame")
	moyeu.AnchorPoint = Vector2.new(0.5, 0.5)
	moyeu.Size = UDim2.fromOffset(160, 160)
	moyeu.Position = UDim2.fromScale(0.5, 0.5)
	moyeu.BackgroundColor3 = Color3.fromRGB(25, 22, 30)
	moyeu.ZIndex = 55
	moyeu.Parent = roue
	Instance.new("UICorner", moyeu).CornerRadius = UDim.new(0.5, 0)
end
-- Le centre (bouton TOURNER)
local boutonTourner = Instance.new("TextButton")
boutonTourner.AnchorPoint = Vector2.new(0.5, 0.5)
boutonTourner.Size = UDim2.fromOffset(130, 130)
boutonTourner.Position = UDim2.fromScale(0.5, 0.5)
boutonTourner.BackgroundColor3 = Color3.fromRGB(225, 30, 45)
boutonTourner.TextColor3 = Color3.new(1, 1, 1)
boutonTourner.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
boutonTourner.TextScaled = true
boutonTourner.Text = "TOURNER"
boutonTourner.ZIndex = 60
boutonTourner.Parent = cadreRoue
Instance.new("UICorner", boutonTourner).CornerRadius = UDim.new(0.5, 0)
local bordCentre = Instance.new("UIStroke")
bordCentre.Thickness = 5
bordCentre.Color = Color3.fromRGB(255, 215, 90)
bordCentre.Parent = boutonTourner
local margeCentre = Instance.new("UIPadding")
margeCentre.PaddingTop = UDim.new(0, 46)
margeCentre.PaddingBottom = UDim.new(0, 46)
margeCentre.PaddingLeft = UDim.new(0, 10)
margeCentre.PaddingRight = UDim.new(0, 10)
margeCentre.Parent = boutonTourner
local echelleCentre = Instance.new("UIScale")
echelleCentre.Parent = boutonTourner
-- La flèche en haut
local fleche = Instance.new("TextLabel")
fleche.AnchorPoint = Vector2.new(0.5, 0)
fleche.Size = UDim2.fromOffset(50, 50)
fleche.Position = UDim2.new(0.5, 0, 0, -34)
fleche.BackgroundTransparency = 1
fleche.TextColor3 = Color3.fromRGB(255, 255, 255)
fleche.Font = Enum.Font.FredokaOne
fleche.TextScaled = true
fleche.Text = "▼"
fleche.ZIndex = 70
fleche.Parent = cadreRoue
local contourFleche = Instance.new("UIStroke")
contourFleche.Thickness = 3
contourFleche.Color = Color3.fromRGB(225, 30, 45)
contourFleche.Parent = fleche
-- La roue s'adapte à l'écran (téléphone, tablette, PC)
do
	local echelleRoue = Instance.new("UIScale")
	echelleRoue.Parent = cadreRoue
	-- (la roue tient TOUJOURS sous le titre de la page : sur iPhone, elle le recouvrait)
	local function majTailleRoue()
		local vue = camera.ViewportSize
		local marges = panneauRoue:FindFirstChildOfClass("UIPadding")
		local haut = if marges then marges.PaddingTop.Offset + marges.PaddingBottom.Offset else 70
		local hauteurUtile = (if panneauRoue.AbsoluteSize.Y > 10 then panneauRoue.AbsoluteSize.Y else vue.Y) - haut
		local largeurUtile = (if panneauRoue.AbsoluteSize.X > 10 then panneauRoue.AbsoluteSize.X else vue.X) * 0.86
		local DEMI = (TAILLE_ROUE + 24) / 2 -- (rayon de l'anneau)
		local s = math.min((hauteurUtile - 86) / (DEMI * 2 + 34), largeurUtile * 0.5 / (DEMI * 2), 1.25)
		s = math.max(s, 0.3)
		echelleRoue.Scale = s
		-- (le haut de la flèche ▼ sous le titre et son trait, avec 16 px d'air)
		cadreRoue.Position = UDim2.new(0.3, 0, 0, 86 + (DEMI + 34) * s)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(majTailleRoue)
	panneauRoue:GetPropertyChangedSignal("AbsoluteSize"):Connect(majTailleRoue)
	majTailleRoue()
	-- Pendant la rotation : la flèche « claque » à chaque séparation (tic, tic, tic… tic)
	local derniereCase = 0
	RunService.RenderStepped:Connect(function()
		if not panneauRoue.Visible then
			return
		end
		local case = math.floor(((-roue.Rotation + ANGLE / 2) % 360) / ANGLE)
		if case ~= derniereCase then
			derniereCase = case
			fleche.Rotation = -28
			TweenService:Create(fleche, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		end
	end)
end

local infoRoue = texte(panneauRoue, UDim2.new(0.42, 0, 0, 34), UDim2.new(0.58, 0, 0.3, 0), Color3.new(1, 1, 1), Enum.Font.FredokaOne)
infoRoue.ZIndex = 31
local resultatRoue = texte(panneauRoue, UDim2.new(0.42, 0, 0, 60), UDim2.new(0.58, 0, 0.3, 48), Color3.fromRGB(255, 215, 80))
resultatRoue.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
resultatRoue.ZIndex = 31
-- Les chances de chaque cadeau (obligatoire sur Roblox pour les tours achetés)
local totalPoids = 0
for _, case in ipairs(Config.Roue) do
	totalPoids += case.Poids
end
local morceaux = {}
for _, case in ipairs(Config.Roue) do
	table.insert(morceaux, ("%s %s%%"):format(case.Nom, string.format("%.1f", case.Poids / totalPoids * 100):gsub("%.0$", "")))
end
-- (Roblox OBLIGE à montrer les chances quand des tours s'achètent en Robux : sinon le jeu
-- peut être retiré. Elles restent donc accessibles, mais discrètes : un petit bouton « ⓘ »)
local chances = texte(panneauRoue, UDim2.new(0.42, 0, 0, 80), UDim2.new(0.58, 0, 0.3, 236), Color3.fromRGB(150, 150, 160), Enum.Font.GothamMedium)
chances.Text = "Chances : " .. table.concat(morceaux, " · ")
chances.TextWrapped = true
chances.ZIndex = 31
chances.Visible = false
do
	local boutonChances = Instance.new("TextButton")
	boutonChances.AnchorPoint = Vector2.new(0.5, 0)
	boutonChances.Size = UDim2.fromOffset(150, 28)
	boutonChances.Position = UDim2.new(0.79, 0, 0.3, 196)
	boutonChances.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	boutonChances.BackgroundTransparency = 0.3
	boutonChances.TextColor3 = Color3.fromRGB(170, 170, 180)
	boutonChances.Font = Enum.Font.GothamMedium
	boutonChances.TextScaled = true
	boutonChances.Text = "ⓘ Infos de la roue"
	boutonChances.ZIndex = 31
	boutonChances.Parent = panneauRoue
	Instance.new("UICorner", boutonChances).CornerRadius = UDim.new(0, 14)
	local margeChances = Instance.new("UIPadding")
	margeChances.PaddingTop = UDim.new(0, 6)
	margeChances.PaddingBottom = UDim.new(0, 6)
	margeChances.Parent = boutonChances
	boutonChances.Activated:Connect(function()
		chances.Visible = not chances.Visible
	end)
	panneauRoue:GetPropertyChangedSignal("Visible"):Connect(function()
		chances.Visible = false -- (refermé à chaque ouverture de la roue)
	end)
end
-- (bouton centré dans la même colonne que les textes au-dessus)
local boutonAcheterTours = Instance.new("TextButton")
boutonAcheterTours.AnchorPoint = Vector2.new(0.5, 0)
boutonAcheterTours.Size = UDim2.new(0, 340, 0, 54)
boutonAcheterTours.Position = UDim2.new(0.79, 0, 0.3, 126)
boutonAcheterTours.BackgroundColor3 = Color3.fromRGB(225, 30, 45)
boutonAcheterTours.TextColor3 = Color3.new(1, 1, 1)
boutonAcheterTours.Font = Enum.Font.FredokaOne
boutonAcheterTours.TextScaled = true
boutonAcheterTours.Text = "🛒 Acheter des tours en plus"
boutonAcheterTours.ZIndex = 31
boutonAcheterTours.Parent = panneauRoue
Instance.new("UICorner", boutonAcheterTours).CornerRadius = UDim.new(0, 14)
local margeTours = Instance.new("UIPadding")
margeTours.PaddingTop = UDim.new(0, 12)
margeTours.PaddingBottom = UDim.new(0, 12)
margeTours.Parent = boutonAcheterTours
boutonAcheterTours.Activated:Connect(function()
	panneauRoue.Visible = false
	ouvrirMagasin("Roue")
end)

local function toursDisponibles(): number
	if not profilMenu then
		return 0
	end
	return (profilMenu.ToursGratuitsRestants or 0) + (profilMenu.ToursRoue or 0)
end

local enRotation = false
local function majRoue()
	local gratuits = profilMenu and profilMenu.ToursGratuitsRestants or 0
	local achetes = profilMenu and profilMenu.ToursRoue or 0
	if gratuits > 0 then
		infoRoue.Text = ("🎁 %d tour%s GRATUIT%s aujourd'hui%s"):format(gratuits, if gratuits > 1 then "s" else "", if gratuits > 1 then "S" else "", if achetes > 0 then (if achetes > 1 then " + %d achetés" else " + %d acheté"):format(achetes) else "")
	elseif achetes > 0 then
		infoRoue.Text = (if achetes > 1 then "🎡 %d tours en réserve" else "🎡 %d tour en réserve"):format(achetes)
	else
		local reste = profilMenu and profilMenu.ProchainTourGratuit or 0
		infoRoue.Text = ("⏳ Prochain tour gratuit dans %dh %02dmin"):format(reste // 3600, (reste % 3600) // 60)
	end
	boutonTourner.BackgroundColor3 = if toursDisponibles() > 0 and not enRotation then Color3.fromRGB(225, 30, 45) else Color3.fromRGB(70, 70, 78)
end
table.insert(majMagasin, majRoue)

local RoueDuJour = remotes:WaitForChild("RoueDuJour", 120)
boutonTourner.Activated:Connect(function()
	if enRotation then
		return
	end
	if toursDisponibles() <= 0 then
		resultatRoue.Text = "Plus de tour : reviens demain ou achète des tours !"
		return
	end
	enRotation = true
	resultatRoue.Text = ""
	majRoue()
	local r = RoueDuJour:InvokeServer("lancer")
	if type(r) ~= "table" or not r.ok or not r.indice then
		enRotation = false
		resultatRoue.Text = (type(r) == "table" and r.message) or "Oups, réessaie !"
		majRoue()
		return
	end
	-- La roue tourne plusieurs fois puis s'arrête sur la bonne case, sous la flèche
	local depart = roue.Rotation % 360
	local arrivee = -((r.indice - 1) * ANGLE) + math.random(-12, 12) * ANGLE / 40
	local delta = (arrivee - depart) % 360
	roue.Rotation = depart
	local tween = TweenService:Create(roue, TweenInfo.new(5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = depart + 360 * 6 + delta })
	tween:Play()
	tween.Completed:Wait()
	enRotation = false
	profilMenu = r.profil or profilMenu
	resultatRoue.Text = "🎉 " .. (r.message or "")
	-- GAGNÉ : la roue « saute », les ampoules s'allument en or
	local saut = Instance.new("UIScale")
	saut.Parent = roue
	saut.Scale = 1.06
	TweenService:Create(saut, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.6, function()
		saut:Destroy()
	end)
	task.spawn(function()
		for k = 1, 6 do
			for _, amp in ipairs(ampoules) do
				amp.BackgroundColor3 = if k % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromRGB(255, 200, 40)
			end
			task.wait(0.15)
		end
	end)
	local e = Instance.new("UIScale")
	e.Scale = 0.3
	e.Parent = resultatRoue
	TweenService:Create(e, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.6, function()
		e:Destroy()
	end)
	majProfilMenu(profilMenu)
end)

-- Animations : ampoules qui clignotent, bouton qui « respire »
task.spawn(function()
	local t = 0
	while true do
		t += 1
		if panneauRoue.Visible then
			for i, amp in ipairs(ampoules) do
				local allumee = (i + t) % 2 == 0
				amp.BackgroundColor3 = if allumee then Color3.new(1, 1, 1) else Color3.fromRGB(255, 120, 60)
			end
			if not enRotation and toursDisponibles() > 0 then
				echelleCentre.Scale = 1
				TweenService:Create(echelleCentre, TweenInfo.new(0.25), { Scale = 1.08 }):Play()
			end
		end
		task.wait(if enRotation then 0.1 else 0.35)
	end
end)

local function ouvrirRoue()
	panneauMagasin.Visible = false
	apparaitre(panneauRoue)
	resultatRoue.Text = ""
	task.spawn(function()
		local r = RoueDuJour:InvokeServer("etat")
		if type(r) == "table" and r.profil then
			majProfilMenu(r.profil)
		end
	end)
	majRoue()
end

-- La pop-up « tour de roue gratuit » ouvre la roue (script PopupRoue)
joueur:GetAttributeChangedSignal("OuvrirRoue"):Connect(function()
	if joueur:GetAttribute("OuvrirRoue") then
		joueur:SetAttribute("OuvrirRoue", nil)
		if not fondMenu.Visible then
			ouvrirMenu(true)
		end
		ouvrirRoue()
	end
end)
remotes:WaitForChild("ProfilMisAJour", 120).OnClientEvent:Connect(majProfilMenu)
task.spawn(function()
	majProfilMenu(remotes:WaitForChild("ObtenirProfil", 120):InvokeServer())
end)

-- Pastille rouge « ! » sur la carte ROUE quand un tour gratuit attend
local pastilleRoue = Instance.new("TextLabel")
pastilleRoue.AnchorPoint = Vector2.new(0.5, 0.5)
pastilleRoue.Size = UDim2.fromOffset(22, 22)
pastilleRoue.Position = UDim2.new(0, 48, 0, 14)
pastilleRoue.BackgroundColor3 = Color3.fromRGB(235, 40, 50)
pastilleRoue.TextColor3 = Color3.new(1, 1, 1)
pastilleRoue.Font = Enum.Font.FredokaOne
pastilleRoue.TextScaled = true
pastilleRoue.Text = "!"
pastilleRoue.ZIndex = 26
pastilleRoue.Visible = false
pastilleRoue.Parent = carteRoue
Instance.new("UICorner", pastilleRoue).CornerRadius = UDim.new(0.5, 0)
table.insert(majMagasin, function()
	pastilleRoue.Visible = profilMenu ~= nil and (profilMenu.ToursGratuitsRestants or 0) > 0
	piecesMenu.Text = ("%s💰 %d pièces  ·  Niveau %d"):format(if profilMenu and profilMenu.VIP then "👑 VIP  ·  " else "", profilMenu and profilMenu.Pieces or 0, profilMenu and profilMenu.Niveau or 1)
end)
carteRoue.Activated:Connect(ouvrirRoue)
carteMagasin.Activated:Connect(function()
	panneauRoue.Visible = false
	ouvrirMagasin("Offres")
end)
end -- (fin du bloc de la roue)

cartePromo.Activated:Connect(function()
	ouvrirMagasin("Offres")
end)
-- Les fenêtres d'offres (script Offres) ouvrent le magasin sur une catégorie
-- 🚪 Bouton « Quitter la partie » (script QuitterPartie) : retour au menu
joueur:GetAttributeChangedSignal("OuvrirMenu"):Connect(function()
	if joueur:GetAttribute("OuvrirMenu") == true then
		joueur:SetAttribute("OuvrirMenu", nil)
		if not fondMenu.Visible then
			ouvrirMenu(true)
		end
	end
end)
joueur:GetAttributeChangedSignal("OuvrirMagasin"):Connect(function()
	local categorie = joueur:GetAttribute("OuvrirMagasin")
	if type(categorie) == "string" then
		joueur:SetAttribute("OuvrirMagasin", nil)
		if not fondMenu.Visible then
			ouvrirMenu(true)
		end
		ouvrirMagasin(categorie)
	end
end)

-- EN FOND DU MENU : la partie EN DIRECT. La caméra suit un kart qui roule
-- (un autre joueur, un bot ou la police en poursuite) et change de pilote
-- toutes les 8 secondes. Si personne ne roule : elle survole le mall.
local angleMenu = 0
local cameraMenu = false
local cibleDirect: BasePart? = nil
local nomDirect = ""
local prochainChangement = 0
local cfCamera: CFrame? = nil

local badgeDirect = Instance.new("TextLabel")
badgeDirect.LayoutOrder = 2 -- (dans la colonne de droite, sous les pièces)
badgeDirect.Size = UDim2.new(1, 0, 0, 36)
badgeDirect.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
badgeDirect.BackgroundTransparency = 0.2
badgeDirect.TextColor3 = Color3.new(1, 1, 1)
badgeDirect.Font = Enum.Font.FredokaOne
badgeDirect.TextScaled = true
badgeDirect.Visible = false
badgeDirect.ZIndex = 22
badgeDirect.Parent = colonneDroite
Instance.new("UICorner", badgeDirect).CornerRadius = UDim.new(0, 10)
local margeBadge = Instance.new("UIPadding")
margeBadge.PaddingTop = UDim.new(0, 6)
margeBadge.PaddingBottom = UDim.new(0, 6)
margeBadge.Parent = badgeDirect

-- Les karts qui roulent en ce moment : { pièce à suivre, nom }
local function kartsEnJeu(): { { BasePart | string } }
	local liste = {}
	local dossier = workspace:FindFirstChild("KartsJoueurs")
	if dossier then
		for _, k in ipairs(dossier:GetChildren()) do
			local siege = k:FindFirstChild("Siege") :: Seat?
			local chassis = (k :: Model).PrimaryPart
			local pilote = siege and siege.Occupant and Players:GetPlayerFromCharacter(siege.Occupant.Parent)
			if chassis and pilote and pilote ~= joueur then
				table.insert(liste, { chassis, pilote.DisplayName })
			end
		end
	end
	local bots = workspace:FindFirstChild("BotsManche")
	if bots then
		for _, b in ipairs(bots:GetChildren()) do
			local racine = b:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine then
				table.insert(liste, { racine, "🤖 " .. b.Name })
			end
		end
	end
	local police = workspace:FindFirstChild("Securite")
	if police then
		for _, g in ipairs(police:GetChildren()) do
			local racine = g:FindFirstChild("HumanoidRootPart") :: BasePart?
			-- (seulement les policiers en poursuite, dans leur kart de police)
			if racine and g:FindFirstChild("KartPolice") then
				table.insert(liste, { racine, "🚓 Police du mall" })
			end
		end
	end
	return liste
end

-- KARTS DE DÉMO : quand personne ne roule sur ce serveur (au lobby, il n'y a pas
-- de karts), quelques karts (visibles seulement par toi) font le tour du mall
-- en driftant dans les virages, pour que le fond du menu soit toujours vivant.
local KartBuilder = require(ReplicatedStorage:WaitForChild("KartBuilder"))
local CIRCUIT_DEMO = { -- la boucle : allées nord et sud, allées transversales
	Vector3.new(-173, 0, -137), Vector3.new(173, 0, -137), Vector3.new(173, 0, 137), Vector3.new(-173, 0, 137),
}
local RAYON_VIRAGE = 22
local pointsDemo: { Vector3 } = {}
do
	-- Rectangle aux coins arrondis, découpé en petits segments
	local n = #CIRCUIT_DEMO
	for k = 1, n do
		local avant = CIRCUIT_DEMO[(k - 2) % n + 1]
		local coin = CIRCUIT_DEMO[k]
		local apres = CIRCUIT_DEMO[k % n + 1]
		local entree = coin + (avant - coin).Unit * RAYON_VIRAGE
		local sortie = coin + (apres - coin).Unit * RAYON_VIRAGE
		for t = 0, 1, 0.125 do
			local a = entree:Lerp(coin, t)
			local b = coin:Lerp(sortie, t)
			table.insert(pointsDemo, a:Lerp(b, t))
		end
	end
end
local longueursDemo = {}
local LONGUEUR_DEMO = 0
for k = 1, #pointsDemo do
	longueursDemo[k] = LONGUEUR_DEMO
	LONGUEUR_DEMO += (pointsDemo[k % #pointsDemo + 1] - pointsDemo[k]).Magnitude
end
local function surCircuit(distance: number): (Vector3, Vector3, number)
	distance %= LONGUEUR_DEMO
	local k = 1
	while k < #pointsDemo and longueursDemo[k + 1] <= distance do
		k += 1
	end
	local a, b = pointsDemo[k], pointsDemo[k % #pointsDemo + 1]
	local seg = (b - a).Magnitude
	local t = if seg > 0 then (distance - longueursDemo[k]) / seg else 0
	local suivant = pointsDemo[(k + 1) % #pointsDemo + 1]
	local courbure = (b - a).Unit:Cross((suivant - b).Unit).Y -- (≠ 0 dans les virages)
	return a:Lerp(b, t), (b - a).Unit, courbure
end

local dossierDemo: Folder? = nil
local kartsDemo: { any } = {}
-- 🚓 LA DÉMO DU MENU = une vraie mini-partie POLICE CONTRE FUGITIFS (visible seulement par toi) :
--   2 policiers (bleu/blanc, gyrophares) chassent 3 fugitifs. Les fugitifs driftent, esquivent
--   et boostent quand la police colle ; quand un policier les touche : tête-à-queue,
--   « 🚔 ATTRAPÉ ! », puis le fugitif RÉAPPARAÎT plus loin et la chasse reprend.
--   Ordre : 1 = police A, 2 = fugitif, 3 = police B, 4 et 5 = fugitifs (la caméra suit 1 ou 3).
local COULEURS_DEMO = {
	{ police = true, c = { "Blanc", "Bleu" } },
	{ police = false, c = { "Rouge", "Orange" } },
	{ police = true, c = { "Bleu", "Blanc" } },
	{ police = false, c = { "Jaune", "Vert" } },
	{ police = false, c = { "Violet", "Rose" } },
}

local function creerKartsDemo()
	if dossierDemo then
		return
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "KartsDemoMenu"
	dossier.Parent = workspace
	dossierDemo = dossier
	for i, infos in ipairs(COULEURS_DEMO) do
		local couleurs = infos.c
		local perso = table.clone(Config.PersoParDefaut)
		perso.Carrosserie = couleurs[1]
		perso.Neon = couleurs[2]
		perso.Finition = "Métallisé"
		perso.Numero = math.random(1, 99)
		local m = KartBuilder.Construire(perso, CFrame.new(0, -50, 0), true)
		local base = (m.PrimaryPart :: BasePart).CFrame
		local function morceau(nom: string, taille: Vector3, decal: CFrame, couleur: Color3, sphere: boolean?, neon: boolean?): Part
			local p = Instance.new("Part")
			p.Name = nom
			p.Size = taille
			p.CFrame = base * decal
			p.Color = couleur
			p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			if sphere then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = p
			end
			p.Parent = m
			return p
		end
		local couleurKart = (Config.Couleur(couleurs[1]) or Config.Couleurs[1]).Couleur
		morceau("CorpsPilote", Vector3.new(1.7, 1.6, 0.9), CFrame.new(0, 1.65, 1.35), if infos.police then Color3.fromRGB(20, 30, 70) else Color3.fromRGB(30, 30, 36))
		morceau("CasquePilote", Vector3.new(1.35, 1.35, 1.4), CFrame.new(0, 3.05, 1.25), couleurKart, true)
		morceau("Visiere", Vector3.new(1, 0.45, 0.5), CFrame.new(0, 3.05, 0.72), Color3.fromRGB(20, 25, 35), true)
		local gyros = nil
		if infos.police then
			-- Rampe de gyrophares rouge / bleu + une vraie lumière qui clignote
			morceau("Rampe", Vector3.new(2.4, 0.25, 0.6), CFrame.new(0, 3.95, 1.6), Color3.fromRGB(30, 30, 35))
			local rouge = morceau("GyroRouge", Vector3.new(0.9, 0.35, 0.5), CFrame.new(-0.6, 4.2, 1.6), Color3.fromRGB(255, 30, 30), false, true)
			local bleu = morceau("GyroBleu", Vector3.new(0.9, 0.35, 0.5), CFrame.new(0.6, 4.2, 1.6), Color3.fromRGB(30, 80, 255), false, true)
			local lumiere = Instance.new("PointLight")
			lumiere.Range = 18
			lumiere.Brightness = 3
			lumiere.Shadows = false
			lumiere.Parent = rouge
			gyros = { rouge = rouge, bleu = bleu, lumiere = lumiere }
		end
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		local fumee = Instance.new("ParticleEmitter")
		fumee.Color = ColorSequence.new(Color3.fromRGB(225, 225, 230))
		fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.5) })
		fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
		fumee.Lifetime = NumberRange.new(0.6, 1)
		fumee.Speed = NumberRange.new(1, 3)
		fumee.Rate = 40
		fumee.Enabled = false
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, -0.3, 2.8)
		att.Parent = m.PrimaryPart
		fumee.Parent = att
		-- « 🚔 ATTRAPÉ ! » au-dessus du fugitif quand il se fait prendre
		local bulle = nil
		if not infos.police then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(9, 2.2)
			bb.StudsOffset = Vector3.new(0, 6, 0)
			bb.AlwaysOnTop = true
			bb.Enabled = false
			bb.Parent = m.PrimaryPart
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(255, 60, 60)
			t.Text = "🚔 ATTRAPÉ !"
			t.Parent = bb
			local contour = Instance.new("UIStroke")
			contour.Thickness = 3
			contour.Color = Color3.new(1, 1, 1)
			contour.Parent = t
			bulle = bb
		end
		m.Parent = dossier
		-- Départ : chaque policier part juste derrière « son » fugitif, les autres sont devant
		local depart = ({ 0, 26, LONGUEUR_DEMO / 2, LONGUEUR_DEMO / 2 + 30, LONGUEUR_DEMO * 0.25 })[i]
		table.insert(kartsDemo, {
			modele = m, police = infos.police, decalage = depart, vitesse = 40, angle = 0, fumee = fumee,
			voie = 0, voieCible = (math.random() * 2 - 1) * 2, style = 0.94 + math.random() * 0.12,
			prochainChangement = os.clock() + math.random(2, 5),
			gyros = gyros, bulle = bulle, attrape = 0, grace = 0, boost = 0, cible = nil, pause = 0,
		})
	end
end

local function retirerKartsDemo()
	if dossierDemo then
		dossierDemo:Destroy()
		dossierDemo = nil
	end
	kartsDemo = {}
end

local tempsDemo = 0
local function animerKartsDemo(dt: number)
	tempsDemo += dt
	dt = math.min(dt, 1 / 20)
	local maintenant = os.clock()
	local function ecartEntre(derriere, devant): number -- (> 0 : « devant » est devant « derriere »)
		local e = (devant.decalage - derriere.decalage) % LONGUEUR_DEMO
		return if e > LONGUEUR_DEMO / 2 then e - LONGUEUR_DEMO else e
	end
	for i, k in ipairs(kartsDemo) do
		local _, _, courbureIci = surCircuit(k.decalage)
		local _, _, courbureDevant = surCircuit(k.decalage + 22)
		local virage = math.abs(courbureIci) > 0.05 or math.abs(courbureDevant) > 0.05
		local voulue
		if k.attrape > 0 then
			-- ATTRAPÉ : tête-à-queue et arrêt, puis réapparition plus loin
			voulue = 0
			if maintenant > k.attrape then
				k.attrape = 0
				k.grace = maintenant + 5 -- (5 s tranquille avant que la police le rechasse)
				k.decalage += LONGUEUR_DEMO * 0.4
				k.vitesse = 30
				k.angle = 0
				if k.bulle then
					k.bulle.Enabled = false
				end
			end
		elseif k.police then
			if maintenant < k.pause then
				voulue = 0 -- (le policier reste à côté du fugitif arrêté)
			else
				-- Choisit le fugitif le plus proche DEVANT lui (et pas déjà pris / en sursis)
				local meilleur, cible = math.huge, nil
				for _, f in ipairs(kartsDemo) do
					if not f.police and f.attrape == 0 and maintenant > f.grace then
						local e = ecartEntre(k, f)
						if e > 0 and e < meilleur then
							meilleur, cible = e, f
						end
					end
				end
				k.cible = cible
				voulue = (if virage then 36 else 60) * k.style
				if cible then
					k.voieCible = cible.voie -- (il se met dans sa ligne)
					if meilleur < 12 then
						voulue = math.min(voulue, cible.vitesse + 5)
					end
					-- CONTACT : arrestation !
					if meilleur < 4.5 and math.abs(k.voie - cible.voie) < 1.8 then
						cible.attrape = maintenant + 2.4
						cible.vitesse *= 0.5
						if cible.bulle then
							cible.bulle.Enabled = true
						end
						k.pause = maintenant + 2.2
						k.cible = nil
					end
				end
			end
		else
			-- FUGITIF : roule vite, et si la police colle, il boost et esquive
			voulue = (if virage then 33 else 53) * k.style
			local menace = nil
			for _, p in ipairs(kartsDemo) do
				if p.police and p.cible == k then
					local e = ecartEntre(p, k)
					if e > 0 and e < 20 then
						menace = p
					end
				end
			end
			if menace and maintenant > k.prochainChangement then
				k.voieCible = if menace.voie > 0 then -3 else 3 -- (coup de volant pour l'esquiver)
				k.prochainChangement = maintenant + 1.2 + math.random()
				if math.random() < 0.5 then
					k.boost = maintenant + 1.2 -- (petit boost pour s'échapper)
				end
			end
			if maintenant < k.boost then
				voulue += 10
			end
		end
		if k.attrape == 0 and not k.police and maintenant > k.prochainChangement then
			k.voieCible = (math.random() * 2 - 1) * 2.5 -- (petits changements de trajectoire)
			k.prochainChangement = maintenant + math.random(3, 6)
		end
		-- Personne ne roule DANS un autre kart (sauf le policier, qui touche sa cible)
		for _, autre in ipairs(kartsDemo) do
			if autre ~= k and autre ~= k.cible and k.attrape == 0 then
				local e = ecartEntre(k, autre)
				if autre.attrape > 0 and e > 0 and e < 22 and math.abs(k.voie - autre.voie) < 2.5 then
					k.voieCible = if autre.voie > 0 then -3.5 else 3.5 -- (il contourne le kart arrêté)
				end
				if e > 0 and e < 6 and math.abs(k.voie - autre.voie) < 2.2 then
					voulue = math.min(voulue, autre.vitesse - 2)
				end
			end
		end
		-- Accélère doucement, freine fort
		local acc = if voulue > k.vitesse then 14 else 30
		k.vitesse = math.max(k.vitesse + math.clamp(voulue - k.vitesse, -acc * dt, acc * dt), 0)
		k.voie += (math.clamp(k.voieCible, -3.5, 3.5) - k.voie) * math.clamp(dt * 1.8, 0, 1)
		k.decalage += k.vitesse * dt
		local pos, direction, courbure = surCircuit(k.decalage)
		local droite = Vector3.new(-direction.Z, 0, direction.X)
		pos += droite * k.voie
		if k.attrape > 0 then
			k.angle += dt * math.max(k.vitesse, 4) * 0.35 -- (tête-à-queue : il tourne sur lui-même)
		else
			local cible
			-- Dans les virages, le kart part en glisse (plus il va vite, plus il est de travers)
			local intensite = math.clamp((k.vitesse - 22) / 18, 0.4, 1.15) * k.style
			cible = if math.abs(courbure) > 0.05 then -math.sign(courbure) * math.rad(36) * intensite else 0
			cible += math.sin(tempsDemo * 3 + i) * math.rad(3) * math.clamp(math.abs(k.angle) * 3, 0, 1)
			if k.angle > math.pi or k.angle < -math.pi then
				k.angle = 0
			end
			k.angle += (cible - k.angle) * math.clamp(dt * 4, 0, 1)
		end
		k.fumee.Enabled = math.abs(k.angle) > 0.2 and k.vitesse > 8
		if k.gyros then
			local rouge = math.floor(tempsDemo * 6) % 2 == 0
			k.gyros.rouge.Transparency = if rouge then 0 else 0.7
			k.gyros.bleu.Transparency = if rouge then 0.7 else 0
			k.gyros.lumiere.Color = if rouge then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
		end
		local cf = CFrame.lookAt(pos + Vector3.new(0, 2.1, 0), pos + Vector3.new(0, 2.1, 0) + direction) * CFrame.Angles(0, k.angle, 0)
		k.modele:PivotTo(cf)
	end
end

-- LA CAMÉRA DU MENU, façon retransmission TV : elle suit un kart DE DERRIÈRE / DE CÔTÉ
-- en balayant doucement, ne traverse jamais les murs ni le plafond, et change de
-- pilote toutes les 12 s avec un fondu (pas de grand travelling à travers le mall).
-- Elle suit un vrai joueur s'il y en a (🔴 EN DIRECT), sinon le peloton de démo.
local pointVise: Vector3? = nil
local dernierPoint: Vector3? = nil
local directionLisse = Vector3.new(0, 0, -1)
local tempsCamera = 0
local SOL_MENU = 1
local rayonMenu = RaycastParams.new()
rayonMenu.FilterType = Enum.RaycastFilterType.Exclude
-- Fondu noir (seulement sur le fond : les boutons du menu restent visibles)
local fonduMenu = Instance.new("Frame")
fonduMenu.Size = UDim2.fromScale(1, 1)
fonduMenu.BackgroundColor3 = Color3.new(0, 0, 0)
fonduMenu.BackgroundTransparency = 1
fonduMenu.BorderSizePixel = 0
fonduMenu.ZIndex = 20
fonduMenu.Parent = fondMenu
local enFondu = false

local function choisirCible()
	local liste = kartsEnJeu()
	-- On préfère un kart qui roule vraiment (plus spectaculaire)
	local rapides = {}
	for _, choix in ipairs(liste) do
		local piece = choix[1] :: BasePart
		if piece.AssemblyLinearVelocity.Magnitude > 12 then
			table.insert(rapides, choix)
		end
	end
	local source = if #rapides > 0 then rapides else liste
	if #source == 0 then
		fondMenu:SetAttribute("DuelDemo", (fondMenu:GetAttribute("DuelDemo") or 0) + 1) -- (karts de démo : autre duel)
	end
	if #source > 0 then
		local choix = source[math.random(1, #source)]
		cibleDirect = choix[1] :: BasePart
		nomDirect = choix[2] :: string
	else
		cibleDirect = nil
	end
	pointVise = nil
	dernierPoint = nil
	cfCamera = nil
end

local function changerAvecFondu()
	if enFondu then
		return
	end
	enFondu = true
	local entree = TweenService:Create(fonduMenu, TweenInfo.new(0.25), { BackgroundTransparency = 0 })
	entree:Play()
	entree.Completed:Wait()
	choisirCible()
	task.wait(0.05)
	TweenService:Create(fonduMenu, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	enFondu = false
end

RunService.RenderStepped:Connect(function(dt)
	-- Menu fermé (ex. : la manche en ligne commence et cache le menu d'un coup) ou en manche :
	-- la caméra « EN DIRECT » du menu s'arrête TOUT DE SUITE. Avant, elle continuait à filmer
	-- les karts des autres : on avait l'impression d'être spectateur au lieu de jouer.
	if cameraMenu and (not fondMenu.Visible or joueur:GetAttribute("Role") ~= nil) then
		cameraMenu = false
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if not (h and h.SeatPart) and not joueur:GetAttribute("EnSalle") then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	if not cameraMenu then
		badgeDirect.Visible = false
		if dossierDemo then
			retirerKartsDemo()
		end
		return
	end
	if joueur:GetAttribute("Showroom") then
		return -- (l'aperçu du magasin filme le showroom 3D)
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		-- (le personnage vient de réapparaître au garage : Roblox remet la caméra sur lui → on la reprend)
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local maintenant = os.clock()
	tempsCamera += dt
	if not cibleDirect or not cibleDirect.Parent then
		if maintenant > prochainChangement then
			prochainChangement = maintenant + 12
			if dossierDemo then
				task.spawn(changerAvecFondu) -- (karts de démo : on passe à l'autre duel avec un fondu)
			else
				choisirCible() -- (première cible ou cible perdue : sans fondu)
			end
		end
	elseif maintenant > prochainChangement then
		prochainChangement = maintenant + 12
		task.spawn(changerAvecFondu)
	end

	local cible: Vector3
	if cibleDirect and cibleDirect.Parent then
		if dossierDemo then
			retirerKartsDemo()
		end
		cible = cibleDirect.Position
		badgeDirect.Text = "🔴 EN DIRECT · " .. nomDirect
		badgeDirect.Visible = true
	else
		creerKartsDemo()
		animerKartsDemo(dt)
		-- (on suit le POURSUIVANT d'un duel : on voit la bagarre devant ; on change de duel à chaque plan)
		local premier = kartsDemo[(fondMenu:GetAttribute("DuelDemo") or 0) % 2 * 2 + 1]
		cible = if premier then premier.modele:GetPivot().Position else Vector3.new(0, 5, 0)
		badgeDirect.Visible = false
	end

	-- Direction de la course (d'après le mouvement, lissée : pas de tremblement)
	if dernierPoint and dt > 0 then
		local mouvement = Vector3.new(cible.X - dernierPoint.X, 0, cible.Z - dernierPoint.Z)
		if mouvement.Magnitude > 0.05 then
			directionLisse = directionLisse:Lerp(mouvement.Unit, math.clamp(dt * 2, 0, 1))
			if directionLisse.Magnitude > 0.01 then
				directionLisse = directionLisse.Unit
			end
		end
	end
	dernierPoint = cible
	pointVise = if pointVise then pointVise:Lerp(cible, math.clamp(dt * 4, 0, 1)) else cible
	local centre = pointVise :: Vector3

	-- Position : derrière le kart, avec un balayage lent de côté à côté (±50°)
	local balayage = math.sin(tempsCamera * 0.18) * math.rad(50)
	local derriere = CFrame.fromAxisAngle(Vector3.yAxis, balayage):VectorToWorldSpace(-directionLisse)
	local pos = centre + derriere * 17 + Vector3.new(0, 6.5, 0)
	-- Jamais sous le plafond du rez-de-chaussée (le mall fait 24 de haut)
	if centre.Y < SOL_MENU + 20 then
		pos = Vector3.new(pos.X, math.min(pos.Y, SOL_MENU + 21), pos.Z)
	end
	-- Jamais à travers un mur : si quelque chose cache le kart, la caméra se rapproche
	local exclus = { joueur.Character }
	for _, nom in ipairs({ "KartsJoueurs", "BotsManche", "KartsDemoMenu", "Securite" }) do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(exclus, d)
		end
	end
	rayonMenu.FilterDescendantsInstances = exclus
	local depart = centre + Vector3.new(0, 2, 0)
	local obstacle = workspace:Raycast(depart, pos - depart, rayonMenu)
	if obstacle then
		-- Un mur cache le kart : on essaie d'autres angles (l'autre côté, de côté, de face)
		-- avant de coller la caméra contre le mur (sinon le fond du menu n'était qu'un mur flou)
		local trouve = false
		for _, angle in ipairs({ -balayage, math.rad(90), math.rad(-90), math.rad(150), math.rad(-150) }) do
			local dir = CFrame.fromAxisAngle(Vector3.yAxis, angle):VectorToWorldSpace(-directionLisse)
			local essai = centre + dir * 17 + Vector3.new(0, 6.5, 0)
			if centre.Y < SOL_MENU + 20 then
				essai = Vector3.new(essai.X, math.min(essai.Y, SOL_MENU + 21), essai.Z)
			end
			if not workspace:Raycast(depart, essai - depart, rayonMenu) then
				pos = essai
				trouve = true
				break
			end
		end
		if not trouve then
			pos = obstacle.Position + (depart - pos).Unit * 1.5
		end
	end

	local voulu = CFrame.lookAt(pos, centre + directionLisse * 6 + Vector3.new(0, 1.5, 0))
	cfCamera = if cfCamera then cfCamera:Lerp(voulu, math.clamp(dt * 3, 0, 1)) else voulu
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable -- (au cas où un autre script l'a remise)
	end
	camera.CFrame = cfCamera :: CFrame
end)

local function majMenu()
	local enManche = joueur:GetAttribute("Role") ~= nil
	local prete = joueur:GetAttribute("Pret") == true
	local preteBattle = false
	boutonMenu.Visible = not enManche and joueur:GetAttribute("IntroFinie") == true and not (joueur:GetAttribute("EnSalle") == true) and not joueur:GetAttribute("MenuGarage") and not joueur:GetAttribute("EnTuto") and not fondMenu.Visible
		and not joueur:GetAttribute("CacherBoutons") and not joueur:GetAttribute("EnCeremonie")
	if enManche then
		fondMenu.Visible = false
	end
	titreEnLigne.Text = if prete then "QUITTER LA FILE" else "EN LIGNE"
	descEnLigne.Text = if prete
		then "Dans la file… (clique pour quitter)"
		else "Police contre Fugitifs"
	if UI_TACTILE then
		local coche = boutonMenu:FindFirstChild("EnFile")
		if coche then
			(coche :: GuiObject).Visible = prete or preteBattle -- (pastille verte ✓ : tu es dans la file)
		end
	else
		boutonMenu.Text = if prete or preteBattle then "☰ MENU · ✅ EN FILE" else "☰ MENU"
		boutonMenu.Size = UDim2.new(0, if prete or preteBattle then 260 else 170, 0, 46)
	end
end
for _, nom in ipairs({ "Pret", "Role", "IntroFinie", "EnSalle", "MenuGarage", "EnTuto", "CacherBoutons", "EnCeremonie" }) do
	joueur:GetAttributeChangedSignal(nom):Connect(majMenu)
end
majMenu()

ouvrirMenu = function(ouvert: boolean)
	if ouvert and joueur:GetAttribute("EnCeremonie") then
		return -- (🏆 le podium de fin passe d'abord : il ouvrira le menu lui-même)
	end
	local dejaOuvert = fondMenu.Visible
	fondMenu.Visible = ouvert
	barre.Visible = not ouvert and joueur:GetAttribute("Role") ~= nil and joueur:GetAttribute("Role") ~= "Chrono" and not joueur:GetAttribute("EnTuto") and not joueur:GetAttribute("MenuGarage") -- (la barre d'état passerait par-dessus le menu / le chrono / le tuto)
	for _, page in ipairs(pagesListe) do
		page.Visible = false -- (magasin, roue, aperçu…)
	end
	local pageCadeaux = fondMenu:FindFirstChild("PageCadeaux")
	if pageCadeaux and pageCadeaux:IsA("GuiObject") then
		pageCadeaux.Visible = false
	end
	panneauMagasin.Visible = false
	panneauRoue.Visible = false
	majMenu()
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local auVolant = h and h.SeatPart ~= nil
	if ouvert and not dejaOuvert and auVolant and joueur:GetAttribute("Role") == nil then
		-- Après un mode de jeu : retour à l'accueil, on descend du kart pour voir les autres jouer
		Partie:FireServer({ type = "garage" })
		auVolant = false
	end
	if ouvert and not dejaOuvert then
		-- La caméra montre la carte (sauf si on est au volant)
		if not auVolant and not joueur:GetAttribute("EnSalle") then
			cameraMenu = true
			cfCamera = nil -- (on repart d'une caméra neuve)
			pointVise = nil
			prochainChangement = 0
			camera.CameraType = Enum.CameraType.Scriptable
		end
		-- Les boutons arrivent en glissant, l'un après l'autre
		for i, b in ipairs(boutonsMenu) do
			local e = b:FindFirstChildOfClass("UIScale")
			b.Position = UDim2.new(-0.6, 0, 0, 0)
			if e then
				e.Scale = 0.9
			end
			task.delay(i * 0.06, function()
				if e then
					TweenService:Create(e, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
			end)
		end
		ouvrirModes(false)
		titreMenu.TextTransparency = 1
		TweenService:Create(titreMenu, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
	elseif not ouvert and cameraMenu then
		cameraMenu = false
		if not auVolant then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
end
boutonMenu.Activated:Connect(function()
	ouvrirMenu(not fondMenu.Visible)
end)
boutonFermerMenu.Activated:Connect(function()
	ouvrirMenu(false)
end)
carteLobby.Activated:Connect(function()
	ouvrirMenu(false)
	if Voyage then
		Voyage:FireServer({ mode = "Lobby" })
	end
end)
carteEntrainement.Activated:Connect(function()
	ouvrirMenu(false)
	if (EN_LOBBY or (DANS_UNE_PLACE_DE_JEU and TYPE ~= "Entrainement")) and Voyage then
		Voyage:FireServer({ mode = "Entrainement" }) -- direction la place Entraînement
		return
	end
	if joueur:GetAttribute("Pret") then
		Partie:FireServer({ type = "pret", valeur = false })
	end
	-- On part directement sur la ligne de départ (survol + 3, 2, 1, PARTEZ)
	remotes:WaitForChild("SortirKart", 120):FireServer()
end)
local function jouerEnLigne()
	-- (on NE ferme PAS le menu : sinon on voyait le garage une demi-seconde.
	--  L'écran de recherche — script « Recherche » — prend le relais par-dessus)
	local prete = joueur:GetAttribute("Pret") == true
	if (EN_LOBBY or DANS_UNE_PLACE_DE_JEU) and Voyage then
		Voyage:FireServer({ mode = "PoliceFugitifs" }) -- file d'attente du matchmaking (au lobby)
	else
		Partie:FireServer({ type = "pret", valeur = not prete })
	end
end
carteEnLigne.Activated:Connect(jouerEnLigne)
-- 🔒 Partie privée : l'hôte lance Police contre Fugitifs → on rejoint la file d'un clic
joueur:GetAttributeChangedSignal("LancerEnLigne"):Connect(function()
	if joueur:GetAttribute("LancerEnLigne") then
		joueur:SetAttribute("LancerEnLigne", nil)
		if not joueur:GetAttribute("Pret") and joueur:GetAttribute("Role") == nil then
			jouerEnLigne()
		end
	end
end)
carteVedette.Activated:Connect(jouerEnLigne)
-- La carte vedette vit : gyrophares qui tournent, badge qui clignote, joueurs connectés
task.spawn(function()
	local degrade = carteVedette:FindFirstChild("Gyrophare") :: UIGradient
	local contour = carteVedette:FindFirstChild("Contour") :: UIStroke
	local badge = carteVedette:FindFirstChild("Badge") :: TextLabel
	local sous = carteVedette:FindFirstChild("SousTitre") :: TextLabel
	local connectes = carteVedette:FindFirstChild("Connectes") :: TextLabel
	while carteVedette.Parent do
		carteVedette.Visible = carteEnLigne.Visible and joueur:GetAttribute("Role") == nil
		if fondMenu.Visible and carteVedette.Visible then
			local t = os.clock()
			degrade.Offset = Vector2.new(0.25 * math.sin(t * 3), 0)
			contour.Color = if math.floor(t * 4) % 2 == 0 then Color3.fromRGB(255, 90, 100) else Color3.fromRGB(110, 150, 255)
			badge.BackgroundTransparency = if math.floor(t * 2) % 2 == 0 then 0 else 0.4
			local n = #Players:GetPlayers()
			connectes.Text = ("👥 %d joueur%s connecté%s · rejoins la prochaine manche"):format(n, if n > 1 then "s" else "", if n > 1 then "s" else "")
			sous.Text = if joueur:GetAttribute("Pret") then "✅ Tu es dans la file… (clique pour quitter)" else "⚔️ 4 CONTRE 4 · de VRAIS joueurs !"
		end
		task.wait(0.1)
	end
end)
carteBattle.Activated:Connect(function()
	ouvrirMenu(false)
	if (EN_LOBBY or (DANS_UNE_PLACE_DE_JEU and TYPE ~= "DriftBattle")) and Voyage then
		Voyage:FireServer({ mode = "DriftBattle" }) -- direction la place Drift Battle
	else
		Partie:FireServer({ type = "battle" }) -- le défi démarre tout de suite
	end
end)
carteGarage.Activated:Connect(function()
	-- On va DIRECTEMENT à la personnalisation : ton kart en face, les options à droite
	ouvrirMenu(false)
	joueur:SetAttribute("OuvrirGarage", true) -- (le script GarageUI s'en occupe)
end)
-- Quand on ferme le garage : retour au menu
joueur:GetAttributeChangedSignal("RetourMenu"):Connect(function()
	local demande = joueur:GetAttribute("RetourMenu")
	if demande then
		joueur:SetAttribute("RetourMenu", false)
		if demande ~= "direct" then -- (« direct » : sortie du garage, fin d'arrestation → sans attendre)
			task.wait(0.6)
		end
		ouvrirMenu(true)
	end
end)
-- « ROULER » depuis le garage du lobby : direction l'entraînement
joueur:GetAttributeChangedSignal("ModeDemande"):Connect(function()
	local mode = joueur:GetAttribute("ModeDemande")
	if mode then
		joueur:SetAttribute("ModeDemande", nil)
		if EN_LOBBY and Voyage then
			Voyage:FireServer({ mode = mode })
		end
	end
end)

-- (En arrivant, on visite le garage : le menu s'ouvre avec le bouton « ☰ MENU »)

if Voyage then
	Voyage.OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		if info.type == "file" and EN_LOBBY then
			joueur:SetAttribute("FileN", info.n or 0) -- (pour l'écran de recherche)
			joueur:SetAttribute("FileMin", info.min or 2)
			texteBarre.Text = if joueur:GetAttribute("Pret")
				then ("🌐 Dans la file Police vs Fugitifs : %d/%d joueurs… la partie arrive !"):format(info.n or 0, info.min or 2)
				else ("🏠 LOBBY · Police vs Fugitifs : %d joueur(s) dans la file · ☰ MENU pour jouer"):format(info.n or 0)
			texteBarre.TextColor3 = Color3.fromRGB(220, 220, 230)
		elseif info.type == "depart" and info.trouve then
			joueur:SetAttribute("PartieTrouvee", info.n or 2) -- (l'écran de recherche fait l'animation)
		elseif info.type == "depart" then
			texteVoyage.Text = info.texte or "Chargement…"
			ecranVoyage.Visible = true
			task.delay(15, function()
				ecranVoyage.Visible = false -- (au cas où le voyage échoue)
			end)
		elseif info.type == "erreur" then
			ecranVoyage.Visible = false
			joueur:SetAttribute("PartieTrouvee", nil)
			ajouterAuFil("⚠ " .. (info.texte or "Erreur de voyage"), Color3.fromRGB(255, 100, 100))
		end
	end)
end

-- PAS DE « SALON » : au lobby (et dans la place tout-en-un), le menu est la base.
-- Pas de bouton ✕ pour le fermer, et dès qu'on n'est plus au volant (fin de partie,
-- sortie du kart…), il revient tout seul. On ne se retrouve jamais à pied au garage.
local MENU_PERMANENT = EN_LOBBY or TYPE == "ToutEnUn"
if MENU_PERMANENT then
	boutonFermerMenu.Visible = false
end
local derniereFermeture = 0
local aPiedDepuis: number? = nil
-- Pendant une course chrono, la barre d'état du haut ne sert à rien (et gênerait le chrono)
-- (pendant le TUTO non plus : seule la carte du tuto reste à l'écran)
local function majBarreEtat()
	barre.Visible = not fondMenu.Visible and joueur:GetAttribute("Role") ~= "Chrono" and not joueur:GetAttribute("EnTuto")
		and not joueur:GetAttribute("MenuGarage") -- (au garage, le bandeau passait sur le titre PERSONNALISER)
		-- 📱 hors partie, le bandeau s'efface 4 s après son dernier changement (le haut de l'écran reste libre)
		-- (hors partie, PC et téléphone : rien en haut de l'écran ; seulement le temps / score pendant une partie)
		and joueur:GetAttribute("Role") ~= nil
end
do
	task.spawn(function()
		while true do
			task.wait(0.5)
			if not joueur:GetAttribute("EnCeremonie") and not joueur:GetAttribute("CacherBoutons") then
				majBarreEtat()
			end
		end
	end)
end
joueur:GetAttributeChangedSignal("MenuGarage"):Connect(majBarreEtat)
joueur:GetAttributeChangedSignal("Role"):Connect(majBarreEtat)
joueur:GetAttributeChangedSignal("EnTuto"):Connect(majBarreEtat)
fondMenu:GetPropertyChangedSignal("Visible"):Connect(function()
	if not fondMenu.Visible then
		derniereFermeture = os.clock()
		derniereMajBarre = os.clock() -- (le bandeau se remontre 4 s en revenant du menu)
	end
end)
task.spawn(function()
	while MENU_PERMANENT do
		task.wait(0.5)
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		local aPied = not (h and h.SeatPart)
		local occupe = joueur:GetAttribute("Role") ~= nil or joueur:GetAttribute("EnSalle") or joueur:GetAttribute("MenuGarage")
			or joueur:GetAttribute("EnTuto") or ecranVoyage.Visible
		-- (on laisse 5 s après un choix de mode : le temps que le kart arrive ; et 5,5 s à pied
		--  après une course : le temps de voir les résultats)
		if aPied and not occupe then
			aPiedDepuis = aPiedDepuis or os.clock()
		else
			aPiedDepuis = nil
		end
		if aPied and not occupe and not fondMenu.Visible and not joueur:GetAttribute("EnCeremonie") and os.clock() - derniereFermeture > 5 and aPiedDepuis and os.clock() - aPiedDepuis > 5.5 then
			ouvrirMenu(true)
		end
	end
end)

-- Dès qu'on arrive dans le jeu (et au retour d'une partie) : le menu s'ouvre
-- directement, avec la partie qui se joue en fond
task.spawn(function()
	if EN_LOBBY or TYPE == "ToutEnUn" then -- (dans les modes de jeu : bouton ☰ MENU)
		-- 1re venue dans le jeu : le TUTO se lance directement (pas de menu).
		-- Les fois suivantes : le menu s'affiche tout de suite.
		-- (la sauvegarde Roblox peut mettre plusieurs secondes à se charger : on l'attend
		-- jusqu'à 20 s, sinon un nouveau joueur tomberait sur le menu au lieu du tuto)
		-- (écran de chargement par-dessus tout : on ne voit JAMAIS le garage une seconde avant le menu)
		ecranVoyage.Visible = true
		texteVoyage.Text = "Chargement…"
		local arriveeVoyage = TeleportService:GetLocalPlayerTeleportData() ~= nil
		local attente = os.clock()
		while not arriveeVoyage and joueur:GetAttribute("TutoFait") == nil and os.clock() - attente < 20 do
			task.wait(0.05)
		end
		if not arriveeVoyage and joueur:GetAttribute("TutoFait") == false then
			joueur:SetAttribute("RevoirTuto", true) -- (le script Tutoriel s'en occupe, avec son propre écran noir)
			task.delay(1.5, function()
				ecranVoyage.Visible = false
			end)
			return
		end
		ouvrirMenu(true)
		ecranVoyage.Visible = false
		if joueur:GetAttribute("TutoFait") == nil then
			-- (sauvegarde vraiment lente : si elle dit « tuto jamais fait », on le lance quand même)
			local connexion: RBXScriptConnection? = nil
			connexion = joueur:GetAttributeChangedSignal("TutoFait"):Connect(function()
				if connexion then
					connexion:Disconnect()
				end
				if joueur:GetAttribute("TutoFait") == false and joueur:GetAttribute("Role") == nil
					and not joueur:GetAttribute("Pret") and not TeleportService:GetLocalPlayerTeleportData() then
					ouvrirMenu(false)
					joueur:SetAttribute("RevoirTuto", true)
				end
			end)
		end
		local donnees = TeleportService:GetLocalPlayerTeleportData()
		if EN_LOBBY and type(donnees) == "table" and donnees.fileAuto and Voyage and not joueur:GetAttribute("Pret") then
			Voyage:FireServer({ mode = "PoliceFugitifs" }) -- (demandé depuis un autre mode)
		end
	end
end)

end -- (bloc : garde le nombre de variables du script sous la limite de Roblox)
---------------------------------------------------------------------
-- LE CLASSEMENT MONDIAL DU DRIFT BATTLE : top 3 + ta place directement
---------------------------------------------------------------------
local panneauMondial = Instance.new("Frame")
panneauMondial.AnchorPoint = Vector2.new(0.5, 0.5)
panneauMondial.Size = UDim2.new(0, 480, 0, 400)
panneauMondial.Position = UDim2.fromScale(0.5, 0.5)
panneauMondial.BackgroundColor3 = FOND
panneauMondial.BackgroundTransparency = 0.05
panneauMondial.Visible = false
panneauMondial.ZIndex = 40
panneauMondial.Name = "ClassementMondial"
panneauMondial.Parent = gui
require(ReplicatedStorage.Ecran).Adapter(panneauMondial)
Instance.new("UICorner", panneauMondial).CornerRadius = UDim.new(0, 18)
local bordMondial = Instance.new("UIStroke")
bordMondial.Thickness = 4
bordMondial.Color = Color3.fromRGB(255, 205, 70)
bordMondial.Parent = panneauMondial
local titreMondial = texte(panneauMondial, UDim2.new(1, -30, 0, 30), UDim2.new(0, 15, 0, 12), Color3.fromRGB(255, 205, 70))
titreMondial.Text = "🏆 CLASSEMENT MONDIAL · DRIFT BATTLE"
titreMondial.ZIndex = 41
local maPlace = texte(panneauMondial, UDim2.new(1, -30, 0, 48), UDim2.new(0, 15, 0, 46), Color3.new(1, 1, 1))
maPlace.ZIndex = 41
local lignesMondial = Instance.new("Frame")
lignesMondial.Size = UDim2.new(1, -30, 0, 250)
lignesMondial.Position = UDim2.new(0, 15, 0, 100)
lignesMondial.BackgroundTransparency = 1
lignesMondial.ZIndex = 41
lignesMondial.Parent = panneauMondial
local listeMondial = Instance.new("UIListLayout")
listeMondial.Padding = UDim.new(0, 3)
listeMondial.SortOrder = Enum.SortOrder.LayoutOrder
listeMondial.Parent = lignesMondial
local boutonOK = Instance.new("TextButton")
boutonOK.AnchorPoint = Vector2.new(0.5, 1)
boutonOK.Size = UDim2.new(0, 160, 0, 40)
boutonOK.Position = UDim2.new(0.5, 0, 1, -12)
boutonOK.BackgroundColor3 = Color3.fromRGB(110, 60, 220)
boutonOK.TextColor3 = Color3.new(1, 1, 1)
boutonOK.Font = Enum.Font.FredokaOne
boutonOK.TextScaled = true
boutonOK.Text = "OK"
boutonOK.ZIndex = 42
boutonOK.Parent = panneauMondial
Instance.new("UICorner", boutonOK).CornerRadius = UDim.new(0, 10)
boutonOK.Activated:Connect(function()
	panneauMondial.Visible = false
end)

local function ligneMondial(ordre: number, txt: string, couleur: Color3)
	local l = texte(lignesMondial, UDim2.new(1, 0, 0, 26), UDim2.new(), couleur, Enum.Font.FredokaOne)
	l.LayoutOrder = ordre
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Text = txt
	l.ZIndex = 42
end

local function montrerClassementMondial(info)
	for _, enfant in ipairs(lignesMondial:GetChildren()) do
		if enfant:IsA("TextLabel") then
			enfant:Destroy()
		end
	end
	maPlace.Text = (if (info.rang or 1) == 1 then "Tu es %der ! · ton record : %d pts" else "Tu es %de ! · ton record : %d pts"):format(info.rang or 1, info.record or 0)
	local medailles = { "🥇", "🥈", "🥉" }
	local ordre = 0
	local dejaMontre = {}
	for _, l in ipairs(info.top or {}) do
		ordre += 1
		dejaMontre[l.rang] = true
		local estMoi = l.rang == info.rang
		ligneMondial(ordre, ("%s %d. %s — %d pts"):format(medailles[l.rang] or "", l.rang, l.nom, l.score),
			if estMoi then Color3.fromRGB(255, 230, 120) else Color3.new(1, 1, 1))
	end
	local premierAutour = info.autour and info.autour[1]
	if premierAutour and premierAutour.rang > 4 then
		ordre += 1
		ligneMondial(ordre, "          · · ·", Color3.fromRGB(150, 150, 160))
	end
	for _, l in ipairs(info.autour or {}) do
		if not dejaMontre[l.rang] then
			ordre += 1
			ligneMondial(ordre, ("%s%d. %s — %d pts"):format(if l.moi then "👉 " else "     ", l.rang, l.nom, l.score),
				if l.moi then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(210, 210, 220))
		end
	end
	panneauMondial.Visible = true
end

---------------------------------------------------------------------
-- Messages du serveur
---------------------------------------------------------------------
do
---------------------------------------------------------------------
-- ❤️ LES VIES (Police contre Fugitifs) + le choix RÉAPPARAÎTRE / ⚡ VENGEANCE
---------------------------------------------------------------------
local POLICE_GRAS = Font.fromEnum(Enum.Font.FredokaOne)
local MarketplaceVies = game:GetService("MarketplaceService")

-- Les cœurs en haut de l'écran pendant la manche
local coeurs = Instance.new("TextLabel")
coeurs.AnchorPoint = Vector2.new(0.5, 0)
coeurs.Size = UDim2.new(0, 220, 0, 40)
coeurs.Position = UDim2.new(0.5, 0, 0, 54) -- (sous la barre d'état du haut)
coeurs.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
coeurs.BackgroundTransparency = 0.3
coeurs.TextColor3 = Color3.new(1, 1, 1)
coeurs.Font = Enum.Font.FredokaOne
coeurs.TextScaled = true
coeurs.Visible = false
coeurs.ZIndex = 6
coeurs.Parent = gui
Instance.new("UICorner", coeurs).CornerRadius = UDim.new(0, 8)
local margeCoeurs = Instance.new("UIPadding")
margeCoeurs.PaddingTop = UDim.new(0, 6)
margeCoeurs.PaddingBottom = UDim.new(0, 6)
margeCoeurs.Parent = coeurs
local echelleCoeurs = Instance.new("UIScale")
echelleCoeurs.Parent = coeurs
require(ReplicatedStorage.Ecran).Placer(coeurs)
echelleCoeurs.Scale = require(ReplicatedStorage.Ecran).Facteur()
local viesAffichees = -1
local function majCoeurs()
	local vies = joueur:GetAttribute("Vies")
	coeurs.Visible = type(vies) == "number" and joueur:GetAttribute("Role") ~= nil and not joueur:GetAttribute("Depart") -- (pas sur les feux)
		and not page.Visible -- (ni sur la page d'attente : son titre est au même endroit)
	if type(vies) ~= "number" then
		viesAffichees = -1
		return
	end
	local total = (Config.Partie and Config.Partie.Vies) or 3
	coeurs.Text = string.rep("❤️", vies) .. string.rep("🖤", math.max(total - vies, 0))
	if viesAffichees ~= -1 and vies < viesAffichees then
		local f = require(ReplicatedStorage.Ecran).Facteur()
		echelleCoeurs.Scale = 1.5 * f -- une vie en moins : les cœurs « tremblent »
		TweenService:Create(echelleCoeurs, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = f }):Play()
	end
	viesAffichees = vies
end
joueur:GetAttributeChangedSignal("Vies"):Connect(majCoeurs)
joueur:GetAttributeChangedSignal("Role"):Connect(majCoeurs)
joueur:GetAttributeChangedSignal("Depart"):Connect(majCoeurs)
page:GetPropertyChangedSignal("Visible"):Connect(majCoeurs)
-- Les feux / « 3, 2, 1 » commencent : la grande carte du centre (🚓 POLICE…) s'efface pour ne pas passer dessous
joueur:GetAttributeChangedSignal("Depart"):Connect(function()
	if joueur:GetAttribute("Depart") == true then
		carte.Visible = false
	end
end)

-- L'écran du choix
local ecranChoix = Instance.new("Frame")
ecranChoix.Size = UDim2.fromScale(1, 1)
ecranChoix.BackgroundColor3 = Color3.fromRGB(40, 0, 5)
ecranChoix.BackgroundTransparency = 0.35
ecranChoix.Visible = false
ecranChoix.ZIndex = 45
ecranChoix.Parent = gui
local titreChoix = texte(ecranChoix, UDim2.new(0.8, 0, 0, 64), UDim2.new(0.1, 0, 0.18, 0), Color3.new(1, 1, 1))
titreChoix.FontFace = POLICE_GRAS
titreChoix.ZIndex = 46
local sousChoix = texte(ecranChoix, UDim2.new(0.8, 0, 0, 30), UDim2.new(0.1, 0, 0.18, 72), Color3.fromRGB(255, 200, 200), Enum.Font.FredokaOne)
sousChoix.ZIndex = 46
local coeursChoix = texte(ecranChoix, UDim2.new(0.4, 0, 0, 44), UDim2.new(0.3, 0, 0.18, 112), Color3.new(1, 1, 1))
coeursChoix.ZIndex = 46

local function grosBouton(icone: string, titre: string, sous: string, couleur: Color3, x: number): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Size = UDim2.new(0, 300, 0, 170)
	b.Position = UDim2.new(0.5, x, 0.45, 0)
	b.BackgroundColor3 = couleur
	b.Text = ""
	b.AutoButtonColor = false
	b.ZIndex = 46
	b.Parent = ecranChoix
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local bord = Instance.new("UIStroke")
	bord.Thickness = 3
	bord.Color = Color3.new(1, 1, 1)
	bord.Transparency = 0.4
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = b
	local i = texte(b, UDim2.new(1, 0, 0, 62), UDim2.new(0, 0, 0, 12), Color3.new(1, 1, 1))
	i.Text = icone
	i.ZIndex = 47
	local t = texte(b, UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 80), Color3.new(1, 1, 1))
	t.Text = titre
	t.FontFace = POLICE_GRAS
	t.ZIndex = 47
	local s = texte(b, UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 0, 122), Color3.fromRGB(240, 240, 245), Enum.Font.FredokaOne)
	s.Text = sous
	s.TextWrapped = true
	s.ZIndex = 47
	local e = Instance.new("UIScale")
	e.Parent = b
	b.MouseEnter:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1.06 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	return b, s
end
local boutonReapparaitre, sousReapparaitre = grosBouton("🔄", "RÉAPPARAÎTRE", "Gratuit", Color3.fromRGB(40, 150, 80), -170)
local boutonVengeance, sousVengeance = grosBouton("⚡", "VENGEANCE", "", Color3.fromRGB(200, 20, 40), 170)
-- L'éclair de la vengeance « pulse » pour attirer l'œil
local degradeVengeance = Instance.new("UIGradient")
degradeVengeance.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 60, 120)),
})
degradeVengeance.Rotation = 30
degradeVengeance.Parent = boutonVengeance

local choixEnCours = 0
local produitVengeance = 0
local function fermerChoix()
	choixEnCours += 1
	ecranChoix.Visible = false
end
local function montrerChoix(info)
	choixEnCours += 1
	local numero = choixEnCours
	produitVengeance = info.produit or 0
	local total = (Config.Partie and Config.Partie.Vies) or 3
	titreChoix.Text = "💥 " .. string.upper(info.par or "?") .. " T'A EU !"
	coeursChoix.Text = string.rep("❤️", info.vies or 0) .. string.rep("🖤", math.max(total - (info.vies or 0), 0))
	sousVengeance.Text = ("%s · %s perd une vie !"):format(info.prix or "R$", info.par or "?")
	ecranChoix.Visible = true
	ecranChoix.BackgroundTransparency = 1
	TweenService:Create(ecranChoix, TweenInfo.new(0.3), { BackgroundTransparency = 0.35 }):Play()
	task.spawn(function()
		local reste = info.delai or 12
		while reste > 0 and numero == choixEnCours do
			sousChoix.Text = ("Il te reste %d vie%s · choisis (%d s)"):format(info.vies or 0, if (info.vies or 0) > 1 then "s" else "", reste)
			sousReapparaitre.Text = ("Gratuit · retour en piste")
			degradeVengeance.Offset = Vector2.new(if reste % 2 == 0 then -0.3 else 0.3, 0)
			task.wait(1)
			reste -= 1
		end
		if numero == choixEnCours then
			fermerChoix() -- (le serveur nous fait revenir tout seul)
		end
	end)
end
boutonReapparaitre.Activated:Connect(function()
	fermerChoix()
	Partie:FireServer({ type = "reapparaitre" })
end)
boutonVengeance.Activated:Connect(function()
	if produitVengeance ~= 0 then
		MarketplaceVies:PromptProductPurchase(joueur, produitVengeance) -- le serveur applique la vengeance après le paiement
	else
		fermerChoix()
		Partie:FireServer({ type = "vengeance" }) -- (test gratuit dans Studio)
	end
end)
-- Si l'achat de la vengeance est confirmé, l'écran se ferme quand on revient en piste

---------------------------------------------------------------------
-- 📡 RADAR de la police + 👀 MODE SPECTATEUR quand on est éliminé
---------------------------------------------------------------------
local function modelesManche(): { Model }
	local liste = {}
	for _, nomDossier in ipairs({ "KartsJoueurs", "BotsManche" }) do
		local dossier = workspace:FindFirstChild(nomDossier)
		if dossier then
			for _, m in ipairs(dossier:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Role") and m:GetAttribute("Proprietaire") ~= joueur.UserId then
					table.insert(liste, m)
				end
			end
		end
	end
	return liste
end

local function radar(duree: number)
	local monRole = joueur:GetAttribute("Role")
	if monRole == "Fugitif" then
		ajouterAuFil("📡 Le radar de la police vous a repérés ! Bouge !", ORANGE)
		return
	end
	if monRole ~= "Police" then
		return
	end
	ajouterAuFil("📡 RADAR : les fugitifs sont visibles à travers les murs !", BLEU)
	for _, m in ipairs(modelesManche()) do
		if m:GetAttribute("Role") == "Fugitif" and not m:GetAttribute("Cache") then -- (caché : le radar ne le voit pas)
			local h = Instance.new("Highlight")
			h.FillColor = Color3.fromRGB(255, 140, 30)
			h.FillTransparency = 0.35
			h.OutlineColor = Color3.new(1, 1, 1)
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.Parent = m
			game:GetService("Debris"):AddItem(h, duree)
		end
	end
end

-- Le mode spectateur : on suit les joueurs encore en jeu, ◀ ▶ pour changer
local spectateur = false
local cibleSpectateur = 1
local cfSpectateur: CFrame? = nil
local barreSpectateur = Instance.new("Frame")
barreSpectateur.AnchorPoint = Vector2.new(0.5, 1)
barreSpectateur.Size = UDim2.new(0, 460, 0, 56)
barreSpectateur.Position = UDim2.new(0.5, 0, 1, -24)
barreSpectateur.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
barreSpectateur.BackgroundTransparency = 0.2
barreSpectateur.Visible = false
barreSpectateur.ZIndex = 8
barreSpectateur.Parent = gui
require(ReplicatedStorage.Ecran).Adapter(barreSpectateur)
Instance.new("UICorner", barreSpectateur).CornerRadius = UDim.new(0, 10)
local nomSpectateur = texte(barreSpectateur, UDim2.new(1, -130, 0, 30), UDim2.new(0, 65, 0, 13), Color3.new(1, 1, 1))
nomSpectateur.ZIndex = 9
local function flecheSpectateur(t: string, x: number, sens: number)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(48, 44)
	b.Position = UDim2.new(x, if x == 0 then 6 else -54, 0, 6)
	b.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 22
	b.Text = t
	b.ZIndex = 9
	b.Parent = barreSpectateur
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
	b.Activated:Connect(function()
		cibleSpectateur += sens
	end)
end
flecheSpectateur("◀", 0, -1)
flecheSpectateur("▶", 1, 1)

local function arreterSpectateur()
	if spectateur then
		spectateur = false
		joueur:SetAttribute("Spectateur", nil)
		barreSpectateur.Visible = false
		cfSpectateur = nil
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		if not (h and h.SeatPart) then
			camera.CameraType = Enum.CameraType.Custom -- (au volant, c'est la caméra du kart qui commande)
		end
	end
end
RunService.RenderStepped:Connect(function(dt)
	if not spectateur then
		return
	end
	-- Spectateur UNIQUEMENT si je suis éliminé dans une manche en cours : sinon on arrête tout de suite
	-- (avant, il pouvait rester allumé à la manche suivante : la caméra suivait un adversaire)
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if joueur:GetAttribute("Arrete") ~= true or joueur:GetAttribute("Role") == nil or (h and h.SeatPart) then
		arreterSpectateur()
		return
	end
	local liste = modelesManche()
	if #liste == 0 then
		nomSpectateur.Text = "👀 SPECTATEUR · en attente…"
		return
	end
	cibleSpectateur = (cibleSpectateur - 1) % #liste + 1
	local m = liste[cibleSpectateur]
	local support = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not support then
		return
	end
	local proprio = m:GetAttribute("Proprietaire")
	local pilote = proprio and Players:GetPlayerByUserId(proprio)
	nomSpectateur.Text = ("👀 %s %s"):format(if m:GetAttribute("Role") == "Police" then "🚓" else "🏃", if pilote then pilote.DisplayName else m.Name)
	local avant = Vector3.new(support.CFrame.LookVector.X, 0, support.CFrame.LookVector.Z)
	avant = if avant.Magnitude > 0.1 then avant.Unit else Vector3.new(0, 0, -1)
	local voulu = CFrame.lookAt(support.Position - avant * 16 + Vector3.new(0, 7, 0), support.Position + avant * 6)
	cfSpectateur = if cfSpectateur then cfSpectateur:Lerp(voulu, math.clamp(dt * 4, 0, 1)) else voulu
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cfSpectateur :: CFrame
end)
local function demarrerSpectateur()
	if joueur:GetAttribute("Arrete") ~= true or joueur:GetAttribute("Role") == nil then
		return -- (la manche est déjà finie, ou une nouvelle a commencé)
	end
	spectateur = true
	joueur:SetAttribute("Spectateur", true) -- (SecuriteUI arrête sa caméra d'attente)
	cfSpectateur = nil
	barreSpectateur.Visible = true
end

Partie.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.type == "etat" then
		if info.etat == "attente" then
			joueur:SetAttribute("FileN", info.joueurs or 0)
			joueur:SetAttribute("FileMin", info.min or 2)
			if joueur:GetAttribute("Role") ~= nil then
				return -- (en pleine partie, ex. Drift Battle : le bandeau montre la partie, pas la file d'attente)
			end
			texteBarre.Text = if joueur:GetAttribute("Pret")
				then ("✅ Prêt ! En attente de joueurs (%d/%d prêts)"):format(info.joueurs or 0, info.min or 2)
				else ("🏁 ENTRAÎNEMENT · Police vs Fugitifs : %d/%d dans la file · ☰ MENU pour jouer en ligne"):format(info.joueurs or 0, info.min or 2)
			texteBarre.TextColor3 = Color3.fromRGB(220, 220, 230)
		elseif info.etat == "intermission" then
			nombreBots = info.bots or 0
			comptePage.Text = if info.mode == "battle" then ("🔥 Départ dans %d s"):format(info.temps or 0) else ("🎲 Tirage au sort dans %d s"):format(info.temps or 0)
			majListe()
			local enBattle = info.mode == "battle"
			sousTitrePage.Text = if enBattle then "🔥 DRIFT BATTLE 🔥" else "🚓 POLICE  vs  FUGITIFS 🏃"
			aidePage.Text = if enBattle then "1 minute pour faire le plus de points de drift. Les plus longs drifts rapportent le plus !"
				else "Le tirage au sort décide de ton équipe. Les fugitifs partent au sud, la police au nord !"
			texteBarre.Text = if joueur:GetAttribute("Pret")
				then (if enBattle then ("🔥 DRIFT BATTLE · départ dans %d s"):format(info.temps or 0) else ("🚓 POLICE vs FUGITIFS 🏃 · tirage au sort dans %d s"):format(info.temps or 0))
				else ("🌐 Une partie en ligne commence dans %d s · ☰ MENU > JOUER EN LIGNE pour la rejoindre"):format(info.temps or 0)
				.. (if (info.bots or 0) > 0 then " · 🤖 + bot de test" else "")
			texteBarre.TextColor3 = Color3.fromRGB(255, 215, 80)
		elseif info.etat == "battle" then
			texteBarre.Text = ("🔥 DRIFT BATTLE · %s   ·   %d pts   ·   record %d"):format(formatTemps(info.temps or 0), info.monScore or 0, info.record or 0)
			texteBarre.TextColor3 = Color3.fromRGB(255, 120, 190)
		elseif info.etat == "manche" then
			texteBarre.Text = ("⏱ %s   ·   🏃 %d/%d fugitifs libres"):format(formatTemps(info.temps or 0), info.restants or 0, info.total or 0)
			texteBarre.TextColor3 = if joueur:GetAttribute("Role") == "Police" then BLEU else ORANGE
		end
	elseif info.type == "tirage" then
		-- La roulette : 🚓 / 🏃 qui défilent, puis ton équipe
		task.spawn(function()
			local d = 0.06
			for i = 1, 22 do
				local police = i % 2 == 0
				montrerCarte("TIRAGE AU SORT...", if police then "🚓 POLICE" else "🏃 FUGITIF", "", if police then BLEU else ORANGE)
				echelleCarte.Scale = require(ReplicatedStorage.Ecran).Facteur()
				task.wait(d)
				d *= 1.12
			end
			if info.equipe == "Police" then
				local np, nf = info.nbPolice or 0, info.nbFugitifs or 0
				montrerCarte(("TU ES POLICIER ! (%d policier%s contre %d fugitif%s)"):format(np, if np > 1 then "s" else "", nf, if nf > 1 then "s" else ""), "🚓 POLICE",
					"Attrape TOUS les fugitifs avant la fin du temps ! Fonce sur leur kart pour les arrêter.", BLEU, 4)
			else
				local np, nf = info.nbPolice or 0, info.nbFugitifs or 0
				montrerCarte(("TU ES FUGITIF ! (%d fugitif%s contre %d policier%s)"):format(nf, if nf > 1 then "s" else "", np, if np > 1 then "s" else ""), "🏃 FUGITIF",
					"Échappe à la police jusqu'à la fin du temps ! Ne te laisse pas coller par un kart de police.", ORANGE, 4)
			end
		end)
	elseif info.type == "battle" then
		-- Le petit titre de 2 secondes
		montrerCarte("DÉFI SOLO", "🔥 DRIFT BATTLE",
			("%d secondes pour faire le plus de points de drift !"):format(info.duree or 60),
			Color3.fromRGB(255, 90, 170), 0.9) -- (juste avant le 3, 2, 1)
	elseif info.type == "finBattle" then
		montrerCarte(if info.nouveauRecord then "🏆 NOUVEAU RECORD !" else ("Ton record : %d pts"):format(info.record or 0),
			("🔥 %d POINTS"):format(info.total or 0),
			("Meilleur drift : %d"):format(info.meilleur or 0),
			if info.nouveauRecord then Color3.fromRGB(255, 205, 70) else Color3.fromRGB(255, 90, 170), 3)
		-- La caméra reste figée sur la dernière image du drift pendant la carte du score
		-- (sinon on voyait le garage 3 s, le temps que le menu s'ouvre)
		if not DANS_UNE_PLACE_DE_JEU then
			joueur:SetAttribute("EnCeremonie", true) -- (les autres caméras et le menu attendent)
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			-- Rien d'autre par-dessus l'image figée : ni le bandeau du haut, ni « CONDUIRE (F) »
			barre.Visible = false
			game:GetService("ProximityPromptService").Enabled = false
			joueur:SetAttribute("CacherBoutons", true) -- (CONDUIRE, ⚙️ et MENU cachés)
			boutonMenu.Visible = false
		end
		task.delay(3, function()
			if not DANS_UNE_PLACE_DE_JEU then
				barre.Visible = joueur:GetAttribute("Role") ~= nil
				joueur:SetAttribute("EnCeremonie", nil)
				ouvrirMenu(true) -- retour direct au menu
				-- (les boutons restent cachés le temps que le menu s'affiche)
				task.delay(2, function()
					joueur:SetAttribute("CacherBoutons", nil)
				end)
			end
		end)
	elseif info.type == "classementMondial" then
		task.delay(3, function()
			montrerClassementMondial(info)
		end)
	elseif info.type == "info" then
		ajouterAuFil(info.texte or "", Color3.fromRGB(255, 215, 80))
	elseif info.type == "arrestation" then
		ajouterAuFil(("🚔 %s a arrêté %s !"):format(info.policier or "?", info.fugitif or "?"), BLEU)
	elseif info.type == "perdu" then
		-- D'abord l'animation d'arrestation (SecuriteUI), puis le choix
		joueur:SetAttribute("AnimArrestation", ("%s|%f"):format(tostring(info.par or "?"), os.clock()))
		task.delay(3.8, function() -- (après la cinématique, pendant le noir)
			montrerChoix(info)
		end)
	elseif info.type == "reapparu" then
		fermerChoix()
		if joueur:GetAttribute("Role") == "Fugitif" then
			ajouterAuFil(("🛡️ Protégé %d secondes : file !"):format(info.protection or 5), Color3.fromRGB(120, 220, 255))
		end
	elseif info.type == "vengeance" then
		ajouterAuFil(("⚡ VENGEANCE ! %s se venge de %s !"):format(info.par or "?", info.cible or "?"), Color3.fromRGB(255, 90, 90))
	elseif info.type == "radar" then
		radar(info.duree or 3)
	elseif info.type == "arrete" then
		fermerChoix()
		-- D'abord l'animation d'arrestation, puis la carte « PLUS DE VIES », puis le spectateur
		joueur:SetAttribute("AnimArrestation", ("%s|%f"):format(tostring(info.par or "?"), os.clock()))
		task.delay(3.8, function() -- (après la cinématique)
			montrerCarte("💀 ÉLIMINÉ PAR " .. string.upper(info.par or "LA POLICE"), "PLUS DE VIES !",
				"Tu regardes la fin de la manche en spectateur. Courage à ton équipe !", Color3.fromRGB(255, 70, 70), 4)
		end)
		task.delay(8, demarrerSpectateur)
	elseif info.type == "fin" then
		arreterSpectateur()
		-- (la carte « … GAGNENT » s'affiche seule : plus de DRIFT / joystick par-dessus jusqu'au podium)
		joueur:SetAttribute("CacherBoutons", true)
		pcall(function()
			game:GetService("GuiService").TouchControlsEnabled = false
		end)
		task.delay(12, function()
			if not joueur:GetAttribute("EnCeremonie") then
				joueur:SetAttribute("CacherBoutons", nil)
				pcall(function()
					game:GetService("GuiService").TouchControlsEnabled = true
				end)
			end
		end)
		-- Fin de la manche en ligne : après les résultats (~6 s), le serveur retire les karts.
		-- Dès que le rôle est rendu, le MENU s'ouvre tout de suite (on ne voit plus le garage).
		do
			local connexion: RBXScriptConnection? = nil
			connexion = joueur:GetAttributeChangedSignal("Role"):Connect(function()
				if joueur:GetAttribute("Role") == nil then
					if connexion then
						connexion:Disconnect()
					end
					if not fondMenu.Visible then
						ouvrirMenu(true)
					end
				end
			end)
			task.delay(20, function() -- (sécurité : on ne laisse pas l'écoute traîner)
				if connexion then
					connexion:Disconnect()
				end
			end)
		end
		local police = info.gagnant == "Police"
		local monRole = joueur:GetAttribute("Role")
		local gagne = (police and monRole == "Police") or (not police and monRole == "Fugitif")
		montrerCarte(
			if gagne then ("🏆 VICTOIRE ! +%d XP"):format(info.xp or 0) else "Dommage... la prochaine sera la bonne !",
			if police then "🚓 LA POLICE GAGNE !" else "🏃 LES FUGITIFS GAGNENT !",
			if police then "Tous les fugitifs ont été arrêtés." else "Au moins un fugitif a échappé à la police !",
			if police then BLEU else ORANGE,
			5.5
		)
		if info.classement and #info.classement > 0 then
			montrerClassement(if info.roi then ("👑 ROI DU DRIFT : %s"):format(info.roi) else "🏆 CLASSEMENT DES DRIFTS", info.classement, 5.5)
		end
	end
end)

carteChrono.Activated:Connect(function()
	-- (le script Modes demande : SOLO contre ton fantôme, ou EN LIGNE contre d'autres joueurs)
	joueur:SetAttribute("ChoixChrono", true)
end)
-- (les autres scripts peuvent fermer le menu : choix SOLO / EN LIGNE du chrono…)
joueur:GetAttributeChangedSignal("FermerMenu"):Connect(function()
	if joueur:GetAttribute("FermerMenu") then
		joueur:SetAttribute("FermerMenu", nil)
		ouvrirMenu(false)
	end
end)
carteClassement.Activated:Connect(function()
	joueur:SetAttribute("OuvrirClassement", true) -- (le script Modes ouvre la page)
end)

carteTuto.Activated:Connect(function()
	ouvrirMenu(false)
	joueur:SetAttribute("RevoirTuto", true) -- le script Tutoriel s'en occupe
end)
-- Le tuto n'est plus proposé à ceux qui l'ont déjà vu (ou passé)
carteTuto.Visible = joueur:GetAttribute("TutoFait") ~= true
joueur:GetAttributeChangedSignal("TutoFait"):Connect(function()
	carteTuto.Visible = joueur:GetAttribute("TutoFait") ~= true
end)

end -- (bloc : garde le nombre de variables du script sous la limite de Roblox)