--[[ MATIÈRE : les vraies formes de la mousse et de la boue, calculées une seule fois au démarrage, puis copiées.
     - mousse : une nappe crémeuse et bosselée, dont le bord s'enfonce dans la carrosserie : les nappes se fondent entre elles.
     - boue   : une fine couche au contour irrégulier, qui s'efface sur les bords.
     - eclats : une giclée de petites projections de boue.
     Si Roblox refuse de les créer, le jeu garde ses anciennes formes rondes (voir Lavage.luau). ]]
local AssetService = game:GetService("AssetService")
local Mat = {}
local Figer = require(script.Parent:WaitForChild("Figer"))
local modeles = {}
local TOURS = 18
local TAU = math.pi * 2

-- Une galette irrégulière. haut(r, a) = relief, opaque(r) = opacité, bord(a) = contour.
local function galette(points, cote, anneaux, haut, opaque, bord, cy, cz, echelle, ventre)
	local depart = #points
	table.insert(points, { x = haut(0, 0), y = cy, z = cz, o = opaque(0) })
	for i = 1, anneaux do
		local r = i / anneaux
		for k = 0, TOURS - 1 do
			local a = k / TOURS * TAU
			local d = r * bord(a) * echelle
			table.insert(points, { x = haut(r, a), y = cy + math.cos(a) * d, z = cz + math.sin(a) * d, o = opaque(r) })
		end
	end
	if ventre then -- le dessous est rond lui aussi : sur une arête de la voiture, la nappe ne ressemble pas à une assiette
		anneaux += 1
		for k = 0, TOURS - 1 do
			local a = k / TOURS * TAU
			local d = 0.74 * bord(a) * echelle
			table.insert(points, { x = -0.42, y = cy + math.cos(a) * d, z = cz + math.sin(a) * d, o = 1 })
		end
	end
	table.insert(points, { x = -0.6, y = cy, z = cz, o = if ventre then 1 else 0 }) -- le dessous, caché dans la carrosserie
	local fond = #points
	for k = 0, TOURS - 1 do
		local s = (k + 1) % TOURS
		table.insert(cote, { depart + 1, depart + 2 + k, depart + 2 + s })
		for i = 1, anneaux - 1 do
			local a, b = depart + 2 + (i - 1) * TOURS, depart + 2 + i * TOURS
			table.insert(cote, { a + k, b + k, b + s })
			table.insert(cote, { a + k, b + s, a + s })
		end
		local b = depart + 2 + (anneaux - 1) * TOURS
		table.insert(cote, { b + s, b + k, fond })
	end
end

local function fabriquer(points, faces, epaisseur, adouci)
	-- Tout tient dans un cube de 1 : ensuite, Size donne directement la taille voulue
	for _, axe in { "x", "y", "z" } do
		local bas, haut = math.huge, -math.huge
		for _, p in points do bas, haut = math.min(bas, p[axe]), math.max(haut, p[axe]) end
		for _, p in points do p[axe] = (p[axe] - bas) / (haut - bas) - 0.5 end
	end
	-- Les lumières : on penche chaque normale vers l'extérieur, pour que deux nappes voisines aient l'air d'une seule
	local forme = Vector3.new(epaisseur, 1, 1)
	local sommes = table.create(#points, Vector3.zero)
	for _, f in faces do
		local a, b, c = points[f[1]], points[f[2]], points[f[3]]
		local pa = Vector3.new(a.x, a.y, a.z) * forme
		local n = (Vector3.new(b.x, b.y, b.z) * forme - pa):Cross(Vector3.new(c.x, c.y, c.z) * forme - pa)
		for _, i in f do sommes[i] += n end
	end
	local maille = Figer.creer(function() return AssetService:CreateEditableMesh() end)
	local sommets, normales, couleurs = {}, {}, {}
	for i, p in points do
		local n = if sommes[i].Magnitude > 1e-7 then sommes[i].Unit else Vector3.xAxis
		if p.o > 0 or n.X > 0 then n = n:Lerp(Vector3.xAxis, adouci).Unit end
		sommets[i] = maille:AddVertex(Vector3.new(p.x, p.y, p.z))
		normales[i] = maille:AddNormal((n * forme).Unit)
		local clair = 0.88 + 0.12 * math.clamp(p.x + 0.5, 0, 1)
		couleurs[i] = maille:AddColor(Color3.new(clair, clair, clair), p.o)
	end
	for _, f in faces do
		local id = maille:AddTriangle(sommets[f[1]], sommets[f[2]], sommets[f[3]])
		maille:SetFaceNormals(id, { normales[f[1]], normales[f[2]], normales[f[3]] })
		maille:SetFaceColors(id, { couleurs[f[1]], couleurs[f[2]], couleurs[f[3]] })
	end
	local part = AssetService:CreateMeshPartAsync(Figer.figer(maille), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Performance })
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return part
end

local function contour(hasard, force)
	local a, b, c, d = hasard:NextNumber(0, TAU), hasard:NextNumber(0, TAU), hasard:NextNumber(0, TAU), hasard:NextNumber(0, TAU)
	return function(t)
		return 1 + force * (math.sin(2 * t + a) * 0.45 + math.sin(3 * t + b) * 0.5 + math.sin(5 * t + c) * 0.35 + math.sin(7 * t + d) * 0.25)
	end
end

local RECETTES = {
	mousse = function(hasard)
		local bosses = {}
		for k = 1, 9 do
			local a, r = hasard:NextNumber(0, TAU), math.sqrt(hasard:NextNumber(0, 1)) * 0.72
			bosses[k] = { math.cos(a) * r, math.sin(a) * r, hasard:NextNumber(0.1, 0.24), hasard:NextNumber(0.014, 0.05) }
		end
		local points, faces = {}, {}
		galette(points, faces, 7, function(r, a)
			local y, z = math.cos(a) * r, math.sin(a) * r
			local h = 0.62 * (1 - r * r) ^ 0.75
			for _, b in bosses do h += b[3] * math.exp(-((y - b[1]) ^ 2 + (z - b[2]) ^ 2) / b[4]) * (1 - r * r) end
			return h - 0.12 * r
		end, function() return 1 end, contour(hasard, 0.1), 0, 0, 0.5, true)
		return fabriquer(points, faces, 0.3, 0.35)
	end,
	boue = function(hasard)
		local points, faces = {}, {}
		local a0, b0 = hasard:NextNumber(0, TAU), hasard:NextNumber(0, TAU)
		galette(points, faces, 5, function(r, a)
			return 0.3 * (1 - r ^ 4) + 0.1 * math.sin(a * 3 + a0) * math.sin(r * 5 + b0) * (1 - r)
		end, function(r) return math.clamp((1 - r) * 1.9, 0, 0.92) end, contour(hasard, 0.3), 0, 0, 0.5)
		return fabriquer(points, faces, 0.05, 0.6)
	end,
	eclats = function(hasard)
		local points, faces = {}, {}
		for _ = 1, 9 do
			local a, r = hasard:NextNumber(0, TAU), hasard:NextNumber(0.06, 0.46)
			galette(points, faces, 1, function(r2) return 0.3 * (1 - r2) end, function(r2) return 1 - r2 * 0.4 end,
				contour(hasard, 0.22), math.cos(a) * r, math.sin(a) * r, hasard:NextNumber(0.016, 0.055))
		end
		return fabriquer(points, faces, 0.08, 0.3)
	end,
}
local VARIANTES = { mousse = 4, boue = 4, eclats = 3 }

-- Une copie de la forme demandée (graine : pour ne pas voir deux fois la même côte à côte), ou nil si elle n'est pas prête
function Mat.copier(genre, graine)
	local liste = modeles[genre]
	return liste and liste[graine % #liste + 1]:Clone()
end

function Mat.preparer()
	local debut = os.clock()
	repeat task.wait(0.2) until not Figer.icones or os.clock() - debut > 10 -- les icônes d'abord
	for k = 1, 4 do -- une forme de chaque, puis les variantes : s'il manque de la place, il y a quand même l'essentiel
		for genre, recette in RECETTES do
			if k <= VARIANTES[genre] then
				local ok, erreur = pcall(function()
					local forme = recette(Random.new(k * 97 + #genre))
					modeles[genre] = modeles[genre] or {}
					table.insert(modeles[genre], forme)
				end)
				if not ok then -- réglage « Allow Mesh / Image APIs » éteint, ou téléphone trop petit
					if not (modeles.mousse and modeles.boue and modeles.eclats) then warn("Mousse et boue simples : " .. tostring(erreur)) end
					return
				end
			end
		end
	end
end

return Mat
