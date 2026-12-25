--[[
	ModePhoto  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : ModePhoto

	🎬 MODE TOURNAGE (touche P) : pour filmer des vidéos TikTok « comme les pros »
	  • TOUTE l'interface disparaît (boutons, textes, scores, bulles d'eau, menus Roblox)
	  • on continue à CONDUIRE normalement (Z Q S D / flèches, drift…)
	  • C : plan suivant →  POURSUITE · RAS DU SOL · CÔTÉ · FACE · DRONE · FIXE · ORBITE
	      (caméras de cinéma fluides qui suivent ton kart)
	  • X : en plan FIXE, replace la caméra là où elle est (le kart passe devant)
	  • B : effets cinéma (flou d'arrière-plan, halo des néons, couleurs) oui / non
	  • ORBITE : clic droit maintenu pour tourner, molette pour zoomer, T / G hauteur, O auto
	  • P : on revient au jeu
	Le nom du plan s'affiche 1 seconde puis disparaît (rien ne reste à l'écran).
	Les effets ne sont visibles QUE pour toi (rien ne change pour les autres joueurs).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local K = Enum.KeyCode
local HAUT = Vector3.new(0, 1, 0)

local actif = false
local etatsInterfaces: { [ScreenGui]: boolean } = {}
local etatsCore: { [Enum.CoreGuiType]: boolean } = {}
local typeCameraAvant = Enum.CameraType.Custom
local champAvant = 70

-- Plans de caméra
local PLANS = { "POURSUITE", "RAS DU SOL", "CÔTÉ", "FACE", "DRONE", "FIXE", "ORBITE" }
local plan = 1
local effetsOn = true

-- État lissé de la caméra
local dirLisse = Vector3.new(0, 0, -1)
local posCam: Vector3? = nil
local regardCam: Vector3? = nil
local roulis = 0
local pointFixe: Vector3? = nil
local angleH, angleV, distanceOrbite = 0, math.rad(18), 16
local autoRotation = false

-- Le nom du plan (s'efface tout seul : l'image filmée reste propre)
local aide = Instance.new("ScreenGui")
aide.Name = "AideModePhoto"
aide.ResetOnSpawn = false
aide.DisplayOrder = 200
aide.IgnoreGuiInset = true
aide.Enabled = false
aide.Parent = joueur:WaitForChild("PlayerGui")
local texteAide = Instance.new("TextLabel")
texteAide.AnchorPoint = Vector2.new(0.5, 1)
texteAide.Size = UDim2.new(0.9, 0, 0, 30)
texteAide.Position = UDim2.new(0.5, 0, 1, -14)
texteAide.BackgroundTransparency = 1
texteAide.TextColor3 = Color3.new(1, 1, 1)
texteAide.Font = Enum.Font.FredokaOne
texteAide.TextScaled = true
texteAide.Text = ""
texteAide.Parent = aide
local contour = Instance.new("UIStroke")
contour.Thickness = 2
contour.Parent = texteAide

local AIDE_TOUCHES = "🎬 MODE TOURNAGE · C : plan suivant · B : effets · X : caméra fixe ici · P : quitter"
local tweenAide: Tween? = nil
local function montrer(texte: string, duree: number)
	if tweenAide then
		tweenAide:Cancel()
	end
	texteAide.Text = texte
	texteAide.TextTransparency = 0
	contour.Transparency = 0
	tweenAide = TweenService:Create(texteAide, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, duree), { TextTransparency = 1 })
	TweenService:Create(contour, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, duree), { Transparency = 1 }):Play()
	tweenAide:Play()
end

-- Effets cinéma (sur la caméra : visibles par toi seul)
local profondeur = Instance.new("DepthOfFieldEffect")
profondeur.Name = "TournageProfondeur"
profondeur.Enabled = false
profondeur.FarIntensity = 0.28
profondeur.NearIntensity = 0.35
profondeur.InFocusRadius = 10
profondeur.FocusDistance = 14
profondeur.Parent = camera
local halo = Instance.new("BloomEffect")
halo.Name = "TournageHalo"
halo.Enabled = false
halo.Intensity = 0.35
halo.Size = 22
halo.Threshold = 1.05
halo.Parent = camera
local couleurs = Instance.new("ColorCorrectionEffect")
couleurs.Name = "TournageCouleurs"
couleurs.Enabled = false
couleurs.Contrast = 0.08
couleurs.Saturation = 0.14
couleurs.Brightness = 0.01
couleurs.Parent = camera

local function majEffets()
	local on = actif and effetsOn
	profondeur.Enabled = on
	halo.Enabled = on
	couleurs.Enabled = on
end

-- Le kart du joueur (ou à défaut le personnage)
local function chassisJoueur(): BasePart?
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local siege = h and h.SeatPart
	local chassis = siege and siege.Parent and siege.Parent:FindFirstChild("Chassis")
	if chassis and chassis:IsA("BasePart") then
		return chassis
	end
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	if racine and racine:IsA("BasePart") then
		return racine
	end
	return nil
end

-- Un mur entre le kart et la caméra : on rapproche la caméra (jamais à travers les murs)
local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Exclude
local function sansMur(pivot: Vector3, voulu: Vector3, ch: BasePart): Vector3
	local modele = ch:FindFirstAncestorOfClass("Model")
	rayon.FilterDescendantsInstances = { modele or ch, joueur.Character :: any }
	local d = voulu - pivot
	if d.Magnitude < 0.5 then
		return voulu
	end
	local r = workspace:Raycast(pivot, d, rayon)
	if r and r.Instance.CanCollide then
		return r.Position + (pivot - voulu).Unit * 1.2
	end
	return voulu
end

-- On cache toute l'interface. Pendant le tournage, on RETIENT ce que le jeu demande
-- (menu qui s'ouvre, course qui se ferme…) pour tout remettre comme il faut en sortant.
local ecouteurs: { RBXScriptConnection } = {}
local notreEcriture = false
local function surveiller(g: Instance)
	if not g:IsA("ScreenGui") or g == aide or etatsInterfaces[g] ~= nil then
		return
	end
	etatsInterfaces[g] = g.Enabled
	if g.Enabled then
		notreEcriture = true
		g.Enabled = false
		notreEcriture = false
	end
	table.insert(ecouteurs, g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if notreEcriture or not actif then
			return
		end
		etatsInterfaces[g] = g.Enabled -- (ce que le jeu veut vraiment)
		if g.Enabled then
			notreEcriture = true
			g.Enabled = false
			notreEcriture = false
		end
	end))
end
local function cacherInterfaces()
	for _, g in ipairs(joueur.PlayerGui:GetChildren()) do
		surveiller(g)
	end
end

local function cadrer(dt: number)
	local ch = chassisJoueur()
	if not ch then
		return
	end
	cacherInterfaces()
	local p = ch.Position
	local lv = ch.CFrame.LookVector
	local avant = Vector3.new(lv.X, 0, lv.Z)
	if avant.Magnitude < 0.1 then
		avant = dirLisse
	end
	avant = avant.Unit
	local vel = Vector3.new(ch.AssemblyLinearVelocity.X, 0, ch.AssemblyLinearVelocity.Z)
	-- Direction suivie, très lissée (mouvements de caméra « de cinéma »)
	local cibleDir = avant
	if vel.Magnitude > 8 and vel:Dot(avant) > 0 then
		cibleDir = (avant * 0.6 + vel.Unit * 0.4).Unit
	end
	dirLisse = dirLisse:Lerp(cibleDir, 1 - math.exp(-2.6 * dt))
	if dirLisse.Magnitude < 0.1 then
		dirLisse = avant
	end
	dirLisse = Vector3.new(dirLisse.X, 0, dirLisse.Z).Unit
	local d = dirLisse
	local cote = d:Cross(HAUT).Unit
	local nom = PLANS[plan]

	local voulu: Vector3
	local regard: Vector3
	local champ = 62
	local suivi = 7 -- (plus petit = caméra plus « flottante »)
	local roulisVoulu = 0
	local glisse = vel:Dot(cote)

	if nom == "POURSUITE" then
		voulu = p - d * 13 + HAUT * 3.4
		regard = p + d * 10 + HAUT * 1.6
		champ = 60 + math.clamp(vel.Magnitude, 0, 80) * 0.12
		roulisVoulu = math.clamp(glisse * 0.004, -0.09, 0.09)
	elseif nom == "RAS DU SOL" then
		voulu = p - d * 7.5 + HAUT * 1.1 + cote * 1.2
		regard = p + d * 14 + HAUT * 1.4
		champ = 74 + math.clamp(vel.Magnitude, 0, 80) * 0.1
		suivi = 10
		roulisVoulu = math.clamp(glisse * 0.006, -0.14, 0.14)
	elseif nom == "CÔTÉ" then
		voulu = p + cote * 11 + HAUT * 2.2 - d * 1.5
		regard = p + d * 3 + HAUT * 1.2
		champ = 52
		suivi = 9
	elseif nom == "FACE" then
		voulu = p + d * 11 + HAUT * 2.4
		regard = p + HAUT * 1.6
		champ = 58
		suivi = 9
	elseif nom == "DRONE" then
		voulu = p - d * 20 + HAUT * 15
		regard = p + d * 8
		champ = 58
		suivi = 4
	elseif nom == "FIXE" then
		if not pointFixe then
			pointFixe = camera.CFrame.Position
		end
		voulu = pointFixe :: Vector3
		regard = p + HAUT * 1.4 + vel * 0.08
		-- Zoom automatique : le kart garde la même taille à l'image quand il s'éloigne
		local dist = (voulu - p).Magnitude
		champ = math.clamp(math.deg(2 * math.atan(9 / math.max(dist, 1))), 14, 70)
		suivi = 1000
	else -- ORBITE
		if autoRotation then
			angleH += dt * 0.35
		end
		if UserInputService:IsKeyDown(K.T) then
			angleV = math.min(angleV + dt * 0.8, math.rad(80))
		end
		if UserInputService:IsKeyDown(K.G) then
			angleV = math.max(angleV - dt * 0.8, math.rad(-5))
		end
		local dec = Vector3.new(math.sin(angleH) * math.cos(angleV), math.sin(angleV), math.cos(angleH) * math.cos(angleV)) * distanceOrbite
		voulu = p + HAUT * 1.5 + dec
		regard = p + HAUT * 1.5
		champ = 60
		suivi = 1000
	end

	if nom ~= "FIXE" then
		voulu = sansMur(p + HAUT * 2, voulu, ch)
	end
	local a = 1 - math.exp(-suivi * dt)
	posCam = if posCam then (posCam :: Vector3):Lerp(voulu, a) else voulu
	regardCam = if regardCam then (regardCam :: Vector3):Lerp(regard, 1 - math.exp(-math.max(suivi, 8) * dt)) else regard
	roulis += (roulisVoulu - roulis) * math.clamp(dt * 3, 0, 1)

	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView += (champ - camera.FieldOfView) * math.clamp(dt * 4, 0, 1)
	camera.CFrame = CFrame.lookAt(posCam :: Vector3, regardCam :: Vector3) * CFrame.Angles(0, 0, roulis)
	profondeur.FocusDistance = ((posCam :: Vector3) - p).Magnitude
end

local function changerPlan(nouveau: number)
	plan = ((nouveau - 1) % #PLANS) + 1
	posCam = nil -- (coupe franche vers le nouveau plan, comme au montage)
	regardCam = nil
	if PLANS[plan] == "FIXE" then
		pointFixe = camera.CFrame.Position
	end
	if PLANS[plan] == "ORBITE" then
		local look = camera.CFrame.LookVector
		angleH = math.atan2(-look.X, -look.Z)
	end
	montrer("🎬 " .. PLANS[plan], 0.8)
end

local function activer(oui: boolean)
	if oui == actif then
		return
	end
	actif = oui
	if oui then
		etatsInterfaces = {}
		cacherInterfaces()
		etatsCore = {}
		for _, t in ipairs({ Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health }) do
			local ok, v = pcall(function()
				return StarterGui:GetCoreGuiEnabled(t)
			end)
			etatsCore[t] = if ok then v else true
			pcall(function()
				StarterGui:SetCoreGuiEnabled(t, false)
			end)
		end
		aide.Enabled = true
		typeCameraAvant = camera.CameraType
		champAvant = camera.FieldOfView
		local look = camera.CFrame.LookVector
		dirLisse = Vector3.new(look.X, 0, look.Z)
		if dirLisse.Magnitude < 0.1 then
			dirLisse = Vector3.new(0, 0, -1)
		end
		dirLisse = dirLisse.Unit
		posCam, regardCam = nil, nil
		majEffets()
		montrer(AIDE_TOUCHES, 2.5)
		RunService:BindToRenderStep("ModePhoto", Enum.RenderPriority.Camera.Value + 20, cadrer)
	else
		RunService:UnbindFromRenderStep("ModePhoto")
		for _, c in ipairs(ecouteurs) do
			c:Disconnect()
		end
		ecouteurs = {}
		for g, etait in pairs(etatsInterfaces) do
			if g.Parent then
				g.Enabled = etait
			end
		end
		etatsInterfaces = {}
		for t, etait in pairs(etatsCore) do
			pcall(function()
				StarterGui:SetCoreGuiEnabled(t, etait)
			end)
		end
		etatsCore = {}
		aide.Enabled = false
		majEffets()
		camera.FieldOfView = champAvant
		camera.CameraType = typeCameraAvant
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

UserInputService.InputBegan:Connect(function(entree, traite)
	if traite or UserInputService:GetFocusedTextBox() then
		return
	end
	if entree.KeyCode == K.P then
		activer(not actif)
	elseif not actif then
		return
	elseif entree.KeyCode == K.C then
		changerPlan(plan + 1)
	elseif entree.KeyCode == K.B then
		effetsOn = not effetsOn
		majEffets()
		montrer(if effetsOn then "✨ EFFETS CINÉMA : OUI" else "✨ EFFETS CINÉMA : NON", 0.8)
	elseif entree.KeyCode == K.X then
		pointFixe = camera.CFrame.Position
		if PLANS[plan] ~= "FIXE" then
			changerPlan(table.find(PLANS, "FIXE") or 6)
		end
	elseif entree.KeyCode == K.O then
		autoRotation = not autoRotation
	elseif entree.UserInputType == Enum.UserInputType.MouseButton2 and PLANS[plan] == "ORBITE" then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	end
end)
UserInputService.InputEnded:Connect(function(entree)
	if actif and entree.UserInputType == Enum.UserInputType.MouseButton2 then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end)
UserInputService.InputChanged:Connect(function(entree)
	if not actif or PLANS[plan] ~= "ORBITE" then
		return
	end
	if entree.UserInputType == Enum.UserInputType.MouseMovement and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		angleH -= entree.Delta.X * 0.008
		angleV = math.clamp(angleV + entree.Delta.Y * 0.006, math.rad(-5), math.rad(80))
	elseif entree.UserInputType == Enum.UserInputType.MouseWheel then
		distanceOrbite = math.clamp(distanceOrbite - entree.Position.Z * 2, 4, 60)
	end
end)
-- Si le personnage réapparaît, on sort proprement du mode tournage
joueur.CharacterAdded:Connect(function()
	activer(false)
end)

-- Police : petit avertissement (1 s) quand elle te repère ; si elle t'attrape,
-- on quitte le mode tournage tout seul pour que la scène « STOP » se voie (et se filme !)
local function arrete()
	if actif then
		activer(false)
	end
end
joueur:GetAttributeChangedSignal("AnimArrestation"):Connect(function()
	local v = joueur:GetAttribute("AnimArrestation")
	if type(v) == "string" and v ~= "" then
		arrete()
	end
end)
task.spawn(function()
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("MallDriftRemotes", 120)
	local alerte = remotes and remotes:WaitForChild("Alerte", 120)
	if not alerte then
		return
	end
	alerte.OnClientEvent:Connect(function(info)
		if type(info) ~= "table" or not actif then
			return
		end
		if info.etat == "repere" then
			texteAide.TextColor3 = Color3.fromRGB(255, 90, 90)
			montrer("🚨 POLICE !", 0.9)
			task.delay(1.4, function()
				texteAide.TextColor3 = Color3.new(1, 1, 1)
			end)
		elseif info.etat == "attrape" then
			arrete()
		end
	end)
end)
