--[[
	PodiumServer (Script, dans ServerScriptService)

	🏆 LA CINÉMATIQUE DE FIN des modes EN LIGNE (≈ 11 s, puis directement le menu) :
	  • CHRONO à plusieurs : un PODIUM 1-2-3 (or / argent / bronze), chacun lève sa coupe ;
	    le drapeau de son pays flotte derrière lui ; le 4e, le 5e et le 6e dansent autour.
	  • POLICE contre FUGITIFS : toute l'ÉQUIPE GAGNANTE sur une grande plaque dorée, une coupe
	    chacun ; les perdants en bas, tête basse, qui regardent.
	Le studio est construit loin de la carte (invisible depuis le mall), avec les VRAIS avatars
	des joueurs (copie de leur personnage), puis détruit à la fin.
	La caméra, les animations, les confettis et le retour au menu : script « Podium » (joueur).

	Les autres scripts lancent la cérémonie avec : ServerStorage.LancerPodium:Fire(infos)
	  infos = {
	    type = "chrono" | "equipe",
	    titre = "🏆 PODIUM · CHRONO", sous = "…",
	    gagnants = { { joueur = Player?, nom = "…", ligne2 = "⏱ 1:12.48", couleur = Color3? }, … }, -- dans l'ordre
	    perdants = { …pareil… },
	    banniere = "🏃 LES FUGITIFS GAGNENT !" (équipe), ecran = "🏁 CHRONO",
	    spectateurs = { Player }, -- ceux qui voient la cinématique
	  }
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local LocalizationService = game:GetService("LocalizationService")

local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 60) or ReplicatedStorage
local Podium = Instance.new("RemoteEvent")
Podium.Name = "Podium"
Podium.Parent = remotes

local LancerPodium = Instance.new("BindableEvent")
LancerPodium.Name = "LancerPodium"
LancerPodium.Parent = ServerStorage

local ORIGINE = Vector3.new(4000, 600, 4000) -- (très loin de la carte)
local DUREE = 11.5
local OR = Color3.fromRGB(255, 194, 58)
local ARGENT = Color3.fromRGB(223, 230, 239)
local BRONZE = Color3.fromRGB(208, 134, 74)
local VIOLET = Color3.fromRGB(176, 112, 255)
local SOMBRE = Color3.fromRGB(29, 27, 34)

-- Le drapeau d'un pays en emoji (« FR » → 🇫🇷)
local function drapeau(code: string?): string
	if type(code) ~= "string" or #code ~= 2 then
		return "🏁"
	end
	local a, b = string.upper(code):byte(1, 2)
	if not a or not b or a < 65 or a > 90 or b < 65 or b > 90 then
		return "🏁"
	end
	return utf8.char(0x1F1E6 + a - 65, 0x1F1E6 + b - 65)
end
local paysCache: { [number]: string } = {}
local function paysDe(joueur: Player?): string?
	if not joueur then
		return nil
	end
	if paysCache[joueur.UserId] then
		return paysCache[joueur.UserId]
	end
	local ok, pays = pcall(function()
		return LocalizationService:GetCountryRegionForPlayerAsync(joueur)
	end)
	if ok and type(pays) == "string" then
		paysCache[joueur.UserId] = pays
		return pays
	end
	return nil
end
Players.PlayerAdded:Connect(function(j)
	task.delay(5, paysDe, j) -- (demandé à l'avance : la cinématique n'attend pas)
end)

---------------------------------------------------------------------
-- Petits outils de construction
---------------------------------------------------------------------
local function bloc(parent: Instance, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function ecran(p: BasePart, face: Enum.NormalId, texte: string, couleur: Color3, fond: Color3?, luminosite: number?): TextLabel
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.Brightness = luminosite or 1.6
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = if fond then 0 else 1
	t.BackgroundColor3 = fond or Color3.new()
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = texte
	-- (traduit par le script Traduction : bannières « LA POLICE GAGNE ! », etc.)
	t.Parent = sg
	local trait = Instance.new("UIStroke")
	trait.Thickness = 3
	trait.Color = Color3.fromRGB(60, 30, 0)
	trait.Parent = t
	return t
end
local function lumiere(parent: BasePart, classe: string, props: { [string]: any })
	local l = Instance.new(classe)
	for k, v in pairs(props) do
		(l :: any)[k] = v
	end
	l.Parent = parent
end

---------------------------------------------------------------------
-- Le décor du studio (mur LED, colonnes néon, projecteurs, écrans)
---------------------------------------------------------------------
local function decor(scene: Model, O: Vector3, texteEcran: string)
	local d = Instance.new("Folder")
	d.Name = "Decor"
	d.Parent = scene
	-- sol (marbre sombre brillant) avec lignes dorées
	local sol = bloc(d, "Sol", Vector3.new(110, 1, 90), CFrame.new(O + Vector3.new(0, -0.5, 10)), Color3.fromRGB(43, 38, 48), Enum.Material.Marble)
	sol.Reflectance = 0.12
	for i = -7, 7 do
		bloc(d, "Ligne", Vector3.new(0.12, 0.05, 90), CFrame.new(O + Vector3.new(i * 5, 0.01, 10)), Color3.fromRGB(138, 106, 42), Enum.Material.Metal)
	end
	-- murs et plafond (le studio est fermé : la lumière du jour n'entre pas)
	bloc(d, "MurFond", Vector3.new(110, 50, 1), CFrame.new(O + Vector3.new(0, 25, -19)), Color3.fromRGB(28, 24, 36))
	bloc(d, "MurGauche", Vector3.new(1, 50, 90), CFrame.new(O + Vector3.new(-55, 25, 10)), Color3.fromRGB(24, 20, 30))
	bloc(d, "MurDroit", Vector3.new(1, 50, 90), CFrame.new(O + Vector3.new(55, 25, 10)), Color3.fromRGB(24, 20, 30))
	bloc(d, "MurAvant", Vector3.new(110, 50, 1), CFrame.new(O + Vector3.new(0, 25, 55)), Color3.fromRGB(24, 20, 30))
	bloc(d, "Plafond", Vector3.new(110, 1, 90), CFrame.new(O + Vector3.new(0, 50, 10)), Color3.fromRGB(18, 16, 22))

	-- LE MUR LED : dégradé violet → or, encadré d'or, « GOLDEN MALL DRIFT » en haut
	local led = bloc(d, "MurLED", Vector3.new(44, 22, 0.4), CFrame.new(O + Vector3.new(0, 11, -18.3)), Color3.new(0, 0, 0))
	do
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Back -- (vers la caméra)
		sg.LightInfluence = 0
		sg.Brightness = 1.3
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 20
		sg.Parent = led
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.Parent = sg
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 12, 92)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(91, 31, 168)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 122, 16)),
		})
		g.Parent = f
		-- points lumineux de l'écran LED
		for i = 1, 70 do
			local p = Instance.new("Frame")
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = UDim2.fromScale(((i * 37) % 100) / 100, ((i * 53) % 100) / 100)
			p.Size = UDim2.fromOffset(6, 6)
			p.BackgroundColor3 = Color3.new(1, 1, 1)
			p.BackgroundTransparency = 0.55
			p.BorderSizePixel = 0
			p.Parent = f
			Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
		end
		local titre = Instance.new("TextLabel")
		titre.BackgroundTransparency = 1
		titre.Size = UDim2.fromScale(0.9, 0.16)
		titre.Position = UDim2.fromScale(0.05, 0.03)
		titre.Font = Enum.Font.FredokaOne
		titre.TextScaled = true
		titre.TextColor3 = OR
		titre.Text = "GOLDEN MALL DRIFT"
		titre:SetAttribute("SansTraduction", true)
		titre.Parent = f
		local trait = Instance.new("UIStroke")
		trait.Thickness = 4
		trait.Color = Color3.fromRGB(80, 45, 0)
		trait.Parent = titre
	end
	for _, c in ipairs({
		{ Vector3.new(45, 0.6, 0.6), Vector3.new(0, 22.3, -18) }, { Vector3.new(45, 0.6, 0.6), Vector3.new(0, -0.1, -18) },
		{ Vector3.new(0.6, 22.6, 0.6), Vector3.new(-22.3, 11, -18) }, { Vector3.new(0.6, 22.6, 0.6), Vector3.new(22.3, 11, -18) },
	}) do
		bloc(d, "CadreOr", c[1], CFrame.new(O + c[2]), OR, Enum.Material.Metal)
	end
	-- écrans de côté + colonnes avec néon violet
	for _, x in ipairs({ -32, 32 }) do
		local e = bloc(d, "EcranCote", Vector3.new(11, 7, 0.4), CFrame.new(O + Vector3.new(x, 10, -18.2)), Color3.fromRGB(20, 10, 40))
		ecran(e, Enum.NormalId.Back, texteEcran, Color3.new(1, 1, 1), Color3.fromRGB(91, 31, 168), 1.4)
	end
	for _, x in ipairs({ -26, -38, 26, 38 }) do
		bloc(d, "Colonne", Vector3.new(2.4, 50, 2.4), CFrame.new(O + Vector3.new(x, 25, -15)), Color3.fromRGB(47, 40, 56))
		bloc(d, "NeonColonne", Vector3.new(0.35, 48, 0.35), CFrame.new(O + Vector3.new(x + 1.3, 25, -13.7)), VIOLET, Enum.Material.Neon)
	end
	-- projecteurs (plafond) : 3 douches de lumière sur le podium
	for i, x in ipairs({ -7, 0, 7 }) do
		local proj = bloc(d, "Projecteur", Vector3.new(1.2, 1.2, 1.2), CFrame.new(O + Vector3.new(x, 30, 12)), Color3.fromRGB(20, 20, 22), Enum.Material.Metal)
		proj.CFrame = CFrame.lookAt(proj.Position, O + Vector3.new(x * 0.6, 2, -5))
		lumiere(proj, "SpotLight", { Face = Enum.NormalId.Front, Angle = 38, Range = 60, Brightness = if i == 2 then 9 else 6, Color = if i == 2 then Color3.fromRGB(255, 240, 200) else Color3.new(1, 1, 1), Shadows = true })
	end
	-- lumière douce d'ensemble + contre-jour chaud depuis le mur LED
	local ambiance = bloc(d, "Ambiance", Vector3.new(1, 1, 1), CFrame.new(O + Vector3.new(0, 18, 18)), Color3.new(), Enum.Material.SmoothPlastic)
	ambiance.Transparency = 1
	lumiere(ambiance, "PointLight", { Range = 60, Brightness = 1.4, Color = Color3.fromRGB(190, 170, 255) })
	local contre = bloc(d, "ContreJour", Vector3.new(1, 1, 1), CFrame.new(O + Vector3.new(0, 9, -15)), Color3.new(), Enum.Material.SmoothPlastic)
	contre.Transparency = 1
	lumiere(contre, "PointLight", { Range = 22, Brightness = 2.2, Color = Color3.fromRGB(255, 180, 90) })
	-- petits projecteurs au sol devant le podium (lumière vers le haut)
	for _, x in ipairs({ -8, -3, 3, 8 }) do
		local pr = bloc(d, "ProjoSol", Vector3.new(0.6, 1, 1), CFrame.new(O + Vector3.new(x, 0.3, -1)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(15, 15, 15), Enum.Material.Metal)
		pr.Shape = Enum.PartType.Cylinder
		lumiere(pr, "PointLight", { Range = 9, Brightness = 2.5, Color = Color3.fromRGB(255, 200, 96) })
	end
	-- confettis (lancés par le script du joueur) et feux d'artifice
	for i, x in ipairs({ -12, 0, 12 }) do
		local c = bloc(d, "Confettis" .. i, Vector3.new(14, 0.2, 8), CFrame.new(O + Vector3.new(x, 26, -4)), Color3.new(), Enum.Material.SmoothPlastic)
		c.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Name = "Confettis"
		e.Enabled = false
		e.Rate = 70
		e.Lifetime = NumberRange.new(5, 7)
		e.Speed = NumberRange.new(2, 5)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(25, 25)
		e.Acceleration = Vector3.new(0, -3, 0)
		e.Drag = 0.6
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-260, 260)
		e.Size = NumberSequence.new(0.28)
		e.LightEmission = 0.4
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, OR), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 79, 160)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 200, 255)), ColorSequenceKeypoint.new(0.75, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, VIOLET),
		})
		e.Parent = c
	end
	for i, pos in ipairs({ Vector3.new(-14, 21, -16), Vector3.new(14, 23, -16), Vector3.new(0, 25, -16) }) do
		local f = bloc(d, "Feu" .. i, Vector3.new(1, 1, 1), CFrame.new(O + pos), Color3.new(), Enum.Material.SmoothPlastic)
		f.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Name = "Feu"
		e.Enabled = false
		e.Lifetime = NumberRange.new(0.9, 1.4)
		e.Speed = NumberRange.new(12, 18)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 3
		e.Acceleration = Vector3.new(0, -4, 0)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(({ OR, Color3.fromRGB(255, 79, 160), Color3.fromRGB(80, 200, 255) })[i])
		e.Parent = f
	end
end

---------------------------------------------------------------------
-- La coupe (pied, tige, vasque, anses), soudée dans la main droite
---------------------------------------------------------------------
local function coupe(parent: Instance, couleur: Color3, echelle: number): Part
	local m = Instance.new("Model")
	m.Name = "Coupe"
	m.Parent = parent
	local function morceau(nom: string, taille: Vector3, y: number, forme: Enum.PartType?, x: number?, rot: CFrame?): Part
		local p = Instance.new("Part")
		p.Name = nom
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Shape = forme or Enum.PartType.Block
		p.Size = taille * echelle
		p.Color = if nom == "Socle" then Color3.fromRGB(26, 26, 31) else couleur
		p.Material = if nom == "Socle" then Enum.Material.SmoothPlastic else Enum.Material.Metal
		p.Reflectance = if nom == "Socle" then 0 else 0.25
		p.CFrame = CFrame.new((x or 0) * echelle, y * echelle, 0) * (rot or CFrame.new())
		p.Parent = m
		return p
	end
	local vertical = CFrame.Angles(0, 0, math.rad(90))
	local socle = morceau("Socle", Vector3.new(0.75, 0.28, 0.75), 0.14)
	morceau("Pied", Vector3.new(0.12, 0.55, 0.55), 0.33, Enum.PartType.Cylinder, nil, vertical)
	morceau("Tige", Vector3.new(0.5, 0.2, 0.2), 0.62, Enum.PartType.Cylinder, nil, vertical)
	morceau("Noeud", Vector3.new(0.3, 0.3, 0.3), 0.85, Enum.PartType.Ball)
	morceau("Fond", Vector3.new(0.85, 0.85, 0.85), 1.25, Enum.PartType.Ball)
	morceau("Vasque", Vector3.new(0.6, 0.9, 0.9), 1.45, Enum.PartType.Cylinder, nil, vertical)
	morceau("Bord", Vector3.new(0.08, 1.0, 1.0), 1.76, Enum.PartType.Cylinder, nil, vertical)
	morceau("AnseG", Vector3.new(0.12, 0.5, 0.12), 1.45, nil, -0.55, CFrame.Angles(0, 0, math.rad(-20)))
	morceau("AnseD", Vector3.new(0.12, 0.5, 0.12), 1.45, nil, 0.55, CFrame.Angles(0, 0, math.rad(20)))
	for _, p in ipairs(m:GetChildren()) do
		if p ~= socle and p:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0 = socle
			w.Part1 = p
			w.Parent = p
		end
	end
	return socle
end

---------------------------------------------------------------------
-- Les pilotes : copie du VRAI personnage (ou avatar du compte / avatar par défaut)
---------------------------------------------------------------------
local function avatar(scene: Instance, e: any, pied: Vector3, regard: Vector3, pose: string, debut: number, couleurCoupe: Color3?, nomComplet: string): Model?
	local m: Model? = nil
	local joueur: Player? = e.joueur
	if joueur and joueur.Parent and joueur.Character then
		local ch = joueur.Character
		local avant = ch.Archivable
		ch.Archivable = true
		local ok, copie = pcall(function()
			return ch:Clone()
		end)
		ch.Archivable = avant
		if ok and copie then
			m = copie
		end
	end
	-- (copie inutilisable : personnage pas encore réapparu, sans Humanoid ou sans HumanoidRootPart)
	if m and not (m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("HumanoidRootPart")) then
		m:Destroy()
		m = nil
	end
	if not m and joueur and joueur.UserId > 0 then
		local ok, copie = pcall(function()
			return Players:CreateHumanoidModelFromDescription(Players:GetHumanoidDescriptionFromUserId(joueur.UserId), Enum.HumanoidRigType.R15)
		end)
		if ok and copie then
			m = copie
		end
	end
	if not m then
		-- dernier recours (bots, joueurs de test de Studio) : un avatar par défaut, en couleur d'équipe
		local ok, copie = pcall(function()
			return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		end)
		if ok and copie then
			m = copie
			joueur = nil -- (pour appliquer la couleur d'équipe plus bas)
		end
	end
	if not m then
		warn("[Podium] Avatar impossible pour", e.nom)
		return nil
	end
	local modele = m :: Model
	modele.Name = "Pilote"
	-- (on enlève tout ce qui bouge tout seul : scripts, animations, outils, sons…)
	for _, x in ipairs(modele:GetDescendants()) do
		if x:IsA("BaseScript") or x:IsA("Tool") or x:IsA("Sound") or x:IsA("IKControl") or x:IsA("ForceField")
			or x:IsA("Animator") or x:IsA("BillboardGui") or x:IsA("ParticleEmitter") or x:IsA("Trail") then
			x:Destroy()
		elseif x:IsA("BasePart") then
			x.Anchored = false
			x.CanCollide = false
			x.CanQuery = false
			x.CanTouch = false
			x.Massless = true
		end
	end
	local h = modele:FindFirstChildOfClass("Humanoid")
	local racine = modele:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not h or not racine then
		modele:Destroy()
		return nil
	end
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.Sit = false
	h.PlatformStand = true
	h.BreakJointsOnDeath = false
	racine.Anchored = true
	-- (couleur d'équipe pour les avatars par défaut : bots)
	if e.couleur and not joueur then
		for _, nom in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm" }) do
			local p = modele:FindFirstChild(nom)
			if p and p:IsA("BasePart") then
				p.Color = e.couleur
			end
		end
	end
	-- debout, posé sur la marche, tourné vers la caméra
	local hauteur = h.HipHeight + racine.Size.Y / 2
	local pos = pied + Vector3.new(0, hauteur, 0)
	modele:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(regard.X, 0, regard.Z)))
	modele:SetAttribute("Pose", pose)
	modele:SetAttribute("Debut", debut)
	-- la COUPE dans la main droite
	local main = modele:FindFirstChild("RightHand") :: BasePart?
	if couleurCoupe and main then
		local socle = coupe(modele, couleurCoupe, if pose == "coupe" and e.premier then 1.15 else 1)
		local w = Instance.new("Weld")
		w.Part0 = main
		w.Part1 = socle
		w.C0 = CFrame.new(0, -main.Size.Y / 2 - 0.05, 0) * CFrame.Angles(math.pi, 0, 0)
		w.C1 = CFrame.new(0, -socle.Size.Y / 2, 0)
		w.Parent = socle
	end
	-- le pseudo (et le temps / « VICTOIRE ») au-dessus de la tête
	local tete = modele:FindFirstChild("Head") :: BasePart?
	if tete then
		local b = Instance.new("BillboardGui")
		b.Name = "NomPodium"
		b.Size = UDim2.new(6, 0, 1.6, 0)
		b.StudsOffset = Vector3.new(0, 2.6, 0)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.Parent = tete
		local fond = Instance.new("Frame")
		fond.Size = UDim2.fromScale(1, 1)
		fond.BackgroundColor3 = Color3.fromRGB(10, 10, 16)
		fond.BackgroundTransparency = 0.3
		fond.Parent = b
		Instance.new("UICorner", fond).CornerRadius = UDim.new(0.3, 0)
		local l1 = Instance.new("TextLabel")
		l1.BackgroundTransparency = 1
		l1.Size = UDim2.fromScale(1, if e.ligne2 then 0.58 else 1)
		l1.Font = Enum.Font.FredokaOne
		l1.TextScaled = true
		l1.TextColor3 = if pose == "triste" then Color3.fromRGB(160, 184, 255) elseif pose == "danse" then Color3.fromRGB(221, 221, 221) else Color3.new(1, 1, 1)
		l1.Text = nomComplet
		l1:SetAttribute("SansTraduction", true)
		l1.Parent = fond
		if e.ligne2 then
			local l2 = Instance.new("TextLabel")
			l2.BackgroundTransparency = 1
			l2.Position = UDim2.fromScale(0, 0.56)
			l2.Size = UDim2.fromScale(1, 0.4)
			l2.Font = Enum.Font.GothamBold
			l2.TextScaled = true
			l2.TextColor3 = if string.find(e.ligne2, "🏆", 1, true) or string.find(e.ligne2, "⏱", 1, true) then OR else Color3.fromRGB(200, 205, 215)
			l2.Text = e.ligne2
			l2.Parent = fond
		end
	end
	modele.Parent = scene
	return modele
end

-- Un drapeau (emoji du pays) sur un mât doré ; il ondule doucement (script du joueur)
local function drapeauSur(scene: Instance, O: Vector3, pays: string?, centre: Vector3, largeur: number)
	local hauteur = largeur * 0.66
	local tissu = bloc(scene, "Drapeau", Vector3.new(largeur, hauteur, 0.1), CFrame.new(O + centre), Color3.new(1, 1, 1))
	tissu.Transparency = 1
	tissu:SetAttribute("Flotte", true)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.LightInfluence = 0.3
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.Parent = tissu
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1.25, 1.6) -- (l'emoji est un peu plus petit que sa case : on l'agrandit)
	t.Position = UDim2.fromScale(-0.125, -0.3)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = drapeau(pays)
	t:SetAttribute("SansTraduction", true)
	t.Parent = sg
	bloc(scene, "Mat", Vector3.new(0.25, hauteur + 4, 0.25), CFrame.new(O + centre + Vector3.new(-largeur / 2 - 0.2, -2, 0)), OR, Enum.Material.Metal)
end

---------------------------------------------------------------------
-- LA CÉRÉMONIE
---------------------------------------------------------------------
local emplacement = 0
local function ceremonie(infos: any)
	emplacement = (emplacement % 4) + 1 -- (jusqu'à 4 cérémonies en même temps, côte à côte)
	local O = ORIGINE + Vector3.new(emplacement * 160, 0, 0)
	local scene = Instance.new("Model")
	scene.Name = "ScenePodium"
	pcall(function()
		scene.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- (toujours envoyé aux joueurs)
	end)
	decor(scene, O, infos.ecran or "🏆")
	local cible = O + Vector3.new(0, 9, -6)
	local gagnants = infos.gagnants or {}
	local perdants = infos.perdants or {}
	local face = Vector3.new(0, 0, 1) -- (tout le monde regarde vers la caméra)

	if infos.type == "chrono" then
		local marches = {
			{ x = 0, h = 3.6, c = OR, n = "1" }, { x = -6.5, h = 2.5, c = ARGENT, n = "2" }, { x = 6.5, h = 1.6, c = BRONZE, n = "3" },
		}
		for i, mk in ipairs(marches) do
			if gagnants[i] then
				local corps = bloc(scene, "Marche" .. i, Vector3.new(6, mk.h, 5), CFrame.new(O + Vector3.new(mk.x, mk.h / 2, -6)), SOMBRE, Enum.Material.SmoothPlastic)
				corps.Reflectance = 0.08
				bloc(scene, "Dessus" .. i, Vector3.new(6.1, 0.2, 5.1), CFrame.new(O + Vector3.new(mk.x, mk.h + 0.1, -6)), mk.c, Enum.Material.Metal)
				bloc(scene, "Liseré" .. i, Vector3.new(6.1, 0.15, 0.1), CFrame.new(O + Vector3.new(mk.x, mk.h - 0.35, -3.48)), mk.c, Enum.Material.Neon)
				ecran(corps, Enum.NormalId.Back, mk.n, mk.c, nil, 1.3)
				local e = gagnants[i]
				e.premier = i == 1
				local debut = ({ 2.4, 1.7, 1.1 })[i]
				local m = avatar(scene, e, O + Vector3.new(mk.x, mk.h + 0.2, -6), face, "coupe", debut, mk.c, e.nom)
				if i == 1 and m and m:FindFirstChild("Head") then
					cible = (m:FindFirstChild("Head") :: BasePart).Position
				end
				-- son drapeau derrière lui
				local largeur = if i == 1 then 9 else 6.5
				drapeauSur(scene, O, paysDe(e.joueur) or e.pays, Vector3.new(mk.x * 1.4, if i == 1 then 13.5 else 11, -16.8), largeur)
			end
		end
		-- 4e, 5e, 6e : autour du podium, face à la caméra, ils dansent
		local places = { Vector3.new(-11, 0, -2), Vector3.new(11, 0, -2), Vector3.new(-14.5, 0, -5) }
		for i, e in ipairs(perdants) do
			if i > #places then
				break
			end
			local p = places[i]
			local regard = Vector3.new(if p.X < 0 then 0.35 else -0.35, 0, 1)
			avatar(scene, e, O + p, regard, "danse", 0, nil, ("%d. %s"):format(i + 3, e.nom))
		end
	else
		-- ÉQUIPE : une grande plaque dorée en hauteur, toute l'équipe gagnante dessus
		local n = math.min(#gagnants, 6)
		local largeur = math.max(16, n * 4.2 + 3)
		local plaque = bloc(scene, "Plaque", Vector3.new(largeur, 3, 6), CFrame.new(O + Vector3.new(0, 1.5, -6)), SOMBRE)
		plaque.Reflectance = 0.08
		bloc(scene, "DessusPlaque", Vector3.new(largeur + 0.2, 0.22, 6.2), CFrame.new(O + Vector3.new(0, 3.1, -6)), OR, Enum.Material.Metal)
		bloc(scene, "LiseréPlaque", Vector3.new(largeur + 0.2, 0.15, 0.1), CFrame.new(O + Vector3.new(0, 2.7, -2.95)), OR, Enum.Material.Neon)
		local ban = bloc(scene, "Banniere", Vector3.new(largeur * 0.8, 1.8, 0.1), CFrame.new(O + Vector3.new(0, 1.3, -2.9)), SOMBRE)
		ban.Transparency = 1
		ecran(ban, Enum.NormalId.Back, infos.banniere or "🏆 VICTOIRE !", Color3.new(1, 1, 1), nil, 1.5)
		-- marches de chaque côté
		for _, sx in ipairs({ -1, 1 }) do
			for k = 1, 3 do
				bloc(scene, "Escalier", Vector3.new(1.6, k * 0.9, 6), CFrame.new(O + Vector3.new(sx * (largeur / 2 + (4 - k) * 1.6 - 0.8), k * 0.45, -6)), Color3.fromRGB(36, 33, 43))
			end
		end
		for i = 1, n do
			local e = gagnants[i]
			local x = (i - (n + 1) / 2) * 4.2
			local m = avatar(scene, e, O + Vector3.new(x, 3.25, -6), face, "coupe", 1.2 + (i - 1) * 0.35, OR, e.nom)
			if m and m:FindFirstChild("Head") and (i == math.ceil(n / 2)) then
				cible = (m:FindFirstChild("Head") :: BasePart).Position
			end
			drapeauSur(scene, O, paysDe(e.joueur) or e.pays, Vector3.new(x * 1.15, 14 + (if i % 2 == 0 then 1 else 0), -16.8), 5.5)
		end
		-- les PERDANTS en bas, sur les côtés, tête basse
		local places = {
			-- (devant les bouts de la plaque, PAS au bord : sur iPad le perdant était coupé à gauche ;
			--  la bannière du milieu fait 80 % de la plaque, ils restent juste à côté)
			Vector3.new(-largeur / 2 + 1, 0, 1.5), Vector3.new(largeur / 2 - 1, 0, 1.5), Vector3.new(-largeur / 2 + 3, 0, 4.5),
			Vector3.new(largeur / 2 - 3, 0, 4.5), Vector3.new(-largeur / 2 - 1.5, 0, 3), Vector3.new(largeur / 2 + 1.5, 0, 3),
		}
		for i, e in ipairs(perdants) do
			if i > #places then
				break
			end
			local p = places[i]
			-- (ils regardent l'équipe gagnante, un peu tournés vers la caméra)
			local versPlaque = (Vector3.new(0, 0, -6) - p)
			local regard = (Vector3.new(versPlaque.X, 0, versPlaque.Z).Unit + Vector3.new(0, 0, 0.9))
			avatar(scene, e, O + p, regard, "triste", 0, nil, e.nom)
		end
	end
	scene.Parent = workspace

	-- Les joueurs concernés voient la cinématique
	local paquet = {
		type = infos.type, scene = scene, centre = O, cible = cible, duree = DUREE,
		titre = infos.titre, sous = infos.sous, stats = infos.stats,
	}
	for _, j in ipairs(infos.spectateurs or {}) do
		if j.Parent then
			Podium:FireClient(j, paquet)
		end
	end
	task.delay(DUREE + 4, function()
		scene:Destroy()
	end)
end

LancerPodium.Event:Connect(function(infos)
	task.spawn(function()
		local ok, err = pcall(ceremonie, infos)
		if not ok then
			warn("[Podium] cinématique impossible :", err)
			-- (le joueur ne reste jamais bloqué : on lui renvoie une fin vide → menu)
			for _, j in ipairs(infos.spectateurs or {}) do
				if j.Parent then
					Podium:FireClient(j, { type = "annule" })
				end
			end
		end
	end)
end)
