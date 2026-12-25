--[[ LE GARAGE QUI GRANDIT : ce que chaque niveau ajoute autour de l'atelier (Decor.luau).
     2) une voiture exposée  3) le pont élévateur  4) les néons et un étage vitré  5) le marbre et l'or
     6) deux étages, et la voiture en or qui tourne sur le toit.
     Repère a = milieu de l'atelier, au sol, ouvert vers +Z. ]]
local A = require(script.Parent:WaitForChild("Atelier"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local M = Enum.Material
local rgb = Color3.fromRGB
local NOIR, BLANC, ACIER, OR = rgb(26, 27, 31), Color3.new(1, 1, 1), rgb(150, 155, 164), rgb(226, 170, 48)
local COUCHE = CFrame.Angles(0, 0, math.pi / 2)
local G = {}

-- Murs, toit, sol et lumière de chaque niveau
G.STYLES = {
	{ mur = rgb(240, 238, 230), matMur = M.WoodPlanks, toit = rgb(66, 78, 88), matToit = M.Metal, metal = rgb(40, 138, 158), neon = rgb(64, 205, 255) },
	{ mur = rgb(236, 240, 244), matMur = M.Metal, toit = rgb(38, 62, 104), matToit = M.Metal, metal = rgb(36, 92, 176), neon = rgb(64, 205, 255) },
	{ mur = rgb(92, 98, 110), matMur = M.Concrete, toit = rgb(40, 44, 52), matToit = M.Metal, metal = rgb(200, 44, 38), neon = rgb(255, 84, 64) },
	{ mur = rgb(44, 47, 58), matMur = M.SmoothPlastic, toit = rgb(30, 32, 40), matToit = M.Metal, metal = rgb(70, 74, 88), neon = rgb(186, 84, 255) },
	{ mur = rgb(246, 243, 236), matMur = M.Marble, toit = rgb(244, 241, 234), matToit = M.Marble, metal = rgb(206, 160, 70), neon = rgb(255, 206, 104) },
	{ mur = rgb(38, 38, 46), matMur = M.Marble, toit = rgb(28, 28, 34), matToit = M.Marble, metal = rgb(226, 176, 62), neon = rgb(255, 196, 60) },
}
G.ETAGES = { 0, 0, 0, 1, 1, 2 }

-- Voitures exposées : style, couleur, x, y, z, angle, tourne
local HAUT = 14 -- le sol du premier étage
local EXPO = {
	{},
	{ { "compacte", rgb(30, 110, 220), 0, 0.5, 2.6, 0 } },
	{ { "sport", rgb(190, 6, 12), 0, 4.5, 2.6, 0 } },
	{ { "sport", rgb(190, 6, 12), 0, 4.5, 2.6, 0 }, { "supercar", rgb(24, 196, 200), -7.6, HAUT + 0.5, -1, 0.35 }, { "supercar", rgb(255, 122, 16), 7.6, HAUT + 0.5, -1, -0.35 } },
	{ { "supercar", rgb(150, 40, 220), 0, 4.5, 2.6, 0 }, { "berline", rgb(20, 22, 30), -10, HAUT + 0.5, -1, 0.3 }, { "supercar", rgb(190, 6, 12), 0, HAUT + 0.5, -1, 0 }, { "suv", rgb(240, 240, 244), 10, HAUT + 0.5, -1, -0.3 } },
	{ { "supercar", rgb(150, 40, 220), 0, 4.5, 2.6, 0 }, { "sport", rgb(20, 22, 30), -10, HAUT + 0.5, -1, 0.3 }, { "supercar", rgb(190, 6, 12), 0, HAUT + 0.5, -1, 0 }, { "supercar", rgb(24, 196, 200), 10, HAUT + 0.5, -1, -0.3 },
		{ "supercar", rgb(255, 122, 16), -7.6, HAUT + 10, -3, 0.35 }, { "berline", rgb(240, 240, 244), 7.6, HAUT + 10, -3, -0.35 }, { "supercar", rgb(240, 156, 8), 0, HAUT + 24.8, 2.6, 0, true } },
}

local function poseur(parent, repere)
	return function(x, y, z, dx, dy, dz, couleur, matiere, forme, angle)
		local cf = repere * CFrame.new(dx, dy, dz)
		return A.bloc(parent, Vector3.new(x, y, z), if angle then cf * angle else cf, couleur, matiere, forme)
	end
end

function G.construire(parent, a, niveau, photo)
	if niveau < 2 then return end
	local q, style = poseur(parent, a), G.STYLES[niveau]
	local neon, luxe = style.neon, niveau >= 5
	local function led(x, y, z, dx, dy, dz, couleur, angle)
		local p = q(x, y, z, dx, dy, dz, couleur or neon, M.Neon, nil, angle)
		p.CastShadow, p.CanCollide = false, false
		return p
	end

	-- Le cadre de lumière autour de l'entrée
	for _, x in { -16.2, 16.2 } do led(0.3, 13, 0.3, x, 6.6, 13.3) end
	if niveau >= 4 then
		for _, x in { -16.2, 16.2 } do led(0.25, 0.25, 26, x, 13, 0) end
		-- Plafond : six hexagones lumineux
		for i = 0, 5 do
			local centre = a * CFrame.new(-9 + i % 3 * 9, 11.5, -4 + i // 3 * 9.6)
			for k = 0, 5 do
				local p = A.bloc(parent, Vector3.new(2.6, 0.12, 0.2), centre * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 0, 2.2), if luxe or (i + i // 3) % 2 == 0 then neon else rgb(64, 205, 255), M.Neon)
				p.CastShadow, p.CanCollide = false, false
			end
		end
	end

	-- La place d'exposition au milieu, puis le pont élévateur
	q(8.6, 0.16, 18, 0, 0.36, 2.6, if luxe then rgb(30, 30, 36) else rgb(52, 56, 66), if luxe then M.Marble else M.DiamondPlate)
	for _, x in { -4.4, 4.4 } do led(0.14, 0.18, 18, x, 0.38, 2.6) end
	if niveau >= 3 then
		for _, s in { -1, 1 } do
			q(0.9, 9.6, 1.5, s * 5.2, 5.1, 2.6, style.metal, M.Metal).Name = "Pilier"
			q(1.5, 0.3, 2.6, s * 5.2, 0.5, 2.6, NOIR, M.Metal)
			q(0.5, 0.7, 1.7, s * 4.6, 4.2, 2.6, NOIR, M.Metal).CanCollide = false
			for _, z in { -1, 1 } do -- bras du pont (on passe dessous sans se cogner la tête)
				q(3, 0.3, 0.5, s * 3.4, 4.1, 2.6 + z * 2.2, NOIR, M.Metal, nil, CFrame.Angles(0, s * z * 0.8, 0)).CanCollide = false
				q(0.8, 0.45, 0.8, s * 2.4, 4.3, 2.6 + z * 3.3, ACIER, M.Metal).CanCollide = false
			end
		end
	end

	-- Les étages : une vitrine géante, avec les plus belles voitures
	for e = 0, G.ETAGES[niveau] - 1 do
		local y, recule = HAUT + e * 9.5, e * 4
		local prof = 23 - recule
		local z = -1.5 - recule / 2
		q(33, 0.5, prof + 3, 0, y + 0.1, z + 1.5, style.toit, style.matToit)
		q(31.4, 0.1, prof - 0.6, 0, y + 0.4, z, if luxe then rgb(246, 243, 236) else rgb(52, 56, 66), if luxe then M.Marble else M.SmoothPlastic).Reflectance = 0.12
		q(32, 9, 0.6, 0, y + 4.6, z - prof / 2, style.mur, style.matMur) -- mur du fond
		for _, x in { -15.9, 15.9 } do
			q(0.3, 8.6, prof, x, y + 4.7, z, rgb(150, 196, 214), M.Glass).Transparency = 0.7
			q(0.6, 9, 0.6, x, y + 4.6, z + prof / 2, style.metal, M.Metal)
		end
		q(31.4, 8.6, 0.2, 0, y + 4.7, z + prof / 2, rgb(170, 214, 230), M.Glass).Transparency = 0.82
		for _, x in { -5.3, 5.3 } do q(0.3, 9, 0.4, x, y + 4.6, z + prof / 2, style.metal, M.Metal) end
		q(34, 0.8, prof + 4, 0, y + 9.3, z + 1, style.toit, style.matToit)
		led(34.1, 0.22, 0.3, 0, y + 8.95, z + prof / 2 + 3)
		led(33.1, 0.18, 0.25, 0, y + 0.1, z + prof / 2 + 3)
		for _, x in { -10, 0, 10 } do -- lampes au plafond, spots au sol
			local lampe = led(6, 0.12, 0.5, x, y + 8.8, z + 1, rgb(255, 250, 236))
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range = rgb(255, 244, 224), 1.4, 18
			l.Parent = lampe
		end
	end
	if niveau == 6 then -- le toit : un plateau tournant, deux faisceaux et un garde-corps en verre
		local y = HAUT + 19.4
		A.bloc(parent, Vector3.new(0.6, 11, 11), a * CFrame.new(0, y + 4.5, 2.6) * COUCHE, NOIR, M.Metal, "Cylinder")
		A.bloc(parent, Vector3.new(4.4, 5, 5), a * CFrame.new(0, y + 2.2, 2.6) * COUCHE, OR, M.Metal, "Cylinder")
		local bague = A.bloc(parent, Vector3.new(0.2, 11.4, 11.4), a * CFrame.new(0, y + 4.7, 2.6) * COUCHE, neon, M.Neon, "Cylinder")
		bague.CastShadow = false
		A.bloc(parent, Vector3.new(0.4, 10.4, 10.4), a * CFrame.new(0, y + 5.05, 2.6) * COUCHE, rgb(246, 243, 236), M.Marble, "Cylinder")
		for _, x in { -14, 14 } do
			q(2, 1.6, 2, x, y + 0.9, -4, OR, M.Metal)
			if not photo then
				local f = q(90, 1.8, 1.8, 0, 0, 0, rgb(255, 232, 170), M.Neon, "Cylinder")
				f.CFrame = a * CFrame.new(x, y + 1.6, -4) * CFrame.Angles(-0.25, 0, if x < 0 then 0.3 else -0.3) * CFrame.new(0, 45, 0) * COUCHE
				f.Transparency, f.CastShadow, f.CanCollide, f.CanQuery = 0.86, false, false, false
			end
		end
		q(31, 1.8, 0.15, 0, y + 1.2, 7.6, rgb(178, 212, 224), M.Glass).Transparency = 0.6
	end

	-- Les voitures : posées par l'écran de chaque joueur, une à une et seulement de près (Vie.client)
	local expo = Instance.new("Folder")
	expo.Name = "Expo"
	for i, v in EXPO[niveau] do
		local place = a * CFrame.new(v[3], v[4], v[5]) * CFrame.Angles(0, v[6], 0)
		if v[4] >= HAUT and not v[7] then -- à l'étage : sur une estrade, sinon la dalle cache la voiture vue d'en bas
			local haut = math.min(3, 8.1 - Formes[v[1]].H) -- le plus haut possible sous les lampes
			place *= CFrame.new(0, haut, if v[4] < HAUT + 5 then 1.2 else 0)
			A.bloc(parent, Vector3.new(7, haut, 14), place * CFrame.new(0, -haut / 2, 0), NOIR, M.SmoothPlastic)
			local bord = A.bloc(parent, Vector3.new(7.2, 0.2, 14.2), place * CFrame.new(0, -0.3, 0), neon, M.Neon)
			bord.CastShadow, bord.CanCollide = false, false
		end
		if photo then
			if A.estPret(v[1]) then A.vehicule(parent, v[1], v[2], place, true, true) end
			continue
		end
		local repere = A.bloc(expo, Vector3.one, place, BLANC)
		repere.Name, repere.Transparency, repere.CanCollide, repere.CanQuery = "Voiture" .. i, 1, false, false
		repere:SetAttribute("style", v[1])
		repere:SetAttribute("couleur", v[2])
		repere:SetAttribute("place", place)
		if not v[7] then repere:SetAttribute("fixe", true) end
	end
	expo.Parent = parent
end

return G
