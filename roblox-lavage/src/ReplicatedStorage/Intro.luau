--[[ L'HISTOIRE : 20 secondes, seulement à la toute première partie (et quand on veut la revoir dans Album > Options).
     1) un ami en voiture propose le business  2) on achète le camion  3) on comprend le travail
     4) la petite maison devient une villa  5) on rentre à la maison.
     Tout est construit dans le ciel, sur l'écran de ce joueur seulement. ]]
local Players = game:GetService("Players")
local C = require(script.Parent:WaitForChild("Config"))
local Ecran = require(script.Parent:WaitForChild("Ecran"))
local A = require(script.Parent:WaitForChild("Atelier"))
local L = require(script.Parent:WaitForChild("Lavage"))
local P = require(script.Parent:WaitForChild("Personnages"))
local T = require(script.Parent:WaitForChild("Trajet"))
local D = require(script.Parent:WaitForChild("Decor"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local H = { en = nil }
local joueur = Players.LocalPlayer
local function manettes(oui) pcall(function() game:GetService("GuiService").TouchControlsEnabled = oui end) end -- joystick et saut de Roblox (téléphone)
local rgb, M, V = Color3.fromRGB, Enum.Material, Vector3.new
local BLANC, OR, CYAN, NOIR = Color3.new(1, 1, 1), rgb(255, 202, 66), rgb(64, 205, 255), rgb(26, 28, 34)
local MAGASIN, ALLEE, TERRAIN = CFrame.new(9000, 800, 6000), CFrame.new(9000, 800, 9000), CFrame.new(6000, 800, 9000)
local REPOS, SALUT, RIRE, MONTRE, BRAVO, ASSIS = 507766388, 507770239, 507770818, 507770453, 507770677, 2506281703
-- Fin de chaque scène, en secondes
local FINS = { 6.8, 11, 15, 17.8, 20 }
-- Qui parle, quand, et ce qu'il dit
local TEXTES = {
	{ 0.3, "TON AMI", "J'ai une idée de business : laver des voitures !", "ami", RIRE },
	{ 2.7, "TON AMI", "On va directement chez les gens, et ils nous paient.", "ami", MONTRE },
	{ 5, "TOI", "Pourquoi pas ! Mais il nous faut un camion.", "moi", RIRE },
	{ 7, "LE VENDEUR", "Ce camion est parfait, tout le matériel est dedans !", "vendeur", MONTRE },
	{ 9.4, "TOI", "Je le prends !", "moi", BRAVO },
	{ 11.2, "LE TRAVAIL", "Rends chaque voiture toute propre : le client te paie !", "moi", MONTRE },
	{ 15.1, "TON BUT", "Construis un garage de fou et agrandis ta maison !", "ami", BRAVO },
	{ 17.9, "TON AMI", "Allez, on rentre à la maison et on commence !" },
}
-- La maison grandit : quel niveau on montre, et à quel moment de la scène
local MAISONS = { { 0, 1 }, { 0.7, 3 }, { 1.3, 4 }, { 1.9, 6 } }

---------------------------------------------------------------
-- L'ÉCRAN : sous-titres, bandes noires, bouton Passer
---------------------------------------------------------------
local ecran, qui, dit, noir, prix, caches
local function etiquette(y, h, couleur, police)
	local t = Instance.new("TextLabel")
	t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.86, h)
	t.BackgroundTransparency, t.TextScaled, t.TextColor3, t.Text = 1, true, couleur, ""
	t.Font = police or Enum.Font.BuilderSansExtraBold
	local trait = Instance.new("UIStroke")
	trait.Thickness, trait.Color, trait.Parent = 2.5, rgb(10, 12, 18), t
	t.Parent = ecran
	return t
end
local function creerEcran()
	ecran = Instance.new("ScreenGui")
	ecran.Name, ecran.ResetOnSpawn, ecran.DisplayOrder, ecran.Enabled = "EcranHistoire", false, 60, false
	ecran.ScreenInsets, ecran.ClipToDeviceSafeArea = Enum.ScreenInsets.None, false
	for i = 0, 1 do
		local b = Instance.new("Frame")
		b.AnchorPoint, b.Position, b.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, if i == 0 then 0.09 else 0.21)
		b.BackgroundColor3, b.BorderSizePixel, b.Parent = rgb(8, 9, 12), 0, ecran
	end
	qui, dit, prix = etiquette(0.83, 0.052, OR), etiquette(0.91, 0.078, BLANC), etiquette(0.24, 0.13, rgb(120, 235, 130))
	noir = Instance.new("Frame")
	noir.Size, noir.BackgroundColor3, noir.BorderSizePixel, noir.ZIndex, noir.Parent = UDim2.fromScale(1, 1), rgb(8, 9, 12), 0, 5, ecran
	local passer, coin = Instance.new("TextButton"), Instance.new("UICorner")
	passer.Name, passer.Text, passer.TextSize, passer.Font = "Passer", "Passer", 20, Enum.Font.BuilderSansExtraBold
	passer.AnchorPoint, passer.Position, passer.Size = Vector2.new(1, 0), UDim2.new(1, -70, 0, 14), UDim2.fromOffset(130, 44)
	passer.BackgroundColor3, passer.TextColor3, passer.ZIndex, passer.BorderSizePixel = rgb(52, 60, 82), BLANC, 6, 0
	coin.CornerRadius, coin.Parent, passer.Parent = UDim.new(0, 12), passer, ecran
	passer.Activated:Connect(function() H.arreter() end)
	ecran.Parent = joueur:WaitForChild("PlayerGui")
end
-- Tous les autres écrans disparaissent, puis reviennent exactement comme avant
local function cacher(e)
	caches = {}
	local function un(g)
		if g:IsA("ScreenGui") and g ~= ecran and g.Enabled then
			caches[g] = true
			g.Enabled = false
		end
	end
	local gui = joueur.PlayerGui
	for _, g in gui:GetChildren() do un(g) end
	e.ecoute = gui.ChildAdded:Connect(un)
end

---------------------------------------------------------------
-- LA BANDE-SON : la musique dure toute l'histoire, les bruits vont et viennent en douceur
---------------------------------------------------------------
local pistes
local function preparerSons()
	if not pistes then
		pistes = {}
		for nom, r in C.SonsHistoire do
			local s = Instance.new("Sound")
			s.Name, s.SoundId, s.Looped, s.Volume = "Histoire_" .. nom, "rbxassetid://" .. r.id, true, 0
			s.SoundGroup = Ecran.groupe("Machines") -- réglable dans les Options
			if r.debut then
				s.PlaybackRegionsEnabled, s.LoopRegion = true, NumberRange.new(r.debut, r.fin)
			end
			s.Parent = game:GetService("SoundService")
			pistes[nom] = { s = s, r = r, v = 0 }
		end
	end
	local liste = {}
	for _, x in pistes do table.insert(liste, x.s) end
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(liste) end) end)
end
local function melanger(e, n, dt)
	for nom, x in pistes do
		local but = x.r.scenes[n]
		if nom == "jet" and not e.arrose or nom == "mousse" and not e.savonne then but = 0 end
		x.v += (but - x.v) * (1 - math.exp(-(if nom == "jet" then 14 else 5) * dt))
		x.s.Volume = x.v
		if but > 0 and not x.s.IsPlaying then
			x.s:Play()
			if x.r.debut then x.s.TimePosition = x.r.debut end
		elseif but == 0 and x.v < 0.01 and x.s.IsPlaying then
			x.s:Stop()
		end
	end
end
local function taire() -- la musique s'éteint doucement quand le jeu commence
	task.spawn(function()
		for k = 1, 12 do
			if H.en then return end -- l'histoire a été relancée
			for _, x in pistes do
				x.v *= 0.72
				x.s.Volume = x.v
			end
			task.wait(0.1)
		end
		for _, x in pistes do
			x.s:Stop()
			x.v = 0
		end
	end)
end

---------------------------------------------------------------
-- LES PERSONNAGES
---------------------------------------------------------------
local function moi() -- une copie de l'avatar du joueur
	local perso = joueur.Character or joueur.CharacterAdded:Wait()
	local limite = os.clock() + 3
	while not joueur:HasAppearanceLoaded() and os.clock() < limite do task.wait(0.1) end
	perso.Archivable = true
	local m = perso:Clone()
	local h, racine, pied = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("LeftFoot")
	if not (h and racine) then return nil end
	for _, o in m:GetDescendants() do
		if o:IsA("LuaSourceContainer") or o:IsA("BillboardGui") or o:IsA("Sound") or o:IsA("Tool") or o:IsA("ForceField") then
			o:Destroy()
		elseif o:IsA("BasePart") then
			o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.LocalTransparencyModifier = false, false, false, false, 0
		end
	end
	h.DisplayDistanceType, h.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, false
	racine.Anchored = true
	local haut = if pied then racine.Position.Y - pied.Position.Y + pied.Size.Y / 2 else 3
	m:SetAttribute("haut", if haut > 1 and haut < 6 then haut else 3)
	return m
end
-- Dans la voiture, chaque avatar s'assoit à SA hauteur (chat, tout petit, géant...) : on mesure le bas de son corps une fois assis
local SIEGE = 2.85
local function asseoir(e, nom, m, racine)
	local bas = m:FindFirstChild("LowerTorso") or m:FindFirstChild("Torso")
	if not bas then return 3.55 end
	if not e.assis[nom] then
		e.assis[nom] = { t = e.t }
		-- trop large ou trop grand pour le siège : on le réduit un peu, dans la voiture seulement
		local buste = m:FindFirstChild("UpperTorso") or bas
		local taille = math.clamp(math.min(2.5 / buste.Size.X, 3.6 / m:GetAttribute("haut")), 0.45, 1)
		if taille < 1 then
			pcall(function()
				local vraie = m:GetScale()
				m:ScaleTo(vraie * taille)
				e.assis[nom].vraie = vraie
			end)
		end
	end
	local a = e.assis[nom]
	if not a.y or e.t - a.t < 0.8 then -- le temps que la pose assise s'installe (l'écran sort à peine du noir)
		local c = bas.CFrame
		local demi = (math.abs(c.RightVector.Y) * bas.Size.X + math.abs(c.UpVector.Y) * bas.Size.Y + math.abs(c.LookVector.Y) * bas.Size.Z) / 2
		a.y = math.clamp(SIEGE - 0.12 + racine.Position.Y - (c.Position.Y - demi), 2.9, 8)
	end
	return a.y
end
local function placer(e, nom, cf, assis)
	local m = e.gens[nom]
	if not m then return end -- pas encore prêt : l'histoire continue sans lui
	local racine = m:FindFirstChild("HumanoidRootPart")
	if m.Parent ~= e.dossier then m.Parent = e.dossier end
	if not assis and e.assis[nom] then -- il descend de voiture : il reprend sa vraie taille
		local vraie = e.assis[nom].vraie
		if vraie then pcall(function() m:ScaleTo(vraie) end) end
		e.assis[nom] = nil
	end
	racine.CFrame = cf * CFrame.new(0, if assis then asseoir(e, nom, m, racine) else m:GetAttribute("haut"), 0)
	local pose = if assis then ASSIS else REPOS
	if e.poses[nom] ~= pose then
		e.poses[nom] = pose
		if e.pistes[nom] then e.pistes[nom]:Stop(0.2) end
		e.pistes[nom] = P.jouer(m, pose, true)
	end
end
local function ranger(e)
	local lance = e.lance
	if lance then -- on pose la lance : les bras redeviennent libres
		for _, ik in lance.iks do ik:Destroy() end
		if lance.piste then lance.piste:Stop(0) end
		e.lance = nil
	end
	for nom, m in e.gens do
		m.Parent, e.poses[nom] = nil, nil
	end
end

---------------------------------------------------------------
-- LES DÉCORS
---------------------------------------------------------------
local function poseur(parent, cf, liste)
	return function(l, h, p, x, y, z, couleur, matiere, forme, tour)
		local ici = cf * CFrame.new(x, y, z) * (tour or CFrame.identity)
		local b = A.bloc(parent, V(l, h, p), ici, couleur, matiere or M.SmoothPlastic, forme)
		b.CanCollide, b.CanQuery = false, false
		if liste then table.insert(liste, b) end
		return b
	end
end
-- Un cabriolet rouge : sans toit, on voit bien les deux amis
local function cabriolet(e)
	local ici = T.ICI
	local vus = {}
	local p = poseur(e.scene, ici, vus)
	local rouge, cuir = rgb(206, 44, 40), rgb(232, 214, 184)
	p(6.4, 1.3, 15, 0, 1.75, 0, rouge).Reflectance = 0.12
	p(6.2, 0.5, 5.2, 0, 2.62, 4.7, rouge, nil, nil, CFrame.Angles(math.rad(4), 0, 0)).Reflectance = 0.12
	p(6.2, 0.7, 3.4, 0, 2.65, -5.6, rouge).Reflectance = 0.12
	for _, s in { -1, 1 } do
		p(0.4, 1, 6.2, s * 3, 2.8, -0.9, rouge).Reflectance = 0.12
		p(0.06, 0.14, 0.9, s * 3.23, 2.8, -1.6, rgb(210, 214, 220), M.Metal)
		p(1.3, 0.55, 0.2, s * 2.2, 2.1, 7.5, rgb(255, 250, 226), M.Neon)
		p(1.3, 0.4, 0.2, s * 2.2, 2.2, -7.5, rgb(220, 30, 30), M.Neon)
		p(0.18, 1.6, 0.18, s * 2.85, 3.75, 2, NOIR, nil, nil, CFrame.Angles(math.rad(-24), 0, 0))
		p(0.7, 0.45, 0.3, s * 3.5, 3.4, 1.9, rouge)
		p(2.1, 0.5, 2, s * 1.45, 2.6, -1.1, cuir, M.Fabric)
		p(2.1, 2.1, 0.5, s * 1.45, 3.5, -2.2, cuir, M.Fabric, nil, CFrame.Angles(math.rad(10), 0, 0))
		p(1.1, 0.7, 0.4, s * 1.45, 4.8, -2.45, cuir, M.Fabric)
		for _, z in { 4.6, -4.6 } do
			p(0.8, 2.5, 2.5, s * 3, 1.25, z, rgb(24, 24, 26), M.Rubber, "Cylinder")
			p(0.86, 1.5, 1.5, s * 3, 1.25, z, rgb(196, 202, 210), M.Metal, "Cylinder")
		end
	end
	p(5.7, 1.5, 0.08, 0, 3.8, 1.95, rgb(190, 220, 232), M.Glass, nil, CFrame.Angles(math.rad(-24), 0, 0)).Transparency = 0.78
	p(5.9, 0.16, 0.18, 0, 4.5, 1.66, NOIR)
	p(5.6, 0.7, 0.8, 0, 3, 1.5, NOIR)
	p(0.16, 1.3, 1.3, -1.45, 3.4, 0.75, rgb(44, 46, 52), nil, "Cylinder", CFrame.Angles(0, math.pi / 2, math.rad(20)))
	p(3, 0.5, 0.12, 0, 1.75, 7.52, NOIR)
	p(6.5, 0.3, 0.5, 0, 1.2, 7.5, rgb(196, 202, 210), M.Metal)
	for _, b in vus do -- la voiture avance dans la rue
		table.insert(e.route.defile, b)
		table.insert(e.route.places, ici:ToObjectSpace(b.CFrame))
	end
end
-- Une boule qui ne sert qu'à l'image : mousse, éclaboussure, nuage
local function boule(e, d, cf, couleur, vue)
	local b = A.bloc(e.scene, V(d, d, d), cf, couleur, M.SmoothPlastic, "Ball")
	b.CanCollide, b.CanQuery, b.CastShadow, b.Transparency = false, false, false, vue or 0
	return b
end
---------------------------------------------------------------
-- LA LANCE HAUTE PRESSION : tenue dans la main du joueur, reliée à sa machine par un tuyau
---------------------------------------------------------------
local PLACE_LAVEUR, BOUT = V(8.9, 0, -0.4), 2.75 -- où il se tient ; longueur de la lance, de la main à la buse
local TENIR = 507768375 -- animation officielle de Roblox : le bras tendu qui tient un objet
local NOIR_MAT, FILETS, ANNEAUX = rgb(24, 25, 29), 9, 12
local LE_LONG = CFrame.Angles(0, math.pi / 2, 0) -- cylindre dans le sens de la lance
local function creerLance(e)
	local dossier = Instance.new("Folder")
	dossier.Name, dossier.Parent = "Lance", e.scene
	local l = { pieces = {}, filets = {}, anneaux = {}, iks = {}, dossier = dossier }
	local function morceau(x, y, z, cf, couleur, matiere, forme)
		local p = A.bloc(dossier, V(x, y, z), ALLEE, couleur, matiere, forme)
		p.CanCollide, p.CanQuery = false, false
		table.insert(l.pieces, { p = p, cf = cf, taille = p.Size })
		return p
	end
	morceau(0.22, 0.62, 0.3, CFrame.new(0, -0.1, 0.05) * CFrame.Angles(0.3, 0, 0), NOIR_MAT, M.SmoothPlastic) -- poignée
	morceau(0.3, 0.34, 0.95, CFrame.new(0, 0.26, -0.22), rgb(245, 196, 40), M.SmoothPlastic) -- corps du pistolet
	morceau(0.08, 0.24, 0.08, CFrame.new(0, 0, -0.24), NOIR_MAT, M.SmoothPlastic) -- gâchette
	morceau(0.62, 0.26, 0.26, CFrame.new(0, 0.26, -0.98) * LE_LONG, NOIR_MAT, M.Rubber, "Cylinder") -- poignée avant
	morceau(1.4, 0.17, 0.17, CFrame.new(0, 0.26, -1.9) * LE_LONG, rgb(112, 118, 128), M.Metal, "Cylinder") -- tube
	morceau(0.3, 0.28, 0.28, CFrame.new(0, 0.26, -BOUT + 0.1) * LE_LONG, rgb(40, 170, 84), M.SmoothPlastic, "Cylinder") -- buse
	for k = 1, FILETS do
		local f = A.bloc(dossier, V(1, 0.05, 0.05), ALLEE, rgb(226, 243, 255), M.Neon, "Cylinder")
		f.Transparency, f.CanCollide, f.CanQuery, f.CastShadow = 1, false, false, false
		l.filets[k] = f
	end
	for k = 1, ANNEAUX do
		local a = A.bloc(dossier, V(1, 0.17, 0.17), ALLEE, NOIR_MAT, M.Rubber, "Cylinder")
		a.CanCollide, a.CanQuery = false, false
		l.anneaux[k] = a
	end
	-- La machine, posée derrière lui
	l.machine = ALLEE * V(9.4, 0.9, -4.4)
	require(script.Parent:WaitForChild("Objets")).creer(dossier, "jet", 2, ALLEE * CFrame.new(9.4, 0, -4.4) * CFrame.Angles(0, -0.6, 0), 1)
	-- La brume : au bout de la buse, et là où l'eau frappe
	local function brume(taille, vitesse, vie, angle)
		local socle = A.bloc(dossier, V(0.2, 0.2, 0.2), ALLEE, BLANC)
		socle.Transparency, socle.CanCollide, socle.CanQuery = 1, false, false
		local b = Instance.new("ParticleEmitter")
		b.Texture, b.LightInfluence, b.Enabled, b.Rate = "rbxasset://textures/particles/smoke_main.dds", 0.6, false, 70
		b.Size, b.Transparency = NumberSequence.new(taille * 0.3, taille), NumberSequence.new(0.6, 1)
		b.Speed, b.Lifetime, b.SpreadAngle = NumberRange.new(vitesse * 0.6, vitesse), NumberRange.new(vie * 0.6, vie), Vector2.new(angle, angle)
		b.EmissionDirection, b.Acceleration = Enum.NormalId.Front, V(0, -7, 0)
		b.Parent = socle
		return { socle = socle, b = b }
	end
	l.sortie, l.choc = brume(0.9, 26, 0.2, 5), brume(2.2, 7, 0.55, 65)
	e.lance = l
end
-- À chaque image : la lance suit la vraie main, et l'eau part de la buse
local function arroser(e, vers, actif, mousse, t)
	local l, m = e.lance, e.gens.moi
	local corps = e.duo.moi
	local main = m and m.Parent and (m:FindFirstChild("RightHand") or m:FindFirstChild("Right Arm"))
	local haut = if m then m:GetAttribute("haut") else 3
	local taille = math.clamp(haut / 3, 0.5, 1.35)
	if main and l.porteur ~= m then
		l.porteur = m
		local piste = P.jouer(m, TENIR, true)
		if piste then pcall(function() piste.Priority = Enum.AnimationPriority.Action2 end) end
		l.piste = piste
		local function tenir(cote) -- la main droite sur la poignée, la gauche à l'avant de la lance
			local mainIci, bras = m:FindFirstChild(cote .. "Hand"), m:FindFirstChild(cote .. "UpperArm")
			if not (mainIci and bras) then return nil end
			local prise = A.bloc(l.dossier, V(0.1, 0.1, 0.1), ALLEE, BLANC)
			prise.Transparency, prise.CanCollide, prise.CanQuery = 1, false, false
			local ok, ik = pcall(function()
				local ik = Instance.new("IKControl")
				ik.Name, ik.Type, ik.SmoothTime = "Tenir" .. cote, Enum.IKControlType.Position, 0
				ik.ChainRoot, ik.EndEffector, ik.Target = bras, mainIci, prise
				ik.Parent = m:FindFirstChildOfClass("Humanoid")
				return ik
			end)
			if ok then table.insert(l.iks, ik) end
			return prise
		end
		l.droite, l.gauche = tenir("Right"), tenir("Left")
	end
	if l.droite then l.droite.CFrame = corps * CFrame.new(0.55 * taille, haut * 1.12, -0.75 * taille) end
	local ici = if main then main.Position else (corps * CFrame.new(0.9, haut * 1.1, -0.9)).Position
	if main and main.Name == "Right Arm" then ici = (main.CFrame * CFrame.new(0, -main.Size.Y / 2, 0)).Position end
	local place = CFrame.lookAt(ici, vers)
	for _, x in l.pieces do
		x.p.Size = x.taille * taille
		x.p.CFrame = place * CFrame.new(x.cf.Position * taille) * x.cf.Rotation
	end
	if l.gauche then l.gauche.CFrame = place * CFrame.new(0, 0.12 * taille, -0.75 * taille) end
	-- Le tuyau : de la poignée au sol, puis jusqu'à la machine
	local a, d = (place * CFrame.new(0, -0.4 * taille, 0.15)).Position, l.machine
	local b, c = a + V(0.6, -a.Y + ALLEE.Position.Y - 0.6, 0), V(a.X + 1.6, ALLEE.Position.Y - 0.5, d.Z + 1)
	local avant = a
	for k, anneau in l.anneaux do
		local s = k / ANNEAUX
		local q = a * (1 - s) ^ 3 + b * 3 * s * (1 - s) ^ 2 + c * 3 * s * s * (1 - s) + d * s ^ 3
		q = V(q.X, math.max(q.Y, ALLEE.Position.Y + 0.1), q.Z)
		anneau.Size = V((q - avant).Magnitude + 0.08, 0.17, 0.17)
		anneau.CFrame = CFrame.lookAt((avant + q) / 2, q) * LE_LONG
		avant = q
	end
	-- L'eau : des filets très fins qui s'ouvrent en éventail, et tremblent un peu
	local buse = (place * CFrame.new(0, 0.26 * taille, -BOUT * taille)).Position
	local vise = CFrame.lookAt(buse, vers)
	for k, f in l.filets do
		if actif then
			local ecart = (k - (FILETS + 1) / 2) / FILETS
			local bout = vers + vise.UpVector * (ecart * 2.1 + math.sin(t * 47 + k * 2.1) * 0.07) + vise.RightVector * math.sin(t * 39 + k * 1.7) * 0.12
			local gros = if mousse then 0.15 else 0.075 + k % 3 * 0.02
			f.Size = V((bout - buse).Magnitude, gros, gros)
			f.CFrame = CFrame.lookAt((buse + bout) / 2, bout) * LE_LONG
			f.Color = if mousse then BLANC else rgb(176, 220, 255)
		end
		f.Transparency = if actif then 0.15 + k % 3 * 0.15 else 1
	end
	l.sortie.socle.CFrame, l.choc.socle.CFrame = vise, CFrame.lookAt(vers, buse)
	l.sortie.b.Enabled, l.choc.b.Enabled = actif, actif
end

local SCENES = {
	function(e) -- 1) en voiture avec l'ami
		T.decor(e.route, "")
		cabriolet(e)
		e.duo = { ami = CFrame.new(-1.45, 0, -1.2) * CFrame.Angles(0, math.pi, 0), moi = CFrame.new(1.45, 0, -1.2) * CFrame.Angles(0, math.pi, 0) }
	end,
	function(e) -- 2) chez le vendeur : l'arrière du camion est ouvert, on voit tout le matériel
		local p = poseur(e.scene, MAGASIN)
		p(130, 1, 100, 0, -0.5, 0, rgb(206, 208, 212), M.Concrete).Reflectance = 0.06
		p(130, 30, 1, 0, 15, -30, rgb(236, 238, 242), M.Plaster)
		p(130, 3, 0.4, 0, 3.4, -29.4, rgb(24, 120, 220))
		p(130, 0.8, 0.5, 0, 0.4, -29.4, rgb(60, 64, 72))
		for _, s in { -1, 1 } do p(1, 30, 100, s * 58, 15, 0, rgb(226, 229, 234), M.Plaster) end
		p(130, 1, 40, 0, 27, -12, rgb(70, 74, 82), M.Metal)
		for k = -3, 3 do
			p(1.2, 0.3, 30, k * 14, 26.2, -12, BLANC, M.Neon)
			p(0.8, 26, 0.8, k * 18 + 9, 13, -29, rgb(196, 200, 206), M.Metal)
		end
		for _, b in e.scene:GetChildren() do b.CastShadow = false end -- murs et toit sans ombre : le garage reste clair du début à la fin
		local enseigne = p(20, 3.6, 0.6, -27, 16.5, -28, rgb(24, 120, 220))
		D.ecriteau(enseigne, Enum.NormalId.Back, "CAMIONS À VENDRE", BLANC)
		T.alleger(T.copier(workspace.Bases:FindFirstChild("Camion" .. joueur.UserId), MAGASIN * CFrame.new(-4.5, 0, -11) * CFrame.Angles(0, math.rad(196), 0), e.scene))
		if A.estPret("fourgonnette") then
			A.vehicule(e.scene, "fourgonnette", rgb(230, 178, 60), MAGASIN * CFrame.new(-26, 0, -17) * CFrame.Angles(0, math.rad(28), 0), false, true)
			A.vehicule(e.scene, "fourgonnette", rgb(52, 120, 190), MAGASIN * CFrame.new(19, 0, -20) * CFrame.Angles(0, math.rad(-24), 0), false, true)
		end
		e.duo = {
			vendeur = CFrame.lookAt(MAGASIN * V(-8.6, 0, 3.6), MAGASIN * V(1, 0, 9)),
			moi = CFrame.lookAt(MAGASIN * V(3.6, 0, 4.4), MAGASIN * V(-5, 0, 7)),
			ami = CFrame.lookAt(MAGASIN * V(7.2, 0, 3.2), MAGASIN * V(-3, 0, 7.5)),
		}
	end,
	function(e) -- 3) le travail : boue, puis mousse, puis rinçage
		local p = poseur(e.scene, ALLEE)
		p(900, 1, 900, 0, -0.55, 0, rgb(92, 128, 62), M.Grass)
		p(26, 0.5, 70, -1, -0.24, 14, rgb(196, 192, 184), M.Pavement)
		for k = -2, 2 do T.maison(e.scene, ALLEE * CFrame.new(k * 37 + 4, 0, -19 - k % 2 * 3), (k + 2) * 2 + 1) end
		for k, x in { -21, 18, 33, -36 } do A.arbre(e.scene, ALLEE * CFrame.new(x, 0, -8 - k % 2 * 3), 8 + k % 3, k * 7 + 3, rgb(84, 128, 56)) end
		for _, s in { -1, 1 } do
			for k = 0, 9 do p(3, 2.6, 2.6, s * 14.6 - 1, 1, k * 2.5 - 8, rgb(78, 122, 54):Lerp(rgb(120, 160, 70), k % 3 * 0.15), M.LeafyGrass, "Ball") end
		end
		local style = if A.estPret("citadine") then "citadine" else "camion"
		e.style, e.sol = style, ALLEE * CFrame.new(-2, 0, 0) * CFrame.Angles(0, math.rad(25), 0)
		local auto = A.vehicule(e.scene, style, rgb(230, 60, 52), e.sol, true)
		e.peintes = {}
		for _, b in auto:GetChildren() do
			if b.Name == "peinture" then table.insert(e.peintes, b) end
		end
		e.boue, e.plaques, e.mousse, e.gouttes = Instance.new("Folder"), {}, {}, {}
		if style == "citadine" then
			L.salir(e.boue, style, e.sol, 1)
			for k, q in L.points(style, e.sol) do
				if k % 3 == 0 and q.libre > 0.4 then
					local d = 0.9 + q.h1 * 0.7
					local b = boule(e, d, q.base * CFrame.new(-d * 0.22, 0, 0), rgb(250, 252, 255), 1)
					table.insert(e.mousse, { p = b, z = q.loc.Z, d = d })
				end
			end
		end
		e.boue.Parent = e.scene
		for _, b in e.boue:GetChildren() do table.insert(e.plaques, { p = b, z = e.sol:PointToObjectSpace(b.Position).Z }) end
		creerLance(e)
		for k = 1, 16 do table.insert(e.gouttes, boule(e, 0.1 + k % 4 * 0.05, ALLEE, rgb(226, 244, 255), 1)) end
		e.duo = {
			moi = CFrame.lookAt(ALLEE * PLACE_LAVEUR, ALLEE * V(-1, 0, 4)),
			ami = CFrame.lookAt(ALLEE * V(12.2, 0, -2.4), ALLEE * V(4, 0, 9)),
		}
	end,
	function(e) -- 4) le but : la petite maison devient une villa
		local p = poseur(e.scene, TERRAIN)
		p(900, 1, 900, 0, -0.55, 0, rgb(92, 128, 62), M.Grass)
		p(16, 0.5, 60, -8, -0.24, 30, rgb(206, 200, 188), M.Pavement)
		p(60, 0.5, 9, 0, -0.22, 5, rgb(206, 200, 188), M.Pavement)
		for k, x in { -34, 34, -50, 50 } do A.arbre(e.scene, TERRAIN * CFrame.new(x, 0, -14 - k * 3), 11, k * 5 + 2, rgb(84, 128, 56)) end
		for _, s in { -1, 1 } do
			for k = 0, 8 do p(3.4, 2.8, 2.8, s * 27, 1, k * 2.8, rgb(78, 122, 54):Lerp(rgb(120, 160, 70), k % 3 * 0.15), M.LeafyGrass, "Ball") end
		end
		for _, k in { -3, -2, 2, 3 } do T.maison(e.scene, TERRAIN * CFrame.new(k * 37 + (if k < 0 then 12 else -12), 0, -16 - k % 2 * 4), k + 4) end -- les voisins
		e.logis, e.vu, e.nuage = {}, 0, {}
		for i, m in MAISONS do
			local f = Instance.new("Folder")
			D.logis(f, TERRAIN, m[2])
			if i == #MAISONS and A.estPret("citadine") then A.vehicule(f, "citadine", rgb(24, 26, 32), TERRAIN * CFrame.new(-8, 0.05, 15) * CFrame.Angles(0, math.rad(20), 0), true) end
			e.logis[i] = { f = T.alleger(f), pieces = {} }
			for _, b in f:GetDescendants() do
				if b:IsA("BasePart") then table.insert(e.logis[i].pieces, { p = b, taille = b.Size, cf = TERRAIN:ToObjectSpace(b.CFrame) }) end
			end
		end
		for k = 1, 22 do -- la poussière, au ras du sol
			table.insert(e.nuage, { p = boule(e, 1, TERRAIN, rgb(236, 226, 206), 1), x = (k - 11.5) * 2.1, z = 3 + k % 3 * 1.6 })
		end
		e.duo = {
			moi = CFrame.lookAt(TERRAIN * V(8, 0, 21), TERRAIN * V(2, 0, 0)),
			ami = CFrame.lookAt(TERRAIN * V(12, 0, 20), TERRAIN * V(4, 0, 0)),
		}
	end,
	function(e) -- 5) le vrai camion du joueur roule vers la maison
		T.jouer({ camion = workspace.Bases:FindFirstChild("Camion" .. joueur.UserId), portes = false, lieu = "Ma base", son = e.son })
	end,
}

local function changerScene(e, n)
	e.n = n
	ranger(e)
	T.ranger(e.route)
	for _, l in e.logis or {} do l.f:Destroy() end
	e.scene:Destroy()
	e.scene = Instance.new("Folder")
	e.scene.Name, e.duo = "Scene", {}
	SCENES[n](e)
	e.scene.Parent = e.dossier
	if n == 1 then e.son("demarrage", 0.35, 1.1)
	elseif n == 2 then e.son("portiere", 0.55)
	elseif n == 3 then e.son("seau", 0.5)
	elseif n == 4 then e.son("passage", 0.35) end
end

-- son(nom, volume, vitesse) ; fini() quand l'histoire se termine ou qu'on la passe
function H.jouer(son, fini)
	if H.en then return end
	joueur = Players.LocalPlayer
	if not ecran then creerEcran() end
	local e = { son = son, fini = fini, t = -1, n = 0, texte = 0, gens = {}, assis = {}, poses = {}, pistes = {}, scene = Instance.new("Folder"), dossier = Instance.new("Folder"), debut = os.clock() }
	e.route = { dossier = Instance.new("Folder"), defile = {}, places = {}, cadres = {} }
	e.dossier.Name = "Histoire"
	e.dossier.Parent = workspace
	H.en = e
	qui.Text, dit.Text, prix.Text, noir.BackgroundTransparency = "", "", "", 0
	ecran.Enabled = true
	cacher(e)
	manettes(false)
	preparerSons()
	local reste = 3
	for nom, f in { moi = moi, ami = function() return P.creer(212, false) end, vendeur = function() return P.creer(77, true) end } do
		task.spawn(function()
			local ok, m = pcall(f)
			if ok and m then
				if H.en == e then
					e.gens[nom] = m
					pcall(function() game:GetService("ContentProvider"):PreloadAsync({ m }) end) -- vêtements et textures : jamais d'avatar gris
				else
					m:Destroy()
				end
			end
			reste -= 1
			if reste == 0 then e.pret = true end
		end)
	end
end
function H.arreter()
	local e = H.en
	if not e then return end
	H.en = nil
	T.arreter()
	T.ranger(e.route)
	for _, l in e.logis or {} do l.f:Destroy() end
	e.ecoute:Disconnect()
	for _, m in e.gens do m:Destroy() end
	e.scene:Destroy()
	e.dossier:Destroy()
	for g in caches do g.Enabled = true end
	ecran.Enabled = false
	manettes(true)
	taire()
	require(script.Parent:WaitForChild("Guide")).debut = nil -- le but du jeu se réaffiche en arrivant à la maison
	e.fini()
end

local function doux(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end
local function voir(oeil, but) return CFrame.lookAt(oeil, but) end

-- À chaque image. Renvoie où mettre la caméra, ou nil quand c'est fini.
function H.image(dt)
	local e = H.en
	if not e then return nil end
	if e.t < 0 then -- on attend les personnages et leurs vêtements, 6 secondes au plus
		if not e.pret and os.clock() - e.debut < 6 then return e.vue or workspace.CurrentCamera.CFrame end
		e.t = 0
	else
		e.t += math.min(dt, 0.1)
	end
	local t = e.t
	if t >= FINS[#FINS] then
		H.arreter()
		return nil
	end
	local n = 1
	while t >= FINS[n] do n += 1 end
	if n ~= e.n then
		local ok, erreur = pcall(changerScene, e, n)
		if not ok then
			warn("Histoire arrêtée : " .. tostring(erreur))
			H.arreter()
			return nil
		end
	end
	if n == 1 then T.avancer(e.route, t * 30) end
	melanger(e, n, math.min(dt, 0.1))
	for nom, cf in e.duo do placer(e, nom, if n == 1 then e.route.ici * cf else cf, n == 1) end
	-- Les sous-titres, et le geste de celui qui parle
	local suivant = TEXTES[e.texte + 1]
	if suivant and t >= suivant[1] then
		e.texte += 1
		qui.Text, dit.Text = suivant[2], suivant[3]
		e.son("bulle", 0.45, if suivant[4] == "moi" then 1.2 else 0.95)
		local m = suivant[4] and e.gens[suivant[4]]
		if m and m.Parent and n > 1 and not (n == 3 and suivant[4] == "moi") then P.jouer(m, suivant[5], false) end -- assis dans la voiture, ou la lance à la main, on ne gesticule pas
		if e.texte == 5 then e.son("argent", 0.6) end
	end
	-- Un court passage au noir entre deux scènes
	local debut = if n == 1 then 0 else FINS[n - 1]
	noir.BackgroundTransparency = math.clamp(math.min((t - debut) / 0.3, (FINS[n] - t) / 0.25), 0, 1)
	local a = (t - debut) / (FINS[n] - debut)
	prix.Text = ""
	if n == 1 then
		local saut = math.sin(t * 15) * 0.02
		local b = doux((t - 4.6) / 0.9) -- d'abord l'ami, puis le joueur quand il répond
		e.vue = e.route.ici * voir(V(1.8 - 1.6 * doux(a), 6 + saut, 7.4 - 1.6 * doux(a)), V(-0.7 + 1.2 * b, 5 + saut, -1.2))
	elseif n == 2 then
		if t > 9.4 then prix.Text = "VENDU !" end
		e.vue = MAGASIN * voir(V(3.5 - 2.5 * doux(a), 6.4, 19.5 - 2.3 * doux(a)), V(-1, 3.3, -3))
	elseif n == 3 then
		local demi = Formes[e.style].L / 2 + 0.8
		local passe = t - debut
		local savon, lave = math.clamp((passe - 0.4) / 0.9, 0, 1), math.clamp((passe - 1.5) / 1.5, 0, 1)
		e.savonne, e.arrose = savon > 0 and lave < 0.3, lave > 0 and lave < 1
		local fs, front = demi - 2 * demi * savon, demi - 2 * demi * lave
		for i = #e.plaques, 1, -1 do
			if e.plaques[i].z > front then
				e.plaques[i].p:Destroy()
				table.remove(e.plaques, i)
			end
		end
		for _, m in e.mousse do m.p.Transparency = if m.z > front or m.z < fs then 1 else 0.06 end
		for _, b in e.peintes do b.Color = rgb(230, 60, 52):Lerp(rgb(112, 92, 68), 0.75 * (1 - lave)) end -- terne et sale, puis éclatante
		-- La mousse d'abord, puis l'eau : le même geste, de l'avant à l'arrière, avec un petit va-et-vient de haut en bas
		local mousse = savon > 0 and savon < 1
		local actif = mousse or lave > 0 and lave < 1
		local vers = e.sol * V(2.6, 2.7 + math.sin(passe * 8) * 0.9, if lave > 0 then front else fs)
		local vise = ALLEE:PointToObjectSpace(vers)
		e.duo.moi = CFrame.lookAt(ALLEE * PLACE_LAVEUR, ALLEE * V(vise.X, 0, vise.Z)) -- il tourne avec sa lance
		arroser(e, vers, actif, mousse, t)
		if lave >= 1 then
			prix.Text = "+50 $"
			if not e.paye then
				e.paye = true
				e.son("argent", 0.6)
				e.son("ding", 0.4)
			end
		end
		for k, g in e.gouttes do
			local v = (t * 2.6 + k * 0.37) % 1
			g.Transparency = if actif then 0.25 + v * 0.7 else 1
			g.CFrame = CFrame.new(vers + V(math.sin(k * 2.4) * v * 1.8 + v * 1.4, v * 2.6 - v * v * 3.8 + 0.1, math.cos(k * 2.4) * v * 1.8))
		end
		e.vue = ALLEE * voir(V(6.6 - 2 * doux(a), 4.7, 10.4 - 0.8 * doux(a)), V(4.4, 2.6, -0.5)) -- de profil : on voit bien la lance et le jet
	elseif n == 4 then
		local passe, k = t - debut, 0
		for i, m in MAISONS do if passe >= m[1] then k = i end end
		if k ~= e.vu then
			if e.logis[e.vu] then e.logis[e.vu].f.Parent = nil end
			e.logis[k].f.Parent = e.scene
			if e.vu > 0 then
				e.son("etape", 0.5, 0.8 + k * 0.12) -- un ton plus haut à chaque maison
				if k == #MAISONS then e.son("bravo", 0.45) end
			end
			e.vu, e.change = k, t
			e.pousse = k > 1
		end
		if e.pousse then -- la nouvelle maison sort du sol en rebondissant
			local v = math.min(1, (t - e.change) / 0.32)
			local grand = if v >= 1 then 1 else 0.7 + 0.3 * v + math.sin(v * math.pi) * 0.12
			for _, b in e.logis[k].pieces do
				b.p.Size, b.p.CFrame = b.taille * grand, TERRAIN * (b.cf.Rotation + b.cf.Position * grand)
			end
			e.pousse = v < 1
		end
		local v = if k > 1 then math.min(1, (t - e.change) / 0.5) else 1
		for i, g in e.nuage do
			local d = 1.6 + v * 2 + i % 3 * 0.5
			g.p.Transparency = 0.2 + v * 0.8
			g.p.Size = V(d, d * 0.7, d)
			g.p.CFrame = TERRAIN * CFrame.new(g.x * (1 + v * 0.3), 0.6 + v * 1.4, g.z + v * 3)
		end
		e.vue = TERRAIN * voir(V(2 + 6 * a, 7 + 4 * doux(a), 42 + 8 * doux(a)), V(0, 5.5 + 3 * doux(a), 0))
	else
		e.vue = T.image(math.min(dt, 0.1))
	end
	return e.vue
end

return H
