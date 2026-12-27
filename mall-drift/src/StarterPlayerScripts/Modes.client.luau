--[[
	Modes  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Modes

	  ⏱ COURSE CHRONO : chrono en haut de l'écran, portes lumineuses à passer
	    dans l'ordre (la prochaine brille en vert, une flèche la montre), 3 tours.
	  🏆 PAGE CLASSEMENT (menu) : top 10 de la semaine au Drift Battle (avec les
	    récompenses) et top 10 des meilleurs tours chrono.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)

local joueur = Players.LocalPlayer
local hudPartie = joueur:WaitForChild("PlayerGui"):WaitForChild("PartieHUD", 120)
local menu = hudPartie:WaitForChild("Menu", 120) :: Frame
local POLICE = Font.fromEnum(Enum.Font.FredokaOne)
local ROUGE = Color3.fromRGB(225, 30, 45)
local VERT = Color3.fromRGB(70, 230, 120)
local OR = Color3.fromRGB(255, 200, 60)
local C = Config.Chrono or {}

local function coins(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function texte(parent: Instance, taille: UDim2, position: UDim2, couleur: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = taille
	t.Position = position
	t.BackgroundTransparency = 1
	t.TextColor3 = couleur
	t.FontFace = POLICE
	t.TextScaled = true
	t.Text = ""
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Color = Color3.fromRGB(10, 10, 14)
	contour.Parent = t
	t.Parent = parent
	return t
end
local function formatTemps(secondes: number): string
	secondes = math.max(secondes, 0)
	return ("%d:%05.2f"):format(secondes // 60, secondes % 60)
end

---------------------------------------------------------------------
-- ⏱ LA COURSE CHRONO
--   • départ lancé, chrono en direct, portes dans l'ordre (la prochaine en vert)
--   • ÉCART à chaque porte par rapport à ton meilleur tour (-0.42 vert / +0.31 rouge)
--   • FANTÔME : un kart transparent rejoue ton meilleur tour
--   • FLÈCHE au bord de l'écran quand la prochaine porte n'est pas visible
--   • MÉDAILLES 🥇🥈🥉 et écran de résultats à la fin
---------------------------------------------------------------------
local KartBuilder = require(ReplicatedStorage:WaitForChild("KartBuilder"))
local camera = workspace.CurrentCamera

local gui = Instance.new("ScreenGui")
gui.Name = "ChronoHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Enabled = false
gui.Parent = joueur.PlayerGui

local panneau = Instance.new("Frame")
panneau.AnchorPoint = Vector2.new(0.5, 0)
panneau.Size = UDim2.new(0, 420, 0, 78)
panneau.Position = UDim2.new(0.5, 0, 0, 54)
panneau.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
panneau.BackgroundTransparency = 0.15
panneau.Parent = gui
coins(panneau, 10)
require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(panneau)
local lisere = Instance.new("Frame")
lisere.Size = UDim2.new(1, 0, 0, 4)
lisere.BackgroundColor3 = OR
lisere.BorderSizePixel = 0
lisere.Parent = panneau
local texteTour = texte(panneau, UDim2.new(0.25, 0, 0, 26), UDim2.new(0, 12, 0, 12), Color3.new(1, 1, 1))
local textePorte = texte(panneau, UDim2.new(0.25, 0, 0, 18), UDim2.new(0, 12, 0, 44), Color3.fromRGB(170, 230, 180))
local texteTemps = texte(panneau, UDim2.new(0.42, 0, 0, 44), UDim2.new(0.29, 0, 0, 8), OR)
local texteEcart = texte(panneau, UDim2.new(0.42, 0, 0, 20), UDim2.new(0.29, 0, 0, 52), Color3.new(1, 1, 1))
local texteMeilleur = texte(panneau, UDim2.new(0.27, 0, 0, 20), UDim2.new(0.72, -12, 0, 14), Color3.fromRGB(200, 200, 210))
local texteRecord = texte(panneau, UDim2.new(0.27, 0, 0, 16), UDim2.new(0.72, -12, 0, 40), Color3.fromRGB(160, 160, 175))
-- (juste sous le panneau du chrono : ne croise ni les chiffres du départ, ni les messages de drift)
local grandTexte = texte(gui, UDim2.new(0.6, 0, 0, 48), UDim2.new(0.2, 0, 0, 140), VERT)
grandTexte.TextTransparency = 1
do
	local contour = grandTexte:FindFirstChildOfClass("UIStroke")
	if contour then
		contour.Transparency = 1
	end
end
require(ReplicatedStorage.Ecran).Placer(grandTexte) -- (reste sous le panneau, même sur téléphone)

local function montrerGrand(t: string, couleur: Color3, duree: number)
	grandTexte.Text = t
	grandTexte.TextColor3 = couleur
	grandTexte.TextTransparency = 0
	local contourGrand = grandTexte:FindFirstChildOfClass("UIStroke")
	if contourGrand then
		contourGrand.Transparency = 0
	end
	local e = grandTexte:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	e.Parent = grandTexte
	e.Scale = 0.5
	TweenService:Create(e, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = require(ReplicatedStorage.Ecran).Facteur() }):Play()
	task.delay(duree, function()
		if require(ReplicatedStorage:WaitForChild("Langue")).Source(grandTexte) == t then
			TweenService:Create(grandTexte, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			local contour = grandTexte:FindFirstChildOfClass("UIStroke")
			if contour then -- (sinon le contour noir restait seul à l'écran : « L'Anneau de vitesse » en noir)
				TweenService:Create(contour, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end
	end)
end

-- Flèche au bord de l'écran (prochaine porte hors de vue)
local flecheBord = texte(gui, UDim2.fromOffset(56, 56), UDim2.new(), VERT)
flecheBord.AnchorPoint = Vector2.new(0.5, 0.5)
flecheBord.Text = "➤"
flecheBord.Visible = false

-- Les portes (construites par le serveur, invisibles hors course)
local function portesDansLOrdre(idCircuit: any): { Model }
	local racine = workspace:FindFirstChild("ChronoPortes")
	local dossier = racine and type(idCircuit) == "string" and racine:FindFirstChild(idCircuit)
	local liste = {}
	if dossier then
		for _, p in ipairs(dossier:GetChildren()) do
			if p:IsA("Model") then
				table.insert(liste, p)
			end
		end
	end
	table.sort(liste, function(a, b)
		return (a:GetAttribute("Ordre") or 0) < (b:GetAttribute("Ordre") or 0)
	end)
	return liste
end
local flecheMonde = Instance.new("BillboardGui")
flecheMonde.Size = UDim2.fromOffset(80, 80)
flecheMonde.StudsOffset = Vector3.new(0, 6, 0)
flecheMonde.AlwaysOnTop = true
flecheMonde.Enabled = false
flecheMonde.Parent = gui
local texteFlecheMonde = texte(flecheMonde, UDim2.fromScale(1, 1), UDim2.new(), VERT)
texteFlecheMonde.Text = "▼"

local function colorerPortes(portes: { Model }, prochaine: number?)
	for i, porte in ipairs(portes) do
		for _, p in ipairs(porte:GetChildren()) do
			if p:IsA("BasePart") then
				if not prochaine then
					p.Transparency = 1
				elseif i == prochaine then
					p.Transparency = 0.05
					p.Color = VERT
				elseif i == prochaine % #portes + 1 then
					p.Transparency = 0.45 -- (la suivante, pour anticiper la trajectoire)
					p.Color = OR
				else
					p.Transparency = 0.85
					p.Color = OR
				end
			end
		end
	end
	local cible = prochaine and portes[prochaine]
	flecheMonde.Adornee = if cible then cible.PrimaryPart else nil
	flecheMonde.Enabled = cible ~= nil
end

-- Le fantôme : un kart transparent qui rejoue ton meilleur tour
local fantome: Model? = nil
local function creerFantome()
	if fantome then
		return
	end
	local perso = table.clone(Config.PersoParDefaut)
	perso.Carrosserie = "Blanc"
	perso.Neon = "Cyan"
	local m = KartBuilder.Construire(perso, CFrame.new(0, -100, 0), true)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			d.Material = Enum.Material.ForceField
			d.Color = Color3.fromRGB(120, 220, 255)
			d.Transparency = if d.Transparency >= 1 then 1 else 0.35
		elseif d:IsA("SurfaceGui") or d:IsA("Light") then
			d:Destroy()
		end
	end
	m.Name = "FantomeChrono"
	m.Parent = workspace
	fantome = m
end
local function retirerFantome()
	if fantome then
		fantome:Destroy()
		fantome = nil
	end
end

type Point = { t: number, cf: CFrame }
type Course = {
	depart: number, debutTour: number, tour: number, porte: number, tours: number, portes: { Model },
	meilleur: number?, record: number?, temps: { number },
	splits: { number }, meilleursSplits: { number }?,
	trace: { Point }, meilleureTrace: { Point }?, prochainEchantillon: number,
	departCF: CFrame?, replace: boolean,
	multi: boolean, passees: number, nb: number, circuit: string?,
}
local course: Course? = nil
-- (au lobby, pas de course : la place Entraînement s'en charge → on n'attend pas)
local Chrono = (if Config.TypeDePlace() == "Lobby" then nil else remotes:WaitForChild("Chrono", 15)) :: RemoteEvent?

local function chassisDuKart(): BasePart?
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local siege = h and h.SeatPart
	return siege and siege.Parent and siege.Parent:FindFirstChild("Chassis") :: BasePart?
end

-- Position du fantôme à l'instant t du tour (interpolation entre deux points enregistrés)
local function cfFantome(trace: { Point }, t: number): CFrame?
	if #trace < 2 or t > trace[#trace].t then
		return nil
	end
	local bas, haut = 1, #trace
	while haut - bas > 1 do
		local milieu = (bas + haut) // 2
		if trace[milieu].t <= t then
			bas = milieu
		else
			haut = milieu
		end
	end
	local a, b = trace[bas], trace[haut]
	local alpha = if b.t > a.t then (t - a.t) / (b.t - a.t) else 0
	return a.cf:Lerp(b.cf, math.clamp(alpha, 0, 1))
end

-- L'écran de résultats
local resultats = Instance.new("Frame")
resultats.AnchorPoint = Vector2.new(0.5, 0.5)
resultats.Size = UDim2.new(0, 420, 0, 330)
resultats.Position = UDim2.fromScale(0.5, 0.5)
resultats.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
resultats.BackgroundTransparency = 0.05
resultats.Visible = false
do -- (dans son propre écran, AU-DESSUS du menu : le menu s'ouvre dès la fin de la course,
	--  et les résultats s'affichent par-dessus → on ne voit jamais le garage)
	local guiResultats = Instance.new("ScreenGui")
	guiResultats.Name = "ResultatsChrono"
	guiResultats.ResetOnSpawn = false
	guiResultats.DisplayOrder = 41
	guiResultats.Parent = gui.Parent
	resultats.Parent = guiResultats
end
coins(resultats, 12)
local bordResultats = Instance.new("UIStroke")
bordResultats.Color = OR
bordResultats.Thickness = 3
bordResultats.Parent = resultats
local titreResultats = texte(resultats, UDim2.new(1, -40, 0, 44), UDim2.new(0, 20, 0, 14), OR)
local medailleResultats = texte(resultats, UDim2.new(1, -40, 0, 70), UDim2.new(0, 20, 0, 60), Color3.new(1, 1, 1))
local lignesResultats = texte(resultats, UDim2.new(1, -40, 0, 120), UDim2.new(0, 20, 0, 136), Color3.fromRGB(220, 220, 230))
lignesResultats.TextYAlignment = Enum.TextYAlignment.Top
lignesResultats.TextScaled = false
lignesResultats.TextSize = 22
local piedResultats = texte(resultats, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 1, -44), Color3.fromRGB(170, 170, 185))
-- (icônes en emoji sur cette carte : l'icône du pack se posait sur les lettres ;
--  et la ligne de la médaille reste sur UNE ligne, « +25 💰 » ne passe plus en dessous)
for _, l in ipairs({ titreResultats, medailleResultats, lignesResultats }) do
	l:SetAttribute("SansIcone", true)
end
medailleResultats.TextWrapped = false

local function montrerResultats(c: Course?, meilleur: number?, nomMedaille: string?, info: any)
	local circuitFini = c and Config.CircuitChrono(c.circuit)
	local medailles = if circuitFini then circuitFini.Medailles else (C.Medailles or {})
	local medaille = nil
	for _, m in ipairs(medailles) do
		if m.Nom == nomMedaille then
			medaille = m
		end
	end
	local place = info and tonumber(info.place)
	titreResultats.Text = if place and (tonumber(info.nb) or 1) >= 2
		then (if place == 1 then "🏆 VICTOIRE ! 1er sur %d" else "🏁 %de sur %d"):format(if place == 1 then info.nb else place, info.nb)
		elseif info and info.nb and (tonumber(info.nb) or 1) >= 2 then "🏁 COURSE TERMINÉE (hors délai)"
		else "🏁 COURSE TERMINÉE"
	medailleResultats.Text = if medaille then ("%s MÉDAILLE %s  +%d 💰"):format(medaille.Icone, medaille.Nom, medaille.Pieces) else "Pas de médaille… réessaie !"
	medailleResultats.TextColor3 = if medaille and medaille.Nom == "OR" then OR elseif medaille and medaille.Nom == "ARGENT" then Color3.fromRGB(215, 220, 230) elseif medaille then Color3.fromRGB(220, 140, 70) else Color3.fromRGB(200, 200, 210)
	local lignes = {}
	for i, t in ipairs(c and c.temps or {}) do
		table.insert(lignes, ("Tour %d : %s%s"):format(i, formatTemps(t), if meilleur and math.abs(t - meilleur) < 0.01 then "  ⭐" else ""))
	end
	if place and info.gainPlace and info.gainPlace > 0 then
		table.insert(lignes, 1, ("Place : +%d 💰"):format(info.gainPlace))
	end
	lignesResultats.Text = table.concat(lignes, "\n")
	local seuils = {}
	for _, m in ipairs(medailles) do
		table.insert(seuils, ("%s %s"):format(m.Icone, formatTemps(m.Temps)))
	end
	piedResultats.Text = "Objectifs : " .. table.concat(seuils, "  ")
	-- (rien par-dessus la carte : ni le panneau du chrono, ni le grand « TOUR 1 · … 🏆 RECORD »)
	panneau.Visible = false
	grandTexte.TextTransparency = 1
	local contourGrand = grandTexte:FindFirstChildOfClass("UIStroke")
	if contourGrand then
		contourGrand.Transparency = 1
	end
	resultats.Visible = true
	joueur:SetAttribute("RetourMenu", "direct") -- (le MENU s'ouvre tout de suite, derrière les résultats)
	local e = resultats:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	e.Parent = resultats
	local f = require(ReplicatedStorage.Ecran).Facteur()
	e.Scale = 0.5 * f
	TweenService:Create(e, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = f }):Play()
	task.delay(5, function()
		resultats.Visible = false
		if not course then
			gui.Enabled = false
		end
	end)
end

-- 🏁 COURSE À PLUSIEURS : la liste des pilotes en direct (à gauche de l'écran)
local listeCourse = Instance.new("Frame")
listeCourse.Name = "ListeCourse"
listeCourse.AnchorPoint = Vector2.new(0, 0.5)
listeCourse.Size = UDim2.fromOffset(210, 0)
listeCourse.AutomaticSize = Enum.AutomaticSize.Y
listeCourse.Position = UDim2.new(0, 14, 0.42, 0)
listeCourse.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
listeCourse.BackgroundTransparency = 0.25
listeCourse.Visible = false
listeCourse.Parent = gui
coins(listeCourse, 8)
do
	local d = Instance.new("UIListLayout")
	d.Padding = UDim.new(0, 2)
	d.SortOrder = Enum.SortOrder.LayoutOrder
	d.Parent = listeCourse
	local m = Instance.new("UIPadding")
	m.PaddingTop = UDim.new(0, 6)
	m.PaddingBottom = UDim.new(0, 6)
	m.PaddingLeft = UDim.new(0, 8)
	m.PaddingRight = UDim.new(0, 8)
	m.Parent = listeCourse
	pcall(function()
		require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(listeCourse)
	end)
end
local function majPositions(info: any)
	local c = course
	if not c or type(info.liste) ~= "table" then
		return
	end
	for _, e in ipairs(listeCourse:GetChildren()) do
		if e:IsA("TextLabel") then
			e:Destroy()
		end
	end
	local total = math.max(tonumber(info.total) or 1, 1)
	for rang, ligne in ipairs(info.liste) do
		local moi = ligne.id == joueur.UserId
		if moi then
			texteRecord.Text = ("📍 POSITION %d/%d"):format(rang, #info.liste)
			texteRecord.TextColor3 = if rang == 1 then OR else Color3.new(1, 1, 1)
		end
		local t = texte(listeCourse, UDim2.new(1, 0, 0, 22), UDim2.new(), if moi then OR else Color3.new(1, 1, 1))
		t.LayoutOrder = rang
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Text = if ligne.arrive then ("%d. %s  🏁"):format(rang, tostring(ligne.nom))
			else ("%d. %s  %d%%"):format(rang, tostring(ligne.nom), math.floor(100 * (tonumber(ligne.passees) or 0) / total))
		t:SetAttribute("SansTraduction", true)
	end
	listeCourse.Visible = c.multi
end

local function arreterCourse()
	local c = course
	course = nil
	if c then
		colorerPortes(c.portes, nil)
	end
	flecheBord.Visible = false
	listeCourse.Visible = false
	texteRecord.TextColor3 = Color3.fromRGB(160, 160, 175)
	retirerFantome()
	return c
end

-- 🏁 LE CHOIX « SOLO / EN LIGNE » et LA SALLE D'ATTENTE de la course à plusieurs
--   (au-dessus du menu : on peut attendre en regardant le menu)
local attente: any = {}
do
	local Voyage = remotes:WaitForChild("Voyage", 5) :: RemoteEvent?
	local typePlace = Config.TypeDePlace()
	local ICI = typePlace == "ToutEnUn" or typePlace == "Entrainement" -- (la course se joue ici)
	local guiAttente = Instance.new("ScreenGui")
	guiAttente.Name = "CourseEnLigne"
	guiAttente.ResetOnSpawn = false
	guiAttente.DisplayOrder = 46
	guiAttente.IgnoreGuiInset = true
	guiAttente.Parent = joueur.PlayerGui

	-- Le choix
	local fond = Instance.new("TextButton")
	fond.Size = UDim2.fromScale(1, 1)
	fond.BackgroundColor3 = Color3.new(0, 0, 0)
	fond.BackgroundTransparency = 0.45
	fond.AutoButtonColor = false
	fond.Text = ""
	fond.Visible = false
	fond.Parent = guiAttente
	local boite = Instance.new("Frame")
	boite.AnchorPoint = Vector2.new(0.5, 0.5)
	boite.Size = UDim2.fromOffset(560, 300)
	boite.Position = UDim2.fromScale(0.5, 0.5)
	boite.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	boite.Parent = fond
	coins(boite, 14)
	local bordBoite = Instance.new("UIStroke")
	bordBoite.Color = OR
	bordBoite.Thickness = 3
	bordBoite.Parent = boite
	pcall(function()
		require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(boite)
	end)
	local titreChoix = texte(boite, UDim2.new(1, -40, 0, 40), UDim2.fromOffset(20, 14), OR)
	titreChoix:SetAttribute("SansIcone", true)
	titreChoix.Text = "⏱️ COURSE CHRONO"
	local fermer = Instance.new("TextButton")
	fermer.AnchorPoint = Vector2.new(1, 0)
	fermer.Size = UDim2.fromOffset(40, 40)
	fermer.Position = UDim2.new(1, -10, 0, 10)
	fermer.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	fermer.TextColor3 = Color3.new(1, 1, 1)
	fermer.FontFace = POLICE
	fermer.TextScaled = true
	fermer.Text = "✕"
	fermer.Parent = boite
	coins(fermer, 8)
	local function grosBouton(x: number, icone: string, titreB: string, sousB: string, couleur: Color3): TextButton
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0.5, -30, 0, 200)
		b.Position = UDim2.new(x, if x == 0 then 20 else 10, 0, 74)
		b.BackgroundColor3 = couleur
		b.Text = ""
		b.Parent = boite
		coins(b, 10)
		local degradeB = Instance.new("UIGradient")
		degradeB.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
		degradeB.Rotation = 90
		degradeB.Parent = b
		local i = texte(b, UDim2.new(1, -20, 0, 70), UDim2.fromOffset(10, 12), Color3.new(1, 1, 1))
		i.Text = icone
		local t = texte(b, UDim2.new(1, -20, 0, 36), UDim2.fromOffset(10, 88), Color3.new(1, 1, 1))
		t.Text = titreB
		local st = texte(b, UDim2.new(1, -20, 0, 50), UDim2.fromOffset(10, 132), Color3.fromRGB(235, 235, 240))
		st.TextWrapped = true
		st.Text = sousB
		local e = Instance.new("UIScale")
		e.Parent = b
		b.MouseEnter:Connect(function()
			TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1.04 }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(e, TweenInfo.new(0.12), { Scale = 1 }):Play()
		end)
		return b
	end
	local boutonSolo = grosBouton(0, "👻", "SOLO", "Un des 5 circuits au hasard, contre ton fantôme", Color3.fromRGB(40, 150, 220))
	local boutonLigne = grosBouton(0.5, "🏁", "EN LIGNE", "Course contre d'autres joueurs (2 à 6)", Color3.fromRGB(230, 60, 60))

	-- Le bandeau d'attente (et d'invitation pour les autres joueurs)
	local bandeau = Instance.new("Frame")
	bandeau.AnchorPoint = Vector2.new(0.5, 1)
	bandeau.Size = UDim2.fromOffset(520, 70)
	bandeau.Position = UDim2.new(0.5, 0, 1, -24)
	bandeau.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	bandeau.BackgroundTransparency = 0.05
	bandeau.Visible = false
	bandeau.Parent = guiAttente
	coins(bandeau, 12)
	local bordBandeau = Instance.new("UIStroke")
	bordBandeau.Color = OR
	bordBandeau.Thickness = 2
	bordBandeau.Parent = bandeau
	pcall(function()
		require(ReplicatedStorage:WaitForChild("Ecran")).Adapter(bandeau)
	end)
	local ligne1 = texte(bandeau, UDim2.new(0.68, -16, 0, 28), UDim2.fromOffset(14, 8), OR)
	ligne1.TextXAlignment = Enum.TextXAlignment.Left
	local ligne2 = texte(bandeau, UDim2.new(0.68, -16, 0, 20), UDim2.fromOffset(14, 40), Color3.fromRGB(220, 220, 230))
	ligne2.TextXAlignment = Enum.TextXAlignment.Left
	local action = Instance.new("TextButton")
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Size = UDim2.new(0.3, -10, 0, 46)
	action.Position = UDim2.new(1, -12, 0.5, 0)
	action.TextColor3 = Color3.new(1, 1, 1)
	action.FontFace = POLICE
	action.TextScaled = true
	action.Parent = bandeau
	coins(action, 8)
	local margeAction = Instance.new("UIPadding")
	margeAction.PaddingTop = UDim.new(0, 8)
	margeAction.PaddingBottom = UDim.new(0, 8)
	margeAction.Parent = action
	local invitationCachee = false -- (« ✕ » sur l'invitation : plus d'invitation jusqu'à la prochaine salle)
	local cacher = Instance.new("TextButton")
	cacher.AnchorPoint = Vector2.new(0.5, 0.5)
	cacher.Size = UDim2.fromOffset(28, 28)
	cacher.Position = UDim2.new(1, 0, 0, 0)
	cacher.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
	cacher.TextColor3 = Color3.new(1, 1, 1)
	cacher.FontFace = POLICE
	cacher.TextScaled = true
	cacher.Text = "✕"
	cacher.Visible = false
	cacher.Parent = bandeau
	coins(cacher, 14)
	cacher.Activated:Connect(function()
		invitationCachee = true
		bandeau.Visible = false
	end)

	local function libre(): boolean
		return joueur:GetAttribute("Role") == nil and not joueur:GetAttribute("EnSalle") and not joueur:GetAttribute("EnTuto") and course == nil
	end
	local function rejoindre(attendus: number?)
		joueur:SetAttribute("EnFileCourse", true)
		if ICI and Chrono then
			Chrono:FireServer("rejoindre", attendus)
		elseif Voyage then
			if typePlace == "Lobby" then
				Voyage:FireServer({ mode = "CourseChrono" })
			else
				Voyage:FireServer({ mode = "Entrainement", chrono = true, course = true })
			end
		end
		action:SetAttribute("Rejoindre", false)
		cacher.Visible = false
		ligne1.Text = "🏁 RECHERCHE DE PILOTES…"
		ligne2.Text = "La course part dès qu'on est 2"
		action.Text = "ANNULER"
		action.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
		bandeau.Visible = true
	end
	attente.rejoindre = rejoindre
	local function annuler()
		joueur:SetAttribute("EnFileCourse", nil)
		bandeau.Visible = false
		if ICI and Chrono then
			Chrono:FireServer("annuler")
		elseif Voyage and typePlace == "Lobby" then
			Voyage:FireServer({ mode = "CourseAnnuler" })
		end
	end
	action.Activated:Connect(function()
		if joueur:GetAttribute("EnFileCourse") then
			annuler()
		elseif action:GetAttribute("Rejoindre") then
			rejoindre(nil)
		end
	end)

	-- (le circuit est tiré AU HASARD par le serveur : jamais 2 fois le même d'affilée)
	local function choisir(solo: boolean)
		fond.Visible = false
		if solo then
			joueur:SetAttribute("FermerMenu", true)
			if ICI and Chrono then
				Chrono:FireServer("lancer")
			elseif Voyage then
				Voyage:FireServer({ mode = "Entrainement", chrono = true }) -- (la course se joue dans la place Entraînement)
			end
		else
			rejoindre(nil)
		end
	end
	boutonSolo.Activated:Connect(function()
		choisir(true)
	end)
	boutonLigne.Activated:Connect(function()
		choisir(false)
	end)
	fermer.Activated:Connect(function()
		fond.Visible = false
	end)
	joueur:GetAttributeChangedSignal("ChoixChrono"):Connect(function()
		if joueur:GetAttribute("ChoixChrono") then
			joueur:SetAttribute("ChoixChrono", nil)
			if joueur:GetAttribute("EnFileCourse") then
				bandeau.Visible = true -- (déjà en attente : on montre juste la salle)
				return
			end
			fond.Visible = true
			local e = boite:FindFirstChildOfClass("UIScale")
			if e then
				local f = e.Scale
				e.Scale = f * 0.6
				TweenService:Create(e, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = f }):Play()
			end
		end
	end)

	-- La salle (envoyée chaque seconde par le serveur de la place)
	attente.salle = function(info: any)
		local n = tonumber(info.n) or 0
		if joueur:GetAttribute("EnFileCourse") then
			if info.annule then
				return
			end
			bandeau.Visible = true
			action:SetAttribute("Rejoindre", false)
			cacher.Visible = false
			action.Text = "ANNULER"
			action.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
			ligne1.Text = ("🏁 COURSE EN LIGNE · %d/%d pilotes"):format(n, info.max or 6)
			local circuitSalle = Config.CircuitChrono(info.circuit)
			ligne1.Text = ligne1.Text .. (if circuitSalle then " · " .. circuitSalle.Icone .. " " .. circuitSalle.Nom else "")
			ligne2.Text = if info.reste then ("Départ dans %d s"):format(info.reste)
				elseif info.resteSeul then ("En attente d'un adversaire… (solo dans %d s)"):format(info.resteSeul)
				else "En attente d'un adversaire…"
		elseif n > 0 and libre() and not invitationCachee then
			-- Invitation : un autre joueur attend une course
			bandeau.Visible = true
			action:SetAttribute("Rejoindre", true)
			cacher.Visible = true
			action.Text = "REJOINDRE"
			action.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
			ligne1.Text = ("🏁 %s lance une course chrono !"):format(tostring((info.noms or {})[1] or "Un joueur"))
			ligne2.Text = if info.reste then ("%d/%d pilotes · départ dans %d s"):format(n, info.max or 6, info.reste) else ("%d/%d pilotes · rejoins-le !"):format(n, info.max or 6)
		else
			if n == 0 then
				invitationCachee = false
			end
			bandeau.Visible = false
		end
	end
	attente.seul = function()
		joueur:SetAttribute("EnFileCourse", nil)
		bandeau.Visible = false
		joueur:SetAttribute("FermerMenu", true)
		montrerGrand("Personne n'est venu : course en SOLO !", OR, 3)
	end
	attente.depart = function()
		bandeau.Visible = false
		joueur:SetAttribute("FermerMenu", true)
	end
	-- Au lobby : la petite file d'attente avant le voyage
	if Voyage then
		Voyage.OnClientEvent:Connect(function(info)
			if type(info) ~= "table" then
				return
			end
			if info.type == "fileCourse" then
				if info.annule or not joueur:GetAttribute("EnFileCourse") then
					bandeau.Visible = false
					return
				end
				bandeau.Visible = true
				ligne1.Text = ("🏁 RECHERCHE DE PILOTES · %d en file"):format(info.n or 1)
				ligne2.Text = ("Départ vers la course dans %d s max"):format(info.reste or 0)
			elseif info.type == "depart" or info.type == "erreur" then
				bandeau.Visible = false
				if info.type == "erreur" then
					joueur:SetAttribute("EnFileCourse", nil)
				end
			end
		end)
	end
end

if Chrono then
	-- (le fantôme et les meilleurs écarts restent d'une course à l'autre pendant la session)
	-- (un fantôme et des écarts par circuit)
	local fantomesSession: { [string]: { Point } } = {}
	local splitsSessions: { [string]: { number } } = {}

	Chrono.OnClientEvent:Connect(function(info)
		if type(info) ~= "table" then
			return
		end
		if info.type == "debut" then
			local idCircuit = if type(info.circuit) == "string" then info.circuit else "grand"
			local portes = portesDansLOrdre(idCircuit)
			local depart = os.clock() + 3.2 -- (après le 3, 2, 1)
			course = {
				depart = depart, debutTour = depart, tour = 1, porte = 1, tours = info.tours or 1, portes = portes,
				meilleur = nil, record = if type(info.record) == "number" then info.record / 1000 else nil, temps = {},
				splits = {}, meilleursSplits = splitsSessions[idCircuit],
				trace = {}, meilleureTrace = fantomesSession[idCircuit], prochainEchantillon = 0,
				departCF = if typeof(info.depart) == "CFrame" then info.depart else nil, replace = false,
				multi = info.multi == true, passees = 0, nb = tonumber(info.nb) or 1, circuit = idCircuit,
			}
			local circuitInfo = Config.CircuitChrono(idCircuit)
			if circuitInfo then
				task.delay(0.3, montrerGrand, ("%s %s"):format(circuitInfo.Icone, circuitInfo.Nom), OR, 2.6)
			end
			if info.multi then
				course.meilleureTrace = nil -- (course à plusieurs : pas de fantôme, les vrais karts suffisent)
			end
			joueur:SetAttribute("EnFileCourse", nil)
			attente.depart()
			colorerPortes(portes, 1)
			gui.Enabled = true
			resultats.Visible = false
			texteEcart.Text = ""
			texteRecord.Text = if course.multi then ("📍 POSITION ?/%d"):format(course.nb)
				elseif course.record then ("Record : %s"):format(formatTemps(course.record)) else "Pas encore de record"
			texteMeilleur.Text = "Meilleur : —"
			panneau.Visible = false
			-- Départ lancé : on place aussi le kart de notre côté (on en a le contrôle)
			task.delay(1.3, function()
				local c = course
				local ch = chassisDuKart()
				if c and c.departCF and ch and ch.Parent then
					local modele = ch.Parent :: Model
					modele:PivotTo(c.departCF)
					ch.AssemblyLinearVelocity = Vector3.zero
					c.replace = true
				end
			end)
		elseif info.type == "positions" then
			majPositions(info)
		elseif info.type == "salle" then
			attente.salle(info)
		elseif info.type == "seul" then
			attente.seul()
		elseif info.type == "fin" then
			-- Fin du chrono (ou abandon) : le MENU s'ouvre tout de suite, sans passer par le garage
			joueur:SetAttribute("RetourMenu", "direct")
			local c = arreterCourse()
			if info.abandon then
				gui.Enabled = false
				return
			end
			local meilleur = if type(info.meilleur) == "number" then info.meilleur / 1000 else (c and c.meilleur)
			montrerResultats(c, meilleur, info.medaille, info)
			listeCourse.Visible = false
		end
	end)

	local horsDuKart = 0
	RunService.RenderStepped:Connect(function(dt)
		local c = course
		if not c then
			return
		end
		local maintenant = os.clock()
		local porteCible = c.portes[c.porte]
		-- Flèche au bord de l'écran si la prochaine porte est hors de vue
		if porteCible and porteCible.PrimaryPart then
			local p, visible = camera:WorldToViewportPoint(porteCible.PrimaryPart.Position)
			local taille = camera.ViewportSize
			if visible and p.X > 0 and p.X < taille.X and p.Y > 0 and p.Y < taille.Y then
				flecheBord.Visible = false
			else
				local centre = taille / 2
				local dir = Vector2.new(p.X, p.Y) - centre
				if not visible then
					dir = -dir -- (derrière la caméra)
				end
				if dir.Magnitude < 1 then
					dir = Vector2.new(0, -1)
				end
				dir = dir.Unit
				local bord = math.min((taille.X / 2 - 60) / math.max(math.abs(dir.X), 0.001), (taille.Y / 2 - 60) / math.max(math.abs(dir.Y), 0.001))
				flecheBord.Position = UDim2.fromOffset(centre.X + dir.X * bord, centre.Y + dir.Y * bord)
				flecheBord.Rotation = math.deg(math.atan2(dir.Y, dir.X))
				flecheBord.Visible = true
			end
		end
		-- Pendant le 3, 2, 1 : le panneau est caché (les feux de départ sont à cet endroit)
		panneau.Visible = maintenant >= c.depart
		if maintenant < c.depart then
			texteTemps.Text = "PRÊT ?"
			texteTour.Text = ("TOUR 1/%d"):format(c.tours)
			textePorte.Text = ("PORTE 1/%d"):format(#c.portes)
			return
		end
		local tTour = maintenant - c.debutTour
		texteTemps.Text = formatTemps(tTour)
		texteTour.Text = ("TOUR %d/%d"):format(math.min(c.tour, c.tours), c.tours)
		textePorte.Text = ("PORTE %d/%d"):format(c.porte, #c.portes)
		local ch = chassisDuKart()
		if not ch then
			horsDuKart += dt
			if horsDuKart > 3 and Chrono then
				Chrono:FireServer("quitter") -- (descendu du kart : la course s'arrête)
				arreterCourse()
				gui.Enabled = false
			end
			return
		end
		horsDuKart = 0
		-- Enregistrement de la trajectoire (pour le fantôme du prochain tour)
		if maintenant >= c.prochainEchantillon then
			c.prochainEchantillon = maintenant + 0.05
			table.insert(c.trace, { t = tTour, cf = ch.CFrame })
		end
		-- Le fantôme rejoue le meilleur tour
		local trace = c.meilleureTrace
		if trace then
			local cfF = cfFantome(trace, tTour)
			if cfF then
				creerFantome()
				if fantome then
					fantome:PivotTo(cfF)
				end
			elseif fantome then
				fantome:PivotTo(CFrame.new(0, -100, 0)) -- (fantôme arrivé : il disparaît)
			end
		end
		if not porteCible or not porteCible.PrimaryPart then
			return
		end
		local cible = porteCible.PrimaryPart.Position
		local ecart = Vector3.new(ch.Position.X - cible.X, 0, ch.Position.Z - cible.Z).Magnitude
		-- (et au bon ÉTAGE : passer sous une porte du 1er étage ne compte pas)
		if ecart < (C.DistancePorte or 13) and math.abs(ch.Position.Y - cible.Y) < 16 then
			-- Écart avec le meilleur tour à cette porte
			c.splits[c.porte] = tTour
			local ref = c.meilleursSplits and c.meilleursSplits[c.porte]
			if ref then
				local d = tTour - ref
				texteEcart.Text = ("%s%.2f"):format(if d < 0 then "-" else "+", math.abs(d))
				texteEcart.TextColor3 = if d < 0 then VERT else Color3.fromRGB(255, 90, 90)
			end
			c.porte += 1
			if c.multi and Chrono then
				c.passees += 1
				Chrono:FireServer("porte", c.passees) -- (positions en direct)
			end
			if c.porte > #c.portes then
				-- Tour terminé !
				local temps = tTour
				table.insert(c.temps, temps)
				local estMeilleur = not c.meilleur or temps < (c.meilleur :: number)
				if estMeilleur then
					c.meilleur = temps
					c.meilleursSplits = c.splits
					c.meilleureTrace = c.trace
					if c.circuit then
						fantomesSession[c.circuit] = c.trace
						splitsSessions[c.circuit] = c.splits
					end
					texteMeilleur.Text = ("Meilleur : %s"):format(formatTemps(temps))
				end
				local estRecord = not c.record or temps < (c.record :: number)
				if estRecord then
					c.record = temps
					texteRecord.Text = ("Record : %s"):format(formatTemps(temps))
				end
				montrerGrand(("TOUR %d · %s%s"):format(c.tour, formatTemps(temps), if estRecord then "  🏆 RECORD !" elseif estMeilleur then "  ⭐" else ""), if estRecord then OR else VERT, 1.8)
				if Chrono then
					Chrono:FireServer("tour", temps)
				end
				c.tour += 1
				c.porte = 1
				c.splits = {}
				c.trace = {}
				c.debutTour = maintenant
				retirerFantome() -- (il repartira avec le nouveau tour)
			end
			colorerPortes(c.portes, if c.tour <= c.tours then c.porte else nil)
		end
	end)

	-- Arrivée dans la place Entraînement en ayant choisi « CHRONO » au lobby
	task.spawn(function()
		local donnees = TeleportService:GetLocalPlayerTeleportData()
		if type(donnees) == "table" and donnees.chrono then
			local perso = joueur.Character or joueur.CharacterAdded:Wait()
			perso:WaitForChild("HumanoidRootPart", 10)
			task.wait(3)
			if donnees.course then
				attente.rejoindre(tonumber(donnees.attendus))
			else
				Chrono:FireServer("lancer", donnees.circuit)
			end
		end
	end)
end

---------------------------------------------------------------------
-- 🏆 LA PAGE CLASSEMENT (dans le menu)
---------------------------------------------------------------------
local Classements = remotes:WaitForChild("Classements", 15) :: RemoteFunction?

local page = Instance.new("Frame")
page.Name = "PageClassement"
page.AnchorPoint = Vector2.new(0.5, 0.5)
page.Size = UDim2.fromScale(1, 1)
page.Position = UDim2.fromScale(0.5, 0.5)
page.BackgroundColor3 = Color3.new(1, 1, 1)
page.BackgroundTransparency = 0.03
page.Visible = false
page.ZIndex = 40
page.Parent = menu
local degrade = Instance.new("UIGradient")
degrade.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 10, 14)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 15, 10)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 55, 10)),
})
degrade.Rotation = 25
degrade.Parent = page
local marges = Instance.new("UIPadding")
marges.PaddingLeft = UDim.new(0.12, 0)
marges.PaddingRight = UDim.new(0.12, 0)
marges.PaddingTop = UDim.new(0, 40)
marges.PaddingBottom = UDim.new(0, 30)
marges.Parent = page
local titre = texte(page, UDim2.new(1, -220, 0, 50), UDim2.new(0, 20, 0, 6), Color3.new(1, 1, 1))
titre.Text = "CLASSEMENT"
titre.TextXAlignment = Enum.TextXAlignment.Left
titre.ZIndex = 41
local barreTitre = Instance.new("Frame")
barreTitre.Size = UDim2.new(0, 140, 0, 5)
barreTitre.Position = UDim2.new(0, 20, 0, 62)
barreTitre.BackgroundColor3 = OR
barreTitre.BorderSizePixel = 0
barreTitre.ZIndex = 41
barreTitre.Parent = page
local retour = Instance.new("TextButton")
retour.AnchorPoint = Vector2.new(1, 0)
retour.Size = UDim2.fromOffset(150, 46)
retour.Position = UDim2.new(1, -10, 0, 8)
retour.BackgroundColor3 = Color3.fromRGB(34, 34, 42)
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

-- Onglets
local onglets = {}
local ongletActif = "semaine"
for i, def in ipairs({ { "semaine", "🔥 DRIFT BATTLE · SEMAINE" }, { "chronoSemaine", "⏱ CHRONO · SEMAINE" }, { "chrono", "⏱ CHRONO · RECORDS" } }) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1 / 3, -8, 0, 44)
	b.Position = UDim2.new((i - 1) / 3, (i - 1) * 4, 0, 84)
	b.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.FontFace = POLICE
	b.TextScaled = true
	b.Text = def[2]
	b.ZIndex = 42
	b.Parent = page
	coins(b, 6)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 10)
	marge.PaddingBottom = UDim.new(0, 10)
	marge.Parent = b
	onglets[def[1]] = b
end
local info = texte(page, UDim2.new(1, -40, 0, 22), UDim2.new(0, 20, 0, 138), Color3.fromRGB(255, 220, 120))
info.ZIndex = 41
local liste = Instance.new("Frame")
liste.Size = UDim2.new(1, -40, 1, -230)
liste.Position = UDim2.new(0, 20, 0, 170)
liste.BackgroundTransparency = 1
liste.ZIndex = 41
liste.Parent = page
local dispo = Instance.new("UIListLayout")
dispo.Padding = UDim.new(0, 6)
dispo.SortOrder = Enum.SortOrder.LayoutOrder
dispo.Parent = liste
local monResultat = texte(page, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 1, -50), Color3.new(1, 1, 1))
monResultat.ZIndex = 41

local donnees: any = nil
-- Onglet RECORDS : une rangée de boutons pour choisir le circuit
local circuitClassement = (Config.Chrono.Circuits or {})[1] and Config.Chrono.Circuits[1].Id or "grand"
local selecteur = Instance.new("Frame")
selecteur.Size = UDim2.new(1, -40, 0, 30)
selecteur.Position = UDim2.new(0, 20, 0, 134)
selecteur.BackgroundTransparency = 1
selecteur.Visible = false
selecteur.ZIndex = 41
selecteur.Parent = page
local boutonsCircuits: { [string]: TextButton } = {}
do
	local d = Instance.new("UIListLayout")
	d.FillDirection = Enum.FillDirection.Horizontal
	d.Padding = UDim.new(0, 6)
	d.Parent = selecteur
	local liste5 = Config.Chrono.Circuits or {}
	for i, circuit in ipairs(liste5) do
		local b = Instance.new("TextButton")
		b.LayoutOrder = i
		b.Size = UDim2.new(1 / #liste5, -6, 1, 0)
		b.BackgroundColor3 = Color3.fromRGB(34, 34, 40)
		b.TextColor3 = Color3.new(1, 1, 1)
		b.FontFace = POLICE
		b.TextScaled = true
		b.Text = ("%s %s"):format(circuit.Icone, circuit.Nom)
		b.ZIndex = 42
		b.Parent = selecteur
		coins(b, 6)
		local marge = Instance.new("UIPadding")
		marge.PaddingTop = UDim.new(0, 5)
		marge.PaddingBottom = UDim.new(0, 5)
		marge.PaddingLeft = UDim.new(0, 4)
		marge.PaddingRight = UDim.new(0, 4)
		marge.Parent = b
		boutonsCircuits[circuit.Id] = b
	end
end
local COULEURS_RANG = { Color3.fromRGB(255, 205, 50), Color3.fromRGB(210, 215, 225), Color3.fromRGB(220, 140, 70) }

local function remplir()
	for _, e in ipairs(liste:GetChildren()) do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
	for nom, b in pairs(onglets) do
		b.BackgroundColor3 = if nom == ongletActif then ROUGE else Color3.fromRGB(34, 34, 40)
	end
	if not donnees then
		info.Text = "Chargement…"
		return
	end
	local bloc = donnees[ongletActif] or {}
	selecteur.Visible = ongletActif == "chrono"
	info.Visible = ongletActif ~= "chrono"
	if ongletActif == "chrono" then
		-- (records : le bloc du circuit choisi dans la rangée de boutons)
		for id, b in pairs(boutonsCircuits) do
			b.BackgroundColor3 = if id == circuitClassement then OR else Color3.fromRGB(34, 34, 40)
			b.TextColor3 = if id == circuitClassement then Color3.fromRGB(30, 20, 0) else Color3.new(1, 1, 1)
		end
		local trouve = {}
		for _, c in ipairs(bloc.circuits or {}) do
			if c.id == circuitClassement then
				trouve = c
			end
		end
		bloc = trouve
	end
	local top = bloc.top or {}
	if ongletActif == "semaine" or ongletActif == "chronoSemaine" then
		local reste = bloc.finDans or 0
		local r = bloc.recompenses or {}
		info.Text = ("🏆 1er %s 💰 · 2e %s · 3e %s · 4e à 10e %s  —  fin dans %dj %dh"):format(r[1] or 0, r[2] or 0, r[3] or 0, r[4] or 0, reste // 86400, (reste % 86400) // 3600)
		local circuitSemaine = ongletActif == "chronoSemaine" and Config.CircuitChrono(bloc.circuit)
		if circuitSemaine then
			info.Text = ("⭐ Circuit de la semaine : %s %s"):format(circuitSemaine.Icone, circuitSemaine.Nom) .. "  —  " .. info.Text
		end
		if ongletActif == "semaine" then
			monResultat.Text = ("Ton meilleur score de la semaine : %d pts"):format(bloc.monScore or 0)
		else
			monResultat.Text = if type(bloc.monTour) == "number" then ("Ton meilleur tour de la semaine : %s"):format(formatTemps(bloc.monTour / 1000)) else "Fais une course CHRONO cette semaine pour entrer dans le classement !"
		end
	else
		info.Text = "Les meilleurs tours de tous les joueurs"
		monResultat.Text = if type(bloc.monTour) == "number" then ("Ton meilleur tour : %s"):format(formatTemps(bloc.monTour / 1000)) else "Fais une course CHRONO pour entrer dans le classement !"
	end
	if #top == 0 then
		local vide = texte(liste, UDim2.new(1, 0, 0, 40), UDim2.new(), Color3.fromRGB(190, 190, 200))
		vide.Text = "Personne pour l'instant… sois le premier !"
		vide.ZIndex = 42
		return
	end
	for _, ligne in ipairs(top) do
		local f = Instance.new("Frame")
		f.LayoutOrder = ligne.rang
		f.Size = UDim2.new(1, 0, 0, 40)
		f.BackgroundColor3 = if ligne.id == joueur.UserId then Color3.fromRGB(80, 30, 40) else Color3.fromRGB(26, 26, 32)
		f.ZIndex = 42
		f.Parent = liste
		coins(f, 6)
		local rang = texte(f, UDim2.new(0, 50, 1, -10), UDim2.fromOffset(10, 5), COULEURS_RANG[ligne.rang] or Color3.new(1, 1, 1))
		rang.Text = "#" .. ligne.rang
		rang.ZIndex = 43
		local nom = texte(f, UDim2.new(0.7, -84, 1, -12), UDim2.new(0, 70, 0, 6), Color3.new(1, 1, 1)) -- (s'arrête avant le score)
		nom.Text = tostring(ligne.nom)
		nom.TextXAlignment = Enum.TextXAlignment.Left
		nom.ZIndex = 43
		local score = texte(f, UDim2.new(0.3, -20, 1, -12), UDim2.new(0.7, 10, 0, 6), OR)
		score.Text = if ongletActif ~= "semaine" then formatTemps((tonumber(ligne.score) or 0) / 1000) else ("%d pts"):format(tonumber(ligne.score) or 0)
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.ZIndex = 43
	end
end
for nom, b in pairs(onglets) do
	b.Activated:Connect(function()
		ongletActif = nom
		remplir()
	end)
end
for id, b in pairs(boutonsCircuits) do
	b.Activated:Connect(function()
		circuitClassement = id
		remplir()
	end)
end

local function ouvrirPage()
	-- Une seule page à la fois
	for _, autre in ipairs({ "Magasin", "RoueDuJour", "Apercu", "PageCadeaux" }) do
		local p = menu:FindFirstChild(autre)
		if p and p:IsA("GuiObject") then
			p.Visible = false
		end
	end
	page.Visible = true
	page.Position = UDim2.fromScale(1.5, 0.5)
	TweenService:Create(page, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	remplir()
	task.spawn(function()
		if Classements then
			local ok, r = pcall(function()
				return Classements:InvokeServer()
			end)
			if ok and type(r) == "table" then
				donnees = r
				remplir()
			end
		end
	end)
end
joueur:GetAttributeChangedSignal("OuvrirClassement"):Connect(function()
	if joueur:GetAttribute("OuvrirClassement") then
		joueur:SetAttribute("OuvrirClassement", false)
		ouvrirPage()
	end
end)
menu:GetPropertyChangedSignal("Visible"):Connect(function()
	if not menu.Visible then
		page.Visible = false
	end
end)
