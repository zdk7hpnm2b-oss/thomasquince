--[[ L'HISTOIRE : 20 secondes, seulement à la toute première partie (et quand on veut la revoir dans Album > Options).
     1) un ami en voiture propose le business  2) on achète le camion  3) on comprend le travail  4) on rentre à la maison.
     Tout est construit dans le ciel, sur l'écran de ce joueur seulement. ]]
local Players = game:GetService("Players")
local A = require(script.Parent:WaitForChild("Atelier"))
local L = require(script.Parent:WaitForChild("Lavage"))
local P = require(script.Parent:WaitForChild("Personnages"))
local T = require(script.Parent:WaitForChild("Trajet"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local H = { en = nil }
local joueur = Players.LocalPlayer
local rgb, M, V = Color3.fromRGB, Enum.Material, Vector3.new
local BLANC, OR, CYAN, NOIR = Color3.new(1, 1, 1), rgb(255, 202, 66), rgb(64, 205, 255), rgb(26, 28, 34)
local MAGASIN, ALLEE = CFrame.new(9000, 800, 6000), CFrame.new(9000, 800, 9000)
local REPOS, SALUT, RIRE, MONTRE, BRAVO, ASSIS = 507766388, 507770239, 507770818, 507770453, 507770677, 2506281703
-- Fin de chaque scène, en secondes
local FINS = { 7.4, 12.6, 17, 20 }
-- Qui parle, quand, et ce qu'il dit
local TEXTES = {
	{ 0.3, "TON AMI", "J'ai une idée de business : laver des voitures !", "ami", RIRE },
	{ 3, "TON AMI", "On va directement chez les gens, et ils nous paient.", "ami", MONTRE },
	{ 5.5, "TOI", "Pourquoi pas ! Mais il nous faut un camion.", "moi", RIRE },
	{ 7.7, "LE VENDEUR", "Ce camion est parfait, tout le matériel est dedans !", "vendeur", MONTRE },
	{ 10.4, "TOI", "Je le prends !", "moi", BRAVO },
	{ 12.8, "LE TRAVAIL", "Rends chaque voiture toute propre : le client te paie !", "moi", MONTRE },
	{ 15, "TON BUT", "Améliore ton matériel et agrandis ta maison !", "ami", BRAVO },
	{ 17.2, "TON AMI", "Allez, on rentre à la maison et on commence !" },
}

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
local function placer(e, nom, cf, assis)
	local m = e.gens[nom]
	if not m then return end -- pas encore prêt : l'histoire continue sans lui
	m:FindFirstChild("HumanoidRootPart").CFrame = cf * CFrame.new(0, if assis then 0 else m:GetAttribute("haut"), 0)
	if m.Parent ~= e.dossier then m.Parent = e.dossier end
	local pose = if assis then ASSIS else REPOS
	if e.poses[nom] ~= pose then
		e.poses[nom] = pose
		if e.pistes[nom] then e.pistes[nom]:Stop(0.2) end
		e.pistes[nom] = P.jouer(m, pose, true)
	end
end
local function ranger(e)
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
	local p = poseur(e.scene, ici)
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
end
local SCENES = {
	function(e) -- 1) en voiture avec l'ami
		T.decor(e.route, "")
		e.route.dossier.Parent = e.scene
		cabriolet(e)
		e.duo = { ami = CFrame.new(-1.45, 3.55, -1.2) * CFrame.Angles(0, math.pi, 0), moi = CFrame.new(1.45, 3.55, -1.2) * CFrame.Angles(0, math.pi, 0) }
	end,
	function(e) -- 2) chez le vendeur de camions
		local p = poseur(e.scene, MAGASIN)
		p(240, 1, 120, 0, -0.5, 0, rgb(214, 218, 224)).Reflectance = 0.12
		p(240, 44, 1, 0, 22, -24, rgb(236, 238, 242))
		p(240, 3, 1.2, 0, 3, -23.8, rgb(24, 120, 220))
		for k = -2, 2 do p(1, 0.4, 40, k * 16, 26, -2, BLANC, M.Neon) end
		local enseigne = p(30, 5.4, 0.6, -4, 15, -23, rgb(24, 120, 220))
		local g, t = Instance.new("SurfaceGui"), Instance.new("TextLabel")
		g.Face, g.SizingMode, g.PixelsPerStud, g.Parent = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, enseigne
		t.Size, t.BackgroundTransparency, t.TextScaled, t.Font, t.TextColor3, t.Text = UDim2.fromScale(1, 1), 1, true, Enum.Font.BuilderSansExtraBold, BLANC, "CAMIONS À VENDRE"
		t.Parent = g
		A.vehicule(e.scene, "camion", rgb(244, 244, 240), MAGASIN * CFrame.new(-7, 0, -8) * CFrame.Angles(0, math.rad(38), 0), true)
		if A.estPret("fourgonnette") then A.vehicule(e.scene, "fourgonnette", rgb(230, 178, 60), MAGASIN * CFrame.new(-27, 0, -10) * CFrame.Angles(0, math.rad(38), 0), false, true) end
		e.duo = {
			vendeur = CFrame.lookAt(MAGASIN * V(3.4, 0, 4), MAGASIN * V(9, 0, 9)),
			moi = CFrame.lookAt(MAGASIN * V(8, 0, 4.5), MAGASIN * V(3.4, 0, 8)),
			ami = CFrame.lookAt(MAGASIN * V(11.4, 0, 2.6), MAGASIN * V(6, 0, 9)),
		}
	end,
	function(e) -- 3) le travail : la voiture sale devient propre
		local p = poseur(e.scene, ALLEE)
		p(600, 1, 600, 0, -0.55, 0, rgb(104, 146, 70))
		p(30, 0.5, 60, 0, -0.24, 8, rgb(196, 192, 184))
		p(44, 15, 16, 0, 7.5, -26, rgb(236, 226, 206))
		for _, s in { -1, 1 } do p(46, 7, 10, 0, 18.5, -26 + s * 5, rgb(168, 92, 66), nil, "WedgePart", CFrame.Angles(0, if s == 1 then math.pi else 0, 0)) end
		p(14, 9, 0.4, -8, 4.5, -17.9, rgb(244, 244, 240))
		p(4.4, 8, 0.4, 7, 4, -17.9, rgb(110, 66, 42), M.Wood)
		p(6, 4, 0.3, 15, 6, -17.9, rgb(74, 112, 134), M.Glass)
		for _, x in { -34, 31 } do
			p(1.4, 9, 1.4, x, 4.5, -12, rgb(96, 70, 50), M.Wood)
			p(11, 11, 11, x, 12, -12, rgb(74, 122, 54), nil, "Ball")
		end
		local style = if A.estPret("citadine") then "citadine" else "camion"
		e.style, e.sol = style, ALLEE * CFrame.new(-2, 0, 0) * CFrame.Angles(0, math.rad(25), 0)
		local auto = A.vehicule(e.scene, style, rgb(230, 60, 52), e.sol, true)
		e.peintes = {}
		for _, b in auto:GetChildren() do
			if b.Name == "peinture" then table.insert(e.peintes, b) end
		end
		e.boue, e.plaques = Instance.new("Folder"), {}
		if style == "citadine" then L.salir(e.boue, style, e.sol, 1) end
		e.boue.Parent = e.scene
		for _, b in e.boue:GetChildren() do table.insert(e.plaques, { p = b, z = e.sol:PointToObjectSpace(b.Position).Z }) end
		e.jet = p(0.35, 0.35, 1, 0, 0, 0, rgb(170, 228, 255), M.Neon)
		e.jet.Transparency = 1
		e.duo = {
			moi = CFrame.lookAt(ALLEE * V(7.5, 0, 0), ALLEE * V(-1, 0, 3)),
			ami = CFrame.lookAt(ALLEE * V(12, 0, 1), ALLEE * V(5, 0, 11)),
		}
	end,
	function(e) -- 4) le vrai camion du joueur roule vers la maison
		T.jouer({ camion = workspace.Bases:FindFirstChild("Camion" .. joueur.UserId), portes = false, lieu = "Ma base", son = e.son })
	end,
}

local function changerScene(e, n)
	e.n = n
	ranger(e)
	e.scene:Destroy()
	e.scene = Instance.new("Folder")
	e.scene.Name, e.duo = "Scene", {}
	SCENES[n](e)
	e.scene.Parent = e.dossier
	if n == 1 then e.son("passage", 0.35, 0.8) elseif n == 3 then e.son("seau", 0.5) end
end

-- son(nom, volume, vitesse) ; fini() quand l'histoire se termine ou qu'on la passe
function H.jouer(son, fini)
	if H.en then return end
	joueur = Players.LocalPlayer
	if not ecran then creerEcran() end
	local e = { son = son, fini = fini, t = -1, n = 0, texte = 0, gens = {}, poses = {}, pistes = {}, scene = Instance.new("Folder"), dossier = Instance.new("Folder"), debut = os.clock() }
	e.route = { dossier = Instance.new("Folder"), defile = {}, places = {}, cadres = {} }
	e.dossier.Name = "Histoire"
	e.dossier.Parent = workspace
	H.en = e
	qui.Text, dit.Text, prix.Text, noir.BackgroundTransparency = "", "", "", 0
	ecran.Enabled = true
	cacher(e)
	local reste = 3
	for nom, f in { moi = moi, ami = function() return P.creer(212, false) end, vendeur = function() return P.creer(77, true) end } do
		task.spawn(function()
			local ok, m = pcall(f)
			reste -= 1
			if reste == 0 then e.pret = true end
			if not (ok and m) then return end
			if H.en == e then e.gens[nom] = m else m:Destroy() end
		end)
	end
end
function H.arreter()
	local e = H.en
	if not e then return end
	H.en = nil
	T.arreter()
	e.ecoute:Disconnect()
	for _, m in e.gens do m:Destroy() end
	e.scene:Destroy()
	e.dossier:Destroy()
	for g in caches do g.Enabled = true end
	ecran.Enabled = false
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
	if e.t < 0 then -- on attend les personnages, 4 secondes au plus
		if not e.pret and os.clock() - e.debut < 4 then return e.vue or workspace.CurrentCamera.CFrame end
		e.t = 0
	else
		e.t += math.min(dt, 0.1)
	end
	local t = e.t
	if t >= FINS[4] then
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
	for nom, cf in e.duo do placer(e, nom, if n == 1 then T.ICI * cf else cf, n == 1) end
	-- Les sous-titres, et le geste de celui qui parle
	local suivant = TEXTES[e.texte + 1]
	if suivant and t >= suivant[1] then
		e.texte += 1
		qui.Text, dit.Text = suivant[2], suivant[3]
		e.son("bulle", 0.45, if suivant[4] == "moi" then 1.2 else 0.95)
		local m = suivant[4] and e.gens[suivant[4]]
		if m and m.Parent and n > 1 then P.jouer(m, suivant[5], false) end -- assis dans la voiture, on ne gesticule pas
		if e.texte == 5 then e.son("argent", 0.6) elseif e.texte == 7 then e.son("bravo", 0.35) end
	end
	-- Un court passage au noir entre deux scènes
	local debut = if n == 1 then 0 else FINS[n - 1]
	noir.BackgroundTransparency = math.clamp(math.min((t - debut) / 0.3, (FINS[n] - t) / 0.25), 0, 1)
	local a = (t - debut) / (FINS[n] - debut)
	prix.Text = ""
	if n == 1 then
		T.avancer(e.route, t * 46)
		local saut = math.sin(t * 15) * 0.03
		e.vue = T.ICI * voir(V(6.5 - 4 * doux(a), 6.2 + saut, 11.5 - 1.5 * doux(a)), V(0, 4.4 + saut, -1))
	elseif n == 2 then
		if t > 10.4 then prix.Text = "VENDU !" end
		e.vue = MAGASIN * voir(V(12 - 4 * doux(a), 6, 18 - 2.5 * doux(a)), V(1.8, 3.8, -2))
	elseif n == 3 then
		local demi = Formes[e.style].L / 2 + 0.8
		local lave = math.clamp((t - debut - 0.7) / 2, 0, 1)
		local front = demi - 2 * demi * lave
		for i = #e.plaques, 1, -1 do
			if e.plaques[i].z > front then
				e.plaques[i].p:Destroy()
				table.remove(e.plaques, i)
			end
		end
		for _, b in e.peintes do b.Color = rgb(230, 60, 52):Lerp(rgb(112, 92, 68), 0.75 * (1 - lave)) end -- terne et sale, puis éclatante
		local actif = lave > 0 and lave < 1
		e.jet.Transparency = if actif then 0.35 else 1
		if actif then -- le jet d'eau, de la main jusqu'à la voiture
			local de, vers = ALLEE * V(6.6, 3.6, 0.6), e.sol * V(2, 2.8, front)
			e.jet.Size = V(0.35, 0.35, (vers - de).Magnitude)
			e.jet.CFrame = CFrame.lookAt((de + vers) / 2, vers)
		elseif lave >= 1 then
			prix.Text = "+50 $"
			if not e.paye then
				e.paye = true
				e.son("argent", 0.6)
			end
		end
		e.vue = ALLEE * voir(V(11 - 5 * doux(a), 6, 17.5 - 1.5 * doux(a)), V(2.6, 3.2, 0))
	else
		e.vue = T.image(dt)
	end
	return e.vue
end

return H
