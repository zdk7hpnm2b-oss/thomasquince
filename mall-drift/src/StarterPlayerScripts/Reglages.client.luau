--[[
	Reglages (LocalScript, dans StarterPlayerScripts)

	⚙️ La page RÉGLAGES (bouton ⚙️ en haut à droite du menu, à côté de 🎵 et des langues) :
	  • 🎵 Volume de la musique          • 🔊 Volume des effets (kart + ambiance du mall)
	  • 🎮 Sensibilité du volant         • 🎥 Caméra au départ (Arrière / GoPro)
	  • ✨ Graphismes (Auto / Beau / Fluide)
	  • ⚡ Accélération auto (seulement sur téléphone / tablette)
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
local function changer(cle: string, v: any)
	joueur:SetAttribute(cle, v)
	sauver()
end

---------------------------------------------------------------------
-- LA FENÊTRE
---------------------------------------------------------------------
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
fenetre.Size = UDim2.fromOffset(560, 470)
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
	echelle.Scale = math.clamp(math.min((vue.X - 40) / 560, (vue.Y - 30) / 470), 0.45, 1.2)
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
	marge.PaddingTop = UDim.new(0, 7)
	marge.PaddingBottom = UDim.new(0, 7)
	marge.PaddingLeft = UDim.new(0, 6)
	marge.PaddingRight = UDim.new(0, 6)
	marge.Parent = b
	return b
end

texte(fenetre, "⚙️ RÉGLAGES", UDim2.new(0.6, 0, 0, 40), UDim2.fromOffset(24, 16), OR)
local fermer = bouton(fenetre, "✕", UDim2.fromOffset(44, 44), UDim2.new(1, -60, 0, 14))
fermer.BackgroundColor3 = Color3.fromRGB(200, 40, 50)

local majs: { () -> () } = {}
local y = 76
local HAUTEUR_LIGNE = 62

-- Ligne avec −  [valeur]  +
local function ligneCurseur(titre: string, cle: string, mini: number, maxi: number, pas: number, format: (number) -> string)
	texte(fenetre, titre, UDim2.new(0, 250, 0, 30), UDim2.fromOffset(24, y + 12))
	local moins = bouton(fenetre, "−", UDim2.fromOffset(52, 46), UDim2.fromOffset(290, y + 4))
	local affichage = texte(fenetre, "", UDim2.fromOffset(110, 34), UDim2.fromOffset(348, y + 10), OR)
	affichage.TextXAlignment = Enum.TextXAlignment.Center
	local plus = bouton(fenetre, "+", UDim2.fromOffset(52, 46), UDim2.fromOffset(464, y + 4))
	local function maj()
		affichage.Text = format(valeur(cle) or 1)
	end
	moins.Activated:Connect(function()
		changer(cle, math.clamp(math.floor(((valeur(cle) or 1) - pas) * 100 + 0.5) / 100, mini, maxi))
	end)
	plus.Activated:Connect(function()
		changer(cle, math.clamp(math.floor(((valeur(cle) or 1) + pas) * 100 + 0.5) / 100, mini, maxi))
	end)
	joueur:GetAttributeChangedSignal(cle):Connect(maj)
	table.insert(majs, maj)
	y += HAUTEUR_LIGNE
end

-- Ligne avec des choix [A] [B] [C]
local function ligneChoix(titre: string, cle: string, choix: { { any } })
	texte(fenetre, titre, UDim2.new(0, 250, 0, 30), UDim2.fromOffset(24, y + 12))
	local largeur = math.floor((226 - (#choix - 1) * 6) / #choix)
	local boutons = {}
	for i, c in ipairs(choix) do
		local b = bouton(fenetre, c[2], UDim2.fromOffset(largeur, 46), UDim2.fromOffset(290 + (i - 1) * (largeur + 6), y + 4))
		b.Activated:Connect(function()
			changer(cle, c[1])
		end)
		boutons[i] = b
	end
	local function maj()
		for i, c in ipairs(choix) do
			local choisi = valeur(cle) == c[1]
			boutons[i].BackgroundColor3 = if choisi then OR else CASE
			boutons[i].TextColor3 = if choisi then Color3.fromRGB(20, 20, 25) else Color3.new(1, 1, 1)
		end
	end
	joueur:GetAttributeChangedSignal(cle):Connect(maj)
	table.insert(majs, maj)
	y += HAUTEUR_LIGNE
end

local function pourcent(v: number): string
	return ("%d %%"):format(math.floor(v * 100 + 0.5))
end
ligneCurseur("🎵 Musique", "VolumeMusique", 0, 1, 0.1, pourcent)
ligneCurseur("🔊 Effets et ambiance", "VolumeEffets", 0, 1, 0.1, pourcent)
ligneCurseur("🎮 Sensibilité du volant", "SensibiliteVolant", 0.5, 1.5, 0.1, pourcent)
ligneChoix("🎥 Caméra au départ", "CameraDefaut", { { "derriere", "Arrière" }, { "gopro", "GoPro" } })
ligneChoix("✨ Graphismes", "Graphismes", { { "auto", "Auto" }, { "beau", "Beau" }, { "fluide", "Fluide" } })
if Ecran.Tactile() then
	ligneChoix("⚡ Accélération auto", "GazAuto", { { true, "Oui" }, { false, "Non" } })
end
fenetre.Size = UDim2.fromOffset(560, y + 16)

local function majTout()
	for _, f in ipairs(majs) do
		f()
	end
end

local function ouvrir(ouverte: boolean)
	gui.Enabled = ouverte
	if ouverte then
		majTout()
		majEchelle()
		local base = echelle.Scale
		echelle.Scale = base * 0.85
		TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	end
end
fermer.Activated:Connect(function()
	ouvrir(false)
end)
voile.Activated:Connect(function()
	ouvrir(false)
end)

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
	b.Size = UDim2.new(0, 40, 0, 36)
	b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = "⚙️"
	b.ZIndex = 22
	b:SetAttribute("SansTraduction", true)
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
	-- (le menu se ferme : la page aussi)
	if menu:IsA("GuiObject") then
		menu:GetPropertyChangedSignal("Visible"):Connect(function()
			if not menu.Visible then
				ouvrir(false)
			end
		end)
	end
end)
