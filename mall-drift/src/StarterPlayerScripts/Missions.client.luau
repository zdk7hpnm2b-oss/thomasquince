--[[
	Missions  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Missions

	🎯 LES MISSIONS DU JOUR (côté joueur)
	  • Une carte « 🎯 Missions du jour » en haut des cadeaux (colonne de droite du menu),
	    avec la progression (ex. 1/3) et une pastille rouge quand une récompense attend.
	  • La page : les 3 missions, leur barre de progression, RÉCLAMER, et le BONUS du jour.
	  • Un bandeau en jeu quand une mission est terminée.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local MissionsRemote = remotes:WaitForChild("Missions", 30) :: RemoteFunction?
local MissionsMaj = remotes:WaitForChild("MissionsMaj", 30) :: RemoteEvent?
if not MissionsRemote or not MissionsMaj then
	return
end

local joueur = Players.LocalPlayer
local hud = joueur:WaitForChild("PlayerGui"):WaitForChild("PartieHUD", 120)
local menu = hud:WaitForChild("Menu", 120) :: Frame
local colonneCadeaux = menu:WaitForChild("ColonneDroite", 120):WaitForChild("Cadeaux", 30)

local POLICE = Font.fromEnum(Enum.Font.FredokaOne)
local ROUGE = Color3.fromRGB(225, 30, 45)
local VERT = Color3.fromRGB(50, 170, 90)
local OR = Color3.fromRGB(255, 200, 60)
local VIOLET = Color3.fromRGB(255, 120, 40)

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

local etat: any = nil
local remplir: () -> ()

---------------------------------------------------------------------
-- La carte dans la colonne de droite
---------------------------------------------------------------------
local carte = Instance.new("TextButton")
carte.Name = "CarteMissions"
carte.LayoutOrder = 0 -- (tout en haut des cadeaux)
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
	degrade.Color = ColorSequence.new(VIOLET:Lerp(Color3.new(1, 1, 1), 0.35), VIOLET:Lerp(Color3.new(0, 0, 0), 0.15))
	degrade.Rotation = 90
	degrade.Parent = fondIcone
	local contour = Instance.new("UIStroke")
	contour.Color = Color3.new(1, 1, 1)
	contour.Transparency = 0.55
	contour.Thickness = 2
	contour.Parent = fondIcone
	local icone = texte(fondIcone, UDim2.new(1, -10, 1, -10), UDim2.fromOffset(5, 5), Color3.new(1, 1, 1))
	icone.TextXAlignment = Enum.TextXAlignment.Center
	icone.Text = "🎯"
	icone.ZIndex = 25
	local e = Instance.new("UIScale")
	e.Parent = carte
	carte.MouseEnter:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1.04 }):Play()
	end)
	carte.MouseLeave:Connect(function()
		TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
end
local titreCarte = texte(carte, UDim2.new(1, -70, 0, 22), UDim2.fromOffset(62, 9), Color3.new(1, 1, 1))
titreCarte.FontFace = POLICE
titreCarte.Text = "Missions du jour"
local sousCarte = texte(carte, UDim2.new(1, -70, 0, 16), UDim2.fromOffset(62, 34), Color3.fromRGB(190, 190, 200), Enum.Font.GothamMedium)
sousCarte.Text = "Chargement…"
local pastille = Instance.new("Frame")
pastille.AnchorPoint = Vector2.new(0.5, 0.5)
pastille.Size = UDim2.fromOffset(16, 16)
pastille.Position = UDim2.new(1, -4, 0, 4)
pastille.BackgroundColor3 = Color3.fromRGB(240, 40, 50)
pastille.Visible = false
pastille.ZIndex = 26
pastille.Parent = carte
coins(pastille, 8)
if colonneCadeaux then
	carte.Parent = colonneCadeaux
end

---------------------------------------------------------------------
-- La page des missions
---------------------------------------------------------------------
local page = Instance.new("Frame")
page.Name = "PageMissions"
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
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 14, 12)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 40, 10)),
	})
	degrade.Rotation = 25
	degrade.Parent = page
	local marges = Instance.new("UIPadding")
	marges.PaddingLeft = UDim.new(0.12, 0)
	marges.PaddingRight = UDim.new(0.12, 0)
	marges.PaddingTop = UDim.new(0, 40)
	marges.PaddingBottom = UDim.new(0, 30)
	marges.Parent = page
	local barre = Instance.new("Frame")
	barre.Size = UDim2.new(0, 140, 0, 5)
	barre.Position = UDim2.new(0, 20, 0, 62)
	barre.BackgroundColor3 = VIOLET
	barre.BorderSizePixel = 0
	barre.ZIndex = 41
	barre.Parent = page
	local titre = texte(page, UDim2.new(1, -220, 0, 50), UDim2.new(0, 20, 0, 6), Color3.new(1, 1, 1))
	titre.FontFace = POLICE
	titre.Text = "🎯 MISSIONS DU JOUR"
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
end
local infoPage = texte(page, UDim2.new(1, -40, 0, 22), UDim2.new(0, 20, 0, 80), Color3.fromRGB(255, 200, 140), Enum.Font.GothamBold)
infoPage.ZIndex = 41
local liste = Instance.new("Frame")
liste.Size = UDim2.new(1, -40, 1, -130)
liste.Position = UDim2.new(0, 20, 0, 114)
liste.BackgroundTransparency = 1
liste.ZIndex = 41
liste.Parent = page
local dispo = Instance.new("UIListLayout")
dispo.Padding = UDim.new(0, 10)
dispo.SortOrder = Enum.SortOrder.LayoutOrder
dispo.Parent = liste

local function demander(action: string, indice: number?)
	local ok, r = pcall(function()
		return (MissionsRemote :: RemoteFunction):InvokeServer(action, indice)
	end)
	if ok and type(r) == "table" then
		etat = r
		remplir()
	end
end

local function bouton(parent: Instance, texteBouton: string, couleur: Color3, actif: boolean): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Size = UDim2.new(0.22, 0, 0, 44) -- (assez de place pour « 0 / 8000 » à gauche)
	b.Position = UDim2.new(1, -12, 0.5, 0)
	b.BackgroundColor3 = couleur
	b.AutoButtonColor = actif
	b.TextColor3 = Color3.new(1, 1, 1)
	b.FontFace = POLICE
	b.TextScaled = true
	b.Text = texteBouton
	b.ZIndex = 43
	b.Parent = parent
	coins(b, 6)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 8)
	marge.PaddingBottom = UDim.new(0, 8)
	marge.PaddingLeft = UDim.new(0, 6)
	marge.PaddingRight = UDim.new(0, 6)
	marge.Parent = b
	return b
end

local ICONES = { "🔥", "🏁", "🧭" }
remplir = function()
	for _, e in ipairs(liste:GetChildren()) do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
	if not etat then
		sousCarte.Text = "Chargement…"
		infoPage.Text = "Chargement…"
		return
	end
	local finies, pret = 0, false
	for i, m in ipairs(etat.missions or {}) do
		if m.fait >= m.but then
			finies += 1
		end
		pret = pret or m.pret
		local f = Instance.new("Frame")
		f.LayoutOrder = i
		f.Size = UDim2.new(1, 0, 0, 84)
		f.BackgroundColor3 = if m.pris then Color3.fromRGB(22, 40, 28) else Color3.fromRGB(26, 26, 32)
		f.ZIndex = 42
		f.Parent = liste
		coins(f, 8)
		local ic = texte(f, UDim2.fromOffset(48, 48), UDim2.new(0, 14, 0.5, -24), Color3.new(1, 1, 1))
		ic.TextXAlignment = Enum.TextXAlignment.Center
		ic.Text = if m.pris then "✅" else ICONES[i] or "🎯"
		ic.ZIndex = 43
		local t = texte(f, UDim2.new(0.62, -80, 0, 26), UDim2.fromOffset(76, 12), Color3.new(1, 1, 1))
		t.FontFace = POLICE
		t.Text = m.texte
		t.ZIndex = 43
		-- Barre de progression
		local fond = Instance.new("Frame")
		fond.Size = UDim2.new(0.62, -80, 0, 14)
		fond.Position = UDim2.fromOffset(76, 48)
		fond.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
		fond.ZIndex = 43
		fond.Parent = f
		coins(fond, 7)
		local plein = Instance.new("Frame")
		plein.Size = UDim2.fromScale(math.clamp(m.fait / math.max(m.but, 1), 0, 1), 1)
		plein.BackgroundColor3 = if m.fait >= m.but then VERT else VIOLET
		plein.ZIndex = 44
		plein.Parent = fond
		coins(plein, 7)
		local compte = texte(f, UDim2.new(0.13, -4, 0, 18), UDim2.new(0.62, 0, 0, 46), Color3.fromRGB(200, 200, 210), Enum.Font.GothamBold)
		compte.Text = ("%d / %d"):format(m.fait, m.but)
		compte.ZIndex = 43
		local gain = texte(f, UDim2.new(0.13, -4, 0, 22), UDim2.new(0.62, 0, 0, 14), OR)
		gain.Text = ("+%d 💰"):format(m.gain)
		gain.ZIndex = 43
		if m.pris then
			bouton(f, "✔ PRIS", Color3.fromRGB(40, 70, 50), false)
		elseif m.pret then
			local b = bouton(f, "RÉCLAMER", VERT, true)
			b.Activated:Connect(function()
				demander("prendre", i)
			end)
		else
			bouton(f, "EN COURS", Color3.fromRGB(45, 45, 55), false)
		end
	end
	-- Le bonus (les 3 missions réclamées)
	local bonus = etat.bonus or {}
	local fb = Instance.new("Frame")
	fb.LayoutOrder = 10
	fb.Size = UDim2.new(1, 0, 0, 70)
	fb.BackgroundColor3 = if etat.bonusPret then Color3.fromRGB(120, 85, 10) else Color3.fromRGB(32, 28, 20)
	fb.ZIndex = 42
	fb.Parent = liste
	coins(fb, 8)
	local tb = texte(fb, UDim2.new(0.7, -20, 0, 26), UDim2.fromOffset(16, 10), OR)
	tb.FontFace = POLICE
	tb.Text = ("🏆 BONUS : les 3 missions → +%d 💰 +%d XP"):format(bonus.Pieces or 0, bonus.XP or 0)
	tb.ZIndex = 43
	local sb = texte(fb, UDim2.new(0.7, -20, 0, 16), UDim2.fromOffset(16, 42), Color3.fromRGB(210, 200, 180), Enum.Font.GothamMedium)
	sb.Text = "Réclame les 3 récompenses pour débloquer le bonus"
	sb.ZIndex = 43
	if etat.bonusPris then
		bouton(fb, "✔ PRIS", Color3.fromRGB(40, 70, 50), false)
	elseif etat.bonusPret then
		pret = true
		local b = bouton(fb, "RÉCLAMER", ROUGE, true)
		b.Activated:Connect(function()
			demander("bonus")
		end)
	else
		bouton(fb, "🔒", Color3.fromRGB(45, 45, 55), false)
	end
	local reste = math.max(etat.finDans or 0, 0)
	infoPage.Text = ("Nouvelles missions dans %dh %02dmin · les mêmes pour tous les joueurs"):format(reste // 3600, (reste % 3600) // 60)
	sousCarte.Text = if etat.bonusPris then "✔ Tout est fait, reviens demain !" elseif pret then "🎁 Récompense à réclamer !" else ("%d/%d terminées"):format(finies, #(etat.missions or {}))
	pastille.Visible = pret
end

local function ouvrir()
	-- Une seule page à la fois
	for _, nom in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageClassement", "PageCadeaux", "PageVitrine" }) do
		local autre = menu:FindFirstChild(nom)
		if autre and autre:IsA("GuiObject") then
			autre.Visible = false
		end
	end
	page.Visible = true
	page.Position = UDim2.fromScale(1.5, 0.5)
	TweenService:Create(page, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	remplir()
	task.spawn(demander, "etat")
end
carte.Activated:Connect(ouvrir)
-- (une autre page s'ouvre, ou le menu se ferme : on range la nôtre)
for _, nom in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageClassement", "PageCadeaux", "PageVitrine" }) do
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

---------------------------------------------------------------------
-- Les nouvelles du serveur
---------------------------------------------------------------------
local bandeauGui = Instance.new("ScreenGui")
bandeauGui.Name = "BandeauMission"
bandeauGui.ResetOnSpawn = false
bandeauGui.DisplayOrder = 30
bandeauGui.Parent = joueur.PlayerGui
local bandeau = Instance.new("Frame")
bandeau.AnchorPoint = Vector2.new(0.5, 0)
bandeau.Size = UDim2.fromOffset(440, 64)
bandeau.Position = UDim2.new(0.5, 0, 0, -80)
bandeau.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
bandeau.BackgroundTransparency = 0.08
bandeau.Visible = false -- (caché hors annonce : sinon il dépasse sous la barre Roblox)
bandeau.Parent = bandeauGui
coins(bandeau, 10)
do
	local trait = Instance.new("UIStroke")
	trait.Color = VIOLET
	trait.Thickness = 2
	trait.Parent = bandeau
	pcall(function()
		require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(bandeau)
	end)
end
local bandeauTitre = texte(bandeau, UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 6), OR)
bandeauTitre.FontFace = POLICE
bandeauTitre.TextXAlignment = Enum.TextXAlignment.Center
local bandeauSous = texte(bandeau, UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 36), Color3.new(1, 1, 1), Enum.Font.GothamBold)
bandeauSous.TextXAlignment = Enum.TextXAlignment.Center
local numeroBandeau = 0

MissionsMaj.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.type == "terminee" then
		if joueur:GetAttribute("EnTuto") then
			return -- (pendant le tuto : rien d'autre que la carte du tuto ; la pastille du menu suffit)
		end
		numeroBandeau += 1
		bandeau.Visible = true
		local n = numeroBandeau
		bandeauTitre.Text = "🎯 MISSION TERMINÉE !"
		bandeauSous.Text = ("Réclame +%d 💰 dans le menu (Missions du jour)"):format(info.gain or 0)
		TweenService:Create(bandeau, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 16) }):Play()
		task.delay(4, function()
			if n == numeroBandeau then
				local t = TweenService:Create(bandeau, TweenInfo.new(0.35), { Position = UDim2.new(0.5, 0, 0, -80) })
				t.Completed:Connect(function()
					if n == numeroBandeau then
						bandeau.Visible = false
					end
				end)
				t:Play()
			end
		end)
	elseif info.missions then
		etat = info
		remplir()
	end
end)

-- Premier chargement (le serveur a besoin de quelques secondes pour lire les données)
task.spawn(function()
	task.wait(4)
	for _ = 1, 10 do
		demander("etat")
		if etat then
			break
		end
		task.wait(3)
	end
	-- (le compte à rebours « nouvelles missions dans… » avance tout seul)
	while true do
		task.wait(60)
		if etat and etat.finDans then
			etat.finDans -= 60
			if etat.finDans <= 0 then
				demander("etat")
			elseif page.Visible then
				remplir()
			end
		end
	end
end)
