--[[
	KartController  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : KartController

	Gère tout ce que le joueur ressent quand il conduit :
	  • la conduite et le DRIFT (glisse, 360°)
	  • le SCORE de drift : plus il est long et beau, plus il rapporte (avec étoiles ★)
	  • le SOL MOUILLÉ : ça glisse énormément + éclaboussures sur l'écran
	  • la caméra 1re personne (V), jour/nuit (N), remettre le kart droit (R)

	Commandes :
	  Avancer / reculer / tourner : flèches, ZQSD (ou WASD), manette, joystick mobile
	  Drift : Maj (Shift) — gâchette R2/L2 — bouton DRIFT sur mobile
	  Descendre du kart : Espace (saut)
	Les points de drift deviennent de l'XP : en montant de niveau, on débloque
	des karts, des couleurs et des décos au GARAGE VIP.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran")) -- (interface réduite sur les petits écrans)
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local TYPE_PLACE = Config.TypeDePlace() -- rôle de cette place (lobby, entraînement…)

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local controles = require(joueur:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()

---------------------------------------------------------------------
-- INTERFACE (créée par le code, rien à dessiner)
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MallDriftHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = joueur:WaitForChild("PlayerGui")

local function label(nom: string, parent: Instance, taille: UDim2, position: UDim2, texteTaille: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = nom
	l.Size = taille
	l.Position = position
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = texteTaille == nil
	if texteTaille then
		l.TextSize = texteTaille
	end
	l.Text = ""
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Color = Color3.fromRGB(20, 20, 30)
	contour.Parent = l
	l.Parent = parent
	return l
end

-- Lignes de vitesse sur les bords de l'écran (quand on va vite / en boost)
local lignesVitesse = Instance.new("Frame")
lignesVitesse.Name = "LignesVitesse"
lignesVitesse.Size = UDim2.fromScale(1, 1)
lignesVitesse.BackgroundTransparency = 1
lignesVitesse.ZIndex = 1
lignesVitesse.Parent = gui
local lignes = {}
do
	local alea = Random.new(7)
	for i = 1, 28 do
		local angle = (i / 28) * math.pi * 2 + alea:NextNumber(-0.08, 0.08)
		local l = Instance.new("Frame")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.BackgroundColor3 = Color3.new(1, 1, 1)
		l.BorderSizePixel = 0
		l.Rotation = math.deg(angle)
		l.BackgroundTransparency = 1
		l.Parent = lignesVitesse
		local degradeLigne = Instance.new("UIGradient")
		degradeLigne.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		degradeLigne.Parent = l
		table.insert(lignes, { cadre = l, angle = angle, phase = alea:NextNumber(0, 1), vitesse = alea:NextNumber(1.5, 3) })
	end
end
local function majLignesVitesse(force: number, dt: number)
	lignesVitesse.Visible = force > 0.02
	if not lignesVitesse.Visible then
		return
	end
	for _, l in ipairs(lignes) do
		l.phase = (l.phase + dt * l.vitesse * (0.6 + force)) % 1
		local rayon = 0.42 + l.phase * 0.35
		local cadre = l.cadre
		cadre.Position = UDim2.fromScale(0.5 + math.cos(l.angle) * rayon * 0.75, 0.5 + math.sin(l.angle) * rayon)
		cadre.Size = UDim2.new(0, 60 + 160 * force, 0, 2)
		cadre.BackgroundTransparency = 1 - force * 0.55 * math.sin(l.phase * math.pi)
	end
end

-- Flash orange au déclenchement du boost
local flashBoost = Instance.new("Frame")
flashBoost.Name = "FlashBoost"
flashBoost.Size = UDim2.fromScale(1, 1)
flashBoost.BackgroundColor3 = Color3.fromRGB(255, 180, 80)
flashBoost.BackgroundTransparency = 1
flashBoost.BorderSizePixel = 0
flashBoost.ZIndex = 2
flashBoost.Parent = gui

-- Flou de vitesse (léger, surtout pendant le boost)
local flouVitesse = Instance.new("BlurEffect")
flouVitesse.Name = "FlouVitesse"
flouVitesse.Size = 0
flouVitesse.Parent = camera

-- Écran des éclaboussures (en dessous du reste)
local ecranEau = Instance.new("Frame")
ecranEau.Name = "Eclaboussures"
ecranEau.Size = UDim2.fromScale(1, 1)
ecranEau.BackgroundTransparency = 1
ecranEau.ZIndex = 1
ecranEau.Parent = gui

local hud = Instance.new("Frame")
hud.Name = "HUD"
hud.Size = UDim2.fromScale(1, 1)
hud.BackgroundTransparency = 1
hud.ZIndex = 5
hud.Visible = false
hud.Parent = gui

-- Niveau du joueur + barre d'XP (toujours visible, en haut à gauche)
local blocNiveau = Instance.new("Frame")
blocNiveau.Name = "NiveauJoueur"
blocNiveau.Size = UDim2.new(0, 300, 0, 64)
blocNiveau.Position = UDim2.new(0, 16, 0, 56)
blocNiveau.BackgroundTransparency = 1
blocNiveau.ZIndex = 5
blocNiveau.Parent = gui
-- 📱 Téléphone / tablette : interface « jeu de course mobile » (peu d'éléments, gros, haut de l'écran libre)
local UI_TACTILE = Ecran.InterfaceTactile()
local niveauLabel = label("Niveau", blocNiveau, UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0, 0))
niveauLabel.TextXAlignment = Enum.TextXAlignment.Left
niveauLabel.TextColor3 = Color3.fromRGB(255, 215, 80)
niveauLabel.Text = "NIV. 1"
local fondBarre = Instance.new("Frame")
fondBarre.Size = UDim2.new(1, 0, 0, 12)
fondBarre.Position = UDim2.new(0, 0, 0, 32)
fondBarre.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
fondBarre.BackgroundTransparency = 0.3
fondBarre.Parent = blocNiveau
Instance.new("UICorner", fondBarre).CornerRadius = UDim.new(0.5, 0)
local barreXP = Instance.new("Frame")
barreXP.Size = UDim2.fromScale(0, 1)
barreXP.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
barreXP.Parent = fondBarre
Instance.new("UICorner", barreXP).CornerRadius = UDim.new(0.5, 0)
local xpLabel = label("XP", blocNiveau, UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 47))
xpLabel.TextXAlignment = Enum.TextXAlignment.Left
xpLabel.TextTransparency = 0.2
-- Les pièces 💰 (la monnaie du jeu)
local piecesLabel = label("Pieces", blocNiveau, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 68))
piecesLabel.TextXAlignment = Enum.TextXAlignment.Left
piecesLabel.TextColor3 = Color3.fromRGB(255, 220, 90)
piecesLabel.Text = "💰 0"

local scoreLabel = label("Score", hud, UDim2.new(0, 250, 0, 40), UDim2.new(1, -266, 0, 56)) -- (étroit : ne touche pas le chrono)
scoreLabel.TextXAlignment = Enum.TextXAlignment.Right
local meilleurLabel = label("Meilleur", hud, UDim2.new(0, 250, 0, 22), UDim2.new(1, -266, 0, 98))
meilleurLabel.TextXAlignment = Enum.TextXAlignment.Right
meilleurLabel.TextColor3 = Color3.fromRGB(255, 215, 80)

local vitesseLabel = label("Vitesse", hud, UDim2.new(0, 220, 0, 48), UDim2.new(0, 16, 1, -120))
vitesseLabel.TextXAlignment = Enum.TextXAlignment.Left
if UI_TACTILE then
	-- (téléphone / tablette : juste AU-DESSUS du bouton DRIFT, placé par les commandes tactiles)
	vitesseLabel.AnchorPoint = Vector2.new(0.5, 1)
	vitesseLabel.Size = UDim2.fromOffset(120, 28)
	vitesseLabel.TextXAlignment = Enum.TextXAlignment.Center
end

local aide = label("Aide", hud, UDim2.new(1, -32, 0, 18), UDim2.new(0, 16, 1, -30))
aide.TextXAlignment = Enum.TextXAlignment.Left
aide.TextTransparency = 0.25
aide.Text = "Maj : drift  ·  V : caméra  ·  R : redresser  ·  P : tournage  ·  MENU en haut à droite"
aide.Visible = not Ecran.Tactile() -- (sur téléphone : pas de touches clavier, et la place est prise par les boutons)

-- Le compteur de drift (au centre, en bas)
local blocDrift = Instance.new("Frame")
blocDrift.Name = "Drift"
blocDrift.AnchorPoint = Vector2.new(0.5, 1)
blocDrift.Size = UDim2.new(0, 360, 0, 130)
blocDrift.Position = UDim2.new(0.5, 0, 1, -70)
if UI_TACTILE then
	-- (téléphone : le compteur monte en haut au centre, il ne cache plus le kart ni la route)
	blocDrift.AnchorPoint = Vector2.new(0.5, 0)
	blocDrift.Position = UDim2.new(0.5, 0, 0, 58)
end
blocDrift.BackgroundTransparency = 1
blocDrift.Visible = false
blocDrift.Parent = hud
local etoilesLabel = label("Etoiles", blocDrift, UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0))
etoilesLabel.TextColor3 = Color3.fromRGB(255, 210, 40)
local pointsLabel = label("Points", blocDrift, UDim2.new(1, 0, 0, 56), UDim2.new(0, 0, 0, 40))
local comboLabel = label("Combo", blocDrift, UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 0, 98))
comboLabel.TextColor3 = Color3.fromRGB(120, 220, 255)
-- Sur un petit écran, tout est réduit (taille + position) pour que rien ne se chevauche
for _, element in ipairs((if UI_TACTILE then { scoreLabel, meilleurLabel, blocDrift } else { blocNiveau, scoreLabel, meilleurLabel, vitesseLabel, blocDrift }) :: { GuiObject }) do
	Ecran.Adapter(element)
end
-- 📱 Niveau + pièces : UNE pastille dans le coin haut droit, à gauche du bouton ☰
if UI_TACTILE then
	fondBarre.Visible = false
	xpLabel.Visible = false
	blocNiveau.Size = UDim2.fromOffset(150, 34)
	blocNiveau.AnchorPoint = Vector2.new(1, 0)
	blocNiveau.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	blocNiveau.BackgroundTransparency = 0.35
	Instance.new("UICorner", blocNiveau).CornerRadius = UDim.new(0.5, 0)
	niveauLabel.Size = UDim2.new(0.42, -8, 1, -10)
	niveauLabel.Position = UDim2.new(0, 10, 0, 5)
	piecesLabel.Size = UDim2.new(0.58, -10, 1, -10)
	piecesLabel.Position = UDim2.new(0.42, 0, 0, 5)
	local GuiServiceHUD = game:GetService("GuiService")
	local function placerNiveau()
		local _, droite = Ecran.Marges()
		local barreRoblox = GuiServiceHUD.TopbarInset
		local y = if barreRoblox.Height > 0 then barreRoblox.Min.Y + (barreRoblox.Height - 34) / 2 else 8
		-- (☰ fait 46 px, collé au bord droit avec 10 px de marge ; la pastille est juste à sa gauche)
		blocNiveau.Position = UDim2.new(1, -droite - 10 - 46 - 8, 0, math.max(4, y))
	end
	placerNiveau()
	GuiServiceHUD:GetPropertyChangedSignal("TopbarInset"):Connect(placerNiveau)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerNiveau)
end

-- Messages qui apparaissent au milieu (« SUPER DRIFT ★★ », « 360° ! »…)
local emplacementsMessages: { [number]: TextLabel } = {} -- UNE seule ligne (le nouveau remplace l'ancien)
local function message(texte: string, couleur: Color3?, duree: number?)
	-- Un seul message à la fois, petit et en haut : la route reste dégagée
	local ligne = 1
	local ancien = emplacementsMessages[1]
	if ancien and ancien.Parent then
		ancien:Destroy()
	end
	-- (sous les infos du haut, au-dessus du kart ; réduit sur téléphone)
	local f = Ecran.Facteur()
	local yLigne = 48 + 178 * f
	local m = label("Message", gui, UDim2.new(0, 440, 0, 34), UDim2.new(0.5, -220 * f, 0, yLigne))
	emplacementsMessages[ligne] = m
	m.Text = texte
	m.TextColor3 = couleur or Color3.new(1, 1, 1)
	m.ZIndex = 10
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.4
	echelle.Parent = m
	TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = f }):Play()
	task.delay(duree or 1.4, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(m, info, { TextTransparency = 1, Position = m.Position - UDim2.fromOffset(0, 30) }):Play()
		local contour = m:FindFirstChildOfClass("UIStroke")
		if contour then
			TweenService:Create(contour, info, { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		m:Destroy()
	end)
end

---------------------------------------------------------------------
-- ÉCLABOUSSURES SUR L'ÉCRAN
---------------------------------------------------------------------
local function goutte()
	local taille = math.random(50, 170)
	local g = Instance.new("Frame")
	g.Size = UDim2.fromOffset(taille, taille)
	g.Position = UDim2.new(math.random(), -taille / 2, math.random() * 0.85, -taille / 2)
	g.BackgroundColor3 = Color3.fromRGB(190, 225, 255)
	g.BackgroundTransparency = 0.55
	g.ZIndex = 2
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0.5, 0)
	coin.Parent = g
	local bord = Instance.new("UIStroke")
	bord.Color = Color3.new(1, 1, 1)
	bord.Thickness = 2
	bord.Transparency = 0.35
	bord.Parent = g
	-- petit reflet de lumière dans la goutte
	local reflet = Instance.new("Frame")
	reflet.Size = UDim2.fromScale(0.25, 0.25)
	reflet.Position = UDim2.fromScale(0.2, 0.18)
	reflet.BackgroundColor3 = Color3.new(1, 1, 1)
	reflet.BackgroundTransparency = 0.3
	reflet.ZIndex = 3
	local coin2 = Instance.new("UICorner")
	coin2.CornerRadius = UDim.new(0.5, 0)
	coin2.Parent = reflet
	reflet.Parent = g
	g.Parent = ecranEau

	-- la goutte coule vers le bas puis disparaît
	local duree = math.random(12, 22) / 10
	local info = TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(g, info, { BackgroundTransparency = 1, Position = g.Position + UDim2.fromScale(0, 0.08) }):Play()
	TweenService:Create(bord, info, { Transparency = 1 }):Play()
	TweenService:Create(reflet, info, { BackgroundTransparency = 1 }):Play()
	task.delay(duree + 0.1, function()
		g:Destroy()
	end)
end

local function grosseEclaboussure()
	-- flash bleuté + plein de gouttes
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.fromRGB(170, 215, 255)
	flash.BackgroundTransparency = 0.6
	flash.ZIndex = 1
	flash.Parent = ecranEau
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.delay(0.4, function()
		flash:Destroy()
	end)
	for _ = 1, math.random(7, 11) do
		goutte()
	end
end

---------------------------------------------------------------------
-- ÉTAT DU JEU
---------------------------------------------------------------------
local kart = nil -- { modele, chassis, stats, trails, fumees, eaux, sons }
local driftAppuye = false
local driftAppuyeAvant = false
local vitesseRotation = 0
local tempsBoost = 0
local poussee = 0 -- vitesse ajoutée d'un coup quand le boost se déclenche
local volantLisse = 0 -- le volant monte en douceur (au clavier, sinon le kart braque d'un coup)
local driftSens = 0 -- sens du drift en cours (-1 / 1), verrouillé jusqu'à la fin du drift
local driftDebut = 0 -- moment où le drift a commencé (pour une entrée progressive)
local secousseImpact = 0 -- secousse de caméra (choc, boost), qui retombe toute seule
local vitessePrecCam = 0
local accelLisse = 0
local forceBoost = 1 -- puissance du boost en cours (selon les étoiles du drift)
local derniereVitesse = 0
local etaitMouille = false
local prochaineGoutte = 0
local nuit = Lighting:GetAttribute("Nuit")
if nuit == nil then
	nuit = Config.NuitParDefaut
end

local scoreTotal, meilleurDrift = 0, 0
local drift = { actif = false, points = 0, temps = 0, rotation = 0, horsDrift = 0, combo = 1, nb360 = 0,
	chemin = 0, echantillons = {} :: { any }, prochainEch = 0, angleSens = 0, facteur = 1 }

local parametresRayon = RaycastParams.new()
parametresRayon.FilterType = Enum.RaycastFilterType.Exclude

local function nombreEtoiles(points: number): number
	local n = 0
	-- (pendant le TUTO, les étoiles viennent plus vite : le 1er boost arrive dès le 1er vrai drift)
	local facteur = if joueur:GetAttribute("EnTuto") then 0.4 else 1
	for i, seuil in ipairs(Config.Score.Etoiles) do
		if points >= seuil * facteur then
			n = i
		end
	end
	return n
end

local function texteEtoiles(n: number): string
	return string.rep("★", n) .. string.rep("☆", #Config.Score.Etoiles - n)
end

local function majScore()
	scoreLabel.Text = ("SCORE  %d"):format(scoreTotal)
	meilleurLabel.Text = ("RECORD  %d"):format(meilleurDrift)
end
majScore()

-- Profil envoyé par le serveur (niveau, XP, record)
local function afficherProfil(profil, niveauGagne: number?)
	if type(profil) ~= "table" then
		return
	end
	niveauLabel.Text = ("NIV. %d"):format(profil.Niveau)
	local avant = tonumber((piecesLabel.Text:gsub("[^%d]", ""))) or 0
	piecesLabel.Text = ("💰 %d"):format(profil.Pieces or 0)
	if (profil.Pieces or 0) > avant then
		-- petite animation quand on gagne des pièces
		local echelle = piecesLabel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		echelle.Parent = piecesLabel
		echelle.Scale = 1.3
		TweenService:Create(echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local pleinNiveau = profil.Niveau >= Config.NiveauMax
	xpLabel.Text = if pleinNiveau then "NIVEAU MAX !" else ("%d / %d XP"):format(profil.XPDansNiveau, profil.XPRequis)
	local ratio = if pleinNiveau then 1 else math.clamp(profil.XPDansNiveau / profil.XPRequis, 0, 1)
	TweenService:Create(barreXP, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(ratio, 1) }):Play()
	meilleurDrift = math.max(meilleurDrift, profil.Record or 0)
	majScore()
	if niveauGagne then
		message(("NIVEAU %d ! 🎉"):format(niveauGagne), Color3.fromRGB(255, 215, 80), 2.5)
		task.delay(0.8, function()
			message("Nouveautés au GARAGE VIP !", Color3.fromRGB(200, 150, 255), 2)
		end)
	end
end
remotes:WaitForChild("ProfilMisAJour", 120).OnClientEvent:Connect(afficherProfil)
task.spawn(function()
	afficherProfil(remotes:WaitForChild("ObtenirProfil", 120):InvokeServer())
	-- (au lobby, c'est le menu qui accueille le joueur : pas de conseils en plus)
end)

local function vers(valeur: number, cible: number, pas: number): number
	if valeur < cible then
		return math.min(valeur + pas, cible)
	end
	return math.max(valeur - pas, cible)
end

---------------------------------------------------------------------
-- DRIFT : début / fin / score
---------------------------------------------------------------------
local function terminerDrift(reussi: boolean)
	local points = math.floor(drift.points)
	if reussi and points >= Config.Score.Minimum then
		local etoiles = nombreEtoiles(points)
		scoreTotal += points
		if points > meilleurDrift then
			meilleurDrift = points
		end
		remotes.DriftTermine:FireServer(points) -- le serveur transforme les points en XP
		local titres = { [0] = "PETIT DRIFT", "JOLI DRIFT", "SUPER DRIFT", "DRIFT DE LÉGENDE" }
		local couleurs = { [0] = Color3.new(1, 1, 1), Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 215, 60), Color3.fromRGB(255, 120, 220) }
		local titre = titres[math.min(etoiles, 3)]
		if etoiles > 0 then -- (les petits drifts comptent sans texte à l'écran : moins de bazar)
			message(("%s %s  +%d"):format(titre, texteEtoiles(etoiles), points), couleurs[math.min(etoiles, 3)], 1.3)
		end
		-- Un beau drift = un BOOST (plus il y a d'étoiles, plus il est fort)
		-- BOOST PROGRESSIF : plus le drift est puissant, plus le boost est long et fort
		local bp = Config.Score.BoostProgressif or {}
		local puissance = math.clamp(points / Config.Score.Etoiles[3], 0.05, bp.PuissanceMax or 2)
		local reglageBoost = {
			Duree = (bp.DureeMin or 0.5) + (bp.DureeParPuissance or 1.9) * puissance,
			Force = (bp.ForceMin or 0.4) + (bp.ForceParPuissance or 1) * puissance,
		}
		if reglageBoost then
			-- La police te poursuit ? Boost d'évasion !
			local poursuivi = joueur:GetAttribute("Poursuivi") == true or joueur:GetAttribute("Role") == "Fugitif"
			local multiplicateur = if poursuivi then (Config.Score.BoostEvasion or 1.5) else 1
			tempsBoost = reglageBoost.Duree * (if poursuivi then 1.2 else 1)
			if kart.sons.boost then
				kart.sons.boost.Volume = math.clamp(0.35 + 0.3 * puissance, 0.35, 0.8) -- (plus fort si gros boost)
				kart.sons.boost.TimePosition = 0
				kart.sons.boost:Play()
			end
			poussee = (bp.PousseeMin or 4) + (bp.PousseeParPuissance or 10) * puissance -- (coup de pied, selon la puissance)
			-- Flammes et lumière plus grosses avec un boost puissant
			local taille = 0.6 + 0.6 * puissance
			for _, f in ipairs(kart.flammes or {}) do
				(f :: ParticleEmitter).Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, taille), NumberSequenceKeypoint.new(1, 0.1) })
			end
			for _, l in ipairs(kart.lumieresBoost or {}) do
				(l :: PointLight).Brightness = 2 + 2 * puissance
			end
			secousseImpact = math.max(secousseImpact, 0.2 + 0.2 * puissance) -- (secousse selon la puissance)
			-- FLASH : l'écran s'illumine d'un coup, puis s'efface
			flashBoost.BackgroundTransparency = math.clamp(0.88 - 0.1 * puissance, 0.68, 0.88)
			TweenService:Create(flashBoost, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
			if not joueur:GetAttribute("GraphismesLegers") then
				flouVitesse.Size = 2 + puissance -- (petit coup de flou, qui retombe tout de suite)
			end
			camera.FieldOfView += 3 + 3 * puissance -- (le champ de vision « claque »)
			joueur:SetAttribute("TutoBoost", os.clock()) -- (pour le tuto)
			forceBoost = reglageBoost.Force * multiplicateur
			-- (pas de texte pour le boost : le flash, les flammes et le compteur suffisent)
		end
		majScore()
	elseif not reussi and points > 0 then
		message(("OUPS ! DRIFT PERDU  -%d"):format(points), Color3.fromRGB(255, 90, 90), 1)
	end
	if points > 0 then
		joueur:SetAttribute("TutoDriftFini", os.clock()) -- (pour le tuto : un drift relâché)
	end
	drift.actif = false
	drift.points, drift.temps, drift.rotation, drift.horsDrift, drift.combo, drift.nb360 = 0, 0, 0, 0, 1, 0
	drift.chemin, drift.echantillons, drift.prochainEch, drift.angleSens, drift.facteur = 0, {}, 0, 0, 1
	blocDrift.Visible = false
	joueur:SetAttribute("TutoDriftPoints", 0)
end

---------------------------------------------------------------------
-- ENTRER / SORTIR DU KART
---------------------------------------------------------------------
local function effets(nomEffet: string): { Instance }
	local liste = {}
	for _, d in ipairs(kart.chassis:GetDescendants()) do
		if d.Name == nomEffet then
			table.insert(liste, d)
		end
	end
	return liste
end

local function creerSon(id: string, boucle: boolean): Sound?
	if id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = boucle
	s.Volume = if boucle then 0 else 0.5
	s.RollOffMinDistance = 15 -- (volume stable autour du kart, quelle que soit la caméra)
	s.SoundGroup = Config.GroupeSon("Effets") -- (volume réglable dans ⚙️ RÉGLAGES)
	s.Parent = kart.chassis
	if boucle then
		-- On boucle seulement le MILIEU de l'enregistrement : pas de silence ni de
		-- « voiture qui arrive / repart » au début et à la fin → son continu, sans trou.
		local function region()
			if s.TimeLength > 2 then
				s.PlaybackRegionsEnabled = true
				s.LoopRegion = NumberRange.new(s.TimeLength * 0.15, s.TimeLength * 0.8)
				if s.TimePosition < s.TimeLength * 0.15 then
					s.TimePosition = s.TimeLength * (0.15 + 0.4 * math.random())
				end
			end
		end
		s.Loaded:Connect(region)
		if s.IsLoaded then
			region()
		end
		-- Les boucles tournent EN PERMANENCE (volume 0 au repos) : quand le drift ou
		-- l'accélération commence, le son est déjà là → parfaitement synchro avec l'image.
		s:Play()
	end
	return s
end

local function actionDrift(_, etat: Enum.UserInputState)
	driftAppuye = etat == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end

---------------------------------------------------------------------
-- CAMÉRA AUTOMATIQUE : elle se place toute seule derrière le kart
-- et tourne avec lui (plus besoin du clic droit).
-- V = alterner entre la « GoPro » (sur la poitrine du pilote, comme les
-- vidéos TikTok) et la vue « derrière le kart »
---------------------------------------------------------------------
local modeCamera = Config.Camera.VueParDefaut or "gopro" -- "gopro" ou "derriere"

-- Séquence de départ : survol de la map (~3 s), la caméra plonge derrière ton
-- kart sur la ligne de départ, puis feux 3, 2, 1, PARTEZ !
local DUREE_SURVOL = 3
local DUREE_PLONGEE = 0.9
local DUREE_ANIM_DEPART = DUREE_SURVOL + DUREE_PLONGEE
-- Les survols possibles (un au hasard à chaque départ) : de -> vers, en regardant "cible"
local SURVOLS = {
	{ nom = "LA FONTAINE", de = Vector3.new(-34, 13, -62), vers = Vector3.new(32, 9, -22), cible = Vector3.new(0, 6, 0) },
	{ nom = "L'AQUARIUM GÉANT", de = Vector3.new(-45, 10, -137), vers = Vector3.new(45, 10, -137), cible = Vector3.new(0, 9, -158) },
	{ nom = "LES BOUTIQUES", de = Vector3.new(-195, 8, 0), vers = Vector3.new(-90, 6, 0), cible = Vector3.new(-40, 4, 0) },
	{ nom = "LE FOOD COURT", de = Vector3.new(-118, 11, 30), vers = Vector3.new(-150, 8, 108), cible = Vector3.new(-136, 3, 72) },
	{ nom = "LES SOLDES", de = Vector3.new(190, 9, -8), vers = Vector3.new(95, 6, 6), cible = Vector3.new(40, 4, 0) },
}
type Depart = { debut: number, etape: number, survol: { [string]: any }, finSurvol: CFrame?, court: boolean }
local depart: Depart? = nil
local departsJoues: { [Instance]: boolean } = {}
local dernierRestePolice = -1

-- Les feux à l'écran (3 grosses lumières en haut au centre)
local blocFeux = Instance.new("Frame")
blocFeux.AnchorPoint = Vector2.new(0.5, 0)
blocFeux.Size = UDim2.new(0, 330, 0, 120)
blocFeux.Position = UDim2.new(0.5, 0, 0.135, 0) -- (sous les barres du haut et les cœurs)
blocFeux.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
blocFeux.BackgroundTransparency = 0.15
blocFeux.Visible = false
blocFeux.ZIndex = 11
blocFeux.Parent = gui
Instance.new("UICorner", blocFeux).CornerRadius = UDim.new(0, 18)
local feuxEcran = {}
for i = 1, 3 do
	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, 90, 0, 90)
	f.Position = UDim2.new(0, 15 + (i - 1) * 105, 0, 15)
	f.BackgroundColor3 = Color3.fromRGB(60, 15, 15)
	f.ZIndex = 12
	f.Parent = blocFeux
	Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
	feuxEcran[i] = f
end
local chiffreDepart = Instance.new("TextLabel")
chiffreDepart.AnchorPoint = Vector2.new(0.5, 0.5)
chiffreDepart.Size = UDim2.new(0, 500, 0, 130)
chiffreDepart.Position = UDim2.fromScale(0.5, 0.48)
chiffreDepart.BackgroundTransparency = 1
chiffreDepart.Font = Enum.Font.FredokaOne
chiffreDepart.TextScaled = true
chiffreDepart.TextColor3 = Color3.new(1, 1, 1)
chiffreDepart.Text = ""
chiffreDepart.ZIndex = 12
local contourChiffre = Instance.new("UIStroke")
contourChiffre.Thickness = 4
contourChiffre.Color = Color3.fromRGB(15, 15, 20)
contourChiffre.Parent = chiffreDepart
chiffreDepart.Parent = gui
local echelleChiffre = Instance.new("UIScale")
echelleChiffre.Parent = chiffreDepart
Ecran.Adapter(blocFeux)
-- Pendant le compte à rebours : les autres scripts cachent ce qui gênerait les feux
-- (cœurs, barre de la sécurité, « !! », panneau du chrono) ; ici, le niveau en haut à gauche
-- Pendant le TUTO : seulement l'essentiel (pas de niveau, de pièces, de score ni d'aide clavier)
local function majInfosHUD()
	local tuto = joueur:GetAttribute("EnTuto") == true
	-- (pas de niveau / XP / pièces par-dessus le menu d'accueil : le menu a les siens, à droite)
	local hudPartie = joueur.PlayerGui:FindFirstChild("PartieHUD")
	local menuOuvert = hudPartie and hudPartie:FindFirstChild("Menu")
	local surMenu = (menuOuvert ~= nil and (menuOuvert :: GuiObject).Visible) or joueur:GetAttribute("MenuGarage") == true
	local finPartie = joueur:GetAttribute("CacherBoutons") == true or joueur:GetAttribute("EnCeremonie") == true
	-- (pas par-dessus la page d'attente de Police vs Fugitifs : son titre est au même endroit)
	local pageAttente = hudPartie and hudPartie:FindFirstChild("PageAttente")
	local surAttente = pageAttente ~= nil and (pageAttente :: GuiObject).Visible
	blocNiveau.Visible = not blocFeux.Visible and not tuto and not surMenu and not finPartie and not surAttente
		and not (UI_TACTILE and joueur:GetAttribute("Role") ~= nil) -- (📱 en partie : le haut reste libre)
	scoreLabel.Visible = not tuto
	meilleurLabel.Visible = not tuto
	aide.Visible = not tuto and not Ecran.Tactile()
	-- (pendant une partie, le bouton MENU est caché : l'aide n'en parle donc pas)
	aide.Text = if joueur:GetAttribute("Role") ~= nil
		then "Maj : drift  ·  V : caméra  ·  R : redresser  ·  P : tournage"
		else "Maj : drift  ·  V : caméra  ·  R : redresser  ·  P : tournage  ·  MENU en haut à droite"
end
joueur:GetAttributeChangedSignal("EnTuto"):Connect(majInfosHUD)
joueur:GetAttributeChangedSignal("MenuGarage"):Connect(majInfosHUD)
joueur:GetAttributeChangedSignal("CacherBoutons"):Connect(majInfosHUD) -- (carte du score de fin)
joueur:GetAttributeChangedSignal("Role"):Connect(majInfosHUD)
joueur:GetAttributeChangedSignal("EnCeremonie"):Connect(majInfosHUD)
task.spawn(function()
	local menuAccueil = joueur.PlayerGui:WaitForChild("PartieHUD", 30)
	menuAccueil = menuAccueil and menuAccueil:WaitForChild("Menu", 30)
	if menuAccueil then
		menuAccueil:GetPropertyChangedSignal("Visible"):Connect(majInfosHUD)
		majInfosHUD()
	end
	local pageAttente = joueur.PlayerGui:FindFirstChild("PartieHUD")
	pageAttente = pageAttente and pageAttente:WaitForChild("PageAttente", 30)
	if pageAttente then
		pageAttente:GetPropertyChangedSignal("Visible"):Connect(majInfosHUD)
	end
end)
-- Partie quittée (🏠) ou finie pendant « 🚓 DÉPART DANS … » : le texte ne doit pas rester à l'écran
joueur:GetAttributeChangedSignal("Role"):Connect(function()
	if joueur:GetAttribute("Role") == nil and string.find(chiffreDepart.Text, "🚓", 1, true) then
		dernierRestePolice = -1
		chiffreDepart.Text = ""
	end
end)
blocFeux:GetPropertyChangedSignal("Visible"):Connect(function()
	joueur:SetAttribute("Depart", blocFeux.Visible)
	majInfosHUD()
end)
-- Un seul texte au centre à la fois : pendant « 3, 2, 1 » ou une grande carte (tirage,
-- fin de manche…), les petits messages se cachent au lieu de passer dessous / dessus
RunService.RenderStepped:Connect(function()
	local centreOccupe = (chiffreDepart.Text ~= "" and chiffreDepart.TextTransparency < 0.9) or joueur:GetAttribute("CarteCentrale") == true
	for _, m in pairs(emplacementsMessages) do
		if m.Parent then
			m.Visible = not centreOccupe
		end
	end
end)

local noirDepart = Instance.new("Frame")
noirDepart.Size = UDim2.fromScale(1, 1)
noirDepart.BackgroundColor3 = Color3.new(0, 0, 0)
noirDepart.BackgroundTransparency = 1
noirDepart.ZIndex = 20
noirDepart.Parent = gui

-- Les vrais feux du portique (dans le mall), allumés seulement chez toi
local function feuxPortique(): { BasePart }
	local liste = {}
	local carte = workspace:FindFirstChild("GoldenMall")
	local ligne = carte and carte:FindFirstChild("LigneDepart")
	if ligne then
		for i = 1, 3 do
			local f = ligne:FindFirstChild("Feu" .. i)
			if f then
				table.insert(liste, f :: BasePart)
			end
		end
	end
	return liste
end

local ROUGE_FEU = Color3.fromRGB(255, 40, 40)
local VERT_FEU = Color3.fromRGB(40, 255, 90)
local ETEINT = Color3.fromRGB(60, 15, 15)
local function allumerFeux(nombreRouges: number, vert: boolean)
	local portique = feuxPortique()
	for i = 1, 3 do
		local couleur = if vert then VERT_FEU elseif i <= nombreRouges then ROUGE_FEU else ETEINT
		feuxEcran[i].BackgroundColor3 = couleur
		if portique[i] then
			portique[i].Color = couleur
		end
	end
end

local function afficherChiffre(texte: string, couleur: Color3)
	chiffreDepart.Text = texte
	chiffreDepart.TextColor3 = couleur
	chiffreDepart.TextTransparency = 0
	contourChiffre.Transparency = 0
	local f = Ecran.Facteur()
	echelleChiffre.Scale = 1.8 * f
	TweenService:Create(echelleChiffre, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = f }):Play()
end

local bandesCinema = {}
for _, haut in ipairs({ true, false }) do
	local b = Instance.new("Frame")
	b.Size = UDim2.new(1, 0, 0.11, 0)
	b.Position = if haut then UDim2.fromScale(0, -0.12) else UDim2.fromScale(0, 1.01)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BorderSizePixel = 0
	b.ZIndex = 9
	b.Parent = gui
	table.insert(bandesCinema, { cadre = b, haut = haut })
end
local function afficherBandes(visible: boolean)
	for _, b in ipairs(bandesCinema) do
		local cible = if visible then (if b.haut then UDim2.fromScale(0, 0) else UDim2.fromScale(0, 0.89))
			else (if b.haut then UDim2.fromScale(0, -0.12) else UDim2.fromScale(0, 1.01))
		TweenService:Create(b.cadre, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Position = cible }):Play()
	end
end
local directionCamera = Vector3.new(0, 0, -1)
local rayonCamera = RaycastParams.new()
rayonCamera.FilterType = Enum.RaycastFilterType.Exclude

-- En vue GoPro, on cache la tête et le buste (la caméra est dessus) mais on
-- garde les bras et les jambes visibles, comme dans les vraies vidéos.
local PARTIES_CACHEES = { Head = true, UpperTorso = true, Torso = true, HumanoidRootPart = true }
local function cacherPilote(cacher: boolean)
	local perso = joueur.Character
	if not perso then
		return
	end
	for _, p in ipairs(perso:GetDescendants()) do
		if p:IsA("BasePart") then
			local aCacher = PARTIES_CACHEES[p.Name] or p:FindFirstAncestorOfClass("Accessory") ~= nil
			p.LocalTransparencyModifier = (cacher and aCacher) and 1 or 0
		elseif p:IsA("Decal") then
			p.LocalTransparencyModifier = cacher and 1 or 0
		end
	end
end

local function mettreAJourCamera(dt: number)
	if not kart or not kart.chassis.Parent then
		return
	end
	local ch = kart.chassis
	local reglages = Config.Camera
	local avant = Vector3.new(ch.CFrame.LookVector.X, 0, ch.CFrame.LookVector.Z)
	if avant.Magnitude < 0.1 then
		return
	end
	avant = avant.Unit

	if depart and not depart.court and os.clock() - depart.debut < DUREE_ANIM_DEPART then
		cacherPilote(false)
		local t = os.clock() - depart.debut
		local s = depart.survol
		if t < DUREE_SURVOL then
			-- 1) Survol d'un coin de la map
			local a = t / DUREE_SURVOL
			a = a * a * (3 - 2 * a)
			local cf = CFrame.lookAt(s.de:Lerp(s.vers, a), s.cible)
			depart.finSurvol = cf
			camera.CFrame = cf
		else
			-- 2) La caméra plonge derrière ton kart, sur la ligne de départ
			local a = math.clamp((t - DUREE_SURVOL) / DUREE_PLONGEE, 0, 1)
			a = a * a * (3 - 2 * a)
			local derriere = CFrame.lookAt(ch.Position - avant * 12 + Vector3.new(0, 4.5, 0), ch.Position + avant * 8 + Vector3.new(0, 2, 0))
			camera.CFrame = (depart.finSurvol or derriere):Lerp(derriere, a)
		end
		return
	end

	if modeCamera == "gopro" then
		cacherPilote(true)
		-- GoPro fixée sur la poitrine : on voit le volant, les mains, les jambes et le sol
		local vitesseG = Vector3.new(ch.AssemblyLinearVelocity.X, 0, ch.AssemblyLinearVelocity.Z)
		local glisse = vitesseG:Dot(Vector3.new(-avant.Z, 0, avant.X)) -- vitesse sur le côté
		local inclinaison = math.clamp(-glisse * 0.006, -0.12, 0.12) -- la caméra penche dans les drifts
		local tremble = math.clamp(vitesseG.Magnitude, 0, 80) * 0.0009
		local secousse = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * tremble
		local plat = CFrame.lookAt(ch.Position, ch.Position + avant)
		local oeil = plat * CFrame.new(0, 2.9, 0.15) + secousse
		camera.CFrame = CFrame.lookAt(oeil.Position, (plat * CFrame.new(0, 0.2, -7)).Position) * CFrame.Angles(0, 0, inclinaison)
		return
	end

	-- Direction suivie : surtout l'avant du kart, un peu le sens de la glisse (on voit le drift)
	local vel = Vector3.new(ch.AssemblyLinearVelocity.X, 0, ch.AssemblyLinearVelocity.Z)
	local cible = avant
	if vel.Magnitude > 8 then
		local sens = if vel:Dot(avant) < 0 then avant else vel.Unit
		cible = (avant * (1 - reglages.SuiviGlisse) + sens * reglages.SuiviGlisse)
		if cible.Magnitude < 0.1 then
			cible = avant
		end
		cible = cible.Unit
	end
	local lissage = 1 - math.exp(-reglages.Souplesse * dt)
	local nouvelle = directionCamera:Lerp(cible, lissage)
	if nouvelle.Magnitude > 0.1 then
		directionCamera = nouvelle.Unit
	end

	local vitesse = vel.Magnitude
	-- Recul à l'accélération / rapprochement au freinage (lissé)
	local accel = (vitesse - vitessePrecCam) / math.max(dt, 1 / 240)
	vitessePrecCam = vitesse
	accelLisse += (math.clamp(accel, -60, 60) - accelLisse) * math.clamp(dt * 3, 0, 1)
	local distance = reglages.Distance + math.clamp(vitesse, 0, 70) * 0.03 + math.clamp(accelLisse * (reglages.ReculAcceleration or 0.03), -1, 1.5)
	local pivot = ch.Position + Vector3.new(0, 2.5, 0)
	-- (hauteur fixe : on voit bien la piste devant, même à pleine vitesse)
	local hauteur = reglages.Hauteur
	local voulu = ch.Position - directionCamera * distance + Vector3.new(0, hauteur, 0)
	-- Si un mur est entre le kart et la caméra, on rapproche la caméra
	rayonCamera.FilterDescendantsInstances = { kart.modele, joueur.Character }
	local obstacle = workspace:Raycast(pivot, voulu - pivot, rayonCamera)
	if obstacle and obstacle.Instance.CanCollide then
		voulu = obstacle.Position + (pivot - voulu).Unit * 1
	end
	-- Réalisme : la caméra penche un peu dans les drifts et tremble pendant le boost
	local glisseCam = vel:Dot(Vector3.new(-directionCamera.Z, 0, directionCamera.X))
	local roulis = math.clamp(-glisseCam * (reglages.RoulisDrift or 0.005), -0.12, 0.12)
	-- Tremblements : un peu à pleine vitesse, plus au boost, beaucoup aux chocs
	secousseImpact = math.max(secousseImpact - dt * 1.8, 0)
	local force = math.clamp((vitesse - 40) / 30, 0, 1) * (reglages.TremblementVitesse or 0.05)
		+ (if tempsBoost > 0 then (reglages.TremblementBoost or 0.3) else 0)
		+ secousseImpact * 0.9
	local secousse = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * force
	camera.CFrame = CFrame.lookAt(voulu + secousse, ch.Position + directionCamera * 6 + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, roulis)
end

local function demarrerCamera()
	if kart then
		local lv = kart.chassis.CFrame.LookVector
		directionCamera = Vector3.new(lv.X, 0, lv.Z).Unit
	end
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:UnbindFromRenderStep("MallDriftCamera")
	RunService:BindToRenderStep("MallDriftCamera", Enum.RenderPriority.Camera.Value + 1, mettreAJourCamera)
end

local function arreterCamera()
	RunService:UnbindFromRenderStep("MallDriftCamera")
	cacherPilote(false)
	camera.CameraType = Enum.CameraType.Custom
end

local function actionCamera(_, etat: Enum.UserInputState)
	if etat == Enum.UserInputState.Begin then
		modeCamera = if modeCamera == "derriere" then "gopro" else "derriere"
		if modeCamera == "derriere" then
			cacherPilote(false)
		end
		message(if modeCamera == "gopro" then "*CAMÉRA GOPRO* 🎥" else "*VUE ARRIÈRE* 🎥", Color3.new(1, 1, 1), 0.8)
	end
	return Enum.ContextActionResult.Sink
end

local function actionNuit(_, etat: Enum.UserInputState)
	if etat == Enum.UserInputState.Begin then
		-- N : nuit → jour → cycle automatique (le script CarteVivante applique l'ambiance)
		local force = joueur:GetAttribute("AmbianceForcee")
		local suivant = if force == nil then "nuit" elseif force == "nuit" then "jour" else nil
		joueur:SetAttribute("AmbianceForcee", suivant)
		nuit = suivant == "nuit"
		message(if suivant == "nuit" then "MODE NUIT 🌙" elseif suivant == "jour" then "MODE JOUR ☀️" else "CYCLE JOUR / NUIT 🌗", Color3.new(1, 1, 1), 1)
	end
	return Enum.ContextActionResult.Sink
end

local function actionRedresser(_, etat: Enum.UserInputState)
	if etat == Enum.UserInputState.Begin and kart then
		local ch = kart.chassis
		local regard = Vector3.new(ch.CFrame.LookVector.X, 0, ch.CFrame.LookVector.Z)
		if regard.Magnitude < 0.1 then
			regard = Vector3.new(0, 0, -1)
		end
		local pos = ch.Position + Vector3.new(0, 3, 0)
		ch.AssemblyLinearVelocity = Vector3.zero
		ch.AssemblyAngularVelocity = Vector3.zero
		ch.CFrame = CFrame.lookAt(pos, pos + regard.Unit)
	end
	return Enum.ContextActionResult.Sink
end

-- Bouton « Réinitialiser » de Roblox en course (script Reinitialiser) : on redresse le kart
joueur:GetAttributeChangedSignal("DemandeRedresser"):Connect(function()
	if joueur:GetAttribute("DemandeRedresser") then
		actionRedresser(nil, Enum.UserInputState.Begin)
	end
end)

---------------------------------------------------------------------
-- BOUTON « CONDUIRE » : toujours visible quand on est à pied.
-- Le kart apparaît sous toi et tu es assis dedans automatiquement.
---------------------------------------------------------------------
local boutonConduire = Instance.new("TextButton")
boutonConduire.Name = "Conduire"
boutonConduire.AnchorPoint = Vector2.new(0.5, 1)
boutonConduire.Size = UDim2.new(0, 260, 0, 64)
boutonConduire.Position = UDim2.new(0.5, 0, 1, -40)
boutonConduire.BackgroundColor3 = Color3.fromRGB(255, 190, 40)
boutonConduire.TextColor3 = Color3.fromRGB(25, 25, 30)
boutonConduire.Font = Enum.Font.FredokaOne
boutonConduire.TextScaled = true
boutonConduire.Text = "🏎️ CONDUIRE  (F)"
boutonConduire.ZIndex = 8
boutonConduire.Parent = gui
Instance.new("UICorner", boutonConduire).CornerRadius = UDim.new(0, 14)
local contourBouton = Instance.new("UIStroke")
contourBouton.Thickness = 3
contourBouton.Color = Color3.new(1, 1, 1)
contourBouton.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
contourBouton.Parent = boutonConduire
local margeBouton = Instance.new("UIPadding")
margeBouton.PaddingTop = UDim.new(0, 10)
margeBouton.PaddingBottom = UDim.new(0, 10)
margeBouton.Parent = boutonConduire

-- Le bouton CONDUIRE n'apparaît jamais par-dessus le menu (ni le garage)
local function menuAffiche(): boolean
	local hudPartie = joueur.PlayerGui:FindFirstChild("PartieHUD")
	local menu = hudPartie and hudPartie:FindFirstChild("Menu")
	local pageReglages = joueur.PlayerGui:FindFirstChild("PageReglages") :: ScreenGui?
	return (menu ~= nil and (menu :: GuiObject).Visible) or joueur:GetAttribute("MenuGarage") == true
		or (pageReglages ~= nil and pageReglages.Enabled) -- (⚙️ réglages ouverts en jeu : pas d'accélération auto, boutons cachés)
		or joueur:GetAttribute("EnTuto") == true or joueur:GetAttribute("TutoFait") == false -- (tuto en cours / à venir)
end
-- Le bouton CONDUIRE (F) : en plus du menu, jamais pendant une partie en ligne
-- (recherche, écran de chargement, attente du groupe, manche : c'est le serveur qui donne le kart)
local function conduireInterdit(): boolean
	local hudPartie = joueur.PlayerGui:FindFirstChild("PartieHUD")
	local chargement = hudPartie and hudPartie:FindFirstChild("EcranVoyage")
	return menuAffiche()
		or joueur:GetAttribute("Pret") == true or joueur:GetAttribute("PartieTrouvee") ~= nil
		or joueur:GetAttribute("EnSalle") == true or joueur:GetAttribute("Role") ~= nil
		or joueur:GetAttribute("EnCeremonie") == true or joueur:GetAttribute("CacherBoutons") == true -- (fin de partie / podium)
		or (chargement ~= nil and (chargement :: GuiObject).Visible)
end
local function demanderKart()
	if kart or not joueur:GetAttribute("IntroFinie") or joueur:GetAttribute("MenuGarage") or joueur:GetAttribute("EnSalle") or conduireInterdit() then
		return -- pas pendant l'intro, le menu du garage ou la page d'attente
	end
	boutonConduire.Text = "⏳ ..."
	remotes.SortirKart:FireServer()
	task.delay(1.5, function()
		boutonConduire.Text = "🏎️ CONDUIRE  (F)"
	end)
end
boutonConduire.Activated:Connect(demanderKart)

local conduireDisponible = false
task.spawn(function()
	while true do
		task.wait(0.2)
		boutonConduire.Visible = conduireDisponible and not conduireInterdit()
	end
end)
local function activerToucheConduire(actif: boolean)
	if TYPE_PLACE == "Lobby" then
		actif = false -- dans le lobby, on choisit son mode dans le menu (pas de kart)
	end
	conduireDisponible = actif
	boutonConduire.Visible = actif and not conduireInterdit()
	if actif then
		ContextActionService:BindAction("MallDrift_Conduire", function(_, etat)
			if etat == Enum.UserInputState.Begin then
				demanderKart()
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	else
		ContextActionService:UnbindAction("MallDrift_Conduire")
	end
end
activerToucheConduire(true)

-- 📱 État des commandes tactiles (lu par la conduite à chaque image)
local tactile = { volant = 0, gaz = false, frein = false, geste = false, driftBascule = false, braquageFort = 0 }
local gazDemande = 0 -- (dernière accélération voulue par le joueur, lue par la pilule « COINCÉ ? »)
local function modeTactile(): string
	local m = joueur:GetAttribute("ModeTactile")
	return if m == "fleches" or m == "volant" or m == "inclinaison" then m else "joystick"
end

---------------------------------------------------------------------
-- 📱 COMMANDES TACTILES (téléphone / tablette)
--   Joystick Roblox à gauche (accélérer + tourner), et à droite :
--   un GRAND bouton DRIFT sous le pouce, CAM à sa gauche, ↺ (redresser) au-dessus.
--   Taille selon l'écran, placés dans la zone sûre (jamais sous l'encoche),
--   le bouton SAUTER de Roblox est caché en kart (il était sous le pouce).
---------------------------------------------------------------------
do
	local tactileGui = Instance.new("ScreenGui")
	tactileGui.Name = "CommandesTactiles"
	tactileGui.ResetOnSpawn = false
	tactileGui.IgnoreGuiInset = true
	tactileGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	tactileGui.DisplayOrder = 5
	tactileGui.Enabled = false
	tactileGui.Parent = gui.Parent

	local function rond(nom: string, texte: string, couleur: Color3): TextButton
		local b = Instance.new("TextButton")
		b.Name = nom
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.BackgroundColor3 = couleur
		b.BackgroundTransparency = 0.15
		b.AutoButtonColor = false
		b.Font = Enum.Font.FredokaOne
		b.TextScaled = true
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Text = texte
		b.Parent = tactileGui
		Instance.new("UICorner", b).CornerRadius = UDim.new(0.5, 0)
		local bord = Instance.new("UIStroke")
		bord.Name = "Bord"
		bord.Thickness = 3
		bord.Color = Color3.new(1, 1, 1)
		bord.Transparency = 0.25
		bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bord.Parent = b
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0.24, 0)
		marge.PaddingBottom = UDim.new(0.24, 0)
		marge.PaddingLeft = UDim.new(0.12, 0)
		marge.PaddingRight = UDim.new(0.12, 0)
		marge.Parent = b
		return b
	end
	local boutonDrift = rond("Drift", "DRIFT", Color3.fromRGB(235, 40, 55))
	local boutonCam = rond("Camera", "🎥", Color3.fromRGB(30, 30, 40))
	local boutonRedresser = rond("Redresser", "COINCÉ ?", Color3.fromRGB(255, 150, 0))
	boutonRedresser.Visible = false
	do
		local margeR = boutonRedresser:FindFirstChildOfClass("UIPadding")
		if margeR then
			margeR.PaddingTop = UDim.new(0.2, 0)
			margeR.PaddingBottom = UDim.new(0.2, 0)
		end
	end
	-- ⚡ AUTO / 🕹️ MANUEL : accélération automatique (activée par défaut sur téléphone)
	local boutonAuto = rond("GazAuto", "⚡ AUTO", Color3.fromRGB(30, 150, 80))
	local coinAuto = boutonAuto:FindFirstChildOfClass("UICorner")
	if coinAuto then
		coinAuto.CornerRadius = UDim.new(0.5, 0)
	end
	local margeAuto = boutonAuto:FindFirstChildOfClass("UIPadding")
	if margeAuto then
		margeAuto.PaddingTop = UDim.new(0.2, 0)
		margeAuto.PaddingBottom = UDim.new(0.2, 0)
	end
	local function majAuto()
		local auto = joueur:GetAttribute("GazAuto") ~= false
		boutonAuto.Text = if auto then "⚡ AUTO" else "🕹️ MANUEL"
		boutonAuto.BackgroundColor3 = if auto then Color3.fromRGB(30, 150, 80) else Color3.fromRGB(30, 30, 40)
	end
	joueur:GetAttributeChangedSignal("GazAuto"):Connect(majAuto)
	majAuto()
	boutonAuto.Activated:Connect(function()
		joueur:SetAttribute("GazAuto", joueur:GetAttribute("GazAuto") == false)
		message(if joueur:GetAttribute("GazAuto") ~= false then "⚡ ACCÉLÉRATION AUTO" else "🕹️ JOYSTICK : VERS LE HAUT POUR ACCÉLÉRER", Color3.new(1, 1, 1), 1.2)
	end)

	-- Pédales (modes flèches / volant / inclinaison) et flèches ◀ ▶
	local boutonGaz = rond("Gaz", "GAZ", Color3.fromRGB(30, 160, 80))
	local boutonFrein = rond("Frein", "FREIN", Color3.fromRGB(70, 70, 82))
	local flecheGauche = rond("Gauche", "◀", Color3.fromRGB(30, 30, 40))
	local flecheDroite = rond("Droite", "▶", Color3.fromRGB(30, 30, 40))
	-- Le VOLANT à l'écran : on pose le doigt et on le fait tourner
	local volantEcran = Instance.new("Frame")
	volantEcran.Name = "VolantEcran"
	volantEcran.AnchorPoint = Vector2.new(0.5, 0.5)
	volantEcran.BackgroundTransparency = 1
	volantEcran.Active = true
	volantEcran.Parent = tactileGui
	local roue = Instance.new("Frame")
	roue.Size = UDim2.fromScale(1, 1)
	roue.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	roue.BackgroundTransparency = 0.55
	roue.Parent = volantEcran
	Instance.new("UICorner", roue).CornerRadius = UDim.new(0.5, 0)
	do
		local jante = Instance.new("UIStroke")
		jante.Thickness = 10
		jante.Color = Color3.fromRGB(235, 235, 240)
		jante.Transparency = 0.15
		jante.Parent = roue
		for _, angle in ipairs({ 0, 90, -90 }) do -- (3 branches + le repère du haut)
			local branche = Instance.new("Frame")
			branche.AnchorPoint = Vector2.new(0.5, 1)
			branche.Position = UDim2.fromScale(0.5, 0.5)
			branche.Size = UDim2.new(0, 8, 0.5, -4)
			branche.Rotation = angle + 180
			branche.BackgroundColor3 = Color3.fromRGB(235, 235, 240)
			branche.BackgroundTransparency = 0.15
			branche.BorderSizePixel = 0
			branche.Parent = roue
		end
		local repere = Instance.new("Frame")
		repere.AnchorPoint = Vector2.new(0.5, 0)
		repere.Position = UDim2.new(0.5, 0, 0, -6)
		repere.Size = UDim2.fromOffset(14, 14)
		repere.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
		repere.Parent = roue
		Instance.new("UICorner", repere).CornerRadius = UDim.new(0.5, 0)
		local centre = Instance.new("Frame")
		centre.AnchorPoint = Vector2.new(0.5, 0.5)
		centre.Position = UDim2.fromScale(0.5, 0.5)
		centre.Size = UDim2.fromScale(0.28, 0.28)
		centre.BackgroundColor3 = Color3.fromRGB(235, 40, 55)
		centre.Parent = roue
		Instance.new("UICorner", centre).CornerRadius = UDim.new(0.5, 0)
	end
	local aideInclinaison = Instance.new("TextLabel")
	aideInclinaison.AnchorPoint = Vector2.new(0, 1)
	aideInclinaison.BackgroundTransparency = 1
	aideInclinaison.Font = Enum.Font.FredokaOne
	aideInclinaison.TextScaled = true
	aideInclinaison.TextColor3 = Color3.new(1, 1, 1)
	aideInclinaison.TextTransparency = 0.25
	aideInclinaison.TextXAlignment = Enum.TextXAlignment.Left
	aideInclinaison.Text = "📱 Penche le téléphone pour tourner"
	aideInclinaison.Parent = tactileGui

	-- Placement : relatif à la taille de l'écran (même rendu sur tous les téléphones)
	local function placerBoutons()
		local vue = camera.ViewportSize
		local mode = modeTactile()
		-- ⚙️ Réglage « Taille des boutons » (0,8 = petits … 1,25 = grands)
		local tailleReglee = joueur:GetAttribute("TailleBoutons")
		local facteurTaille = if type(tailleReglee) == "number" then math.clamp(tailleReglee, 0.8, 1.25) else 1
		local d = math.clamp(math.min(vue.Y * 0.24, vue.X * 0.13), 80, 132) * facteurTaille -- (≈ 20 % plus petit : on voit mieux la piste) -- (diamètre du DRIFT : le gros bouton du pouce)
		local p = math.max(math.floor(d * 0.52), 44) -- (petits boutons, ≥ 44 px : la taille d'un doigt)
		local bord = math.clamp(vue.Y * 0.05, 14, 36)
		local cx, cy = -bord - d / 2, -bord - d / 2
		local auto = joueur:GetAttribute("GazAuto") ~= false
		boutonDrift.Size = UDim2.fromOffset(d, d)
		boutonDrift.Position = UDim2.new(1, cx, 1, cy)
		boutonDrift.Visible = joueur:GetAttribute("DriftTactile") ~= "auto"
		boutonGaz.Visible = mode ~= "joystick" and not auto
		boutonFrein.Visible = mode ~= "joystick"
		flecheGauche.Visible = mode == "fleches"
		flecheDroite.Visible = mode == "fleches"
		volantEcran.Visible = mode == "volant"
		aideInclinaison.Visible = mode == "inclinaison"
		local hAuto = math.max(math.floor(p * 0.62), 30)
		boutonAuto.Size = UDim2.fromOffset(math.floor(p * 1.3), hAuto)
		-- (⚡ AUTO se règle UNE fois dans ⚙️ Réglages : il n'a plus sa place sous le pouce en pleine course)
		boutonAuto.Visible = false
		-- ↺ devient une pilule « COINCÉ ? » qui n'apparaît que si le kart est bloqué ou retourné
		local hR = math.max(math.floor(p * 0.7), 34)
		boutonRedresser.Size = UDim2.fromOffset(math.floor(p * 1.75), hR)
		if UI_TACTILE then
			vitesseLabel.Position = UDim2.fromOffset(-1000, -1000)
		end -- (replacée au-dessus du DRIFT dès qu'il est affiché)
		if mode == "joystick" then
			-- 🎥 à gauche du DRIFT, en bas, bien séparé ; la pilule COINCÉ ? au-dessus de 🎥
			local camX, camY = cx - d / 2 - 22 - p / 2, cy + d * 0.2
			boutonCam.Size = UDim2.fromOffset(p, p)
			boutonCam.Position = UDim2.new(1, camX, 1, camY)
			boutonRedresser.Position = UDim2.new(1, camX - p * 0.2, 1, camY - p / 2 - 16 - hR / 2)
			if joueur:GetAttribute("CommandesInversees") == true then
				for _, e in ipairs({ boutonDrift, boutonCam, boutonRedresser }) do
					local pos = e.Position
					e.Position = UDim2.new(1 - pos.X.Scale, -pos.X.Offset, pos.Y.Scale, pos.Y.Offset)
				end
			end
			return
		end
		-- À DROITE : DRIFT dans le coin, GAZ juste à sa gauche (le pouce glisse de l'un à l'autre),
		-- FREIN au-dessus du GAZ (ou à la place du GAZ en accélération auto)
		local g = math.floor(d * 0.8)
		local gx = cx - d / 2 - 12 - g / 2
		boutonGaz.Size = UDim2.fromOffset(g, g)
		boutonGaz.Position = UDim2.new(1, gx, 1, cy + (d - g) / 2)
		local f = math.floor(p * 1.15)
		boutonFrein.Size = UDim2.fromOffset(f, f)
		if auto then
			boutonFrein.Position = UDim2.new(1, cx - d / 2 - 12 - f / 2, 1, cy + (d - f) / 2)
		else
			boutonFrein.Position = UDim2.new(1, gx, 1, cy + (d - g) / 2 - g / 2 - 12 - f / 2)
		end
		-- 🎥 au-dessus du DRIFT (côté bord), la pilule COINCÉ ? à sa gauche
		boutonCam.Size = UDim2.fromOffset(p, p)
		boutonCam.Position = UDim2.new(1, cx + d * 0.22, 1, cy - d / 2 - 18 - p / 2)
		boutonRedresser.Position = UDim2.new(1, cx + d * 0.22 - p / 2 - 14 - p * 0.875, 1, cy - d / 2 - 18 - p / 2)
		-- À GAUCHE : les flèches, le volant ou l'aide « penche le téléphone »
		local b = math.floor(d * 0.8)
		flecheGauche.Size = UDim2.fromOffset(b, b)
		flecheGauche.Position = UDim2.new(0, bord + b / 2, 1, cy + (d - b) / 2)
		flecheDroite.Size = UDim2.fromOffset(b, b)
		flecheDroite.Position = UDim2.new(0, bord + b * 1.5 + 16, 1, cy + (d - b) / 2)
		local v = math.floor(math.clamp(vue.Y * 0.34, 110, 190))
		volantEcran.Size = UDim2.fromOffset(v, v)
		volantEcran.Position = UDim2.new(0, bord + v / 2 + 6, 1, -bord - v / 2)
		aideInclinaison.Size = UDim2.fromOffset(math.floor(vue.X * 0.3), 26)
		aideInclinaison.Position = UDim2.new(0, bord, 1, -bord)
		aideInclinaison.AnchorPoint = Vector2.new(0, 1)
		aideInclinaison.TextXAlignment = Enum.TextXAlignment.Left
		-- ⚙️ Réglage « Disposition inversée » : tout passe en miroir (pédales et DRIFT
		-- à GAUCHE, flèches / volant à DROITE), pour les gauchers ou par préférence
		if joueur:GetAttribute("CommandesInversees") == true then
			for _, e in ipairs({ boutonDrift, boutonGaz, boutonFrein, boutonCam, boutonRedresser, boutonAuto, flecheGauche, flecheDroite, volantEcran }) do
				local pos = e.Position
				e.Position = UDim2.new(1 - pos.X.Scale, -pos.X.Offset, pos.Y.Scale, pos.Y.Offset)
			end
			-- (les flèches gardent leur ordre : ◀ à gauche de ▶)
			flecheGauche.Position, flecheDroite.Position = flecheDroite.Position, flecheGauche.Position
			aideInclinaison.AnchorPoint = Vector2.new(1, 1)
			aideInclinaison.Position = UDim2.new(1, -bord, 1, -bord)
			aideInclinaison.TextXAlignment = Enum.TextXAlignment.Right
		end
	end
	placerBoutons()
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(placerBoutons)
	for _, cle in ipairs({ "ModeTactile", "GazAuto", "DriftTactile", "CommandesInversees", "TailleBoutons" }) do
		joueur:GetAttributeChangedSignal(cle):Connect(placerBoutons)
	end

	-- Bouton « maintenu » : actif tant que le doigt est posé (même s'il glisse hors du bouton)
	local function maintenu(b: GuiObject, changer: (boolean) -> ())
		local doigt: InputObject? = nil
		local echelle = Instance.new("UIScale")
		echelle.Parent = b
		b.InputBegan:Connect(function(entree: InputObject)
			if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
				doigt = entree
				tactile.geste = true
				changer(true)
				echelle.Scale = 0.92
			end
		end)
		local function lacher(entree: InputObject)
			if doigt and (entree == doigt or (entree.UserInputType == Enum.UserInputType.MouseButton1 and doigt.UserInputType == Enum.UserInputType.MouseButton1)) then
				doigt = nil
				changer(false)
				echelle.Scale = 1
			end
		end
		UserInputService.InputEnded:Connect(lacher)
		UserInputService.TouchEnded:Connect(lacher)
	end
	local gauche, droite = false, false
	maintenu(boutonGaz, function(v)
		tactile.gaz = v
	end)
	maintenu(boutonFrein, function(v)
		tactile.frein = v
	end)
	-- ◀ ▶ PROGRESSIFS : un petit appui = un petit coup de volant ; en gardant le doigt,
	-- le braquage monte doucement jusqu'au maximum (~0,5 s). Doigt levé : retour au centre.
	local valeurFleches = 0
	maintenu(flecheGauche, function(v)
		gauche = v
	end)
	maintenu(flecheDroite, function(v)
		droite = v
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not flecheGauche.Visible then
			valeurFleches = 0
			return
		end
		local cible = (if droite then 1 else 0) - (if gauche then 1 else 0)
		if cible ~= 0 then
			if valeurFleches * cible <= 0 then
				valeurFleches = cible * 0.3 -- (départ : un léger braquage)
			end
			valeurFleches = math.clamp(valeurFleches + cible * dt * 1.5, -1, 1)
		else
			local retour = dt * 6
			valeurFleches = if math.abs(valeurFleches) <= retour then 0 else valeurFleches - math.sign(valeurFleches) * retour
		end
		tactile.volant = valeurFleches
	end)
	-- Volant à l'écran : l'angle du doigt autour du centre = l'angle du volant (±100° = à fond)
	local doigtVolant: InputObject? = nil
	local angleDepart, angleVolant = 0, 0
	local function angleDoigt(pos: Vector3): number
		local centre = volantEcran.AbsolutePosition + volantEcran.AbsoluteSize / 2
		return math.deg(math.atan2(pos.Y - centre.Y, pos.X - centre.X))
	end
	volantEcran.InputBegan:Connect(function(entree: InputObject)
		if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
			doigtVolant = entree
			tactile.geste = true
			angleDepart = angleDoigt(entree.Position) - angleVolant
		end
	end)
	UserInputService.InputChanged:Connect(function(entree: InputObject)
		if doigtVolant and (entree == doigtVolant or (entree.UserInputType == Enum.UserInputType.MouseMovement and doigtVolant.UserInputType == Enum.UserInputType.MouseButton1)) then
			local a = angleDoigt(entree.Position) - angleDepart
			a = (a + 180) % 360 - 180
			angleVolant = math.clamp(a, -100, 100)
			tactile.volant = angleVolant / 100
		end
	end)
	local function lacherVolant(entree: InputObject)
		if doigtVolant and (entree == doigtVolant or (entree.UserInputType == Enum.UserInputType.MouseButton1 and doigtVolant.UserInputType == Enum.UserInputType.MouseButton1)) then
			doigtVolant = nil
		end
	end
	UserInputService.InputEnded:Connect(lacherVolant)
	UserInputService.TouchEnded:Connect(lacherVolant)
	RunService.RenderStepped:Connect(function(dt)
		if not volantEcran.Visible then
			return
		end
		if not doigtVolant and angleVolant ~= 0 then
			-- (doigt levé : le volant revient tout seul au centre, comme un vrai)
			angleVolant += (0 - angleVolant) * math.clamp(dt * 10, 0, 1)
			if math.abs(angleVolant) < 1 then
				angleVolant = 0
			end
			tactile.volant = angleVolant / 100
		end
		roue.Rotation = angleVolant
	end)

	-- DRIFT : maintenu tant que le doigt est posé (même s'il glisse hors du bouton)
	local doigtDrift: InputObject? = nil
	local echelleDrift = Instance.new("UIScale")
	echelleDrift.Parent = boutonDrift
	local function lacherDrift()
		doigtDrift = nil
		actionDrift(nil, Enum.UserInputState.End)
		boutonDrift.BackgroundTransparency = 0.15
		echelleDrift.Scale = 1
	end
	boutonDrift.InputBegan:Connect(function(entree: InputObject)
		if joueur:GetAttribute("DriftTactile") == "appui" and (entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1) then
			-- 1 appui = drift ON, 1 appui = drift OFF
			tactile.driftBascule = not tactile.driftBascule
			actionDrift(nil, if tactile.driftBascule then Enum.UserInputState.Begin else Enum.UserInputState.End)
			boutonDrift.BackgroundTransparency = if tactile.driftBascule then 0 else 0.15
			boutonDrift.Text = if tactile.driftBascule then "DRIFT ON" else "DRIFT"
			return
		end
		if entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1 then
			doigtDrift = entree
			actionDrift(nil, Enum.UserInputState.Begin)
			boutonDrift.BackgroundTransparency = 0
			echelleDrift.Scale = 0.92
		end
	end)
	UserInputService.InputEnded:Connect(function(entree: InputObject)
		if doigtDrift and (entree == doigtDrift or entree.UserInputType == doigtDrift.UserInputType and entree.UserInputType ~= Enum.UserInputType.Touch) then
			lacherDrift()
		end
	end)
	UserInputService.TouchEnded:Connect(function(entree: InputObject)
		if entree == doigtDrift then
			lacherDrift()
		end
	end)
	boutonCam.Activated:Connect(function()
		actionCamera(nil, Enum.UserInputState.Begin)
	end)
	boutonRedresser.Activated:Connect(function()
		actionRedresser(nil, Enum.UserInputState.Begin)
	end)

	-- Le bouton SAUTER de Roblox (en bas à droite) : caché en kart, rendu à pied
	local sautCache = false
	local function boutonSauter(): GuiObject?
		local touchGui = gui.Parent and gui.Parent:FindFirstChild("TouchGui")
		local cadre = touchGui and touchGui:FindFirstChild("TouchControlFrame")
		local saut = cadre and cadre:FindFirstChild("JumpButton")
		return if saut and saut:IsA("GuiObject") then saut else nil
	end

	local tempsCoince = 0
	-- (podium / fin de partie : les boutons disparaissent TOUT DE SUITE, pas au tour suivant)
	for _, nomAttr in ipairs({ "EnCeremonie", "CacherBoutons" }) do
		joueur:GetAttributeChangedSignal(nomAttr):Connect(function()
			if joueur:GetAttribute(nomAttr) then
				tactileGui.Enabled = false
			end
		end)
	end
	task.spawn(function()
		local t = 0
		while true do
			t += task.wait(0.1)
			local actif = kart ~= nil and Ecran.Tactile() and not menuAffiche()
				and not joueur:GetAttribute("EnCeremonie") and not joueur:GetAttribute("CacherBoutons") -- (podium / fin de partie)
			tactileGui.Enabled = actif
			if not actif and doigtDrift then
				lacherDrift()
			end
			-- (pendant le tuto, le bouton DRIFT « appelle » le pouce)
			local bord = boutonDrift:FindFirstChild("Bord") :: UIStroke?
			if bord then
				local appel = actif and joueur:GetAttribute("EnTuto") == true
				bord.Color = if appel then Color3.fromRGB(255, 215, 60) else Color3.new(1, 1, 1)
				bord.Thickness = if appel then 4 + 2 * math.abs(math.sin(t * 4)) else 3
			end
			-- (modes flèches / volant / inclinaison : le joystick de Roblox est caché en kart)
			local touchGui = gui.Parent and gui.Parent:FindFirstChild("TouchGui")
			local cadre = touchGui and touchGui:FindFirstChild("TouchControlFrame")
			if cadre then
				local cacher = kart ~= nil and Ecran.Tactile() and modeTactile() ~= "joystick"
				for _, nom in ipairs({ "ThumbstickFrame", "DynamicThumbstickFrame" }) do
					local j = cadre:FindFirstChild(nom)
					if j and j:IsA("GuiObject") then
						if cacher then
							j.Visible = false
							j:SetAttribute("CacheParKart", true)
						elseif j:GetAttribute("CacheParKart") then
							j.Visible = true -- (on rend le joystick tel qu'il était)
							j:SetAttribute("CacheParKart", nil)
						end
					end
				end
			end
			-- 📱 Dans le MENU (et le menu du garage, la page d'attente) : AUCUNE touche de jeu à l'écran
			-- (le joystick et le bouton sauter de Roblox apparaissaient en bas, par-dessus le menu)
			if cadre and cadre:IsA("GuiObject") then
				local hudPartie = joueur.PlayerGui:FindFirstChild("PartieHUD")
				local menu = hudPartie and hudPartie:FindFirstChild("Menu")
				local dansMenu = (menu ~= nil and menu:IsA("GuiObject") and menu.Visible)
					or joueur:GetAttribute("MenuGarage") == true or joueur:GetAttribute("EnSalle") == true
				if dansMenu then
					if cadre.Visible then
						cadre.Visible = false
						cadre:SetAttribute("CacheParMenu", true)
					end
				elseif cadre:GetAttribute("CacheParMenu") then
					cadre.Visible = true
					cadre:SetAttribute("CacheParMenu", nil)
				end
			end
			if not actif then
				tactile.gaz, tactile.frein, tactile.driftBascule = false, false, false
				boutonDrift.Text = "DRIFT"
			end
			-- ↺ COINCÉ ? : seulement si le kart est RETOURNÉ, ou si le joueur accélère depuis 2 s
			-- sans avancer (bloqué contre un mur, coincé sur un objet). Jamais à l'arrêt normal.
			local enJeu = actif and kart and kart.chassis and not kart.chassis.Anchored
				and not joueur:GetAttribute("Depart") and not joueur:GetAttribute("Arrete") and joueur:GetAttribute("EnTuto") ~= true
			if enJeu then
				local ch = kart.chassis
				local v = ch.AssemblyLinearVelocity
				local retourne = ch.CFrame.UpVector.Y < 0.45
				local bloque = gazDemande ~= 0 and Vector3.new(v.X, 0, v.Z).Magnitude < 2
				tempsCoince = if retourne or bloque then tempsCoince + 0.1 else 0
				boutonRedresser.Visible = (retourne and tempsCoince > 0.6) or tempsCoince > 2
			else
				tempsCoince = 0
				boutonRedresser.Visible = false
			end
			-- La vitesse juste au-dessus du DRIFT (pouce droit : un coup d'œil suffit)
			if actif and UI_TACTILE and vitesseLabel.Parent then
				local pos, taille = boutonDrift.AbsolutePosition, boutonDrift.AbsoluteSize
				local origine = (vitesseLabel.Parent :: GuiObject).AbsolutePosition
				vitesseLabel.Position = UDim2.fromOffset(pos.X + taille.X / 2 - origine.X, pos.Y - 6 - origine.Y)
			end
			local saut = boutonSauter()
			if saut then
				if kart ~= nil and Ecran.Tactile() then
					saut.Visible = false
					sautCache = true
				elseif sautCache then
					saut.Visible = true
					sautCache = false
				end
			end
		end
	end)
end

---------------------------------------------------------------------
-- 🏷️ MON PSEUDO : caché pour MOI (il passait devant la caméra, surtout en vue GoPro).
--   Les autres joueurs voient toujours mon pseudo, et je vois toujours le leur.
---------------------------------------------------------------------
do
	local NOMS_ETIQUETTES = { TitreJoueur = true, RepereEquipe = true }
	local function cacherSiMienne(objet: Instance)
		if objet:IsA("BillboardGui") and NOMS_ETIQUETTES[objet.Name] then
			objet.Enabled = false
		end
	end
	local function surveiller(racine: Instance)
		for _, d in ipairs(racine:GetDescendants()) do
			cacherSiMienne(d)
		end
		racine.DescendantAdded:Connect(cacherSiMienne)
	end
	local function surPersonnage(perso: Model)
		surveiller(perso)
		local h = perso:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- (le nom Roblox, au cas où)
		end
	end
	if joueur.Character then
		task.spawn(surPersonnage, joueur.Character)
	end
	joueur.CharacterAdded:Connect(surPersonnage)
	-- Mon kart (le repère « 🚓 / 🏃 pseudo » des parties en ligne)
	task.spawn(function()
		local dossierKarts = workspace:WaitForChild("KartsJoueurs", 60)
		if not dossierKarts then
			return
		end
		local function surKart(k: Instance)
			if k:GetAttribute("Proprietaire") == joueur.UserId then
				surveiller(k)
			end
		end
		for _, k in ipairs(dossierKarts:GetChildren()) do
			surKart(k)
		end
		dossierKarts.ChildAdded:Connect(function(k)
			task.wait() -- (l'attribut Proprietaire arrive avec le modèle)
			surKart(k)
		end)
	end)
end

---------------------------------------------------------------------
-- 🚔 POLICIER : ARRESTATIONS
--   • le CONTACT est détecté ici, sur l'écran du policier (sans retard réseau) et envoyé
--     au serveur, qui vérifie (distance, rien entre les deux, protections…)
--   • quand TU arrêtes quelqu'un : flash rouge/bleu, tampon « ARRÊTÉ ! », +XP, secousse
---------------------------------------------------------------------
do
	local DISTANCE_CONTACT = ((Config.Partie or {}).DistanceArrestation or 8) + 1
	local derniersEnvois: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any -- (oublie les karts disparus)
	RunService.Heartbeat:Connect(function()
		if not kart or not kart.chassis.Parent or joueur:GetAttribute("Role") ~= "Police" or not workspace:GetAttribute("MancheEnCours") then
			return
		end
		local partie = remotes:FindFirstChild("Partie") :: RemoteEvent?
		if not partie then
			return
		end
		local moi = kart.chassis.Position
		local maintenant = os.clock()
		for _, nomDossier in ipairs({ "KartsJoueurs", "BotsManche" }) do
			local dossier = workspace:FindFirstChild(nomDossier)
			if dossier then
				for _, m in ipairs(dossier:GetChildren()) do
					if m:IsA("Model") and m:GetAttribute("Role") == "Fugitif" and maintenant - (derniersEnvois[m] or 0) > 0.3 then
						local pos = m:GetPivot().Position
						local ecart = pos - moi
						if Vector3.new(ecart.X, 0, ecart.Z).Magnitude < DISTANCE_CONTACT and math.abs(ecart.Y) < 4.5 then
							derniersEnvois[m] = maintenant
							local proprio = m:GetAttribute("Proprietaire")
							if nomDossier == "KartsJoueurs" and type(proprio) == "number" then
								partie:FireServer({ type = "contact", cibleId = proprio })
							elseif nomDossier == "BotsManche" then
								partie:FireServer({ type = "contact", cibleBot = m.Name })
							end
						end
					end
				end
			end
		end
	end)

	-- L'effet « ARRÊTÉ ! » chez le policier
	local cadreArrestation = Instance.new("Frame")
	cadreArrestation.Name = "EffetArrestation"
	cadreArrestation.Size = UDim2.fromScale(1, 1)
	cadreArrestation.BackgroundTransparency = 1
	cadreArrestation.ZIndex = 12
	cadreArrestation.Visible = false
	cadreArrestation.Parent = gui
	local bordEcran = Instance.new("UIStroke")
	bordEcran.Thickness = 18
	bordEcran.Transparency = 1
	bordEcran.Parent = cadreArrestation
	local tamponFlic = Instance.new("TextLabel")
	tamponFlic.AnchorPoint = Vector2.new(0.5, 0.5)
	tamponFlic.Size = UDim2.new(0, 560, 0, 96)
	tamponFlic.Position = UDim2.fromScale(0.5, 0.34)
	tamponFlic.BackgroundTransparency = 1
	tamponFlic.Font = Enum.Font.FredokaOne
	tamponFlic.TextScaled = true
	tamponFlic.TextColor3 = Color3.fromRGB(90, 160, 255)
	tamponFlic.Text = "🚔 ARRÊTÉ !"
	tamponFlic.ZIndex = 13
	tamponFlic.Parent = cadreArrestation
	local contourFlic = Instance.new("UIStroke")
	contourFlic.Thickness = 5
	contourFlic.Color = Color3.new(1, 1, 1)
	contourFlic.Parent = tamponFlic
	local echelleFlic = Instance.new("UIScale")
	echelleFlic.Parent = tamponFlic
	local sousFlic = Instance.new("TextLabel")
	sousFlic.AnchorPoint = Vector2.new(0.5, 0)
	sousFlic.Size = UDim2.new(0, 520, 0, 34)
	sousFlic.Position = UDim2.new(0.5, 0, 0.34, 56)
	sousFlic.BackgroundTransparency = 1
	sousFlic.Font = Enum.Font.FredokaOne
	sousFlic.TextScaled = true
	sousFlic.TextColor3 = Color3.fromRGB(255, 215, 80)
	sousFlic.ZIndex = 13
	sousFlic.Parent = cadreArrestation
	local contourSousFlic = Instance.new("UIStroke")
	contourSousFlic.Thickness = 3
	contourSousFlic.Parent = sousFlic
	local echelleSousFlic = Instance.new("UIScale")
	echelleSousFlic.Parent = sousFlic
	local numeroEffet = 0

	task.spawn(function()
		local partie = remotes:WaitForChild("Partie", 30) :: RemoteEvent?
		if not partie then
			return
		end
		partie.OnClientEvent:Connect(function(info)
			if type(info) ~= "table" or info.type ~= "arrestation" or info.policierId ~= joueur.UserId then
				return
			end
			numeroEffet += 1
			local numero = numeroEffet
			local f = Ecran.Facteur()
			cadreArrestation.Visible = true
			sousFlic.Text = ("%s est arrêté · +%d XP"):format(tostring(info.fugitif or "?"), tonumber(info.xp) or 100)
			-- le tampon s'écrase (très gros → normal, penché), puis le texte du dessous
			tamponFlic.TextTransparency = 0
			contourFlic.Transparency = 0
			tamponFlic.Rotation = -12
			echelleFlic.Scale = 2.8 * f
			TweenService:Create(echelleFlic, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = f }):Play()
			TweenService:Create(tamponFlic, TweenInfo.new(0.2), { Rotation = -6 }):Play()
			sousFlic.TextTransparency = 0
			contourSousFlic.Transparency = 0
			echelleSousFlic.Scale = 0
			task.delay(0.18, function()
				TweenService:Create(echelleSousFlic, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = f }):Play()
			end)
			-- choc : secousse + le champ de vision « claque »
			secousseImpact = math.max(secousseImpact, 0.55)
			camera.FieldOfView += 6
			-- gyrophares sur les bords de l'écran (rouge / bleu)
			task.spawn(function()
				local t0 = os.clock()
				while numero == numeroEffet and os.clock() - t0 < 1.2 do
					local t = os.clock() - t0
					bordEcran.Color = if math.floor(t * 8) % 2 == 0 then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
					bordEcran.Transparency = 0.15 + 0.85 * (t / 1.2)
					task.wait()
				end
				if numero == numeroEffet then
					bordEcran.Transparency = 1
				end
			end)
			task.delay(1.6, function()
				if numero ~= numeroEffet then
					return
				end
				local info2 = TweenInfo.new(0.35)
				TweenService:Create(tamponFlic, info2, { TextTransparency = 1 }):Play()
				TweenService:Create(contourFlic, info2, { Transparency = 1 }):Play()
				TweenService:Create(sousFlic, info2, { TextTransparency = 1 }):Play()
				TweenService:Create(contourSousFlic, info2, { Transparency = 1 }):Play()
				task.wait(0.4)
				if numero == numeroEffet then
					cadreArrestation.Visible = false
				end
			end)
		end)
	end)
end

local function sortirDuKart()
	if not kart then
		return
	end
	if drift.actif then
		terminerDrift(true)
	end
	for _, nom in ipairs({ "TracePneu", "Fumee", "Eclaboussures", "Etincelles", "FlammeBoost", "LumiereBoost" }) do
		for _, e in ipairs(effets(nom)) do
			(e :: any).Enabled = false
		end
	end
	for _, s in pairs(kart.sons) do
		s:Destroy()
	end
	ContextActionService:UnbindAction("MallDrift_Drift")
	ContextActionService:UnbindAction("MallDrift_Camera")
	ContextActionService:UnbindAction("MallDrift_Nuit")
	ContextActionService:UnbindAction("MallDrift_Redresser")
	if depart then
		depart = nil
		afficherBandes(false)
		blocFeux.Visible = false
		chiffreDepart.Text = ""
	end
	arreterCamera()
	camera.FieldOfView = 70
	majLignesVitesse(0, 0)
	flouVitesse.Size = 0
	driftSens = 0
	driftAppuye = false
	hud.Visible = false
	kart = nil
	activerToucheConduire(true)
end

-- La pente sous le kart (lissée) : permet de monter les rampes du 1er étage
local normaleSol = Vector3.yAxis

local function entrerDansKart(siege: Seat)
	joueur:SetAttribute("GazAutoArme", false) -- (l'accélération auto attend le 1er geste du joueur)
	local camDefaut = joueur:GetAttribute("CameraDefaut") -- (⚙️ RÉGLAGES : caméra au départ)
	if camDefaut == "gopro" or camDefaut == "derriere" then
		modeCamera = camDefaut
	end
	local modele = siege.Parent
	local typeKart = modele and modele:GetAttribute("KartType")
	if not typeKart then
		return
	end
	local chassis = modele:WaitForChild("Chassis", 3)
	if not chassis then
		return
	end
	kart = {
		modele = modele,
		chassis = chassis,
		stats = Config.Karts[typeKart],
		sons = {},
		glisseSon = 0,
	}
	kart.align = chassis:FindFirstChildOfClass("AlignOrientation")
	normaleSol = Vector3.yAxis
	kart.trails = effets("TracePneu")
	kart.fumees = effets("Fumee")
	kart.eaux = effets("Eclaboussures")
	local ecranVolant = modele:FindFirstChild("EcranVolant")
	local tableau = ecranVolant and ecranVolant:FindFirstChild("Tableau")
	kart.tableau = tableau and tableau:FindFirstChildOfClass("Frame")
	kart.etincelles = effets("Etincelles")
	kart.flammes = effets("FlammeBoost")
	kart.lumieresBoost = effets("LumiereBoost")
	kart.sons.moteur = creerSon(Config.Sons.Moteur, true)
	kart.sons.drift = creerSon(Config.Sons.Drift, true)
	kart.sons.roulement = creerSon(Config.Sons.Roulement or "", true)
	kart.sons.eau = creerSon(Config.Sons.Eclaboussure, false)
	kart.sons.boost = creerSon(Config.Sons.Boost or "", false)
	do -- (chargés tout de suite : le 1er boost / la 1re flaque sonnent à l'instant exact)
		local aCharger = {}
		for _, son in pairs(kart.sons) do
			table.insert(aCharger, son)
		end
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(aCharger)
			end)
		end)
	end

	parametresRayon.FilterDescendantsInstances = { modele, joueur.Character }
	vitesseRotation = 0
	derniereVitesse = 0
	tempsBoost = 0

	-- (sur téléphone, les boutons sont ceux de « CommandesTactiles » : grands, nets, hors de l'encoche)
	ContextActionService:BindActionAtPriority("MallDrift_Drift", actionDrift, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2)
	ContextActionService:BindAction("MallDrift_Camera", actionCamera, false, Enum.KeyCode.V, Enum.KeyCode.ButtonY)
	ContextActionService:BindAction("MallDrift_Nuit", actionNuit, false, Enum.KeyCode.N)
	ContextActionService:BindAction("MallDrift_Redresser", actionRedresser, false, Enum.KeyCode.R, Enum.KeyCode.ButtonX)

	hud.Visible = true
	activerToucheConduire(false)
	controles:Enable() -- on s'assure que les commandes marchent au volant
	demarrerCamera()
	if modele:GetAttribute("DepartHall") and not departsJoues[modele] then
		departsJoues[modele] = true
		local survol = SURVOLS[math.random(1, #SURVOLS)]
		local court = modele:GetAttribute("DepartCourt") == true -- Drift Battle : juste 3, 2, 1
		depart = { debut = os.clock(), etape = 0, survol = survol, finSurvol = nil, court = court }
		dernierRestePolice = -1
		hud.Visible = false
		afficherBandes(true)
		allumerFeux(0, false)
		-- Fondu depuis le noir, puis le survol de la map
		noirDepart.BackgroundTransparency = 0
		TweenService:Create(noirDepart, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		if not court then
			message("✦ " .. survol.nom .. " ✦", Color3.fromRGB(255, 215, 80), 2.2)
		end
	end
end

local function brancherPersonnage(perso: Model)
	local humanoide = perso:WaitForChild("Humanoid") :: Humanoid
	humanoide.Seated:Connect(function(assis: boolean, siege: BasePart?)
		if assis and siege and siege:IsA("Seat") then
			-- Seulement MON kart : la caméra et les commandes ne suivent jamais le kart d'un autre
			local proprio = siege.Parent and siege.Parent:GetAttribute("Proprietaire")
			if proprio ~= nil and proprio ~= joueur.UserId then
				humanoide.Sit = false
				return
			end
			entrerDansKart(siege)
		else
			sortirDuKart()
		end
	end)
	humanoide.Died:Connect(sortirDuKart)
end

if joueur.Character then
	brancherPersonnage(joueur.Character)
end
joueur.CharacterAdded:Connect(brancherPersonnage)

---------------------------------------------------------------------
-- LA CONDUITE (exécutée à chaque image)
---------------------------------------------------------------------
-- Ce qu'il y a sous le kart : "normal", "mouille" ou nil (en l'air), + la pente du sol
-- + la pièce touchée (pour savoir si c'est un tapis roulant)
-- Lecture directe du clavier et de la manette (en plus des commandes Roblox),
-- pour que le kart réponde toujours, même si le module de commandes est coupé
local function toucheBas(...): boolean
	for _, touche in ipairs({ ... }) do
		if UserInputService:IsKeyDown(touche) then
			return true
		end
	end
	return false
end
local function lireCommandesDirectes(): (number, number)
	if UserInputService:GetFocusedTextBox() then
		return 0, 0 -- on écrit dans le chat : pas de conduite
	end
	local K = Enum.KeyCode
	local gaz = (if toucheBas(K.W, K.Z, K.Up) then 1 else 0) - (if toucheBas(K.S, K.Down) then 1 else 0)
	local volant = (if toucheBas(K.D, K.Right) then 1 else 0) - (if toucheBas(K.A, K.Q, K.Left) then 1 else 0)
	for _, etat in ipairs(UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)) do
		if etat.KeyCode == K.Thumbstick1 and etat.Position.Magnitude > 0.2 then
			volant = if math.abs(etat.Position.X) > math.abs(volant) then etat.Position.X else volant
			gaz = if math.abs(etat.Position.Y) > math.abs(gaz) then etat.Position.Y else gaz
		elseif etat.KeyCode == K.ButtonR2 and etat.Position.Z > 0.2 and gaz == 0 then
			gaz = etat.Position.Z
		end
	end
	return gaz, volant
end

-- Diagnostic : si le kart ne bouge pas alors que tu accélères, on t'explique pourquoi
local tempsBloque = 0
local diagnosticAffiche = false

local function surfaceSous(chassis: BasePart): (string?, Vector3, BasePart?)
	local resultat = workspace:Raycast(chassis.Position, Vector3.new(0, -3, 0), parametresRayon)
	if not resultat then
		return nil, Vector3.yAxis, nil -- en l'air
	end
	if resultat.Instance:GetAttribute("Mouille") then
		return "mouille", resultat.Normal, resultat.Instance
	end
	-- Un objet qui bouge (chaise, ballon, carton, autre kart…) : on roule dessus comme sur du plat,
	-- le kart ne doit pas se coucher sur son bord ni décoller
	if not resultat.Instance.Anchored then
		return "normal", Vector3.yAxis, nil
	end
	return "normal", resultat.Normal, resultat.Instance
end

-- (normaleSol, la pente sous le kart, est déclarée plus haut, avant entrerDansKart, qui la remet à plat)

---------------------------------------------------------------------
-- 🤖 ASSISTANCE DE CONDUITE (« IA » qui aide les plus jeunes)
--   Le kart « regarde » devant lui (5 rayons) : s'il voit un mur arriver,
--   il corrige un peu le volant vers le côté le plus dégagé et lève le pied
--   (FORTE : il freine aussi avant le mur). Le joueur garde la main : l'aide
--   s'ajoute à ses commandes, elle ne les remplace pas.
--   Réglage ⚙️ « AssistanceConduite » : aucune / auto (légère sur téléphone) / legere / forte
---------------------------------------------------------------------
local assistance = (function()
	local rayons = RaycastParams.new()
	rayons.FilterType = Enum.RaycastFilterType.Exclude
	rayons.IgnoreWater = true
	local DIRECTIONS = { { angle = 0, poids = 1 }, { angle = 22, poids = 1 }, { angle = -22, poids = 1 }, { angle = 50, poids = 0.6 }, { angle = -50, poids = 0.6 } }
	return function(ch: BasePart, avant: Vector3, vitesseAvant: number, volant: number, gaz: number, enDrift: boolean): (number, number)
		local reglage = joueur:GetAttribute("AssistanceConduite")
		local force = 0
		if reglage == "legere" then
			force = 0.55
		elseif reglage == "forte" then
			force = 1
		elseif reglage == nil or reglage == "auto" then
			force = if Ecran.InterfaceTactile() then 0.55 else 0
		end
		if force <= 0 or vitesseAvant < 8 or gaz < 0 then
			return volant, gaz
		end
		local exclus = { ch.Parent :: Instance }
		if joueur.Character then
			table.insert(exclus, joueur.Character)
		end
		local dossierKarts = workspace:FindFirstChild("KartsJoueurs")
		if dossierKarts then
			table.insert(exclus, dossierKarts)
		end
		rayons.FilterDescendantsInstances = exclus
		local portee = math.clamp(vitesseAvant * 0.9, 12, 45)
		local origine = ch.Position + Vector3.new(0, 0.6, 0)
		local gaucheDanger, droiteDanger, devant = 0, 0, portee
		for _, d in ipairs(DIRECTIONS) do
			local dir = (CFrame.Angles(0, math.rad(d.angle), 0) * avant) * (if d.angle == 0 then portee else portee * 0.75)
			local touche = workspace:Raycast(origine, dir, rayons)
			if touche and touche.Normal.Y < 0.6 then -- (un mur, pas une rampe ni le sol)
				local danger = (1 - touche.Distance / dir.Magnitude) * d.poids
				if d.angle > 0 then
					gaucheDanger = math.max(gaucheDanger, danger) -- (angle positif = vers la gauche)
				elseif d.angle < 0 then
					droiteDanger = math.max(droiteDanger, danger)
				else
					devant = touche.Distance
				end
			end
		end
		-- Volant : on s'écarte du côté qui se rapproche du mur
		local correction = (gaucheDanger - droiteDanger) * 1.3
		if devant < portee * 0.7 then
			-- mur droit devant : on tourne franchement vers le côté le plus libre
			local urgence = 1 - devant / (portee * 0.7)
			correction += (if gaucheDanger <= droiteDanger then -1 else 1) * urgence * 1.2
		end
		correction *= force * (if enDrift then 0.4 else 1)
		-- (l'aide ne s'oppose JAMAIS à un virage voulu : si le joueur braque, elle s'efface ;
		--  avant, elle annulait les virages vers un mur ou une allée → « le kart ne tourne pas »)
		if math.abs(volant) > 0.15 and math.sign(correction) ~= math.sign(volant) then
			correction *= math.clamp(1 - (math.abs(volant) - 0.15) * 2.5, 0, 1)
		end
		volant = math.clamp(volant + correction, -1, 1)
		-- Pédale : on lève le pied avant le mur (et en FORTE, on freine si ça devient serré)
		if devant < portee then
			local marge = devant / portee
			gaz = math.min(gaz, math.clamp(marge * 1.4, 1 - force * 0.6, 1))
			if force >= 1 and devant < math.max(vitesseAvant * 0.3, 6) then
				gaz = -0.6
			end
		end
		return volant, gaz
	end
end)()

RunService.Heartbeat:Connect(function(dt: number)
	if not kart then
		return
	end
	-- (une image qui « saute » au chargement ne doit pas donner une énorme poussée d'un coup)
	dt = math.min(dt, 1 / 20)
	local ch = kart.chassis
	if not ch.Parent then
		sortirDuKart()
		return
	end
	local s = kart.stats
	local cf = ch.CFrame

	-- Direction du kart (à plat)
	local avant = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if avant.Magnitude < 0.1 then
		return
	end
	avant = avant.Unit
	local droite = Vector3.new(-avant.Z, 0, avant.X)

	-- Le sol sous le kart (et sa pente, pour les rampes)
	local surface, normale, pieceSol = surfaceSous(ch)
	-- (seules les vraies pentes, comme les rampes à ~15°, inclinent le kart : pas le bord d'un meuble)
	local cibleNormale = if surface and normale.Y > 0.85 then normale else Vector3.yAxis
	normaleSol = normaleSol:Lerp(cibleNormale, math.clamp(dt * 10, 0, 1)).Unit
	-- L'avant et le côté du kart, couchés le long de la pente
	local avantPente = (avant - normaleSol * avant:Dot(normaleSol)).Unit
	local droitePente = (droite - normaleSol * droite:Dot(normaleSol)).Unit
	if kart.align then
		kart.align.PrimaryAxis = normaleSol -- le kart s'incline avec la rampe
	end

	-- Vitesse actuelle découpée en "vers l'avant", "sur le côté" et "contre le sol"
	local vel = ch.AssemblyLinearVelocity
	local vAvant = vel:Dot(avantPente)
	local vCote = vel:Dot(droitePente)
	local vSol = vel:Dot(normaleSol)
	-- Dans une pente, la gravité ne freine plus le kart (il monte comme sur du plat)
	if surface and normaleSol.Y < 0.999 then
		vAvant += workspace.Gravity * avantPente.Y * dt
		vCote += workspace.Gravity * droitePente.Y * dt
	end
	local vitesse = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local rotationReelle = ch.AssemblyAngularVelocity.Y

	-- Commandes du joueur (clavier, manette ou joystick mobile)
	local mv = controles:GetMoveVector()
	local gaz = math.clamp(-mv.Z, -1, 1)
	local volant = math.clamp(mv.X, -1, 1)
	local gazDirect, volantDirect = lireCommandesDirectes()
	if math.abs(gazDirect) > math.abs(gaz) then
		gaz = gazDirect
	end
	if math.abs(volantDirect) > math.abs(volant) then
		volant = volantDirect
	end
	-- 📱 ACCÉLÉRATION AUTO (téléphone) : le kart accélère tout seul, le joystick sert juste
	-- à tourner (vers le bas = freiner / reculer). Elle démarre au 1er geste du joueur
	-- (jamais pendant un écran noir ou le menu). Bouton ⚡ AUTO pour la couper.
	local modeT = if (UI_TACTILE or Ecran.Tactile()) and not menuAffiche() then modeTactile() else nil
	if modeT and modeT ~= "joystick" then
		-- 📱 Flèches / volant à l'écran / inclinaison du téléphone + pédales GAZ / FREIN
		-- (flèches, volant…)
		if modeT == "inclinaison" then
			local g = UserInputService:GetDeviceGravity().Position
			local playerGui = joueur:FindFirstChildOfClass("PlayerGui")
			local sens = if playerGui and playerGui.CurrentScreenOrientation == Enum.ScreenOrientation.LandscapeLeft then -1 else 1
			if joueur:GetAttribute("InverserInclinaison") then
				sens = -sens
			end
			-- (zone morte de ~4°, à fond vers ~30° d'inclinaison)
			local penche = g.Y * sens
			tactile.volant = math.clamp((math.abs(penche) - 0.07) / 0.43, 0, 1) * math.sign(penche)
		end
		volant = tactile.volant
		gaz = if tactile.frein then -1 elseif tactile.gaz then 1 else 0
		if joueur:GetAttribute("GazAuto") ~= false then
			if not joueur:GetAttribute("GazAutoArme") and (tactile.geste or math.abs(volant) > 0.3) then
				joueur:SetAttribute("GazAutoArme", true)
			end
			if joueur:GetAttribute("GazAutoArme") and not tactile.frein then
				gaz = 1
			end
		end
	elseif modeT and joueur:GetAttribute("GazAuto") ~= false then
		if not joueur:GetAttribute("GazAutoArme") and mv.Magnitude > 0.25 then
			joueur:SetAttribute("GazAutoArme", true)
		end
		if joueur:GetAttribute("GazAutoArme") then
			gaz = if mv.Z > 0.55 then -1 else 1
		end
	end
	gazDemande = gaz -- (pour la pilule « COINCÉ ? » : le joueur veut avancer)
	-- 📱 DRIFT AUTO : on drifte en braquant fort à bonne vitesse (pas de bouton à tenir)
	if modeT and joueur:GetAttribute("DriftTactile") == "auto" then
		local vitesseAvant = math.abs(ch.AssemblyLinearVelocity:Dot(ch.CFrame.LookVector))
		-- (il faut braquer À FOND pendant ~0,35 s : un virage normal reste un virage, pas un drift)
		if math.abs(volant) > 0.92 and vitesseAvant > 28 then
			tactile.braquageFort = (tactile.braquageFort or 0) + dt
		else
			tactile.braquageFort = 0
		end
		if tactile.braquageFort > 0.35 then
			driftAppuye = true
		elseif math.abs(volant) < 0.4 or vitesseAvant < 12 then
			driftAppuye = false
		end
	end
	-- 📱 DIRECTION PROGRESSIVE AU TACTILE (toutes les façons de tourner) :
	--   • petit geste = petit virage (courbe douce près du centre ; les flèches ont déjà leur rampe)
	--   • à grande vitesse on braque un peu moins (sauf en drift) : on tourne au lieu de partir en glisse
	if modeT then
		if modeT ~= "fleches" then
			volant = math.sign(volant) * math.abs(volant) ^ 1.15 -- (courbe légère : le joystick répond vite)
		end
		if not driftAppuye then
			local vMaxKart = (kart.stats and kart.stats.VitesseMax) or 60
			volant *= 1 - 0.12 * math.clamp(vitesse / vMaxKart, 0, 1)
		end
	end
	-- 🤖 Assistance de conduite (si activée dans les réglages)
	volant, gaz = assistance(ch, avant, vel:Dot(avant), volant, gaz, driftAppuye == true)
	-- Volant progressif : on braque vite, on revient au centre un peu plus vite encore
	-- ⚙️ RÉGLAGES : sensibilité du volant (0.5 = doux, 1.5 = très vif)
	local sensibilite = joueur:GetAttribute("SensibiliteVolant")
	sensibilite = if type(sensibilite) == "number" then math.clamp(sensibilite, 0.5, 1.5) else 1
	volant = math.clamp(volant * (0.6 + 0.4 * sensibilite), -1, 1)
	local vitesseVolant = (if math.abs(volant) > math.abs(volantLisse) then (if modeT then 12 else 9) else 14) * sensibilite
	volantLisse += (volant - volantLisse) * math.clamp(dt * vitesseVolant, 0, 1)
	if depart then
		local t = os.clock() - depart.debut
		-- (départ court du Drift Battle : pas de survol, feux plus rapides)
		local pas = if depart.court then 0.7 else 1
		-- (départ court : on laisse 1 s au titre « DRIFT BATTLE », le kart est déjà sur la ligne)
		local tCompte = (t - (if depart.court then 1.1 else DUREE_ANIM_DEPART)) / pas -- 0 = début du compte à rebours
		if tCompte >= 0 and depart.etape == 0 then
			depart.etape = 1
			afficherBandes(false)
			blocFeux.Visible = true
			allumerFeux(1, false)
			afficherChiffre("3", ROUGE_FEU)
		elseif tCompte >= 1 and depart.etape == 1 then
			depart.etape = 2
			allumerFeux(2, false)
			afficherChiffre("2", ROUGE_FEU)
		elseif tCompte >= 2 and depart.etape == 2 then
			depart.etape = 3
			allumerFeux(3, false)
			afficherChiffre("1", ROUGE_FEU)
		elseif tCompte >= 3 and depart.etape == 3 then
			depart.etape = 4
			allumerFeux(3, true)
			afficherChiffre("PARTEZ ! 🏁", VERT_FEU)
			hud.Visible = true
			controles:Enable()
			local fin = depart
			task.delay(1.2, function()
				if depart == fin then
					depart = nil
				end
				blocFeux.Visible = false
				TweenService:Create(chiffreDepart, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
				TweenService:Create(contourChiffre, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				task.delay(3, function()
					allumerFeux(0, false) -- on éteint le portique
				end)
			end)
		end
		if depart and depart.etape < 4 then
			-- Avant le vert : le kart ne bouge pas
			gaz = 0
			volant = 0
			driftAppuye = false
		end
	end
	-- Mode en ligne : la police reste bloquée pendant l'avance des fugitifs
	local bloqueJusqua = kart.modele:GetAttribute("BloqueJusqua")
	if bloqueJusqua and not (depart and depart.etape < 4) then
		local reste = bloqueJusqua - workspace:GetServerTimeNow()
		if reste > 0 then
			gaz = 0
			volant = 0
			driftAppuye = false
			local secondes = math.ceil(reste)
			if secondes ~= dernierRestePolice then
				dernierRestePolice = secondes
				afficherChiffre(("🚓 DÉPART DANS %d"):format(secondes), Color3.fromRGB(90, 150, 255))
			end
		elseif dernierRestePolice ~= 0 then
			dernierRestePolice = 0
			afficherChiffre("🚓 GO ! ATTRAPE-LES !", Color3.fromRGB(90, 150, 255))
			task.delay(1.2, function()
				TweenService:Create(chiffreDepart, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
				TweenService:Create(contourChiffre, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end)
		end
	end

	local auSol = surface ~= nil
	-- (🍌 peau de banane lancée par un passant : ça glisse comme sur l'eau pendant un moment)
	local mouille = surface == "mouille" or (surface ~= nil and os.clock() - ((joueur:GetAttribute("PeauDeBanane") or 0) :: number) < 1.8)

	tempsBoost = math.max(tempsBoost - dt, 0)

	-- 1) Accélérer / freiner
	-- 📱 Sur téléphone, on conduit au doigt : vitesse de pointe un peu plus basse et
	-- départ plus doux, sinon le kart part tout de suite dans le mur
	local surTelephone = modeT ~= nil
	local vBase = s.VitesseMax * (if surTelephone then (Config.Mobile and Config.Mobile.Vitesse or 0.82) else 1)
	local vMax = vBase + (if tempsBoost > 0 then s.Boost * forceBoost else 0)
	local cible = if gaz >= 0 then gaz * vMax else gaz * vBase * 0.5
	-- Power slide : en drift avec l'accélérateur, le kart garde presque toute sa vitesse
	if driftAppuye and gaz > 0.3 then
		cible = math.max(cible, vMax * 0.92)
	end
	local taux
	if math.abs(gaz) < 0.05 then
		taux = s.Freinage * 0.25 -- roue libre
	elseif math.sign(gaz) ~= math.sign(vAvant) and math.abs(vAvant) > 1 then
		taux = s.Freinage
	else
		-- Départ nerveux, qui s'adoucit près de la vitesse max (plus de sensations)
		local ratio = math.clamp(math.abs(vAvant) / math.max(vMax, 1), 0, 1)
		local accBoost = (Config.Score.BoostProgressif and Config.Score.BoostProgressif.AccelerationBoost) or 2.5
		taux = s.Acceleration * (1.5 - 0.8 * ratio) * (if tempsBoost > 0 then accBoost else 1)
			* (if surTelephone then (Config.Mobile and Config.Mobile.Acceleration or 0.7) else 1)
	end
	-- Coup de pied du boost : une vraie poussée au moment où il se déclenche
	-- (donnée en douceur sur ~0,3 s, pas d'un coup : sinon le kart part dans le mur)
	if poussee > 0 and auSol then
		local ajout = poussee * math.clamp(dt * 6, 0, 1)
		vAvant += ajout
		poussee -= ajout
		if poussee < 0.2 then
			poussee = 0
		end
	end
	if mouille then
		taux *= Config.Mouille.Acceleration
	end
	if auSol then
		vAvant = vers(vAvant, cible, taux * dt)
	end

	-- 2) Adhérence : on "efface" plus ou moins vite la glisse sur le côté
	local adherence = if driftAppuye then s.AdherenceDrift else s.Adherence
	-- Plus on va vite, moins les pneus accrochent : le kart part en glisse tout seul à fond
	local glisse = Config.Glisse or { PerteAdherenceAFond = 0.45, CoupDeVolant = 1.6 }
	-- (au tactile, sans DRIFT : les pneus accrochent plus → un virage reste un virage)
	local perte = glisse.PerteAdherenceAFond * (if modeT and not driftAppuye then 0.45 else 1)
	adherence *= 1 - perte * math.clamp(math.abs(vAvant) / s.VitesseMax, 0, 1)
	-- Coup de volant : au moment où on déclenche le drift en tournant, l'arrière décroche
	-- Le drift démarre dès qu'on tient SHIFT en tournant (même si SHIFT était appuyé avant)
	if driftAppuye and driftSens == 0 and math.abs(volant) > (if UI_TACTILE then 0.45 else 0.25) and math.abs(vAvant) > 12 then
		driftSens = math.sign(volant)
		driftDebut = os.clock()
		vitesseRotation += -driftSens * glisse.CoupDeVolant * (if UI_TACTILE then 0 else 1) -- l'arrière décroche (en douceur ; plus doux au téléphone)
	end
	if not driftAppuye or math.abs(vAvant) < 6 then
		driftSens = 0
	end
	driftAppuyeAvant = driftAppuye
	if mouille then
		adherence *= Config.Mouille.Adherence
	end
	if auSol and driftSens ~= 0 then
		-- DRIFT ARCADE : le kart rejoint un angle de glisse cible (toujours le même ressenti)
		local intention = math.clamp(volantLisse * driftSens, -1, 1) -- 1 = on braque dans le virage, -1 = contre-braquage
		-- 📱 au téléphone : drift plus réaliste (angle plus petit, entrée plus progressive)
		local doux = if UI_TACTILE then 0.72 else 1
		local angle = (glisse.AngleDrift or 32) * doux + (glisse.AngleVolant or 16) * doux * intention + (if mouille then (glisse.AngleMouille or 10) else 0)
		-- Entrée progressive : l'angle monte de 40 % à 100 % pendant les premiers instants du drift
		local entree = if UI_TACTILE then math.clamp((os.clock() - driftDebut) / 0.9, 0.1, 1) else math.clamp(0.4 + 0.6 * (os.clock() - driftDebut) / (glisse.EntreeDrift or 0.5), 0.4, 1)
		angle *= entree
		local cibleCote = -driftSens * math.abs(vAvant) * math.tan(math.rad(math.clamp(angle, 8, 65)))
		vCote += (cibleCote - vCote) * math.clamp(dt * (glisse.RapiditeDrift or 5) * (if UI_TACTILE then 0.7 else 1), 0, 1)
	elseif auSol then
		vCote *= math.exp(-adherence * dt)
	end

	-- 3) Tourner (en drift, on tourne beaucoup plus : 360 possibles !)
	local facteur = math.clamp(math.abs(vAvant) / (if UI_TACTILE then 7 else 12), 0, 1)
	if driftAppuye then
		facteur = math.max(facteur, 0.7) -- on peut tourner sur place en drift
	end
	-- (📱 au téléphone, le drift fait tourner moins fort : moins de toupie, plus réaliste)
	local puissance = s.Rotation * (if driftAppuye then (if UI_TACTILE then 1 + (s.RotationDrift - 1) * 0.55 else s.RotationDrift) else 1)
	-- Stabilité : à pleine vitesse (hors drift), on braque un peu moins
	if not driftAppuye then
		puissance *= 1 - (if UI_TACTILE then 0.12 else 0.3) * math.clamp(math.abs(vAvant) / s.VitesseMax, 0, 1)
	end
	if UI_TACTILE and not driftAppuye then
		puissance *= 1.25 -- 📱 au doigt, le kart doit tourner plus vite et plus franchement
	end
	local sens = if vAvant < -1 then -1 else 1
	local rotationCible = -volantLisse * puissance * facteur * sens
	if driftSens ~= 0 then
		-- En drift : le kart tourne toujours dans le sens du drift (arc régulier),
		-- plus serré si on braque, plus large si on contre-braque
		local intention = math.clamp(volantLisse * driftSens, -1, 1)
		local cibleDrift = -driftSens * puissance * facteur * sens * (0.75 + 0.45 * intention)
		-- 📱 au téléphone : on passe du virage normal au drift en douceur (~0,9 s), pas d'un coup
		local rampe = if UI_TACTILE then math.clamp((os.clock() - driftDebut) / 0.9, 0, 1) else 1
		rotationCible = rotationCible * (1 - rampe) + cibleDrift * rampe
	end
	vitesseRotation += (rotationCible - vitesseRotation) * math.clamp(dt * (if UI_TACTILE and driftSens ~= 0 then 5 else 10), 0, 1)

	local nouvelleVitesse = avantPente * vAvant + droitePente * vCote + normaleSol * vSol
	-- Tapis roulant : il t'emporte au moins à sa vitesse, dans son sens
	local sensTapis = pieceSol and pieceSol:GetAttribute("Tapis")
	if typeof(sensTapis) == "Vector3" then
		local vitesseTapis = Config.Tapis and Config.Tapis.Vitesse or 32
		local leLong = nouvelleVitesse:Dot(sensTapis)
		if leLong < vitesseTapis then
			nouvelleVitesse += sensTapis * (vitesseTapis - leLong)
		end
	end
	ch.AssemblyLinearVelocity = nouvelleVitesse
	ch.AssemblyAngularVelocity = normaleSol * vitesseRotation

	-----------------------------------------------------------------
	-- SCORE DE DRIFT
	-----------------------------------------------------------------
	local angleGlisse = math.deg(math.atan2(math.abs(vCote), math.max(math.abs(vAvant), 0.01)))
	local enDrift = auSol and vitesse > Config.Score.VitesseMin and angleGlisse > Config.Score.AngleMin

	-- Choc : la caméra tremble selon la violence du choc
	if derniereVitesse - vitesse > Config.Score.SeuilChoc * 0.6 then
		-- Petit rebond vers l'arrière au lieu de rester collé au mur
		if auSol and math.abs(gaz) > 0.2 then
			ch.AssemblyLinearVelocity = ch.AssemblyLinearVelocity - avant * math.clamp((derniereVitesse - vitesse) * 0.25, 3, 10)
		end
		secousseImpact = math.max(secousseImpact, math.clamp((derniereVitesse - vitesse) / 30, 0.3, 1))
	end
	-- Choc contre un mur pendant un drift = drift perdu
	if drift.actif and derniereVitesse - vitesse > Config.Score.SeuilChoc then
		terminerDrift(false)
		enDrift = false
	end
	derniereVitesse = vitesse

	if enDrift then
		if not drift.actif then
			drift.actif = true
			blocDrift.Visible = true
		end
		drift.horsDrift = 0
		drift.temps += dt
		-- ANTI-TOUPIE : tourner en rond sur place (ou toujours du même côté) rapporte de moins en moins.
		-- 1) Est-ce qu'on AVANCE ? (distance à vol d'oiseau sur ~2,5 s / chemin parcouru)
		drift.chemin += vitesse * dt
		local maintenant = os.clock()
		if maintenant >= drift.prochainEch then
			drift.prochainEch = maintenant + 0.25
			table.insert(drift.echantillons, { ch.Position, drift.chemin })
			if #drift.echantillons > 10 then
				table.remove(drift.echantillons, 1)
			end
		end
		local facteurToupie = 1
		local ancien = drift.echantillons[1]
		if ancien and drift.chemin - ancien[2] > 25 then
			local avance = (ch.Position - ancien[1]).Magnitude / (drift.chemin - ancien[2])
			facteurToupie = math.clamp((avance - 0.15) / 0.4, 0.1, 1)
		end
		-- 2) Toujours dans le même sens ? Après un tour complet sans changer de côté, ça baisse
		if math.abs(rotationReelle) > 0.4 then
			if drift.angleSens ~= 0 and math.sign(rotationReelle) ~= math.sign(drift.angleSens) then
				drift.angleSens = 0 -- (changement de côté : beau drift enchaîné !)
			end
			drift.angleSens += rotationReelle * dt
		end
		local facteurSens = math.clamp(1 - (math.abs(drift.angleSens) - 2 * math.pi) / (4 * math.pi), 0.2, 1)
		drift.facteur = math.min(facteurToupie, facteurSens)
		-- le combo ne monte que pendant un VRAI drift (pas en tournant sur place)
		drift.combo = math.min(drift.combo + dt * Config.Score.ComboParSeconde * (if drift.facteur > 0.6 then 1 else 0), Config.Score.ComboMax)
		-- plus l'angle est beau (jusqu'à ~60°), plus ça rapporte
		local beaute = math.clamp(angleGlisse / 45, 0.3, 1.5)
		local gain = vitesse * beaute * drift.combo * Config.Score.PointsParStud * dt * drift.facteur
		if mouille then
			gain *= Config.Mouille.BonusPoints
		end
		drift.points += gain
	elseif drift.actif then
		drift.horsDrift += dt
		if drift.horsDrift > Config.Score.Tolerance then
			terminerDrift(true)
		end
	end

	if drift.actif then
		-- Compter les tours complets (360°)
		drift.rotation += rotationReelle * dt
		if math.abs(drift.rotation) >= 2 * math.pi then
			drift.rotation -= math.sign(drift.rotation) * 2 * math.pi
			drift.nb360 += 1
			-- 1er 360 : bonus plein ; les suivants valent de moins en moins (÷2 à chaque fois)
			local bonus = math.floor(Config.Score.Bonus360 * drift.combo * drift.facteur / (2 ^ (drift.nb360 - 1)))
			if bonus >= 5 then
				drift.points += bonus
				message(("360° !  +%d"):format(bonus), Color3.fromRGB(255, 150, 60), 0.8)
			end
		end
		local pts = math.floor(drift.points)
		pointsLabel.Text = ("+%d"):format(pts)
		joueur:SetAttribute("TutoDriftPoints", pts) -- (pour le tuto)
		comboLabel.Text = ("x%.1f%s"):format(drift.combo, if drift.facteur < 0.5 then "  🌀 TOUPIE : points réduits" elseif mouille then "  💧 BONUS EAU" else "")
		etoilesLabel.Text = texteEtoiles(nombreEtoiles(pts))
	end

	-----------------------------------------------------------------
	-- EFFETS : traces, fumée, eau, éclaboussures sur l'écran, caméra
	-----------------------------------------------------------------
	-- Glisse RÉELLE des pneus (0 à 1) : le crissement, les traces et la fumée suivent
	-- exactement ce qu'on voit (pas le score, qui continue un peu après la fin du drift)
	local glisseSon = if auSol and not mouille and vitesse > 10 then math.clamp((angleGlisse - 7) / 22, 0, 1) else 0
	kart.glisseSon = glisseSon
	local traces = auSol and not mouille and glisseSon > 0.2
	for _, t in ipairs(kart.trails) do
		t.Enabled = traces
	end
	for _, f in ipairs(kart.fumees) do
		f.Enabled = traces and vitesse > 15 and glisseSon > 0.35
	end
	local gerbes = mouille and vitesse > 8
	for _, e in ipairs(kart.eaux) do
		e.Enabled = gerbes
	end
	-- Étincelles : bleues, puis orange (2 étoiles), puis violettes (3 étoiles)
	local etoilesDrift = if drift.actif then nombreEtoiles(math.floor(drift.points)) else 0
	local couleurEtincelles = if etoilesDrift >= 3 then Color3.fromRGB(200, 90, 255)
		elseif etoilesDrift >= 2 then Color3.fromRGB(255, 150, 40)
		else Color3.fromRGB(90, 170, 255)
	for _, e in ipairs(kart.etincelles) do
		e.Enabled = drift.actif and auSol and vitesse > 20
		e.Color = ColorSequence.new(couleurEtincelles)
	end
	for _, f in ipairs(kart.flammes) do
		f.Enabled = tempsBoost > 0
	end
	for _, l in ipairs(kart.lumieresBoost) do
		l.Enabled = tempsBoost > 0
	end
	majLignesVitesse(math.clamp((vitesse - 45) / 40, 0, 0.7) + (if tempsBoost > 0 then 0.4 else 0), dt)
	local flouVoulu = if tempsBoost > 0 then 1.2 else 0 -- (à peine : l'image reste nette, la vitesse se voit aux lignes et au champ de vision)
	if workspace:GetAttribute("GraphismesLegers") or joueur:GetAttribute("GraphismesLegers") then
		flouVoulu = 0
	end
	flouVitesse.Size += (flouVoulu - flouVitesse.Size) * math.clamp(dt * 6, 0, 1)

	local maintenant = os.clock()
	if mouille and vitesse > 10 then
		if not etaitMouille then
			grosseEclaboussure()
			if kart.sons.eau then
				kart.sons.eau:Play()
			end
		elseif maintenant > prochaineGoutte then
			goutte()
			prochaineGoutte = maintenant + 0.25
		end
	end
	etaitMouille = mouille

	do
		local ratio = math.clamp(vitesse / s.VitesseMax, 0, 1.3)
		local sons = Config.Sons
		local m = kart.sons.moteur
		if m then
			-- Régime : suit la vitesse ; monte quand on accélère, quand les roues
			-- patinent en drift, en l'air (roues libres) et au boost
			local regime = (sons.RegimeRalenti or 0.8) + ((sons.RegimeMax or 1.25) - (sons.RegimeRalenti or 0.8)) * ratio
				+ math.max(gaz, 0) * 0.06
				+ kart.glisseSon * 0.06
				+ (if not auSol and math.abs(gaz) > 0.2 then 0.1 else 0)
				+ (if tempsBoost > 0 then 0.1 else 0)
			m.PlaybackSpeed += (regime - m.PlaybackSpeed) * math.clamp(dt * 8, 0, 1)
			-- (électrique : presque silencieux à l'arrêt, le sifflement monte avec la vitesse)
			local volume = 0.1 + math.abs(gaz) * 0.12 + math.min(ratio, 1) * 0.28 + (if tempsBoost > 0 then 0.1 else 0)
			m.Volume += (volume - m.Volume) * math.clamp(dt * 10, 0, 1)
		end
		local r = kart.sons.roulement
		if r then
			local voulu = if auSol then math.min(ratio, 1) * 0.22 else 0
			r.Volume += (voulu - r.Volume) * math.clamp(dt * 10, 0, 1)
			r.PlaybackSpeed = 0.8 + 0.4 * math.min(ratio, 1)
		end
		-- (pendant la cinématique d'arrestation, le kart se fait discret : on entend la police)
		local discret = if joueur:GetAttribute("CinematiqueArrestation") then 0.2 else 1
		if m then
			m.Volume *= discret
		end
		if r then
			r.Volume *= discret
		end
		local d = kart.sons.drift
		if d then
			-- monte TRÈS vite (dès que les pneus glissent) et retombe vite quand ils accrochent
			local voulu = kart.glisseSon * (0.3 + 0.45 * math.min(ratio, 1))
			local vitesseFondu = if voulu > d.Volume then 30 else 14
			d.Volume += (voulu - d.Volume) * math.clamp(dt * vitesseFondu, 0, 1)
			d.PlaybackSpeed = 0.92 + 0.16 * math.min(ratio, 1)
		end
		local b = kart.sons.boost
		if b and b.IsPlaying and tempsBoost <= 0 then
			-- le boost est fini : le souffle s'éteint en même temps que les flammes
			b.Volume = math.max(b.Volume - dt * 4, 0)
			if b.Volume <= 0.01 then
				b:Stop()
			end
		end
	end

	-- Sensation de vitesse : le champ de vision s'élargit quand on va vite
	local fovBase = if modeCamera == "gopro" then Config.Camera.ChampGoPro else 70
	local fovCible = fovBase + math.clamp(vitesse, 0, 80) * (if modeCamera == "gopro" then 0.12 else 0.3) + (if tempsBoost > 0 then (Config.Camera.ChampBoost or 14) * math.clamp(forceBoost / 1.4, 0.5, 1.6) else 0)
	-- Le champ de vision s'ouvre VITE (effet « coup de boost ») et se referme doucement
	local vitesseFov = if fovCible > camera.FieldOfView then 9 else 3
	camera.FieldOfView += (fovCible - camera.FieldOfView) * math.clamp(dt * vitesseFov, 0, 1)

	vitesseLabel.Text = ("%d km/h"):format(math.floor(vitesse + 0.5))

	-- L'écran digital du volant (bien visible en caméra GoPro, touche V)
	local ecran = kart.tableau
	if ecran then
		local ratio = math.clamp(vitesse / s.VitesseMax, 0, 1.4)
		local regime = 1500 + ratio * 6300 + (if drift.actif then 600 else 0) + math.random(-40, 40)
		local lVitesse = ecran:FindFirstChild("Vitesse") :: TextLabel?
		local lRegime = ecran:FindFirstChild("Regime") :: TextLabel?
		local lPiste = ecran:FindFirstChild("Piste") :: TextLabel?
		local lEtat = ecran:FindFirstChild("Etat") :: TextLabel?
		local barreR = ecran:FindFirstChild("BarreRegime")
		local rempli = barreR and barreR:FindFirstChild("Remplissage") :: Frame?
		if lVitesse then
			lVitesse.Text = ("%03d"):format(math.floor(vitesse + 0.5))
		end
		if lRegime then
			lRegime.Text = ("%d TR/MIN"):format(math.floor(regime / 100) * 100)
		end
		if lPiste then
			lPiste.Text = if mouille then "MOUILLÉ" else "SEC"
			lPiste.TextColor3 = if mouille then Color3.fromRGB(90, 190, 255) else Color3.fromRGB(255, 200, 60)
		end
		if lEtat then
			lEtat.Text = if tempsBoost > 0 then "BOOST !" elseif drift.actif then ("DRIFT x%.1f"):format(drift.combo) else ""
			lEtat.TextColor3 = if tempsBoost > 0 then Color3.fromRGB(255, 150, 40) else Color3.fromRGB(120, 255, 140)
		end
		if rempli then
			local r = math.clamp((regime - 1500) / 7000, 0, 1)
			rempli.Size = UDim2.fromScale(r, 1)
			rempli.BackgroundColor3 = if r > 0.85 then Color3.fromRGB(255, 60, 60) elseif r > 0.6 then Color3.fromRGB(255, 190, 50) else Color3.fromRGB(90, 200, 255)
		end
	end

	-- Diagnostic : on accélère depuis 2,5 s mais le kart ne bouge pas
	if math.abs(gaz) > 0.5 and vitesse < 1.5 and not (depart and depart.etape < 4) then
		tempsBloque += dt
	else
		tempsBloque = 0
	end
	if tempsBloque > 2.5 and not diagnosticAffiche then
		diagnosticAffiche = true
		local controleServeur = ch.ReceiveAge > 0 -- (0 = c'est bien ton ordinateur qui contrôle le kart)
		local raison = if ch.Anchored then "le kart est bloqué (ancré)"
			elseif not auSol then "le kart ne touche pas le sol"
			elseif controleServeur then "le serveur n'a pas donné le contrôle du kart"
			else "obstacle devant le kart ?"
		-- (sur téléphone : pas de touche R, c'est la pilule « COINCÉ ? » qui redresse)
		message("⚠ KART BLOQUÉ : " .. raison .. (if UI_TACTILE then " · touche COINCÉ ?" else " · appuie sur R"), Color3.fromRGB(255, 120, 80), 5)
		warn(("[Diagnostic kart] bloqué : %s (ReceiveAge=%.2f, au sol=%s, ancré=%s)"):format(raison, ch.ReceiveAge, tostring(auSol), tostring(ch.Anchored)))
		task.delay(6, function()
			diagnosticAffiche = false
		end)
	end
end)

---------------------------------------------------------------------
-- NÉONS ARC-EN-CIEL : ils changent de couleur en continu
---------------------------------------------------------------------
local kartsArcEnCiel: { { parties: { BasePart }, lumieres: { PointLight }, pastel: boolean? } } = {}
local gyrosPolice: { BasePart } = {}
local prochainScan = 0

local function scannerArcEnCiel()
	kartsArcEnCiel = {}
	gyrosPolice = {}
	local candidats = {}
	local dossier = workspace:FindFirstChild("KartsJoueurs")
	if dossier then
		for _, m in ipairs(dossier:GetChildren()) do
			table.insert(candidats, m)
		end
	end
	local apercuGarage = workspace:FindFirstChild("ApercuGarage")
	if apercuGarage then
		table.insert(candidats, apercuGarage)
	end
	-- Les karts exposés dans le garage (dont le kart exclusif) et son socle lumineux
	local carteMall = workspace:FindFirstChild("GoldenMall")
	local garageVIP = carteMall and carteMall:FindFirstChild("GarageVIP")
	if garageVIP then
		local socles = { parties = {}, lumieres = {} }
		for _, m in ipairs(garageVIP:GetChildren()) do
			if m:IsA("Model") and string.sub(m.Name, 1, 8) == "Vitrine_" then
				table.insert(candidats, m)
			elseif m:IsA("BasePart") and m:GetAttribute("ArcEnCiel") then
				table.insert(socles.parties, m)
				for _, l in ipairs(m:GetChildren()) do
					if l:IsA("PointLight") then
						table.insert(socles.lumieres, l)
					end
				end
			end
		end
		if #socles.parties > 0 then
			table.insert(kartsArcEnCiel, socles)
		end
	end
	-- Les karts géants en vitrine dans l'atrium (le kart Licorne y est arc-en-ciel aussi)
	local decorLuxe = carteMall and carteMall:FindFirstChild("DecorLuxe")
	if decorLuxe then
		for _, m in ipairs(decorLuxe:GetChildren()) do
			if m:IsA("Model") and string.sub(m.Name, 1, 14) == "VitrineGeante_" then
				table.insert(candidats, m)
			end
		end
	end
	for _, m in ipairs(candidats) do
		if m:GetAttribute("Police") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.Name == "GyroPolice" then
					table.insert(gyrosPolice, d)
				end
			end
		end
		if m:GetAttribute("CarrosserieArcEnCiel") then
			local entree = { parties = {}, lumieres = {}, pastel = m:GetAttribute("ArcEnCielPastel") == true }
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d:GetAttribute("Peinture") == "Carrosserie" then
					table.insert(entree.parties, d)
				end
			end
			table.insert(kartsArcEnCiel, entree)
		end
		-- Pièces décoratives toujours arc-en-ciel (ailes du kart exclusif...)
		local deco = { parties = {}, lumieres = {}, pastel = true }
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("ArcEnCiel") then
				table.insert(deco.parties, d)
			end
		end
		if #deco.parties > 0 then
			table.insert(kartsArcEnCiel, deco)
		end
		if m:GetAttribute("NeonArcEnCiel") then
			local entree = { parties = {}, lumieres = {} }
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d:GetAttribute("Peinture") == "Neon" then
					table.insert(entree.parties, d)
				elseif d:IsA("PointLight") and d.Name == "LumiereNeon" then
					table.insert(entree.lumieres, d)
				end
			end
			table.insert(kartsArcEnCiel, entree)
		end
	end
end

RunService.Heartbeat:Connect(function()
	local maintenant = os.clock()
	if maintenant > prochainScan then
		prochainScan = maintenant + 1
		scannerArcEnCiel()
	end
	-- Gyrophares police : rouge / bleu qui alternent
	local alterne = math.floor(maintenant * 5) % 2 == 0
	for i, g in ipairs(gyrosPolice) do
		local rouge = (i % 2 == 1) == alterne
		g.Color = if rouge then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
	end
	if #kartsArcEnCiel == 0 then
		return
	end
	-- Une « vague » de couleurs qui parcourt le kart (chaque pièce est un peu décalée)
	local teinte = maintenant * 0.25
	for _, k in ipairs(kartsArcEnCiel) do
		local saturation = if k.pastel then 0.5 else 0.9
		for i, p in ipairs(k.parties) do
			p.Color = Color3.fromHSV((teinte + i * 0.06) % 1, saturation, 1)
		end
		local couleur = Color3.fromHSV(teinte % 1, 0.9, 1)
		for _, l in ipairs(k.lumieres) do
			l.Color = couleur
		end
	end
end)

---------------------------------------------------------------------
-- TAPIS ROULANTS : les marches défilent (effet visuel, chez toi seulement)
---------------------------------------------------------------------
local marchesTapis: { { part: BasePart, rampe: BasePart, decalage: number } } = {}
local ESPACE_MARCHES = 4

local function preparerTapis()
	local carte = workspace:WaitForChild("GoldenMall", 30)
	local dossierRampes = carte and carte:WaitForChild("Rampes", 30)
	if not dossierRampes then
		return
	end
	local dossierMarches = Instance.new("Folder")
	dossierMarches.Name = "MarchesTapis"
	dossierMarches.Parent = workspace
	for _, rampe in ipairs(dossierRampes:GetChildren()) do
		if rampe:IsA("BasePart") and rampe:GetAttribute("Tapis") then
			local longueur = rampe:GetAttribute("Longueur") or rampe.Size.Z
			for k = 0, math.floor(longueur / ESPACE_MARCHES) - 1 do
				local m = Instance.new("Part")
				m.Name = "Marche"
				m.Size = Vector3.new(rampe.Size.X - 1.4, 0.06, 0.5)
				m.Color = Color3.fromRGB(150, 155, 165)
				m.Material = Enum.Material.Metal
				m.Anchored = true
				m.CanCollide = false
				m.CanQuery = false
				m.CanTouch = false
				m.CastShadow = false
				m.Parent = dossierMarches
				table.insert(marchesTapis, { part = m, rampe = rampe, decalage = k * ESPACE_MARCHES })
			end
		end
	end
end
task.spawn(preparerTapis)

RunService.RenderStepped:Connect(function()
	if #marchesTapis == 0 then
		return
	end
	local t = os.clock()
	local vitesse = (Config.Tapis and Config.Tapis.Vitesse or 32) * 0.5
	for _, m in ipairs(marchesTapis) do
		local r = m.rampe
		local longueur = r:GetAttribute("Longueur") or r.Size.Z
		local sens = r:GetAttribute("Tapis")
		-- Le tapis qui monte fait défiler les marches vers le haut (vers -Z de la rampe)
		local monte = typeof(sens) == "Vector3" and sens:Dot(r.CFrame.LookVector) > 0
		local d = (m.decalage + t * vitesse) % longueur
		local z = if monte then longueur / 2 - d else -longueur / 2 + d
		m.part.CFrame = r.CFrame * CFrame.new(0, r.Size.Y / 2 + 0.04, z)
	end
end)

---------------------------------------------------------------------
-- Filet de sécurité : si les commandes sont restées bloquées par erreur
-- (intro ou menu du garage), on les réactive.
task.spawn(function()
	while true do
		task.wait(1)
		-- Rattrapage : assis dans un kart, mais la conduite n'est pas active
		local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
		local siegeActuel = h and h.SeatPart
		if not kart and siegeActuel and siegeActuel:IsA("Seat") and siegeActuel.Parent and siegeActuel.Parent:GetAttribute("KartType") then
			entrerDansKart(siegeActuel)
		end
		if joueur:GetAttribute("IntroFinie") and not joueur:GetAttribute("MenuGarage") and not joueur:GetAttribute("EnSalle") then
			controles:Enable()
			if not kart and camera.CameraType == Enum.CameraType.Scriptable and not joueur:GetAttribute("CameraGarage") and not joueur:GetAttribute("EnCeremonie") then
				camera.CameraType = Enum.CameraType.Custom
			end
		end
	end
end)

---------------------------------------------------------------------
-- LES MAINS SUR LE VOLANT : chaque pilote (toi et les autres joueurs) a les deux
-- mains posées sur le volant de SON kart, quelle que soit la taille de l'avatar.
-- Cinématique inverse (IKControl) : la main va sur la prise du volant, le coude
-- part vers l'extérieur. Personnages R15 (en R6, la pose assise normale).
---------------------------------------------------------------------
local pilotesIK: { [Humanoid]: { kart: Model, controles: { IKControl } } } = {}

local function prisesDuVolant(kart: Model): (Attachment?, Attachment?, Attachment?, Attachment?)
	local volant = kart:FindFirstChild("Volant", true) :: BasePart?
	local chassis = kart.PrimaryPart
	if not volant or not chassis then
		return nil
	end
	local function prise(nom: string, position: Vector3): Attachment
		local a = volant:FindFirstChild(nom) :: Attachment?
		if not a then
			local nouvelle = Instance.new("Attachment")
			nouvelle.Name = nom
			nouvelle.Parent = volant
			nouvelle.WorldPosition = position -- (posée une fois : elle suit ensuite le volant)
			a = nouvelle
		end
		return a :: Attachment
	end
	local droite = chassis.CFrame.RightVector
	local haut = chassis.CFrame.UpVector
	local arriere = -chassis.CFrame.LookVector
	local rayon = volant.Size.Y / 2 * 0.92 -- (sur le bord du volant, à « 9 h 15 »)
	local mainD = prise("PriseDroite", volant.Position + droite * rayon)
	local mainG = prise("PriseGauche", volant.Position - droite * rayon)
	-- Les coudes : vers l'extérieur, un peu en bas et en arrière
	local coudeD = prise("CoudeDroit", volant.Position + droite * (rayon + 1.6) - haut * 0.9 + arriere * 1.2)
	local coudeG = prise("CoudeGauche", volant.Position - droite * (rayon + 1.6) - haut * 0.9 + arriere * 1.2)
	return mainD, mainG, coudeD, coudeG
end

local function enleverIK(h: Humanoid)
	local e = pilotesIK[h]
	if e then
		for _, c in ipairs(e.controles) do
			c:Destroy()
		end
		pilotesIK[h] = nil
	end
end

local function poserMains(h: Humanoid, pilote: Model, kart: Model)
	local e = pilotesIK[h]
	if e and e.kart == kart then
		return -- (déjà fait)
	end
	enleverIK(h)
	local mainD, mainG, coudeD, coudeG = prisesDuVolant(kart)
	if not mainD or not h:FindFirstChildOfClass("Animator") then
		return
	end
	local controles = {}
	for _, cote in ipairs({ { "Right", mainD, coudeD }, { "Left", mainG, coudeG } }) do
		local epaule = pilote:FindFirstChild(cote[1] .. "UpperArm")
		local main = pilote:FindFirstChild(cote[1] .. "Hand")
		if epaule and main then
			local ik = Instance.new("IKControl")
			ik.Name = "MainVolant" .. cote[1]
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = epaule
			ik.EndEffector = main
			ik.Target = cote[2]
			ik.Pole = cote[3]
			ik.Weight = 1
			ik.SmoothTime = 0.04
			ik.Parent = h
			table.insert(controles, ik)
		end
	end
	-- 🕹️ Le LEVIER DE DRIFT (à droite du siège) : la main droite y va pendant les drifts
	local levier: Attachment?, coudeLevier: Attachment? = nil, nil
	local poignee = kart:FindFirstChild("PoigneeLevier", true) :: BasePart?
	local chassis = kart.PrimaryPart
	if poignee and chassis and not poignee:GetAttribute("Cache") then
		levier = poignee:FindFirstChild("PriseLevier") :: Attachment?
		if not levier then
			local a = Instance.new("Attachment")
			a.Name = "PriseLevier"
			a.Parent = poignee
			a.WorldPosition = poignee.Position + chassis.CFrame.UpVector * 0.05
			levier = a
		end
		coudeLevier = poignee:FindFirstChild("CoudeLevier") :: Attachment?
		if not coudeLevier then
			local a = Instance.new("Attachment")
			a.Name = "CoudeLevier"
			a.Parent = poignee
			a.WorldPosition = poignee.Position + chassis.CFrame.RightVector * 1.2 + chassis.CFrame.UpVector * 0.6 - chassis.CFrame.LookVector * 0.6
			coudeLevier = a
		end
	end
	pilotesIK[h] = {
		kart = kart, controles = controles, ikDroite = (if controles[1] and controles[1].Name == "MainVolantRight" then controles[1] else nil),
		volantD = mainD, coudeVolantD = coudeD, levier = levier, coudeLevier = coudeLevier, surLevier = false,
	}
end

-- Le pilote drifte-t-il ? Le kart glisse de côté (pour TOUS les karts), ou bien,
-- pour MON kart, le bouton DRIFT est appuyé (la main part au levier dès l'appui).
local function piloteEnDrift(k: Model): boolean
	if kart and kart.modele == k and driftAppuye == true and kart.chassis.AssemblyLinearVelocity.Magnitude > 4 then
		return true
	end
	local ch = k.PrimaryPart
	if not ch then
		return false
	end
	local v = ch.AssemblyLinearVelocity
	local plat = Vector3.new(v.X, 0, v.Z)
	if plat.Magnitude < 10 then
		return false
	end
	local av = ch.CFrame.LookVector
	av = Vector3.new(av.X, 0, av.Z)
	if av.Magnitude < 0.1 then
		return false
	end
	return math.abs(plat.Unit:Dot(av.Unit)) < 0.96 -- (plus de ~16° de glisse)
end

local function majLevier(h: Humanoid, k: Model)
	local e = pilotesIK[h] :: any
	if not e or not e.levier or not e.ikDroite or not e.ikDroite.Parent then
		return
	end
	local surLevier = piloteEnDrift(k)
	if surLevier ~= e.surLevier then
		e.surLevier = surLevier
		local ik = e.ikDroite :: IKControl
		ik.SmoothTime = if surLevier then 0.05 else 0.09 -- (geste vif vers le levier, retour au volant un peu plus doux)
		ik.Target = if surLevier then e.levier else e.volantD
		ik.Pole = if surLevier then e.coudeLevier else e.coudeVolantD
	end
end

local tourIK = 0
-- MON pilote : vérifié à CHAQUE image (la main part au levier en même temps que le drift)
RunService.RenderStepped:Connect(function()
	local k = kart and kart.modele
	if not k then
		return
	end
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if h and pilotesIK[h] then
		pcall(majLevier, h, k)
	end
end)
task.spawn(function()
	while true do
		task.wait(0.08) -- (rapide : la main part au levier dès le début du drift)
		tourIK += 1
		local vus: { [Humanoid]: boolean } = {}
		local dossier = workspace:FindFirstChild("KartsJoueurs")
		for _, k in ipairs(dossier and dossier:GetChildren() or {}) do
			local siege = k:FindFirstChild("Siege") :: Seat?
			local h = siege and siege.Occupant
			local pilote = h and h.Parent
			if h and pilote and pilote:IsA("Model") and k:IsA("Model") then
				vus[h] = true
				if tourIK % 3 == 0 or not pilotesIK[h] then
					pcall(poserMains, h, pilote, k)
				end
				pcall(majLevier, h, k)
			end
		end
		-- Descendu du kart (ou kart supprimé) : les bras redeviennent normaux
		for h in pairs(pilotesIK) do
			if not vus[h] or not h.Parent then
				enleverIK(h)
			end
		end
	end
end)
