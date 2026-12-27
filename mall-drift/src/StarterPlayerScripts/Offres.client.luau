--[[
	Offres (LocalScript, dans StarterPlayerScripts)

	Les fenêtres qui arrivent AU BON MOMENT (idée reprise de Car Wash) :
	  🆕 NOUVEAUTÉS     : une fois par mise à jour (Config.Nouveautes.Version), dès que le menu s'affiche
	  🎁 PACK DE DÉPART : une seule fois, après quelques minutes de jeu, s'il n'est pas déjà acheté
	  💰 IL TE MANQUE…  : quand un kart est trop cher, le plus petit pack de pièces qui suffit
	Jamais pendant le tuto, une manche, la recherche en ligne ou une autre fenêtre.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local Langue = require(ReplicatedStorage:WaitForChild("Langue"))
local T = function(s: string): string -- (texte sur plusieurs lignes : on traduit chaque morceau)
	local ok, r = pcall(Langue.T, s)
	return if ok and type(r) == "string" then r else s
end
local playerGui = joueur:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Cadeaux = remotes:WaitForChild("Cadeaux", 120) :: RemoteFunction
local menu = playerGui:WaitForChild("PartieHUD", 120):WaitForChild("Menu", 120) :: Frame

local POLICE = Font.fromEnum(Enum.Font.FredokaOne)
local OR = Color3.fromRGB(255, 200, 60)
local VERT = Color3.fromRGB(50, 170, 90)
local debutSession = os.clock()

local gui = Instance.new("ScreenGui")
gui.Name = "Offres"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 41 -- (au-dessus du menu et du garage, comme la pop-up de la roue)
gui.Enabled = false
gui.Parent = playerGui

local voile = Instance.new("TextButton") -- (cliquer à côté = fermer)
voile.Size = UDim2.fromScale(1, 1)
voile.BackgroundColor3 = Color3.new(0, 0, 0)
voile.BackgroundTransparency = 0.45
voile.Text = ""
voile.AutoButtonColor = false
voile.Parent = gui

local carte = Instance.new("Frame")
carte.AnchorPoint = Vector2.new(0.5, 0.5)
carte.Position = UDim2.fromScale(0.5, 0.5)
carte.Size = UDim2.fromOffset(440, 330)
carte.BackgroundColor3 = Color3.fromRGB(22, 20, 30)
carte.Parent = gui
Instance.new("UICorner", carte).CornerRadius = UDim.new(0, 18)
local bord = Instance.new("UIStroke")
bord.Color = OR
bord.Thickness = 3
bord.Parent = carte
local echelle = Instance.new("UIScale")
echelle.Parent = carte

local function label(taille: UDim2, position: UDim2, couleur: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = taille
	l.Position = position
	l.BackgroundTransparency = 1
	l.FontFace = POLICE
	l.TextScaled = true
	l.TextColor3 = couleur
	l.Parent = carte
	local contour = Instance.new("UIStroke")
	contour.Thickness = 1.5
	contour.Color = Color3.fromRGB(10, 10, 15)
	contour.Parent = l
	return l
end

local titre = label(UDim2.new(1, -40, 0, 42), UDim2.fromOffset(20, 18), OR)
local corps = label(UDim2.new(1, -40, 0, 170), UDim2.fromOffset(20, 70), Color3.new(1, 1, 1))
corps.TextScaled = false
corps.TextSize = 20
corps.TextWrapped = true
corps.TextYAlignment = Enum.TextYAlignment.Top
corps.LineHeight = 1.15
local taillePolice = Instance.new("UITextSizeConstraint")
taillePolice.MaxTextSize = 20
taillePolice.Parent = corps

local function bouton(texte: string, couleur: Color3, position: UDim2, taille: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = position
	b.BackgroundColor3 = couleur
	b.FontFace = POLICE
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = texte
	b.AutoButtonColor = true
	b.Parent = carte
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 8)
	marge.PaddingBottom = UDim.new(0, 8)
	marge.Parent = b
	return b
end
local principal = bouton("OK", VERT, UDim2.new(0.5, 6, 1, -70), UDim2.new(0.5, -26, 0, 52))
local secondaire = bouton("PLUS TARD", Color3.fromRGB(55, 55, 66), UDim2.new(0, 20, 1, -70), UDim2.new(0.5, -26, 0, 52))

---------------------------------------------------------------------
local actionPrincipale: (() -> ())? = nil
local ouverte = false
local function fermer()
	gui.Enabled = false
	ouverte = false
end
local function montrer(t: string, c: string, texteOk: string, texteNon: string?, action: (() -> ())?)
	titre.Text = t
	corps.Text = c
	principal.Text = texteOk
	secondaire.Visible = texteNon ~= nil
	secondaire.Text = texteNon or ""
	principal.Position = if texteNon then UDim2.new(0.5, 6, 1, -70) else UDim2.new(0.25, 0, 1, -70)
	actionPrincipale = action
	ouverte = true
	gui.Enabled = true
	echelle.Scale = 0.6
	TweenService:Create(echelle, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
principal.Activated:Connect(function()
	local a = actionPrincipale
	fermer()
	if a then
		a()
	end
end)
secondaire.Activated:Connect(fermer)
voile.Activated:Connect(fermer)

-- Un moment calme : menu (ou garage) affiché, pas de tuto, pas de manche, pas d'autre fenêtre
local function calme(garageAccepte: boolean?): boolean
	if ouverte or joueur:GetAttribute("EnTuto") or joueur:GetAttribute("Role") or joueur:GetAttribute("EnSalle")
		or joueur:GetAttribute("Pret") or joueur:GetAttribute("EnCeremonie") then
		return false
	end
	local roue = playerGui:FindFirstChild("PopupRoue") :: ScreenGui?
	if roue and roue.Enabled then
		return false
	end
	-- (pas par-dessus la carte de fin de la Course Chrono)
	local guiChrono = playerGui:FindFirstChild("ResultatsChrono")
	if guiChrono then
		for _, cadre in ipairs(guiChrono:GetChildren()) do
			if cadre:IsA("GuiObject") and cadre.Visible then
				return false
			end
		end
	end
	-- (pas par-dessus le classement mondial de fin de Drift Battle)
	local hudPartie = playerGui:FindFirstChild("PartieHUD")
	local mondial = hudPartie and hudPartie:FindFirstChild("ClassementMondial") :: GuiObject?
	if mondial and mondial.Visible then
		return false
	end
	local page = menu:FindFirstChild("PageCadeaux") :: Frame?
	if page and page.Visible then
		return false
	end
	return menu.Visible or (garageAccepte == true and joueur:GetAttribute("MenuGarage") == true)
end

local function etat(): any
	local ok, r = pcall(function()
		return Cadeaux:InvokeServer("etat")
	end)
	return if ok then r else nil
end
local function marquerVu(cle: string)
	pcall(function()
		Cadeaux:InvokeServer("vu", cle)
	end)
end

-- Ouvre le magasin (en fermant d'abord le garage s'il est ouvert)
local function versMagasin(categorie: string)
	if joueur:GetAttribute("MenuGarage") then
		joueur:SetAttribute("FermerGarage", true)
		task.wait(0.4) -- (le temps que le menu revienne)
	end
	joueur:SetAttribute("OuvrirMagasin", categorie)
end

local function offre(id: string): any
	for _, o in ipairs(Config.Boutique or {}) do
		if o.Id == id then
			return o
		end
	end
	return nil
end

---------------------------------------------------------------------
-- 🆕 NOUVEAUTÉS puis 🎁 PACK DE DÉPART
---------------------------------------------------------------------
task.spawn(function()
	local N = Config.Nouveautes
	local O = Config.Offres or {}
	local e = nil
	while not e do
		task.wait(3)
		e = etat()
	end
	local vus = e.vus or {}

	if N and not vus.nouveautes then
		-- (un tout nouveau joueur a déjà le tuto : les nouveautés sont pour ceux qui REVIENNENT)
		local limite = os.clock() + 15 * 60
		while os.clock() < limite and not calme() do
			task.wait(1)
		end
		local pTuto = remotes:FindFirstChild("ObtenirProfil")
		local okP, profil = pcall(function()
			return pTuto and (pTuto :: RemoteFunction):InvokeServer()
		end)
		local revient = okP and type(profil) == "table" and profil.TutoFait == true and (profil.Niveau or 1) > 1
		if calme() and revient then
			local traduites = {}
			for _, l in ipairs(N.Lignes or {}) do
				table.insert(traduites, T(l))
			end
			local lignes = table.concat(traduites, "\n")
			montrer(N.Titre or "🆕 NOUVEAUTÉS", lignes, "SUPER !", nil, nil)
		end
		marquerVu("nouveautes")
		while ouverte do
			task.wait(0.5)
		end
	end

	local pack = offre("PackDemarrage")
	if pack and not vus.packDepart then
		local attente = (O.MinutesAvantPackDepart or 6) * 60
		while os.clock() - debutSession < attente do
			task.wait(5)
		end
		local limite = os.clock() + 30 * 60
		while os.clock() < limite and not calme() do
			task.wait(2)
		end
		e = etat()
		if calme() and e and e.vus and not e.vus.packDepart then
			marquerVu("packDepart")
			montrer("🎁 OFFRE DE BIENVENUE",
				("%s\n\n%s"):format(T(pack.Description or ""), T("Proposée une seule fois !")),
				("VOIR · %s"):format(pack.PrixAffiche or ""), "NON MERCI",
				function()
					versMagasin("Offres")
				end)
		end
	end
end)

---------------------------------------------------------------------
-- 💰 IL TE MANQUE DES PIÈCES (kart trop cher au garage)
---------------------------------------------------------------------
local dernierManque = -math.huge
joueur:GetAttributeChangedSignal("ManquePieces"):Connect(function()
	local manque = tonumber(joueur:GetAttribute("ManquePieces"))
	joueur:SetAttribute("ManquePieces", nil)
	if not manque or manque <= 0 then
		return
	end
	local O = Config.Offres or {}
	if os.clock() - dernierManque < (O.MinutesEntreManquePieces or 4) * 60 or not calme(true) then
		return
	end
	-- le plus petit pack de pièces qui suffit (sinon le plus gros)
	local choix, plusGros = nil, nil
	for _, o in ipairs(Config.Boutique or {}) do
		if o.Categorie == "Pièces" and o.Pieces then
			if o.Pieces >= manque and (not choix or o.Pieces < choix.Pieces) then
				choix = o
			end
			if not plusGros or o.Pieces > plusGros.Pieces then
				plusGros = o
			end
		end
	end
	choix = choix or plusGros
	if not choix then
		return
	end
	dernierManque = os.clock()
	montrer(("💰 IL TE MANQUE %d 💰"):format(manque),
		("%s\n\n%s  (%s)"):format(T("Drifte pour en gagner… ou prends tout de suite :"), T(choix.Nom or ""), choix.PrixAffiche or ""),
		"VOIR LES PACKS", "PLUS TARD",
		function()
			versMagasin("Pièces")
		end)
end)
