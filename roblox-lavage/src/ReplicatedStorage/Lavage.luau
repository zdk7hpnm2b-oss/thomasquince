--[[ LAVAGE : la physique du nettoyage.
     1) Les règles, communes au serveur (qui juge) et à l'écran (qui réagit tout de suite).
     2) Le rendu : boue, mousse qui gonfle, coule et goutte, eau qui perle. Fait sur l'écran de chaque joueur. ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local Matiere = require(script.Parent:WaitForChild("Matiere"))
local L = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, BOUE, EAU = Color3.new(1, 1, 1), rgb(104, 80, 54), rgb(206, 232, 250)

---------------------------------------------------------------
-- 1) LES RÈGLES. État d'un point : 0 sale, 1 mousse, 2 frotté, 3 mouillé, 4 propre. q = avancée vers l'état suivant (0 à 1)
---------------------------------------------------------------
-- Étapes 6 à 8 : l'intérieur (voir Cabine.luau)
L.AVANT, L.APRES = { 0, 1, -1, 2, 3, 0, 0, 0, 4 }, { 1, 2, -1, 3, 4, 4, 4, 4, 5 } -- 5 = lustré

function L.points(style, sol)
	local f, points = Formes[style], {}
	for i = 1, #f.points, 6 do
		local pos = Vector3.new(f.points[i], f.points[i + 1], f.points[i + 2])
		local n = Vector3.new(f.points[i + 3], f.points[i + 4], f.points[i + 5]).Unit
		local z = n:Cross(if math.abs(n.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis).Unit
		local k = #points + 1
		local base = sol * CFrame.fromMatrix(pos, n, z:Cross(n), z) -- X sort de la carrosserie, Y monte le long
		points[k] = {
			loc = pos, nloc = n, avant = pos.Z / f.L, e = 0, q = 0, base = base, position = base.Position, normale = base.RightVector,
			haut = pos.Y / f.H, libre = pos.Y - f.bas, -- libre = hauteur au-dessus du bas de caisse
			 raide = math.abs(n.Y) < 0.8, h1 = k * 0.618034 % 1, h2 = k * 0.754878 % 1,
		}
	end
	return points
end

-- Les zones que le client peut demander. Leur saleté est incrustée : il faut frotter plus longtemps.
L.ZONES = {
	toit = function(p) return p.haut > 0.86 and p.nloc.Y > 0.6 end,
	capot = function(p) return p.avant > 0.2 and p.haut < 0.86 and p.nloc.Y > 0.6 end,
	arriere = function(p) return p.avant < -0.42 and p.nloc.Z < -0.4 end,
	bas = function(p) return p.libre < 0.8 and math.abs(p.nloc.X) > 0.6 end,
}
function L.marquer(points, zones)
	for zone, dedans in L.ZONES do
		if string.find(zones, zone, 1, true) then
			for _, p in points do
				if dedans(p) then p.tenace = 2 end
			end
		end
	end
end

function L.roues(style, sol)
	local r, roues = Formes[style].roue, {}
	for _, cote in { -1, 1 } do
		for _, z in { r.av, r.ar } do
			table.insert(roues, { pv = 1, cf = sol * CFrame.new(cote * (r.x + 0.21), r.d / 2, z), d = r.d * 0.76, cote = cote })
		end
	end
	return roues
end

-- Force et forme de la zone nettoyée : outil acheté, saleté, et buse choisie dans le camion
function L.reglage(etape, niveaux, buse, salete)
	if C.Etapes[etape].cle == "lustrage" then return { rayon = 3, long = 1, large = 1, force = 0.6 } end
	local rayon = C.Rayon[niveaux[C.Etapes[etape].cle]]
	if etape == 1 then
		return { rayon = rayon * 1.3, long = 1, large = 1, force = 0.45 }
	elseif etape == 2 then
		return { rayon = rayon, long = 1, large = 1, force = 1.3 / (salete + 0.6) }
	elseif etape == 4 then -- le jet sort en éventail : haut et étroit, il laisse une trace nette
		local b = C.Buses[buse]
		return { rayon = rayon * b.large, long = 1.35, large = 0.75, force = 0.9 * b.force }
	end
	return { rayon = rayon, long = 1, large = 1, force = 0.65 }
end

-- Un coup d'outil. Renvoie les points touchés.
function L.frapper(points, etape, position, axe, r)
	local avant, apres, touches = L.AVANT[etape], L.APRES[etape], {}
	local long, large = math.max(0.8, r.rayon * r.long), math.max(0.8, r.rayon * r.large)
	for _, p in points do
		if p.e == avant then
			local d = p.position - position
			local a, m = d:Dot(axe), d:Dot(d)
			local loin = a * a / (long * long) + math.max(0, m - a * a) / (large * large)
			if loin <= 1 then
				p.q += r.force * (1 - 0.6 * loin) / (if etape == 2 and p.tenace then p.tenace else 1) -- plus fort au centre qu'au bord
				if p.q >= 1 then p.e, p.q = apres, 0 end
				table.insert(touches, p)
			end
		end
	end
	return touches
end

function L.frapperRoue(roues, position, force)
	for _, j in roues do
		if j.pv > 0 and (j.cf.Position - position).Magnitude < 2.2 then
			j.pv = math.max(0, j.pv - 0.075 * force)
			return j
		end
	end
	return nil
end

-- L'état voyage en petits textes : une lettre par point, par paquets de 60
L.PAQUET = 60
function L.coder(points, k)
	local lettres = {}
	for i = (k - 1) * L.PAQUET + 1, math.min(k * L.PAQUET, #points) do
		table.insert(lettres, string.char(40 + points[i].e * 12 + math.floor(points[i].q * 11)))
	end
	return table.concat(lettres)
end
function L.coderRoues(roues)
	local lettres = {}
	for i, j in roues do lettres[i] = string.char(40 + math.ceil(j.pv * 50)) end
	return table.concat(lettres)
end

---------------------------------------------------------------
-- 2) LE RENDU
---------------------------------------------------------------
-- Goutte, bosse de mousse ou plaque de boue : une boule qu'on peut aplatir
-- forme : la vraie matière (Matiere.luau) quand elle est prête
local function galet(parent, couleur, matiere, forme, graine)
	local vraie = forme and Matiere.copier(forme, graine)
	if vraie then
		vraie.Color, vraie.Material = couleur, matiere or M.SmoothPlastic
		vraie.Parent = parent
		return vraie
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Color, p.Material = couleur, matiere or M.SmoothPlastic
	local forme = Instance.new("SpecialMesh")
	forme.MeshType = Enum.MeshType.Sphere
	forme.Parent = p
	p.Parent = parent
	return p
end

local RETOURNE = CFrame.Angles(math.pi, 0, 0)
-- La boue est épaisse en bas de caisse, et devient une fine poussière vers le toit
local function poserBoue(part, p, salete, k)
	local bas = p.tenace ~= nil or p.haut < 0.24 + salete * 0.13 + p.h1 * 0.14
	local coulure = if bas and p.raide then 1.2 + p.h2 * 0.7 else 1.1
	local long = (0.68 + p.h1 * 0.3) * coulure
	if p.raide or p.libre < 0.6 then long = math.min(long, math.max(0.4, p.libre * 1.6)) end -- ne dépasse jamais sous la voiture
	if part:IsA("MeshPart") then -- une couche irrégulière : elle déborde sur ses voisines, et s'efface au bord
		local haut = if p.raide or p.libre < 0.6 then math.min(long * 1.75, math.max(0.6, p.libre * 2 + 0.35)) else long * 1.75
		part.Size = Vector3.new(if bas then 0.12 else 0.06, haut, 1.3 + p.h2 * 0.7)
		part.CFrame = if p.h1 > 0.5 then p.base * RETOURNE else p.base
		part.Transparency = 1 - k * (if bas then 0.7 + p.h1 * 0.25 else 0.2 + salete * 0.1 + p.h2 * 0.12)
		return
	end
	part.Size = Vector3.new(if bas then 0.09 else 0.05, long, 0.62 + p.h2 * 0.3)
	part.CFrame = p.base
	part.Transparency = 1 - k * (if bas then 0.55 + p.h1 * 0.25 else 0.1 + salete * 0.06 + p.h2 * 0.08)
end
local function teinteBoue(p)
	if p.tenace then return rgb(48, 38, 28):Lerp(rgb(86, 66, 44), p.h2 * 0.6) end
	return BOUE:Lerp(if p.h1 > 0.5 then rgb(130, 104, 74) else rgb(84, 64, 44), p.h2 * 0.5)
end

-- Photo des clients : la boue seule, immobile
function L.salir(parent, style, sol, salete)
	for i, p in L.points(style, sol) do
		if p.haut < 0.3 + salete * 0.13 or i % 3 == 0 then
			poserBoue(galet(parent, teinteBoue(p), M.Mud, "boue", i), p, salete, 1)
		end
	end
end

local V = {}
V.__index = V
local MAX_COULURES = 70

-- detail : 2 = la voiture du joueur sur ordinateur, 1 = sur téléphone, 0 = la voiture d'un autre
function L.rendu(lavable, style, sol, salete, couleur, zones, detail)
	local parent = Instance.new("Folder")
	parent.Name = "Matiere"
	parent.Parent = lavable
	local v = setmetatable({
		parent = parent, points = L.points(style, sol), roues = L.roues(style, sol), salete = salete, couleur = couleur,
		sol = sol.Position.Y, detail = detail or 2, actifs = {}, coulures = {}, reserve = {}, nb = 0, tour = 0, verif = 0, sang = 0,
	}, V)
	L.marquer(v.points, zones or "")
	-- La mousse épouse les arêtes : chaque nappe regarde vers la moyenne de ses voisines
	for _, p in v.points do
		local n, ecart = p.normale, 0
		for _, q in v.points do
			local d = (q.position - p.position).Magnitude
			if d < 1.5 and d > 0 then
				n += q.normale * (1.5 - d)
				ecart = math.max(ecart, 1 - q.normale:Dot(p.normale))
			end
		end
		p.arete = math.min(1, ecart * 1.6) -- 0 = tôle plate, 1 = coin
		n = if n.Magnitude > 0.1 then n.Unit else p.normale
		local z = n:Cross(if math.abs(n.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis).Unit
		p.baseM = CFrame.fromMatrix(p.position - n * 0.1 * p.arete, n, z:Cross(n), z)
	end
	for i, p in v.points do
		p.i, p.vu, p.recu = i, { k = 1, m = 0, vm = 0, w = 0, g = 0, s = 0 }, -10
		p.a = galet(parent, teinteBoue(p), M.Mud, "boue", i)
		poserBoue(p.a, p, salete, 1)
	end
	for _, j in v.roues do
		j.recu = -10
		j.boue = A.bloc(parent, Vector3.new(0.16, j.d, j.d), j.cf, rgb(70, 52, 36), M.Mud, "Cylinder")
		j.boue.CanCollide, j.boue.CastShadow = false, false
		j.bosses = {}
		for k = 1, 9 do -- le produit à jantes mousse puis « saigne » en violet
			local a, r = k * 2.4, j.d * (0.1 + k * 0.038)
			local b = galet(parent, rgb(206, 120, 214):Lerp(BLANC, k % 3 * 0.25), nil, "mousse", k)
			b.CFrame = j.cf * CFrame.new(j.cote * 0.1, math.sin(a) * r, math.cos(a) * r)
			b.Transparency = 1
			j.bosses[k] = b
		end
	end
	return v
end

-- La voiture est trop loin : on efface tout ce qui était dessiné dessus
function V:effacer()
	self.parent:Destroy()
end

local function vise(p) -- ce que le point doit montrer : boue k, mousse m, film de savon w, gouttes g
	if p.e == 0 then
		return 1, if p.q > 0 then 0.25 + p.q * 0.6 else 0, 0, 0
	elseif p.e == 1 then
		return 1 - p.q * 0.8, 1 - p.q * 0.62, 0, 0
	elseif p.e == 2 then
		return 0, 0, 1 - p.q * 0.8, 0
	elseif p.e == 3 then
		return 0, 0, 0, 1 - p.q * 0.7
	elseif p.e == 4 and p.q > 0 then -- le produit laisse un voile, puis s'essuie
		return 0, 0, math.sin(p.q * math.pi) * 1.6, 0
	end
	return 0, 0, 0, 0
end

function V:reveiller(p)
	self.actifs[p] = true
end

-- Le serveur a parlé. On garde un instant ce que le joueur vient de faire, pour que rien ne saute à l'écran.
function V:recevoir(k, texte, maintenant)
	for n = 1, #texte do
		local p = self.points[(k - 1) * L.PAQUET + n]
		if p then
			local code = string.byte(texte, n) - 40
			p.se, p.sq = code // 12, code % 12 / 11
			if maintenant - p.recu > 0.7 then self:adopter(p) end
		end
	end
end
function V:adopter(p)
	if p.se and (p.e ~= p.se or math.abs(p.q - p.sq) > 0.1) then
		p.e, p.q = p.se, p.sq
		self.actifs[p] = true
	end
end
function V:recevoirRoues(texte, maintenant)
	for n, j in self.roues do
		local pv = if #texte >= n then (string.byte(texte, n) - 40) / 50 else nil
		if pv and (pv <= 0 or maintenant - j.recu > 0.7) then -- une jante finie l'est toujours, même si je viens de la brosser
			j.pv = pv
			self:peindreRoue(j)
		end
	end
end

function V:peindreRoue(j)
	local actif = 4 * j.pv * (1 - j.pv) -- le produit travaille surtout au milieu du brossage
	j.boue.Transparency = 1 - j.pv * 0.92
	j.boue.Color = rgb(70, 52, 36):Lerp(rgb(140, 50, 160), math.min(1, (1 - j.pv) * 1.6))
	for k, b in j.bosses do
		local d = j.d * (0.14 + k % 3 * 0.05) * (0.3 + actif * 0.7)
		b.Size = Vector3.new(0.14, d, d)
		b.Transparency = if actif < 0.05 then 1 else 0.12
	end
end

-- Le joueur agit : effet immédiat, sans attendre le serveur
function V:frapper(etape, position, axe, reglage, maintenant)
	local touches = L.frapper(self.points, etape, position, axe, reglage)
	for _, p in touches do
		p.recu = maintenant
		self.actifs[p] = true
	end
	if #touches > 0 and etape == 4 then -- la mousse chassée file vers le bas
		for _ = 1, 2 do
			local p = touches[math.random(1, #touches)]
			self:couler(p, if math.random() < 0.5 then self.couleur:Lerp(BLANC, 0.7) else EAU, 0.14 + math.random() * 0.16, 5 + math.random() * 4)
		end
	elseif #touches > 0 and etape == 2 and math.random() < 0.3 then
		self:couler(touches[math.random(1, #touches)], self.couleur:Lerp(BOUE, 0.35), 0.24, 1.6)
	end
	return touches
end
function V:frapperRoue(position, force, maintenant)
	local j = L.frapperRoue(self.roues, position, force)
	if j then
		j.recu = maintenant
		self:peindreRoue(j)
	end
	return j
end

-- Le point voisin juste en dessous : le chemin des coulures le long de la carrosserie
function V:dessous(p)
	if p.bas == nil then
		local mieux, choix = 0.12, false
		for _, autre in self.points do
			local d = autre.position - p.position
			if d.Y < -0.15 then
				local l = d.Magnitude
				if l < 1.5 and -d.Y / l / (0.6 + l) > mieux then
					mieux, choix = -d.Y / l / (0.6 + l), autre
				end
			end
		end
		p.bas = choix
	end
	return p.bas
end

function V:couler(p, couleur, taille, vitesse)
	local part = table.remove(self.reserve)
	if not part then
		if self.nb >= MAX_COULURES then return end
		part = galet(self.parent, couleur)
		self.nb += 1
	end
	part.Color, part.Transparency = couleur, if couleur == EAU then 0.45 else 0.02
	table.insert(self.coulures, { part = part, de = p, t = 0, taille = taille, vitesse = vitesse, pos = p.position + p.normale * 0.1, n = p.normale })
end

function V:avancerCoulures(dt)
	for i = #self.coulures, 1, -1 do
		local c = self.coulures[i]
		local part, d = c.part, c.taille
		if c.flaque then -- au sol : la goutte s'étale puis disparaît
			c.flaque += dt
			local large = d * (1.6 + math.min(1.4, c.flaque * 5))
			part.Size = Vector3.new(large, 0.07, large * 0.85)
			part.CFrame = CFrame.new(c.pos)
			part.Transparency = math.max(part.Transparency, (c.flaque - 3) / 3)
			if c.flaque > 6 then
				part.Transparency = 1
				table.insert(self.reserve, part)
				table.remove(self.coulures, i)
			end
		elseif c.chute then -- elle a quitté la carrosserie : la gravité fait le reste
			c.chute += Vector3.new(0, -42 * dt, 0)
			c.pos += c.chute * dt
			if c.pos.Y <= self.sol + 0.05 then
				c.pos = Vector3.new(c.pos.X, self.sol + 0.05, c.pos.Z)
				c.flaque = 0
			end
			part.Size = Vector3.new(d * 0.75, d * 1.35, d * 0.75)
			part.CFrame = CFrame.new(c.pos)
		else
			local vers = self:dessous(c.de)
			if vers then
				local ecart = vers.position - c.de.position
				c.t += dt * c.vitesse * (0.4 + math.abs(ecart.Unit.Y)) / ecart.Magnitude -- plus c'est raide, plus ça va vite
				local a = math.min(1, c.t)
				local n = c.de.normale:Lerp(vers.normale, a).Unit
				c.pos = c.de.position:Lerp(vers.position, a) + n * 0.1
				part.Size = Vector3.new(d * 0.5, d * (1.3 + c.vitesse * 0.12), d * 0.85)
				local travers = n:Cross(ecart.Unit)
				if travers.Magnitude > 0.05 then
					travers = travers.Unit
					part.CFrame = CFrame.fromMatrix(c.pos, n, travers:Cross(n), travers)
				end
				if c.t >= 1 then c.de, c.t = vers, 0 end
			else
				c.chute = c.de.normale * 1.2
			end
		end
	end
end

-- Anime les points qui changent. Les autres ne coûtent rien.
function V:avancer(dt, maintenant)
	dt = math.min(dt, 1 / 25)
	self.tour += 1
	local doux, points = 1 - math.exp(-9 * dt), self.points
	for p in self.actifs do
		local vu = p.vu
		local k, m, w, g = vise(p)
		-- Au repos, la mousse ne fait plus que glisser doucement : une image sur quatre suffit
		local repos = math.abs(vu.m - m) < 0.01 and math.abs(vu.vm) < 0.05 and math.abs(vu.k - k) + math.abs(vu.w - w) + math.abs(vu.g - g) < 0.02
		local glisse = p.e == 1 and p.raide and vu.s < 1
		if repos and not glisse then self.actifs[p] = nil end
		if not repos or (p.i + self.tour) % 4 == 0 then
			vu.vm += ((m - vu.m) * 190 - vu.vm * 15) * dt -- ressort : la mousse gonfle, dépasse un peu, se pose
			vu.m = math.clamp(vu.m + vu.vm * dt, 0, 1.4)
			vu.k += (k - vu.k) * doux
			vu.w += (w - vu.w) * doux
			vu.g += (g - vu.g) * doux
			vu.s = if glisse then math.min(1, vu.s + dt * (if repos then 4 else 1) * 0.13) elseif p.e == 1 then vu.s else 0
			self:peindre(p, vu)
		end
	end
	self:avancerCoulures(dt)

	-- La mousse épaisse goutte toute seule
	self.sang += dt
	if self.sang > 0.09 then
		self.sang = 0
		local p = points[math.random(1, #points)]
		if p.e == 1 and p.raide then
			self:couler(p, self.couleur:Lerp(BLANC, 0.65), 0.3 + math.random() * 0.25, 0.7 + math.random() * 0.8)
		elseif p.e == 3 and p.raide then
			self:couler(p, EAU, 0.14 + math.random() * 0.08, 2.5)
		end
	end
	self.verif += dt
	if self.verif > 0.35 then
		self.verif = 0
		for _, p in points do
			if p.se and maintenant - p.recu > 0.9 then self:adopter(p) end
		end
	end
end

-- La couleur de la mousse à cet endroit, plus ou moins blanchie. La mousse arc-en-ciel change le long de la voiture.
function V:teinte(p, blanc)
	return (if self.arc then Color3.fromHSV((p.avant + p.haut * 0.35 + 1) * 1.1 % 1, 0.85, 1) else self.couleur):Lerp(BLANC, blanc * (if self.arc then 0.7 else 1))
end

function V:peindre(p, vu)
	local a, b = p.a, p.b
	-- Petit relief à côté de chaque point : éclat de boue, paquet de mousse ou deuxième goutte
	local role = if vu.m > 0.3 then "mousse" elseif vu.k > 0.15 and (p.tenace or p.haut < 0.45) then "boue" elseif vu.g > 0.1 then "eau" else nil
	if self.detail == 0 or self.detail == 1 and role ~= "mousse" then role = nil end
	-- La giclée de boue a sa propre forme : on la range quand la mousse arrive
	local cle = if role == "boue" then "eclats" elseif role then "c" else p.cle
	if p.cle and cle ~= p.cle then p[p.cle].Transparency = 1 end
	p.cle = cle
	local c = cle and p[cle]
	if role and not c then
		c = galet(self.parent, BLANC, nil, if role == "boue" then "eclats" else "mousse", p.i)
		p[cle] = c
	end
	if c then
		if role ~= p.modeC then
			p.modeC = role
			if role == "mousse" then c.Material, c.Reflectance, c.Color = M.Snow, 0, self:teinte(p, 0.55 + p.h1 * 0.12)
			elseif role == "boue" then c.Material, c.Reflectance, c.Color = M.Mud, 0, teinteBoue(p):Lerp(rgb(150, 124, 92), 0.25)
			elseif role == "eau" then c.Material, c.Reflectance, c.Color = M.Glass, 0.2, EAU end
		end
		local dy, dz = math.min(1, p.libre * 0.6) * (p.h2 - 0.5) * 1.1, (p.h1 - 0.5) * 1.1
		if role == "mousse" then
			local d = (0.45 + p.h2 * 0.6) * math.min(1.1, vu.m)
			c.Size, c.Transparency = if c:IsA("MeshPart") then Vector3.new(d * 0.6, d * 1.15, d * 1.3) else Vector3.new(d * 0.55, d * 0.95, d * 1.15), 0
			c.CFrame = p.base * CFrame.new(0.13 * vu.m, dy - vu.s * 0.2, dz)
		elseif role == "boue" then
			local d = if c:IsA("MeshPart") then 0.75 + p.h1 * 0.5 else 0.12 + p.h1 * 0.22 -- une giclée, ou une seule tache
			c.Size, c.Transparency = Vector3.new(0.07, d * (1 + p.h2), d), 1 - vu.k * 0.8
			c.CFrame = p.base * CFrame.new(0, dy, dz) * CFrame.Angles(p.h1 * 6, 0, 0)
		elseif role == "eau" then
			local d = (0.05 + p.h2 * 0.1) * vu.g
			c.Size, c.Transparency = Vector3.new(d * 0.6, d * (if p.raide then 1.6 else 1), d), 0.35
			c.CFrame = p.base * CFrame.new(0.02, dy, dz)
		else
			c.Transparency = 1
		end
	end
	-- Dessous : la boue, ou les gouttes d'eau
	if vu.k > 0.03 then
		if p.modeA then
			p.modeA, a.Color, a.Material, a.Reflectance = nil, teinteBoue(p), M.Mud, 0
		end
		poserBoue(a, p, self.salete, vu.k)
	elseif vu.g > 0.04 then
		if p.modeA ~= "eau" then
			p.modeA, a.Color, a.Material, a.Reflectance = "eau", EAU, M.Glass, 0.18
		end
		local d = (0.08 + p.h1 * p.h1 * 0.15) * vu.g
		a.Size = Vector3.new(d * 0.55, d * (if p.raide then 1.1 + p.h2 else 1), d)
		a.CFrame = p.base * CFrame.new(0.02, (p.h2 - 0.5) * 0.4, (p.h1 - 0.5) * 0.4)
		a.Transparency = 0.35
	else
		a.Transparency = 1
	end
	-- Dessus : la mousse épaisse, ou le film de savon
	local voile = vu.m <= 0.03 and vu.w > 0.03 and p.h1 >= 0.22 -- grande plaque de savon presque transparente
	if p.voile and not voile then p.voile.Transparency = 1 end
	if vu.m <= 0.03 and vu.w <= 0.03 or voile then
		if b then b.Transparency = 1 end
		if not voile then return end
	end
	if voile then
		local f = p.voile
		if not f then
			f = galet(self.parent, self:teinte(p, 0.65), nil, "boue", p.i + 1)
			p.voile = f
		end
		f.Transparency = 1 - vu.w * (if f:IsA("MeshPart") then 0.3 else 0.16)
		f.Size = if f:IsA("MeshPart") then Vector3.new(0.07, 2, 1.9) else Vector3.new(0.07, 1.5, 1.3)
		f.CFrame = p.base * CFrame.Angles(p.h2 * 6, 0, 0)
		return
	end
	if not b then
		b = galet(self.parent, BLANC, nil, "mousse", p.i)
		p.b = b
	end
	if vu.m > 0.03 then
		if p.modeB ~= "mousse" then p.modeB, b.Material = "mousse", M.Snow end -- grain fin et irrégulier, comme de la vraie mousse
		local frotte = if p.e == 1 then p.q else 0
		b.Color = self:teinte(p, 0.5 + p.h2 * 0.12):Lerp(BOUE, frotte * 0.3) -- en frottant, la mousse se salit
		b.Transparency = 0
		local large = 0.6 + math.min(1, vu.m) * 1.2 -- une nappe onctueuse : fine et large, les bords se fondent
		b.Size = Vector3.new(0.46 * vu.m * (0.75 + p.h1 * 0.5), math.min(large * (0.9 + p.h2 * 0.35) * (1 + vu.s * 0.35), math.max(0.8, p.libre * 2 + 0.5)), large * (0.9 + p.h1 * 0.35))
		b.CFrame = p.base * CFrame.new(0.03, -vu.s * math.min(0.3, p.libre * 0.3), 0)
		if b:IsA("MeshPart") then
			local e = 1 - 0.24 * p.arete
			b.Size *= Vector3.new(1.1 + 0.5 * p.arete, 1.15 * e, 1.15 * e)
			b.CFrame = p.baseM * CFrame.new(0, -vu.s * math.min(0.3, p.libre * 0.3), 0)
		end
	else
		if p.modeB ~= "film" then
			p.modeB, b.Material, b.Color = "film", M.SmoothPlastic, self:teinte(p, 0.65)
		end
		-- petits paquets de mousse oubliés par le gant
		local d = (0.16 + p.h2 * 0.3) * vu.w
		b.Transparency = 0.05
		b.Size = Vector3.new(d * 0.6, d, d * 1.5)
		b.CFrame = p.base * CFrame.new(0, (p.h2 - 0.5) * 0.5, 0) * CFrame.Angles(p.h2 * 6, 0, 0)
	end
end

return L
