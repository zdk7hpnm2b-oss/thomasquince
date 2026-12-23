--[[ CABINE : l'intérieur de la voiture.
     1) Les règles, communes au serveur (qui juge) et à l'écran : où sont les miettes, les taches et la poussière.
     2) Le décor et le rendu : sièges, tableau de bord, volant... construits seulement sur l'écran du laveur. ]]
local C = require(script.Parent:WaitForChild("Config"))
local A = require(script.Parent:WaitForChild("Atelier"))
local L = require(script.Parent:WaitForChild("Lavage"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local N = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local BLANC, NOIR, ACIER = Color3.new(1, 1, 1), rgb(24, 25, 29), rgb(176, 182, 192)
local DEUX_PLACES = { sport = true, supercar = true, fourgonnette = true }
local ang = CFrame.Angles

function N.deuxPlaces(style)
	return DEUX_PLACES[style] == true
end

-- Repère de l'habitacle : au plancher, X vers le conducteur, Z vers le pare-brise
local function repere(style, sol)
	local f, total = Formes[style], 0
	for _, v in f.zones.verre do total += v[7] end
	return sol * CFrame.new(0, f.bas + 0.15, total / #f.zones.verre)
end

---------------------------------------------------------------
-- 1) LES RÈGLES. Un point est sale (e = 0) puis propre (e = 4). q = avancée de 0 à 1. etape = l'outil qu'il lui faut.
---------------------------------------------------------------
local DOSSIER_AV, DOSSIER_AR = ang(-0.16, 0, 0), ang(-0.14, 0, 0) -- inclinaison des dossiers
local PAREBRISE = CFrame.new(0, 3.68, 3.82) * ang(-0.92, 0, 0)
local VOLANT = CFrame.new(1.85, 2.35, 2.75) * ang(0.42, 0, 0)
local VERS_Z = ang(math.pi / 2, 0, 0) -- Y d'une surface tourné vers l'avant
local VERS_ARRIERE = ang(-math.pi / 2, 0, 0)

-- { étape, place de la surface (Y = sa normale), largeur, profondeur, écart entre les points, vitre ? }
local function surfaces(arriere)
	local s = {}
	local function a(...) table.insert(s, { ... }) end
	for _, x in { -1.85, 1.85 } do
		a(6, CFrame.new(x, 0.07, 3.45), 1.9, 1.3, 0.48) -- tapis avant
		a(6, CFrame.new(x, 1.27, 1.25), 1.5, 1.6, 0.52) -- assises
		a(7, CFrame.new(x, 1.27, 1.25), 1.5, 1.6, 0.62)
		a(7, CFrame.new(x, 2.35, 0.1) * DOSSIER_AV * CFrame.new(0, 0, 0.29) * VERS_Z, 1.4, 1.7, 0.66)
		local porte = ang(0, 0, if x > 0 then math.pi / 2 else -math.pi / 2)
		local cote = if x > 0 then 1 else -1
		a(8, CFrame.new(cote * 3.12, 1.35, 1.6) * porte, 1.3, 3.2, 0.74)
		a(8, CFrame.new(cote * 3.2, 3.3, 1) * porte, 1.4, 2.8, 0.82, true)
		if arriere then
			a(6, CFrame.new(x, 0.07, -1.75), 2.1, 1.3, 0.5)
			a(8, CFrame.new(cote * 3.12, 1.35, -3) * porte, 1.3, 2.6, 0.78)
			a(8, CFrame.new(cote * 3.2, 3.3, -3) * porte, 1.4, 2.8, 0.86, true)
		end
	end
	a(6, CFrame.new(0, 0.93, 1.4), 0.7, 1.7, 0.45) -- console
	a(8, CFrame.new(0, 2.69, 4.1), 6, 1.2, 0.7) -- dessus du tableau de bord
	a(8, CFrame.new(-1.85, 2.1, 3.36) * VERS_ARRIERE, 2.2, 0.7, 0.6)
	a(8, CFrame.new(0, 2.05, 3.32) * VERS_ARRIERE, 1.1, 0.7, 0.55)
	a(8, PAREBRISE * CFrame.new(0, 0, -0.06) * VERS_ARRIERE, 5.4, 2, 0.85, true)
	if arriere then
		a(6, CFrame.new(0, 1.33, -3.95), 5.4, 1.5, 0.56) -- banquette
		a(7, CFrame.new(0, 1.33, -3.95), 5.4, 1.5, 0.74)
		a(7, CFrame.new(0, 2.45, -5.1) * DOSSIER_AR * CFrame.new(0, 0, 0.29) * VERS_Z, 5.4, 1.5, 0.76)
	end
	return s
end

function N.points(style, sol)
	local base, points = repere(style, sol), {}
	local function ajouter(etape, cf, vitre, taille)
		local k = #points + 1
		local place = base * cf
		points[k] = {
			etape = etape, vitre = vitre, taille = taille or 1, e = 0, q = 0, arriere = cf.Position.Z < -0.6,
			base = place, position = place.Position, normale = place.UpVector, h1 = k * 0.618034 % 1, h2 = k * 0.754878 % 1,
		}
	end
	for _, s in surfaces(not DEUX_PLACES[style]) do
		local nx, nz = math.max(1, math.floor(s[3] / s[5] + 0.5)), math.max(1, math.floor(s[4] / s[5] + 0.5))
		for i = 1, nx do
			for j = 1, nz do
				local k = #points + 1
				local u = ((i - 0.5) / nx - 0.5) * s[3] + (k * 0.618034 % 1 - 0.5) * s[5] * 0.6
				local v = ((j - 0.5) / nz - 0.5) * s[4] + (k * 0.754878 % 1 - 0.5) * s[5] * 0.6
				ajouter(s[1], s[2] * CFrame.new(u, 0, v), s[6])
			end
		end
	end
	for k = 0, 6 do -- la jante du volant
		ajouter(8, VOLANT * ang(0, 0, k * math.pi * 2 / 7) * CFrame.new(0, 0.72, -0.1) * VERS_ARRIERE, nil, 0.42)
	end
	return points
end

function N.reglage(niveau)
	return { rayon = C.Rayon[niveau] * 0.3 + 0.42, force = 0.36 }
end

-- Un coup d'outil. Renvoie les points touchés.
function N.frapper(points, etape, position, r)
	local touches = {}
	for _, p in points do
		if p.etape == etape and p.e == 0 then
			local loin = (p.position - position).Magnitude / r.rayon
			if loin <= 1 then
				p.q += r.force * (1 - 0.5 * loin * loin)
				if p.q >= 1 then p.e, p.q = 4, 0 end
				table.insert(touches, p)
			end
		end
	end
	return touches
end

---------------------------------------------------------------
-- 2) LE DÉCOR : du tissu usé de la petite citadine au cuir crème du manoir
---------------------------------------------------------------
local STYLES = {
	{ siege = rgb(96, 108, 128), milieu = rgb(122, 134, 152), matiere = M.Fabric, bord = rgb(58, 60, 66), decor = rgb(82, 85, 92), matDecor = M.SmoothPlastic },
	{ siege = rgb(62, 66, 76), milieu = rgb(86, 96, 116), matiere = M.Fabric, bord = rgb(46, 48, 54), decor = rgb(126, 132, 142), matDecor = M.Metal },
	{ siege = rgb(196, 168, 132), milieu = rgb(212, 188, 154), matiere = M.Leather, bord = rgb(52, 44, 40), decor = rgb(122, 78, 44), matDecor = M.Wood },
	{ siege = rgb(38, 38, 42), milieu = rgb(158, 28, 32), matiere = M.Leather, bord = rgb(30, 31, 35), decor = rgb(150, 156, 166), matDecor = M.Metal, neon = rgb(255, 60, 60) },
	{ siege = rgb(34, 35, 40), milieu = rgb(222, 108, 30), matiere = M.Leather, bord = rgb(26, 27, 31), decor = rgb(60, 64, 72), matDecor = M.Fabric, neon = rgb(255, 150, 40) },
	{ siege = rgb(236, 224, 202), milieu = rgb(246, 238, 222), matiere = M.Leather, bord = rgb(66, 46, 36), decor = rgb(214, 170, 82), matDecor = M.Metal, neon = rgb(120, 200, 255) },
}

local function decor(m, base, arriere, quartier, couleur)
	local s = STYLES[quartier]
	local function b(sx, sy, sz, x, y, z, teinte, matiere, forme, angle)
		local cf = base * CFrame.new(x, y, z)
		if angle then cf *= angle end
		local p = A.bloc(m, Vector3.new(sx, sy, sz), cf, teinte, matiere, forme)
		p.CanCollide, p.CanTouch, p.CastShadow = false, false, false
		return p
	end
	local Z, Y = ang(0, math.pi / 2, 0), ang(0, 0, math.pi / 2) -- axe des cylindres
	local fond = if arriere then -6 else -1.35
	local long, milieu = 4.9 - fond, (4.9 + fond) / 2
	local clair = s.bord:Lerp(BLANC, 0.12)

	-- Plancher, tapis, tunnel central
	b(6.8, 0.2, long, 0, -0.1, milieu, s.bord:Lerp(NOIR, 0.2), M.Carpet)
	for _, x in { -1.85, 1.85 } do
		for _, z in if arriere then { 3.45, -1.75 } else { 3.45 } do
			b(2.3, 0.06, 1.7, x, 0.03, z, rgb(44, 46, 52), M.Fabric)
			b(2.1, 0.02, 1.5, x, 0.06, z, rgb(58, 61, 68), M.Carpet)
		end
	end
	b(1.1, 0.9, 4.2, 0, 0.45, 1.6, s.bord)
	b(0.86, 0.04, 3.8, 0, 0.91, 1.6, s.decor, s.matDecor)
	for _, x in { -0.22, 0.22 } do b(0.05, 0.36, 0.36, x, 0.94, 0.55, NOIR, nil, "Cylinder", Y) end
	b(0.9, 0.12, 0.12, 0, 1.25, 2.3, ACIER, M.Metal, "Cylinder", Y * ang(0, 0, 0.2))
	b(0.34, 0.34, 0.34, 0, 1.68, 2.2, s.bord, M.Leather, "Ball")
	b(0.5, 0.16, 0.5, 0, 0.98, 2.3, NOIR, M.Leather)

	-- Sièges : assise, bourrelets, dossier, coutures, appuie-tête
	local function siege(x)
		b(1.8, 0.7, 1.7, x, 0.4, 1.15, NOIR)
		b(1.6, 0.42, 2, x, 1.04, 1.25, s.milieu, s.matiere)
		for _, c in { -0.92, 0.92 } do
			b(2, 0.5, 0.5, x + c, 1.14, 1.25, s.siege, s.matiere, "Cylinder", Z)
			b(0.5, 0.5, 0.5, x + c, 1.14, 2.25, s.siege, s.matiere, "Ball")
		end
		b(1.9, 0.44, 0.44, x, 1.03, 2.24, s.siege, s.matiere, "Cylinder")
		local d = CFrame.new(x, 2.35, 0.1) * DOSSIER_AV
		local function q(sx, sy, sz, dx, dy, dz, teinte, matiere, forme, angle)
			local cf = d * CFrame.new(dx, dy, dz)
			if angle then cf *= angle end
			b(sx, sy, sz, cf.Position.X, cf.Position.Y, cf.Position.Z, teinte, matiere, forme, cf.Rotation)
		end
		q(1.6, 2.1, 0.5, 0, 0, 0, s.milieu, s.matiere)
		q(2, 2.1, 0.3, 0, 0, -0.18, s.siege, s.matiere)
		for _, c in { -0.88, 0.88 } do q(2.1, 0.44, 0.5, c, 0, 0.08, s.siege, s.matiere, "Cylinder", Y) end
		q(1.8, 0.5, 0.5, 0, 1.02, -0.04, s.siege, s.matiere, "Cylinder")
		for k = -1, 1 do -- coutures
			q(1.5, 0.025, 0.02, 0, k * 0.5, 0.255, s.siege:Lerp(BLANC, 0.3), M.Fabric)
		end
		for _, c in { -0.25, 0.25 } do q(0.5, 0.09, 0.09, c, 1.4, -0.05, ACIER, M.Metal, "Cylinder", Y) end
		for _, c in { -0.66, 0.66 } do -- double surpiqûre, comme sur un vrai siège
			for k = 0, 8 do q(0.02, 0.13, 0.02, c, -0.9 + k * 0.225, 0.256, s.siege:Lerp(BLANC, 0.45), M.Fabric) end
			for k = 0, 7 do b(0.02, 0.02, 0.13, x + c, 1.255, 0.45 + k * 0.225, s.siege:Lerp(BLANC, 0.45), M.Fabric) end
		end
		for k = 0, 3 do b(1.24, 0.03, 0.035, x, 1.252, 0.6 + k * 0.42, s.milieu:Lerp(NOIR, 0.35), s.matiere) end -- creux du rembourrage
		b(0.12, 0.5, 0.14, x + (if x > 0 then -1.05 else 1.05), 1.2, 0.25, NOIR) -- attache de ceinture
		b(0.05, 0.1, 0.12, x + (if x > 0 then -1.05 else 1.05), 1.47, 0.25, rgb(200, 34, 34))
		q(1.05, 0.6, 0.34, 0, 1.78, -0.03, s.siege, s.matiere)
		q(0.8, 0.42, 0.04, 0, 1.78, 0.15, s.milieu, s.matiere)
		q(1.3, 0.8, 0.08, 0, -0.35, -0.37, s.bord, M.Fabric) -- poche derrière le siège
	end
	siege(1.85)
	siege(-1.85)

	if arriere then
		b(6.3, 0.9, 2.1, 0, 0.42, -4.1, s.bord, M.Fabric)
		for k = -1, 1 do
			b(2, 0.4, 1.9, k * 2.06, 1.1, -4, if k == 0 then s.siege else s.milieu, s.matiere)
			for n = 0, 6 do
				for _, c in { -0.72, 0.72 } do b(0.02, 0.02, 0.13, k * 2.06 + c, 1.305, -4.75 + n * 0.23, s.siege:Lerp(BLANC, 0.45), M.Fabric) end
			end
			for n = 0, 2 do b(1.36, 0.03, 0.035, k * 2.06, 1.302, -4.6 + n * 0.5, s.milieu:Lerp(NOIR, 0.35), s.matiere) end
			b(2, 0.4, 0.4, k * 2.06, 1.1, -3.05, s.siege, s.matiere, "Cylinder")
			local d = CFrame.new(k * 2.06, 2.45, -5.1) * DOSSIER_AR
			b(2, 2.1, 0.5, d.Position.X, d.Position.Y, d.Position.Z, if k == 0 then s.siege else s.milieu, s.matiere, nil, DOSSIER_AR)
			b(2.02, 0.4, 0.4, k * 2.06, 3.48, -5.27, s.siege, s.matiere, "Cylinder")
			b(1, 0.5, 0.3, k * 2.06, 3.85, -5.35, s.siege, s.matiere)
			b(0.3, 0.12, 0.16, k * 2.06 + 0.6, 1.36, -4.85, rgb(196, 30, 30)) -- boucle de ceinture
		end
		b(6.8, 0.14, 0.9, 0, 3.05, -5.75, s.bord, M.Fabric)
		b(6.8, 3.1, 0.2, 0, 1.5, -6.05, s.bord, M.Fabric)
		b(6.6, 1.5, 0.06, 0, 3.85, -6, rgb(170, 200, 214), M.Glass).Transparency = 0.78
	else
		b(6.8, 4.8, 0.3, 0, 2.3, -1.2, s.bord, M.Fabric)
		for k = -1, 1 do b(1.7, 0.06, 0.04, k * 2, 3.6, -1.03, s.decor, s.matDecor) end
	end

	-- Tableau de bord
	b(6.8, 0.9, 1.6, 0, 2.05, 4.2, s.bord)
	b(6.8, 0.8, 1, 0, 1.45, 4.5, NOIR)
	b(6.8, 1.6, 0.2, 0, 0.6, 4.85, NOIR, M.Carpet)
	b(6.8, 0.16, 1.7, 0, 2.58, 4.15, clair, M.Leather)
	b(6.8, 0.3, 0.3, 0, 2.5, 3.34, clair, M.Leather, "Cylinder")
	b(6.6, 0.12, 0.05, 0, 1.72, 3.38, s.decor, s.matDecor)
	b(2.1, 0.02, 0.03, -1.85, 2.32, 3.38, NOIR) -- boîte à gants
	b(0.4, 0.09, 0.06, -1.85, 2.2, 3.37, ACIER, M.Metal)
	for _, x in { -2.95, -0.85, 0.85, 2.95 } do -- aérateurs
		b(0.46, 0.4, 0.05, x, 2.12, 3.38, NOIR)
		for k = -1, 1 do b(0.4, 0.03, 0.04, x, 2.12 + k * 0.1, 3.34, ACIER, M.Metal) end
	end
	-- Boutons, chiffres de l'autoradio, clé de contact, porte-gobelets, moquette des seuils
	for k = -2, 2 do b(0.2, 0.09, 0.04, k * 0.26, 1.6, 3.36, rgb(52, 55, 62)) b(0.05, 0.02, 0.02, k * 0.26, 1.61, 3.335, rgb(255, 180, 90), M.Neon) end
	for k = 0, 1 do b(0.06, 0.4, 0.4, 0, 0.95, 0.95 + k * 0.5, rgb(20, 20, 23), nil, "Cylinder", Y) b(0.03, 0.46, 0.46, 0, 0.94, 0.95 + k * 0.5, ACIER, M.Metal, "Cylinder", Y) end
	b(6.7, 0.02, 0.03, 0, 2.665, 3.5, clair:Lerp(BLANC, 0.35), M.Fabric) -- surpiqûre de la planche de bord
	-- Compteurs sous leur visière
	b(1.7, 0.14, 0.7, 1.85, 3.02, 3.7, clair, M.Leather)
	for _, c in { -0.8, 0.8 } do b(0.12, 0.4, 0.6, 1.85 + c, 2.8, 3.72, clair, M.Leather) end
	b(1.5, 0.42, 0.06, 1.85, 2.78, 3.9, NOIR)
	for _, c in { -0.36, 0.36 } do
		b(0.04, 0.38, 0.38, 1.85 + c, 2.79, 3.86, rgb(230, 240, 250), M.Neon, "Cylinder", Z)
		b(0.04, 0.32, 0.32, 1.85 + c, 2.79, 3.84, NOIR, nil, "Cylinder", Z)
		b(0.03, 0.16, 0.02, 1.85 + c, 2.84, 3.81, rgb(255, 70, 50), M.Neon, nil, ang(0, 0, 0.6 + c))
	end
	-- Écran ou vieil autoradio
	if quartier >= 3 then
		b(1.5, 0.86, 0.1, 0, 3.02, 3.42, NOIR)
		b(1.38, 0.74, 0.02, 0, 3.02, 3.36, rgb(28, 62, 96), M.Neon)
		b(0.1, 0.72, 0.02, 0.2, 3.02, 3.345, rgb(90, 190, 255), M.Neon, nil, ang(0, 0, 0.5))
		b(1.3, 0.07, 0.02, 0, 2.95, 3.345, rgb(220, 230, 240), M.Neon)
		b(0.14, 0.14, 0.14, 0.12, 3, 3.33, rgb(255, 90, 70), M.Neon, "Ball")
	else
		b(1.1, 0.4, 0.05, 0, 2.2, 3.36, NOIR)
		b(0.55, 0.16, 0.02, 0, 2.26, 3.33, rgb(255, 160, 60), M.Neon)
		for _, x in { -0.42, 0.42 } do b(0.1, 0.18, 0.18, x, 2.2, 3.31, ACIER, M.Metal, "Cylinder", Z) end
	end
	for k = -1, 1 do b(0.1, 0.2, 0.2, k * 0.34, 1.9, 3.33, ACIER, M.Metal, "Cylinder", Z) end

	-- Volant : jante ronde, branches, moyeu
	local function v(sx, sy, sz, cf, teinte, matiere, forme)
		local place = VOLANT * cf
		b(sx, sy, sz, place.Position.X, place.Position.Y, place.Position.Z, teinte, matiere, forme, place.Rotation)
	end
	for k = 0, 19 do
		v(0.27, 0.17, 0.17, ang(0, 0, k * math.pi / 10) * CFrame.new(0, 0.72, 0), if k % 10 < 2 then s.decor else NOIR, M.Leather, "Cylinder")
	end
	for _, a in { math.pi / 2, -math.pi / 2, math.pi } do v(0.2, 0.6, 0.08, ang(0, 0, a) * CFrame.new(0, 0.4, 0.03), s.decor, s.matDecor) end
	v(0.16, 0.56, 0.56, Z, s.bord:Lerp(NOIR, 0.4), M.Leather, "Cylinder")
	v(0.18, 0.2, 0.2, Z, ACIER, M.Metal, "Cylinder")
	v(0.9, 0.3, 0.3, CFrame.new(0, 0, 0.5) * Z, NOIR, nil, "Cylinder")
	for _, c in { -1, 1 } do v(0.6, 0.08, 0.08, CFrame.new(c * 0.45, 0.12, 0.3) * ang(0, 0, c * 0.3), NOIR, nil, "Cylinder") end
	for k = 0, 2 do b(0.26, 0.4, 0.08, 1.45 + k * 0.4, 0.55, 4.05, ACIER, M.Metal, nil, ang(-0.5, 0, 0)) end

	-- Portes, vitres, montants, pavillon
	for _, c in { -1, 1 } do
		b(0.3, 2.6, long, c * 3.35, 1.25, milieu, s.bord)
		b(0.36, 0.14, long, c * 3.3, 2.5, milieu, clair, M.Leather)
		b(0.05, 4.3 - 2.5, long, c * 3.42, 3.4, milieu, rgb(170, 200, 214), M.Glass).Transparency = 0.82
		b(0.3, 0.34, long - 2.4, c * 3.35, 4.45, milieu - 1.2, clair, M.Fabric)
		for _, z in if arriere then { 1.4, -3.1 } else { 1.4 } do
			b(0.42, 0.2, 2, c * 3.05, 1.62, z, s.siege, s.matiere)
			b(0.03, 0.75, 2.6, c * 3.19, 1.85, z, s.milieu, s.matiere)
			b(0.08, 0.13, 0.5, c * 3.14, 2.12, z + 0.9, ACIER, M.Metal)
			b(0.05, 0.8, 0.8, c * 3.19, 0.65, z + 0.9, NOIR, nil, "Cylinder")
			b(0.06, 0.62, 0.62, c * 3.18, 0.65, z + 0.9, rgb(70, 74, 82), M.Fabric, "Cylinder")
			b(0.2, 0.5, 1.6, c * 3.1, 0.55, z - 0.6, NOIR)
			if s.neon then b(0.04, 0.05, 2.7, c * 3.17, 1.44, z, s.neon, M.Neon) end
		end
		b(0.34, 2.2, 0.5, c * 3.36, 3.5, -0.75, s.bord, M.Fabric) -- montant et ceinture
		b(0.03, 2.4, 0.24, c * 3.16, 3.2, -0.72, NOIR, M.Fabric)
		b(0.12, 0.3, 0.26, c * 3.13, 4.1, -0.72, clair)
		if arriere then b(0.34, 2.2, 0.8, c * 3.36, 3.5, -5.6, s.bord, M.Fabric) end
		b(0.34, 3, 0.34, c * 3.3, PAREBRISE.Position.Y, PAREBRISE.Position.Z, s.bord, nil, nil, PAREBRISE.Rotation)
		b(1.9, 0.07, 0.7, c * 1.7, 4.5, 2.1, rgb(206, 202, 192), M.Fabric, nil, ang(0.12, 0, 0)) -- pare-soleil
	end
	b(6.7, 3, 0.05, 0, PAREBRISE.Position.Y, PAREBRISE.Position.Z + 0.03, rgb(180, 206, 218), M.Glass, nil, PAREBRISE.Rotation).Transparency = 0.86
	b(7, 0.2, long - 2.3, 0, 4.7, milieu - 1.15, rgb(214, 210, 202), M.Fabric)
	b(7, 0.3, 4, 0, 2.2, 7, couleur, M.SmoothPlastic, nil, ang(0.06, 0, 0)).Reflectance = 0.15 -- le capot, vu du dedans
	-- Rétroviseur et petit sapin qui sent bon
	b(1.15, 0.36, 0.12, 0, 4.18, 2.75, NOIR)
	b(1.05, 0.28, 0.02, 0, 4.18, 2.68, rgb(176, 196, 210), M.Glass).Reflectance = 0.4
	b(0.3, 0.07, 0.07, 0, 4.45, 2.8, NOIR, nil, "Cylinder", Y)
	b(0.12, 0.02, 0.02, 0.3, 3.96, 2.72, BLANC, nil, "Cylinder", Y)
	for k = 0, 2 do b(0.1 + k * 0.06, 0.07, 0.02, 0.3, 3.88 - k * 0.07, 2.72, rgb(40, 160, 76), M.Fabric) end
	b(0.8, 0.06, 0.5, 0, 4.58, 0.6, rgb(255, 246, 226), M.Neon)
	-- Lumière douce, pour bien voir les taches
	for _, z in if arriere then { 1.2, -3 } else { 1.2 } do
		local source = b(0.2, 0.2, 0.2, 0, 4.1, z, BLANC)
		source.Transparency, source.CanQuery = 1, false
		local lampe = Instance.new("PointLight")
		lampe.Color, lampe.Brightness, lampe.Range, lampe.Shadows = rgb(255, 244, 226), 0.9, 9, false
		lampe.Parent = source
	end
end

---------------------------------------------------------------
-- 3) LE RENDU : miettes qui volent dans l'aspirateur, taches qui moussent, poussière qui s'efface
---------------------------------------------------------------
local V = {}
V.__index = V
local MIETTES = { rgb(224, 188, 116), rgb(246, 226, 160), rgb(196, 140, 76), rgb(236, 236, 230), rgb(172, 96, 40), rgb(120, 146, 60) }
local TACHES = { rgb(92, 54, 30), rgb(70, 40, 28), rgb(140, 40, 52), rgb(118, 84, 36), rgb(66, 62, 58) }

local function grain(parent, couleur, matiere, forme)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Color, p.Material = couleur, matiere or M.SmoothPlastic
	if forme == "galet" then
		local maille = Instance.new("SpecialMesh")
		maille.MeshType = Enum.MeshType.Sphere
		maille.Parent = p
	elseif forme then
		p.Shape = Enum.PartType[forme]
	end
	p.Parent = parent
	return p
end

function N.creer(parent, style, sol, quartier, couleur, salete)
	local m = Instance.new("Model")
	m.Name = "Cabine"
	local base, arriere = repere(style, sol), not DEUX_PLACES[style]
	decor(m, base, arriere, quartier, couleur)
	local v = setmetatable({
		modele = m, points = N.points(style, sol), arriere = arriere, base = base, vols = {}, actifs = {}, verif = 0,
		bouche = base.Position,
	}, V)
	for _, p in v.points do
		p.recu, p.vuQ, p.mousse = -10, 0, 0
		p.pieces, p.taches = {}, {}
		if p.etape == 6 then
			for k = 1, 1 + salete do -- chips, sable, papier, feuilles
				local a, g = (p.h1 * 7 + k * 2.4), (p.h2 * 5 + k * 1.7) % 1
				local forme = if g < 0.35 then "Cylinder" elseif g < 0.8 then "galet" else nil
				local t = 0.055 + g * 0.1
				local part = grain(m, MIETTES[math.floor(p.h1 * 40 + k * 3) % #MIETTES + 1], if g > 0.8 then M.Fabric else M.Sand, forme)
				part.Size = if forme == "Cylinder" then Vector3.new(0.03, t * 1.5, t * 1.5) else Vector3.new(t, t * 0.6, t * 1.2)
				local debout = if forme == "Cylinder" then ang(0, 0, math.pi / 2 + 0.3) else ang(0.3, a, 0)
				part.CFrame = p.base * CFrame.new(math.cos(a) * 0.17, 0.04, math.sin(a) * 0.17) * debout
				table.insert(p.pieces, part)
			end
		elseif p.etape == 7 then
			p.couleur = TACHES[math.floor(p.h2 * 50) % #TACHES + 1]
			for k = 0, 3 do -- une tache = une flaque séchée et ses éclaboussures
				local tache = grain(m, p.couleur, M.Fabric, "galet")
				local a = p.h1 * 6 + k * (1.7 + p.h2)
				local l = if k == 0 then 0.36 + p.h1 * 0.2 + salete * 0.05 elseif k == 1 then 0.3 else 0.08 + (p.h2 + k * 0.4) % 1 * 0.12
				local d = if k == 0 then 0 elseif k == 1 then 0.17 else 0.32
				tache.Size = Vector3.new(l, 0.04, l * (0.6 + (p.h2 + k * 0.37) % 1 * 0.5))
				tache.CFrame = p.base * CFrame.new(math.cos(a) * d, k * 0.003, math.sin(a) * d) * ang(0, a * 2, 0)
				tache.Transparency = 0.28
				if k == 0 then p.pieces[1] = tache else table.insert(p.taches, tache) end
			end
		else
			local voile = grain(m, if p.vitre then rgb(236, 238, 236) else rgb(186, 174, 152), if p.vitre then M.SmoothPlastic else M.Sand, "galet")
			-- deux voiles légers et irréguliers, qui se fondent avec leurs voisins
			p.opaque = if p.vitre then 0.2 + p.h2 * 0.1 else 0.24 + salete * 0.05 + p.h2 * 0.08
			for k = 0, 1 do
				local part = if k == 0 then voile else voile:Clone()
				local l = (0.62 + (p.h1 + k * 0.4) % 1 * 0.3) * p.taille
				part.Size = Vector3.new(l * (1.1 + k * 0.4), 0.02, l * (0.55 + p.h2 * 0.35))
				part.CFrame = p.base * CFrame.new(k * 0.16 * p.taille, 0.01 + p.h1 * 0.015 + k * 0.006, k * 0.12 * p.taille) * ang(0, (p.h2 + k * 0.3) * 6, 0)
				part.Transparency = 1 - p.opaque
				part.Parent = m
				if k == 0 then p.pieces[1] = part else p.taches[1] = part end
			end
		end
	end
	local siege = grain(m, BLANC)
	siege.Name, siege.Transparency, siege.Size = "Siege", 1, Vector3.new(0.2, 0.2, 0.2)
	v.siege = siege
	v:place(false)
	m.Parent = parent
	return v
end

-- S'asseoir à l'avant ou à l'arrière. Renvoie l'endroit à regarder.
function V:place(derriere)
	self.derriere = derriere and self.arriere
	self.siege.CFrame = self.base * CFrame.new(0, 3.45, if self.derriere then -1.75 else 0.95)
	return (self.base * CFrame.new(0, if self.derriere then 1.4 else 1.7, if self.derriere then -4.4 else 3.6)).Position
end

-- Propreté de l'étape, à l'avant et à l'arrière (0 à 1)
function V:restes(etape)
	local fait, total = { 0, 0 }, { 0, 0 }
	for _, p in self.points do
		if p.etape == etape then
			local i = if p.arriere then 2 else 1
			total[i] += 1
			fait[i] += if p.e == 4 then 1 else p.q
		end
	end
	return if total[1] > 0 then fait[1] / total[1] else 1, if total[2] > 0 then fait[2] / total[2] else 1
end

function V:frapper(etape, position, reglage, maintenant)
	local touches = N.frapper(self.points, etape, position, reglage)
	for _, p in touches do
		p.recu = maintenant
		self.actifs[p] = true
	end
	return touches
end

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

function V:avancer(dt, maintenant)
	dt = math.min(dt, 1 / 25)
	for p in self.actifs do
		local but = if p.e == 4 then 1 else p.q
		p.vuQ += (but - p.vuQ) * (1 - math.exp(-10 * dt))
		if p.etape == 6 then
			if p.e == 4 then
				if not p.parti then
					p.parti = true
					for k, part in p.pieces do
						table.insert(self.vols, { part = part, t = -k * 0.03, de = part.Position, taille = part.Size })
					end
				end
				self.actifs[p] = nil
			elseif math.abs(but - p.vuQ) < 0.01 then
				self.actifs[p] = nil
			end
		elseif p.etape == 7 then
			-- La mousse monte en frottant, puis disparaît avec la tache
			local cible = if p.e == 4 then 0 else math.min(1, p.q * 1.6)
			p.mousse += (cible - p.mousse) * (1 - math.exp(-(if p.e == 4 then 3 else 12) * dt))
			p.pieces[1].Transparency = 0.28 + 0.72 * p.vuQ
			for _, tache in p.taches do tache.Transparency = 0.28 + 0.72 * p.vuQ end
			if not p.pieces[2] and p.mousse > 0.03 then
				for k = 2, 4 do p.pieces[k] = grain(self.modele, BLANC:Lerp(p.couleur, 0.12), M.Snow, "galet") end
			end
			for k = 2, #p.pieces do
				local a = p.h1 * 6 + k * 2.1
				local d = (0.3 + (p.h2 + k * 0.3) % 1 * 0.3) * p.mousse
				p.pieces[k].Size = Vector3.new(d, d * 0.6, d)
				p.pieces[k].CFrame = p.base * CFrame.new(math.cos(a) * 0.17, 0.04, math.sin(a) * 0.17)
				p.pieces[k].Transparency = if p.mousse < 0.04 then 1 else 0.05
			end
			if math.abs(but - p.vuQ) < 0.01 and math.abs(cible - p.mousse) < 0.01 then self.actifs[p] = nil end
		else
			p.pieces[1].Transparency = 1 - p.opaque * (1 - p.vuQ)
			p.taches[1].Transparency = p.pieces[1].Transparency
			if math.abs(but - p.vuQ) < 0.01 then
				if p.e == 4 then p.pieces[1].Transparency, p.taches[1].Transparency = 1, 1 end
				self.actifs[p] = nil
			end
		end
	end
	for i = #self.vols, 1, -1 do -- les miettes filent dans la bouche de l'aspirateur
		local w = self.vols[i]
		w.t += dt * 5
		local a = math.clamp(w.t, 0, 1)
		w.part.Size = w.taille * math.max(0.15, 1 - a * a * 0.8)
		w.part.CFrame = CFrame.new(w.de:Lerp(self.bouche, a * a) + Vector3.new(0, math.sin(a * math.pi) * 0.12, 0)) * ang(a * 9, a * 7, 0)
		if a >= 1 then
			w.part.Transparency = 1
			table.remove(self.vols, i)
		end
	end
	self.verif += dt
	if self.verif > 0.35 then
		self.verif = 0
		for _, p in self.points do
			if p.se and maintenant - p.recu > 0.9 then self:adopter(p) end
		end
	end
end

function V:detruire()
	self.modele:Destroy()
end

return N
