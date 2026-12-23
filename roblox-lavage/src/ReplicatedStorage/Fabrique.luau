--[[ FABRIQUE : construit les voitures, la saleté, les maisons et la camionnette ]]
local C = require(script.Parent:WaitForChild("Config"))
local F = {}

local DEMI_TOUR = CFrame.Angles(0, math.pi, 0)

function F.bloc(parent, taille, cframe, couleur, matiere, classe)
	local p = Instance.new(classe or "Part")
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end
local bloc = F.bloc

local function boule(parent, diametre, cframe, couleur, matiere)
	local p = bloc(parent, Vector3.new(diametre, diametre, diametre), cframe, couleur, matiere)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Cylindre debout
local function colonne(parent, diametre, hauteur, cframe, couleur, matiere)
	local p = bloc(parent, Vector3.new(hauteur, diametre, diametre), cframe * CFrame.Angles(0, 0, math.pi / 2), couleur, matiere)
	p.Shape = Enum.PartType.Cylinder
	return p
end

---------------------------------------------------------------
-- VOITURE (l'avant est vers +Z)
-- Renvoie : modèle, liste des boîtes à salir, liste des roues
---------------------------------------------------------------
function F.voiture(parent, v, sol)
	local m = Instance.new("Model")
	m.Name = "Voiture"
	local peinture = C.RGB(v.couleur)
	local vitre = Color3.fromRGB(35, 45, 60)
	local noir = Color3.fromRGB(25, 25, 28)
	local garde = v.roue * 0.42
	local boites = {}

	local function piece(x, y, z, dx, dy, dz, couleur, matiere)
		return bloc(m, Vector3.new(x, y, z), sol * CFrame.new(dx, dy, dz), couleur, matiere)
	end
	local function salissable(x, y, z, dx, dy, dz)
		table.insert(boites, { taille = Vector3.new(x, y, z), centre = Vector3.new(dx, dy, dz) })
	end

	-- Caisse et cabine
	local yCaisse = garde + v.h / 2
	local caisse = piece(v.l, v.h, v.L, 0, yCaisse, 0, peinture)
	caisse.Reflectance = 0.12
	m.PrimaryPart = caisse
	salissable(v.l, v.h, v.L, 0, yCaisse, 0)
	local dessus = garde + v.h
	local lc = v.l - 0.9
	piece(lc, v.ch, v.cl, 0, dessus + v.ch / 2, v.cz, vitre, Enum.Material.Glass)
	local toit = piece(lc + 0.1, 0.3, v.cl, 0, dessus + v.ch + 0.1, v.cz, peinture)
	toit.Reflectance = 0.12
	salissable(lc + 0.1, v.ch + 0.25, v.cl, 0, dessus + (v.ch + 0.25) / 2, v.cz)
	for _, z in { v.cl / 2 - 0.15, -v.cl / 2 + 0.15, 0 } do
		piece(lc + 0.15, v.ch, 0.35, 0, dessus + v.ch / 2, v.cz + z, peinture)
	end
	-- Pare-brise et lunette arrière inclinés
	local avant = math.min(v.ch * 1.25, v.L / 2 - (v.cz + v.cl / 2) - 0.6)
	local arriere = math.min(v.ch * 0.9, v.L / 2 + (v.cz - v.cl / 2) - 0.4)
	if avant > 0.3 then
		bloc(m, Vector3.new(lc, v.ch, avant), sol * CFrame.new(0, dessus + v.ch / 2, v.cz + v.cl / 2 + avant / 2) * DEMI_TOUR, vitre, Enum.Material.Glass, "WedgePart")
	end
	if arriere > 0.3 then
		bloc(m, Vector3.new(lc, v.ch, arriere), sol * CFrame.new(0, dessus + v.ch / 2, v.cz - v.cl / 2 - arriere / 2), vitre, Enum.Material.Glass, "WedgePart")
	end

	-- Pare-chocs, calandre, phares, feux, plaques, rétroviseurs
	local bout = v.L / 2
	piece(v.l + 0.2, 0.6, 0.5, 0, garde + 0.3, bout + 0.1, noir)
	piece(v.l + 0.2, 0.6, 0.5, 0, garde + 0.3, -bout - 0.1, noir)
	piece(v.l * 0.4, v.h * 0.35, 0.2, 0, garde + v.h * 0.58, bout + 0.05, noir)
	piece(1.8, 0.45, 0.1, 0, garde + 0.35, bout + 0.4, Color3.new(1, 1, 1))
	piece(1.8, 0.45, 0.1, 0, garde + v.h * 0.55, -bout - 0.1, Color3.new(1, 1, 1))
	for _, cote in { -1, 1 } do
		piece(v.l * 0.2, v.h * 0.25, 0.25, cote * v.l * 0.37, garde + v.h * 0.68, bout + 0.06, Color3.fromRGB(255, 250, 215), Enum.Material.Neon)
		piece(v.l * 0.24, v.h * 0.2, 0.25, cote * v.l * 0.35, garde + v.h * 0.72, -bout - 0.06, Color3.fromRGB(230, 25, 25), Enum.Material.Neon)
		piece(0.7, 0.5, 0.4, cote * (v.l / 2 + 0.25), dessus + 0.3, v.cz + v.cl / 2 + 0.2, peinture)
	end
	if v.aileron then
		piece(v.l - 0.4, 0.2, 1.3, 0, dessus + 1.1, -bout + 0.7, noir)
		for _, cote in { -1, 1 } do
			piece(0.25, 1.1, 0.6, cote * (v.l / 2 - 1.2), dessus + 0.55, -bout + 0.7, noir)
		end
	end

	-- Roues : pneu + jante
	local roues = {}
	for _, cote in { -1, 1 } do
		for _, z in { bout - v.roue * 0.95, -bout + v.roue * 0.95 } do
			local x = cote * (v.l / 2 - 0.25)
			local pneu = piece(1, v.roue, v.roue, x, v.roue / 2, z, noir, Enum.Material.Rubber)
			pneu.Shape = Enum.PartType.Cylinder
			local jante = piece(0.12, v.roue * 0.68, v.roue * 0.68, x + cote * 0.52, v.roue / 2, z, Color3.fromRGB(200, 205, 215), Enum.Material.Metal)
			jante.Shape = Enum.PartType.Cylinder
			piece(0.16, v.roue * 0.6, 0.18, x + cote * 0.54, v.roue / 2, z, noir)
			piece(0.16, 0.18, v.roue * 0.6, x + cote * 0.54, v.roue / 2, z, noir)
			table.insert(boites, { taille = Vector3.new(1.3, v.roue, v.roue), centre = Vector3.new(x, v.roue / 2, z), roue = true })
			table.insert(roues, { cframe = sol * CFrame.new(x + cote * 0.66, v.roue / 2, z), diametre = v.roue * 0.74 })
		end
	end
	m.Parent = parent
	return m, boites, roues
end

---------------------------------------------------------------
-- SALETÉ : des plaques posées sur chaque face visible des boîtes
---------------------------------------------------------------
function F.salete(parent, sol, boites, roues)
	local plaques, jantes = {}, {}
	local function dansUneAutre(p, moi)
		for i, b in boites do
			if i ~= moi then
				local d, t = p - b.centre, b.taille / 2
				if math.abs(d.X) < t.X and math.abs(d.Y) < t.Y and math.abs(d.Z) < t.Z then
					return true
				end
			end
		end
		return false
	end

	for i, b in boites do
		if not b.roue then
			local t, c = b.taille, b.centre
			local faces = {
				{ n = Vector3.new(0, 1, 0), u = Vector3.new(1, 0, 0), w = Vector3.new(0, 0, 1), a = t.X, b = t.Z, e = t.Y / 2 },
				{ n = Vector3.new(1, 0, 0), u = Vector3.new(0, 0, 1), w = Vector3.new(0, 1, 0), a = t.Z, b = t.Y, e = t.X / 2 },
				{ n = Vector3.new(-1, 0, 0), u = Vector3.new(0, 0, 1), w = Vector3.new(0, 1, 0), a = t.Z, b = t.Y, e = t.X / 2 },
				{ n = Vector3.new(0, 0, 1), u = Vector3.new(1, 0, 0), w = Vector3.new(0, 1, 0), a = t.X, b = t.Y, e = t.Z / 2 },
				{ n = Vector3.new(0, 0, -1), u = Vector3.new(1, 0, 0), w = Vector3.new(0, 1, 0), a = t.X, b = t.Y, e = t.Z / 2 },
			}
			for _, f in faces do
				local na, nb = math.max(1, math.round(f.a / 1.5)), math.max(1, math.round(f.b / 1.2))
				local pa, pb = f.a / na, f.b / nb
				for ia = 1, na do
					for ib = 1, nb do
						local pos = c + f.n * (f.e + 0.22) + f.u * ((ia - 0.5) * pa - f.a / 2) + f.w * ((ib - 0.5) * pb - f.b / 2)
						if not dansUneAutre(pos, i) then
							local function abs(v) return Vector3.new(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) end
							local p = bloc(parent, abs(f.n) * 0.2 + f.u * (pa + 0.12) + f.w * (pb + 0.12), sol * CFrame.new(pos), Color3.new(0, 0, 0))
							p.Name = "Plaque"
							p.CanCollide = false
							p.CastShadow = false
							table.insert(plaques, { part = p, base = p.Size, normale = abs(f.n), etat = 0, pv = 1 })
						end
					end
				end
			end
		end
	end
	for _, r in roues do
		local p = bloc(parent, Vector3.new(0.12, r.diametre, r.diametre), r.cframe, Color3.fromRGB(70, 50, 35), Enum.Material.Ground)
		p.Shape = Enum.PartType.Cylinder
		p.Name = "Jante"
		p.CanCollide = false
		p.CastShadow = false
		table.insert(jantes, { part = p, pv = 1 })
	end
	return plaques, jantes
end

---------------------------------------------------------------
-- MAISON, JARDIN, CAMIONNETTE, CLIENT
---------------------------------------------------------------
function F.decor(parent, q, sol)
	local h = q.maison
	local mur, toit = C.RGB(h.mur), C.RGB(h.toit)
	local vitre, noir = Color3.fromRGB(130, 190, 225), Color3.fromRGB(45, 45, 50)
	local function b(x, y, z, dx, dy, dz, couleur, matiere, classe)
		return bloc(parent, Vector3.new(x, y, z), sol * CFrame.new(dx, dy, dz), couleur, matiere, classe)
	end

	-- Allée
	b(34, 0.2, 60, 0, 0.1, 6, C.RGB(q.sol), Enum.Material[q.matiereSol])
	-- Maison
	local zm, prof = -36, 24
	local face = zm + prof / 2
	b(h.l, h.h, prof, 0, h.h / 2, zm, mur, Enum.Material.Concrete)
	if h.plat then
		b(h.l + 3, 1, prof + 3, 0, h.h + 0.5, zm, toit)
		b(h.l * 0.3, h.h, 0.6, h.l * 0.33, h.h / 2, face + 0.3, toit, Enum.Material.Slate)
	else
		local ht = 7
		bloc(parent, Vector3.new(h.l + 3, ht, prof / 2 + 1.5), sol * CFrame.new(0, h.h + ht / 2, zm + prof / 4 + 0.75) * DEMI_TOUR, toit, Enum.Material.Slate, "WedgePart")
		bloc(parent, Vector3.new(h.l + 3, ht, prof / 2 + 1.5), sol * CFrame.new(0, h.h + ht / 2, zm - prof / 4 - 0.75), toit, Enum.Material.Slate, "WedgePart")
		b(2.5, 6, 2.5, h.l * 0.3, h.h + 6, zm - 2, Color3.fromRGB(150, 85, 70), Enum.Material.Brick)
	end
	-- Garages (au milieu), porte d'entrée (à droite), fenêtres
	for i = 1, h.garages do
		local x = (i - (h.garages + 1) / 2) * 12
		b(10.6, 8.2, 0.3, x, 4.1, face + 0.1, Color3.new(1, 1, 1))
		b(10, 7.8, 0.4, x, 3.9, face + 0.2, if h.plat then noir else Color3.fromRGB(215, 215, 215), Enum.Material.Metal)
		for k = 1, 3 do
			b(10, 0.12, 0.5, x, k * 1.95, face + 0.25, Color3.fromRGB(110, 110, 115))
		end
	end
	local xp = h.l / 2 - 3
	b(3.6, 7, 0.4, xp, 3.5, face + 0.7, Color3.fromRGB(110, 65, 40), Enum.Material.Wood)
	for x = -h.l / 2 + 5, h.l / 2 - 4, 8 do
		if h.h >= 15 then
			b(4.6, 4.6, 0.3, x, h.h - 4, face + 0.75, Color3.new(1, 1, 1))
			b(4, 4, 0.4, x, h.h - 4, face + 0.8, vitre, Enum.Material.Glass)
		end
	end
	if h.balcon then
		b(h.l * 0.6, 0.6, 5, 0, 9.6, face + 2.5, toit)
		b(h.l * 0.6, 2.6, 0.25, 0, 11.2, face + 4.9, vitre, Enum.Material.Glass).Transparency = 0.5
	end
	if h.fontaine then
		local f = sol * CFrame.new(26, 0, 20)
		colonne(parent, 13, 1.6, f * CFrame.new(0, 0.8, 0), Color3.fromRGB(240, 235, 225), Enum.Material.Marble)
		colonne(parent, 11.5, 0.3, f * CFrame.new(0, 1.6, 0), Color3.fromRGB(90, 190, 240), Enum.Material.Glass)
		colonne(parent, 1.5, 6, f * CFrame.new(0, 3, 0), Color3.fromRGB(240, 235, 225), Enum.Material.Marble)
		colonne(parent, 5, 0.6, f * CFrame.new(0, 6, 0), Color3.fromRGB(240, 235, 225), Enum.Material.Marble)
	end

	-- Végétation
	local vert = Color3.fromRGB(65, 130, 60)
	local function plante(x, z)
		local p = sol * CFrame.new(x, 0, z)
		if q.arbre == "palmier" then
			colonne(parent, 1.4, 16, p * CFrame.new(0, 8, 0), Color3.fromRGB(150, 115, 80), Enum.Material.Wood)
			for k = 0, 5 do
				bloc(parent, Vector3.new(1.8, 0.3, 8), p * CFrame.new(0, 16, 0) * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.Angles(math.rad(20), 0, 0) * CFrame.new(0, 0, 4), vert, Enum.Material.Grass)
			end
		else
			colonne(parent, 1.6, 8, p * CFrame.new(0, 4, 0), Color3.fromRGB(110, 75, 50), Enum.Material.Wood)
			boule(parent, 9, p * CFrame.new(0, 11, 0), vert, Enum.Material.Grass)
			boule(parent, 6.5, p * CFrame.new(2.5, 9, 1.5), Color3.fromRGB(80, 150, 70), Enum.Material.Grass)
		end
	end
	for _, x in { -44, 44 } do
		plante(x, -20)
		plante(x, 14)
		b(3, if q.arbre == "arbre" then 4 else 7, 80, x * 1.16, if q.arbre == "arbre" then 2 else 3.5, -8, vert, Enum.Material.Grass)
	end

	-- Camionnette du laveur (portes arrière ouvertes vers la voiture)
	local cam = sol * CFrame.new(-26, 0.2, 8)
	local function v(x, y, z, dx, dy, dz, couleur, matiere)
		return bloc(parent, Vector3.new(x, y, z), cam * CFrame.new(dx, dy, dz), couleur, matiere)
	end
	local blanc, bleu = Color3.fromRGB(245, 247, 250), Color3.fromRGB(40, 150, 235)
	v(13, 0.6, 7, 0, 1.4, 0, noir)
	v(13, 0.4, 7, 0, 8.2, 0, blanc)
	v(13, 6.6, 0.3, 0, 4.9, 3.4, blanc)
	v(13, 6.6, 0.3, 0, 4.9, -3.4, blanc)
	v(0.4, 6.6, 7, -3.5, 4.9, 0, Color3.fromRGB(80, 85, 95))
	v(13.1, 1.2, 7.4, 0, 3, 0, bleu)
	v(4, 3.2, 7, -8.4, 2.9, 0, blanc)
	v(2.2, 2.6, 6.4, -7.2, 5.6, 0, Color3.fromRGB(35, 45, 60), Enum.Material.Glass)
	v(3.2, 6.4, 0.3, 8, 4.9, 3.5, blanc)
	v(3.2, 6.4, 0.3, 8, 4.9, -3.5, blanc)
	for _, z in { -3.3, 3.3 } do
		for _, x in { -7.5, 4 } do
			local r = bloc(parent, Vector3.new(0.9, 2.6, 2.6), cam * CFrame.new(x, 1.3, z) * CFrame.Angles(0, math.pi / 2, 0), noir, Enum.Material.Rubber)
			r.Shape = Enum.PartType.Cylinder
		end
	end
	-- Matériel dans la camionnette
	v(2.4, 2.6, 2.2, 4.6, 5, -1.6, Color3.fromRGB(255, 205, 40))
	v(2, 1.8, 2, 4.8, 4.5, 1.4, Color3.fromRGB(50, 90, 210))
	for k, couleur in { Color3.fromRGB(255, 90, 170), Color3.fromRGB(90, 220, 120), Color3.fromRGB(255, 160, 50) } do
		colonne(parent, 0.6, 1.5, cam * CFrame.new(8, 4 + 0.75, 3 - 0.2) * CFrame.new(-1.6 + k * 0.8, 0, -0.5), couleur)
	end
	local enseigne = Instance.new("SurfaceGui")
	enseigne.Face = Enum.NormalId.Back
	enseigne.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	enseigne.PixelsPerStud = 30
	local flanc = v(12, 2.6, 0.1, 0, 6, 3.6, blanc)
	enseigne.Parent = flanc
	local nom = Instance.new("TextLabel")
	nom.Size = UDim2.fromScale(1, 1)
	nom.BackgroundTransparency = 1
	nom.TextScaled = true
	nom.Font = Enum.Font.FredokaOne
	nom.TextColor3 = bleu
	nom.Text = "LAVAGE À DOMICILE"
	nom.Parent = enseigne
	-- Seaux
	for k, couleur in { Color3.fromRGB(40, 90, 220), Color3.fromRGB(225, 60, 60) } do
		colonne(parent, 1.9, 1.9, sol * CFrame.new(-12.5, 1.15, 1 + k * 2.6), couleur)
	end

	-- Le client
	local pc = sol * CFrame.new(13.5, 0.2, -13) * CFrame.Angles(0, math.rad(25), 0)
	local peau = Color3.fromRGB(235, 185, 145)
	local haut = if h.plat then Color3.fromRGB(30, 35, 60) else Color3.fromRGB(80, 120, 180)
	local function c(x, y, z, dx, dy, dz, couleur)
		return bloc(parent, Vector3.new(x, y, z), pc * CFrame.new(dx, dy, dz), couleur)
	end
	c(0.9, 2, 1, -0.5, 1, 0, noir)
	c(0.9, 2, 1, 0.5, 1, 0, noir)
	c(2, 2, 1, 0, 3, 0, haut)
	c(0.9, 2, 0.9, -1.5, 3, 0, haut)
	c(0.9, 2, 0.9, 1.5, 3, 0, haut)
	local tete = c(1.3, 1.3, 1.3, 0, 4.7, 0, peau)
	c(1.4, 0.5, 1.4, 0, 5.4, 0, Color3.fromRGB(70, 45, 30))
	c(0.2, 0.25, 0.1, -0.3, 4.85, 0.66, noir)
	c(0.2, 0.25, 0.1, 0.3, 4.85, 0.66, noir)
	c(0.6, 0.12, 0.1, 0, 4.4, 0.66, Color3.fromRGB(150, 60, 60))
	local bulle = Instance.new("BillboardGui")
	bulle.Size = UDim2.fromOffset(300, 64)
	bulle.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	bulle.MaxDistance = 70
	bulle.AlwaysOnTop = true
	bulle.Parent = tete
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundColor3 = Color3.new(1, 1, 1)
	texte.TextColor3 = Color3.fromRGB(30, 30, 40)
	texte.TextScaled = true
	texte.Font = Enum.Font.GothamBold
	texte.Text = ""
	texte.Parent = bulle
	local rond = Instance.new("UICorner")
	rond.CornerRadius = UDim.new(0, 14)
	rond.Parent = texte
	local marge = Instance.new("UIPadding")
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	marge.Parent = texte
	return texte
end

return F
