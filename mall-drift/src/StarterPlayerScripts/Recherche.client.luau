--[[
	Recherche (LocalScript, dans StarterPlayerScripts)

	L'ÉCRAN DE RECHERCHE DE PARTIE EN LIGNE (Police contre Fugitifs), quand on
	clique sur « EN LIGNE » :
	  • la caméra continue de survoler le mall derrière (le menu reste ouvert, on
	    ne voit plus le garage une demi-seconde)
	  • les boutons du menu s'effacent : UN seul écran, propre, rien qui se superpose
	  • radar animé, joueurs trouvés (places qui se remplissent), temps d'attente,
	    une astuce, et le bouton ANNULER
	  • partie trouvée : flash, « PARTIE TROUVÉE ! », puis fondu au noir jusqu'au voyage
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local TYPE = Config.TypeDePlace()
local MAX_JOUEURS = 8 -- (4 contre 4 : serveurs de 8)

local BLEU = Color3.fromRGB(70, 130, 255)
local ROUGE = Color3.fromRGB(235, 45, 60)
local OR = Color3.fromRGB(255, 205, 70)
local VERT = Color3.fromRGB(80, 230, 130)

local gui = Instance.new("ScreenGui")
gui.Name = "RechercheHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 45 -- (au-dessus du menu)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

-- Fond : sombre sur les bords, on voit le mall au centre
local fond = Instance.new("Frame")
fond.Size = UDim2.fromScale(1, 1)
fond.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
fond.BackgroundTransparency = 0.35
fond.BorderSizePixel = 0
fond.Parent = gui
local degradeFond = Instance.new("UIGradient")
degradeFond.Rotation = 90
degradeFond.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.35, 0.45),
	NumberSequenceKeypoint.new(0.65, 0.45),
	NumberSequenceKeypoint.new(1, 0),
})
degradeFond.Parent = fond

-- Tout le contenu dans un bloc centré (réduit sur téléphone)
local bloc = Instance.new("Frame")
bloc.AnchorPoint = Vector2.new(0.5, 0.5)
bloc.Position = UDim2.fromScale(0.5, 0.5)
bloc.Size = UDim2.fromOffset(640, 640)
bloc.BackgroundTransparency = 1
bloc.Parent = gui
local echelleBloc = Instance.new("UIScale")
echelleBloc.Parent = bloc

local function texte(parent: Instance, taille: UDim2, position: UDim2, couleur: Color3, police: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Size = taille
	l.Position = position
	l.BackgroundTransparency = 1
	l.TextColor3 = couleur
	l.Font = police or Enum.Font.FredokaOne
	l.TextScaled = true
	l.Parent = parent
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Transparency = 0.35
	contour.Parent = l
	return l
end

-- En haut : badge EN LIGNE + titre
local badge = texte(bloc, UDim2.fromOffset(150, 30), UDim2.fromOffset(320, 0), Color3.new(1, 1, 1))
badge.Text = "● EN LIGNE"
badge.BackgroundColor3 = ROUGE
badge.BackgroundTransparency = 0
Instance.new("UICorner", badge).CornerRadius = UDim.new(0.5, 0)
local margeBadge = Instance.new("UIPadding")
margeBadge.PaddingTop = UDim.new(0, 5)
margeBadge.PaddingBottom = UDim.new(0, 5)
margeBadge.Parent = badge
local titre = texte(bloc, UDim2.fromOffset(620, 64), UDim2.fromOffset(320, 42), Color3.new(1, 1, 1))
titre.Text = "🚓 POLICE  vs  FUGITIFS 🏃"
local degradeTitre = Instance.new("UIGradient")
degradeTitre.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 170, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 150, 150)),
})
degradeTitre.Parent = titre

-- Au centre : le RADAR (anneaux qui s'élargissent + aiguille qui tourne)
local radar = Instance.new("Frame")
radar.AnchorPoint = Vector2.new(0.5, 0.5)
radar.Size = UDim2.fromOffset(230, 230)
radar.Position = UDim2.fromOffset(320, 245)
radar.BackgroundColor3 = Color3.fromRGB(14, 22, 40)
radar.BackgroundTransparency = 0.25
radar.Parent = bloc
Instance.new("UICorner", radar).CornerRadius = UDim.new(0.5, 0)
local bordRadar = Instance.new("UIStroke")
bordRadar.Color = BLEU
bordRadar.Thickness = 3
bordRadar.Parent = radar
for _, r in ipairs({ 0.33, 0.66 }) do
	local anneau = Instance.new("Frame")
	anneau.AnchorPoint = Vector2.new(0.5, 0.5)
	anneau.Position = UDim2.fromScale(0.5, 0.5)
	anneau.Size = UDim2.fromScale(r, r)
	anneau.BackgroundTransparency = 1
	anneau.Parent = radar
	Instance.new("UICorner", anneau).CornerRadius = UDim.new(0.5, 0)
	local t = Instance.new("UIStroke")
	t.Color = BLEU
	t.Transparency = 0.6
	t.Parent = anneau
end
local aiguille = Instance.new("Frame")
aiguille.AnchorPoint = Vector2.new(0.5, 0.5)
aiguille.Position = UDim2.fromScale(0.5, 0.5)
aiguille.Size = UDim2.new(1, -6, 0, 3)
aiguille.BackgroundTransparency = 1
aiguille.Parent = radar
local trait = Instance.new("Frame")
trait.Size = UDim2.new(0.5, 0, 1, 0)
trait.Position = UDim2.fromScale(0.5, 0)
trait.BorderSizePixel = 0
trait.BackgroundColor3 = Color3.fromRGB(120, 200, 255)
trait.Parent = aiguille
local degradeTrait = Instance.new("UIGradient")
degradeTrait.Transparency = NumberSequence.new(0, 1)
degradeTrait.Parent = trait
-- Les ondes qui partent du centre
local ondes: { Frame } = {}
for i = 1, 3 do
	local o = Instance.new("Frame")
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = UDim2.fromScale(0.5, 0.5)
	o.BackgroundTransparency = 1
	o.Parent = radar
	Instance.new("UICorner", o).CornerRadius = UDim.new(0.5, 0)
	local t = Instance.new("UIStroke")
	t.Color = Color3.fromRGB(120, 200, 255)
	t.Thickness = 2
	t.Parent = o
	ondes[i] = o
end
local icone = texte(radar, UDim2.fromOffset(70, 70), UDim2.new(0.5, 0, 0.5, -35), Color3.new(1, 1, 1))
icone.Text = "🚨"

-- Sous le radar : l'état, les places, le temps
local etat = texte(bloc, UDim2.fromOffset(520, 38), UDim2.fromOffset(320, 378), Color3.new(1, 1, 1))
etat.Text = "RECHERCHE DE JOUEURS"
local points = texte(bloc, UDim2.fromOffset(60, 38), UDim2.fromOffset(600, 378), Color3.new(1, 1, 1))
points.AnchorPoint = Vector2.new(0, 0)
points.Text = ""
local places = Instance.new("Frame")
places.AnchorPoint = Vector2.new(0.5, 0)
places.Size = UDim2.fromOffset(MAX_JOUEURS * 30 + (MAX_JOUEURS - 1) * 8, 30)
places.Position = UDim2.fromOffset(320, 428)
places.BackgroundTransparency = 1
places.Parent = bloc
local dispoPlaces = Instance.new("UIListLayout")
dispoPlaces.FillDirection = Enum.FillDirection.Horizontal
dispoPlaces.Padding = UDim.new(0, 8)
dispoPlaces.Parent = places
local pastilles: { Frame } = {}
for i = 1, MAX_JOUEURS do
	local p = Instance.new("Frame")
	p.Size = UDim2.fromOffset(30, 30)
	p.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
	p.LayoutOrder = i
	p.Parent = places
	Instance.new("UICorner", p).CornerRadius = UDim.new(0.5, 0)
	local t = Instance.new("UIStroke")
	t.Color = Color3.fromRGB(90, 100, 130)
	t.Thickness = 2
	t.Parent = p
	pastilles[i] = p
end
local compte = texte(bloc, UDim2.fromOffset(520, 26), UDim2.fromOffset(320, 468), Color3.fromRGB(200, 210, 230), Enum.Font.GothamMedium)
local chrono = texte(bloc, UDim2.fromOffset(200, 26), UDim2.fromOffset(320, 500), OR)
local astuce = texte(bloc, UDim2.fromOffset(600, 22), UDim2.fromOffset(320, 540), Color3.fromRGB(170, 180, 200), Enum.Font.GothamMedium)

local annuler = Instance.new("TextButton")
annuler.AnchorPoint = Vector2.new(0.5, 0)
annuler.Size = UDim2.fromOffset(220, 48)
annuler.Position = UDim2.fromOffset(320, 584)
annuler.BackgroundColor3 = Color3.fromRGB(32, 34, 44)
annuler.TextColor3 = Color3.new(1, 1, 1)
annuler.Font = Enum.Font.FredokaOne
annuler.TextScaled = true
annuler.Text = "✕ ANNULER"
annuler.Parent = bloc
Instance.new("UICorner", annuler).CornerRadius = UDim.new(0, 12)
local bordAnnuler = Instance.new("UIStroke")
bordAnnuler.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bordAnnuler.Color = Color3.fromRGB(120, 125, 150)
bordAnnuler.Thickness = 2
bordAnnuler.Parent = annuler
local margeAnnuler = Instance.new("UIPadding")
margeAnnuler.PaddingTop = UDim.new(0, 10)
margeAnnuler.PaddingBottom = UDim.new(0, 10)
margeAnnuler.Parent = annuler

-- PARTIE TROUVÉE : flash + grand texte, puis noir
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 5
flash.Parent = gui
local noir = Instance.new("Frame")
noir.Size = UDim2.fromScale(1, 1)
noir.BackgroundColor3 = Color3.new(0, 0, 0)
noir.BackgroundTransparency = 1
noir.BorderSizePixel = 0
noir.ZIndex = 6
noir.Parent = gui
local trouve = texte(gui, UDim2.new(0.8, 0, 0, 80), UDim2.fromScale(0.5, 0.4), VERT)
trouve.ZIndex = 7
trouve.Text = "PARTIE TROUVÉE !"
trouve.Visible = false
local trouveSous = texte(gui, UDim2.new(0.6, 0, 0, 32), UDim2.new(0.5, 0, 0.4, 92), Color3.new(1, 1, 1), Enum.Font.GothamMedium)
trouveSous.ZIndex = 7
trouveSous.Visible = false
local echelleTrouve = Instance.new("UIScale")
echelleTrouve.Parent = trouve

---------------------------------------------------------------------
local ASTUCES = {
	"Astuce : un drift qui dure longtemps donne un gros BOOST",
	"Astuce : les fugitifs gagnent un boost d'évasion en drift",
	"Astuce : cache-toi derrière les boutiques, la police ne voit pas à travers les murs",
	"Astuce : la police gagne de l'XP pour chaque arrestation",
	"Astuce : monte au 1er étage par le tapis roulant pour semer la police",
}

local ouvert = false
local debut = 0
local phaseTrouvee = false
local caches: { [GuiObject]: boolean } = {}

local function menu(): Frame?
	local hud = joueur.PlayerGui:FindFirstChild("PartieHUD")
	return hud and hud:FindFirstChild("Menu") :: Frame?
end

-- Le menu derrière : on garde le fond (la caméra survole le mall) mais on efface ses boutons
local function cacherMenu(cacher: boolean)
	local m = menu()
	if cacher and m then
		for _, c in ipairs(m:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible then
				caches[c] = true
				c.Visible = false
			end
		end
	else
		for c in pairs(caches) do
			if c.Parent then
				c.Visible = true
			end
		end
		table.clear(caches)
	end
end

local function doitSafficher(): boolean
	if joueur:GetAttribute("PartieTrouvee") then
		return true
	end
	-- (la salle d'attente du serveur — EnSalle — fait partie de la recherche : l'écran reste
	--  affiché jusqu'au tirage au sort, sinon il se fermait au bout d'1 ou 2 s)
	return joueur:GetAttribute("Pret") == true and joueur:GetAttribute("Role") == nil
end

-- Compte à rebours de la salle d'attente (place « tout en un » / test dans Studio)
local salle: { temps: number, recu: number, bots: number }? = nil

local function majOuverture()
	local voulu = doitSafficher()
	if voulu == ouvert then
		return
	end
	ouvert = voulu
	if ouvert then
		debut = os.clock()
		phaseTrouvee = false
		salle = nil
		etat:SetAttribute("Mode", nil)
		etat.Text = "RECHERCHE DE JOUEURS"
		gui.Enabled = true
		cacherMenu(true)
		-- Entrée : le bloc apparaît en zoomant doucement
		fond.BackgroundTransparency = 1
		TweenService:Create(fond, TweenInfo.new(0.35), { BackgroundTransparency = 0.35 }):Play()
		echelleBloc.Scale = 0.85 * Ecran.Facteur()
		TweenService:Create(echelleBloc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = Ecran.Facteur() }):Play()
		bloc.Visible = true
		trouve.Visible = false
		trouveSous.Visible = false
		noir.BackgroundTransparency = 1
		flash.BackgroundTransparency = 1
		annuler.Visible = true
	else
		salle = nil
		gui.Enabled = false
		cacherMenu(false)
	end
end

local function partieTrouvee(n: number)
	if phaseTrouvee then
		return
	end
	phaseTrouvee = true
	annuler.Visible = false
	etat.Text = "PARTIE TROUVÉE !"
	etat.TextColor3 = VERT
	bordRadar.Color = VERT
	for i, p in ipairs(pastilles) do
		p.BackgroundColor3 = if i <= n then VERT else Color3.fromRGB(40, 44, 58)
	end
	flash.BackgroundTransparency = 0.2
	TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	task.delay(0.6, function()
		if not phaseTrouvee then
			return
		end
		bloc.Visible = false
		trouve.Visible = true
		trouveSous.Visible = true
		trouveSous.Text = (if n > 1 then "%d joueurs · chargement de la partie…" else "%d joueur · chargement de la partie…"):format(n)
		echelleTrouve.Scale = 0.4
		TweenService:Create(echelleTrouve, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(noir, TweenInfo.new(1.2), { BackgroundTransparency = 0.05 }):Play()
	end)
	-- (si le voyage échoue, on revient à la normale)
	task.delay(20, function()
		if phaseTrouvee and joueur.Parent then
			joueur:SetAttribute("PartieTrouvee", nil)
		end
	end)
end

for _, nom in ipairs({ "Pret", "Role", "EnSalle", "PartieTrouvee" }) do
	joueur:GetAttributeChangedSignal(nom):Connect(function()
		-- (place « tout en un » : la manche commence → on rend la main à l'écran du tirage)
		if nom == "Role" and joueur:GetAttribute("Role") ~= nil and joueur:GetAttribute("PartieTrouvee") then
			joueur:SetAttribute("PartieTrouvee", nil)
			return
		end
		majOuverture()
		local n = joueur:GetAttribute("PartieTrouvee")
		if n and ouvert then
			partieTrouvee(tonumber(n) or 2)
		elseif not n then
			phaseTrouvee = false
		end
	end)
end

annuler.Activated:Connect(function()
	if phaseTrouvee then
		return
	end
	local Voyage = remotes:FindFirstChild("Voyage") :: RemoteEvent?
	if Voyage and TYPE ~= "ToutEnUn" then
		Voyage:FireServer({ mode = "PoliceFugitifs" }) -- (recliquer = quitter la file)
	else
		local Partie = remotes:FindFirstChild("Partie") :: RemoteEvent?
		if Partie then
			Partie:FireServer({ type = "pret", valeur = false })
		end
	end
	-- (on ferme tout de suite, sans attendre la réponse du serveur)
	joueur:SetAttribute("Pret", false)
end)

-- L'animation (seulement quand l'écran est ouvert)
RunService.RenderStepped:Connect(function()
	if not ouvert then
		return
	end
	local t = os.clock() - debut
	-- (si un autre script réaffiche le menu pendant la recherche, on le recache)
	for c in pairs(caches) do
		if c.Visible then
			c.Visible = false
		end
	end
	aiguille.Rotation = (t * 120) % 360
	for i, o in ipairs(ondes) do
		local k = ((t * 0.6) + (i - 1) / 3) % 1
		o.Size = UDim2.fromScale(0.15 + k * 0.85, 0.15 + k * 0.85)
		local trait = o:FindFirstChildOfClass("UIStroke")
		if trait then
			trait.Transparency = k
		end
	end
	badge.BackgroundTransparency = if math.floor(t * 2) % 2 == 0 then 0 else 0.35
	degradeTitre.Offset = Vector2.new(0.3 * math.sin(t * 1.5), 0)
	if phaseTrouvee then
		return
	end
	if salle then
		-- Salle d'attente : la partie est trouvée, départ imminent
		local reste = math.max(0, math.ceil(salle.temps - (os.clock() - salle.recu)))
		local nSalle = math.clamp((tonumber(joueur:GetAttribute("FileN")) or 1) + salle.bots, 1, MAX_JOUEURS)
		if etat:GetAttribute("Mode") ~= "salle" then -- (une seule fois : le texte est ensuite traduit)
			etat:SetAttribute("Mode", "salle")
			etat.Text = "PARTIE TROUVÉE !"
			points.Text = ""
		end
		etat.TextColor3 = VERT
		bordRadar.Color = VERT
		for i, p in ipairs(pastilles) do
			p.BackgroundColor3 = if i <= nSalle then VERT else Color3.fromRGB(40, 44, 58)
		end
		compte.Text = (if nSalle > 1 then "%d joueurs · départ dans %d s" else "%d joueur · départ dans %d s"):format(nSalle, reste)
			.. (if salle.bots > 0 then ("  (+%d bot de test 🤖)"):format(salle.bots) else "")
		local s = math.floor(t)
		chrono.Text = ("⏱ %d:%02d"):format(s // 60, s % 60)
		astuce.Text = ASTUCES[math.floor(t / 5) % #ASTUCES + 1]
		return
	end
	if etat:GetAttribute("Mode") == "salle" then
		etat:SetAttribute("Mode", nil)
		etat.Text = "RECHERCHE DE JOUEURS"
	end
	etat.TextColor3 = Color3.new(1, 1, 1)
	bordRadar.Color = BLEU
	points.Text = string.rep(".", math.floor(t * 2) % 4)
	local n = math.clamp(tonumber(joueur:GetAttribute("FileN")) or 1, 1, MAX_JOUEURS)
	local min = tonumber(joueur:GetAttribute("FileMin")) or 2
	for i, p in ipairs(pastilles) do
		local plein = i <= n
		p.BackgroundColor3 = if plein then (if i % 2 == 1 then BLEU else ROUGE) else Color3.fromRGB(40, 44, 58)
	end
	compte.Text = if n >= min then ("%d / %d joueurs · la partie va commencer !"):format(n, MAX_JOUEURS)
		else ("%d / %d joueurs · il en faut au moins %d"):format(n, MAX_JOUEURS, min)
	local s = math.floor(t)
	chrono.Text = ("⏱ %d:%02d"):format(s // 60, s % 60)
	astuce.Text = ASTUCES[math.floor(t / 5) % #ASTUCES + 1]
end)

-- Place « tout en un » : la manche se prépare sur ce serveur (salle d'attente → tirage)
do
	local Partie = remotes:WaitForChild("Partie", 10) :: RemoteEvent?
	if Partie then
		Partie.OnClientEvent:Connect(function(info)
			if type(info) ~= "table" or info.type ~= "etat" then
				return
			end
			if info.etat == "intermission" and ouvert and not phaseTrouvee then
				salle = { temps = tonumber(info.temps) or 0, recu = os.clock(), bots = tonumber(info.bots) or 0 }
				if (tonumber(info.temps) or 0) <= 1 then
					-- dernière seconde : flash « PARTIE TROUVÉE » + fondu au noir jusqu'au tirage
					local n = math.clamp((tonumber(joueur:GetAttribute("FileN")) or 1) + salle.bots, 2, MAX_JOUEURS)
					joueur:SetAttribute("PartieTrouvee", n)
				end
			elseif info.etat == "attente" then
				salle = nil -- (départ annulé : on recherche à nouveau)
			end
		end)
	end
end

-- Taille selon l'écran
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if ouvert and not phaseTrouvee then
		echelleBloc.Scale = Ecran.Facteur()
	end
end)
majOuverture()
