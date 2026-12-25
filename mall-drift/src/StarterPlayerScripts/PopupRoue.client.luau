--[[
	PopupRoue (LocalScript, dans StarterPlayerScripts)

	Au début du jeu, s'il reste un TOUR DE ROUE GRATUIT aujourd'hui :
	une pop-up « 🎡 TOUR GRATUIT ! » sur le menu, avec le bouton TOURNER qui ouvre la roue.
	  • joueur qui revient : dès que le menu s'affiche
	  • 1re venue : après le tuto et la page des récompenses
	Une seule fois par session.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local playerGui = joueur:WaitForChild("PlayerGui")
local menu = playerGui:WaitForChild("PartieHUD", 120):WaitForChild("Menu", 120) :: Frame

local POLICE = Font.fromEnum(Enum.Font.FredokaOne)

local gui = Instance.new("ScreenGui")
gui.Name = "PopupRoue"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 40 -- (au-dessus du menu, sous l'écran de recherche)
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
carte.Size = UDim2.fromOffset(420, 300)
carte.BackgroundColor3 = Color3.fromRGB(22, 20, 30)
carte.Parent = gui
Instance.new("UICorner", carte).CornerRadius = UDim.new(0, 18)
local bord = Instance.new("UIStroke")
bord.Color = Color3.fromRGB(255, 200, 60)
bord.Thickness = 3
bord.Parent = carte
local echelle = Instance.new("UIScale")
echelle.Parent = carte

local function label(taille: UDim2, position: UDim2, texte: string, couleur: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Size = taille
	l.Position = position
	l.BackgroundTransparency = 1
	l.FontFace = POLICE
	l.TextScaled = true
	l.TextColor3 = couleur
	l.Text = texte
	l.Parent = carte
	return l
end

local icone = label(UDim2.fromOffset(110, 110), UDim2.new(0.5, 0, 0, -50), "🎡", Color3.new(1, 1, 1))
label(UDim2.new(1, -40, 0, 46), UDim2.new(0.5, 0, 0, 70), "TOUR GRATUIT !", Color3.fromRGB(255, 205, 70))
label(UDim2.new(1, -60, 0, 24), UDim2.new(0.5, 0, 0, 122), "Ta roue du jour t'attend : tente le 🦄 JACKPOT", Color3.fromRGB(220, 220, 230))

local tourner = Instance.new("TextButton")
tourner.AnchorPoint = Vector2.new(0.5, 0)
tourner.Size = UDim2.fromOffset(260, 60)
tourner.Position = UDim2.new(0.5, 0, 0, 168)
tourner.BackgroundColor3 = Color3.fromRGB(235, 40, 55)
tourner.FontFace = POLICE
tourner.TextScaled = true
tourner.TextColor3 = Color3.new(1, 1, 1)
tourner.Text = "TOURNER LA ROUE"
tourner.Parent = carte
Instance.new("UICorner", tourner).CornerRadius = UDim.new(0, 12)
local margeTourner = Instance.new("UIPadding")
margeTourner.PaddingTop = UDim.new(0, 12)
margeTourner.PaddingBottom = UDim.new(0, 12)
margeTourner.Parent = tourner
local echelleTourner = Instance.new("UIScale")
echelleTourner.Parent = tourner

local plusTard = Instance.new("TextButton")
plusTard.AnchorPoint = Vector2.new(0.5, 0)
plusTard.Size = UDim2.fromOffset(160, 28)
plusTard.Position = UDim2.new(0.5, 0, 0, 242)
plusTard.BackgroundTransparency = 1
plusTard.FontFace = POLICE
plusTard.TextScaled = true
plusTard.TextColor3 = Color3.fromRGB(150, 150, 165)
plusTard.Text = "Plus tard"
plusTard.Parent = carte

local dejaMontre = false
local ouvert = false

local function fermer()
	if not ouvert then
		return
	end
	ouvert = false
	TweenService:Create(echelle, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
	task.delay(0.2, function()
		gui.Enabled = false
	end)
end

local function montrer()
	dejaMontre = true
	ouvert = true
	gui.Enabled = true
	echelle.Scale = 0
	TweenService:Create(echelle, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = Ecran.Facteur() }):Play()
	task.spawn(function()
		local t = 0
		while ouvert do
			t += task.wait()
			icone.Rotation = (t * 90) % 360
			echelleTourner.Scale = 1 + 0.05 * math.sin(t * 6)
		end
	end)
end

tourner.Activated:Connect(function()
	fermer()
	joueur:SetAttribute("OuvrirRoue", true) -- (PartieUI ouvre la roue)
end)
plusTard.Activated:Connect(fermer)
voile.Activated:Connect(fermer)

-- Le bon moment : menu affiché, rien d'autre par-dessus, tuto fini
local function autrePageOuverte(): boolean
	for _, nom in ipairs({ "PageCadeaux", "Magasin", "RoueDuJour", "Apercu", "PageClassement" }) do
		local p = menu:FindFirstChild(nom)
		if p and p:IsA("GuiObject") and p.Visible then
			return true
		end
	end
	return false
end

task.spawn(function()
	local pret = 0
	while not dejaMontre do
		task.wait(0.25)
		local ok = menu.Visible
			and joueur:GetAttribute("TutoFait") == true
			and (tonumber(joueur:GetAttribute("ToursGratuits")) or 0) > 0
			and not joueur:GetAttribute("EnTuto")
			and not joueur:GetAttribute("Pret")
			and not autrePageOuverte()
		pret = if ok then pret + 0.25 else 0
		if pret >= 1.25 then -- (le menu est là depuis un peu plus d'une seconde)
			montrer()
		end
	end
end)
