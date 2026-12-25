--[[
	Podium (LocalScript, dans StarterPlayerScripts)

	🏆 LA CINÉMATIQUE DE FIN des modes en ligne (le studio est construit par PodiumServer) :
	  fin de la partie → (2-3 s) → PODIUM ≈ 11 s → 📊 STATS de la partie → MENU
	  • la caméra : plan large → tour du podium → gros plan sur le vainqueur → recul + fondu
	  • les pilotes lèvent leur coupe, les autres dansent (chrono) ou baissent la tête (équipe)
	  • confettis, feux d'artifice, drapeaux qui ondulent
	Pendant la cinématique, le reste de l'écran (HUD, boutons) est caché, et le menu attend.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 60)
local Podium = remotes and remotes:WaitForChild("Podium", 60) :: RemoteEvent?
if not Podium then
	return
end

local OR = Color3.fromRGB(255, 205, 70)

-- L'écran de la cinématique : titre, sous-titre, fondu au noir, puis les STATS
local gui = Instance.new("ScreenGui")
gui.Name = "PodiumHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 80
gui.Enabled = false
gui.Parent = joueur:WaitForChild("PlayerGui")

local function etiquette(parent: Instance, taille: UDim2, position: UDim2, couleur: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = taille
	t.Position = position
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = ""
	t.Parent = parent
	return t
end
-- (bandeau sombre derrière le titre : sinon il se perdait sur le décor sombre du studio)
local bandeau = Instance.new("Frame")
bandeau.Size = UDim2.new(1, 0, 0.16, 0)
bandeau.Position = UDim2.new(0, 0, 0.02, 0)
bandeau.BackgroundColor3 = Color3.new(0, 0, 0)
bandeau.BackgroundTransparency = 1
bandeau.BorderSizePixel = 0
bandeau.Parent = gui
local degradeBandeau = Instance.new("UIGradient")
degradeBandeau.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1),
})
degradeBandeau.Parent = bandeau
local titre = etiquette(gui, UDim2.new(0.8, 0, 0.075, 0), UDim2.new(0.1, 0, 0.035, 0), Color3.fromRGB(255, 220, 90))
local sous = etiquette(gui, UDim2.new(0.8, 0, 0.042, 0), UDim2.new(0.1, 0, 0.115, 0), Color3.new(1, 1, 1))
for _, t in ipairs({ titre, sous }) do
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.new(0, 0, 0)
	trait.Parent = t
end
local noir = Instance.new("Frame")
noir.Size = UDim2.fromScale(1, 1)
noir.BackgroundColor3 = Color3.new(0, 0, 0)
noir.BackgroundTransparency = 1
noir.BorderSizePixel = 0
noir.ZIndex = 5
noir.Parent = gui

-- 📊 LES STATS DE LA PARTIE (après le podium)
local stats = Instance.new("Frame")
stats.AnchorPoint = Vector2.new(0.5, 0.5)
stats.Position = UDim2.fromScale(0.5, 0.5)
stats.Size = UDim2.fromOffset(520, 440)
stats.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
stats.Visible = false
stats.ZIndex = 10
stats.Parent = gui
Instance.new("UICorner", stats).CornerRadius = UDim.new(0, 18)
do
	local bord = Instance.new("UIStroke")
	bord.Color = OR
	bord.Thickness = 2
	bord.Parent = stats
end
local echelleStats = Instance.new("UIScale")
echelleStats.Parent = stats
local titreStats = etiquette(stats, UDim2.new(1, -40, 0, 40), UDim2.fromOffset(20, 16), OR)
titreStats.ZIndex = 11
local listeStats = Instance.new("Frame")
listeStats.BackgroundTransparency = 1
listeStats.Position = UDim2.fromOffset(20, 66)
listeStats.Size = UDim2.new(1, -40, 1, -146)
listeStats.ZIndex = 11
listeStats.Parent = stats
do
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = listeStats
end
local piedStats = etiquette(stats, UDim2.new(1, -40, 0, 20), UDim2.new(0, 20, 1, -78), Color3.fromRGB(180, 180, 195))
piedStats.ZIndex = 11
local boutonMenu = Instance.new("TextButton")
boutonMenu.AnchorPoint = Vector2.new(0.5, 1)
boutonMenu.Position = UDim2.new(0.5, 0, 1, -14)
boutonMenu.Size = UDim2.fromOffset(220, 48)
boutonMenu.BackgroundColor3 = Color3.fromRGB(110, 60, 220)
boutonMenu.TextColor3 = Color3.new(1, 1, 1)
boutonMenu.Font = Enum.Font.FredokaOne
boutonMenu.TextScaled = true
boutonMenu.Text = "☰ MENU"
boutonMenu.ZIndex = 11
boutonMenu.Parent = stats
Instance.new("UICorner", boutonMenu).CornerRadius = UDim.new(0, 12)
do
	local m = Instance.new("UIPadding")
	m.PaddingTop = UDim.new(0, 8)
	m.PaddingBottom = UDim.new(0, 8)
	m.Parent = boutonMenu
end

local ease = function(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

---------------------------------------------------------------------
-- Les poses des pilotes (on tourne leurs articulations, de notre côté seulement)
---------------------------------------------------------------------
type Pilote = { modele: Model, pose: string, debut: number, joints: { [string]: Motor6D }, c0: { [string]: CFrame }, ph: number }
local function preparerPilote(m: Model): Pilote
	local joints, c0 = {}, {}
	for nom, partie in pairs({ RightShoulder = "RightUpperArm", LeftShoulder = "LeftUpperArm", Neck = "Head", Root = "LowerTorso" }) do
		local p = m:FindFirstChild(partie)
		local j = p and p:FindFirstChild(nom)
		if j and j:IsA("Motor6D") then
			joints[nom] = j
			c0[nom] = j.C0
		end
	end
	local pivot = m:GetPivot().Position
	return {
		modele = m, pose = m:GetAttribute("Pose") or "danse", debut = tonumber(m:GetAttribute("Debut")) or 0,
		joints = joints, c0 = c0, ph = pivot.X,
	}
end
local function poser(p: Pilote, t: number)
	local j, c0 = p.joints, p.c0
	local function regler(nom: string, cf: CFrame)
		if j[nom] and c0[nom] then
			j[nom].C0 = c0[nom] * cf
		end
	end
	if p.pose == "coupe" then
		-- le bras droit lève la coupe au-dessus de la tête, le gauche se lève de joie
		local u = ease((t - p.debut) / 0.8)
		local pompe = if u >= 1 then math.sin((t - p.debut) * 5) * 0.12 else 0
		regler("RightShoulder", CFrame.Angles(0, 0, u * 2.9 + pompe))
		regler("LeftShoulder", CFrame.Angles(0, 0, -u * 2.35 - pompe * 0.6))
		regler("Neck", CFrame.Angles(0.15 * u, 0, 0))
		local saut = if u >= 1 then math.max(0, math.sin((t - p.debut) * 5)) * 0.22 else 0
		regler("Root", CFrame.new(0, saut, 0))
	elseif p.pose == "danse" then
		-- petite danse simple : on sautille, les bras montent l'un après l'autre
		local k = t * 4.2 + p.ph
		regler("Root", CFrame.new(0, math.abs(math.sin(k)) * 0.3, 0) * CFrame.Angles(0, 0, math.sin(k) * 0.08))
		regler("LeftShoulder", CFrame.Angles(0, 0, -(0.4 + math.max(0, math.sin(k)) * 2.3)))
		regler("RightShoulder", CFrame.Angles(0, 0, 0.4 + math.max(0, -math.sin(k)) * 2.3))
		regler("Neck", CFrame.Angles(0, 0, math.sin(k) * 0.15))
	else
		-- les perdants : tête basse, ils regardent un peu autour d'eux
		regler("Neck", CFrame.Angles(-0.35 + math.sin(t * 0.8 + p.ph) * 0.05, math.sin(t * 0.5 + p.ph) * 0.18, 0))
		regler("RightShoulder", CFrame.Angles(0, 0, -0.08))
		regler("LeftShoulder", CFrame.Angles(0, 0, 0.08))
	end
end

---------------------------------------------------------------------
-- Le reste de l'écran est caché pendant la cinématique (puis remis)
---------------------------------------------------------------------
local caches: { ScreenGui } = {}
local function cacherEcran(cacher: boolean)
	-- (le joystick et les boutons tactiles de Roblox restaient par-dessus le podium)
	pcall(function()
		game:GetService("GuiService").TouchControlsEnabled = not cacher
	end)
	if cacher then
		caches = {}
		for _, g in ipairs(joueur.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
				g.Enabled = false
				table.insert(caches, g)
			end
		end
	else
		for _, g in ipairs(caches) do
			if g.Parent then
				g.Enabled = true
			end
		end
		caches = {}
	end
end

local enCours = false
local function retourMenu()
	stats.Visible = false
	gui.Enabled = false
	cacherEcran(false)
	joueur:SetAttribute("EnCeremonie", nil)
	joueur:SetAttribute("CacherBoutons", nil) -- (posé à la fin de la manche, pendant la carte des résultats)
	enCours = false
	joueur:SetAttribute("RetourMenu", "direct") -- (le menu s'ouvre tout de suite)
	camera.CameraType = Enum.CameraType.Scriptable -- (le menu reprend sa caméra)
end

local function montrerStats(infos: any)
	for _, e in ipairs(listeStats:GetChildren()) do
		if e:IsA("TextLabel") then
			e:Destroy()
		end
	end
	local s = infos.stats or {}
	titreStats.Text = s.titre or "📊 RÉSULTATS"
	for i, ligne in ipairs(s.lignes or {}) do
		if i > 10 then
			break
		end
		local moi = ligne.id == joueur.UserId
		local t = etiquette(listeStats, UDim2.new(1, 0, 0, 28), UDim2.new(), if moi then OR else Color3.new(1, 1, 1))
		t.LayoutOrder = i
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.Text = (if moi then "▶ " else "") .. tostring(ligne.texte or "")
		t:SetAttribute("SansTraduction", true)
		t.ZIndex = 11
	end
	piedStats.Text = s.pied or ""
	stats.Visible = true
	local vue = camera.ViewportSize
	local base = math.clamp(math.min((vue.X - 30) / 520, (vue.Y - 30) / 440), 0.5, 1.2)
	echelleStats.Scale = base * 0.8
	TweenService:Create(echelleStats, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	-- MENU au clic, ou tout seul après 8 s
	local fini = false
	local connexion: RBXScriptConnection? = nil
	local function finir()
		if fini then
			return
		end
		fini = true
		if connexion then
			connexion:Disconnect()
		end
		retourMenu()
	end
	connexion = boutonMenu.Activated:Connect(finir)
	task.delay(8, finir)
end

---------------------------------------------------------------------
-- LA CINÉMATIQUE
---------------------------------------------------------------------
Podium.OnClientEvent:Connect(function(infos: any)
	if type(infos) ~= "table" then
		return
	end
	if infos.type == "annule" then
		if enCours then
			RunService:UnbindFromRenderStep("PodiumCamera")
			retourMenu()
		end
		return
	end
	local scene = infos.scene :: Model?
	if enCours or not scene or typeof(infos.centre) ~= "Vector3" then
		return
	end
	enCours = true
	-- (une carte « PLUS DE VIES ! » encore affichée ne doit pas passer sur le podium)
	local hudPartie = joueur.PlayerGui:FindFirstChild("PartieHUD")
	local carteCentre = hudPartie and hudPartie:FindFirstChild("CarteCentre")
	if carteCentre and carteCentre:IsA("GuiObject") then
		carteCentre.Visible = false
	end
	joueur:SetAttribute("EnCeremonie", true) -- (le menu et les autres caméras attendent)
	joueur:SetAttribute("FermerMenu", true)
	cacherEcran(true)
	gui.Enabled = true
	stats.Visible = false
	noir.BackgroundTransparency = 0
	titre.Text = infos.titre or "🏆 PODIUM"
	sous.Text = infos.sous or ""
	titre.TextTransparency, sous.TextTransparency = 1, 1

	local O: Vector3 = infos.centre
	local cible: Vector3 = if typeof(infos.cible) == "Vector3" then infos.cible else O + Vector3.new(0, 9, -6)
	local duree = tonumber(infos.duree) or 11.5
	-- (on attend que le studio soit arrivé chez nous)
	local attente = os.clock()
	while #scene:GetChildren() < 3 and os.clock() - attente < 3 do
		task.wait(0.1)
	end
	local pilotes: { Pilote } = {}
	local drapeaux: { { part: BasePart, cf: CFrame } } = {}
	local confettis: { ParticleEmitter } = {}
	local feux: { ParticleEmitter } = {}
	for _, x in ipairs(scene:GetDescendants()) do
		if x:IsA("Model") and x.Name == "Pilote" then
			table.insert(pilotes, preparerPilote(x))
		elseif x:IsA("BasePart") and x:GetAttribute("Flotte") then
			table.insert(drapeaux, { part = x, cf = x.CFrame })
		elseif x:IsA("ParticleEmitter") and x.Name == "Confettis" then
			table.insert(confettis, x)
		elseif x:IsA("ParticleEmitter") and x.Name == "Feu" then
			table.insert(feux, x)
		end
	end
	local tirs = { { 2.4, 1 }, { 3.1, 2 }, { 4.2, 3 }, { 5.6, 1 }, { 6.4, 2 }, { 7.6, 3 } }
	local prochainTir = 1
	local t0 = os.clock()
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:UnbindFromRenderStep("PodiumCamera")
	RunService:BindToRenderStep("PodiumCamera", Enum.RenderPriority.Last.Value, function()
		local t = os.clock() - t0
		camera.CameraType = Enum.CameraType.Scriptable
		-- CAMÉRA : plan large qui avance → tour du podium → gros plan sur le vainqueur → recul
		local p: Vector3, v: Vector3
		if t < 2.5 then
			local u = ease(t / 2.5)
			p = O + Vector3.new(0, 3 + u * 4, 36 - u * 10)
			v = O + Vector3.new(0, 4 + u * 1.5, -6)
		elseif t < 6 then
			local u = ease((t - 2.5) / 3.5)
			local a = -0.55 + u * 1.1
			p = O + Vector3.new(math.sin(a) * 22, 7 + math.sin(u * math.pi) * 1.5, -6 + math.cos(a) * 22)
			v = O + Vector3.new(0, 5, -6)
		elseif t < 8.6 then
			local u = ease((t - 6) / 2.6)
			local a = 0.55 - u * 0.55
			local d = 22 - u * 13
			local cx = (cible.X - O.X) * u
			p = O + Vector3.new(math.sin(a) * d + cx, 7 + u * 1.5, -6 + math.cos(a) * d)
			v = (O + Vector3.new(0, 5, -6)):Lerp(cible + Vector3.new(0, 0.5, 0), u)
		else
			local u = ease((t - 8.6) / 1.9)
			local cx = (cible.X - O.X) * (1 - u)
			p = O + Vector3.new(cx, 8.5 + u * 2.5, 3 + u * 20)
			v = O + Vector3.new(cx, (cible.Y - O.Y) - u * 2.5, -6)
		end
		camera.CFrame = CFrame.lookAt(p, v)
		camera.FieldOfView = 50
		-- les pilotes, les drapeaux, les confettis, les feux d'artifice
		for _, pl in ipairs(pilotes) do
			if pl.modele.Parent then
				poser(pl, t)
			end
		end
		for _, d in ipairs(drapeaux) do
			if d.part.Parent then
				d.part.CFrame = d.cf * CFrame.Angles(math.sin(t * 2.1 + d.cf.X) * 0.03, math.sin(t * 1.6 + d.cf.X) * 0.12, 0)
			end
		end
		for _, e in ipairs(confettis) do
			e.Enabled = t > 2.2 and t < duree - 1
		end
		while tirs[prochainTir] and t >= tirs[prochainTir][1] do
			local f = feux[tirs[prochainTir][2]]
			if f and f.Parent then
				f:Emit(70)
			end
			prochainTir += 1
		end
		-- TEXTES et fondus
		noir.BackgroundTransparency = math.clamp(ease(t / 0.5) - ease((t - (duree - 1.2)) / 0.6), 0, 1)
		local a = ease((t - 0.6) / 0.6) * (1 - ease((t - 5.6) / 0.5))
		titre.TextTransparency = 1 - a
		bandeau.BackgroundTransparency = 1 - a * 0.5
		sous.TextTransparency = 1 - ease((t - 1.2) / 0.6) * (1 - ease((t - 5.6) / 0.5))
		if t >= duree then
			RunService:UnbindFromRenderStep("PodiumCamera")
			camera.FieldOfView = 70
			titre.TextTransparency, sous.TextTransparency = 1, 1
			bandeau.BackgroundTransparency = 1
			noir.BackgroundTransparency = 0.15 -- (le studio disparaît derrière les stats)
			if infos.stats and infos.stats.lignes and #infos.stats.lignes > 0 then
				montrerStats(infos)
			else
				retourMenu()
			end
		end
	end)
end)
