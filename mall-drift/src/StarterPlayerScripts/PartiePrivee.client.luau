--[[
	PartiePrivee (LocalScript, dans StarterPlayerScripts)

	🔒 La page « PARTIE PRIVÉE » (menu > JOUER > 🔒 PARTIE PRIVÉE)
	  • Hors partie privée : « Créer une partie privée » ou « Rejoindre avec un code »
	  • Dans une partie privée : le CODE à donner aux amis, « Inviter des amis »,
	    la liste des joueurs, et pour l'HÔTE : « Lancer Police contre Fugitifs »
	    pour tout le monde + ✕ pour exclure quelqu'un. « Quitter » ramène au jeu public.
	Le serveur s'occupe du reste (script PartiesPrivees).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
-- (la page doit TOUJOURS s'ouvrir, même si le serveur n'a pas encore créé ses remotes)
local fonction: RemoteFunction? = nil
local annonce: RemoteEvent? = nil
local MAX = (Config.PartiePrivee or {}).MaxJoueurs or 10

local OR = Color3.fromRGB(255, 205, 70)
local VIOLET = Color3.fromRGB(150, 90, 255)
local FOND = Color3.fromRGB(22, 22, 28)
local CASE = Color3.fromRGB(38, 38, 48)

local function codeSalon(): string?
	local c = workspace:GetAttribute("SalonCode")
	return if type(c) == "string" then c else nil
end
local function suisHote(): boolean
	return workspace:GetAttribute("SalonHote") == joueur.UserId
end
local function joli(code: string): string
	return code:sub(1, 3) .. " " .. code:sub(4, 6)
end

---------------------------------------------------------------------
-- LA FENÊTRE
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "PagePartiePrivee"
gui.ResetOnSpawn = false
gui.DisplayOrder = 37 -- (au-dessus du menu)
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

local voile = Instance.new("TextButton")
voile.Size = UDim2.fromScale(1, 1)
voile.BackgroundColor3 = Color3.new(0, 0, 0)
voile.BackgroundTransparency = 0.45
voile.Text = ""
voile.AutoButtonColor = false
voile.Parent = gui

local LARGEUR, HAUTEUR = 560, 500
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
	bord.Color = VIOLET
	bord.Thickness = 2
	bord.Parent = fenetre
end
local echelle = Instance.new("UIScale")
echelle.Parent = fenetre
local function majEchelle()
	local vue = workspace.CurrentCamera.ViewportSize
	echelle.Scale = math.clamp(math.min((vue.X - 40) / LARGEUR, (vue.Y - 30) / HAUTEUR), 0.45, 1.2)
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
	l.Text = t
	l.Parent = parent
	return l
end
local function bouton(parent: Instance, t: string, taille: UDim2, position: UDim2, couleur: Color3?): TextButton
	local b = Instance.new("TextButton")
	b.Size = taille
	b.Position = position
	b.BackgroundColor3 = couleur or CASE
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = t
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 9)
	marge.PaddingBottom = UDim.new(0, 9)
	marge.PaddingLeft = UDim.new(0, 10)
	marge.PaddingRight = UDim.new(0, 10)
	marge.Parent = b
	return b
end

texte(fenetre, "🔒 PARTIE PRIVÉE", UDim2.new(0, 360, 0, 40), UDim2.fromOffset(24, 16), VIOLET).TextXAlignment = Enum.TextXAlignment.Left
local fermer = bouton(fenetre, "✕", UDim2.fromOffset(44, 44), UDim2.new(1, -60, 0, 14), Color3.fromRGB(200, 40, 50))
local statut = texte(fenetre, "", UDim2.new(1, -48, 0, 22), UDim2.new(0, 24, 1, -36), OR)

-- (deux contenus : « dehors » et « dans la partie privée »)
local dehors = Instance.new("Frame")
dehors.BackgroundTransparency = 1
dehors.Size = UDim2.new(1, 0, 1, -110)
dehors.Position = UDim2.fromOffset(0, 70)
dehors.Parent = fenetre
local dedans = dehors:Clone()
dedans.Parent = fenetre

---------------------------------------------------------------------
-- DEHORS : créer / rejoindre
---------------------------------------------------------------------
texte(dehors, "Un serveur rien que pour toi et tes amis : aucun inconnu ne peut entrer.", UDim2.new(1, -48, 0, 40), UDim2.fromOffset(24, 0), Color3.fromRGB(210, 210, 220))
local creer = bouton(dehors, "➕ CRÉER UNE PARTIE PRIVÉE", UDim2.new(1, -48, 0, 70), UDim2.fromOffset(24, 56), VIOLET)
texte(dehors, "— ou rejoindre avec un code —", UDim2.new(1, -48, 0, 26), UDim2.fromOffset(24, 150), Color3.fromRGB(170, 170, 185))
local saisie = Instance.new("TextBox")
saisie.Size = UDim2.new(1, -228, 0, 64)
saisie.Position = UDim2.fromOffset(24, 192)
saisie.BackgroundColor3 = CASE
saisie.TextColor3 = OR
saisie.PlaceholderText = "123 456"
saisie.PlaceholderColor3 = Color3.fromRGB(110, 110, 125)
saisie.Text = ""
saisie.Font = Enum.Font.FredokaOne
saisie.TextScaled = true
saisie.ClearTextOnFocus = false
saisie.Parent = dehors
saisie:SetAttribute("SansTraduction", true)
Instance.new("UICorner", saisie).CornerRadius = UDim.new(0, 10)
do
	local m = Instance.new("UIPadding")
	m.PaddingTop = UDim.new(0, 10)
	m.PaddingBottom = UDim.new(0, 10)
	m.Parent = saisie
end
-- (seulement des chiffres, 6 au maximum)
saisie:GetPropertyChangedSignal("Text"):Connect(function()
	local chiffres = saisie.Text:gsub("%D", ""):sub(1, 6)
	local voulu = if #chiffres > 3 then chiffres:sub(1, 3) .. " " .. chiffres:sub(4) else chiffres
	if saisie.Text ~= voulu then
		saisie.Text = voulu
	end
end)
local rejoindre = bouton(dehors, "REJOINDRE", UDim2.fromOffset(180, 64), UDim2.new(1, -204, 0, 192), Color3.fromRGB(40, 170, 90))

---------------------------------------------------------------------
-- DEDANS : code, invitations, joueurs, hôte
---------------------------------------------------------------------
texte(dedans, "Code à donner à tes amis :", UDim2.new(0, 300, 0, 24), UDim2.fromOffset(24, 0), Color3.fromRGB(210, 210, 220)).TextXAlignment = Enum.TextXAlignment.Left
local grosCode = texte(dedans, "", UDim2.new(0, 250, 0, 56), UDim2.fromOffset(24, 28), OR)
grosCode.TextXAlignment = Enum.TextXAlignment.Left
grosCode:SetAttribute("SansTraduction", true)
local inviter = bouton(dedans, "📨 INVITER DES AMIS", UDim2.fromOffset(250, 60), UDim2.new(1, -274, 0, 24), Color3.fromRGB(40, 140, 255))
local lancer = bouton(dedans, "🚓 LANCER POLICE CONTRE FUGITIFS (pour tout le monde)", UDim2.new(1, -48, 0, 52), UDim2.fromOffset(24, 96), Color3.fromRGB(220, 40, 60))
local titreListe = texte(dedans, "", UDim2.new(1, -48, 0, 22), UDim2.fromOffset(24, 158), Color3.fromRGB(210, 210, 220))
titreListe.TextXAlignment = Enum.TextXAlignment.Left
local liste = Instance.new("ScrollingFrame")
liste.Size = UDim2.new(1, -48, 0, 150)
liste.Position = UDim2.fromOffset(24, 184)
liste.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
liste.BorderSizePixel = 0
liste.ScrollBarThickness = 6
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.CanvasSize = UDim2.new()
liste.Parent = dedans
Instance.new("UICorner", liste).CornerRadius = UDim.new(0, 10)
do
	local d = Instance.new("UIGridLayout")
	d.CellSize = UDim2.new(0.5, -9, 0, 38)
	d.CellPadding = UDim2.fromOffset(6, 6)
	d.SortOrder = Enum.SortOrder.LayoutOrder
	d.Parent = liste
	local m = Instance.new("UIPadding")
	m.PaddingTop = UDim.new(0, 6)
	m.PaddingLeft = UDim.new(0, 6)
	m.PaddingRight = UDim.new(0, 6)
	m.Parent = liste
end
local quitter = bouton(dedans, "🚪 QUITTER LA PARTIE PRIVÉE", UDim2.new(1, -48, 0, 44), UDim2.fromOffset(24, 344), Color3.fromRGB(70, 70, 82))

---------------------------------------------------------------------
-- MISE À JOUR
---------------------------------------------------------------------
local demander: (string, any?, string) -> () -- (définie plus bas)
local function majListe()
	for _, e in ipairs(liste:GetChildren()) do
		if e:IsA("Frame") then
			e:Destroy()
		end
	end
	local hote = workspace:GetAttribute("SalonHote")
	local joueurs = Players:GetPlayers()
	titreListe.Text = ("👥 Joueurs : %d/%d"):format(#joueurs, MAX)
	for i, j in ipairs(joueurs) do
		local ligne = Instance.new("Frame")
		ligne.LayoutOrder = if j.UserId == hote then 0 else i
		ligne.BackgroundColor3 = CASE
		ligne.Parent = liste
		Instance.new("UICorner", ligne).CornerRadius = UDim.new(0, 8)
		local nom = texte(ligne, (if j.UserId == hote then "👑 " else "") .. j.DisplayName, UDim2.new(1, -50, 1, -12), UDim2.fromOffset(10, 6))
		nom.TextXAlignment = Enum.TextXAlignment.Left
		nom:SetAttribute("SansTraduction", true)
		if suisHote() and j ~= joueur then
			local x = Instance.new("TextButton")
			x.Size = UDim2.fromOffset(32, 28)
			x.Position = UDim2.new(1, -36, 0.5, -14)
			x.BackgroundColor3 = Color3.fromRGB(200, 40, 50)
			x.TextColor3 = Color3.new(1, 1, 1)
			x.Font = Enum.Font.FredokaOne
			x.TextScaled = true
			x.Text = "✕"
			x.Parent = ligne
			Instance.new("UICorner", x).CornerRadius = UDim.new(0, 8)
			local confirmer = false
			x.Activated:Connect(function()
				if not confirmer then
					confirmer = true -- (2e clic = on confirme)
					x.Text = "?"
					task.delay(3, function()
						confirmer = false
						if x.Parent then
							x.Text = "✕"
						end
					end)
					return
				end
				demander("exclure", j.UserId, "")
			end)
		end
	end
end

local function maj()
	local code = codeSalon()
	dehors.Visible = code == nil
	dedans.Visible = code ~= nil
	if code then
		grosCode.Text = joli(code)
		lancer.Visible = suisHote()
		majListe()
	end
	-- La carte du menu montre le code de la partie
	local playerGui = joueur:FindFirstChild("PlayerGui")
	local carte = playerGui and playerGui:FindFirstChild("CartePrivee", true)
	local desc = carte and carte:FindFirstChild("Description")
	if desc and desc:IsA("TextLabel") then
		desc.Text = if code then ("Code %s · invite tes amis"):format(joli(code)) else "Joue seulement avec tes amis"
	end
end
workspace:GetAttributeChangedSignal("SalonCode"):Connect(maj)
workspace:GetAttributeChangedSignal("SalonHote"):Connect(maj)
Players.PlayerAdded:Connect(maj)
Players.PlayerRemoving:Connect(function()
	task.defer(maj)
end)

local occupe = false
demander = function(action: string, valeur: any?, attente: string)
	if occupe then
		return
	end
	occupe = true
	statut.Text = attente
	fonction = fonction or remotes:WaitForChild("PartiePrivee", 5) :: RemoteFunction?
	local f = fonction
	if not f then
		occupe = false
		statut.Text = "Le serveur ne répond pas. Réessaie !"
		return
	end
	local ok, reponse, message = pcall(function()
		return f:InvokeServer(action, valeur)
	end)
	occupe = false
	if not ok then
		statut.Text = "Le serveur ne répond pas. Réessaie !"
	elseif reponse then
		statut.Text = if action == "creer" or action == "rejoindre" or action == "quitter" then "✈️ C'est parti…" else ""
	else
		statut.Text = message or ""
	end
end

local function ouvrir(ouverte: boolean)
	gui.Enabled = ouverte
	if ouverte then
		statut.Text = ""
		maj()
		majEchelle()
		local base = echelle.Scale
		echelle.Scale = base * 0.85
		TweenService:Create(echelle, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	end
end

creer.Activated:Connect(function()
	demander("creer", nil, "🔒 Création de ta partie privée…")
end)
rejoindre.Activated:Connect(function()
	local chiffres = saisie.Text:gsub("%D", "")
	if #chiffres ~= 6 then
		statut.Text = "Le code fait 6 chiffres."
		return
	end
	demander("rejoindre", chiffres, "🔎 Recherche de la partie…")
end)
saisie.FocusLost:Connect(function(entree)
	if entree then
		local chiffres = saisie.Text:gsub("%D", "")
		if #chiffres == 6 then
			demander("rejoindre", chiffres, "🔎 Recherche de la partie…")
		end
	end
end)
inviter.Activated:Connect(function()
	local code = codeSalon()
	if not code then
		return
	end
	local ok = pcall(function()
		local options = Instance.new("ExperienceInviteOptions")
		options.LaunchData = code -- (l'ami invité arrive directement dans cette partie privée)
		options.PromptMessage = "Viens drifter avec moi dans ma partie privée !"
		SocialService:PromptGameInvite(joueur, options)
	end)
	if not ok then
		statut.Text = ("Donne ce code à tes amis : %s"):format(joli(code))
	end
end)
lancer.Activated:Connect(function()
	demander("lancer", nil, "")
	ouvrir(false)
end)
quitter.Activated:Connect(function()
	demander("quitter", nil, "🚪 Retour au jeu public…")
end)
fermer.Activated:Connect(function()
	ouvrir(false)
end)
voile.Activated:Connect(function()
	ouvrir(false)
end)
joueur:GetAttributeChangedSignal("OuvrirPartiePrivee"):Connect(function()
	if joueur:GetAttribute("OuvrirPartiePrivee") then
		joueur:SetAttribute("OuvrirPartiePrivee", nil)
		ouvrir(true)
	end
end)
task.delay(3, maj)

-- Arrivée dans une partie privée : la fenêtre s'ouvre TOUTE SEULE avec le code
-- (plus besoin de repasser par le menu puis la bande « Partie privée »)
do
	local dejaOuverte = false
	local function ouvrirALArrivee()
		if dejaOuverte or not codeSalon() then
			return
		end
		dejaOuverte = true
		-- (on attend la fin de l'écran de chargement, puis la fenêtre apparaît tout de suite)
		local debut = os.clock()
		repeat
			task.wait(0.1)
			local hud = joueur.PlayerGui:FindFirstChild("PartieHUD")
			local chargement = hud and hud:FindFirstChild("EcranVoyage")
			local enCharge = chargement ~= nil and (chargement :: GuiObject).Visible
		until not enCharge or os.clock() - debut > 25
		task.wait(0.2)
		if joueur:GetAttribute("EnTuto") or joueur:GetAttribute("Role") ~= nil then
			return
		end
		ouvrir(true)
	end
	workspace:GetAttributeChangedSignal("SalonCode"):Connect(function()
		task.spawn(ouvrirALArrivee)
	end)
	task.spawn(ouvrirALArrivee)
end

---------------------------------------------------------------------
-- LES ANNONCES DU SERVEUR (petite bulle en haut de l'écran)
---------------------------------------------------------------------
local bulles = Instance.new("ScreenGui")
bulles.Name = "BullesPrivee"
bulles.ResetOnSpawn = false
bulles.DisplayOrder = 46
bulles.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
bulles.Parent = joueur.PlayerGui

local function bulle(t: string, avecBouton: boolean?)
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(0.5, 0, 0, -80)
	b.Size = UDim2.fromOffset(if avecBouton then 520 else 440, 58)
	b.BackgroundColor3 = FOND
	b.Parent = bulles
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 14)
	local trait = Instance.new("UIStroke")
	trait.Color = VIOLET
	trait.Thickness = 2
	trait.Parent = b
	require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(b)
	local l = texte(b, t, UDim2.new(1, if avecBouton then -170 else -24, 1, -18), UDim2.fromOffset(12, 9))
	l.TextXAlignment = Enum.TextXAlignment.Left
	if avecBouton then
		local ok = bouton(b, "REJOINDRE", UDim2.fromOffset(140, 42), UDim2.new(1, -150, 0.5, -21), Color3.fromRGB(40, 170, 90))
		ok.Activated:Connect(function()
			joueur:SetAttribute("LancerEnLigne", true) -- (le script PartieUI met dans la file)
			b:Destroy()
		end)
	end
	TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 12) }):Play()
	task.delay(if avecBouton then 12 else 5, function()
		if b.Parent then
			local t2 = TweenService:Create(b, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -80) })
			t2:Play()
			t2.Completed:Wait()
			b:Destroy()
		end
	end)
end

task.spawn(function()
	fonction = remotes:WaitForChild("PartiePrivee", 60) :: RemoteFunction?
	annonce = remotes:WaitForChild("AnnoncePrivee", 60) :: RemoteEvent?
	if not annonce then
		return
	end
	annonce.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.type == "message" and type(info.texte) == "string" then
		bulle(info.texte)
	elseif info.type == "lancer" then
		if suisHote() then
			joueur:SetAttribute("LancerEnLigne", true) -- (l'hôte entre dans la file directement)
		elseif joueur:GetAttribute("Role") == nil and not joueur:GetAttribute("Pret") then
			bulle(("🚓 %s lance Police contre Fugitifs !"):format(tostring(info.hote or "L'hôte")), true)
		end
	end
end)
end)
