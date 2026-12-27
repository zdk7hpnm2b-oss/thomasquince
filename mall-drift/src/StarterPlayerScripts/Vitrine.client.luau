--[[
	Vitrine  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Vitrine

	🏎️ LA VITRINE DES KARTS (dans le menu, colonne de droite)
	  • Les karts de TOUS les joueurs du serveur, en 3D, qui tournent sur eux-mêmes.
	  • Ton kart en premier, puis tes AMIS (badge 👥 AMI), puis les autres.
	  • Nom, niveau, nom du kart et un bouton ❤️ pour aimer un kart.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local KartBuilder = require(ReplicatedStorage:WaitForChild("KartBuilder"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Aimer = remotes:WaitForChild("AimerKart", 30) :: RemoteEvent?

local joueur = Players.LocalPlayer
local hud = joueur:WaitForChild("PlayerGui"):WaitForChild("PartieHUD", 120)
local menu = hud:WaitForChild("Menu", 120) :: Frame
local colonneCadeaux = menu:WaitForChild("ColonneDroite", 120):WaitForChild("Cadeaux", 30)

local POLICE = Font.fromEnum(Enum.Font.FredokaOne)
local OR = Color3.fromRGB(255, 200, 60)
local BLEU = Color3.fromRGB(60, 170, 255)
local ROSE = Color3.fromRGB(255, 80, 140)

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
	t.ZIndex = 24
	t.Parent = parent
	return t
end

---------------------------------------------------------------------
-- La carte dans la colonne de droite
---------------------------------------------------------------------
local carte = Instance.new("TextButton")
carte.Name = "CarteVitrine"
carte.LayoutOrder = 6
carte.Size = UDim2.new(1, 0, 0, 60)
carte.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
carte.BackgroundTransparency = 0.05
carte.AutoButtonColor = false
carte.Text = ""
carte.ZIndex = 23
coins(carte, 4)
do
	local bord = Instance.new("UIStroke")
	bord.Color = Color3.fromRGB(60, 60, 70)
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Parent = carte
	local fondIcone = Instance.new("Frame")
	fondIcone.Size = UDim2.fromOffset(44, 44)
	fondIcone.Position = UDim2.new(0, 8, 0.5, -22)
	fondIcone.BackgroundColor3 = Color3.new(1, 1, 1)
	fondIcone.ZIndex = 24
	fondIcone.Parent = carte
	coins(fondIcone, 4)
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(BLEU:Lerp(Color3.new(1, 1, 1), 0.35), BLEU:Lerp(Color3.new(0, 0, 0), 0.15))
	degrade.Rotation = 90
	degrade.Parent = fondIcone
	local icone = texte(fondIcone, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5), Color3.new(1, 1, 1))
	icone.TextXAlignment = Enum.TextXAlignment.Center
	icone.Text = "🏎️"
	icone.ZIndex = 25
	local t = texte(carte, UDim2.new(1, -70, 0, 22), UDim2.fromOffset(62, 9), Color3.new(1, 1, 1))
	t.FontFace = POLICE
	t.Text = "Vitrine des karts"
	local e = Instance.new("UIScale")
	e.Parent = carte
	carte.MouseEnter:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1.04 }):Play()
	end)
	carte.MouseLeave:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
end
local sousCarte = texte(carte, UDim2.new(1, -70, 0, 16), UDim2.fromOffset(62, 34), Color3.fromRGB(190, 190, 200), Enum.Font.GothamMedium)
local function majSous()
	local coeurs = joueur:GetAttribute("CoeursKart") or 0
	local n = #Players:GetPlayers()
	sousCarte.Text = if coeurs > 0 then ("❤️ %d · %d pilote%s ici"):format(coeurs, n, if n > 1 then "s" else "")
		elseif n > 1 then ("Les karts des %d pilotes du serveur"):format(n)
		else "Ton kart · invite des amis pour voir les leurs"
end
majSous()
Players.PlayerAdded:Connect(majSous)
Players.PlayerRemoving:Connect(function()
	task.defer(majSous)
end)
joueur:GetAttributeChangedSignal("CoeursKart"):Connect(majSous)
if colonneCadeaux then
	carte.Parent = colonneCadeaux
end

---------------------------------------------------------------------
-- La page
---------------------------------------------------------------------
local page = Instance.new("Frame")
page.Name = "PageVitrine"
page.AnchorPoint = Vector2.new(0.5, 0.5)
page.Size = UDim2.fromScale(1, 1)
page.Position = UDim2.fromScale(0.5, 0.5)
page.BackgroundColor3 = Color3.new(1, 1, 1)
page.BackgroundTransparency = 0.03
page.Visible = false
page.ZIndex = 40
page.Parent = menu
do
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 14)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 16, 24)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 50, 90)),
	})
	degrade.Rotation = 25
	degrade.Parent = page
	local marges = Instance.new("UIPadding")
	marges.PaddingLeft = UDim.new(0.1, 0)
	marges.PaddingRight = UDim.new(0.1, 0)
	marges.PaddingTop = UDim.new(0, 40)
	marges.PaddingBottom = UDim.new(0, 20)
	marges.Parent = page
	local barre = Instance.new("Frame")
	barre.Size = UDim2.new(0, 140, 0, 5)
	barre.Position = UDim2.new(0, 20, 0, 62)
	barre.BackgroundColor3 = BLEU
	barre.BorderSizePixel = 0
	barre.ZIndex = 41
	barre.Parent = page
	local titre = texte(page, UDim2.new(1, -220, 0, 50), UDim2.new(0, 20, 0, 6), Color3.new(1, 1, 1))
	titre.FontFace = POLICE
	titre.Text = "🏎️ VITRINE DES KARTS"
	titre.ZIndex = 41
	local retour = Instance.new("TextButton")
	retour.AnchorPoint = Vector2.new(1, 0)
	retour.Size = UDim2.fromOffset(150, 46)
	retour.Position = UDim2.new(1, -10, 0, 8)
	retour.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	retour.TextColor3 = Color3.new(1, 1, 1)
	retour.FontFace = POLICE
	retour.TextSize = 20
	retour.Text = "← RETOUR"
	retour.ZIndex = 42
	retour.Parent = page
	coins(retour, 6)
	retour.Activated:Connect(function()
		page.Visible = false
	end)
	local info = texte(page, UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 0, 78), Color3.fromRGB(170, 210, 255), Enum.Font.GothamBold)
	info.Text = "Les karts des pilotes de ce serveur · tes amis en premier · ❤️ pour aimer un kart"
	info.ZIndex = 41
end
local liste = Instance.new("ScrollingFrame")
liste.Size = UDim2.new(1, -40, 1, -120)
liste.Position = UDim2.new(0, 20, 0, 110)
liste.BackgroundTransparency = 1
liste.BorderSizePixel = 0
liste.ScrollBarThickness = 6
liste.AutomaticCanvasSize = Enum.AutomaticSize.Y
liste.CanvasSize = UDim2.new()
liste.ZIndex = 41
liste.Parent = page
local grille = Instance.new("UIGridLayout")
grille.CellSize = UDim2.fromOffset(210, 236)
grille.CellPadding = UDim2.fromOffset(12, 12)
grille.SortOrder = Enum.SortOrder.LayoutOrder
grille.Parent = liste

local amis: { [number]: boolean } = {}
local envoyes: { [number]: boolean } = {}
local modeles: { Model } = {}
local MAX_KARTS = 12 -- (des karts en 3D : on reste raisonnable sur téléphone)

local function estAmi(j: Player): boolean
	if amis[j.UserId] == nil then
		local ok, r = pcall(function()
			return joueur:IsFriendsWith(j.UserId)
		end)
		amis[j.UserId] = ok and r == true
	end
	return amis[j.UserId] == true
end

local function persoDe(j: Player): { [string]: any }
	local perso = table.clone(Config.PersoParDefaut)
	local json = j:GetAttribute("PersoVitrine")
	if type(json) == "string" then
		local ok, t = pcall(HttpService.JSONDecode, HttpService, json)
		if ok and type(t) == "table" then
			for k, v in pairs(t) do
				perso[k] = v
			end
		end
	end
	return perso
end

local function vider()
	for _, e in ipairs(liste:GetChildren()) do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
	table.clear(modeles)
end

local function carteKart(j: Player, ordre: number)
	local moi = j == joueur
	local ami = not moi and estAmi(j)
	local f = Instance.new("Frame")
	f.LayoutOrder = ordre
	f.BackgroundColor3 = if moi then Color3.fromRGB(40, 30, 14) elseif ami then Color3.fromRGB(16, 32, 50) else Color3.fromRGB(24, 24, 30)
	f.ZIndex = 42
	f.Parent = liste
	coins(f, 10)
	local trait = Instance.new("UIStroke")
	trait.Color = if moi then OR elseif ami then BLEU else Color3.fromRGB(60, 60, 70)
	trait.Thickness = if moi or ami then 2 else 1
	trait.Parent = f
	-- Le kart en 3D
	local vue = Instance.new("ViewportFrame")
	vue.Size = UDim2.new(1, -12, 0, 140)
	vue.Position = UDim2.fromOffset(6, 6)
	vue.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	vue.Ambient = Color3.fromRGB(170, 170, 180)
	vue.LightColor = Color3.fromRGB(255, 250, 240)
	vue.LightDirection = Vector3.new(-1, -2, -1)
	vue.ZIndex = 43
	vue.Parent = f
	coins(vue, 8)
	local monde = Instance.new("WorldModel")
	monde.Parent = vue
	local ok, modele = pcall(KartBuilder.Construire, persoDe(j), CFrame.new(), true)
	if ok and modele then
		for _, d in ipairs(modele:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") then
				d:Destroy()
			end
		end
		modele.Parent = monde
		table.insert(modeles, modele)
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	cam.CFrame = CFrame.lookAt(Vector3.new(9, 5.5, -9), Vector3.new(0, 0.8, 0))
	cam.Parent = vue
	vue.CurrentCamera = cam
	-- Les infos
	local nom = texte(f, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 150), Color3.new(1, 1, 1))
	nom.FontFace = POLICE
	nom.Text = if moi then ("%s (TOI)"):format(j.DisplayName) else j.DisplayName
	nom.ZIndex = 43
	nom:SetAttribute("SansTraduction", true)
	local perso = persoDe(j)
	local infoKart = Config.Karts[perso.Kart] or Config.Karts.Basique
	local sous = texte(f, UDim2.new(1, -16, 0, 16), UDim2.fromOffset(8, 176), Color3.fromRGB(200, 200, 210), Enum.Font.GothamMedium)
	sous.Text = ("Niv. %d · %s"):format(j:GetAttribute("Niveau") or 1, infoKart and infoKart.Nom or "Kart")
	sous.ZIndex = 43
	if ami then
		local badge = texte(f, UDim2.fromOffset(70, 20), UDim2.fromOffset(12, 12), Color3.new(1, 1, 1))
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = BLEU
		badge.TextXAlignment = Enum.TextXAlignment.Center
		badge.Text = "👥 AMI"
		badge.ZIndex = 45
		coins(badge, 6)
	end
	-- ❤️
	local coeurs = texte(f, UDim2.new(0.5, -8, 0, 26), UDim2.fromOffset(8, 200), ROSE)
	coeurs.Text = ("❤️ %d"):format(j:GetAttribute("CoeursKart") or 0)
	coeurs.ZIndex = 43
	if not moi and Aimer then
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 0)
		b.Size = UDim2.new(0.5, -10, 0, 28)
		b.Position = UDim2.new(1, -8, 0, 199)
		b.BackgroundColor3 = if envoyes[j.UserId] then Color3.fromRGB(60, 40, 50) else ROSE
		b.TextColor3 = Color3.new(1, 1, 1)
		b.FontFace = POLICE
		b.TextScaled = true
		b.Text = if envoyes[j.UserId] then "✔ AIMÉ" else "❤️ J'AIME"
		b.AutoButtonColor = not envoyes[j.UserId]
		b.ZIndex = 44
		b.Parent = f
		coins(b, 6)
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0, 4)
		marge.PaddingBottom = UDim.new(0, 4)
		marge.Parent = b
		b.Activated:Connect(function()
			if envoyes[j.UserId] then
				return
			end
			envoyes[j.UserId] = true
			b.Text = "✔ AIMÉ"
			b.BackgroundColor3 = Color3.fromRGB(60, 40, 50)
			coeurs.Text = ("❤️ %d"):format((j:GetAttribute("CoeursKart") or 0) + 1)
			Aimer:FireServer(j.UserId)
		end)
	end
end

local function remplir()
	vider()
	local autres = {}
	for _, j in ipairs(Players:GetPlayers()) do
		if j ~= joueur then
			table.insert(autres, j)
		end
	end
	-- Amis d'abord, puis le plus haut niveau
	table.sort(autres, function(a, b)
		local aa, ab = estAmi(a), estAmi(b)
		if aa ~= ab then
			return aa
		end
		return (a:GetAttribute("Niveau") or 1) > (b:GetAttribute("Niveau") or 1)
	end)
	carteKart(joueur, 0)
	for i, j in ipairs(autres) do
		if i >= MAX_KARTS then
			break
		end
		carteKart(j, i)
	end
	if #autres == 0 then
		local seul = texte(liste, UDim2.new(), UDim2.new(), Color3.fromRGB(190, 190, 200))
		seul.LayoutOrder = 99
		seul.TextWrapped = true
		seul.TextXAlignment = Enum.TextXAlignment.Center
		seul.Text = "Tu es seul sur ce serveur… invite tes amis pour voir leurs karts !"
		seul.ZIndex = 42
	end
end

local function ouvrir()
	for _, nom in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageClassement", "PageCadeaux", "PageMissions" }) do
		local autre = menu:FindFirstChild(nom)
		if autre and autre:IsA("GuiObject") then
			autre.Visible = false
		end
	end
	page.Visible = true
	page.Position = UDim2.fromScale(1.5, 0.5)
	TweenService:Create(page, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	remplir()
end
carte.Activated:Connect(ouvrir)
for _, nom in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageClassement", "PageCadeaux", "PageMissions" }) do
	task.spawn(function()
		local autre = menu:WaitForChild(nom, 60)
		if autre and autre:IsA("GuiObject") then
			autre:GetPropertyChangedSignal("Visible"):Connect(function()
				if autre.Visible then
					page.Visible = false
				end
			end)
		end
	end)
end
menu:GetPropertyChangedSignal("Visible"):Connect(function()
	if not menu.Visible then
		page.Visible = false
	end
end)
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if not page.Visible then
		vider() -- (les karts 3D ne restent pas en mémoire)
	end
end)

-- Les karts tournent doucement sur eux-mêmes
RunService.RenderStepped:Connect(function()
	if not page.Visible then
		return
	end
	local angle = os.clock() * 0.6
	for _, m in ipairs(modeles) do
		if m.Parent then
			m:PivotTo(CFrame.Angles(0, angle, 0))
		end
	end
end)

-- Quelqu'un aime ton kart
if Aimer then
	-- (la bulle n'existe QUE quand quelqu'un aime ton kart : rien à l'écran sinon)
	local bulle: TextLabel? = nil
	local function creerBulle(): TextLabel
		local gui = Instance.new("ScreenGui")
		gui.Name = "CoeurKart"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 31
		local b = texte(gui, UDim2.fromOffset(360, 44), UDim2.new(0.5, -180, 0, -60), Color3.new(1, 1, 1))
		b.FontFace = POLICE
		b.TextXAlignment = Enum.TextXAlignment.Center
		b.BackgroundTransparency = 0.1
		b.BackgroundColor3 = ROSE
		b.Text = " "
		coins(b, 10)
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0, 8)
		marge.PaddingBottom = UDim.new(0, 8)
		marge.Parent = b
		gui.Parent = joueur.PlayerGui
		return b
	end
	local n = 0
	Aimer.OnClientEvent:Connect(function(info)
		if type(info) == "table" and info.type == "aime" then
			n += 1
			local moi = n
			if joueur:GetAttribute("EnTuto") then
				return -- (pas pendant le tuto)
			end
			local b = bulle or creerBulle()
			bulle = b
			b.Text = ("❤️ %s aime ton kart !"):format(tostring(info.nom))
			b.Visible = true
			TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, -180, 0, 90) }):Play()
			task.delay(3, function()
				if moi == n then
					local t = TweenService:Create(b, TweenInfo.new(0.3), { Position = UDim2.new(0.5, -180, 0, -60) })
					t.Completed:Connect(function()
						if moi == n and bulle then
							bulle.Parent:Destroy() -- (on l'enlève complètement)
							bulle = nil
						end
					end)
					t:Play()
				end
			end)
		end
	end)
end
