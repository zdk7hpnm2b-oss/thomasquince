--[[ OBJETS : le matériel de lavage en 3D, à chaque niveau. Sert dans l'atelier ET dans les images de la boutique.
     O.creer(parent, cle, niveau, cf, echelle) : cf = milieu du dessous de l'objet, l'avant vers +Z, environ 3 de haut ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local O = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR, GRIS = rgb(244, 245, 247), rgb(28, 29, 33), rgb(84, 88, 96)
local ACIER, LAITON = rgb(176, 182, 190), rgb(206, 164, 82)
local DEBOUT, VERS_Z = CFrame.Angles(0, 0, math.pi / 2), CFrame.Angles(0, math.pi / 2, 0)
-- Couleur de la gamme : du vieux matériel gris au matériel doré
local GAMME = { rgb(128, 132, 138), rgb(246, 192, 36), rgb(24, 116, 220), rgb(214, 44, 40), rgb(226, 172, 62) }

-- b = boîte ; c = cylindre debout ; cz = cylindre vers l'avant ; cx = cylindre en travers ; s = boule
local function outils(parent, cf, e)
	local function poser(x, y, z, dx, dy, dz, couleur, matiere, forme, angle)
		local place = cf * CFrame.new(dx * e, dy * e, dz * e)
		if angle then place *= angle end
		local p = A.bloc(parent, Vector3.new(x * e, y * e, z * e), place, couleur, matiere, forme)
		p.CanCollide = false
		return p
	end
	local function c(d, h, x, y, z, couleur, matiere, angle)
		return poser(h, d, d, x, y, z, couleur, matiere, "Cylinder", if angle then angle * DEBOUT else DEBOUT)
	end
	local function cz(d, h, x, y, z, couleur, matiere)
		return poser(h, d, d, x, y, z, couleur, matiere, "Cylinder", VERS_Z)
	end
	local function cx(d, h, x, y, z, couleur, matiere)
		return poser(h, d, d, x, y, z, couleur, matiere, "Cylinder")
	end
	local function s(d, x, y, z, couleur, matiere)
		return poser(d, d, d, x, y, z, couleur, matiere, "Ball")
	end
	return poser, c, cz, cx, s
end

-- Bidon de produit avec poignée et étiquette
function O.bidon(parent, cf, couleur, e)
	local b, c, _, cx = outils(parent, cf, e or 1)
	b(1.3, 1.5, 0.9, 0, 0.75, 0, couleur)
	b(1.3, 0.35, 0.9, 0, 1.65, 0, couleur, nil, "WedgePart", CFrame.Angles(0, math.pi / 2, 0)).Size = Vector3.new(0.9, 0.35, 1.3) * (e or 1)
	c(0.42, 0.28, -0.35, 1.8, 0, NOIR)
	cx(0.2, 0.7, 0.3, 1.86, 0, couleur)
	b(1, 0.85, 0.04, 0, 0.72, 0.46, BLANC)
	b(1, 0.26, 0.05, 0, 0.98, 0.465, couleur:Lerp(NOIR, 0.35))
	b(0.6, 0.08, 0.05, 0, 0.66, 0.465, GRIS)
	b(0.76, 0.08, 0.05, 0, 0.5, 0.465, GRIS)
end

-- Vaporisateur à gâchette
function O.spray(parent, cf, couleur, e)
	local b, c, cz = outils(parent, cf, e or 1)
	c(0.62, 0.95, 0, 0.48, 0, couleur)
	c(0.46, 0.2, 0, 1.03, 0, couleur)
	c(0.24, 0.22, 0, 1.2, 0, NOIR)
	b(0.26, 0.26, 0.62, 0, 1.4, 0.06, NOIR)
	cz(0.13, 0.14, 0, 1.42, 0.42, rgb(226, 60, 46))
	b(0.12, 0.36, 0.1, 0, 1.18, 0.24, rgb(226, 60, 46), nil, nil, CFrame.Angles(-0.35, 0, 0))
	b(0.44, 0.5, 0.05, 0, 0.5, 0.29, BLANC)
end

function O.pneu(parent, cf, d)
	local _, c = outils(parent, cf, 1)
	c(d, 0.86, 0, 0.43, 0, rgb(31, 31, 33), M.Rubber)
	c(d * 0.6, 0.9, 0, 0.43, 0, rgb(18, 18, 20), M.Rubber)
end

local CREER = {}

-- CANON À MOUSSE : flacon transparent, tête, buse réglable, raccord en laiton
function CREER.mousse(parent, cf, n, e)
	local b, c, cz, _, s = outils(parent, cf * CFrame.new((if n >= 3 then -0.45 else 0) * e, 0, 0), e)
	local mousse = C.RGB(C.CouleurMousse[n])
	c(1.42, 1.3, 0, 0.7, 0, mousse, M.SmoothPlastic)
	c(1.56, 1.76, 0, 0.9, 0, rgb(226, 238, 246), M.Glass).Transparency = 0.55
	c(1.6, 0.14, 0, 0.07, 0, NOIR)
	c(1.2, 0.26, 0, 1.88, 0, rgb(214, 226, 236))
	c(0.96, 0.32, 0, 2.1, 0, NOIR)
	b(0.92, 0.95, 0.06, 0, 0.85, 0.76, BLANC)
	b(0.92, 0.26, 0.08, 0, 1.16, 0.765, GAMME[n])
	b(0.6, 0.08, 0.08, 0, 0.84, 0.765, GRIS)
	b(0.6, 0.08, 0.08, 0, 0.66, 0.765, GRIS)
	b(0.62, 0.62, 1.2, 0, 2.52, 0, if n == 5 then GAMME[5] else NOIR, if n >= 4 then M.Metal else nil)
	cz(0.6, 0.5, 0, 2.55, 0.82, GAMME[n], if n >= 4 then M.Metal else nil)
	cz(0.44, 0.42, 0, 2.55, 1.2, NOIR)
	cz(0.3, 0.1, 0, 2.55, 1.4, GRIS)
	c(0.42, 0.3, 0, 2.96, 0, GAMME[n])
	cz(0.36, 0.5, 0, 2.52, -0.8, LAITON, M.Metal)
	cz(0.24, 0.36, 0, 2.52, -1.15, LAITON, M.Metal)
	for k = 0, 4 do -- un peu de mousse au pied
		s(0.42 + k % 2 * 0.16, -0.95 + k * 0.48, 0.16, 0.85 + k % 2 * 0.12, mousse:Lerp(BLANC, 0.4), M.Snow)
	end
	if n >= 3 then O.bidon(parent, cf * CFrame.new(1.2 * e, 0, -0.35 * e), mousse, e * 1.05) end
end

-- GANT : éponge usée, puis gants à longues mèches
function CREER.gant(parent, cf, n, e)
	if n == 1 then
		local b, _, _, _, s = outils(parent, cf * CFrame.new(0, 0.5 * e, 0) * CFrame.Angles(math.rad(24), math.rad(-24), 0), e)
		b(2.6, 0.95, 1.7, 0, 0.35, 0, rgb(222, 184, 74), M.Sandstone)
		b(2.6, 0.24, 1.7, 0, -0.24, 0, rgb(64, 108, 62), M.Fabric)
		for k = 0, 17 do
			s(0.13 + k % 3 * 0.05, -1.15 + (k * 0.77) % 2.3, 0.82, -0.7 + (k * 0.53) % 1.4, rgb(168, 132, 46))
		end
		return
	end
	local teinte = ({ nil, rgb(214, 60, 50), rgb(34, 128, 224), rgb(74, 190, 80), rgb(236, 176, 56) })[n]
	for g = 0, if n == 5 then 1 else 0 do
		local decale = if n == 5 then -0.85 + g * 1.7 else 0
		local b, c, _, _, s = outils(parent, cf * CFrame.new(decale * e, 0, -g * 0.3 * e) * CFrame.Angles(0, if n == 5 then 0.25 - g * 0.5 else 0.2, 0), e)
		c(1.25, 0.6, 0, 0.3, 0, NOIR, M.Fabric)
		c(1.32, 0.1, 0, 0.5, 0, teinte, M.Fabric)
		b(1.5, 1.9, 0.8, 0, 1.5, 0, teinte, M.Fabric)
		for ligne = 0, 5 do -- mèches en microfibre
			local large = if ligne == 5 then 1 else 2
			for col = -large, large do
				local ton = teinte:Lerp(if (ligne + col) % 2 == 0 then BLANC else NOIR, 0.14)
				for _, z in { -0.36, 0.36 } do
					local y = 0.78 + ligne * 0.4 + (col % 2) * 0.12
					b(0.36, 0.5, 0.34, col * 0.38, y, z, ton, M.Fabric, "Cylinder", CFrame.Angles(0, z, math.pi / 2 + col * 0.12)).Size = Vector3.new(0.52, 0.36, 0.36) * e
				end
			end
		end
		for k = 0, 2 do
			s(0.56, 0.92 + k * 0.1, 1.25 + k * 0.3, 0, teinte:Lerp(BLANC, 0.1), M.Fabric)
		end
	end
end

-- BROSSE À JANTES : à main, puis montée sur visseuse
function CREER.brosse(parent, cf, n, e)
	local poils = ({ rgb(214, 208, 190), rgb(40, 42, 48), rgb(28, 120, 214), rgb(214, 52, 42), rgb(232, 178, 60) })[n]
	if n <= 3 then
		local b, c, _, _, s = outils(parent, cf * CFrame.new(-0.25 * e, 0, 0) * CFrame.Angles(0, 0, math.rad(-14)), e)
		c(0.4, 1.35, 0, 0.75, 0, if n == 1 then rgb(150, 108, 68) else NOIR, if n == 1 then M.Wood else M.Rubber)
		s(0.44, 0, 0.12, 0, if n == 1 then rgb(150, 108, 68) else poils)
		for k = 0, 2 do
			c(0.44, 0.07, 0, 0.45 + k * 0.28, 0, if n == 1 then rgb(120, 84, 52) else GRIS)
		end
		c(0.18, 0.45, 0, 1.6, 0, ACIER, M.Metal)
		for k = 0, 6 do -- touffes de poils
			c(1.02 - math.abs(k - 3) * 0.08 + k % 2 * 0.1, 0.17, 0, 1.86 + k * 0.17, 0, poils:Lerp(if k % 2 == 0 then BLANC else NOIR, 0.12), M.Fabric)
		end
		if n == 3 then
			local b2, c2 = outils(parent, cf * CFrame.new(1.15 * e, 0, 0.2 * e), e)
			b2(0.7, 0.16, 0.5, 0, 0.08, 0, NOIR)
			c2(0.3, 0.9, 0, 0.55, 0, NOIR, M.Rubber)
			for k = 0, 3 do c2(0.62, 0.15, 0, 1.05 + k * 0.15, 0, rgb(238, 200, 70), M.Fabric) end
		end
		return
	end
	local b, c, cz = outils(parent, cf, e)
	local corps = GAMME[n]
	b(1, 0.5, 1.5, 0, 0.25, -0.3, NOIR) -- batterie
	b(0.9, 0.1, 1.3, 0, 0.55, -0.3, corps)
	b(0.52, 1.4, 0.66, 0, 1.2, -0.32, NOIR, M.Rubber, nil, CFrame.Angles(0.14, 0, 0))
	b(0.2, 0.4, 0.2, 0, 1.6, 0.14, rgb(210, 40, 36))
	cz(1.02, 1.5, 0, 2.3, -0.2, corps)
	cz(1.06, 0.3, 0, 2.3, -0.72, NOIR)
	b(0.16, 0.3, 1, 0.5, 2.3, -0.1, NOIR)
	cz(0.8, 0.3, 0, 2.3, 0.7, NOIR)
	cz(0.5, 0.4, 0, 2.3, 1.02, GRIS, M.Metal)
	cz(0.16, 0.4, 0, 2.3, 1.36, ACIER, M.Metal)
	cz(1.5, 0.16, 0, 2.3, 1.6, NOIR)
	for k = 0, 2 do
		cz(1.42 + k * 0.1, 0.17, 0, 2.3, 1.76 + k * 0.17, poils:Lerp(if k % 2 == 0 then BLANC else NOIR, 0.14), M.Fabric)
	end
end

-- NETTOYEUR HAUTE PRESSION : châssis à roues, moteur, pompe, manomètre, enrouleur, lance
function CREER.jet(parent, cf, n, e)
	local b, c, cz, cx, s = outils(parent, cf * CFrame.new(-0.2 * e, 0, 0), e * (0.86 + n * 0.035))
	local corps = GAMME[n]
	for _, x in { -0.95, 0.95 } do
		cx(0.95, 0.3, x, 0.48, -0.5, rgb(32, 32, 35), M.Rubber)
		cx(0.5, 0.33, x, 0.48, -0.5, if n >= 4 then ACIER else GRIS, M.Metal)
		c(0.13, 2.9, x * 0.76, 1.8, -0.75, NOIR, M.Metal)
	end
	cx(0.16, 1.5, 0, 3.25, -0.75, NOIR, M.Rubber)
	b(1.5, 0.16, 1.7, 0, 0.42, 0, NOIR, M.Metal)
	b(0.24, 0.4, 0.24, -0.6, 0.2, 0.7, NOIR, M.Rubber)
	b(0.24, 0.4, 0.24, 0.6, 0.2, 0.7, NOIR, M.Rubber)
	b(1.4, 1.35, 1.2, 0, 1.18, 0.05, corps)
	b(1.4, 0.5, 1.2, 0, 2.1, 0.05, corps, nil, "WedgePart", CFrame.Angles(0, math.pi, 0))
	for k = 0, 4 do -- grille d'aération
		b(0.9, 0.07, 0.06, 0, 0.8 + k * 0.14, 0.67, NOIR)
	end
	b(1.42, 0.12, 1.22, 0, 1.62, 0.05, NOIR)
	cz(0.44, 0.1, -0.34, 1.82, 0.68, ACIER, M.Metal) -- manomètre
	cz(0.36, 0.12, -0.34, 1.82, 0.69, BLANC)
	b(0.04, 0.16, 0.14, -0.31, 1.86, 0.7, rgb(214, 40, 36), nil, nil, CFrame.Angles(0, 0, -0.6))
	cz(0.3, 0.16, 0.36, 1.82, 0.7, rgb(214, 40, 36)) -- bouton
	cz(0.28, 0.4, -0.4, 0.72, 0.8, LAITON, M.Metal)
	cz(0.28, 0.4, 0.4, 0.72, 0.8, LAITON, M.Metal)
	-- Tuyau : enroulé sur l'enrouleur à partir du niveau 3
	if n >= 3 then
		for k = -1, 1 do
			cx(1.15, 0.24, k * 0.26, 2.72, -0.62, rgb(20, 20, 22), M.Rubber)
		end
		for _, x in { -0.46, 0.46 } do cx(1.4, 0.07, x, 2.72, -0.62, corps, M.Metal) end
	else
		for k = 0, 2 do
			cz(1.25 - k * 0.16, 0.16, 0, 2.62, -0.52 + k * 0.05, rgb(20 + k * 12, 20 + k * 12, 22 + k * 12), M.Rubber)
		end
	end
	-- Pistolet et lance sur le côté
	c(0.13, 2.1, 1.3, 1.5, 0.2, ACIER, M.Metal)
	c(0.24, 0.24, 1.3, 0.4, 0.2, corps)
	b(0.24, 0.34, 0.8, 1.3, 2.6, 0.02, NOIR)
	b(0.2, 0.6, 0.24, 1.3, 2.5, -0.4, NOIR, nil, nil, CFrame.Angles(-0.3, 0, 0))
	if n >= 4 then -- moteur thermique pro
		cx(0.5, 0.6, -0.95, 1.5, 0.05, ACIER, M.Metal)
		for k = 0, 3 do cx(0.72, 0.05, -0.76 - k * 0.12, 1.5, 0.05, ACIER, M.Metal) end
	end
	if n == 5 then
		c(0.95, 0.7, 0, 2.62, 0.2, rgb(190, 222, 240), M.Glass).Transparency = 0.3
		s(0.14, 0.36, 2.1, 0.66, rgb(80, 255, 140), M.Neon)
	end
end

-- SÉCHAGE : vieux chiffon, puis piles de microfibres
function CREER.serviette(parent, cf, n, e)
	local b, _, _, cx = outils(parent, cf * CFrame.Angles(0, -0.25, 0), e)
	if n == 1 then
		for k = 0, 2 do
			b(2.1 - k * 0.3, 0.26, 1.6 - k * 0.2, k * 0.12, 0.16 + k * 0.24, k * 0.08, rgb(154 - k * 8, 144 - k * 8, 128 - k * 8), M.Fabric, nil, CFrame.Angles(0.05 * k, 0.35 * k, 0.07 * (k - 1)))
		end
		for k = 0, 4 do
			cx(0.36, 0.05, -0.6 + k * 0.32, 0.72 + k % 2 * 0.02, 0.35 - k % 3 * 0.3, rgb(92, 78, 60), M.Fabric).CFrame *= DEBOUT
		end
		return
	end
	local tons = { rgb(54, 142, 226), rgb(246, 198, 48), rgb(86, 92, 104), rgb(222, 72, 62), rgb(66, 180, 96) }
	for k = 0, n - 1 do
		local ton = tons[(k + n) % 5 + 1]
		local y = 0.24 + k * 0.45
		b(2.5, 0.4, 1.7, 0, y, 0, ton, M.Fabric)
		cx(0.42, 2.5, 0, y, 0.85, ton, M.Fabric) -- pli arrondi
		b(2.52, 0.05, 1.72, 0, y, 0.02, ton:Lerp(NOIR, 0.25), M.Fabric)
		b(0.3, 0.2, 0.05, 0.9, y, 1.07, BLANC, M.Fabric) -- étiquette
	end
	local y = 0.45 + n * 0.45
	for k = 0, 1 do -- deux serviettes roulées par-dessus
		local ton = tons[(k * 2 + n + 1) % 5 + 1]
		cx(0.72, 2.2, 0, y + 0.08, -0.4 + k * 0.76, ton, M.Fabric)
		cx(0.42, 2.22, 0, y + 0.08, -0.4 + k * 0.76, ton:Lerp(NOIR, 0.22), M.Fabric)
	end
end

-- CIRE : boîte vide, boîte neuve, flacon, coffret céramique, flacon diamant
function CREER.cire(parent, cf, n, e)
	local b, c, _, _, s = outils(parent, cf, e)
	local ton = ({ rgb(120, 92, 70), rgb(214, 44, 40), rgb(24, 116, 220), rgb(30, 32, 40), rgb(226, 172, 62) })[n]
	if n <= 3 then
		local x = if n == 3 then -0.75 else 0
		c(2.1, 0.75, x, 0.38, 0, ton, M.Metal)
		c(2.16, 0.08, x, 0.74, 0, ACIER, M.Metal)
		c(1.9, 0.06, x, 0.77, 0, if n == 1 then rgb(74, 66, 58) else rgb(250, 232, 172), M.SmoothPlastic)
		-- Couvercle appuyé derrière, tampon applicateur
		local couvercle = CFrame.Angles(math.rad(72), 0, 0)
		b(0.24, 2.1, 2.1, x, 1.1, -1.05, ton, if n == 1 then M.CorrodedMetal else M.Metal, "Cylinder", couvercle * DEBOUT)
		b(0.28, 1.4, 1.4, x, 1.1, -1.03, BLANC, nil, "Cylinder", couvercle * DEBOUT)
		if n >= 2 then
			c(1, 0.3, x + 1.1, 0.95, 0.35, rgb(250, 200, 50), M.Fabric, CFrame.Angles(0.2, 0, -0.35))
		end
	end
	if n == 3 then
		c(1, 1.9, 1.1, 0.95, -0.2, ton)
		c(0.7, 0.3, 1.1, 2.05, -0.2, ton)
		c(0.46, 0.5, 1.1, 2.4, -0.2, NOIR)
		b(0.7, 1, 0.06, 1.1, 0.95, 0.29, BLANC)
	elseif n == 4 then
		b(2.6, 0.5, 1.8, 0, 0.25, 0.1, ton)
		b(2.4, 0.08, 1.6, 0, 0.5, 0.1, rgb(52, 56, 66), M.Fabric)
		b(2.6, 1.7, 0.2, 0, 1.2, -0.9, ton, nil, nil, CFrame.Angles(-0.18, 0, 0))
		b(1.5, 0.3, 0.06, 0, 1.4, -0.82, ACIER, M.Metal, nil, CFrame.Angles(-0.18, 0, 0))
		for k = -1, 1 do
			c(0.56, 1.1, k * 0.72, 1.02, 0.1, rgb(150, 210, 240), M.Glass).Transparency = 0.2
			c(0.34, 0.42, k * 0.72, 1.76, 0.1, NOIR)
			b(0.34, 0.5, 0.05, k * 0.72, 0.98, 0.39, BLANC)
		end
	elseif n == 5 then
		c(2.3, 0.24, 0, 0.12, 0, NOIR, M.Marble)
		c(1.5, 1.5, 0, 1, 0, rgb(168, 226, 250), M.Glass).Transparency = 0.25
		c(1.2, 1.1, 0, 0.9, 0, rgb(255, 214, 110))
		c(1.56, 0.16, 0, 0.36, 0, ton, M.Metal)
		c(1.56, 0.16, 0, 1.72, 0, ton, M.Metal)
		c(0.7, 0.3, 0, 1.92, 0, ton, M.Metal)
		s(0.95, 0, 2.5, 0, rgb(198, 240, 255), M.Glass).Reflectance = 0.3
		b(0.75, 0.75, 0.75, 0, 2.5, 0, rgb(232, 250, 255), M.Glass, nil, CFrame.Angles(0.8, 0.6, 0)).Transparency = 0.2
	end
end

-- INTÉRIEUR : aspirateur, brosse à sièges, chiffon et leur spray. Le kit de la boutique réunit les trois.
local TEINTES = { rgb(150, 126, 96), rgb(214, 48, 42), rgb(34, 126, 228), rgb(36, 40, 50), rgb(232, 176, 60) }
function CREER.aspirateur(parent, cf, n, e)
	local b, c, cz, cx, s = outils(parent, cf, e)
	local ton, h = TEINTES[n], 1 + n * 0.12
	for k = 0, 3 do s(0.34, math.cos(k * 1.571 + 0.78) * 0.75, 0.17, math.sin(k * 1.571 + 0.78) * 0.75, NOIR, M.Rubber) end
	c(1.8, h, 0, 0.3 + h / 2, 0, if n >= 4 then ACIER else ton, if n >= 4 then M.Metal else M.Plastic)
	c(1.88, 0.12, 0, 0.34 + h * 0.75, 0, NOIR, M.Rubber)
	c(1.8, 0.5, 0, 0.55 + h, 0, if n >= 4 then ton else NOIR, M.Plastic)
	s(1.7, 0, 0.72 + h, 0, if n >= 4 then ton else NOIR, M.Plastic)
	b(0.9, 0.12, 0.2, 0, 1.72 + h, 0, NOIR, M.Rubber)
	c(0.24, 0.08, 0.45, 1.3 + h, 0.55, rgb(230, 50, 44), M.Plastic)
	for k = 0, 9 do -- tuyau annelé qui descend et s'enroule
		local a = k * 0.33
		cz(0.36, 0.2, 0.9 + math.sin(a) * 0.55, 0.3 + h * (1 - k / 11), 0.35 + k * 0.1, if k % 2 == 0 then NOIR else rgb(66, 68, 76), M.Rubber)
	end
	cz(0.3, 1.5, 1.1, 0.25, 1.35, ACIER, M.Metal)
	b(0.95, 0.2, 0.4, 1.1, 0.16, 2.1, NOIR, M.Plastic)
end
function CREER.shampoing(parent, cf, n, e)
	local b, c, _, _, s = outils(parent, cf, e)
	b(1.1, 0.34, 2, -0.7, 0.75, 0.2, TEINTES[n], M.Plastic)
	b(0.5, 0.3, 1.2, -0.7, 1.02, 0.2, TEINTES[n]:Lerp(BLANC, 0.2), M.Rubber)
	for x = -2, 2 do
		for z = -3, 3 do c(0.12, 0.5, -0.7 + x * 0.21, 0.34, 0.2 + z * 0.27, rgb(238, 240, 242), M.Fabric) end
	end
	c(1, 1.7, 0.75, 0.85, -0.2, rgb(238, 242, 246), M.Plastic)
	c(1.02, 0.7, 0.75, 0.8, -0.2, TEINTES[n], M.Plastic)
	c(0.4, 0.4, 0.75, 1.9, -0.2, NOIR, M.Plastic)
	for k = 0, 4 do s(0.34 + k % 2 * 0.14, -0.7 + math.cos(k * 1.9) * 0.6, 0.14, 0.2 + math.sin(k * 1.9), BLANC, M.Snow) end
end
function CREER.chiffon(parent, cf, n, e)
	local b, c = outils(parent, cf, e)
	b(1.7, 0.2, 1.5, -0.55, 0.12, 0.2, TEINTES[n], M.Fabric)
	b(1.6, 0.2, 1.4, -0.5, 0.32, 0.18, TEINTES[n]:Lerp(BLANC, 0.3), M.Fabric)
	b(1.5, 0.16, 0.7, -0.5, 0.5, -0.1, TEINTES[n]:Lerp(BLANC, 0.12), M.Fabric, nil, CFrame.Angles(0.1, 0.12, 0))
	c(0.8, 1.4, 0.85, 0.7, -0.1, rgb(150, 214, 240), M.Glass).Transparency = 0.25 -- spray à vitres
	c(0.7, 1, 0.85, 0.55, -0.1, rgb(70, 160, 230), M.Plastic)
	c(0.3, 0.3, 0.85, 1.52, -0.1, BLANC, M.Plastic)
	b(0.3, 0.3, 0.8, 0.85, 1.78, 0.05, NOIR, M.Plastic)
	b(0.12, 0.42, 0.12, 0.85, 1.5, 0.32, NOIR, M.Plastic, nil, CFrame.Angles(0.3, 0, 0))
end
CREER.lustrage = CREER.cire
function CREER.interieur(parent, cf, n, e)
	CREER.aspirateur(parent, cf * CFrame.new(-0.75 * e, 0, -0.3 * e), n, e * 0.85)
	CREER.shampoing(parent, cf * CFrame.new(1.45 * e, 0, 0.1 * e), n, e * 0.55)
	if n >= 3 then CREER.chiffon(parent, cf * CFrame.new(-1.6 * e, 0, 1.3 * e), n, e * 0.5) end
end

function O.creer(parent, cle, niveau, cf, echelle)
	CREER[cle](parent, cf, niveau, echelle or 1)
end

return O
