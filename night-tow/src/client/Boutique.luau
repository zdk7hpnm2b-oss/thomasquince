--!strict
--[[
	Boutique : l'argent en haut à gauche, avec le prochain objectif, et le panneau des 3 améliorations.
	Le panneau s'ouvre seulement au garage et se ferme dès qu'on en sort. Il s'ouvre tout seul
	une seule fois : juste après la première livraison. (C'est de l'argent du jeu, jamais des Robux.)
]]
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Textes = require(Partage.Textes)
local Actions = require(script.Parent.Actions)
local Conduite = require(script.Parent.Conduite)
local Dessin = require(script.Parent.Dessin)
local Ecran = require(script.Parent.Ecran)

local Boutique = {}

Boutique.ouvert = false
Boutique.message = nil :: string? -- le conseil du moment, affiché en titre quand le panneau est ouvert

local joueur = Players.LocalPlayer
local T = Textes :: any

local function nombre(cle: string): number
	local n = joueur:GetAttribute(cle)
	return if type(n) == "number" then n else 0
end
local function niveau(nom: string): number
	return Economie.niveau(joueur:GetAttribute("Niveau" .. nom))
end

-- La prochaine amélioration : la moins chère
local function prochaine(): (string?, number)
	local choix: string?, prix = nil, math.huge
	for _, nom in Economie.NOMS do
		local p = Economie.prix(nom, niveau(nom))
		if p and p < prix then
			choix, prix = nom, p
		end
	end
	return choix, prix
end

local function auGarage(): boolean
	local C = Config.Carte
	local modele = Conduite.modele
	local p = modele and modele.PrimaryPart and modele.PrimaryPart.Position
	return p ~= nil and math.abs(p.X) < C.LivraisonDemiX and p.Z > C.LivraisonZ1 and p.Z < C.LivraisonZ2
end

type Carte = { nom: string, niveau: TextLabel, barre: Frame, bouton: TextButton }

local function creerCarte(parent: Instance, nom: string, rang: number, acheter: () -> ()): Carte
	local fond = Instance.new("Frame")
	fond.Name = nom
	fond.BackgroundColor3 = Color3.fromRGB(34, 42, 62)
	fond.Size = UDim2.new(1 / 3, -8, 1, 0)
	fond.Position = UDim2.new((rang - 1) / 3, 4, 0, 0)
	fond.Parent = parent
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 12)
	coin.Parent = fond
	local function ligne(y: number, h: number, taille: number, epais: boolean): TextLabel
		local t = Dessin.etiquette(fond, taille, epais)
		t.Position = UDim2.new(0, 6, y, 0)
		t.Size = UDim2.new(1, -12, h, 0)
		t.TextWrapped = true
		return t
	end
	ligne(0.03, 0.17, if Ecran.TACTILE then 18 else 24, true).Text = T[nom]
	ligne(0.2, 0.2, if Ecran.TACTILE then 12 else 15, false).Text = T["EFFET_" .. nom]
	local rangee = ligne(0.4, 0.13, if Ecran.TACTILE then 12 else 14, false)
	local rail = Instance.new("Frame")
	rail.BackgroundColor3 = Dessin.NUIT
	rail.BorderSizePixel = 0
	rail.Position = UDim2.new(0, 12, 0.56, 0)
	rail.Size = UDim2.new(1, -24, 0, 7)
	rail.Parent = fond
	local barre = Instance.new("Frame")
	barre.BackgroundColor3 = Dessin.OR
	barre.BorderSizePixel = 0
	barre.Parent = rail
	local bouton = Instance.new("TextButton")
	Dessin.habiller(bouton, Dessin.VERT)
	bouton.BackgroundTransparency = 0
	bouton.TextSize = if Ecran.TACTILE then 18 else 22
	bouton.Position = UDim2.new(0, 8, 0.66, 0)
	bouton.Size = UDim2.new(1, -16, 0.3, 0)
	bouton.Parent = fond
	bouton.Activated:Connect(function()
		acheter()
	end)
	return { nom = nom, niveau = rangee, barre = barre, bouton = bouton }
end

function Boutique.demarrer()
	local action = ReplicatedStorage:WaitForChild("Action") :: RemoteEvent
	local dernier = 0
	local function acheter(nom: string)
		if os.clock() - dernier > 0.25 then
			dernier = os.clock()
			action:FireServer("ameliorer_" .. nom)
		end
	end

	-- En haut à gauche : l'argent, puis le prochain objectif
	local haut = Ecran.creer("Argent", true, 3)
	local argent = Dessin.etiquette(haut, if Ecran.TACTILE then 24 else 32, true)
	argent.TextColor3 = Dessin.VERT
	argent.TextXAlignment = Enum.TextXAlignment.Left
	argent.Position = UDim2.fromOffset(12, 6)
	argent.Size = UDim2.fromOffset(150, 34)
	local but = Dessin.etiquette(haut, if Ecran.TACTILE then 13 else 16, false)
	but.TextXAlignment = Enum.TextXAlignment.Left
	but.TextYAlignment = Enum.TextYAlignment.Top
	but.TextWrapped = true
	but.Position = UDim2.fromOffset(12, 44)
	but.Size = UDim2.fromOffset(if Ecran.TACTILE then 150 else 230, 50)

	-- Le panneau
	local ecran = Ecran.creer("Boutique", true, 8)
	local bouton = Actions.creerBouton(Ecran.creer("BoutonBoutique", false, 6), Textes.AMELIORER, "F", "Y", Color3.fromRGB(38, 122, 78))
	local panneau = Instance.new("Frame")
	panneau.BackgroundColor3 = Dessin.NUIT
	panneau.BackgroundTransparency = 0.08
	panneau.AnchorPoint = Vector2.new(0.5, 0)
	panneau.Position = UDim2.new(0.5, 0, 0, 4)
	panneau.Visible = false
	panneau.Parent = ecran
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 16)
	coin.Parent = panneau
	local titre = Dessin.etiquette(panneau, 20, true)
	titre.TextColor3 = Dessin.VERT
	titre.Position = UDim2.fromOffset(50, 4)
	titre.Size = UDim2.new(1, -100, 0, 34)
	local fermer = Instance.new("TextButton")
	Dessin.habiller(fermer, Color3.new(1, 1, 1))
	fermer.Text = "X"
	fermer.TextSize = 20
	fermer.AnchorPoint = Vector2.new(1, 0)
	fermer.Position = UDim2.new(1, -4, 0, 4)
	fermer.Size = UDim2.fromOffset(44, 36)
	fermer.Parent = panneau
	local rangee = Instance.new("Frame")
	rangee.BackgroundTransparency = 1
	rangee.Position = UDim2.fromOffset(6, 44)
	rangee.Size = UDim2.new(1, -12, 1, -52)
	rangee.Parent = panneau
	local cartes: { Carte } = {}
	for i, nom in Economie.NOMS do
		cartes[i] = creerCarte(rangee, nom, i, function()
			acheter(nom)
		end)
	end
	Ecran.suivre(function()
		local vue = Ecran.taille()
		-- (sur téléphone, il s'arrête au-dessus des pouces)
		panneau.Size = UDim2.fromOffset(math.min(vue.X * 0.72, 660), math.clamp(vue.Y * 0.5, 180, 290))
	end)

	local ouvert = false
	local function ouvrir(oui: boolean)
		if oui ~= ouvert then
			ouvert = oui
			panneau.Visible = oui
			if Ecran.MANETTE then
				GuiService.SelectedObject = if oui then cartes[1].bouton else nil
			end
		end
	end
	local function permis(): boolean
		return auGarage() and nombre("Livraisons") > 0 and Conduite.voiture == nil
	end
	bouton.Activated:Connect(function()
		ouvrir(permis())
	end)
	fermer.Activated:Connect(function()
		ouvrir(false)
	end)
	ContextActionService:BindAction("NightTow_Boutique", function(_, etat)
		if etat == Enum.UserInputState.Begin then
			ouvrir(not ouvert and permis())
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	for i, touche in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
		ContextActionService:BindAction("NightTow_Achat" .. i, function(_, etat)
			if ouvert and etat == Enum.UserInputState.Begin then
				acheter(cartes[i].nom)
			end
			return if ouvert then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
		end, false, touche)
	end

	local affiche = 0
	local livrees: number? = nil
	while true do
		task.wait(0.1)
		-- Le compteur défile jusqu'au bon montant
		local vrai = nombre("Argent")
		affiche = if math.abs(vrai - affiche) < 3 then vrai else affiche + (vrai - affiche) * 0.35
		argent.Text = string.format(Textes.ARGENT, Dessin.milliers(affiche))

		local etat = joueur:GetAttribute("Sauvegarde")
		local alerte = T["SAUVEGARDE_" .. tostring(etat)]
		local nom, prix = prochaine()
		if alerte and etat ~= "essai" then
			but.Text = alerte
			but.TextColor3 = Dessin.OR
		else
			but.TextColor3 = Color3.new(1, 1, 1)
			local texte = if not nom then Textes.TOUT_MAXIMUM
				elseif vrai >= prix then string.format(Textes.PROCHAIN_PRET, T[nom], niveau(nom) + 1)
				else string.format(Textes.PROCHAIN, T[nom], niveau(nom) + 1, Dessin.milliers(prix))
			but.Text = if alerte then texte .. "\n" .. alerte else texte
		end

		-- Première livraison de sa vie : le panneau s'ouvre tout seul
		local total = nombre("Livraisons")
		if livrees == 0 and total == 1 and etat ~= "chargement" then
			ouvrir(permis())
		end
		livrees = total

		local ok = permis()
		if not ok or math.abs(Conduite.vitesse) > 30 then
			ouvrir(false)
		end
		bouton.Visible = ok and not ouvert
		if ouvert then
			titre.Text = Boutique.message or string.format(Textes.ARGENT, Dessin.milliers(vrai))
			for _, c in cartes do
				local n = niveau(c.nom)
				local p = Economie.prix(c.nom, n)
				c.niveau.Text = string.format(Textes.NIVEAU, n, Config.NiveauMax)
				c.barre.Size = UDim2.fromScale(n / Config.NiveauMax, 1)
				c.bouton.Text = if p then string.format(Textes.ARGENT, Dessin.milliers(p)) else Textes.MAXIMUM
				local possible = p ~= nil and vrai >= p
				c.bouton.BackgroundColor3 = if possible then Color3.fromRGB(38, 142, 84) else Color3.fromRGB(70, 74, 88)
			end
		end
		Boutique.ouvert = ouvert

		-- De meilleurs phares percent mieux le brouillard (seulement sur mon écran)
		local brume = Lighting:FindFirstChild("Brume")
		if brume and brume:IsA("Atmosphere") then
			local _, _, densite = Economie.phares(niveau("Phares"))
			brume.Density = densite
		end
	end
end

return Boutique
