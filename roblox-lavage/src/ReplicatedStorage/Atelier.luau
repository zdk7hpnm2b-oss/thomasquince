--[[ ATELIER : sculpte les carrosseries (outils/carrosseries.py), pose les roues.
     Chaque forme n'est sculptée qu'une fois, puis copiée. ]]
local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local C = require(script.Parent:WaitForChild("Config"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local A = {}

local GRAINS = { [Enum.Material.Limestone] = true, [Enum.Material.Concrete] = true, [Enum.Material.Plaster] = true, [Enum.Material.Slate] = true, [Enum.Material.Sandstone] = true, [Enum.Material.WoodPlanks] = true }
function A.bloc(parent, taille, cframe, couleur, matiere, forme)
	local p = Instance.new(if forme == "WedgePart" then "WedgePart" else "Part")
	if forme and forme ~= "WedgePart" then
		p.Shape = Enum.PartType[forme]
	end
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	-- Sur une petite pièce (rebord, encadrement, marche), le grain de la pierre fait une bouillie floue : on la laisse lisse
	if GRAINS[matiere] and taille.X + taille.Y + taille.Z - math.max(taille.X, taille.Y, taille.Z) - math.min(taille.X, taille.Y, taille.Z) < 1.5 then matiere = Enum.Material.SmoothPlastic end
	if (matiere == Enum.Material.LeafyGrass or matiere == Enum.Material.Grass) and forme == "Ball" and taille.X < 40 then matiere = Enum.Material.SmoothPlastic end -- feuillages unis et nets
	p.Material = matiere or Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = taille.X * taille.Y * taille.Z > 8 -- les petits détails ne font pas d'ombre : jeu plus fluide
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
	peinture = { BLANC, Enum.Material.SmoothPlastic, 0.06 },
	verre = { Color3.fromRGB(14, 18, 22), Enum.Material.Glass, 0.3 },
	phare = { Color3.fromRGB(92, 102, 114), Enum.Material.Glass, 0.35 },
	jour = { Color3.fromRGB(255, 252, 240), Enum.Material.Neon, 0 },
	feu = { Color3.fromRGB(112, 10, 16), Enum.Material.Glass, 0.2 },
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
			p.UsePartColor = true -- (SmoothingAngle est interdit pendant le jeu : seul Studio peut le changer)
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
-- LES FINITIONS, posées sur la courbe exacte de la carrosserie (calculées par outils/carrosseries.py)
---------------------------------------------------------------
local FINITIONS = {
	chrome = { Color3.fromRGB(206, 212, 220), Enum.Material.Metal, 0.35 },
	noir = { Color3.fromRGB(18, 19, 22), Enum.Material.SmoothPlastic, 0.05 },
	lame = { Color3.fromRGB(46, 48, 54), Enum.Material.SmoothPlastic, 0.12 },
	optique = { Color3.fromRGB(236, 244, 255), Enum.Material.Neon, 0 },
	led = { Color3.fromRGB(236, 26, 30), Enum.Material.Neon, 0 },
}
local COUCHE = CFrame.Angles(0, math.pi / 2, 0)
local SOMBRE = Color3.fromRGB(24, 25, 28)

-- Une boule allongée (rétroviseurs)
local function galbe(parent, taille, cf, couleur)
	local p = bloc(parent, taille, cf, couleur, Enum.Material.SmoothPlastic)
	p.CanCollide, p.Reflectance = false, 0.07
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

---------------------------------------------------------------
-- VÉHICULE COMPLET. chrome = jantes brillantes ; leger = voiture du décor, sans les plus petites pièces
---------------------------------------------------------------
function A.vehicule(parent, style, couleur, cf, chrome, leger)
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

	for _, d in f.details do
		if leger and (d[1] == "lame" or d[1] == "noir" or d[2] == "B" and d[1] == "chrome") then continue end
		local a = FINITIONS[d[1]]
		local dessus, face = Vector3.new(d[9], d[10], d[11]), Vector3.new(d[12], d[13], d[14])
		local place = CFrame.fromMatrix(Vector3.new(d[6], d[7], d[8]), dessus:Cross(face), dessus, face)
		if d[2] == "D" then place *= COUCHE end
		piece(Vector3.new(d[3], d[4], d[5]), place, a[1], a[2], if d[2] == "D" then "Cylinder" else nil).Reflectance = a[3]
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
		galbe(m, Vector3.new(0.86, 0.64, 0.54), cf * CFrame.new(x, f.retro[2], f.retro[1]), couleur)
		piece(Vector3.new(0.5, 0.1, 0.16), CFrame.new(x - cote * 0.35, f.retro[2] - 0.2, f.retro[1]) * CFrame.Angles(0, 0, cote * 0.3), SOMBRE)
		piece(Vector3.new(0.64, 0.4, 0.06), CFrame.new(x, f.retro[2], f.retro[1] - 0.27), Color3.fromRGB(150, 172, 190), Enum.Material.Glass).Reflectance = 0.45
		piece(Vector3.new(0.34, 0.05, 0.05), CFrame.new(x + cote * 0.16, f.retro[2] + 0.02, f.retro[1] + 0.31), Color3.fromRGB(255, 150, 40), Enum.Material.Neon) -- clignotant
		if style ~= "camion" then
			piece(Vector3.new(0.6, 0.34, 0.34), CFrame.new(cote * f.l * 0.28, f.bas + 0.05, -bout + 0.1) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(150, 152, 158), Enum.Material.Metal, "Cylinder")
		end
	end

	-- Roues : pneu à épaules rondes, disque et étrier de frein, jante à doubles branches, écrous
	local r = f.roue
	local acier = Enum.Material.Metal
	local metal = if chrome then Color3.fromRGB(226, 231, 238) else Color3.fromRGB(158, 164, 174)
	local etrier = if chrome then Color3.fromRGB(204, 30, 30) else Color3.fromRGB(96, 98, 104)
	for _, cote in { -1, 1 } do
		for _, z in { r.av, r.ar } do
			local centre = CFrame.new(cote * (r.x - 0.42), r.d / 2, z)
			local function rond(epais, d, decale, teinte, matiere)
				return piece(Vector3.new(epais, d, d), centre * CFrame.new(cote * decale, 0, 0), teinte, matiere or acier, "Cylinder")
			end
			rond(0.72, r.d, 0, Color3.fromRGB(27, 27, 29), Enum.Material.Rubber) -- bande de roulement
			if not leger then rond(0.88, r.d * 0.965, 0, Color3.fromRGB(24, 24, 26), Enum.Material.Rubber) end
			rond(0.95, r.d * 0.9, 0, Color3.fromRGB(30, 30, 33), Enum.Material.Rubber) -- flanc
			rond(0.03, r.d * 0.735, 0.475, metal) -- bord de la jante
			rond(0.03, r.d * 0.69, 0.48, Color3.fromRGB(16, 17, 19), Enum.Material.SmoothPlastic) -- le creux
			rond(0.03, r.d * 0.5, 0.485, Color3.fromRGB(128, 126, 124)) -- disque
			rond(0.03, r.d * 0.3, 0.49, Color3.fromRGB(62, 63, 67))
			piece(Vector3.new(0.05, r.d * 0.26, r.d * 0.13), centre * CFrame.new(cote * 0.49, 0, 0) * CFrame.Angles(0.5, 0, 0) * CFrame.new(0, 0, r.d * 0.2), etrier, Enum.Material.SmoothPlastic)
			local face = centre * CFrame.new(cote * 0.52, 0, 0)
			for k = 0, 4 do
				local tour = CFrame.Angles(k * math.pi * 2 / 5, 0, 0)
				for s = -1, if leger then -1 else 1, 2 do -- branches en Y, creusées vers le moyeu
					piece(Vector3.new(0.09, r.d * 0.3, r.d * 0.05), face * tour * CFrame.new(-cote * 0.015, r.d * 0.2, s * r.d * 0.05) * CFrame.Angles(s * 0.17, 0, cote * -0.07), metal, acier).Reflectance = 0.12
				end
				if not leger then piece(Vector3.new(0.06, r.d * 0.035, r.d * 0.035), face * tour * CFrame.new(cote * 0.03, r.d * 0.07, 0), Color3.fromRGB(70, 72, 78), acier, "Cylinder") end
			end
			rond(0.08, r.d * 0.2, 0.5, metal)
			rond(0.05, r.d * 0.085, 0.56, SOMBRE, Enum.Material.SmoothPlastic)
		end
	end
	m.Parent = parent
	return m, peinture
end

---------------------------------------------------------------
-- SILHOUETTE d'une maison : cachée à l'intérieur de la vraie, toujours chargée. De loin, elle la remplace.
---------------------------------------------------------------
function A.silhouette(parent, cf, l, h, prof, mur, toit)
	local function p(taille, place, couleur, forme)
		local b = bloc(parent, taille, cf * place, couleur, Enum.Material.SmoothPlastic, forme)
		b.CanCollide, b.CanQuery, b.CastShadow = false, false, false
	end
	p(Vector3.new(l - 1, h - 1, prof - 1), CFrame.new(0, h / 2 - 0.4, -prof / 2), mur)
	if toit then
		local demi = prof / 2
		for _, s in { 1, -1 } do
			p(Vector3.new(l - 1, 6, demi - 0.9), CFrame.new(0, h + 2.7, -demi + s * demi / 2) * (if s == 1 then CFrame.Angles(0, math.pi, 0) else CFrame.identity), toit, "WedgePart")
		end
	end
end

---------------------------------------------------------------
-- ARBRE : tronc courbé, branches, feuillage en bouquets, sombre dessous et clair au soleil
---------------------------------------------------------------
function A.arbre(parent, cf, h, graine, teinte, bouquets)
	local a = Random.new(graine)
	local ecorce = Color3.fromRGB(94, 74, 56):Lerp(Color3.fromRGB(126, 112, 94), a:NextNumber())
	local function tige(d, de, vers)
		bloc(parent, Vector3.new((vers - de).Magnitude + d * 0.4, d, d), cf * CFrame.lookAt((de + vers) / 2, vers, Vector3.xAxis) * COUCHE, ecorce, Enum.Material.Wood, "Cylinder")
	end
	local coude = Vector3.new(a:NextNumber(-0.4, 0.4), h * 0.5, a:NextNumber(-0.4, 0.4))
	local cime = Vector3.new(a:NextNumber(-0.7, 0.7), h, a:NextNumber(-0.7, 0.7))
	tige(1.25, Vector3.new(0, -0.2, 0), coude)
	tige(0.95, coude, cime)
	for k = 0, 3 do
		local t = k * 1.7 + graine
		tige(0.42, coude:Lerp(cime, 0.35 + k * 0.18), cime + Vector3.new(math.cos(t) * 2.8, 0.8 + k * 0.5, math.sin(t) * 2.8))
	end
	local rayon, nb = 2.4 + h * 0.2, bouquets or 15
	for k = 0, nb - 1 do -- bouquets répartis sur toute la couronne
		local y = 1 - 2 * (k + 0.5) / nb
		local t, large = k * 2.399963 + graine, math.sqrt(1 - y * y)
		local place = cime + Vector3.new(math.cos(t) * large * rayon, rayon * 0.6 + y * rayon * 0.72, math.sin(t) * large * rayon) * a:NextNumber(0.82, 1.08)
		local d = a:NextNumber(2.7, 4.2) * (18 / nb) ^ 0.4
		local ton = teinte:Lerp(Color3.fromRGB(34, 58, 26), math.clamp(0.3 - y * 0.45, 0, 0.6)):Lerp(Color3.fromRGB(150, 172, 84), math.clamp(y * 0.28 + a:NextNumber(-0.05, 0.08), 0, 0.4))
		local b = bloc(parent, Vector3.new(d, d, d), cf * CFrame.new(place) * CFrame.Angles(t, t * 2, 0), ton, Enum.Material.LeafyGrass, "Ball")
		b.CanCollide = false
	end
	bloc(parent, Vector3.new(rayon * 1.7, rayon * 1.5, rayon * 1.7), cf * CFrame.new(cime + Vector3.new(0, rayon * 0.6, 0)), teinte:Lerp(Color3.fromRGB(30, 52, 24), 0.6), Enum.Material.LeafyGrass, "Ball").CanCollide = false
end

-- Touffe d'herbe haute, au bord des allées et des murs
function A.touffe(parent, cf, graine)
	local a = Random.new(graine)
	for k = 0, 3 do
		local b = bloc(parent, Vector3.new(0.09, a:NextNumber(0.5, 1), 0.16), cf * CFrame.Angles(0, k * 1.6 + graine, 0) * CFrame.new(0.1, 0.3, 0) * CFrame.Angles(a:NextNumber(0.1, 0.45), 0, 0), Color3.fromRGB(88, 122, 52):Lerp(Color3.fromRGB(150, 156, 84), a:NextNumber() * 0.6), Enum.Material.Grass, "WedgePart")
		b.CanCollide = false
	end
end

---------------------------------------------------------------
-- PEINTURE (la saleté, la mousse et l'eau sont dans Lavage.luau)
---------------------------------------------------------------
-- La peinture passe de terne à brillante. propre : 0 → 1
function A.briller(peinture, couleur, propre, cire)
	local boue = Color3.fromRGB(116, 100, 78)
	for _, p in peinture.Parent:GetChildren() do
		if p.Name == "peinture" then
			p.Color = couleur:Lerp(boue, 0.6 * (1 - propre))
			p.Reflectance = propre * (0.07 + 0.02 * cire) -- plus haut, le ciel délave la couleur (le rouge devient rose)
		end
	end
end

return A
