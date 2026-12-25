--[[
	Traduction (LocalScript, dans StarterPlayerScripts)

	• Traduit TOUT le texte du jeu (écran, panneaux du mall, invites « E »)
	  en anglais ou en espagnol grâce au module Langue.
	• La langue est TOUJOURS celle du compte Roblox du joueur (aucun choix dans le menu) :
	  français / anglais / espagnol = nos traductions ; toute autre langue = texte anglais
	  traduit par la traduction automatique de Roblox (à activer dans le Creator Hub).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Langue = require(ReplicatedStorage:WaitForChild("Langue"))
local IconesTexte = require(ReplicatedStorage:WaitForChild("IconesTexte"))
-- La langue du compte Roblox, tout de suite (avant de traduire le moindre texte)
Langue.Detecter()
-- FR / EN / ES : nos traductions faites main → la traduction automatique de Roblox est coupée
-- (sinon elle retraduirait nos textes). Autres langues : elle reste active et traduit
-- notre texte anglais dans la langue du joueur.
local ROBLOX_TRADUIT = Langue.AutreLangue == true

-- Traduit, puis met la vraie icône du pack à la place de l'emoji (s'il y en a une)
local function final(objet: Instance, propriete: string, source: string): string
	if propriete == "Text" and (source == "Label" or source == "Button") then
		return "" -- (texte par défaut de Roblox oublié : on n'affiche jamais « Label »)
	end
	local traduit = Langue.T(source)
	if propriete == "Text" then
		return IconesTexte.Appliquer(objet, traduit)
	end
	return traduit
end

-- Ce que NOUS avons écrit dans chaque objet (pour ne pas le retraduire)
local ecrits: { [Instance]: { [string]: string } } = setmetatable({}, { __mode = "k" }) :: any

local function appliquer(objet: Instance, propriete: string)
	local valeur = (objet :: any)[propriete]
	local e = ecrits[objet]
	if e and e[propriete] == valeur then
		return -- (c'est notre propre traduction)
	end
	local sources = Langue.Sources[objet]
	if not sources then
		sources = {}
		Langue.Sources[objet] = sources
	end
	sources[propriete] = valeur
	local traduit = final(objet, propriete, valeur)
	if not e then
		e = {}
		ecrits[objet] = e
	end
	e[propriete] = traduit
	if traduit ~= valeur then
		(objet :: any)[propriete] = traduit
	end
end

local function suivreProp(objet: Instance, propriete: string)
	objet:GetPropertyChangedSignal(propriete):Connect(function()
		appliquer(objet, propriete)
	end)
	appliquer(objet, propriete)
end

local function suivre(objet: Instance)
	if not ROBLOX_TRADUIT and (objet:IsA("GuiBase2d") or objet:IsA("ProximityPrompt")) then
		pcall(function()
			(objet :: any).AutoLocalize = false
		end)
	end
	if objet:GetAttribute("SansTraduction") then
		return
	end
	if objet:IsA("TextLabel") or objet:IsA("TextButton") then
		suivreProp(objet, "Text")
	elseif objet:IsA("TextBox") then
		suivreProp(objet, "PlaceholderText")
	elseif objet:IsA("ProximityPrompt") then
		suivreProp(objet, "ActionText")
		suivreProp(objet, "ObjectText")
	end
end

-- Tout retraduire (quand la langue change)
local function toutRetraduire()
	for objet, sources in pairs(Langue.Sources) do
		if objet.Parent then
			local e = ecrits[objet] or {}
			ecrits[objet] = e
			for propriete, source in pairs(sources) do
				local traduit = final(objet, propriete, source)
				e[propriete] = traduit
				if (objet :: any)[propriete] ~= traduit then
					(objet :: any)[propriete] = traduit
				end
			end
		end
	end
end

local function brancher(racine: Instance)
	racine.DescendantAdded:Connect(suivre)
	for _, d in ipairs(racine:GetDescendants()) do
		suivre(d)
	end
end

local playerGui = joueur:WaitForChild("PlayerGui")
brancher(playerGui)
task.defer(brancher, workspace)

---------------------------------------------------------------------
-- LE SÉLECTEUR DANS LE MENU : 🇫🇷 FR · 🇬🇧 EN · 🇪🇸 ES
---------------------------------------------------------------------
local LANGUES = {
	{ code = "fr", drapeau = "🇫🇷", nom = "FR" },
	{ code = "en", drapeau = "🇬🇧", nom = "EN" },
	{ code = "es", drapeau = "🇪🇸", nom = "ES" },
}
local OR = Color3.fromRGB(255, 205, 70)
local boutons: { [string]: TextButton } = {}

local function majBoutons()
	local actuelle = Langue.Actuelle()
	for code, b in pairs(boutons) do
		local choisi = code == actuelle
		b.BackgroundColor3 = if choisi then OR else Color3.fromRGB(30, 30, 38)
		b.TextColor3 = if choisi then Color3.fromRGB(20, 20, 25) else Color3.new(1, 1, 1)
		local trait = b:FindFirstChildOfClass("UIStroke")
		if trait then
			trait.Transparency = if choisi then 0 else 0.6
		end
	end
end

local function choisir(code: string)
	joueur:SetAttribute("Langue", code) -- (tout de suite à l'écran)
	local remotes = ReplicatedStorage:FindFirstChild("MallDriftRemotes")
	local evenement = remotes and remotes:FindFirstChild("ChoisirLangue")
	if evenement and evenement:IsA("RemoteEvent") then
		evenement:FireServer(code) -- (sauvegardé pour les prochaines fois)
	end
end

task.spawn(function()
	local hud = playerGui:WaitForChild("PartieHUD", 60)
	local menu = hud and hud:WaitForChild("Menu", 30)
	local colonne = menu and menu:WaitForChild("ColonneDroite", 30)
	if not colonne then
		return
	end
	local barre = Instance.new("Frame")
	barre.Name = "ChoixLangue"
	barre.LayoutOrder = 0 -- (tout en haut de la colonne de droite)
	barre.Size = UDim2.new(1, 0, 0, 40)
	barre.BackgroundTransparency = 1
	barre.ZIndex = 22
	barre:SetAttribute("SansTraduction", true)
	barre.Parent = colonne
	local dispo = Instance.new("UIListLayout")
	dispo.FillDirection = Enum.FillDirection.Horizontal
	dispo.HorizontalAlignment = Enum.HorizontalAlignment.Right
	dispo.VerticalAlignment = Enum.VerticalAlignment.Center
	dispo.Padding = UDim.new(0, 6)
	dispo.SortOrder = Enum.SortOrder.LayoutOrder
	dispo.Parent = barre
	local icone = Instance.new("TextLabel")
	icone.LayoutOrder = 0
	icone.Size = UDim2.new(0, 34, 0, 34)
	icone.BackgroundTransparency = 1
	icone.Text = "🌐"
	icone.TextScaled = true
	icone.Font = Enum.Font.FredokaOne
	icone.ZIndex = 22
	icone:SetAttribute("SansTraduction", true)
	icone.Visible = false -- (la place est prise par le bouton 🎵 de la musique : la colonne fait 300 px)
	icone.Parent = barre
	for i, l in ipairs(LANGUES) do
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.Size = UDim2.new(0, 54, 0, 36)
		b.AutoButtonColor = true
		b.Font = Enum.Font.FredokaOne
		b.TextScaled = true
		b.Text = l.drapeau .. " " .. l.nom
		b.ZIndex = 22
		b:SetAttribute("SansTraduction", true)
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
		local trait = Instance.new("UIStroke")
		trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		trait.Color = OR
		trait.Thickness = 2
		trait.Parent = b
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0, 5)
		marge.PaddingBottom = UDim.new(0, 5)
		marge.PaddingLeft = UDim.new(0, 6)
		marge.PaddingRight = UDim.new(0, 6)
		marge.Parent = b
		b.Visible = false -- (la langue est AUTOMATIQUE : celle du compte Roblox ; plus de boutons dans le menu)
		b.Parent = barre
		boutons[l.code] = b
		b.Activated:Connect(function()
			choisir(l.code)
			local e = Instance.new("UIScale")
			e.Scale = 1.15
			e.Parent = b
			TweenService:Create(e, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.delay(0.3, function()
				e:Destroy()
			end)
		end)
	end
	majBoutons()
end)

---------------------------------------------------------------------
-- Quand la langue change (choix du menu, profil chargé, détection) → tout se retraduit
joueur:GetAttributeChangedSignal("Langue"):Connect(function()
	toutRetraduire()
	majBoutons()
end)

-- Première fois : la langue du compte Roblox / du pays (la recherche du pays peut prendre un instant)
task.spawn(function()
	Langue.Detecter()
	if joueur:GetAttribute("Langue") == nil then
		toutRetraduire()
		majBoutons()
	end
end)
