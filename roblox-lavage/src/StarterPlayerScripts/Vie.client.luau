--[[ LA VIE DU VILLAGE : passants, chiens, discussions, enfants, voitures, pigeons.
     Tout est animé ici, sur l'écran du joueur, et seulement autour de lui : le serveur n'a rien à calculer. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local A = require(ReplicatedStorage:WaitForChild("Atelier"))
local P = require(ReplicatedStorage:WaitForChild("Personnages"))
local modeles = ReplicatedStorage:WaitForChild("Habitants")
local dossierScenes = ReplicatedStorage:WaitForChild("Scenes")
local chantiers = workspace:WaitForChild("Chantiers")
local camera = workspace.CurrentCamera
local tactile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local rgb = Color3.fromRGB

local PASSANTS = if tactile then C.VIE.passants // 2 else C.VIE.passants
local VOITURES = if tactile then 2 else C.VIE.voitures
local VUE = if tactile then 120 else 150          -- les scènes plus loin que ça ne sont pas animées
local TOUR = if tactile then 110 else 170        -- un passant qui sort de cette zone revient de l'autre côté
local MARCHE, REPOS, SALUT, RIRE, MONTRE, BRAVO, ASSIS = 507777826, 507766388, 507770239, 507770818, 507770453, 507770677, 2506281703
-- Les rues : le bord de mer (z = 12000), et celle de chaque lieu où habitent des clients
local RUES = {
	{ z = 12000, trottoirs = { 41, 71 }, voies = { 50.5, 61.5 }, demi = 940, base = true },
}
for _, l in C.Lieux do table.insert(RUES, { z = l.z, trottoirs = l.trottoirs, voies = l.voies, demi = 660, cle = l.cle }) end
local function rueIci(z) -- la rue la plus proche
	local choix = RUES[1]
	for _, r in RUES do
		if math.abs(r.z - z) < math.abs(choix.z - z) then choix = r end
	end
	return choix
end

local vie = Instance.new("Folder")
vie.Name = "Vie"
vie.Parent = workspace

-- Un bruit qui vient vraiment de l'objet : on l'entend seulement en s'approchant
local function bruiter(objet, id, volume, distance, boucle)
	local s = objet:FindFirstChildOfClass("Sound") or Instance.new("Sound")
	s.SoundId, s.Volume, s.Looped = "rbxassetid://" .. id, volume, boucle
	s.RollOffMinDistance, s.RollOffMaxDistance = 6, distance
	s.Parent = objet
	s:Play()
	return s
end

---------------------------------------------------------------
-- UN HABITANT
---------------------------------------------------------------
local numero = 0
local function naitre(enfant)
	local choix = {}
	for _, m in modeles:GetChildren() do
		if m.Name == (if enfant then "Enfant" else "Adulte") then table.insert(choix, m) end
	end
	if #choix == 0 then return nil end
	numero += 1
	local m = choix[numero % #choix + 1]:Clone()
	m.Parent = vie
	return { m = m, racine = m:FindFirstChild("HumanoidRootPart"), haut = m:GetAttribute("haut"), pistes = {} }
end
-- Change l'animation de fond (marcher, se reposer, être assis)
local function pose(h, id, vitesse)
	if h.pose == id then return end
	if h.pose and h.pistes[h.pose] then h.pistes[h.pose]:Stop(0.25) end
	h.pose = id
	if h.pistes[id] then
		h.pistes[id]:Play(0.25, 1, vitesse or 1)
	else
		h.pistes[id] = P.jouer(h.m, id, true, vitesse)
	end
end
local function geste(h, id)
	if h.pistes[id] then
		h.pistes[id]:Play(0.2, 1, 1)
	else
		h.pistes[id] = P.jouer(h.m, id, false)
	end
end
local function placer(h, x, y, z, angle)
	h.racine.CFrame = CFrame.new(x, y + h.haut, z) * CFrame.Angles(0, angle, 0)
end
-- Petite bulle au-dessus de la tête
local function parler(h, contenu)
	if not h.bulle then
		local b = Instance.new("BillboardGui")
		b.Size, b.StudsOffsetWorldSpace, b.MaxDistance = UDim2.fromOffset(190, 34), Vector3.new(0, 2.1, 0), 48
		local t = Instance.new("TextLabel")
		t.AutomaticSize, t.AnchorPoint, t.Position = Enum.AutomaticSize.X, Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
		t.Size, t.BackgroundColor3, t.TextColor3 = UDim2.fromOffset(20, 32), Color3.new(1, 1, 1), rgb(30, 34, 46)
		t.BackgroundTransparency = 0.08
		t.Font, t.TextSize = Enum.Font.BuilderSansBold, 17
		local coin, marge = Instance.new("UICorner"), Instance.new("UIPadding")
		coin.CornerRadius = UDim.new(0, 12)
		marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
		coin.Parent, marge.Parent, t.Parent = t, t, b
		b.Parent = h.m:FindFirstChild("Head")
		h.bulle, h.texte = b, t
	end
	h.texte.Text, h.bulle.Enabled, h.finBulle = contenu, true, os.clock() + 2.8
end
local function taire(h, t)
	if h.finBulle and t > h.finBulle then
		h.finBulle, h.bulle.Enabled = nil, false
	end
end
local function piece(parent, taille, couleur, matiere, forme)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = taille, couleur, matiere or Enum.Material.SmoothPlastic
	if forme then p.Shape = Enum.PartType[forme] end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

---------------------------------------------------------------
-- LES CHIENS
---------------------------------------------------------------
local ROBES = { rgb(196, 150, 96), rgb(60, 50, 44), rgb(236, 228, 214) }
local function chien(k)
	local robe, sombre = ROBES[k % 3 + 1], ROBES[k % 3 + 1]:Lerp(rgb(30, 24, 20), 0.45)
	local T, V3 = Enum.Material.Fabric, Vector3.new
	local c = { pieces = {} }
	local function p(taille, x, y, z, couleur, patte)
		table.insert(c.pieces, { part = piece(vie, taille, couleur, T), cf = CFrame.new(x, y, z), patte = patte })
	end
	p(V3(0.75, 0.75, 1.7), 0, 1.15, 0, robe)
	p(V3(0.72, 0.7, 0.7), 0, 1.75, -1.05, robe)
	p(V3(0.4, 0.34, 0.5), 0, 1.6, -1.5, sombre)
	p(V3(0.2, 0.5, 0.3), -0.42, 1.75, -0.95, sombre)
	p(V3(0.2, 0.5, 0.3), 0.42, 1.75, -0.95, sombre)
	p(V3(0.18, 0.18, 0.8), 0, 1.6, 1.05, robe, "queue")
	for i, q in { { -0.24, -0.6 }, { 0.24, 0.6 }, { 0.24, -0.6 }, { -0.24, 0.6 } } do
		p(V3(0.24, 0.8, 0.26), q[1], 0.4, q[2], sombre, if i <= 2 then 1 else -1)
	end
	c.laisse = piece(vie, V3(0.06, 0.06, 1), rgb(190, 50, 50))
	return c
end
local function bougerChien(c, base, t, marche, main)
	for _, p in c.pieces do
		local cf = p.cf
		if p.patte == "queue" then
			cf *= CFrame.Angles(0.7, math.sin(t * 14) * 0.6, 0)
		elseif p.patte and marche then
			cf = cf * CFrame.new(0, 0.4, 0) * CFrame.Angles(math.sin(t * 11) * 0.55 * p.patte, 0, 0) * CFrame.new(0, -0.4, 0)
		end
		p.part.CFrame = base * cf
	end
	local cou = (base * CFrame.new(0, 1.7, -0.7)).Position
	c.laisse.Size = Vector3.new(0.06, 0.06, (main - cou).Magnitude)
	c.laisse.CFrame = CFrame.lookAt((main + cou) / 2, cou)
end

---------------------------------------------------------------
-- LES PASSANTS : ils marchent, se croisent, se saluent, s'arrêtent pour parler ou regarder un lavage
---------------------------------------------------------------
local RENCONTRE = { "Salut !", "Ça va ?", "Oh, ça fait longtemps !", "Tu vas au marché ?", "Bonjour bonjour !", "Quelle belle journée !", "Et la famille ?", "On s'appelle !", "Ha ha, sacré toi !" }
local LAVAGE = { "Oh, regarde cette mousse !", "Ça brille !", "Il est doué, ce laveur !", "J'aimerais la même voiture...", "C'est satisfaisant à regarder.", "Je devrais laver la mienne." }
local BONJOUR = { "Bonjour !", "Bon courage !", "Salut, le laveur !" }
local passants = {}
local function auHasard(liste) return liste[math.random(1, #liste)] end

-- Une voiture en train d'être lavée près de cet endroit ?
local laves = {}
local function relireLavages()
	table.clear(laves)
	for _, d in chantiers:GetChildren() do
		local l = d:FindFirstChild("Lavable")
		local sol = l and l:GetAttribute("sol")
		if sol then table.insert(laves, sol.Position) end
	end
end

local function avancerPassant(h, dt, t, rue, ici)
	local z = rue.z + rue.trottoirs[h.trottoir] + h.ecart
	if h.x - ici.X > TOUR then h.x -= TOUR * 2 elseif ici.X - h.x > TOUR then h.x += TOUR * 2 end
	if math.abs(h.x) > rue.demi then h.x = math.clamp(h.x, -rue.demi, rue.demi) h.sens = -h.sens end
	local cap = if h.sens == 1 then -math.pi / 2 else math.pi / 2
	if t < h.arret then
		cap = h.regard or cap
		pose(h, REPOS)
	else
		h.regard = nil
		h.x += h.sens * h.vitesse * dt
		pose(h, MARCHE, h.vitesse / 6.5)
		if t > h.pause then
			-- Quelqu'un arrive en face : on se salue ou on discute
			for _, autre in passants do
				if autre ~= h and autre.trottoir == h.trottoir and autre.sens ~= h.sens and t > autre.pause and t > autre.arret and math.abs(autre.x - h.x) < 3.6 then
					h.pause, autre.pause = t + math.random(25, 50), t + math.random(25, 50)
					if math.random() < 0.55 then
						local duree = math.random(5, 9)
						h.arret, autre.arret = t + duree, t + duree
						local d = Vector3.new(autre.x - h.x, 0, autre.ecart - h.ecart)
						h.regard = math.atan2(-d.X, -d.Z)
						autre.regard = math.atan2(d.X, d.Z)
						h.ami, autre.ami, h.replique, autre.replique = autre, h, t, t + 2.4
					else
						geste(h, SALUT)
						parler(h, auHasard(RENCONTRE))
					end
					break
				end
			end
			-- Un lavage de l'autre côté du trottoir : on s'arrête pour admirer
			if h.trottoir == 1 and not rue.base and t > h.pause then
				for _, l in laves do
					if math.abs(l.X + h.envie - h.x) < 0.6 then
						h.pause, h.arret = t + 45, t + math.random(5, 10)
						h.regard = math.atan2(h.x - l.X, z - l.Z)
						h.curieux = t + 0.6
						break
					end
				end
			end
			-- Le joueur passe tout près
			local perso = Players.LocalPlayer.Character
			if perso and t > h.pause then
				local d = perso:GetPivot().Position - Vector3.new(h.x, 3, z)
				if d.Magnitude < 7 then
					h.pause, h.arret, h.regard = t + 40, t + 2, math.atan2(-d.X, -d.Z)
					geste(h, SALUT)
					parler(h, auHasard(BONJOUR))
				end
			end
		end
	end
	if h.replique and t > h.replique then
		if t < h.arret - 0.5 then
			parler(h, auHasard(RENCONTRE))
			geste(h, auHasard({ RIRE, MONTRE, SALUT }))
			h.replique = t + 4.8
		else
			h.replique = nil
		end
	end
	if h.curieux and t > h.curieux then
		h.curieux = nil
		parler(h, auHasard(LAVAGE))
		geste(h, auHasard({ MONTRE, BRAVO }))
	end
	taire(h, t)
	-- On tourne la tête et le corps en douceur
	local ecart = (cap - h.cap + math.pi) % (2 * math.pi) - math.pi
	h.cap += ecart * math.min(1, dt * 7)
	placer(h, h.x, 0.3, z, h.cap)
	if h.chien then
		local base = CFrame.new(h.x, 0.3, z) * CFrame.Angles(0, if h.sens == 1 then -math.pi / 2 else math.pi / 2, 0)
		bougerChien(h.chien, base * CFrame.new(1.1, 0, -3), t, t >= h.arret, (base * CFrame.new(0.9, 2.4, -0.2)).Position)
	end
end

---------------------------------------------------------------
-- LES SCÈNES FIXES : terrasse, marché, bancs, enfants, voisins qui jardinent
---------------------------------------------------------------
local scenes = {}
for _, f in dossierScenes:GetChildren() do
	local s = { cf = f:GetAttribute("cf"), genre = f:GetAttribute("genre"), phrases = string.split(f:GetAttribute("phrases"), "|"), gens = {} }
	for _, ligne in string.split(f:GetAttribute("gens"), ";") do
		local g = string.split(ligne, ",")
		if #g == 5 then
			table.insert(s.gens, { cf = CFrame.new(tonumber(g[1]), 0, tonumber(g[2])) * CFrame.Angles(0, math.rad(tonumber(g[3])), 0), pose = g[4], enfant = g[5] == "1" })
		end
	end
	table.insert(scenes, s)
end

local function installer(s)
	s.acteurs, s.objets, s.prochain = {}, Instance.new("Folder"), 0
	s.objets.Parent = vie
	for i, g in s.gens do
		local h = naitre(g.enfant)
		if h then
			h.racine.CFrame = s.cf * g.cf * CFrame.new(0, if g.pose == "assis" then 1.8 + 1.45 else h.haut, 0)
			pose(h, if g.pose == "assis" then ASSIS else REPOS)
			s.acteurs[#s.acteurs + 1] = h
		end
	end
	if s.genre == "ballon" then
		s.ballon = piece(s.objets, Vector3.new(1.2, 1.2, 1.2), rgb(240, 240, 240), nil, "Ball")
		s.depart, s.vers = os.clock(), 1
	elseif s.genre == "arrose" and s.acteurs[1] then
		local main = s.cf * CFrame.new(0.9, 2.5, -1.5)
		local arrosoir = piece(s.objets, Vector3.new(0.9, 0.9, 0.9), rgb(70, 140, 100), Enum.Material.Metal)
		arrosoir.CFrame = main
		local bec = piece(s.objets, Vector3.new(0.2, 0.2, 1.2), rgb(70, 140, 100), Enum.Material.Metal)
		bec.CFrame = main * CFrame.Angles(-0.3, 0, 0) * CFrame.new(0, 0.1, -0.9)
		local eau = Instance.new("ParticleEmitter")
		eau.Texture, eau.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(rgb(190, 226, 246))
		eau.Lifetime, eau.Speed, eau.Rate = NumberRange.new(0.5, 0.7), NumberRange.new(2, 3), 28
		eau.Acceleration, eau.SpreadAngle = Vector3.new(0, -16, 0), Vector2.new(12, 12)
		eau.Size, eau.Transparency = NumberSequence.new(0.16, 0.28), NumberSequence.new(0.2, 0.8)
		eau.EmissionDirection = Enum.NormalId.Front
		eau.Parent = bec
	elseif s.genre == "pigeons" then
		s.pigeons = {}
		for k = 1, 7 do
			local a = Random.new(k * 13)
			s.pigeons[k] = { corps = piece(s.objets, Vector3.new(0.55, 0.5, 0.95), rgb(128, 134, 150), nil, "Ball"), tete = piece(s.objets, Vector3.new(0.36, 0.36, 0.36), rgb(84, 104, 116), nil, "Ball"),
				aile1 = piece(s.objets, Vector3.new(0.9, 0.06, 0.5), rgb(160, 166, 180)), aile2 = piece(s.objets, Vector3.new(0.9, 0.06, 0.5), rgb(160, 166, 180)),
				x = a:NextNumber(-7, 7), z = a:NextNumber(-3, 5), cap = a:NextNumber(0, 6), vol = nil, k = k }
		end
	end
end
local function ranger(s)
	for _, h in s.acteurs do h.m:Destroy() end
	s.objets:Destroy()
	s.acteurs, s.objets, s.ballon, s.pigeons = nil, nil, nil, nil
end

local function animerScene(s, dt, t)
	if #s.acteurs > 0 and t > s.prochain then
		s.prochain = t + 3 + math.random() * 4
		local h = auHasard(s.acteurs)
		parler(h, auHasard(s.phrases))
		if h.pose ~= ASSIS then geste(h, auHasard({ RIRE, MONTRE, SALUT })) end
	end
	for _, h in s.acteurs do taire(h, t) end
	if s.genre == "serveur" and s.acteurs[1] then -- il fait le tour des tables
		local h, a = s.acteurs[1], t * 0.35
		local q = s.cf * Vector3.new(math.cos(a) * 5, 0, math.sin(a) * 7)
		local v = s.cf:VectorToWorldSpace(Vector3.new(-math.sin(a) * 5, 0, math.cos(a) * 7))
		pose(h, MARCHE, 0.4)
		placer(h, q.X, q.Y, q.Z, math.atan2(-v.X, -v.Z))
	end
	if s.ballon and #s.acteurs == 2 then
		local u = (t - s.depart) / 1.25
		if u >= 1 then
			geste(s.acteurs[if s.vers == 1 then 2 else 1], BRAVO)
			s.depart, s.vers, u = t, -s.vers, 0
		end
		local x = (u * 2 - 1) * 5.8 * s.vers
		s.ballon.CFrame = s.cf * CFrame.new(x, 1.2 + math.sin(u * math.pi) * 4, 0) * CFrame.Angles(0, 0, -t * 6 * s.vers)
	end
	if s.pigeons then
		local perso = Players.LocalPlayer.Character
		local moi = perso and s.cf:PointToObjectSpace(perso:GetPivot().Position)
		for _, p in s.pigeons do
			if not p.vol and moi and (moi - Vector3.new(p.x, 2, p.z)).Magnitude < 9 then
				if t - (s.bruitA or 0) > 3 then
					s.bruitA = t
					bruiter(p.corps, C.SonPigeons, 0.5, 60, false)
				end
				p.vol = t -- le joueur approche : ils s'envolent
				p.cap = math.atan2(moi.X - p.x, moi.Z - p.z)
			end
			local haut, loin, aile = 0.35, 0, 0
			if p.vol then
				local u = t - p.vol
				if u > 14 and not (moi and moi.Magnitude < 22) then p.vol = nil end
				local v = math.min(u, 6)
				haut, loin, aile = 0.35 + v * 7, v * 9, math.sin(t * 26 + p.k) * 0.9
			elseif math.random() < dt * 0.4 then
				p.cap += math.random() * 3 - 1.5
				p.x, p.z = math.clamp(p.x + math.sin(p.cap) * -0.5, -8, 8), math.clamp(p.z + math.cos(p.cap) * -0.5, -4, 6)
			end
			local base = s.cf * CFrame.new(p.x, haut, p.z) * CFrame.Angles(0, p.cap, 0) * CFrame.new(0, 0, -loin)
			local pique = if p.vol then 0 else math.max(0, math.sin(t * 5 + p.k * 2)) * 0.3
			p.corps.CFrame = base
			p.tete.CFrame = base * CFrame.new(0, 0.38 - pique, -0.42 - pique * 0.3)
			p.aile1.CFrame = base * CFrame.Angles(0, 0, aile) * CFrame.new(if p.vol then 0.6 else 0.05, 0.15, 0.1)
			p.aile2.CFrame = base * CFrame.Angles(0, 0, -aile) * CFrame.new(if p.vol then -0.6 else -0.05, 0.15, 0.1)
		end
	end
end

---------------------------------------------------------------
-- LES VOITURES QUI PASSENT : elles roulent à droite, freinent si quelqu'un est sur la route
---------------------------------------------------------------
local TRAFIC = { { "citadine", rgb(230, 190, 70) }, { "break", rgb(70, 104, 150) }, { "compacte", rgb(232, 232, 228) }, { "berline", rgb(52, 58, 70) }, { "suv", rgb(146, 44, 40) } }
local Formes = require(ReplicatedStorage:WaitForChild("Carrosseries"))
local voitures = {}
local function fabriquerVoiture(k)
	local choix = TRAFIC[(k - 1) % #TRAFIC + 1]
	local m = A.vehicule(nil, choix[1], choix[2], CFrame.identity, false, true)
	local r = Formes[choix[1]].roue
	local v = { m = m, parts = {}, cadres = {}, liste = {}, x = (k - 3) * 95, sens = if k % 2 == 0 then 1 else -1, vitesse = 0, allure = 20 + k * 2, tour = 0, rayon = r.d / 2, demi = Formes[choix[1]].L / 2 }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			local cf, centre = p.CFrame, nil
			for _, z in { r.av, r.ar } do -- cette pièce fait-elle partie d'une roue ?
				local d = Vector3.new(0, cf.Position.Y - r.d / 2, cf.Position.Z - z)
				if p:IsA("Part") and d.Magnitude < r.d * 0.45 and math.abs(cf.Position.X) > r.x - 1.2 and p.Size.X < 1 then centre = CFrame.new(0, r.d / 2, z) end
			end
			table.insert(v.parts, p)
			table.insert(v.liste, { cf = if centre then centre:Inverse() * cf else cf, centre = centre })
		end
	end
	m.Parent = vie
	v.bruit = bruiter(v.parts[1], C.SonVoiture, 0.35, 75, true)
	return v
end
-- Les feux de la grande ville : 13 s de vert, 2 s d'orange, 6 s de rouge
local ALLUME = { rgb(255, 64, 52), rgb(255, 190, 60), rgb(70, 230, 120) }
local ETEINT = { rgb(120, 40, 36), rgb(120, 96, 36), rgb(36, 84, 52) }
local function lampeAllumee(t)
	local u = t % 21
	return if u < 13 then 3 elseif u < 15 then 2 else 1
end
local function allumerFeux(lampe)
	for _, p in CollectionService:GetTagged("Feu") do
		local c = p:GetAttribute("lampe")
		local matiere = if c == lampe then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if p.Material ~= matiere or p.Color ~= (if c == lampe then ALLUME else ETEINT)[c] then
			p.Material, p.Color = matiere, (if c == lampe then ALLUME else ETEINT)[c]
		end
	end
end
-- Les télécabines glissent le long du câble, en boucle sur leur terrain (150 studs)
local morceaux, cadres = {}, {}
local function avancerTelecabines(t)
	table.clear(morceaux)
	table.clear(cadres)
	for _, p in CollectionService:GetTagged("Telecabine") do
		local place, milieu = p:GetAttribute("place"), p:GetAttribute("milieu")
		if place and milieu then
			local dx = place.Position.X - milieu
			table.insert(morceaux, p)
			table.insert(cadres, place + Vector3.new((dx + 75 + p:GetAttribute("sens") * t * 7) % 150 - 75 - dx, 0, 0))
		end
	end
	if #morceaux > 0 then workspace:BulkMoveTo(morceaux, cadres, Enum.BulkMoveMode.FireCFrameChanged) end
end

local function avancerVoiture(v, dt, rue, ici)
	v.bruit.PlaybackSpeed = 0.85 + v.vitesse * 0.008 -- le moteur monte avec la vitesse
	local portee = 330
	if v.x - ici.X > portee then v.x -= portee * 2 elseif ici.X - v.x > portee then v.x += portee * 2 end
	local z = rue.z + rue.voies[if v.sens == 1 then 2 else 1]
	local but = v.allure
	local function gene(x, zg, marge)
		local devant = (x - v.x) * v.sens
		if devant > 0 and devant < marge + v.demi and math.abs(zg - z) < 5 then
			but = math.min(but, math.max(0, (devant - v.demi - 7) * 1.6))
		end
	end
	for _, j in Players:GetPlayers() do
		local perso = j.Character
		if perso then
			local q = perso:GetPivot().Position
			gene(q.X, q.Z, 28)
		end
	end
	for _, autre in voitures do
		if autre ~= v and autre.sens == v.sens then gene(autre.x - v.sens * autre.demi, z, 34) end
	end
	if rue.cle == "ville" then
		local lampe = lampeAllumee(os.clock())
		for i = 1, if lampe == 3 then 0 else C.NOMBRE_TERRAINS do -- le passage piéton de chaque terrain
			local bord = (i - (C.NOMBRE_TERRAINS + 1) / 2) * 150 + 34 - v.sens * 3
			-- Trop près pour s'arrêter sans piler : elle passe
			if (bord - v.x) * v.sens - v.demi > (if lampe == 2 then 13 else 4) then gene(bord, z, 28) end
		end
	end
	v.vitesse += math.clamp(but - v.vitesse, -34 * dt, 9 * dt)
	v.x += v.sens * v.vitesse * dt
	v.tour += v.vitesse * dt / v.rayon
	local base = CFrame.new(v.x, 0.18, z) * CFrame.Angles(0, v.sens * math.pi / 2, 0)
	for i, l in v.liste do
		v.cadres[i] = if l.centre then base * l.centre * CFrame.Angles(v.tour, 0, 0) * l.cf else base * l.cf
	end
	workspace:BulkMoveTo(v.parts, v.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------
-- LES VOITURES DE RÊVE, sur les podiums : elles tournent doucement, seulement de près
---------------------------------------------------------------
local bases = workspace:WaitForChild("Bases")
local vitrines = {} -- podium -> voiture
local piliers = {} -- les poteaux du pont élévateur, tout près
local PRES_VITRINE = if tactile then 180 else 260
local function trierVitrines(ici)
	local places = {}
	table.clear(piliers)
	for _, b in bases:GetChildren() do
		local podium, expo = b:FindFirstChild("Podium"), b:FindFirstChild("Expo") -- et les voitures exposées dans le garage
		if podium then table.insert(places, podium) end
		local poste = b:FindFirstChild("Poste") -- la voiture que lavent les employés
		if poste and (poste:GetAttribute("employes") or 0) > 0 then table.insert(places, poste) end
		for _, place in if expo then expo:GetChildren() else {} do table.insert(places, place) end
		local premiere = expo and expo:FindFirstChild("Voiture1")
		if premiere and (premiere.Position - ici).Magnitude < 90 then
			for _, p in b:GetDescendants() do
				if p.Name == "Pilier" then table.insert(piliers, p) end
			end
		end
	end
	-- Après un achat, le garage est reconstruit : une voiture dont la place existe toujours y reste, sans disparaître
	local perdues = {}
	for podium, v in vitrines do
		if not podium:IsDescendantOf(workspace) or (podium.Position - ici).Magnitude > PRES_VITRINE + 30 then perdues[podium] = v end
	end
	for ancien, v in perdues do
		vitrines[ancien] = nil
		local garde
		for _, neuf in places do
			if neuf ~= ancien and not vitrines[neuf] and (neuf.Position - ancien.Position).Magnitude < 0.1
				and neuf:GetAttribute("style") == ancien:GetAttribute("style") and neuf:GetAttribute("couleur") == ancien:GetAttribute("couleur") then
				garde = neuf
				break
			end
		end
		if garde then vitrines[garde] = v else v.m:Destroy() end
	end
	for _, podium in places do
		local style, fixe = podium:GetAttribute("style"), podium:GetAttribute("fixe")
		if style and not vitrines[podium] and (podium.Position - ici).Magnitude < PRES_VITRINE and A.estPret(style) then
			local m, peinture = A.vehicule(vie, style, podium:GetAttribute("couleur"), if fixe then podium:GetAttribute("place") else CFrame.identity, true, podium.Name ~= "Podium")
			A.briller(peinture, podium:GetAttribute("couleur"), 1, 5)
			if podium.Name ~= "Podium" then -- dans le garage : moins de reflets du ciel, sinon le rouge vire au rose et l'or au beige
				for _, p in m:GetChildren() do
					if p.Name == "peinture" then p.Reflectance = 0.06 end
				end
			end
			local v = { m = m, parts = {}, liste = {}, cadres = {}, place = podium:GetAttribute("place"), fixe = fixe, voile = 0 }
			local f = Formes[style]
			if podium.Name ~= "Podium" then v.demi = Vector3.new(f.l / 2 + 1.2, f.H / 2 + 1, f.L / 2 + 1.2) end
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery = false, false
					table.insert(v.parts, p)
					table.insert(v.liste, p.CFrame)
				end
			end
			vitrines[podium] = v
			return -- une seule à la fois, pour ne jamais saccader
		end
	end
end
-- Une voiture exposée entre la caméra et le joueur s'efface en douceur : la caméra n'est jamais « dans » la voiture
local function coupe(v, de, vers) -- le trait caméra -> tête traverse-t-il la boîte de la voiture ?
	local repere = v.place * CFrame.new(0, v.demi.Y - 1, 0)
	local a, b = repere:PointToObjectSpace(de), repere:PointToObjectSpace(vers)
	local d, entre, sort = b - a, 0, 1
	for _, axe in { "X", "Y", "Z" } do
		local o, pas, m = a[axe], d[axe], v.demi[axe]
		if math.abs(pas) < 1e-4 then
			if math.abs(o) > m then return false end
		else
			local t1, t2 = (-m - o) / pas, (m - o) / pas
			entre, sort = math.max(entre, math.min(t1, t2)), math.min(sort, math.max(t1, t2))
			if entre > sort then return false end
		end
	end
	return true
end
local function voilerVitrines(dt)
	local oeil = workspace.CurrentCamera
	local perso = Players.LocalPlayer.Character
	local tete = perso and perso:FindFirstChild("Head")
	local libre = oeil.CameraType == Enum.CameraType.Custom
	for _, p in piliers do -- un poteau collé à la caméra devient presque invisible
		local d = (p.CFrame.Position - oeil.CFrame.Position) * Vector3.new(1, 0, 1)
		p.LocalTransparencyModifier = if libre then math.clamp((6.5 - d.Magnitude) / 2.5, 0, 0.85) else 0
	end
	for _, v in vitrines do
		if not v.demi then continue end
		-- Quand le jeu montre le garage lui-même (visite, achat), on ne cache rien
		local but = if tete and libre and coupe(v, oeil.CFrame.Position, tete.CFrame.Position) then 1 else 0
		if v.voile ~= but then
			v.voile = if but > v.voile then math.min(1, v.voile + dt * 9) else math.max(0, v.voile - dt * 5)
			for _, p in v.parts do p.LocalTransparencyModifier = v.voile end
		end
	end
end
local function tournerVitrines(t)
	for _, v in vitrines do
		if v.fixe then continue end
		local base = v.place * CFrame.Angles(0, t * 0.35, 0)
		for i, cf in v.liste do v.cadres[i] = base * cf end
		workspace:BulkMoveTo(v.parts, v.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------
-- LES EMPLOYÉS : ils tournent autour de la voiture, frottent, et la mousse cache le passage à la voiture suivante
---------------------------------------------------------------
local FROTTER = 522635514 -- animation officielle de Roblox : le grand geste du bras
local REPLIQUES = { "Ça mousse bien !", "Au suivant !", "Elle brille, patron !", "On fait une bonne équipe !" }
local equipes = {} -- nom de la base -> ses laveurs et sa mousse
local EQUIPE_MAX = if tactile then 3 else 6
-- Le tour de la voiture (repère de la voiture : z = sa longueur). true = on s'y arrête pour frotter
local TOUR_VOITURE = { { 4.7, -4, true }, { 4.7, 4, true }, { 4.7, 8.7 }, { 0, 9.2, true }, { -4.7, 8.7 }, { -4.7, 4, true }, { -4.7, -4, true }, { -4.7, -8.7 }, { 0, -9.2, true }, { 4.7, -8.7 } }
-- Les boules de mousse : { x (1 = le flanc), hauteur (1 = le toit), avancée de 0 à 1, sur l'habitacle ?, en plus sur ordinateur ? }
local BOULES = {}
for k = 0, 6 do
	for _, s in { -1, 1 } do
		table.insert(BOULES, { s, 0.5, k / 6 }) -- le haut des flancs
		table.insert(BOULES, { s, 0.2, k / 6, false, true }) -- le bas
		if k <= 3 then table.insert(BOULES, { s * 0.8, 0.88, k / 3, true }) end -- le bord du toit
		if k <= 1 then
			table.insert(BOULES, { s * 0.35, 0.5, k }) -- devant et derrière
			table.insert(BOULES, { s * 0.35, 0.8, k, true }) -- pare-brise et lunette
			table.insert(BOULES, { s * 0.4, 0.58, 0.12 + k * 0.76, false, true }) -- capot et coffre
		end
		if k <= 2 then table.insert(BOULES, { s * 0.3, 0.92, k / 2, true, true }) end -- le toit
	end
end
for _, s in { -1, 1 } do table.insert(BOULES, { s, 0, 0, retro = true }) end -- une boule sur chaque rétroviseur
local arrets, longueur = {}, 0
for i, p in TOUR_VOITURE do
	local q = TOUR_VOITURE[i % #TOUR_VOITURE + 1]
	p.s, p.d = longueur, math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
	if p[3] then table.insert(arrets, longueur) end
	longueur += p.d
end
local function surLeTour(s) -- position (x, z) et direction de marche
	s %= longueur
	for i, p in TOUR_VOITURE do
		if s <= p.s + p.d then
			local q, u = TOUR_VOITURE[i % #TOUR_VOITURE + 1], (s - p.s) / p.d
			return p[1] + (q[1] - p[1]) * u, p[2] + (q[2] - p[2]) * u, (q[1] - p[1]) / p.d, (q[2] - p[2]) / p.d
		end
	end
	return TOUR_VOITURE[1][1], TOUR_VOITURE[1][2], 0, 1
end
local function dissoudre(nom)
	local e = equipes[nom]
	for _, h in e.gens do h.m:Destroy() end
	e.mousse:Destroy()
	equipes[nom] = nil
end
local function trierEquipes(ici)
	local vues = {}
	for _, b in bases:GetChildren() do
		local poste = b:FindFirstChild("Poste")
		if not poste then continue end
		if b.Name ~= "Base" .. Players.LocalPlayer.UserId then -- on n'engage pas chez le voisin, et on ne vide pas sa caisse
			for _, p in b:GetDescendants() do
				if p:IsA("ProximityPrompt") and (p.Name == "Engager" or p.Name == "Caisse") then p.MaxActivationDistance = 0 end
			end
		end
		local n, e = math.min(poste:GetAttribute("employes") or 0, EQUIPE_MAX), equipes[b.Name]
		if n == 0 or (poste.Position - ici).Magnitude > VUE + (if e then 25 else 0) then continue end
		vues[b.Name] = true
		if not e then
			e = { gens = {}, debut = os.clock(), choix = 1, mousse = Instance.new("Folder"), bulles = {}, taille = -1 }
			e.mousse.Parent = vie
			for k, b in BOULES do
				if tactile and b[5] then continue end
				local p = piece(e.mousse, Vector3.one, rgb(250, 252, 255), Enum.Material.Snow, "Ball")
				p.Transparency = 1
				table.insert(e.bulles, { p = p, b = b, a = k * 13 % 7 / 7 })
			end
			-- Sous les boules, deux blocs de mousse enferment toute la voiture : on ne voit jamais la suivante arriver
			e.coeur = { piece(e.mousse, Vector3.one, rgb(250, 252, 255), Enum.Material.Snow), piece(e.mousse, Vector3.one, rgb(250, 252, 255), Enum.Material.Snow) }
			equipes[b.Name] = e
		end
		e.poste = poste
		if #e.gens < n then -- un seul à la fois, pour ne jamais saccader
			local h = naitre(false)
			if h then
				P.tenue(h.m)
				h.cap, h.dit = 0, os.clock() + math.random(5, 25)
				table.insert(e.gens, h)
			end
		end
	end
	for nom in table.clone(equipes) do
		if not vues[nom] then dissoudre(nom) end
	end
end
local CYCLE, ETAPE = 36, 6 -- une voiture toutes les 36 secondes ; on change de place toutes les 6 secondes
local habitacles = {} -- style -> début et fin de tout ce qui dépasse du capot (z), lus dans la forme de la voiture
local function habitacle(style)
	if not habitacles[style] then
		local f, a, b = Formes[style], math.huge, -math.huge
		for i = 1, #f.points, 6 do
			if f.points[i + 1] > f.H * 0.66 then a, b = math.min(a, f.points[i + 2]), math.max(b, f.points[i + 2]) end
		end
		habitacles[style] = if a < b then { a, b } else { -f.L * 0.3, f.L * 0.3 }
	end
	return habitacles[style]
end
local function animerEquipe(e, dt, t)
	local place, u = e.poste:GetAttribute("place"), t - e.debut
	-- La mousse monte, couvre tout, puis part au rinçage
	local v = u % CYCLE
	local taille = if v < 9 then v / 9 elseif v < 23 then 1 elseif v < 28 then 1 - (v - 23) / 5 else 0
	local voile = vitrines[e.poste] and vitrines[e.poste].voile or 0
	local f = Formes[e.poste:GetAttribute("style")]
	if math.abs(taille - e.taille) > 0.02 or taille ~= e.taille and (taille == 0 or taille == 1) or e.voile ~= voile or e.forme ~= f or e.pose ~= place then
		e.taille, e.voile, e.forme, e.pose = taille, voile, f, place
		for i, p in e.coeur do -- ils montent du sol quand la voiture est déjà pleine de boules, et redescendent au rinçage
			local u, haut = math.clamp((taille - 0.45) / 0.5, 0, 1), if i == 1 then f.H * 0.68 else f.H + 0.25
			p.Transparency, p.LocalTransparencyModifier = if u <= 0 then 1 else 0, voile
			local h = habitacle(e.poste:GetAttribute("style"))
			p.Size = Vector3.new(f.l + (if i == 1 then 0.9 else 0.3), math.max(0.05, haut * u), if i == 1 then f.L + 0.6 else h[2] - h[1] + 0.6)
			p.CFrame = place * CFrame.new(0, p.Size.Y / 2, if i == 1 then 0 else (h[1] + h[2]) / 2)
		end
		local h = habitacle(e.poste:GetAttribute("style"))
		for _, o in e.bulles do
			local b, p = o.b, o.p
			p.Transparency, p.LocalTransparencyModifier = if taille <= 0 then 1 else 0, voile
			p.Size = Vector3.one * math.max(0.05, (2.3 + o.a * 0.8) * taille * f.L / 14)
			local z = if b[4] then h[1] + (h[2] - h[1]) * b[3] else f.L * (b[3] - 0.5)
			p.CFrame = place * (if b.retro then CFrame.new(b[1] * (f.l / 2 + 0.5), f.retro[2], f.retro[1]) else CFrame.new(b[1] * (f.l / 2 + 0.1), f.H * (b[2] + o.a * 0.07), z))
		end
	end
	-- Sous la mousse, la voiture lavée laisse la place à la suivante
	local tour = u // CYCLE
	if v > 14 and e.tour ~= tour then
		e.tour = tour
		local liste = C.Quartiers[e.poste:GetAttribute("quartier")].voitures
		local rang = e.choix % #liste + 1
		if Formes[liste[rang].style].L > 17 then rang = rang % #liste + 1 end -- la limousine ne tient pas sur l'aire
		local suivante = liste[rang]
		local ancienne = vitrines[e.poste]
		if ancienne and A.estPret(suivante.style) then
			e.choix = rang
			ancienne.m:Destroy()
			vitrines[e.poste] = nil
			e.poste:SetAttribute("style", suivante.style)
			e.poste:SetAttribute("couleur", C.RGB(suivante.couleur))
		end
	end
	-- Les laveurs avancent tous ensemble d'une place à l'autre : ils ne se gênent jamais
	local pas, dedans = u // ETAPE, u % ETAPE
	for k, h in e.gens do
		local n = pas + (k - 1) * (if #e.gens <= 3 then 2 else 1)
		local de, vers = arrets[n % #arrets + 1], arrets[(n + 1) % #arrets + 1]
		if vers <= de then vers += longueur end
		local marche = dedans * 5.5 < vers - de
		local x, z, dx, dz = surLeTour(de + math.min(vers - de, dedans * 5.5))
		if not marche then dx, dz = if math.abs(x) > 1 then -x else 0, if math.abs(x) > 1 then 0 else -z end -- il se tourne vers la voiture
		pose(h, if marche then MARCHE else FROTTER, if marche then 0.9 else 0.7)
		h.cap += ((math.atan2(-dx, -dz) - h.cap + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 9)
		h.racine.CFrame = place * CFrame.new(x, h.haut - 0.3, z) * CFrame.Angles(0, h.cap, 0)
		if t > h.dit then
			h.dit = t + math.random(20, 45)
			parler(h, auHasard(REPLIQUES))
		end
		taire(h, t)
	end
end

---------------------------------------------------------------
-- LES CLIENTS : ils sortent de chez eux, viennent voir le laveur, rentrent, et reviennent dire merci à la fin
---------------------------------------------------------------
local clients = {} -- modèle -> son état
local function trierClients()
	for m in clients do
		if not m:IsDescendantOf(workspace) then clients[m] = nil end
	end
	for _, chantier in chantiers:GetChildren() do
		local m = chantier:FindFirstChild("Client")
		local racine, tete = m and m:FindFirstChild("HumanoidRootPart"), m and m:FindFirstChild("Head")
		local sol, porte, place = m and m:GetAttribute("sol"), m and m:GetAttribute("porte"), m and m:GetAttribute("place")
		if racine and tete and place and not clients[m] then
			local fin = sol:PointToObjectSpace(place.Position)
			local points = { porte, Vector3.new(porte.X, 0.6, -17.5), Vector3.new(porte.X, 0.2, -14), Vector3.new(fin.X, 0.2, -11.5), fin }
			local route, total = {}, 0
			for i = 1, #points - 1 do
				local d = (points[i + 1] - points[i]).Magnitude
				route[i] = { a = points[i], b = points[i + 1], debut = total, d = d }
				total += d
			end
			clients[m] = { m = m, racine = racine, haut = m:GetAttribute("haut"), pistes = {}, sol = sol, route = route, total = total, u = 0, cap = 0, patron = tonumber(chantier.Name) }
		end
	end
end
local function animerClient(h, dt, t)
	local scene = h.m:GetAttribute("scene")
	local bulle, parler = h.m:FindFirstChild("Bulle", true), h.m:FindFirstChild("Parler", true)
	if scene ~= h.scene then
		h.scene, h.depuis, h.part, h.salue = scene, t, nil, false
	end
	local but = if scene == "arrive" or scene == "parle" or scene == "fini" then h.total else 0
	if scene == "parle" then
		-- Il écoute jusqu'à la fin du dialogue, dit au revoir, puis rentre
		local moi = Players.LocalPlayer
		local occupe = if h.patron == moi.UserId then moi:GetAttribute("Dialogue") == true else t - h.depuis < 5
		if not h.part and not occupe and t - h.depuis > 1 then
			h.part = t + 1.3
			geste(h, SALUT)
			if bulle then bulle:FindFirstChildOfClass("TextLabel").Text = "À tout à l'heure !" end
		end
		if h.part and t > h.part then but = 0 end
		if h.part and parler and parler.Enabled then parler.Enabled = false end -- on ne parle pas à travers la porte
	end
	local avance = math.clamp(but - h.u, -7 * dt, (if scene == "fini" then 11 else 9) * dt)
	h.u += avance
	local marche = math.abs(avance) > 1e-4
	pose(h, if marche then MARCHE else REPOS, if marche then 1.5 else 1)
	local pas = h.route[#h.route]
	for _, r in h.route do
		if h.u <= r.debut + r.d then pas = r break end
	end
	local ici = pas.a:Lerp(pas.b, math.clamp((h.u - pas.debut) / pas.d, 0, 1))
	local vers = if avance < 0 then pas.a - pas.b else pas.b - pas.a
	local patron = Players:GetPlayerByUserId(h.patron or 0)
	local perso = patron and patron.Character
	if not marche and perso then vers = h.sol:PointToObjectSpace(perso:GetPivot().Position) - ici end -- arrêté : il regarde le laveur
	if vers.X * vers.X + vers.Z * vers.Z > 0.01 then
		local ecart = (math.atan2(-vers.X, -vers.Z) - h.cap + math.pi) % (2 * math.pi) - math.pi
		h.cap += ecart * math.min(1, dt * 8)
	end
	h.racine.CFrame = h.sol * CFrame.new(ici.X, ici.Y + h.haut, ici.Z) * CFrame.Angles(0, h.cap, 0)
	if bulle then bulle.Enabled = h.u > 2.5 end -- rien ne dépasse quand il est dans la maison
	if not marche and h.u > 1 and not h.salue then
		h.salue = true
		h.geste = t + 6
		if scene == "arrive" then geste(h, SALUT) elseif scene == "fini" then geste(h, if h.m:GetAttribute("ravi") then BRAVO else SALUT) end
	elseif not marche and h.salue and (scene == "arrive" or scene == "fini") and t > h.geste then -- il attend : il montre sa voiture ; à la fin, il fête ça
		h.geste = t + 6
		geste(h, if scene == "arrive" then MONTRE elseif h.m:GetAttribute("ravi") then BRAVO else SALUT)
	end
end

---------------------------------------------------------------
-- À CHAQUE IMAGE
---------------------------------------------------------------
local prochaineVerif, premier = 0, os.clock()
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local t, ici = os.clock(), camera.CFrame.Position
	local rue = rueIci(ici.Z)
	if t > prochaineVerif then -- deux fois par seconde : qui faut-il montrer ?
		prochaineVerif = t + 0.5
		relireLavages()
		trierVitrines(ici)
		trierEquipes(ici)
		trierClients()
		if rue.cle == "ville" then allumerFeux(lampeAllumee(t)) end
		local crees = 0 -- pas trop de nouveaux habitants d'un coup, pour ne jamais saccader
		if #passants < PASSANTS then
			for _ = 1, 3 do
				local k = #passants + 1
				local h = k <= PASSANTS and naitre(false)
				if not h then break end
				h.sens, h.trottoir = if k % 2 == 0 then 1 else -1, if k % 3 == 0 then 2 else 1
				h.x, h.ecart = ici.X + ((k * 0.618) % 1 * 2 - 1) * TOUR, h.sens * 1.3 + (k % 3 - 1) * 0.35
				h.vitesse, h.cap = 4.6 + (k * 7) % 5 * 0.55, 0
				h.arret, h.pause, h.envie = 0, t + 3, (k * 11) % 17 - 8
				if k % 5 == 2 then h.chien = chien(k) end
				table.insert(passants, h)
			end
		end
		if #voitures < VOITURES then
			local style = TRAFIC[#voitures % #TRAFIC + 1][1]
			if A.estPret(style) or t - premier > 45 then table.insert(voitures, fabriquerVoiture(#voitures + 1)) end
		end
		for _, s in scenes do
			local d = (s.cf.Position - ici).Magnitude
			if s.acteurs and d > VUE + 25 then
				ranger(s)
			elseif not s.acteurs and d < VUE and crees < 3 and #modeles:GetChildren() > P.ADULTES then
				installer(s)
				crees += 1
			end
		end
	end
	for _, h in passants do avancerPassant(h, dt, t, rue, ici) end
	for _, v in voitures do avancerVoiture(v, dt, rue, ici) end
	if rue.cle == "montagne" then avancerTelecabines(t) end
	for _, h in clients do
		if h.patron == Players.LocalPlayer.UserId or (h.sol.Position - ici).Magnitude < VUE then animerClient(h, dt, t) end
	end
	if rue.base then
		tournerVitrines(t)
		voilerVitrines(dt)
		for _, e in equipes do
			if e.poste:IsDescendantOf(workspace) then animerEquipe(e, dt, t) end
		end
	end
	for _, s in scenes do
		if s.acteurs then animerScene(s, dt, t) end
	end
end)
