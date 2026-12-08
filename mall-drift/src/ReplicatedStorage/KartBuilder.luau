--[[
	KartBuilder  (ModuleScript)
	À placer dans : ReplicatedStorage   — nom exact : KartBuilder

	Construit un kart à partir de sa personnalisation (type, couleurs, finition,
	bandes, autocollant, numéro). Utilisé :
	  • par le serveur, pour le vrai kart du joueur
	  • par le garage, pour l'aperçu sur le plateau tournant
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

local KartBuilder = {}

local NOIR = Color3.fromRGB(25, 25, 25)
local GRIS = Color3.fromRGB(120, 125, 135)
local OR = Color3.fromRGB(225, 175, 45)

---------------------------------------------------------------------
-- Vérifie une personnalisation : tout ce qui est inconnu ou pas encore
-- débloqué au niveau du joueur est remplacé par la valeur par défaut.
---------------------------------------------------------------------
-- possessions : { Couleurs = { [nom] = true }, Premium = { [nom] = true } } (ce que le joueur a acheté)
function KartBuilder.Nettoyer(perso: any, niveau: number, possessions: any?): { [string]: any }
	local achats = type(possessions) == "table" and possessions or {}
	local couleursAchetees = type(achats.Couleurs) == "table" and achats.Couleurs or {}
	local premiumAchetees = type(achats.Premium) == "table" and achats.Premium or {}
	local defaut = Config.PersoParDefaut
	local propre = table.clone(defaut)
	if type(perso) ~= "table" then
		return propre
	end

	local function couleurOk(nom)
		local c = type(nom) == "string" and Config.Couleur(nom)
		return c and c.Niveau <= niveau and ((c.Prix or 0) == 0 or couleursAchetees[c.Nom] == true)
	end

	local kartsAchetes = type(achats.Karts) == "table" and achats.Karts or {}
	local kart = Config.Karts[perso.Kart]
	-- (exclusif = acheté en Robux ; kart avec un Prix = acheté en pièces : sinon, retour au Basique)
	if kart and kart.Niveau <= niveau and (not kart.Exclusif or kartsAchetes[perso.Kart] == true)
		and ((kart.Prix or 0) == 0 or kartsAchetes[perso.Kart] == true) then
		propre.Kart = perso.Kart
	end
	for _, champ in ipairs({ "Carrosserie", "Jantes", "Siege", "Bandes" }) do
		if couleurOk(perso[champ]) then
			propre[champ] = perso[champ]
		end
	end
	local finition = type(perso.Finition) == "string" and Config.Finition(perso.Finition)
	if finition and finition.Niveau <= niveau then
		propre.Finition = perso.Finition
	end
	local neon = type(perso.Neon) == "string" and Config.Neon(perso.Neon)
	if neon and neon.Niveau <= niveau then
		propre.Neon = perso.Neon
	end
	local autocollant = type(perso.Autocollant) == "string" and Config.Autocollant(perso.Autocollant)
	if autocollant and autocollant.Niveau <= niveau then
		propre.Autocollant = perso.Autocollant
	end
	if type(perso.BandesActives) == "boolean" then
		propre.BandesActives = perso.BandesActives
	end
	-- Peinture premium (achetée en Robux) : elle remplace la couleur de la carrosserie
	if type(perso.Premium) == "string" and Config.PeinturePremium(perso.Premium) and premiumAchetees[perso.Premium] == true then
		propre.Premium = perso.Premium
	end
	-- Traînée (achetée en Robux, ou gagnée à la roue)
	local traineesAchetees = type(achats.Trainees) == "table" and achats.Trainees or {}
	if type(perso.Trainee) == "string" and Config.Trainee(perso.Trainee) and Config.TraineeDispo(perso.Trainee, niveau, traineesAchetees) then
		propre.Trainee = perso.Trainee
	end
	if type(perso.Numero) == "number" and perso.Numero == perso.Numero then
		propre.Numero = math.clamp(math.floor(perso.Numero), 0, 99)
	end
	return propre
end

---------------------------------------------------------------------
-- Applique les couleurs / finition / déco sur un kart déjà construit
---------------------------------------------------------------------
function KartBuilder.Peindre(modele: Model, perso: { [string]: any })
	local function couleur(nom: string): Color3
		local c = Config.Couleur(nom)
		return c and c.Couleur or Color3.new(1, 1, 1)
	end
	local finition = Config.Finition(perso.Finition) or Config.Finitions[1]
	local premium = type(perso.Premium) == "string" and Config.PeinturePremium(perso.Premium) or nil
	-- Arc-en-ciel animé : peinture premium « Arc-en-ciel » / « Licorne pastel », ou le kart exclusif Galaxie
	local kartGalaxie = perso.Kart == "Galaxie" and not perso.Police
	modele:SetAttribute("CarrosserieArcEnCiel", (premium ~= nil and premium.ArcEnCiel == true) or (kartGalaxie and premium == nil))
	modele:SetAttribute("ArcEnCielPastel", premium ~= nil and premium.Pastel == true)
	local neon = Config.Neon(perso.Neon) or Config.Neons[2]
	local sansNeon = neon.Nom == "Aucun"
	modele:SetAttribute("NeonArcEnCiel", neon.Nom == "Arc-en-ciel")

	for _, p in ipairs(modele:GetDescendants()) do
		if p:IsA("BasePart") and not p:GetAttribute("Cache") then
			local role = p:GetAttribute("Peinture")
			if role == "Carrosserie" then
				if premium then
					p.Color = premium.Couleur
					p.Material = premium.Materiau
					p.Reflectance = premium.Reflet
				else
					p.Color = couleur(perso.Carrosserie)
					p.Material = finition.Materiau
					p.Reflectance = finition.Reflet
				end
			elseif role == "Jantes" then
				p.Color = couleur(perso.Jantes)
			elseif role == "Siege" then
				p.Color = couleur(perso.Siege)
			elseif role == "Bandes" then
				p.Color = couleur(perso.Bandes)
				p.Transparency = perso.BandesActives and 0 or 1
			elseif role == "Neon" then
				p.Color = neon.Couleur
				p.Transparency = sansNeon and 1 or 0
			end
		elseif p:IsA("PointLight") and p.Name == "LumiereNeon" then
			p.Color = neon.Couleur
			p.Enabled = not sansNeon
		elseif p:IsA("TextLabel") and p.Name == "Deco" then
			if perso.Police then
				p.Text = "POLICE"
				p.TextColor3 = Color3.fromRGB(25, 60, 170)
			else
				local autocollant = Config.Autocollant(perso.Autocollant)
				local symbole = autocollant and autocollant.Texte or ""
				p.Text = (symbole ~= "" and (symbole .. " ") or "") .. tostring(perso.Numero)
			end
		end
	end
	modele:SetAttribute("KartType", perso.Kart)
end

---------------------------------------------------------------------
-- Construit le kart
--   perso  : la personnalisation (voir Config.PersoParDefaut)
--   cf     : position / orientation
--   apercu : true = kart de vitrine (fixe, sans physique ni effets)
---------------------------------------------------------------------
-- 🎅 TENUE DE NOËL : bonnet rouge à pompon blanc + écharpe, soudés à une tête
-- (la tête du joueur en jeu, ou la tête du mannequin dans le showroom)
function KartBuilder.HabillerNoel(tete: BasePart): Model
	local tenue = Instance.new("Model")
	tenue.Name = "TenueNoel"
	local h = tete.Size.Y
	local l = math.max(tete.Size.X, tete.Size.Z)
	local ROUGE = Color3.fromRGB(200, 25, 40)
	local BLANC = Color3.fromRGB(248, 248, 250)
	local function morceau(nom: string, taille: Vector3, decalage: CFrame, couleur: Color3, matiere: Enum.Material, forme: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.Shape = forme or Enum.PartType.Block
		p.CFrame = tete.CFrame * decalage
		p.Color = couleur
		p.Material = matiere
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = tete.Anchored
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = tenue
		if not tete.Anchored then
			local w = Instance.new("WeldConstraint")
			w.Part0 = tete
			w.Part1 = p
			w.Parent = p
		end
		return p
	end
	local CYL = Enum.PartType.Cylinder
	local debout = CFrame.Angles(0, 0, math.rad(90)) -- (un cylindre Roblox est couché : on le redresse)
	local haut = h / 2
	-- Bord de fourrure blanche, puis le bonnet en 3 étages qui penche vers l'arrière
	morceau("FourrureBonnet", Vector3.new(h * 0.22, l * 1.08, l * 1.08), CFrame.new(0, haut + h * 0.02, 0) * debout, BLANC, Enum.Material.Fabric, CYL)
	morceau("Bonnet1", Vector3.new(h * 0.3, l * 0.95, l * 0.95), CFrame.new(0, haut + h * 0.24, h * 0.03) * debout, ROUGE, Enum.Material.Fabric, CYL)
	morceau("Bonnet2", Vector3.new(h * 0.3, l * 0.68, l * 0.68), CFrame.new(0, haut + h * 0.48, h * 0.12) * CFrame.Angles(math.rad(14), 0, 0) * debout, ROUGE, Enum.Material.Fabric, CYL)
	morceau("Bonnet3", Vector3.new(h * 0.28, l * 0.42, l * 0.42), CFrame.new(0, haut + h * 0.68, h * 0.3) * CFrame.Angles(math.rad(32), 0, 0) * debout, ROUGE, Enum.Material.Fabric, CYL)
	morceau("Pompon", Vector3.new(l * 0.34, l * 0.34, l * 0.34), CFrame.new(0, haut + h * 0.8, h * 0.5), BLANC, Enum.Material.Fabric, Enum.PartType.Ball)
	-- L'écharpe : un anneau rayé sous le menton + un pan qui tombe devant
	for i = 0, 7 do
		local a = i * math.pi / 4
		local raye = if i % 2 == 0 then ROUGE else Color3.fromRGB(30, 140, 70)
		morceau("Echarpe", Vector3.new(l * 0.42, h * 0.26, l * 0.2), CFrame.new(math.sin(a) * l * 0.5, -haut - h * 0.08, math.cos(a) * l * 0.5) * CFrame.Angles(0, a, 0), raye, Enum.Material.Fabric)
	end
	morceau("PanEcharpe", Vector3.new(l * 0.3, h * 0.65, l * 0.12), CFrame.new(l * 0.22, -haut - h * 0.42, -l * 0.55) * CFrame.Angles(math.rad(-8), 0, math.rad(6)), ROUGE, Enum.Material.Fabric)
	tenue.Parent = tete
	return tenue
end

function KartBuilder.Construire(perso: { [string]: any }, cf: CFrame, apercu: boolean?): Model
	local typeKart = Config.Karts[perso.Kart] and perso.Kart or "Basique"
	local modele = Instance.new("Model")
	modele.Name = "Kart_" .. typeKart

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(4, 0.8, 6)
	chassis.CFrame = cf
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	-- Friction 0 : c'est le script de conduite qui gère la glisse
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100)
	chassis.Anchored = apercu == true
	chassis.Transparency = 1 -- bloc invisible pour la physique ; le look vient des pièces ci-dessous
	chassis.Parent = modele
	modele.PrimaryPart = chassis

	local function piece(nom: string, taille: Vector3, decalage: CFrame, couleur: Color3, peinture: string?, matiere: Enum.Material?, forme: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = nom
		p.Size = taille
		p.CFrame = chassis.CFrame * decalage
		p.Color = couleur
		p.Material = matiere or Enum.Material.SmoothPlastic
		p.Shape = forme or Enum.PartType.Block
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if peinture then
			p:SetAttribute("Peinture", peinture)
		end
		if apercu then
			p.Anchored = true
		else
			local w = Instance.new("WeldConstraint")
			w.Part0 = chassis
			w.Part1 = p
			w.Parent = p
		end
		p.Parent = modele
		return p
	end

	local CYL = Enum.PartType.Cylinder -- les cylindres Roblox sont couchés sur l'axe X : parfait pour des roues

	-- Une pièce arrondie (ellipsoïde) : capot bombé, nez du kart
	local function arrondi(nom: string, taille: Vector3, decalage: CFrame, couleur: Color3, peinture: string?, matiere: Enum.Material?): Part
		local p = piece(nom, taille, decalage, couleur, peinture, matiere)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end

	-------------------------------------------------------------------
	-- LE KART DE DRIFT, style « crazy cart » revisité : cadre ouvert en tubes
	-- (couleur carrosserie), roue motrice avant dans sa fourche avec garde-boue,
	-- colonne de direction au-dessus de la roue, petit volant rond, siège baquet,
	-- levier de drift, roulettes arrière pivotantes, néons sous le cadre.
	-------------------------------------------------------------------
	local NOIR_MAT = Color3.fromRGB(28, 28, 32)
	local CAOUTCHOUC = Color3.fromRGB(22, 22, 25)
	local ACIER = Color3.fromRGB(50, 50, 56)
	local ALU = Color3.fromRGB(175, 178, 185)
	local COQUE_SIEGE = Color3.fromRGB(30, 30, 34)
	local BLANC_PEINT = Color3.new(1, 1, 1) -- (repeint par Peindre selon le rôle)

	-- Un tube de a à b (positions par rapport au châssis)
	local function tube(nom: string, a: Vector3, b: Vector3, d: number, couleur: Color3, peinture: string?, matiere: Enum.Material?): Part
		local direction = b - a
		local haut = if math.abs(direction.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
		local cf = CFrame.lookAt((a + b) / 2, b, haut) * CFrame.Angles(0, math.rad(90), 0)
		return piece(nom, Vector3.new(direction.Magnitude + d * 0.6, d, d), cf, couleur, peinture, matiere, CYL)
	end
	-- Une rotule (boule) aux coudes du cadre
	local function rotule(position: Vector3, d: number)
		piece("Rotule", Vector3.new(d, d, d), CFrame.new(position), BLANC_PEINT, "Carrosserie", nil, Enum.PartType.Ball)
	end
	-- Une roue réaliste : bande de roulement, flancs arrondis, jante, moyeu, écrou
	local function roue(position: Vector3, d: number, l: number, rayons: boolean)
		local cf = CFrame.new(position)
		piece("Roue", Vector3.new(l * 0.72, d, d), cf, CAOUTCHOUC, nil, Enum.Material.Rubber, CYL)
		piece("Roue", Vector3.new(l, d * 0.9, d * 0.9), cf, CAOUTCHOUC, nil, Enum.Material.Rubber, CYL)
		piece("Jante", Vector3.new(l + 0.02, d * 0.56, d * 0.56), cf, BLANC_PEINT, "Jantes", nil, CYL)
		piece("Roue", Vector3.new(l + 0.04, d * 0.4, d * 0.4), cf, Color3.fromRGB(60, 60, 66), nil, Enum.Material.Metal, CYL)
		piece("Jante", Vector3.new(l + 0.07, d * 0.2, d * 0.2), cf, ALU, nil, Enum.Material.Metal, CYL)
		if rayons then
			for i = 0, 4 do
				local a = i * math.pi * 2 / 5
				piece("Jante", Vector3.new(l + 0.03, d * 0.07, d * 0.16), cf * CFrame.new(0, math.cos(a) * d * 0.18, math.sin(a) * d * 0.18) * CFrame.Angles(a, 0, 0), BLANC_PEINT, "Jantes", Enum.Material.Metal)
			end
		end
	end

	-- ── Le cadre tubulaire ──
	local T = 0.22
	local coudes: { Vector3 } = {}
	local function coude(p: Vector3)
		for _, q in ipairs(coudes) do
			if (q - p).Magnitude < 0.05 then
				return
			end
		end
		table.insert(coudes, p)
	end
	local NEZ = { Vector3.new(1.65, -0.15, -1.3), Vector3.new(1.6, -0.14, -2.0), Vector3.new(1.35, -0.12, -2.7), Vector3.new(0.95, -0.11, -3.2), Vector3.new(0.45, -0.1, -3.45), Vector3.new(0, -0.1, -3.5) }
	for _, k in ipairs({ -1, 1 }) do
		local function m(v: Vector3): Vector3
			return Vector3.new(v.X * k, v.Y, v.Z)
		end
		-- longeron, pare-chocs latéral, arceau derrière le siège
		tube("Cadre", m(Vector3.new(1.65, -0.15, -1.3)), m(Vector3.new(1.65, -0.15, 2.55)), T, BLANC_PEINT, "Carrosserie")
		tube("Cadre", m(Vector3.new(1.65, -0.15, -0.9)), m(Vector3.new(1.92, 0.32, -0.5)), T * 0.8, BLANC_PEINT, "Carrosserie")
		tube("Cadre", m(Vector3.new(1.92, 0.32, -0.5)), m(Vector3.new(1.92, 0.32, 1.6)), T * 0.8, BLANC_PEINT, "Carrosserie")
		tube("Cadre", m(Vector3.new(1.92, 0.32, 1.6)), m(Vector3.new(1.65, -0.15, 2.0)), T * 0.8, BLANC_PEINT, "Carrosserie")
		tube("Cadre", m(Vector3.new(1.65, -0.15, 2.55)), m(Vector3.new(1.15, 1.6, 2.78)), T, BLANC_PEINT, "Carrosserie")
		tube("Cadre", m(Vector3.new(1.15, 0.5, 1.55)), m(Vector3.new(1.15, 1.6, 2.78)), T * 0.75, BLANC_PEINT, "Carrosserie")
		for _, p in ipairs({ Vector3.new(1.65, -0.15, 2.55), Vector3.new(1.92, 0.32, -0.5), Vector3.new(1.92, 0.32, 1.6), Vector3.new(1.15, 1.6, 2.78) }) do
			coude(m(p))
		end
		-- le nez : les tubes s'arrondissent autour de la roue avant
		for i = 1, #NEZ - 1 do
			tube("Cadre", m(NEZ[i]), m(NEZ[i + 1]), T, BLANC_PEINT, "Carrosserie")
			coude(m(NEZ[i]))
		end
		-- jambe de force vers la tête de direction
		tube("Cadre", m(Vector3.new(1.35, -0.12, -2.7)), m(Vector3.new(0.3, 0.98, -2.45)), T * 0.8, BLANC_PEINT, "Carrosserie")
		-- LED bleue sur le pare-chocs
		piece("LedCote", Vector3.new(0.05, 0.12, 0.4), CFrame.new(k * 2.04, 0.32, -0.1), Color3.fromRGB(60, 140, 255), nil, Enum.Material.Neon)
	end
	coude(Vector3.new(0, -0.1, -3.5))
	tube("Cadre", Vector3.new(-1.65, -0.15, 2.55), Vector3.new(1.65, -0.15, 2.55), T, BLANC_PEINT, "Carrosserie")
	tube("Cadre", Vector3.new(-1.15, 1.6, 2.78), Vector3.new(1.15, 1.6, 2.78), T, BLANC_PEINT, "Carrosserie")
	tube("Cadre", Vector3.new(-1.65, -0.15, 0.1), Vector3.new(1.65, -0.15, 0.1), T * 0.7, BLANC_PEINT, "Carrosserie")
	tube("Cadre", Vector3.new(-1.6, -0.14, -1.9), Vector3.new(1.6, -0.14, -1.9), T * 0.75, BLANC_PEINT, "Carrosserie")
	for _, p in ipairs(coudes) do
		rotule(p, T * 1.05)
	end

	-- Plancher en tôle + tapis antidérapant + pédale d'accélérateur
	piece("Plancher", Vector3.new(3.05, 0.07, 3.7), CFrame.new(0, -0.17, 0.55), Color3.fromRGB(70, 72, 78), nil, Enum.Material.DiamondPlate)
	piece("Tapis", Vector3.new(1.9, 0.02, 1.25), CFrame.new(0, -0.125, -0.65), COQUE_SIEGE, nil, Enum.Material.Rubber)
	piece("SupportPedale", Vector3.new(0.55, 0.05, 0.3), CFrame.new(0.5, -0.11, -1.08), ACIER, nil, Enum.Material.Metal)
	piece("Pedale", Vector3.new(0.5, 0.07, 0.75), CFrame.new(0.5, 0.058, -1.44) * CFrame.Angles(math.rad(25), 0, 0), ALU, nil, Enum.Material.Metal)
	piece("Pedale", Vector3.new(0.44, 0.03, 0.6), CFrame.new(0.5, 0.1, -1.45) * CFrame.Angles(math.rad(25), 0, 0), CAOUTCHOUC, nil, Enum.Material.Rubber)

	-- ── Train avant : roue motrice + moteur-moyeu, fourche, garde-boue ──
	roue(Vector3.new(0, 0.08, -2.6), 1.3, 0.7, true)
	piece("Roue", Vector3.new(0.5, 0.75, 0.75), CFrame.new(0, 0.08, -2.6), Color3.fromRGB(40, 40, 46), nil, Enum.Material.Metal, CYL)
	piece("Jante", Vector3.new(0.74, 0.3, 0.3), CFrame.new(0, 0.08, -2.6), ALU, nil, Enum.Material.Metal, CYL)
	for _, k in ipairs({ -1, 1 }) do
		tube("Fourche", Vector3.new(k * 0.46, 0.08, -2.6), Vector3.new(k * 0.4, 0.98, -2.45), 0.13, ACIER, nil, Enum.Material.Metal)
		piece("Fourche", Vector3.new(0.06, 0.22, 0.22), CFrame.new(k * 0.53, 0.08, -2.6), ALU, nil, Enum.Material.Metal, CYL)
	end
	piece("TeteFourche", Vector3.new(0.95, 0.09, 0.24), CFrame.new(0, 0.98, -2.45) * CFrame.Angles(math.rad(-12), 0, 0), ACIER, nil, Enum.Material.Metal)
	piece("TeteFourche", Vector3.new(0.17, 0.17, 0.17), CFrame.new(0, 0.98, -2.45), ALU, nil, Enum.Material.Metal, Enum.PartType.Ball)
	-- garde-boue arrondi (couleur carrosserie) + bande de course
	local function arc(nom: string, rayon: number, largeur: number, epaisseur: number, peinture: string)
		local N = 12
		local a0, a1 = math.pi * 0.95, math.pi * 0.12
		local precedent: Vector3? = nil
		for i = 0, N do
			local th = a0 + (a1 - a0) * i / N
			local point = Vector3.new(0, 0.08 + rayon * math.sin(th), -2.6 - rayon * math.cos(th))
			if precedent then
				local cf = CFrame.lookAt((precedent + point) / 2, point, Vector3.yAxis)
				piece(nom, Vector3.new(largeur, epaisseur, (point - precedent).Magnitude + 0.02), cf, BLANC_PEINT, peinture)
			end
			precedent = point
		end
	end
	arc("GardeBoue", 0.78, 0.86, 0.07, "Carrosserie")
	arc("BandeGardeBoue", 0.81, 0.22, 0.04, "Bandes")

	-- ── Direction : colonne inclinée, écran digital, petit volant rond ──
	tube("Colonne", Vector3.new(0, 0.98, -2.45), Vector3.new(0, 1.74, -1.42), 0.15, ACIER, nil, Enum.Material.Metal)
	local ecran = piece("EcranVolant", Vector3.new(0.44, 0.24, 0.07), CFrame.new(0, 1.47, -1.83) * CFrame.Angles(math.rad(-42), 0, 0), Color3.fromRGB(12, 14, 18), nil, Enum.Material.Glass)
	piece("CadreEcran", Vector3.new(0.5, 0.3, 0.06), CFrame.new(0, 1.47, -1.845) * CFrame.Angles(math.rad(-42), 0, 0), COQUE_SIEGE, nil, Enum.Material.SmoothPlastic)
	local cfVolant = CFrame.new(0, 1.8, -1.3) * CFrame.Angles(math.rad(48), 0, 0)
	-- (pièce invisible « Volant » : c'est elle que suivent les mains du pilote)
	piece("Volant", Vector3.new(0.1, 1.0, 1.0), cfVolant * CFrame.Angles(0, 0, math.rad(90)), NOIR_MAT, nil, nil, CYL).Transparency = 1
	local RAYON_VOLANT = 0.5
	local SEGMENTS = 16
	for i = 0, SEGMENTS - 1 do
		local a0 = i * 2 * math.pi / SEGMENTS
		local a1 = (i + 1) * 2 * math.pi / SEGMENTS
		local p0 = cfVolant * Vector3.new(RAYON_VOLANT * math.cos(a0), 0, RAYON_VOLANT * math.sin(a0))
		local p1 = cfVolant * Vector3.new(RAYON_VOLANT * math.cos(a1), 0, RAYON_VOLANT * math.sin(a1))
		tube("CerceauVolant", p0, p1, 0.13, CAOUTCHOUC, nil, Enum.Material.Rubber)
	end
	for _, a in ipairs({ 0, math.pi, math.pi / 2 }) do
		tube("BrancheVolant", cfVolant.Position, cfVolant * Vector3.new(RAYON_VOLANT * math.cos(a), 0, RAYON_VOLANT * math.sin(a)), 0.09, Color3.fromRGB(40, 40, 46), nil, Enum.Material.Metal)
	end
	piece("MoyeuVolant", Vector3.new(0.1, 0.34, 0.34), cfVolant * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.rad(90)), BLANC_PEINT, "Carrosserie", nil, CYL)
	piece("LogoVolant", Vector3.new(0.11, 0.14, 0.14), cfVolant * CFrame.new(0, 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)), BLANC_PEINT, "Neon", Enum.Material.Neon, CYL)
	local tableau = Instance.new("SurfaceGui")
	tableau.Name = "Tableau"
	tableau.Face = Enum.NormalId.Back -- tourné vers le pilote
	tableau.LightInfluence = 0
	tableau.Brightness = 1.4
	tableau.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	tableau.PixelsPerStud = 260
	tableau.Parent = ecran
	local fondEcran = Instance.new("Frame")
	fondEcran.Size = UDim2.fromScale(1, 1)
	fondEcran.BackgroundColor3 = Color3.fromRGB(8, 10, 14)
	fondEcran.Parent = tableau
	local function ligne(nom: string, taille: UDim2, position: UDim2, couleur: Color3, texte: string, alignement: Enum.TextXAlignment?): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = nom
		l.Size = taille
		l.Position = position
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Code
		l.TextScaled = true
		l.TextColor3 = couleur
		l.TextXAlignment = alignement or Enum.TextXAlignment.Left
		l.Text = texte
		l.Parent = fondEcran
		return l
	end
	ligne("Marque", UDim2.new(0.6, 0, 0.13, 0), UDim2.new(0.05, 0, 0.05, 0), Color3.fromRGB(90, 200, 255), "GOLDEN MALL DRIFT")
	ligne("Piste", UDim2.new(0.32, 0, 0.13, 0), UDim2.new(0.63, 0, 0.05, 0), Color3.fromRGB(255, 200, 60), "SEC", Enum.TextXAlignment.Right)
	ligne("Vitesse", UDim2.new(0.45, 0, 0.46, 0), UDim2.new(0.05, 0, 0.22, 0), Color3.new(1, 1, 1), "000")
	ligne("Unite", UDim2.new(0.3, 0, 0.12, 0), UDim2.new(0.05, 0, 0.68, 0), Color3.fromRGB(150, 150, 160), "KM/H")
	ligne("Regime", UDim2.new(0.45, 0, 0.2, 0), UDim2.new(0.5, 0, 0.26, 0), Color3.fromRGB(230, 230, 235), "1500 TR/MIN", Enum.TextXAlignment.Right)
	ligne("Etat", UDim2.new(0.45, 0, 0.14, 0), UDim2.new(0.5, 0, 0.52, 0), Color3.fromRGB(120, 255, 140), "", Enum.TextXAlignment.Right)
	local barre = Instance.new("Frame")
	barre.Name = "BarreRegime"
	barre.Size = UDim2.new(0.9, 0, 0.08, 0)
	barre.Position = UDim2.new(0.05, 0, 0.86, 0)
	barre.BackgroundColor3 = Color3.fromRGB(35, 38, 45)
	barre.BorderSizePixel = 0
	barre.Parent = fondEcran
	local remplissage = Instance.new("Frame")
	remplissage.Name = "Remplissage"
	remplissage.Size = UDim2.fromScale(0, 1)
	remplissage.BackgroundColor3 = Color3.fromRGB(90, 200, 255)
	remplissage.BorderSizePixel = 0
	remplissage.Parent = barre

	-- ── Siège baquet (couleur du siège) : coque noire, dossier incliné, appuie-tête ──
	local DOS = CFrame.Angles(math.rad(18), 0, 0)
	piece("Batterie", Vector3.new(1.7, 0.32, 1.4), CFrame.new(0, 0.13, 1.2), COQUE_SIEGE, nil, Enum.Material.Metal)
	piece("Batterie", Vector3.new(0.3, 0.1, 0.3), CFrame.new(0.55, 0.33, 0.55), Color3.fromRGB(220, 30, 35), nil, Enum.Material.Metal)
	piece("CoqueSiege", Vector3.new(1.85, 0.18, 1.75), CFrame.new(0, 0.38, 1.22), COQUE_SIEGE)
	piece("Coussin", Vector3.new(1.55, 0.26, 0.42), CFrame.new(0, 0.62, 0.55) * CFrame.Angles(0.25, 0, 0), BLANC_PEINT, "Siege", Enum.Material.Fabric)
	piece("CoqueSiege", Vector3.new(1.85, 1.55, 0.2), CFrame.new(0, 1.15, 2.3) * DOS, COQUE_SIEGE)
	piece("Dossier", Vector3.new(1.45, 1.3, 0.22), CFrame.new(0, 1.12, 2.16) * DOS, BLANC_PEINT, "Siege", Enum.Material.Fabric)
	piece("CoqueSiege", Vector3.new(1.85, 0.24, 0.24), CFrame.new(0, 1.89, 2.55), COQUE_SIEGE, nil, nil, CYL)
	arrondi("AppuieTete", Vector3.new(1.0, 0.62, 0.34), CFrame.new(0, 2.1, 2.56) * DOS, BLANC_PEINT, "Siege", Enum.Material.Fabric)
	arrondi("CoqueSiege", Vector3.new(1.06, 0.68, 0.22), CFrame.new(0, 2.1, 2.66) * DOS, COQUE_SIEGE)
	piece("Bande", Vector3.new(0.12, 1.25, 0.04), CFrame.new(0, 1.12, 2.04) * DOS, BLANC_PEINT, "Bandes", Enum.Material.Fabric)
	for _, cote in ipairs({ -1, 1 }) do
		piece("RebordSiege", Vector3.new(0.24, 0.55, 1.6), CFrame.new(cote * 0.92, 0.68, 1.28), BLANC_PEINT, "Siege", Enum.Material.Fabric)
		piece("CoqueSiege", Vector3.new(0.26, 0.62, 1.62), CFrame.new(cote * 1.0, 0.62, 1.28), COQUE_SIEGE)
		piece("RebordSiege", Vector3.new(0.26, 1.25, 0.5), CFrame.new(cote * 0.86, 1.2, 2.12) * DOS, BLANC_PEINT, "Siege", Enum.Material.Fabric)
	end

	-- ── Levier de drift rouge : support, tige, poignée, pommeau ──
	piece("LevierDrift", Vector3.new(0.2, 0.3, 0.4), CFrame.new(1.32, 0.05, 1.3), ACIER, nil, Enum.Material.Metal)
	tube("LevierDrift", Vector3.new(1.35, 0.1, 1.3), Vector3.new(1.42, 1.2, 0.4), 0.14, Color3.fromRGB(220, 30, 35))
	piece("PoigneeLevier", Vector3.new(0.22, 0.6, 0.22), CFrame.new(1.43, 1.38, 0.27) * CFrame.Angles(math.rad(-40), 0, 0), CAOUTCHOUC, nil, Enum.Material.Rubber)
	piece("PoigneeLevier", Vector3.new(0.26, 0.26, 0.26), CFrame.new(1.44, 1.6, 0.08), Color3.fromRGB(220, 30, 35), nil, nil, Enum.PartType.Ball)

	-- ── Roulettes arrière pivotantes : platine, pivot, fourche, roue ──
	for _, cote in ipairs({ -1, 1 }) do
		local x = cote * 1.35
		piece("TeteFourche", Vector3.new(0.5, 0.14, 0.5), CFrame.new(x, 0.48, 2.78), ACIER, nil, Enum.Material.Metal)
		piece("TeteFourche", Vector3.new(0.3, 0.18, 0.18), CFrame.new(x, 0.34, 2.85) * CFrame.Angles(0, 0, math.rad(90)), ALU, nil, Enum.Material.Metal, CYL)
		for _, s in ipairs({ -1, 1 }) do
			piece("Fourche", Vector3.new(0.07, 0.62, 0.36), CFrame.new(x + s * 0.3, 0.08, 2.98) * CFrame.Angles(math.rad(-20), 0, 0), ACIER, nil, Enum.Material.Metal)
		end
		roue(Vector3.new(x, -0.12, 3.07), 0.9, 0.46, false)
	end

	-- Néons sous le cadre (underglow) + la lumière qu'ils projettent sur le sol
	for _, cote in ipairs({ -1, 1 }) do
		piece("Neon", Vector3.new(0.18, 0.1, 3.8), CFrame.new(cote * 1.65, -0.33, 0.6), BLANC_PEINT, "Neon", Enum.Material.Neon)
	end
	piece("Neon", Vector3.new(3, 0.1, 0.18), CFrame.new(0, -0.33, 2.55), BLANC_PEINT, "Neon", Enum.Material.Neon)
	piece("Neon", Vector3.new(2.8, 0.1, 0.18), CFrame.new(0, -0.33, -1.9), BLANC_PEINT, "Neon", Enum.Material.Neon)
	local attLumiere = Instance.new("Attachment")
	attLumiere.Name = "SousLeKart"
	attLumiere.Position = Vector3.new(0, -0.7, 0)
	attLumiere.Parent = chassis
	local lumiereNeon = Instance.new("PointLight")
	lumiereNeon.Name = "LumiereNeon"
	lumiereNeon.Range = 11
	lumiereNeon.Brightness = 4
	lumiereNeon.Shadows = false
	lumiereNeon.Parent = attLumiere

	-- Plaque numéro au dos du siège (comme une plaque de course) + autocollant et numéro sur les flancs du siège
	local plaque = piece("PlaqueNumero", Vector3.new(0.8, 0.5, 0.04), CFrame.new(0, 1.25, 2.44) * DOS, Color3.fromRGB(245, 245, 245))
	local sgPlaque = Instance.new("SurfaceGui")
	sgPlaque.Face = Enum.NormalId.Back -- (tournée vers l'arrière : lisible par ceux qui suivent)
	sgPlaque.LightInfluence = 0.5
	sgPlaque.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgPlaque.PixelsPerStud = 60
	sgPlaque.Parent = plaque
	local textePlaque = Instance.new("TextLabel")
	textePlaque.Name = "Deco"
	textePlaque.Size = UDim2.fromScale(1, 1)
	textePlaque.BackgroundTransparency = 1
	textePlaque.TextScaled = true
	textePlaque.Font = Enum.Font.GothamBlack
	textePlaque.TextColor3 = Color3.fromRGB(20, 20, 24)
	textePlaque.Parent = sgPlaque
	for _, cote in ipairs({ -1, 1 }) do
		local flanc = piece("Flanc", Vector3.new(0.05, 0.45, 1.4), CFrame.new(cote * 1.14, 0.62, 1.28), Color3.new(1, 1, 1), nil)
		flanc.Transparency = 1
		local sg = Instance.new("SurfaceGui")
		sg.Face = cote < 0 and Enum.NormalId.Left or Enum.NormalId.Right
		sg.LightInfluence = 0.5
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 60
		sg.Parent = flanc
		local deco = Instance.new("TextLabel")
		deco.Name = "Deco"
		deco.Size = UDim2.fromScale(1, 1)
		deco.BackgroundTransparency = 1
		deco.TextScaled = true
		deco.Font = Enum.Font.GothamBlack
		deco.TextColor3 = Color3.new(1, 1, 1)
		local contour = Instance.new("UIStroke")
		contour.Thickness = 2
		contour.Parent = deco
		deco.Parent = sg
	end

	-- Éléments propres à chaque modèle de kart
	if typeKart == "Chariot" then
		local panier = piece("Panier", Vector3.new(3.0, 1.6, 1.8), CFrame.new(0, 1.7, -2.75), GRIS, nil, Enum.Material.DiamondPlate)
		panier.Transparency = 0.35
		piece("Poignee", Vector3.new(2.8, 0.25, 0.25), CFrame.new(0, 2.6, -1.75), Color3.fromRGB(220, 40, 40))
	elseif typeKart == "Bolide" or typeKart == "ProDubai" then
		local dore = typeKart == "ProDubai"
		piece("Aileron", Vector3.new(4.2, 0.2, 1), CFrame.new(0, 2.5, 3), NOIR, (not dore) and "Carrosserie" or nil, dore and Enum.Material.Foil or nil).Color = dore and OR or NOIR
		piece("SupportAileron", Vector3.new(0.2, 1.4, 0.4), CFrame.new(-1.3, 1.8, 2.9), NOIR)
		piece("SupportAileron", Vector3.new(0.2, 1.4, 0.4), CFrame.new(1.3, 1.8, 2.9), NOIR)
		if dore then
			for _, cote in ipairs({ -1, 1 }) do
				piece("LiseretOr", Vector3.new(0.1, 0.15, 5.6), CFrame.new(cote * 2.05, 0.35, 0), OR, nil, Enum.Material.Foil)
			end
		end
	end

	-- ✨ KART EXCLUSIF « Licorne Galaxie » : ailes néon, corne dorée, grand aileron,
	-- étoile qui brille, paillettes et traînée arc-en-ciel
	if typeKart == "Galaxie" then
		for _, cote in ipairs({ -1, 1 }) do
			for i, decal in ipairs({ 0, 0.55, 1.1 }) do
				local aile = piece("AileGalaxie", Vector3.new(0.08, 0.35, 2.4 - decal), CFrame.new(cote * (1.95 + decal * 0.5), 0.55 + decal * 0.45, 0.6 + decal * 0.3) * CFrame.Angles(math.rad(-12), 0, math.rad(cote * -(35 + i * 8))), Color3.fromRGB(255, 140, 230), nil, Enum.Material.Neon)
				aile.Transparency = 0.15
				aile:SetAttribute("ArcEnCiel", true)
			end
		end
		local corne = arrondi("CorneLicorne", Vector3.new(0.32, 1.5, 0.32), CFrame.new(0, 1.0, -3.15) * CFrame.Angles(math.rad(-55), 0, 0), OR, nil, Enum.Material.Foil)
		corne.Reflectance = 0.4
		for _, cote in ipairs({ -1, 1 }) do
			piece("SupportAileron", Vector3.new(0.18, 1.6, 0.35), CFrame.new(cote * 1.2, 1.7, 3.05), Color3.fromRGB(250, 250, 255), nil, Enum.Material.SmoothPlastic)
		end
		local aileron = piece("AileronGalaxie", Vector3.new(4.4, 0.18, 1.1), CFrame.new(0, 2.55, 3.15) * CFrame.Angles(math.rad(8), 0, 0), Color3.fromRGB(150, 90, 255), nil, Enum.Material.Neon)
		aileron:SetAttribute("ArcEnCiel", true)
		local etoile = arrondi("EtoileGalaxie", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 2.95, 3.15), Color3.fromRGB(255, 240, 150), nil, Enum.Material.Neon)
		local lumiereEtoile = Instance.new("PointLight")
		lumiereEtoile.Color = Color3.fromRGB(255, 160, 240)
		lumiereEtoile.Range = 10
		lumiereEtoile.Brightness = 2
		lumiereEtoile.Parent = etoile
		local paillettes = Instance.new("ParticleEmitter")
		paillettes.Name = "PaillettesGalaxie"
		paillettes.LightEmission = 1
		paillettes.LightInfluence = 0
		paillettes.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 220)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 220, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 140)),
		})
		paillettes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		paillettes.Lifetime = NumberRange.new(0.6, 1.2)
		paillettes.Speed = NumberRange.new(1, 3)
		paillettes.SpreadAngle = Vector2.new(180, 180)
		paillettes.RotSpeed = NumberRange.new(-180, 180)
		paillettes.Rate = 25
		paillettes.Parent = etoile
		if not apercu then
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(-1.6, 0.4, 3.2)
			a0.Parent = chassis
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(1.6, 0.4, 3.2)
			a1.Parent = chassis
			local trainee = Instance.new("Trail")
			trainee.Name = "TraineeArcEnCiel"
			trainee.Attachment0 = a0
			trainee.Attachment1 = a1
			trainee.LightEmission = 0.8
			trainee.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 170, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
			})
			trainee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
			trainee.Lifetime = 0.7
			trainee.MinLength = 0.2
			trainee.FaceCamera = true
			trainee.Parent = chassis
		end
	end

	-- 🎄 KART DE NOËL « Traîneau » : patins dorés recourbés à la place des roues,
	-- flancs rouges bordés d'or, haut dossier, sac de cadeaux et clochettes
	if typeKart == "Traineau" then
		local ROUGE_NOEL = Color3.fromRGB(190, 20, 35)
		local VERT_NOEL = Color3.fromRGB(20, 120, 55)
		for _, p in ipairs(modele:GetChildren()) do
			if p:IsA("BasePart") and (p.Name == "Roue" or p.Name == "Jante" or p.Name == "Fourche" or p.Name == "TeteFourche"
				or p.Name == "GardeBoue" or p.Name == "BandeGardeBoue") then
				p.Transparency = 1 -- (un traîneau glisse sur ses patins)
				p:SetAttribute("Cache", true)
			end
		end
		for _, cote in ipairs({ -1, 1 }) do
			local x = cote * 1.75
			-- Le patin et sa pointe recourbée à l'avant
			piece("Patin", Vector3.new(0.22, 0.18, 6.6), CFrame.new(x, -0.62, 0.2), OR, nil, Enum.Material.Foil).Reflectance = 0.3
			piece("PatinPointe", Vector3.new(0.22, 0.18, 1.2), CFrame.new(x, -0.3, -3.35) * CFrame.Angles(math.rad(50), 0, 0), OR, nil, Enum.Material.Foil)
			piece("PatinBoucle", Vector3.new(0.22, 0.18, 0.9), CFrame.new(x, 0.25, -3.55) * CFrame.Angles(math.rad(110), 0, 0), OR, nil, Enum.Material.Foil)
			local bout = arrondi("PatinBoule", Vector3.new(0.42, 0.42, 0.42), CFrame.new(x, 0.55, -3.35), OR, nil, Enum.Material.Foil)
			bout.Reflectance = 0.3
			for _, z in ipairs({ -1.8, 0.4, 2.6 }) do
				piece("Montant", Vector3.new(0.16, 0.55, 0.16), CFrame.new(x, -0.3, z), OR, nil, Enum.Material.Foil)
			end
			-- Flanc rouge bordé d'or (forme de traîneau)
			piece("FlancTraineau", Vector3.new(0.25, 0.95, 5.2), CFrame.new(cote * 1.9, 0.55, 0.1), ROUGE_NOEL, nil, Enum.Material.SmoothPlastic)
			piece("FiletTraineau", Vector3.new(0.3, 0.14, 5.3), CFrame.new(cote * 1.9, 1.06, 0.1), OR, nil, Enum.Material.Foil)
			-- Clochette dorée à l'avant
			local cloche = arrondi("Clochette", Vector3.new(0.45, 0.45, 0.45), CFrame.new(cote * 1.95, 0.55, -2.6), Color3.fromRGB(255, 215, 80), nil, Enum.Material.Foil)
			cloche.Reflectance = 0.45
		end
		-- Haut dossier recourbé (rouge et or) derrière le pilote
		piece("DossierTraineau", Vector3.new(3.8, 1.9, 0.3), CFrame.new(0, 1.35, 2.75) * CFrame.Angles(math.rad(-12), 0, 0), ROUGE_NOEL, nil, Enum.Material.SmoothPlastic)
		piece("FiletDossier", Vector3.new(3.9, 0.16, 0.36), CFrame.new(0, 2.28, 2.95) * CFrame.Angles(math.rad(-12), 0, 0), OR, nil, Enum.Material.Foil)
		-- Le sac de cadeaux (avec deux paquets qui dépassent)
		arrondi("SacCadeaux", Vector3.new(2.2, 1.9, 1.7), CFrame.new(0, 1.55, 3.55), Color3.fromRGB(120, 75, 40), nil, Enum.Material.Fabric)
		piece("Cadeau", Vector3.new(0.8, 0.8, 0.8), CFrame.new(-0.45, 2.55, 3.45) * CFrame.Angles(0, math.rad(20), math.rad(10)), ROUGE_NOEL, nil, Enum.Material.SmoothPlastic)
		piece("RubanCadeau", Vector3.new(0.84, 0.84, 0.16), CFrame.new(-0.45, 2.55, 3.45) * CFrame.Angles(0, math.rad(20), math.rad(10)), OR, nil, Enum.Material.Foil)
		piece("Cadeau", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0.5, 2.45, 3.65) * CFrame.Angles(0, math.rad(-25), math.rad(-8)), VERT_NOEL, nil, Enum.Material.SmoothPlastic)
		piece("RubanCadeau", Vector3.new(0.16, 0.74, 0.74), CFrame.new(0.5, 2.45, 3.65) * CFrame.Angles(0, math.rad(-25), math.rad(-8)), Color3.fromRGB(240, 240, 245), nil, Enum.Material.SmoothPlastic)
		-- Petite lanterne dorée devant + de la poudre de neige qui brille sous les patins
		local lanterne = arrondi("Lanterne", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.9, -3.3), Color3.fromRGB(255, 220, 140), nil, Enum.Material.Neon)
		local lumiere = Instance.new("PointLight")
		lumiere.Color = Color3.fromRGB(255, 210, 140)
		lumiere.Range = 9
		lumiere.Brightness = 1.6
		lumiere.Parent = lanterne
		local poudre = Instance.new("ParticleEmitter")
		poudre.Name = "PoudreNeige"
		poudre.LightEmission = 0.6
		poudre.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
		poudre.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
		poudre.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		poudre.Lifetime = NumberRange.new(0.4, 0.9)
		poudre.Speed = NumberRange.new(0.5, 2)
		poudre.SpreadAngle = Vector2.new(120, 120)
		poudre.Rate = 18
		local attPoudre = Instance.new("Attachment")
		attPoudre.Position = Vector3.new(0, -0.6, 2.8)
		attPoudre.Parent = chassis
		poudre.Parent = attPoudre
	end

	-- 🌈 TRAÎNÉE achetée : un ruban de couleur derrière le kart + des particules
	local trainee = (not perso.Police) and Config.Trainee(perso.Trainee or "Aucune") or nil
	-- (aussi sur le kart du garage : en tournant sur le plateau, il dessine un cercle de couleur)
	if trainee and trainee.Couleurs then
		local t0 = Instance.new("Attachment")
		t0.Position = Vector3.new(0, 0.1, 3.1)
		t0.Parent = chassis
		local t1 = Instance.new("Attachment")
		t1.Position = Vector3.new(0, 1.3, 3.1)
		t1.Parent = chassis
		local ruban = Instance.new("Trail")
		ruban.Name = "TraineeAchetee"
		ruban.Attachment0 = t0
		ruban.Attachment1 = t1
		ruban.Color = trainee.Couleurs
		ruban.LightEmission = 1
		ruban.LightInfluence = 0
		ruban.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		ruban.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
		ruban.Lifetime = 0.9
		ruban.MinLength = 0.1
		ruban.FaceCamera = true
		ruban.Parent = chassis
		if trainee.Particules then
			local emetteur = Instance.new("ParticleEmitter")
			emetteur.Name = "ParticulesTrainee"
			emetteur.LightEmission = 1
			emetteur.LightInfluence = 0
			emetteur.Color = trainee.Couleurs
			emetteur.Lifetime = NumberRange.new(0.5, 1)
			emetteur.Speed = NumberRange.new(1, 4)
			emetteur.SpreadAngle = Vector2.new(60, 60)
			emetteur.Rate = 30
			emetteur.EmissionDirection = Enum.NormalId.Back
			emetteur.RotSpeed = NumberRange.new(-120, 120)
			if trainee.Particules == "Feu" then
				emetteur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
				emetteur.Acceleration = Vector3.new(0, 6, 0)
				emetteur.Rate = 60
			elseif trainee.Particules == "Flocons" then
				-- ❄️ des flocons qui flottent et retombent doucement
				emetteur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 0) })
				emetteur.Lifetime = NumberRange.new(1.2, 1.9)
				emetteur.Speed = NumberRange.new(1, 3)
				emetteur.Acceleration = Vector3.new(0, -2.5, 0)
				emetteur.RotSpeed = NumberRange.new(-60, 60)
				emetteur.Rate = 45
			elseif trainee.Particules == "Eclair" then
				emetteur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
				emetteur.Speed = NumberRange.new(6, 12)
				emetteur.Lifetime = NumberRange.new(0.15, 0.3)
				emetteur.Rate = 80
			else
				emetteur.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
			end
			local att = Instance.new("Attachment")
			att.Position = Vector3.new(0, 0.6, 3.2)
			att.Parent = chassis
			emetteur.Parent = att
		end
	end

	-- Kart de police (mode en ligne) : mât + gyrophare rouge et bleu
	if perso.Police then
		piece("MatGyrophare", Vector3.new(0.2, 1.8, 0.2), CFrame.new(0, 1.3, 2.7), Color3.fromRGB(40, 40, 45), nil, Enum.Material.Metal)
		piece("GyroPolice", Vector3.new(1.1, 0.35, 0.6), CFrame.new(-0.55, 2.25, 2.7), Color3.fromRGB(255, 40, 40), nil, Enum.Material.Neon)
		piece("GyroPolice", Vector3.new(1.1, 0.35, 0.6), CFrame.new(0.55, 2.25, 2.7), Color3.fromRGB(40, 90, 255), nil, Enum.Material.Neon)
		modele:SetAttribute("Police", true)
	end

	-- Le siège (on s'assoit dedans)
	local siege = Instance.new("Seat")
	siege.Name = "Siege"
	siege.Size = Vector3.new(1.55, 0.26, 1.55) -- (le coussin du baquet)
	siege.CFrame = chassis.CFrame * CFrame.new(0, 0.55, 1.2)
	siege.Material = Enum.Material.Fabric
	siege.CanCollide = false
	siege.Massless = true
	-- (pas d'assise « en touchant » : sinon, sur la grille de départ, on tombait dans le kart
	--  d'un AUTRE joueur et la caméra le suivait. On s'assoit seulement par le serveur : Seat:Sit)
	siege.CanTouch = false
	siege.TopSurface = Enum.SurfaceType.Smooth
	siege:SetAttribute("Peinture", "Siege")
	if apercu then
		siege.Anchored = true
		siege.Disabled = true
	else
		local ws = Instance.new("WeldConstraint")
		ws.Part0 = chassis
		ws.Part1 = siege
		ws.Parent = siege
	end
	siege.Parent = modele

	if not apercu then
		-- Garde le kart à plat (il tourne sur lui-même mais ne se retourne pas)
		local attRedresse = Instance.new("Attachment")
		attRedresse.Name = "Redresse"
		attRedresse.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- axe principal vers le haut
		attRedresse.Parent = chassis
		local align = Instance.new("AlignOrientation")
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.Attachment0 = attRedresse
		align.AlignType = Enum.AlignType.PrimaryAxisParallel
		align.PrimaryAxis = Vector3.yAxis
		align.MaxTorque = 1e6
		align.Responsiveness = 30
		align.Parent = chassis

		-- Effets : traces de pneus, fumée de gomme, gerbes d'eau
		for _, cote in ipairs({ -1.9, 1.9 }) do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(cote - 0.3, -0.38, 2.6)
			a0.Parent = chassis
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(cote + 0.3, -0.38, 2.6)
			a1.Parent = chassis
			local trace = Instance.new("Trail")
			trace.Name = "TracePneu"
			trace.Attachment0 = a0
			trace.Attachment1 = a1
			trace.Color = ColorSequence.new(Color3.fromRGB(30, 30, 30))
			trace.Transparency = NumberSequence.new(0.45, 1)
			trace.Lifetime = 4
			trace.LightInfluence = 1
			trace.Enabled = false
			trace.Parent = chassis

			local attEffet = Instance.new("Attachment")
			attEffet.Name = "EffetRoue"
			attEffet.Position = Vector3.new(cote, -0.3, 2.6)
			attEffet.Parent = chassis

			local fumee = Instance.new("ParticleEmitter")
			fumee.Name = "Fumee"
			fumee.Color = ColorSequence.new(Color3.fromRGB(215, 215, 215))
			fumee.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3) })
			fumee.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
			fumee.Lifetime = NumberRange.new(0.6, 1.1)
			fumee.Speed = NumberRange.new(1, 3)
			fumee.SpreadAngle = Vector2.new(40, 40)
			fumee.Rate = 35
			fumee.Enabled = false
			fumee.Parent = attEffet

			local eau = Instance.new("ParticleEmitter")
			eau.Name = "Eclaboussures"
			eau.Color = ColorSequence.new(Color3.fromRGB(190, 225, 255))
			eau.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
			eau.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			eau.Lifetime = NumberRange.new(0.3, 0.6)
			eau.Speed = NumberRange.new(8, 14)
			eau.SpreadAngle = Vector2.new(50, 50)
			eau.Acceleration = Vector3.new(0, -60, 0)
			eau.EmissionDirection = Enum.NormalId.Top
			eau.Rate = 80
			eau.Enabled = false
			eau.Parent = attEffet

			-- Étincelles du drift (la couleur change avec le niveau : bleu, orange, violet)
			local etincelles = Instance.new("ParticleEmitter")
			etincelles.Name = "Etincelles"
			etincelles.LightEmission = 1
			etincelles.LightInfluence = 0
			etincelles.Color = ColorSequence.new(Color3.fromRGB(90, 170, 255))
			etincelles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
			etincelles.Lifetime = NumberRange.new(0.15, 0.35)
			etincelles.Speed = NumberRange.new(10, 20)
			etincelles.SpreadAngle = Vector2.new(35, 35)
			etincelles.Acceleration = Vector3.new(0, -40, 0)
			etincelles.EmissionDirection = Enum.NormalId.Back
			etincelles.Drag = 3
			etincelles.Rate = 90
			etincelles.Enabled = false
			etincelles.Parent = attEffet
		end

		-- Flamme et lumière du BOOST (derrière le kart)
		local attBoost = Instance.new("Attachment")
		attBoost.Name = "Echappement"
		attBoost.Position = Vector3.new(0, 0.3, 3.3)
		attBoost.Parent = chassis
		local flamme = Instance.new("ParticleEmitter")
		flamme.Name = "FlammeBoost"
		flamme.LightEmission = 1
		flamme.LightInfluence = 0
		flamme.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(140, 220, 255)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 160, 40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 60, 20)),
		})
		flamme.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) })
		flamme.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		flamme.Lifetime = NumberRange.new(0.12, 0.25)
		flamme.Speed = NumberRange.new(14, 20)
		flamme.SpreadAngle = Vector2.new(8, 8)
		flamme.EmissionDirection = Enum.NormalId.Back
		flamme.Rate = 140
		flamme.Enabled = false
		flamme.Parent = attBoost
		local lumiereBoost = Instance.new("PointLight")
		lumiereBoost.Name = "LumiereBoost"
		lumiereBoost.Color = Color3.fromRGB(255, 150, 50)
		lumiereBoost.Range = 14
		lumiereBoost.Brightness = 3
		lumiereBoost.Enabled = false
		lumiereBoost.Parent = attBoost

		-- Phares : éclairent la piste devant le kart (surtout la nuit)
		local attPhares = Instance.new("Attachment")
		attPhares.Name = "Phares"
		attPhares.Position = Vector3.new(0, 0.4, -3.4)
		attPhares.Parent = chassis
		local phare = Instance.new("SpotLight")
		phare.Name = "Phare"
		phare.Face = Enum.NormalId.Front
		phare.Angle = 55
		phare.Range = 40
		phare.Brightness = 2
		phare.Color = Color3.fromRGB(235, 245, 255)
		phare.Parent = attPhares
	end

	KartBuilder.Peindre(modele, perso)
	modele:SetAttribute("KartType", typeKart)
	return modele
end

return KartBuilder
