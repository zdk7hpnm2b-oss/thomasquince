--[[ ATELIER : sculpte les carrosseries (outils/carrosseries.py), pose les roues et la saleté.
     Chaque forme n'est sculptée qu'une fois, puis copiée. ]]
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local C = require(script.Parent:WaitForChild("Config"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local A = {}

function A.bloc(parent, taille, cframe, couleur, matiere, forme)
	local p = Instance.new(if forme == "WedgePart" then "WedgePart" else "Part")
	if forme and forme ~= "WedgePart" then
		p.Shape = Enum.PartType[forme]
	end
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CastShadow = taille.X * taille.Y * taille.Z > 0.8 -- les petits détails ne font pas d'ombre : jeu plus fluide
	p.Parent = parent
	return p
end
local bloc = A.bloc

---------------------------------------------------------------
-- SCULPTURE
---------------------------------------------------------------
local NOIR, BLANC = Color3.fromRGB(22, 23, 26), Color3.new(1, 1, 1)
local TYPES = { B = nil, W = "WedgePart", C = "Cylinder" }

local function primitives(liste)
	local pieces = {}
	for i, f in liste do
		local cf = CFrame.fromMatrix(Vector3.new(f[5], f[6], f[7]),
			Vector3.new(f[8], f[9], f[10]):Cross(Vector3.new(f[11], f[12], f[13])),
			Vector3.new(f[8], f[9], f[10]), Vector3.new(f[11], f[12], f[13]))
		pieces[i] = bloc(nil, Vector3.new(f[2], f[3], f[4]), cf, BLANC, nil, TYPES[f[1]])
	end
	return pieces
end

-- Pendant la sculpture, collisions minimales (bien plus rapide). Précises seulement sur le résultat, pour viser juste.
local OPTIONS = { SplitApart = false, CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
local PRECIS = { SplitApart = false, CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition, RenderFidelity = Enum.RenderFidelity.Precise }

local function assembler(liste)
	local pieces = primitives(liste)
	local premiere = table.remove(pieces, 1)
	if #pieces == 0 then return premiere end
	return GeometryService:UnionAsync(premiere, pieces, OPTIONS)[1]
end
local function commun(a, b, options)
	return GeometryService:IntersectAsync(a, { b }, options or OPTIONS)[1]
end

local ASPECT = {
	peinture = { BLANC, Enum.Material.SmoothPlastic, 0.12 },
	verre = { Color3.fromRGB(16, 20, 26), Enum.Material.Glass, 0.22 },
	phare = { Color3.fromRGB(226, 234, 242), Enum.Material.Glass, 0.25 },
	jour = { Color3.fromRGB(255, 252, 240), Enum.Material.Neon, 0 },
	feu = { Color3.fromRGB(190, 14, 22), Enum.Material.Neon, 0 },
	noir = { NOIR, Enum.Material.Plastic, 0 },
}

local function sculpter(style)
	local f = Formes[style]
	local corps = commun(commun(assembler(f.P), assembler(f.Q)), assembler(f.R))
	corps = GeometryService:SubtractAsync(corps, primitives(f.trous), OPTIONS)[1]
	local modele = Instance.new("Model")
	modele.Name = style
	local zones = {}
	for nom, formes in f.zones do
		if #formes > 0 then
			local zone = assembler(formes)
			table.insert(zones, zone)
			local morceau = commun(corps, zone, if nom == "verre" then PRECIS else OPTIONS)
			if morceau then
				morceau.Name = nom
				morceau.Parent = modele
			end
		end
	end
	for _, p in primitives(f.creux) do
		table.insert(zones, p)
	end
	local peinture = GeometryService:SubtractAsync(corps, zones, PRECIS)[1]
	peinture.Name = "peinture"
	peinture.Parent = modele
	return modele
end

-- Carrosserie en pièces simples : toujours disponible tout de suite, en attendant (ou à la place de) la sculpture.
local DOS = CFrame.Angles(0, math.pi, 0)
local function simple(style)
	local f = Formes[style]
	local modele = Instance.new("Model")
	modele.Name = style
	local h, avant = f.ceinture - f.bas, f.L / 2
	local function piece(nom, x, y, z, dx, dy, dz, forme, angle)
		local cf = CFrame.new(dx, dy, dz)
		bloc(modele, Vector3.new(x, y, z), if angle then cf * angle else cf, BLANC, nil, forme).Name = nom
	end
	for _, z in { f.roue.av, f.roue.ar } do -- passages de roue
		piece("noir", f.l + 0.06, f.roue.d * 1.22, f.roue.d * 1.22, 0, f.roue.d / 2 + 0.05, z, "Cylinder")
	end
	if style == "camion" then
		-- Caisse creuse, ouverte à l'arrière
		for _, x in { -3.75, 3.75 } do
			piece("peinture", 0.3, 6.6, 11.5, x, 5, -3.75)
			piece("noir", 0.34, 0.5, 18.6, x, 1.6, 0)
			piece("peinture", 0.3, 0.7, 8.6, x * 0.98, 8.2, -2.2)
		end
		piece("peinture", 7.4, 0.35, 13.6, 0, 8.45, -2.7)
		piece("noir", 7.2, 0.4, 11.5, 0, 1.6, -3.75)
		-- Cabine : bas de caisse, capot plongeant, pare-brise incliné
		piece("peinture", 7.8, 2.9, 6.8, 0, 3.15, 5.4)
		piece("peinture", 7.4, 3.8, 2.3, 0, 6.5, 3.1)
		piece("verre", 7.46, 2.1, 1.7, 0, 6.5, 3.2)
		piece("peinture", 7.4, 0.35, 2, 0, 8.4, 4.7)
		piece("verre", 7.1, 3.7, 3.2, 0, 6.45, 5.85, "WedgePart", DOS)
		piece("peinture", 7.8, 1.1, 2.4, 0, 4.6, 7.6, "WedgePart", DOS)
		piece("noir", 7.9, 0.95, 0.9, 0, 1.75, 9.05)
		piece("noir", 3.6, 0.9, 0.12, 0, 3.4, 8.86)
		for _, x in { -2.9, 2.9 } do
			piece("phare", 1.5, 0.95, 0.2, x, 3.55, 8.8)
			piece("jour", 1.3, 0.14, 0.24, x, 3.02, 8.82)
			piece("feu", 0.5, 1.8, 0.2, x * 1.27, 4.4, -9.5)
		end
	else
		piece("noir", f.l - 0.1, 0.4, f.L - 0.5, 0, f.bas + 0.15, 0)
		piece("peinture", f.l, h * 0.78, f.L - 0.3, 0, f.bas + h * 0.45, 0)
		piece("peinture", f.l - 0.1, h * 0.2, f.L * 0.62, 0, f.ceinture - h * 0.1, -f.L * 0.18)
		piece("peinture", f.l - 0.1, h * 0.2, f.L * 0.35, 0, f.ceinture - h * 0.1, f.L * 0.305, "WedgePart", DOS)
		local ht = f.H - f.ceinture
		piece("verre", f.l - 0.9, ht - 0.15, f.L * 0.32, 0, f.ceinture + ht / 2 - 0.05, -f.L * 0.12)
		piece("verre", f.l - 1, ht - 0.15, f.L * 0.17, 0, f.ceinture + ht / 2 - 0.05, f.L * 0.125, "WedgePart", DOS)
		piece("verre", f.l - 1, ht - 0.15, f.L * 0.12, 0, f.ceinture + ht / 2 - 0.05, -f.L * 0.34, "WedgePart")
		piece("peinture", f.l - 0.8, 0.2, f.L * 0.34, 0, f.H - 0.1, -f.L * 0.12)
		for _, x in { -1, 1 } do
			piece("phare", f.l * 0.24, h * 0.24, 0.2, x * f.l * 0.35, f.bas + h * 0.6, avant - 0.12)
			piece("feu", f.l * 0.26, h * 0.2, 0.2, x * f.l * 0.34, f.bas + h * 0.64, -avant + 0.12)
		end
		piece("noir", f.l * 0.4, h * 0.26, 0.2, 0, f.bas + h * 0.36, avant - 0.12)
	end
	return modele
end

local function finir(modele)
	for _, p in modele:GetChildren() do
		local a = ASPECT[p.Name]
		p.Color, p.Material, p.Reflectance = a[1], a[2], a[3]
		p.Anchored = true
		if p:IsA("PartOperation") then
			p.UsePartColor = true
			p.SmoothingAngle = 32
		end
		if p.Name ~= "peinture" and p.Name ~= "verre" then
			p.CanCollide = false
		end
	end
	modele.WorldPivot = CFrame.identity
	return modele
end

-- Les sculptures finies sont rangées dans ReplicatedStorage : l'écran des clients s'en sert aussi.
local rangement
if RunService:IsServer() then
	rangement = Instance.new("Folder")
	rangement.Name = "Carrosseries3D"
	rangement.Parent = ReplicatedStorage
else
	rangement = ReplicatedStorage:WaitForChild("Carrosseries3D")
end
A.rangement = rangement
local commence, secours = {}, {}

function A.estPret(style)
	return rangement:FindFirstChild(style) ~= nil
end

-- Lance la sculpture (serveur) sans jamais bloquer le jeu
local function sculpterEnFond(style)
	if commence[style] or not RunService:IsServer() then return end
	commence[style] = true
	task.spawn(function()
		local ok, modele = pcall(sculpter, style)
		if ok then ok, modele = pcall(finir, modele) end
		if ok then
			modele.Parent = rangement
		else
			warn("Sculpture simplifiée pour " .. style .. " : " .. tostring(modele))
			commence[style] = "refusee"
		end
	end)
end

-- Attend une sculpture, mais jamais plus de « delai » secondes
function A.attendre(style, delai)
	sculpterEnFond(style)
	local fin = os.clock() + delai
	while not A.estPret(style) and commence[style] ~= "refusee" and os.clock() < fin do
		task.wait(0.1)
	end
	return A.estPret(style)
end

local function obtenir(style)
	local modele = rangement:FindFirstChild(style)
	if modele then return modele end
	secours[style] = secours[style] or finir(simple(style))
	return secours[style]
end

-- À lancer au démarrage : les voitures sont prêtes avant d'en avoir besoin.
function A.preparer()
	for _, q in C.Quartiers do
		for _, v in q.voitures do
			A.attendre(v.style, 20)
		end
	end
end

---------------------------------------------------------------
-- VÉHICULE COMPLET. chrome = jantes brillantes
---------------------------------------------------------------
function A.vehicule(parent, style, couleur, cf, chrome)
	local f = Formes[style]
	local m = obtenir(style):Clone()
	m.Name = "Vehicule"
	m:PivotTo(cf)
	local peinture = m:FindFirstChild("peinture")
	for _, p in m:GetChildren() do
		if p.Name == "peinture" then p.Color = couleur end
	end
	local function piece(taille, position, teinte, matiere, forme)
		local p = bloc(m, taille, cf * position, teinte, matiere, forme)
		p.CanCollide = false
		return p
	end

	-- Plaques, poignées, rétroviseurs, échappement
	local bout = f.L / 2
	for _, sens in { 1, -1 } do
		local y = f.bas + (if style == "camion" and sens == -1 then 0.1 elseif sens == 1 then 0.45 else 1)
		piece(Vector3.new(1.9, 0.44, 0.1), CFrame.new(0, y, sens * (bout + 0.02)), BLANC)
		piece(Vector3.new(0.22, 0.44, 0.12), CFrame.new(-0.84, y, sens * (bout + 0.02)), Color3.fromRGB(30, 70, 190))
	end
	for _, cote in { -1, 1 } do
		for _, p in f.poignees do
			piece(Vector3.new(0.14, 0.15, 0.75), CFrame.new(cote * (f.l / 2 + 0.01), p[2], p[1]), Color3.fromRGB(190, 195, 200), Enum.Material.Metal)
		end
		local x = cote * (f.l / 2 + 0.28)
		piece(Vector3.new(0.75, 0.55, 0.42), CFrame.new(x, f.retro[2], f.retro[1]), couleur)
		piece(Vector3.new(0.6, 0.42, 0.06), CFrame.new(x, f.retro[2], f.retro[1] - 0.22), Color3.fromRGB(170, 190, 205), Enum.Material.Glass)
		if style ~= "camion" then
			piece(Vector3.new(0.6, 0.34, 0.34), CFrame.new(cote * f.l * 0.28, f.bas + 0.05, -bout + 0.1) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(150, 152, 158), Enum.Material.Metal, "Cylinder")
		end
	end

	-- Roues : pneu, disque de frein, jante à branches, écrou central
	local r, jantes = f.roue, {}
	local metal = if chrome then Color3.fromRGB(236, 240, 246) else Color3.fromRGB(172, 178, 188)
	for _, cote in { -1, 1 } do
		for _, z in { r.av, r.ar } do
			local x = cote * (r.x - 0.42)
			local centre = CFrame.new(x, r.d / 2, z)
			piece(Vector3.new(0.95, r.d, r.d), centre, Color3.fromRGB(26, 26, 28), Enum.Material.Rubber, "Cylinder")
			local face = CFrame.new(cote * 0.45, 0, 0)
			piece(Vector3.new(0.08, r.d * 0.74, r.d * 0.74), centre * face, metal, Enum.Material.Metal, "Cylinder")
			piece(Vector3.new(0.08, r.d * 0.66, r.d * 0.66), centre * face * CFrame.new(cote * 0.02, 0, 0), Color3.fromRGB(38, 39, 43), Enum.Material.Metal, "Cylinder")
			piece(Vector3.new(0.05, r.d * 0.4, r.d * 0.4), centre * face * CFrame.new(cote * 0.05, 0, 0), Color3.fromRGB(110, 112, 116), Enum.Material.Metal, "Cylinder")
			for k = 0, 4 do
				local tour = CFrame.Angles(k * math.pi * 2 / 5, 0, 0)
				piece(Vector3.new(0.12, r.d * 0.33, r.d * 0.1), centre * face * CFrame.new(cote * 0.07, 0, 0) * tour * CFrame.new(0, r.d * 0.17, 0), metal, Enum.Material.Metal)
			end
			piece(Vector3.new(0.16, r.d * 0.15, r.d * 0.15), centre * face * CFrame.new(cote * 0.08, 0, 0), metal, Enum.Material.Metal, "Cylinder")
			table.insert(jantes, { cf = cf * centre * face * CFrame.new(cote * 0.18, 0, 0), d = r.d * 0.76 })
		end
	end
	m.Parent = parent
	return m, f, jantes, peinture
end

---------------------------------------------------------------
-- SALETÉ : une goutte / tache / boule de mousse par point de la carrosserie
---------------------------------------------------------------
function A.salete(parent, cf, f, roues)
	local plaques, jantes = {}, {}
	for i = 1, #f.points, 6 do
		local pos = Vector3.new(f.points[i], f.points[i + 1], f.points[i + 2])
		local n = Vector3.new(f.points[i + 3], f.points[i + 4], f.points[i + 5]).Unit
		local aide = if math.abs(n.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
		local z = n:Cross(aide).Unit
		local p = bloc(parent, Vector3.one, cf * CFrame.fromMatrix(pos, n, z:Cross(n), z) * CFrame.Angles(math.random() * 6, 0, 0), BLANC)
		p.Name = "Tache"
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		table.insert(plaques, { part = p, base = p.CFrame, position = p.Position, etat = 0, pv = 1, taille = 0.8 + math.random() * 0.4 })
	end
	for _, r in roues do
		local p = bloc(parent, Vector3.new(0.16, r.d, r.d), r.cf, Color3.fromRGB(74, 54, 38), Enum.Material.Mud, "Cylinder")
		p.Name = "Jante"
		p.CanCollide = false
		p.CastShadow = false
		table.insert(jantes, { part = p, pv = 1 })
	end
	return plaques, jantes
end

-- 0 sale, 1 mousse, 2 frotté, 3 gouttes d'eau, 4 propre
function A.peindre(p, etat, niveauMousse)
	local part, t = p.part, p.taille
	p.etat = etat
	part.Transparency = 0
	if etat == 0 then
		local n = math.random(-12, 12)
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.05, 1.08 * t, (0.9 + math.random() * 0.3) * t)
		part.CFrame = p.base
		part.Color = Color3.fromRGB(112 + n, 86 + n, 58 + n)
		part.Material = Enum.Material.Mud
		part.Transparency = 0.05 + math.random() * 0.35
	elseif etat == 1 then
		local d = 1.5 * t
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(d, d, d)
		part.CFrame = p.base * CFrame.new(-0.12 - math.random() * 0.15, 0, 0)
		part.Color = C.RGB(C.CouleurMousse[niveauMousse]):Lerp(BLANC, math.random() * 0.5)
		part.Material = Enum.Material.Snow
	elseif etat == 2 then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(0.05, t, t)
		part.CFrame = p.base
		part.Color = Color3.fromRGB(240, 246, 252)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.6
	elseif etat == 3 then
		local d = 0.5 * t
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(d, d, d)
		part.CFrame = p.base * CFrame.new(-0.08, 0, 0)
		part.Color = Color3.fromRGB(190, 225, 250)
		part.Material = Enum.Material.Glass
		part.Transparency = 0.25
	else
		part.Transparency = 1
	end
end

-- La peinture passe de terne à brillante. propre : 0 → 1
function A.briller(peinture, couleur, propre, cire)
	local boue = Color3.fromRGB(116, 100, 78)
	for _, p in peinture.Parent:GetChildren() do
		if p.Name == "peinture" then
			p.Color = couleur:Lerp(boue, 0.6 * (1 - propre))
			p.Reflectance = propre * (0.14 + 0.03 * cire)
		end
	end
end

return A
