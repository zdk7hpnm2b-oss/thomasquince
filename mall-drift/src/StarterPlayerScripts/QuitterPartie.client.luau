--[[
	QuitterPartie  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : QuitterPartie

	🚪 Un petit bouton « 🏠 » en haut à droite PENDANT une partie (Police vs Fugitifs,
	Drift Battle, Chrono) : on peut quitter quand on veut et revenir au MENU du jeu
	pour choisir un autre mode. Une petite carte demande confirmation (pas de clic par erreur).
	(En Entraînement, le bouton ☰ MENU est déjà là : celui-ci reste caché.)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
if not remotes then
	return
end
local Partie = remotes:WaitForChild("Partie", 30) :: RemoteEvent?

local TACTILE = Ecran.InterfaceTactile()
local VIOLET = Color3.fromRGB(110, 60, 220)
local FOND = Color3.fromRGB(18, 18, 26)
local OR = Color3.fromRGB(255, 200, 60)

local gui = Instance.new("ScreenGui")
gui.Name = "QuitterPartie"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.IgnoreGuiInset = true
gui.Parent = joueur:WaitForChild("PlayerGui")

-- Le bouton : petit et rond, juste une maison
local bouton = Instance.new("TextButton")
bouton.Name = "BoutonQuitter"
bouton.AnchorPoint = Vector2.new(1, 0)
bouton.Size = UDim2.fromOffset(46, 46)
bouton.BackgroundColor3 = VIOLET
bouton.BackgroundTransparency = 0.15
bouton.Text = "🏠"
bouton.TextScaled = true
bouton.Font = Enum.Font.GothamBold
bouton.TextColor3 = Color3.new(1, 1, 1)
bouton.Visible = false
bouton:SetAttribute("SansTraduction", true)
bouton.Parent = gui
Instance.new("UICorner", bouton).CornerRadius = UDim.new(0.5, 0)
do
	local bord = Instance.new("UIStroke")
	bord.Thickness = 2
	bord.Color = Color3.new(1, 1, 1)
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = bouton
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 9)
	marge.PaddingBottom = UDim.new(0, 9)
	marge.Parent = bouton
end

local function placer()
	local _, droite = Ecran.Marges()
	if TACTILE then
		-- (dans la rangée de la barre Roblox, là où est le ☰ hors partie)
		local barreRoblox = GuiService.TopbarInset
		local y = if barreRoblox.Height > 0 then barreRoblox.Min.Y + (barreRoblox.Height - 46) / 2 else 6
		bouton.Position = UDim2.new(1, -droite - 10, 0, math.max(2, y))
	else
		-- (sous le score, en haut à droite, juste à GAUCHE de l'engrenage ⚙ des réglages,
		--  qui prend la place du ☰ MENU pendant les parties)
		bouton.Position = UDim2.new(1, -16 - 46 - 10, 0, 128)
	end
end
placer()
-- Sur ordinateur : même taille et même hauteur que l'engrenage ⚙, juste à sa gauche
if not TACTILE then
	task.spawn(function()
		while gui.Parent do
			task.wait(0.25)
			local reglages = joueur.PlayerGui:FindFirstChild("ReglagesEnJeu")
			local engrenage = reglages and reglages:FindFirstChild("BoutonReglagesJeu", true) :: GuiObject?
			if bouton.Visible and engrenage and engrenage.Visible and engrenage.AbsoluteSize.X > 0 then
				local p, s = engrenage.AbsolutePosition, engrenage.AbsoluteSize
				local origine = gui.AbsolutePosition
				bouton.AnchorPoint = Vector2.new(0, 0)
				bouton.Size = UDim2.fromOffset(s.X, s.Y)
				bouton.Position = UDim2.fromOffset(p.X - origine.X - 10 - s.X, p.Y - origine.Y)
			end
		end
	end)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placer)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(placer)

-- La carte de confirmation
local voile = Instance.new("TextButton")
voile.Name = "Voile"
voile.Size = UDim2.fromScale(1, 1)
voile.BackgroundColor3 = Color3.new(0, 0, 0)
voile.BackgroundTransparency = 0.45
voile.Text = ""
voile.AutoButtonColor = false
voile.Visible = false
voile.ZIndex = 10
voile.Parent = gui

local carte = Instance.new("Frame")
carte.AnchorPoint = Vector2.new(0.5, 0.5)
carte.Position = UDim2.fromScale(0.5, 0.5)
carte.Size = UDim2.fromOffset(360, 190)
carte.BackgroundColor3 = FOND
carte.ZIndex = 11
carte.Parent = voile
Instance.new("UICorner", carte).CornerRadius = UDim.new(0, 18)
-- Un bouton invisible sous les textes de la carte : il « prend » les clics sur la carte,
-- pour que seul un clic EN DEHORS de la carte la ferme (avant, cliquer sur le texte la fermait)
do
	local fondCarte = Instance.new("TextButton")
	fondCarte.Name = "FondCarte"
	fondCarte.Size = UDim2.fromScale(1, 1)
	fondCarte.BackgroundTransparency = 1
	fondCarte.Text = ""
	fondCarte.AutoButtonColor = false
	fondCarte.ZIndex = 11
	fondCarte.Parent = carte
end
do
	local bord = Instance.new("UIStroke")
	bord.Color = OR
	bord.Thickness = 2
	bord.Parent = carte
	local echelle = Instance.new("UIScale")
	echelle.Scale = Ecran.Facteur()
	echelle.Parent = carte
end

local function texte(t: string, taille: UDim2, position: UDim2, couleur: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = taille
	l.Position = position
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextWrapped = true
	l.TextColor3 = couleur
	l.Text = t
	l.ZIndex = 12
	l.Parent = carte
	return l
end
texte("Quitter la partie ?", UDim2.new(1, -30, 0, 34), UDim2.fromOffset(15, 16), OR)
local detail = texte("Tu reviens au menu pour choisir un autre jeu.", UDim2.new(1, -30, 0, 44), UDim2.fromOffset(15, 56), Color3.fromRGB(225, 225, 235))

local function bouttonCarte(t: string, couleur: Color3, x: number): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(150, 46)
	b.Position = UDim2.fromOffset(x, 124)
	b.BackgroundColor3 = couleur
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = t
	b.ZIndex = 12
	b.Parent = carte
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 9)
	marge.PaddingBottom = UDim.new(0, 9)
	marge.Parent = b
	return b
end
local oui = bouttonCarte("Oui, quitter", Color3.fromRGB(220, 60, 60), 20)
local non = bouttonCarte("Non, je reste", Color3.fromRGB(60, 160, 90), 190)

local ROLES_PARTIE = { Police = true, Fugitif = true, Battle = true, Chrono = true }

local function maj()
	local role = joueur:GetAttribute("Role")
	local enPartie = type(role) == "string" and ROLES_PARTIE[role] == true
	bouton.Visible = enPartie and not joueur:GetAttribute("EnCeremonie") and not joueur:GetAttribute("CacherBoutons")
		and not joueur:GetAttribute("EnTuto")
	if not enPartie then
		voile.Visible = false
	end
end
for _, nom in ipairs({ "Role", "EnCeremonie", "CacherBoutons", "EnTuto" }) do
	joueur:GetAttributeChangedSignal(nom):Connect(maj)
end
maj()

bouton.Activated:Connect(function()
	local role = joueur:GetAttribute("Role")
	detail.Text = if role == "Police" or role == "Fugitif"
		then "Tu reviens au menu. Tu ne gagnes pas les récompenses de cette manche."
		else "Tu reviens au menu pour choisir un autre jeu."
	voile.Visible = true
end)
non.Activated:Connect(function()
	voile.Visible = false
end)
voile.Activated:Connect(function()
	voile.Visible = false
end)

local quitteEnCours = false
oui.Activated:Connect(function()
	voile.Visible = false
	if quitteEnCours then
		return
	end
	quitteEnCours = true
	local role = joueur:GetAttribute("Role")
	if role == "Chrono" then
		local chrono = remotes:FindFirstChild("Chrono") :: RemoteEvent?
		if chrono then
			chrono:FireServer("quitter")
		end
	elseif Partie then
		Partie:FireServer({ type = "quitterPartie" })
	end
	-- Dès que la partie est finie pour nous, le menu s'ouvre
	local debut = os.clock()
	while joueur:GetAttribute("Role") ~= nil and os.clock() - debut < 5 do
		task.wait(0.1)
	end
	task.wait(0.4)
	if joueur:GetAttribute("Role") == nil then
		joueur:SetAttribute("OuvrirMenu", true)
	end
	quitteEnCours = false
end)
