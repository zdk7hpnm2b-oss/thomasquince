--[[ LE TRAJET : une petite scène de 2 à 3 secondes. Les portes du camion se ferment, puis il roule vers le client.
     Tout est construit très haut dans le ciel, sur l'écran de ce joueur seulement : pendant ce temps, le vrai décor se charge. ]]
local A = require(script.Parent:WaitForChild("Atelier"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local T = { en = nil }
local rgb, M = Color3.fromRGB, Enum.Material
local ICI = CFrame.new(6000, 800, 6000)
T.ICI = ICI
local LONG, PAS, VITESSE, PORTES = 480, 30, 62, 0.8 -- longueur du décor qui tourne en boucle, écart entre deux maisons, allure, durée des portes
local BLANC = rgb(248, 246, 240)
local THEMES = {
	["Dubaï"] = { sol = rgb(226, 206, 166), feuille = rgb(86, 140, 70), murs = { BLANC, rgb(228, 206, 170) }, plat = true, haut = 20 },
	["Grande ville"] = { sol = rgb(150, 150, 152), feuille = rgb(82, 130, 66), murs = { rgb(150, 160, 172), rgb(176, 104, 84), rgb(206, 200, 190) }, plat = true, haut = 44 },
	["Campagne"] = { sol = rgb(116, 152, 72), feuille = rgb(74, 122, 54), murs = { rgb(222, 210, 184), rgb(164, 72, 58) }, haut = 11, rare = true },
	["Montagne"] = { sol = rgb(236, 242, 250), feuille = rgb(52, 96, 70), murs = { rgb(140, 98, 66), rgb(166, 122, 84) }, toit = rgb(240, 245, 252), haut = 12 },
}
local NORMAL = { sol = rgb(104, 146, 70), feuille = rgb(74, 122, 54), murs = { rgb(236, 226, 206), rgb(214, 196, 168), rgb(204, 208, 206) }, toit = rgb(168, 92, 66), haut = 13 }

local function muet(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
end

-- Les maisons et les arbres qui défilent
function T.decor(e, lieu)
	local theme = THEMES[lieu] or NORMAL
	local function poser(z, x, liste)
		for _, l in liste do
			local p = A.bloc(e.dossier, l[1], ICI, l[3], l[4], l[5])
			muet(p)
			table.insert(e.defile, p)
			table.insert(e.places, { z = z, cf = CFrame.new(x, 0, 0) * l[2] })
		end
	end
	for i = 0, LONG / PAS - 1 do
		for _, s in { -1, 1 } do
			local z, k = i * PAS + (if s == 1 then 0 else PAS / 2), i * 2 + (if s == 1 then 0 else 1)
			local large, haut = 18 + k % 3 * 2, theme.haut * (1 + k % 4 * 0.14)
			if not theme.rare or k % 4 == 0 then
				local maison = {
					{ Vector3.new(16, haut, large), CFrame.new(0, haut / 2, 0), theme.murs[k % #theme.murs + 1], M.SmoothPlastic },
					{ Vector3.new(0.3, 5.5, 3), CFrame.new(-s * 8.1, 2.8, -4), rgb(96, 64, 44), M.Wood },
					{ Vector3.new(0.3, 3.4, 5), CFrame.new(-s * 8.1, 4.6, 4), rgb(74, 112, 134), M.Glass },
				}
				if theme.plat then
					for y = 13, haut - 4, 8 do table.insert(maison, { Vector3.new(0.3, 3.6, large - 4), CFrame.new(-s * 8.1, y, 0), rgb(74, 112, 134), M.Glass }) end
				else
					for _, c in { -1, 1 } do -- les deux pentes du toit
						table.insert(maison, { Vector3.new(large + 2, 6, 9), CFrame.new(c * 4.5, haut + 3, 0) * CFrame.Angles(0, -c * math.pi / 2, 0), theme.toit or rgb(150, 82, 62), M.SmoothPlastic, "WedgePart" })
					end
				end
				poser(z, s * 34, maison)
			end
			local h = 7 + k % 3
			poser(z + PAS / 2, s * 21, {
				{ Vector3.new(1, h, 1), CFrame.new(0, h / 2, 0), rgb(96, 70, 50), M.Wood },
				{ Vector3.new(7, 7, 7), CFrame.new(0, h + 1.5, 0), theme.feuille, M.SmoothPlastic, "Ball" },
				{ Vector3.new(5, 5, 5), CFrame.new(1.5, h + 4, 1), theme.feuille:Lerp(BLANC, 0.14), M.SmoothPlastic, "Ball" },
			})
		end
		if i % 2 == 0 then
			for k = 0, 1 do poser(i * PAS + k * 30, 0, { { Vector3.new(0.6, 0.06, 9), CFrame.new(-7, 0.06, 0), BLANC, M.SmoothPlastic } }) end
		end
	end
	for _, l in { { Vector3.new(2000, 1, 2000), -0.9, 0, theme.sol }, { Vector3.new(28, 0.4, 1200), -0.18, -7, rgb(62, 63, 68) }, { Vector3.new(5, 0.6, 1200), -0.1, 9.5, rgb(190, 188, 184) }, { Vector3.new(5, 0.6, 1200), -0.1, -23.5, rgb(190, 188, 184) } } do
		muet(A.bloc(e.dossier, l[1], ICI * CFrame.new(l[3], l[2], 0), l[4], M.SmoothPlastic))
	end
end

-- Le décor défile de « fait » studs
function T.avancer(e, fait)
	for i, l in e.places do
		e.cadres[i] = ICI * CFrame.new(0, 0, (l.z - fait) % LONG - LONG / 2) * l.cf
	end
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
				for _, axe in { r.av, r.ar } do
					if p:IsA("Part") and Vector3.new(0, y - r.d / 2, z - axe).Magnitude < r.d * 0.45 and math.abs(x) > r.x - 1.2 and p.Size.X < 1 then
						local centre = CFrame.new(0, r.d / 2, axe)
						table.insert(e.roues, { p = p, centre = centre, cf = centre:ToObjectSpace(cf) })
					end
				end
			end
		end
	end
	copie.Name = "CamionTrajet"
	copie.Parent = e.dossier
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
	e.dossier:Destroy()
end

-- À chaque image. Renvoie où mettre la caméra.
function T.image(dt)
	local e = T.en
	if not e then return nil end
	e.t += dt
	local t = e.t
	local ferme = math.clamp(t / (PORTES * 0.8), 0, 1)
	if not e.fermees then
		local angle = -18 + 108 * ferme * ferme
		for _, o in e.portes do
			o.p.CFrame = ICI * CFrame.new(o.cote * (3.75 - 0.52 * ferme), 0, -9.45 - 0.5 * ferme) * CFrame.Angles(0, o.cote * math.rad(angle), 0) * o.cf
		end
		if ferme >= 1 then
			e.fermees = true
			if e.r.portes then e.r.son("portiere", 0.6) end
			e.r.son("demarrage", 0.5)
		end
	end
	local route = math.max(0, t - PORTES)
	local fait = VITESSE * route * math.min(1, 0.45 + route * 0.6) -- il démarre puis accélère
	T.avancer(e, fait)
	for _, o in e.roues do
		o.p.CFrame = ICI * o.centre * CFrame.Angles(fait / (Formes.camion.roue.d / 2), 0, 0) * o.cf
	end
	if route <= 0 then -- derrière le camion : on voit les portes se fermer
		return ICI * CFrame.lookAt(Vector3.new(7.5 - t * 2, 6.6, -27 + t * 3), Vector3.new(0, 4.4, -8))
	end
	local a = 0.95 - 0.5 * math.min(1, route / 2.2) -- devant, sur le côté, en se rapprochant de la face
	local saut = math.sin(t * 17) * 0.05
	return ICI * CFrame.lookAt(Vector3.new(math.sin(a) * 23, 5.2 + saut, math.cos(a) * 23), Vector3.new(0, 4 + saut, 1))
end

return T
