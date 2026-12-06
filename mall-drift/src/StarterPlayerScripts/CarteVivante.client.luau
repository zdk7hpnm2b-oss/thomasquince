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
-- 🚶 PASSANTS QUI SE PROMÈNENT (et s'écartent quand un kart arrive)
---------------------------------------------------------------------
do
	local SOL, ETAGE = 1, 25
	-- Les trajets (au sol, en évitant le milieu des allées où roulent les karts)
	local TRAJETS = {
		{ Vector3.new(-195, SOL, -148), Vector3.new(195, SOL, -148) }, -- allée nord, côté façades
		{ Vector3.new(-195, SOL, 153), Vector3.new(-30, SOL, 153) }, -- allée sud, côté entrée
		{ Vector3.new(30, SOL, 153), Vector3.new(195, SOL, 153) },
		{ Vector3.new(95, SOL, -110), Vector3.new(95, SOL, -20) }, -- allées transversales
		{ Vector3.new(-95, SOL, 20), Vector3.new(-95, SOL, 110) },
		{ Vector3.new(177, SOL, -110), Vector3.new(177, SOL, -20) },
		{ Vector3.new(-177, SOL, -110), Vector3.new(-177, SOL, -20) },
		{ Vector3.new(-31, SOL + ETAGE, -110), Vector3.new(-31, SOL + ETAGE, 110) }, -- galeries de l'atrium
		{ Vector3.new(31, SOL + ETAGE, -110), Vector3.new(31, SOL + ETAGE, 110) },
		{ Vector3.new(-190, SOL + ETAGE, -146), Vector3.new(190, SOL + ETAGE, -146) }, -- 1er étage, allée nord
		{ Vector3.new(-190, SOL + ETAGE, 146), Vector3.new(190, SOL + ETAGE, 146) }, -- 1er étage, allée sud
	}
	local ANIM_MARCHE = "rbxassetid://507777826"
	local REACTIONS = { "😱", "😮", "Attention !", "Hé !", "😅", "Wow !" }

	type Passant = {
		modele: Model, racine: BasePart, hauteur: number, a: Vector3, b: Vector3,
		t: number, sens: number, vitesse: number, decal: number, decalVoulu: number,
		esquiveJusqua: number, piste: AnimationTrack?, bulle: TextLabel?,
	}
	local passants: { Passant } = {}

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
		local local_ = Instance.new("Folder")
		local_.Name = "PassantsLocaux"
		local_.Parent = workspace
		local hasard = Random.new()
		local nombre = if leger() then 8 else 16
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
				local trajet = TRAJETS[(i - 1) % #TRAJETS + 1]
				local p: Passant = {
					modele = copie, racine = racine, hauteur = hum.HipHeight + racine.Size.Y / 2,
					a = trajet[1], b = trajet[2], t = hasard:NextNumber(), sens = if hasard:NextNumber() < 0.5 then 1 else -1,
					vitesse = hasard:NextNumber(3.6, 5.4), decal = 0, decalVoulu = 0, esquiveJusqua = 0,
				}
				copie.Parent = local_
				local animateur = hum:FindFirstChildOfClass("Animator")
				if animateur then
					for _, piste in ipairs(animateur:GetPlayingAnimationTracks()) do
						piste:Stop(0)
					end
					local anim = Instance.new("Animation")
					anim.AnimationId = ANIM_MARCHE
					pcall(function()
						local piste = animateur:LoadAnimation(anim)
						piste.Looped = true
						piste:Play()
						piste:AdjustSpeed(p.vitesse / 5)
						p.piste = piste
					end)
				end
				-- La petite bulle de réaction
				local tete = copie:FindFirstChild("Head")
				if tete and tete:IsA("BasePart") then
					local bb = Instance.new("BillboardGui")
					bb.Size = UDim2.fromOffset(110, 30)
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

	-- Les karts autour (les miens, ceux des autres, les bots, ceux de la démo du menu)
	local karts: { BasePart } = {}
	task.spawn(function()
		while true do
			local liste = {}
			for _, nom in ipairs({ "KartsJoueurs", "BotsManche", "KartsDemoMenu" }) do
				local dossier = workspace:FindFirstChild(nom)
				if dossier then
					for _, k in ipairs(dossier:GetChildren()) do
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

	RunService.Heartbeat:Connect(function(dt)
		if #passants == 0 then
			return
		end
		local oeil = camera.CFrame.Position
		local maintenant = os.clock()
		for _, p in ipairs(passants) do
			local longueur = (p.b - p.a).Magnitude
			local dir = (p.b - p.a).Unit
			local cote = Vector3.new(-dir.Z, 0, dir.X)
			local centre = p.a + dir * (p.t * longueur)
			local ici = centre + cote * p.decal
			if (ici - oeil).Magnitude < 220 then
				-- Un kart arrive ? On saute sur le côté !
				for _, k in ipairs(karts) do
					local ecart = ici - k.Position
					if math.abs(ecart.Y) < 6 and Vector3.new(ecart.X, 0, ecart.Z).Magnitude < 16 then
						local v = k.AssemblyLinearVelocity
						if v.Magnitude > 8 and v:Dot(ecart) > 0 then -- (il vient vers moi)
							if maintenant > p.esquiveJusqua then
								local s = if ecart:Dot(cote) >= 0 then 1 else -1
								p.decalVoulu = math.clamp(p.decal + s * 6, -7, 7)
								if p.bulle and math.random() < 0.6 then
									p.bulle.Text = REACTIONS[math.random(1, #REACTIONS)]
									task.delay(1.4, function()
										if p.bulle then
											p.bulle.Text = ""
										end
									end)
								end
							end
							p.esquiveJusqua = maintenant + 2.5
						end
					end
				end
				local esquive = maintenant < p.esquiveJusqua
				if not esquive then
					p.decalVoulu = 0
				end
				local vitesseCote = if esquive then 16 else 3
				local d = p.decalVoulu - p.decal
				p.decal += math.clamp(d, -vitesseCote * dt, vitesseCote * dt)
				-- Il avance (un peu moins vite pendant l'esquive), demi-tour au bout
				local avance = if esquive then 0.3 else 1
				p.t += p.sens * p.vitesse * avance * dt / longueur
				if p.t > 1 then
					p.t, p.sens = 1, -1
				elseif p.t < 0 then
					p.t, p.sens = 0, 1
				end
				if p.piste then
					p.piste:AdjustSpeed(if esquive and math.abs(d) > 0.5 then 2.2 else p.vitesse / 5)
				end
				local regard = if esquive and math.abs(d) > 0.5 then cote * math.sign(d) + dir * p.sens * 0.3 else dir * p.sens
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
			for _, r in ipairs(rayons) do
				r.Transparency = lerp(0.955, 1, n) -- plus de rayons de soleil la nuit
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
