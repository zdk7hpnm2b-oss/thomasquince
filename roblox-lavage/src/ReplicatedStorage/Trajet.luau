--[[ LE TRAJET : une petite scène de 2 à 3 secondes. Les portes du camion se ferment, puis il roule vers le client.
     Tout est construit très haut dans le ciel, sur l'écran de ce joueur seulement : pendant ce temps, le vrai décor se charge. ]]
local A = require(script.Parent:WaitForChild("Atelier"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local Village = require(script.Parent:WaitForChild("Village"))
local T = { en = nil }
local rgb, M = Color3.fromRGB, Enum.Material
local ICI = CFrame.new(6000, 800, 6000)
T.ICI = ICI
local LONG, PAS, VITESSE, PORTES = 480, 30, 62, 0.8 -- longueur de la rue, écart entre deux maisons, allure, durée des portes
local BLANC = rgb(248, 246, 240)
local THEMES = {
	["Dubaï"] = { matiere = M.Sand, sol = rgb(226, 206, 166), feuille = rgb(86, 140, 70), murs = { BLANC, rgb(228, 206, 170) }, plat = true, haut = 20 },
	["Grande ville"] = { matiere = M.Pavement, sol = rgb(150, 150, 152), feuille = rgb(82, 130, 66), murs = { rgb(150, 160, 172), rgb(176, 104, 84), rgb(206, 200, 190) }, plat = true, haut = 44 },
	["Campagne"] = { matiere = M.Grass, sol = rgb(116, 152, 72), feuille = rgb(74, 122, 54), murs = { rgb(222, 210, 184), rgb(164, 72, 58) }, haut = 11, rare = true },
	["Montagne"] = { matiere = M.Snow, sol = rgb(236, 242, 250), feuille = rgb(52, 96, 70), murs = { rgb(140, 98, 66), rgb(166, 122, 84) }, toit = rgb(240, 245, 252), haut = 12 },
}

local function muet(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end

-- Un vrai bâtiment du village, façade à l'origine, avec son jardin. Les petites pièces ne font pas d'ombre : même image, beaucoup plus fluide.
local modeles = {}
function T.alleger(dossier)
	for _, p in dossier:GetDescendants() do
		if p:IsA("BasePart") then
			muet(p)
			if math.max(p.Size.X, p.Size.Y, p.Size.Z) < 3 then p.CastShadow = false end
		end
	end
	return dossier
end
function T.maison(parent, place, n)
	local modele = modeles[n]
	if not modele then
		modele = Instance.new("Folder")
		if n >= 10 then Village.commerce(modele, CFrame.identity, 34, n, n - 9, Instance.new("Folder")) else Village.maison(modele, CFrame.new(0, 0, 22), 34, n) end
		for _, p in modele:GetDescendants() do
			if p:IsA("BasePart") and n < 10 then p.CFrame = CFrame.new(0, 0, -22) * p.CFrame end
		end
		modeles[n] = T.alleger(modele)
	end
	local copie = modele:Clone()
	for _, p in copie:GetDescendants() do
		if p:IsA("BasePart") then p.CFrame = place * p.CFrame end
	end
	copie.Parent = parent
end

-- La rue du village : immobile, construite une seule fois puis gardée. C'est le véhicule qui avance dedans.
local rue
local function rueDuVillage()
	if rue then return rue end
	rue = Instance.new("Folder")
	rue.Name = "RueTrajet"
	local function sol(l, h, p, x, y, z, couleur, matiere) muet(A.bloc(rue, Vector3.new(l, h, p), ICI * CFrame.new(x, y, z), couleur, matiere)) end
	sol(1600, 1, 1600, 0, -0.9, 0, rgb(92, 128, 62), M.Grass)
	sol(28, 0.4, 900, -7, -0.18, 0, rgb(58, 58, 62), M.Asphalt)
	for _, x in { 9.5, -23.5 } do
		sol(5, 0.6, 900, x, -0.1, 0, rgb(184, 182, 178), M.Pavement)
		sol(0.5, 0.66, 900, x + (if x > 0 then -2.6 else 2.6), -0.1, 0, rgb(206, 204, 198), M.Concrete)
	end
	for z = -340, 340, 20 do sol(0.5, 0.06, 9, -7, 0.05, z, rgb(236, 236, 230), M.SmoothPlastic) end
	for i = 0, 11 do
		for _, s in { -1, 1 } do
			local z = -200 + i * 40 + (if s == 1 then 0 else 14)
			local boutique = s == -1 and i % 3 == 1
			T.maison(rue, ICI * CFrame.new(if s == 1 then 28 elseif boutique then -31 else -42, 0, z) * CFrame.Angles(0, -s * math.pi / 2, 0), if boutique then 10 + i % 9 else (i * 5 + (if s == 1 then 0 else 2)) % 8)
			local vert = rgb(84, 128, 56):Lerp(rgb(110, 146, 70), i % 4 * 0.2)
			A.arbre(rue, ICI * CFrame.new(if s == 1 then 15.5 else -28.5, 0, z + 20), 8 + i % 3, i * 7 + s + 3, vert)
			if s == -1 and i % 2 == 0 then -- d'un seul côté : jamais entre la caméra et le camion
				sol(0.35, 11, 0.35, s * 16.4 - 7, 5.5, z + 9, rgb(40, 42, 48), M.Metal)
				sol(1.4, 1.6, 1.4, s * 16.4 - 7, 11.6, z + 9, rgb(255, 232, 184), M.Neon)
			end
		end
	end
	return T.alleger(rue)
end

-- Le décor autour de la route
function T.decor(e, lieu)
	local theme = THEMES[lieu]
	if not theme then
		e.rue = rueDuVillage()
		e.rue.Parent = workspace
		return
	end
	local function poser(z, x, liste)
		for _, l in liste do
			muet(A.bloc(e.dossier, l[1], ICI * CFrame.new(x, 0, z - LONG / 2) * l[2], l[3], l[4], l[5]))
		end
	end
	for i = 0, LONG / PAS - 1 do
		for _, s in { -1, 1 } do
			local z, k = i * PAS + (if s == 1 then 0 else PAS / 2), i * 2 + (if s == 1 then 0 else 1)
			local large, haut = 18 + k % 3 * 2, theme.haut * (1 + k % 4 * 0.14)
			if not theme.rare or k % 4 == 0 then
				local maison = {
					{ Vector3.new(16, haut, large), CFrame.new(0, haut / 2, 0), theme.murs[k % #theme.murs + 1], M.Plaster },
					{ Vector3.new(0.3, 5.5, 3), CFrame.new(-s * 8.1, 2.8, -4), rgb(96, 64, 44), M.WoodPlanks },
					{ Vector3.new(0.3, 3.4, 5), CFrame.new(-s * 8.1, 4.6, 4), rgb(74, 112, 134), M.Glass },
				}
				if theme.plat then
					for y = 13, haut - 4, 8 do table.insert(maison, { Vector3.new(0.3, 3.6, large - 4), CFrame.new(-s * 8.1, y, 0), rgb(74, 112, 134), M.Glass }) end
				else
					for _, c in { -1, 1 } do -- les deux pentes du toit
						table.insert(maison, { Vector3.new(large + 2, 6, 9), CFrame.new(c * 4.5, haut + 3, 0) * CFrame.Angles(0, -c * math.pi / 2, 0), theme.toit or rgb(150, 82, 62), M.ClayRoofTiles, "WedgePart" })
					end
				end
				poser(z, s * 34, maison)
			end
			local h = 7 + k % 3
			poser(z + PAS / 2, s * 21, {
				{ Vector3.new(1, h, 1), CFrame.new(0, h / 2, 0), rgb(96, 70, 50), M.Wood },
				{ Vector3.new(7, 7, 7), CFrame.new(0, h + 1.5, 0), theme.feuille, M.LeafyGrass, "Ball" },
				{ Vector3.new(5, 5, 5), CFrame.new(1.5, h + 4, 1), theme.feuille:Lerp(BLANC, 0.14), M.LeafyGrass, "Ball" },
			})
		end
		if i % 2 == 0 then
			for k = 0, 1 do poser(i * PAS + k * 30, 0, { { Vector3.new(0.6, 0.06, 9), CFrame.new(-7, 0.06, 0), BLANC, M.SmoothPlastic } }) end
		end
	end
	for _, l in { { Vector3.new(2000, 1, 2000), -0.9, 0, theme.sol, theme.matiere or M.SmoothPlastic }, { Vector3.new(28, 0.4, 1200), -0.18, -7, rgb(62, 63, 68), M.Asphalt }, { Vector3.new(5, 0.6, 1200), -0.1, 9.5, rgb(190, 188, 184), M.Pavement }, { Vector3.new(5, 0.6, 1200), -0.1, -23.5, rgb(190, 188, 184), M.Pavement } } do
		muet(A.bloc(e.dossier, l[1], ICI * CFrame.new(l[3], l[2], 0), l[4], l[5]))
	end
end
function T.ranger(e)
	if e.rue then e.rue.Parent = nil end
end

-- Le véhicule avance de « fait » studs depuis son départ
function T.avancer(e, fait)
	e.ici = ICI * CFrame.new(0, 0, fait)
	for i, cf in e.places do e.cadres[i] = e.ici * cf end
	workspace:BulkMoveTo(e.defile, e.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Le camion du joueur, copié avec sa couleur et son logo
local function camion(e, modele)
	local place = modele and modele:GetAttribute("place")
	local copie = place and modele:Clone()
	if not copie then
		copie, place = A.vehicule(nil, "camion", BLANC, CFrame.identity, true), CFrame.identity
	end
	local r = Formes.camion.roue
	for _, p in copie:GetDescendants() do
		if p:IsA("ClickDetector") or p:IsA("ProximityPrompt") or p:IsA("Sound") then
			p:Destroy()
		elseif p:IsA("BasePart") then
			local cf = place:ToObjectSpace(p.CFrame)
			local x, y, z = cf.Position.X, cf.Position.Y, cf.Position.Z
			muet(p)
			p.CFrame = ICI * cf
			if z < -9.55 then
				local cote = if x > 0 then 1 else -1
				if math.abs(x) > 2.7 and y > 1.4 then -- une pièce des portes arrière
					local ouverte = CFrame.new(cote * 3.75, 0, -9.45) * CFrame.Angles(0, cote * math.rad(-18), 0)
					table.insert(e.portes, { p = p, cote = cote, cf = ouverte:ToObjectSpace(cf) })
				else
					p:Destroy() -- le tiroir est rentré
				end
			else
				local roue = false
				for _, axe in { r.av, r.ar } do
					if p:IsA("Part") and Vector3.new(0, y - r.d / 2, z - axe).Magnitude < r.d * 0.45 and math.abs(x) > r.x - 1.2 and p.Size.X < 1 then
						local centre = CFrame.new(0, r.d / 2, axe)
						table.insert(e.roues, { p = p, centre = centre, cf = centre:ToObjectSpace(cf) })
						roue = true
						break
					end
				end
				if not roue then
					table.insert(e.defile, p)
					table.insert(e.places, cf)
				end
			end
		end
	end
	copie.Name = "CamionTrajet"
	copie.Parent = e.dossier
end

-- Le camion du joueur tel qu'il est vraiment : portes ouvertes, tout le matériel dedans (pour l'histoire du début)
function T.copier(modele, place, parent)
	local origine = modele and modele:GetAttribute("place")
	if not origine then return A.vehicule(parent, "camion", BLANC, place, true) end
	local copie = modele:Clone()
	for _, p in copie:GetDescendants() do
		if p:IsA("ClickDetector") or p:IsA("ProximityPrompt") or p:IsA("Sound") or p:IsA("BillboardGui") then
			p:Destroy()
		elseif p:IsA("BasePart") then
			muet(p)
			p.CFrame = place * origine:ToObjectSpace(p.CFrame)
		end
	end
	copie.Name, copie.Parent = "CamionHistoire", parent
	return copie
end

-- r : camion (celui du joueur), portes (montrer les portes qui se ferment), lieu (nom de la destination), son
function T.jouer(r)
	T.arreter()
	local e = { r = r, t = if r.portes then 0 else PORTES, defile = {}, places = {}, cadres = {}, portes = {}, roues = {}, dossier = Instance.new("Folder") }
	e.dossier.Name = "Trajet"
	T.decor(e, r.lieu)
	camion(e, r.camion)
	e.dossier.Parent = workspace
	T.en = e
	T.image(0)
end
function T.arreter()
	local e = T.en
	if not e then return end
	T.en = nil
	T.ranger(e)
	e.dossier:Destroy()
end

-- À chaque image. Renvoie où mettre la caméra.
function T.image(dt)
	local e = T.en
	if not e then return nil end
	e.t += dt
	local t = e.t
	local ferme = math.clamp(t / (PORTES * 0.8), 0, 1)
	local route = math.max(0, t - PORTES)
	local fait = VITESSE * route * math.min(1, 0.45 + route * 0.6) -- il démarre puis accélère
	T.avancer(e, fait)
	local angle = -18 + 108 * ferme * ferme
	for _, o in e.portes do
		o.p.CFrame = e.ici * CFrame.new(o.cote * (3.75 - 0.52 * ferme), 0, -9.45 - 0.5 * ferme) * CFrame.Angles(0, o.cote * math.rad(angle), 0) * o.cf
	end
	if ferme >= 1 and not e.fermees then
		e.fermees = true
		if e.r.portes then e.r.son("portiere", 0.6) end
		e.r.son("demarrage", 0.5)
	end
	for _, o in e.roues do
		o.p.CFrame = e.ici * o.centre * CFrame.Angles(fait / (Formes.camion.roue.d / 2), 0, 0) * o.cf
	end
	if route <= 0 then -- derrière le camion : on voit les portes se fermer
		return ICI * CFrame.lookAt(Vector3.new(7.5 - t * 2, 6.6, -27 + t * 3), Vector3.new(0, 4.4, -8))
	end
	local a = 0.95 - 0.5 * math.min(1, route / 2.2) -- devant, sur le côté, en se rapprochant de la face
	local saut = math.sin(t * 17) * 0.05
	return e.ici * CFrame.lookAt(Vector3.new(math.sin(a) * 23, 5.2 + saut, math.cos(a) * 23), Vector3.new(0, 4 + saut, 1))
end

return T
