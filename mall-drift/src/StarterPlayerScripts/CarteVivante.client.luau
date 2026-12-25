--[[
	CarteVivante (LocalScript, dans StarterPlayerScripts)

	Ce qui rend la carte VIVANTE, calculé chez chaque joueur (fluide, sans charger le serveur) :
	  🤫 monte-charges et zone drift : le kart passe dans la porte → il ressort ailleurs
	  🧹 obstacles qui bougent (chariots de ménage, transpalettes, robots aspirateurs) :
	     même trajet chez tout le monde (calé sur l'heure du serveur)
	  🚶 passants qui se promènent dans les allées et S'ÉCARTENT quand un kart arrive
	  🌗 cycle JOUR / NUIT (16 minutes) : coucher de soleil, ciel étoilé par la verrière,
	     enseignes qui brillent plus fort la nuit, la grande horloge donne l'heure
	     (touche N : nuit → jour → automatique)
	Tout ce qui est loin de la caméra n'est pas animé (économise le téléphone).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

local carte = workspace:WaitForChild("GoldenMall", 60)
if not carte then
	return
end

local function leger(): boolean
	return joueur:GetAttribute("GraphismesLegers") == true
end

-- Le kart que je conduis (son châssis), ou nil
local function monChassis(): BasePart?
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local siege = h and h.SeatPart
	local kart = siege and siege:FindFirstAncestorOfClass("Model")
	while kart and kart.Parent and kart.Parent:IsA("Model") do
		kart = kart.Parent :: Model
	end
	return kart and kart.PrimaryPart or nil
end

---------------------------------------------------------------------
-- 🤫 TÉLÉPORTEURS (monte-charges, zone drift du parking P1)
---------------------------------------------------------------------
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "FonduTeleport"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Parent = joueur:WaitForChild("PlayerGui")
	local voile = Instance.new("Frame")
	voile.Size = UDim2.fromScale(1, 1)
	voile.BackgroundColor3 = Color3.new(1, 1, 1)
	voile.BackgroundTransparency = 1
	voile.BorderSizePixel = 0
	voile.Parent = gui
	local annonce = Instance.new("TextLabel")
	annonce.AnchorPoint = Vector2.new(0.5, 0)
	annonce.Position = UDim2.new(0.5, 0, 0.2, 0)
	annonce.Size = UDim2.new(0.8, 0, 0, 40)
	annonce.BackgroundTransparency = 1
	annonce.Font = Enum.Font.FredokaOne
	annonce.TextScaled = true
	annonce.TextColor3 = Color3.new(1, 1, 1)
	annonce.TextTransparency = 1
	annonce.Parent = gui
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Transparency = 1
	contour.Parent = annonce

	local liste: { BasePart } = {}
	local function ajouter(d: Instance)
		if d:IsA("BasePart") and d:GetAttribute("Teleporteur") and not table.find(liste, d) then
			table.insert(liste, d)
		end
	end
	local function surveiller(dossier: Instance)
		for _, d in ipairs(dossier:GetDescendants()) do
			ajouter(d)
		end
		dossier.DescendantAdded:Connect(ajouter)
	end
	task.spawn(function()
		local t = carte:WaitForChild("Teleporteurs", 60)
		if t then
			surveiller(t)
		end
	end)
	task.spawn(function()
		local p = workspace:WaitForChild("ParkingTuto", 60)
		if p then
			surveiller(p)
		end
	end)

	local prochain = 0
	task.spawn(function()
		while true do
			task.wait(0.06)
			local ch = monChassis()
			if ch and os.clock() > prochain then
				for _, z in ipairs(liste) do
					if z.Parent then
						local l = z.CFrame:PointToObjectSpace(ch.Position)
						if math.abs(l.X) < z.Size.X / 2 and math.abs(l.Y) < z.Size.Y / 2 and math.abs(l.Z) < z.Size.Z / 2 then
							local libre = joueur:GetAttribute("Role") == nil and not joueur:GetAttribute("EnTuto") and not joueur:GetAttribute("EnSalle")
							local dest = z:GetAttribute("Destination")
							if typeof(dest) == "CFrame" and (z:GetAttribute("Condition") ~= "libre" or libre) then
								prochain = os.clock() + 2
								local vitesse = ch.AssemblyLinearVelocity.Magnitude
								ch.AssemblyAngularVelocity = Vector3.zero
								ch.CFrame = dest
								ch.AssemblyLinearVelocity = dest.LookVector * math.clamp(vitesse * 0.8, 18, 60)
								-- Petit flash blanc + le nom de l'endroit
								voile.BackgroundTransparency = 0.15
								TweenService:Create(voile, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
								annonce.Text = tostring(z:GetAttribute("Message") or "")
								annonce.TextTransparency = 0
								contour.Transparency = 0.3
								task.delay(1.8, function()
									TweenService:Create(annonce, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
									TweenService:Create(contour, TweenInfo.new(0.5), { Transparency = 1 }):Play()
								end)
							end
							break
						end
					end
				end
			end
		end
	end)
end

---------------------------------------------------------------------
-- 🧹 OBSTACLES QUI BOUGENT
---------------------------------------------------------------------
do
	type Mobile = { modele: Model, a: Vector3, b: Vector3, duree: number, pause: number, decalage: number }
	local mobiles: { Mobile } = {}
	task.spawn(function()
		local dossier = carte:WaitForChild("ObstaclesMobiles", 60)
		if not dossier then
			return
		end
		task.wait(1)
		for _, m in ipairs(dossier:GetChildren()) do
			if m:IsA("Model") and m.PrimaryPart then
				for _, p in ipairs(m:GetDescendants()) do
					if p:IsA("BasePart") and p:GetAttribute("Solide") then
						p.CanCollide = true -- (chez le joueur : ça bloque vraiment son kart)
					end
				end
				table.insert(mobiles, {
					modele = m,
					a = m:GetAttribute("A") or m.PrimaryPart.Position,
					b = m:GetAttribute("B") or m.PrimaryPart.Position,
					duree = m:GetAttribute("Duree") or 10,
					pause = m:GetAttribute("Pause") or 2,
					decalage = m:GetAttribute("Decalage") or 0,
				})
			end
		end
	end)
	local function adoucir(x: number): number
		return (1 - math.cos(math.pi * x)) / 2
	end
	RunService.Heartbeat:Connect(function()
		if #mobiles == 0 then
			return
		end
		local t = workspace:GetServerTimeNow()
		local oeil = camera.CFrame.Position
		for _, o in ipairs(mobiles) do
			if (o.a - oeil).Magnitude < 320 then
				local cycle = 2 * (o.duree + o.pause)
				local u = (t + o.decalage) % cycle
				local aller = CFrame.lookAt(o.a, o.b)
				local retour = CFrame.lookAt(o.b, o.a)
				local cf
				if u < o.duree then
					cf = CFrame.lookAt(o.a:Lerp(o.b, adoucir(u / o.duree)), o.b)
				elseif u < o.duree + o.pause then
					-- demi-tour pendant la pause
					local k = adoucir((u - o.duree) / o.pause)
					cf = (aller - aller.Position):Lerp(retour - retour.Position, k) + o.b
				elseif u < 2 * o.duree + o.pause then
					cf = CFrame.lookAt(o.b:Lerp(o.a, adoucir((u - o.duree - o.pause) / o.duree)), o.a)
				else
					local k = adoucir((u - 2 * o.duree - o.pause) / o.pause)
					cf = (retour - retour.Position):Lerp(aller - aller.Position, k) + o.a
				end
				o.modele:PivotTo(cf)
			end
		end
	end)
end

---------------------------------------------------------------------
-- 🚶 PASSANTS QUI SE PROMÈNENT : chacun son allure, sa taille, ses habits, son trajet.
--   Ils flânent, s'arrêtent devant les vitrines, font demi-tour… et s'écartent devant
--   les karts. Mais si TU leur fonces dessus, ils se vengent :
--   🍅 une tomate → ton écran est éclaboussé (tu ne vois presque rien 2 secondes)
--   🍌 une banane → ton kart glisse et part en tête-à-queue
---------------------------------------------------------------------
do
	local SOL, ETAGE = 1, 25
	local Y0, Y1 = SOL, SOL + ETAGE
	local TRAJETS = {
		{ Vector3.new(-195, Y0, -148), Vector3.new(-20, Y0, -148) }, -- allée nord, côté façades
		{ Vector3.new(20, Y0, -150), Vector3.new(195, Y0, -150) },
		{ Vector3.new(-195, Y0, 153), Vector3.new(-30, Y0, 153) }, -- allée sud, côté entrée
		{ Vector3.new(30, Y0, 154), Vector3.new(180, Y0, 154) },
		{ Vector3.new(95, Y0, -110), Vector3.new(95, Y0, -20) }, -- allées entre les îlots
		{ Vector3.new(103, Y0, 20), Vector3.new(103, Y0, 110) },
		{ Vector3.new(-95, Y0, 20), Vector3.new(-95, Y0, 110) },
		{ Vector3.new(-103, Y0, -110), Vector3.new(-103, Y0, -20) },
		{ Vector3.new(177, Y0, -110), Vector3.new(177, Y0, -20) },
		{ Vector3.new(169, Y0, 20), Vector3.new(169, Y0, 110) },
		{ Vector3.new(-177, Y0, -110), Vector3.new(-177, Y0, -20) },
		{ Vector3.new(-31, Y1, -110), Vector3.new(-31, Y1, 110) }, -- galeries de l'atrium
		{ Vector3.new(31, Y1, -110), Vector3.new(31, Y1, 110) },
		{ Vector3.new(-190, Y1, -147), Vector3.new(-40, Y1, -147) }, -- 1er étage
		{ Vector3.new(40, Y1, 147), Vector3.new(190, Y1, 147) },
		{ Vector3.new(-99, Y1, -105), Vector3.new(-99, Y1, -25) },
		{ Vector3.new(99, Y1, 25), Vector3.new(99, Y1, 105) },
		{ Vector3.new(-160, Y1, 5), Vector3.new(-60, Y1, 5) },
	}
	local ANIM_MARCHE = "rbxassetid://507777826"
	local ANIM_REPOS = "rbxassetid://507766388"
	local REACTIONS = { "😱", "😮", "Attention !", "Hé !", "😅", "Wow !", "Doucement !" }
	local COLERE = { "😡", "Hé ho !", "Tiens, prends ça !", "🤬", "Non mais !" }
	local HAUTS = {
		Color3.fromRGB(240, 240, 240), Color3.fromRGB(30, 30, 35), Color3.fromRGB(200, 50, 60), Color3.fromRGB(50, 90, 170),
		Color3.fromRGB(70, 140, 80), Color3.fromRGB(240, 190, 60), Color3.fromRGB(150, 90, 170), Color3.fromRGB(240, 140, 170),
		Color3.fromRGB(255, 120, 40), Color3.fromRGB(60, 190, 200), Color3.fromRGB(130, 130, 135), Color3.fromRGB(100, 70, 50),
	}
	local BAS = {
		Color3.fromRGB(40, 55, 95), Color3.fromRGB(30, 30, 35), Color3.fromRGB(110, 110, 115), Color3.fromRGB(190, 170, 130),
		Color3.fromRGB(70, 60, 50), Color3.fromRGB(240, 240, 240), Color3.fromRGB(90, 40, 40),
	}
	local SACS = { Color3.fromRGB(225, 175, 45), Color3.fromRGB(230, 40, 60), Color3.fromRGB(250, 250, 250), Color3.fromRGB(20, 20, 24), Color3.fromRGB(255, 120, 170) }

	type Passant = {
		modele: Model, racine: BasePart, hauteur: number, a: Vector3, b: Vector3,
		t: number, sens: number, vitesse: number, voie: number, decal: number, decalVoulu: number,
		esquiveJusqua: number, surpris: boolean, pauseJusqua: number, regardPause: Vector3?,
		prochainLancer: number, assomeJusqua: number,
		marche: AnimationTrack?, repos: AnimationTrack?, bulle: TextLabel?,
	}
	local passants: { Passant } = {}
	local hasard = Random.new()

	local function dire(p: Passant, liste: { string }, duree: number)
		if p.bulle then
			local texteBulle = liste[hasard:NextInteger(1, #liste)]
			p.bulle.Text = texteBulle
			task.delay(duree, function()
				if p.bulle and p.bulle.Text == texteBulle then
					p.bulle.Text = ""
				end
			end)
		end
	end

	-- Habits au hasard (sinon deux copies du même client seraient jumelles)
	local function rhabiller(m: Model)
		local haut, bas = HAUTS[hasard:NextInteger(1, #HAUTS)], BAS[hasard:NextInteger(1, #BAS)]
		local manchesCourtes = hasard:NextNumber() < 0.4
		for _, d in ipairs(m:GetChildren()) do
			if d:IsA("BasePart") then
				local n = d.Name
				if n == "UpperTorso" or n == "LowerTorso" and hasard:NextNumber() < 0.3 then
					d.Color = haut
				elseif string.find(n, "UpperArm") or (not manchesCourtes and string.find(n, "LowerArm")) then
					d.Color = haut
				elseif string.find(n, "Leg") or n == "LowerTorso" then
					d.Color = bas
				elseif string.find(n, "Foot") then
					d.Color = if hasard:NextNumber() < 0.5 then Color3.fromRGB(245, 245, 245) else Color3.fromRGB(25, 25, 28)
				end
			end
		end
	end

	-- Un sac de shopping dans la main
	local function donnerSac(m: Model)
		local main = m:FindFirstChild("RightHand")
		if not main or not main:IsA("BasePart") then
			return
		end
		local sac = Instance.new("Part")
		sac.Name = "Sac"
		sac.Size = Vector3.new(0.9, 1.1, 0.45)
		sac.Color = SACS[hasard:NextInteger(1, #SACS)]
		sac.Material = Enum.Material.SmoothPlastic
		sac.CanCollide = false
		sac.CanQuery = false
		sac.CanTouch = false
		sac.Massless = true
		sac.CFrame = main.CFrame * CFrame.new(0, -0.75, 0)
		local soudure = Instance.new("WeldConstraint")
		soudure.Part0 = main
		soudure.Part1 = sac
		soudure.Parent = sac
		sac.Parent = m
	end

	task.spawn(function()
		local dossierPNJ = workspace:WaitForChild("PNJ", 60)
		if not dossierPNJ then
			return
		end
		local debut = os.clock()
		while #dossierPNJ:GetChildren() < 12 and os.clock() - debut < 30 do
			task.wait(1)
		end
		task.wait(2)
		local modeles = {}
		for _, m in ipairs(dossierPNJ:GetChildren()) do
			if m:IsA("Model") and m.Name == "Client" then
				table.insert(modeles, m)
			end
		end
		if #modeles == 0 then
			return
		end
		local dossier = Instance.new("Folder")
		dossier.Name = "PassantsLocaux"
		dossier.Parent = workspace
		-- Trajets mélangés : au plus 2 personnes par trajet, en sens opposés (personne ne se suit)
		local ordre = {}
		for i = 1, #TRAJETS do
			ordre[i] = i
		end
		for i = #ordre, 2, -1 do
			local j = hasard:NextInteger(1, i)
			ordre[i], ordre[j] = ordre[j], ordre[i]
		end
		local nombre = if leger() then 9 else 18
		for i = 1, nombre do
			local source = modeles[hasard:NextInteger(1, #modeles)]
			source.Archivable = true
			local ok, copie = pcall(function()
				return source:Clone()
			end)
			local racine = ok and copie and copie:FindFirstChild("HumanoidRootPart")
			local hum = ok and copie and copie:FindFirstChildOfClass("Humanoid")
			if copie and racine and racine:IsA("BasePart") and hum then
				copie.Name = "Passant"
				racine.Anchored = true
				rhabiller(copie)
				-- Taille : des adultes de toutes les tailles… et quelques enfants
				local echelle = if hasard:NextNumber() < 0.15 then hasard:NextNumber(0.62, 0.72) else hasard:NextNumber(0.86, 1.08)
				pcall(function()
					copie:ScaleTo(echelle)
				end)
				if hasard:NextNumber() < 0.5 then
					donnerSac(copie)
				end
				local trajet = TRAJETS[ordre[(i - 1) % #ordre + 1]]
				local deuxieme = i > #ordre -- (le 2e sur ce trajet part dans l'autre sens, ailleurs)
				local presse = hasard:NextNumber() < 0.25
				local p: Passant = {
					modele = copie, racine = racine, hauteur = hum.HipHeight + racine.Size.Y / 2,
					a = trajet[1], b = trajet[2],
					t = if deuxieme then hasard:NextNumber(0.55, 0.95) else hasard:NextNumber(0.05, 0.45),
					sens = if deuxieme then -1 else 1,
					vitesse = if presse then hasard:NextNumber(6, 7.5) else hasard:NextNumber(2.6, 4.6),
					voie = hasard:NextNumber(-2.5, 2.5), decal = 0, decalVoulu = 0,
					esquiveJusqua = 0, surpris = false, pauseJusqua = 0, prochainLancer = 0, assomeJusqua = 0,
				}
				p.decal = p.voie
				p.decalVoulu = p.voie
				copie.Parent = dossier
				local animateur = hum:FindFirstChildOfClass("Animator")
				if animateur then
					for _, piste in ipairs(animateur:GetPlayingAnimationTracks()) do
						piste:Stop(0)
					end
					pcall(function()
						local a1 = Instance.new("Animation")
						a1.AnimationId = ANIM_MARCHE
						p.marche = animateur:LoadAnimation(a1)
						local a2 = Instance.new("Animation")
						a2.AnimationId = ANIM_REPOS
						p.repos = animateur:LoadAnimation(a2)
						p.marche.Looped = true
						p.repos.Looped = true
						p.marche:Play(0.2, 1, p.vitesse / 5)
					end)
				end
				local tete = copie:FindFirstChild("Head")
				if tete and tete:IsA("BasePart") then
					local bb = Instance.new("BillboardGui")
					bb.Size = UDim2.fromOffset(130, 30)
					bb.StudsOffset = Vector3.new(0, 2.2, 0)
					bb.MaxDistance = 70
					bb.Parent = tete
					local l = Instance.new("TextLabel")
					l.Size = UDim2.fromScale(1, 1)
					l.BackgroundTransparency = 1
					l.Font = Enum.Font.FredokaOne
					l.TextScaled = true
					l.TextColor3 = Color3.new(1, 1, 1)
					l.TextStrokeTransparency = 0.4
					l.Text = ""
					l.Parent = bb
					p.bulle = l
				end
				table.insert(passants, p)
			end
		end
	end)

	-----------------------------------------------------------------
	-- 🍅🍌 LES PROJECTILES
	-----------------------------------------------------------------
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "EcranTomate"
	ecran.ResetOnSpawn = false
	ecran.IgnoreGuiInset = true
	ecran.DisplayOrder = 20 -- (sous les menus)
	ecran.Parent = joueur:WaitForChild("PlayerGui")
	local cri = Instance.new("TextLabel")
	cri.AnchorPoint = Vector2.new(0.5, 0.5)
	cri.Position = UDim2.fromScale(0.5, 0.32)
	cri.Size = UDim2.new(0.7, 0, 0, 56)
	cri.BackgroundTransparency = 1
	cri.Font = Enum.Font.FredokaOne
	cri.TextScaled = true
	cri.TextColor3 = Color3.new(1, 1, 1)
	cri.TextTransparency = 1
	cri.ZIndex = 5
	cri.Parent = ecran
	local criContour = Instance.new("UIStroke")
	criContour.Thickness = 3
	criContour.Transparency = 1
	criContour.Parent = cri
	local function crier(txt: string, couleur: Color3)
		cri.Text = txt
		cri.TextColor3 = couleur
		cri.TextTransparency = 0
		criContour.Transparency = 0.2
		task.delay(1.2, function()
			if cri.Text == txt then
				TweenService:Create(cri, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
				TweenService:Create(criContour, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end)
	end
	local function sonSplat(volume: number)
		local s = Instance.new("Sound")
		s.SoundId = (Config.Sons and Config.Sons.Eclaboussure) or "rbxassetid://9125703162"
		s.Volume = volume
		s.PlaybackSpeed = hasard:NextNumber(0.9, 1.15)
		s.Parent = ecran
		s:Play()
		game:GetService("Debris"):AddItem(s, 3)
	end

	-- 🍅 L'écran plein de tomate : de grosses taches, des pépins, des coulures qui descendent
	local function tomateSurEcran()
		sonSplat(0.8)
		crier("🍅 SPLATCH !", Color3.fromRGB(255, 90, 70))
		local taches = {}
		local function tache(x: number, y: number, taille: number, couleur: Color3, transparence: number)
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(x, y)
			f.Size = UDim2.fromOffset(taille, taille * hasard:NextNumber(0.75, 1.15))
			f.Rotation = hasard:NextNumber(0, 360)
			f.BackgroundColor3 = couleur
			f.BackgroundTransparency = transparence
			f.BorderSizePixel = 0
			f.Parent = ecran
			Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
			table.insert(taches, f)
			return f
		end
		local cote = math.max(ecran.AbsoluteSize.X, ecran.AbsoluteSize.Y)
		-- 3 grosses taches qui couvrent presque tout, puis des éclaboussures autour
		for _ = 1, 3 do
			tache(hasard:NextNumber(0.25, 0.75), hasard:NextNumber(0.3, 0.7), cote * hasard:NextNumber(0.35, 0.55), Color3.fromRGB(205, 30, 25), 0.04)
		end
		for _ = 1, 14 do
			tache(hasard:NextNumber(0.05, 0.95), hasard:NextNumber(0.05, 0.95), cote * hasard:NextNumber(0.04, 0.13), Color3.fromRGB(225, 50, 35), 0.08)
		end
		for _ = 1, 18 do -- pépins
			tache(hasard:NextNumber(0.15, 0.85), hasard:NextNumber(0.15, 0.85), hasard:NextNumber(6, 11), Color3.fromRGB(240, 220, 120), 0.1)
		end
		-- Coulures
		local coulures = {}
		for _ = 1, 7 do
			local c = Instance.new("Frame")
			c.AnchorPoint = Vector2.new(0.5, 0)
			c.Position = UDim2.fromScale(hasard:NextNumber(0.15, 0.85), hasard:NextNumber(0.35, 0.65))
			c.Size = UDim2.fromOffset(hasard:NextNumber(10, 22), hasard:NextNumber(40, 110))
			c.BackgroundColor3 = Color3.fromRGB(190, 25, 20)
			c.BackgroundTransparency = 0.1
			c.BorderSizePixel = 0
			c.Parent = ecran
			Instance.new("UICorner", c).CornerRadius = UDim.new(0.5, 0)
			table.insert(taches, c)
			table.insert(coulures, c)
		end
		-- Tout coule doucement, puis s'efface (environ 2 secondes sans rien voir)
		for _, c in ipairs(coulures) do
			TweenService:Create(c, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = c.Position + UDim2.fromScale(0, 0.35), Size = c.Size + UDim2.fromOffset(0, 80),
			}):Play()
		end
		task.delay(1.6, function()
			for _, f in ipairs(taches) do
				TweenService:Create(f, TweenInfo.new(0.9), { BackgroundTransparency = 1 }):Play()
			end
			task.wait(1)
			for _, f in ipairs(taches) do
				f:Destroy()
			end
		end)
	end

	-- 🍌 La peau de banane : le kart glisse (comme sur l'eau) et part en tête-à-queue
	local function bananeSousLeKart(ch: BasePart)
		joueur:SetAttribute("PeauDeBanane", os.clock())
		crier("🍌 GLISSADE !", Color3.fromRGB(255, 225, 60))
		local sens = if hasard:NextNumber() < 0.5 then 1 else -1
		ch.AssemblyAngularVelocity += Vector3.new(0, sens * 6.5, 0)
		-- La peau reste par terre un moment
		local peau = Instance.new("Part")
		peau.Name = "PeauDeBanane"
		peau.Size = Vector3.new(1.4, 0.15, 0.6)
		peau.Color = Color3.fromRGB(245, 210, 40)
		peau.Material = Enum.Material.SmoothPlastic
		peau.Anchored = true
		peau.CanCollide = false
		peau.CanQuery = false
		peau.CanTouch = false
		peau.CFrame = CFrame.new(ch.Position - Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, hasard:NextNumber(0, 6.28), 0)
		peau.Parent = workspace
		game:GetService("Debris"):AddItem(peau, 8)
	end

	-- Le lancer : le projectile part de la main du passant et vole jusqu'à mon kart (en cloche)
	local function lancer(p: Passant, ch: BasePart)
		local tomate = hasard:NextNumber() < 0.5
		local objet = Instance.new("Part")
		objet.Name = if tomate then "Tomate" else "Banane"
		objet.Shape = if tomate then Enum.PartType.Ball else Enum.PartType.Block
		objet.Size = if tomate then Vector3.new(0.9, 0.9, 0.9) else Vector3.new(0.45, 0.45, 1.5)
		objet.Color = if tomate then Color3.fromRGB(215, 35, 30) else Color3.fromRGB(250, 215, 45)
		objet.Material = Enum.Material.SmoothPlastic
		objet.Anchored = true
		objet.CanCollide = false
		objet.CanQuery = false
		objet.CanTouch = false
		local depart = p.racine.Position + Vector3.new(0, 1.5, 0)
		objet.Position = depart
		objet.Parent = workspace
		local debut = os.clock()
		local duree = 0.38
		local connexion: RBXScriptConnection
		connexion = RunService.RenderStepped:Connect(function()
			local k = math.clamp((os.clock() - debut) / duree, 0, 1)
			local arrivee = ch.Position + Vector3.new(0, 2.2, 0)
			local pos = depart:Lerp(arrivee, k) + Vector3.new(0, 4 * k * (1 - k) * 4, 0)
			objet.CFrame = CFrame.new(pos) * CFrame.Angles(k * 12, k * 9, 0)
			if k >= 1 then
				connexion:Disconnect()
				objet:Destroy()
				if ch.Parent then
					if tomate then
						tomateSurEcran()
					else
						sonSplat(0.4)
						bananeSousLeKart(ch)
					end
				end
			end
		end)
	end

	-- Les karts autour (les miens, ceux des autres, les bots, ceux de la démo du menu)
	local karts: { BasePart } = {}
	task.spawn(function()
		while true do
			local liste = {}
			for _, nom in ipairs({ "KartsJoueurs", "BotsManche", "KartsDemoMenu" }) do
				local d = workspace:FindFirstChild(nom)
				if d then
					for _, k in ipairs(d:GetChildren()) do
						local corps = if k:IsA("Model") then (k.PrimaryPart or k:FindFirstChildWhichIsA("BasePart")) else nil
						if corps then
							table.insert(liste, corps)
						end
					end
				end
			end
			karts = liste
			task.wait(0.5)
		end
	end)

	local dernierLancer = 0
	RunService.Heartbeat:Connect(function(dt)
		if #passants == 0 then
			return
		end
		local oeil = camera.CFrame.Position
		local maintenant = os.clock()
		local moi = monChassis()
		for _, p in ipairs(passants) do
			local longueur = (p.b - p.a).Magnitude
			local dir = (p.b - p.a).Unit
			local cote = Vector3.new(-dir.Z, 0, dir.X)
			local ici = p.a + dir * (p.t * longueur) + cote * p.decal
			if (ici - oeil).Magnitude < 220 then
				-- Un kart arrive ? On saute sur le côté… sauf si on est surpris (et là, gare !)
				for _, k in ipairs(karts) do
					local ecart = ici - k.Position
					local aPlat = Vector3.new(ecart.X, 0, ecart.Z).Magnitude
					if math.abs(ecart.Y) < 6 and aPlat < 16 then
						local v = k.AssemblyLinearVelocity
						if v.Magnitude > 8 and v:Dot(ecart) > 0 then
							if maintenant > p.esquiveJusqua then
								-- (contre MON kart, 1 fois sur 3 il ne réagit pas à temps)
								p.surpris = k == moi and hasard:NextNumber() < 0.35
								if not p.surpris then
									local s = if ecart:Dot(cote) >= 0 then 1 else -1
									p.decalVoulu = math.clamp(p.decal + s * 6, -8, 8)
									if hasard:NextNumber() < 0.5 then
										dire(p, REACTIONS, 1.4)
									end
								end
							end
							p.esquiveJusqua = maintenant + 2.5
						end
						-- 💥 Percuté par MON kart !
						if k == moi and aPlat < 4.2 and v.Magnitude > 12 and maintenant > p.prochainLancer then
							p.prochainLancer = maintenant + 8
							p.assomeJusqua = maintenant + 1.2
							p.decalVoulu = math.clamp(p.decal + (if ecart:Dot(cote) >= 0 then 5 else -5), -9, 9)
							p.esquiveJusqua = maintenant + 2.5
							dire(p, COLERE, 1.8)
							if maintenant - dernierLancer > 3 then
								dernierLancer = maintenant
								local cible = k
								task.delay(0.35, function()
									lancer(p, cible)
								end)
							end
						end
					end
				end
				local esquive = maintenant < p.esquiveJusqua
				if not esquive then
					p.decalVoulu = p.voie
					p.surpris = false
				end
				local vitesseCote = if esquive then 16 else 2.5
				local d = p.decalVoulu - p.decal
				p.decal += math.clamp(d, -vitesseCote * dt, vitesseCote * dt)
				-- Flâner : de temps en temps, on s'arrête devant une vitrine… ou on fait demi-tour
				local enPause = maintenant < p.pauseJusqua
				if not esquive and not enPause and hasard:NextNumber() < dt * 0.05 then
					p.pauseJusqua = maintenant + hasard:NextNumber(2, 6)
					p.regardPause = cote * (if hasard:NextNumber() < 0.5 then 1 else -1)
					enPause = true
					if p.marche and p.repos then
						p.marche:Stop(0.3)
						p.repos:Play(0.3)
					end
				elseif not esquive and not enPause and hasard:NextNumber() < dt * 0.012 then
					p.sens = -p.sens
				end
				if not enPause and p.regardPause then
					p.regardPause = nil
					if p.marche and p.repos then
						p.repos:Stop(0.3)
						p.marche:Play(0.3, 1, p.vitesse / 5)
					end
				end
				if esquive and enPause then
					p.pauseJusqua = 0 -- (un kart arrive : on arrête de flâner)
				end
				local avance = if enPause then 0 elseif maintenant < p.assomeJusqua then 0 elseif esquive then 0.3 else 1
				p.t += p.sens * p.vitesse * avance * dt / longueur
				if p.t > 1 then
					p.t, p.sens = 1, -1
				elseif p.t < 0 then
					p.t, p.sens = 0, 1
				end
				if p.marche and not enPause then
					p.marche:AdjustSpeed(if esquive and math.abs(d) > 0.5 then 2.2 else p.vitesse / 5)
				end
				local regard
				if maintenant < p.assomeJusqua and moi then
					regard = Vector3.new(moi.Position.X - ici.X, 0, moi.Position.Z - ici.Z) -- (il te regarde, furieux)
				elseif enPause and p.regardPause then
					regard = p.regardPause
				elseif esquive and math.abs(d) > 0.5 then
					regard = cote * math.sign(d) + dir * p.sens * 0.3
				else
					regard = dir * p.sens
				end
				if regard.Magnitude < 0.05 then
					regard = dir
				end
				local pos = ici + Vector3.new(0, p.hauteur, 0)
				p.racine.CFrame = CFrame.lookAt(pos, pos + regard)
			end
		end
	end)
end

---------------------------------------------------------------------
-- 🌗 CYCLE JOUR / NUIT (16 min) + 🕰️ LA GRANDE HORLOGE + voyants des monte-charges
---------------------------------------------------------------------
do
	local CYCLE = 16 * 60
	-- Phase du cycle → heure : longue journée, coucher de soleil, nuit, aube
	local function heure(phase: number): number
		if phase < 0.55 then
			return 8 + 9 * (phase / 0.55)
		elseif phase < 0.65 then
			return 17 + 3 * ((phase - 0.55) / 0.1)
		elseif phase < 0.9 then
			return (20 + 8 * ((phase - 0.65) / 0.25)) % 24
		end
		return 4 + 4 * ((phase - 0.9) / 0.1)
	end
	local function nuitDe(h: number): number
		if h >= 7 and h < 17 then
			return 0
		elseif h >= 17 and h < 19.5 then
			return (h - 17) / 2.5
		elseif h >= 4.5 and h < 7 then
			return 1 - (h - 4.5) / 2.5
		end
		return 1
	end
	-- Jour → coucher de soleil → nuit
	local function c3(n: number, jour: Color3, soir: Color3, nuit: Color3): Color3
		if n < 0.5 then
			return jour:Lerp(soir, n * 2)
		end
		return soir:Lerp(nuit, (n - 0.5) * 2)
	end
	local function lerp(a: number, b: number, k: number): number
		return a + (b - a) * k
	end

	-- Ce qui change avec la nuit
	local enseignes: { SurfaceGui } = {}
	local puits: { BasePart } = {}
	local rayons: { BasePart } = {}
	local voyants: { BasePart } = {}
	local aiguilles: { heures: BasePart?, minutes: BasePart?, centre: CFrame? } = {}
	task.spawn(function()
		local debut = os.clock()
		while not carte:GetAttribute("CarteVivantePrete") and os.clock() - debut < 25 do
			task.wait(0.5)
		end
		for i, d in ipairs(carte:GetDescendants()) do
			if i % 1000 == 0 then
				task.wait()
			end
			if d:IsA("SurfaceGui") and d.Parent and (d.Parent.Name == "Enseigne" or d.Parent.Name == "EnseigneExterieure") then
				table.insert(enseignes, d)
			elseif d:IsA("BasePart") then
				if d.Name == "PuitsDeLumiere" and d.Position.Y > 40 and not d:GetAttribute("Verriere") then
					table.insert(puits, d)
				elseif d.Name == "RayonLumiere" then
					table.insert(rayons, d)
				elseif d.Name == "VoyantMonteCharge" then
					table.insert(voyants, d)
				end
			end
		end
		local horloge = carte:FindFirstChild("GrandeHorloge", true)
		if horloge then
			local h, m = horloge:FindFirstChild("AiguilleHeures"), horloge:FindFirstChild("AiguilleMinutes")
			aiguilles.heures = if h and h:IsA("BasePart") then h else nil
			aiguilles.minutes = if m and m:IsA("BasePart") then m else nil
			local c = horloge:GetAttribute("Centre")
			aiguilles.centre = if typeof(c) == "CFrame" then c else nil
		end
	end)

	local derniereNuit: boolean? = nil
	local dernierN = -1
	local function appliquer(n: number, h: number)
		local estNuit = n > 0.5
		if estNuit ~= derniereNuit then
			derniereNuit = estNuit
			Config.AppliquerAmbiance(estNuit) -- (effets d'image, ciel, étoiles…)
		end
		Lighting.ClockTime = h
		Lighting.Brightness = lerp(3, 1.2, n)
		Lighting.ExposureCompensation = lerp(-0.1, 0.1, n)
		Lighting.Ambient = Color3.fromRGB(105, 100, 95):Lerp(Color3.fromRGB(70, 72, 90), n)
		Lighting.OutdoorAmbient = c3(n, Color3.fromRGB(135, 128, 118), Color3.fromRGB(150, 110, 100), Color3.fromRGB(60, 62, 92))
		Lighting.ColorShift_Top = c3(n, Color3.fromRGB(255, 225, 170), Color3.fromRGB(255, 140, 80), Color3.fromRGB(120, 140, 255))
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo then
			atmo.Color = c3(n, Color3.fromRGB(235, 205, 160), Color3.fromRGB(255, 150, 100), Color3.fromRGB(70, 80, 130))
			atmo.Decay = c3(n, Color3.fromRGB(150, 110, 75), Color3.fromRGB(170, 80, 70), Color3.fromRGB(40, 30, 90))
			atmo.Density = lerp(0.06, 0.07, n)
		end
		local bloom = Lighting:FindFirstChild("HaloMallDrift")
		if bloom and bloom:IsA("BloomEffect") then
			bloom.Intensity = lerp(0.2, 0.45, n)
		end
		if math.abs(n - dernierN) > 0.03 then
			dernierN = n
			for _, sg in ipairs(enseignes) do
				sg.Brightness = lerp(1.5, 3.2, n) -- les néons « s'allument » la nuit
			end
			for _, p in ipairs(puits) do
				p.Color = Color3.fromRGB(150, 180, 205):Lerp(Color3.fromRGB(16, 22, 50), n) -- ciel de nuit
			end
			-- plus de rayons de soleil la nuit (ils s'effacent doucement au crépuscule)
			local haut, milieu = lerp(0.9, 1, n), lerp(0.95, 1, n)
			local fondu = NumberSequence.new({
				NumberSequenceKeypoint.new(0, haut),
				NumberSequenceKeypoint.new(0.55, milieu),
				NumberSequenceKeypoint.new(1, 1),
			})
			for _, r in ipairs(rayons) do
				for _, f in ipairs(r:GetChildren()) do
					if f:IsA("Beam") then
						f.Transparency = fondu
						f.Enabled = n < 0.98
					end
				end
			end
		end
	end

	while true do
		local force = joueur:GetAttribute("AmbianceForcee")
		local h, n
		if force == "nuit" then
			h, n = 21.5, 1
		elseif force == "jour" then
			h, n = 15.2, 0
		else
			h = heure(((workspace:GetServerTimeNow() / CYCLE) % 1))
			n = nuitDe(h)
		end
		appliquer(n, h)
		-- L'horloge
		if aiguilles.centre then
			local function placer(a: BasePart?, angle: number, x: number)
				if a then
					local l = (a:GetAttribute("Longueur") or 5) :: number
					a.CFrame = aiguilles.centre * CFrame.Angles(-math.rad(angle), 0, 0) * CFrame.new(x, l / 2, 0)
				end
			end
			local ho = Lighting.ClockTime
			placer(aiguilles.heures, (ho % 12) / 12 * 360, 0.35)
			placer(aiguilles.minutes, (ho % 1) * 360, 0.45)
		end
		-- Les voyants orange des monte-charges clignotent
		local allume = math.floor(os.clock() * 2) % 2 == 0
		for _, v in ipairs(voyants) do
			v.Transparency = if allume then 0 else 0.7
		end
		task.wait(if leger() then 1 else 0.5)
	end
end

-- 🎭 Le portail de la ZONE DRIFT : les rideaux s'écartent et la barrière se lève
-- quand ton kart arrive (et se referment quand tu t'éloignes)
task.spawn(function()
	local raccourcis = carte:WaitForChild("Raccourcis", 60)
	local entree = raccourcis and raccourcis:WaitForChild("EntreeZoneDrift", 60)
	local portail = entree and entree:WaitForChild("PortailZoneDrift", 30)
	if not portail then
		return
	end
	task.wait(1) -- (le temps que toutes les pièces arrivent)
	local base = portail:GetAttribute("Base") :: CFrame
	local pivot = portail:GetAttribute("Pivot") :: CFrame
	if typeof(base) ~= "CFrame" or typeof(pivot) ~= "CFrame" then
		return
	end
	local rideaux, barres = {}, {}
	for _, p in ipairs(portail:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "Rideau" or p.Name == "GalonRideau") then
			table.insert(rideaux, { part = p, cote = p:GetAttribute("Cote") or 1, y = base:ToObjectSpace(p.CFrame).Y, z = base:ToObjectSpace(p.CFrame).Z, h = p.Size.Y, e = p.Size.Z })
		elseif p:IsA("BasePart") and p.Name == "BarreBarriere" then
			table.insert(barres, { part = p, decalage = p:GetAttribute("Decalage") })
		end
	end
	local ouverture = 0
	local appliquee = -1
	while portail.Parent do
		local ch = monChassis()
		local loin = (camera.CFrame.Position - base.Position).Magnitude > 220
		local proche = ch ~= nil and (ch.Position - base.Position).Magnitude < 45
		local cible = if proche then 1 else 0
		ouverture += (cible - ouverture) * 0.18
		if math.abs(ouverture - cible) < 0.01 then
			ouverture = cible
		end
		if not loin and math.abs(ouverture - appliquee) > 0.002 then
			appliquee = ouverture
			-- Rideaux : ils se resserrent vers les côtés (largeur 8.2 → 1.4), bord extérieur fixe
			local largeur = 8.2 - 6.8 * ouverture
			for _, r in ipairs(rideaux) do
				r.part.Size = Vector3.new(largeur, r.h, r.e)
				r.part.CFrame = base * CFrame.new(r.cote * (8.2 - largeur / 2), r.y, r.z)
			end
			-- Barrière : elle pivote vers le haut (jusqu'à 80°)
			local angle = CFrame.Angles(0, 0, -math.rad(80) * ouverture)
			for _, b in ipairs(barres) do
				if typeof(b.decalage) == "CFrame" then
					b.part.CFrame = pivot * angle * b.decalage
				end
			end
		end
		task.wait(if loin then 0.5 elseif ouverture ~= cible then 1 / 30 else 0.15)
	end
end)
