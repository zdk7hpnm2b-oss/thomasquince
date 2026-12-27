--!strict
--[[
	Depanneuse : fabrique le véhicule du joueur, en Parts simples.

	Pour la physique, une seule pièce compte : « Chassis » (bloc invisible et lourd), posée sur
	4 boules sans frottement. Des boules plutôt que des arêtes : elles passent les raccords de la
	route sans accrocher. Tout le reste est « Massless » : du décor collé dessus.
	La carrosserie est tenue par un Motor6D : chaque écran peut la pencher dans les virages
	sans toucher à la physique.
	L'avant de la dépanneuse est vers -Z.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attelage = require(Partage.Attelage)
local Economie = require(Partage.Economie)

local Depanneuse = {}

local ROUGE = Color3.fromRGB(206, 62, 44)
local CREME = Color3.fromRGB(238, 226, 200)
local SOMBRE = Color3.fromRGB(36, 38, 46)
local METAL = Color3.fromRGB(148, 152, 162)
local VERRE = Color3.fromRGB(150, 190, 205)
local ORANGE = Color3.fromRGB(255, 150, 40)

local RAYON_ROUE = 1.8
Depanneuse.HAUTEUR = Attelage.HAUTEUR_DEPANNEUSE -- hauteur du centre du châssis au-dessus du sol
Depanneuse.GROUPE = "Depanneuse"

local ROUES = {
	{ nom = "RoueAvG", x = -3.6, z = -7.2 },
	{ nom = "RoueAvD", x = 3.6, z = -7.2 },
	{ nom = "RoueArG", x = -3.6, z = 6.2 },
	{ nom = "RoueArD", x = 3.6, z = 6.2 },
}

type Style = { matiere: Enum.Material?, forme: Enum.PartType?, transparence: number?, peinture: boolean? }

local function piece(nom: string, taille: Vector3, cf: CFrame, couleur: Color3, style: Style?): Part
	local s: Style = style or {}
	local p = Instance.new("Part")
	p.Name = nom
	p.Shape = s.forme or Enum.PartType.Block
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = s.matiere or Enum.Material.SmoothPlastic
	p.Transparency = s.transparence or 0
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if s.peinture then
		p:SetAttribute("Peinture", true) -- (pour les couleurs et le VIP, plus tard)
	end
	return p
end

local function souder(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function siege(nom: string, conducteur: boolean, cf: CFrame): Seat
	local s = Instance.new("Seat")
	s.Name = nom
	s.Size = Vector3.new(2, 0.5, 2)
	s.CFrame = cf
	s.Color = SOMBRE
	s.Material = Enum.Material.Fabric
	s.Massless = true
	s.CanCollide = false
	s.CanQuery = false
	s.CanTouch = false -- on ne s'assoit JAMAIS en touchant : seulement par le serveur
	s.CastShadow = false
	s.TopSurface = Enum.SurfaceType.Smooth
	s:SetAttribute("Conducteur", conducteur)
	return s
end

-- La carrosserie, autour de « o » (le centre du châssis)
local function carrosserie(modele: Model, o: CFrame, caisse: BasePart)
	local function ajouter(nom: string, taille: Vector3, decalage: CFrame, couleur: Color3, style: Style?): Part
		local p = piece(nom, taille, o * decalage, couleur, style)
		p.Parent = modele
		souder(caisse, p)
		return p
	end
	local V, P = Vector3.new, CFrame.new
	local metal: Style = { matiere = Enum.Material.Metal }
	local neon: Style = { matiere = Enum.Material.Neon }
	local peint: Style = { peinture = true }

	-- capot et avant
	ajouter("Capot", V(7.4, 2.5, 4), P(0, 1.5, -8.6), ROUGE, peint).CastShadow = true
	ajouter("BandeCapot", V(1.6, 0.1, 4), P(0, 2.8, -8.6), CREME)
	ajouter("Calandre", V(4.6, 1.5, 0.3), P(0, 1.3, -10.65), SOMBRE, metal)
	for i = -1, 1 do
		ajouter("Barre", V(4.6, 0.16, 0.1), P(0, 1.3 + i * 0.45, -10.85), METAL, metal)
	end
	ajouter("ParechocAvant", V(8.2, 1, 1), P(0, -0.5, -10.9), METAL, metal)
	for _, x in { -3, 3 } do
		ajouter("Phare", V(1.1, 1.1, 0.3), P(x, 1.4, -10.7), Color3.fromRGB(255, 244, 214), neon)
		ajouter("FeuArriere", V(1, 0.6, 0.2), P(x, 0.5, 10.75), Color3.fromRGB(255, 50, 40), neon)
	end

	-- cabine (deux rangées : le conducteur et trois amis)
	ajouter("Cabine", V(8, 2.9, 8.4), P(0, 1.6, -2.4), ROUGE, peint).CastShadow = true
	ajouter("BandeCabine", V(8.1, 0.5, 8.45), P(0, 2.1, -2.4), CREME)
	ajouter("Toit", V(8, 0.5, 7.8), P(0, 6.2, -2.1), ROUGE, peint).CastShadow = true
	for _, x in { -3.8, 3.8 } do
		ajouter("Montant", V(0.35, 3.1, 0.35), P(x, 4.5, -5.7) * CFrame.Angles(0.2, 0, 0), ROUGE, peint)
		ajouter("Montant", V(0.35, 3, 0.35), P(x, 4.5, -2), ROUGE, peint)
		ajouter("Montant", V(0.35, 3, 0.35), P(x, 4.5, 1.6), ROUGE, peint)
		ajouter("VitreCote", V(0.12, 2.9, 7.2), P(x, 4.5, -2.1), VERRE, { matiere = Enum.Material.Glass, transparence = 0.65 })
		ajouter("Marchepied", V(0.9, 0.3, 6), P(x * 1.08, -0.3, -2), METAL, metal)
		ajouter("Retroviseur", V(0.9, 1.3, 0.3), P(x * 1.22, 4, -5.6), SOMBRE)
	end
	ajouter("Parebrise", V(7.3, 3.1, 0.12), P(0, 4.5, -5.75) * CFrame.Angles(0.2, 0, 0), VERRE, { matiere = Enum.Material.Glass, transparence = 0.7 })
	ajouter("VitreArriere", V(7.3, 2.8, 0.12), P(0, 4.5, 1.6), VERRE, { matiere = Enum.Material.Glass, transparence = 0.65 })
	ajouter("Volant", V(0.25, 1.7, 1.7), P(-1.8, 3.4, -5.2) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, -0.5), SOMBRE, { forme = Enum.PartType.Cylinder })

	-- rampe de gyrophares
	ajouter("Rampe", V(5, 0.3, 1.2), P(0, 6.6, -2.4), SOMBRE)
	for _, x in { -1.7, 1.7 } do
		local g = ajouter("Gyrophare", V(1.4, 0.8, 1), P(x, 7.1, -2.4), ORANGE, neon)
		g:SetAttribute("Cote", if x < 0 then 0 else 1)
	end

	-- plateau, coffres et bras de levage
	ajouter("Plateau", V(8, 0.7, 8.9), P(0, 0.9, 6.2), SOMBRE, metal).CastShadow = true
	ajouter("TolePlateau", V(7, 0.1, 8.4), P(0, 1.3, 6.2), METAL, { matiere = Enum.Material.DiamondPlate })
	for _, x in { -3.6, 3.6 } do
		ajouter("Coffre", V(0.9, 1.5, 5), P(x, 2, 4.4), ROUGE, peint)
		ajouter("LigneCoffre", V(0.95, 0.3, 5), P(x, 2.1, 4.4), CREME)
	end
	ajouter("Mat", V(1.2, 5, 1.2), P(0, 3.6, 3.6), METAL, metal)
	ajouter("Bras", V(0.9, 0.9, 7.6), P(0, 5.4, 6.9) * CFrame.Angles(-0.16, 0, 0), CREME, metal)
	ajouter("Verin", V(0.5, 0.5, 4.2), P(0, 3.6, 5.4) * CFrame.Angles(-0.85, 0, 0), METAL, metal)
	ajouter("Poulie", V(0.5, 1.3, 1.3), P(0, 5.9, 10.6), SOMBRE, { forme = Enum.PartType.Cylinder, matiere = Enum.Material.Metal })
	ajouter("Treuil", V(2.6, 1.3, 1.3), P(0, 1.9, 5.4), METAL, { forme = Enum.PartType.Cylinder, matiere = Enum.Material.Metal })
	ajouter("ParechocArriere", V(8.2, 0.8, 0.6), P(0, -0.4, 10.7), METAL, metal)

	-- le nom du garage sur les portes
	for _, x in { -1, 1 } do
		local porte = ajouter("Porte", V(0.06, 1.3, 5.6), P(x * 4.06, 1.1, -2), ROUGE, peint)
		local g = Instance.new("SurfaceGui")
		g.Face = if x > 0 then Enum.NormalId.Right else Enum.NormalId.Left
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 40
		g.MaxDistance = 90
		g.Parent = porte
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = CREME
		t.Text = "NIGHT TOW"
		t.Parent = g
	end
end

-- « sol » = l'endroit au sol, orienté. Le modèle est renvoyé sans parent.
function Depanneuse.construire(joueur: Player, sol: CFrame, portee: number, force: number): Model
	local modele = Instance.new("Model")
	modele.Name = "Depanneuse_" .. joueur.Name
	modele:SetAttribute("Proprietaire", joueur.UserId)
	-- Toujours présente chez son conducteur ; arrive d'un seul bloc chez les autres
	modele.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer

	local o = sol * CFrame.new(0, Depanneuse.HAUTEUR, 0)
	local chassis = piece("Chassis", Vector3.new(7, 1.6, 21), o, SOMBRE, { transparence = 1 })
	chassis.Massless = false
	chassis.CanCollide = true
	chassis.RootPriority = 100 -- c'est TOUJOURS lui le centre de l'ensemble, même avec 4 joueurs à bord
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.4, 0, 0, 100, 100)
	chassis.Parent = modele
	modele.PrimaryPart = chassis

	for _, r in ROUES do
		local appui = piece("Appui", Vector3.one * RAYON_ROUE * 2, o * CFrame.new(r.x * 0.75, RAYON_ROUE - Depanneuse.HAUTEUR, r.z), SOMBRE, { forme = Enum.PartType.Ball, transparence = 1 })
		appui.CanCollide = true
		appui.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100)
		appui.Parent = modele
		souder(chassis, appui)

		local decalage = CFrame.new(r.x, RAYON_ROUE - Depanneuse.HAUTEUR, r.z)
		local roue = piece(r.nom, Vector3.new(1.5, RAYON_ROUE * 2, RAYON_ROUE * 2), o * decalage, Color3.fromRGB(24, 24, 28), { forme = Enum.PartType.Cylinder })
		roue.Parent = modele
		local jante = piece("Jante", Vector3.new(1.6, 1.9, 1.9), roue.CFrame, METAL, { forme = Enum.PartType.Cylinder, matiere = Enum.Material.Metal })
		jante.Parent = modele
		souder(roue, jante)
		local croix = piece("Croix", Vector3.new(1.7, 0.4, 1.7), roue.CFrame, SOMBRE) -- on voit la roue tourner
		croix.Parent = modele
		souder(roue, croix)
		local axe = Instance.new("Motor6D")
		axe.Name = r.nom
		axe.Part0 = chassis
		axe.Part1 = roue
		axe.C0 = decalage
		axe.Parent = chassis
	end

	local caisse = piece("Caisse", Vector3.one, o, SOMBRE, { transparence = 1 })
	caisse.Parent = modele
	local suspension = Instance.new("Motor6D")
	suspension.Name = "Suspension"
	suspension.Part0 = chassis
	suspension.Part1 = caisse
	suspension.Parent = chassis
	carrosserie(modele, o, caisse)

	for i, place in { Vector3.new(-1.8, 1.5, -3.6), Vector3.new(1.8, 1.5, -3.6), Vector3.new(-1.8, 1.5, -0.2), Vector3.new(1.8, 1.5, -0.2) } do
		local s = siege(if i == 1 then "SiegeConducteur" else "SiegePassager" .. (i - 1), i == 1, o * CFrame.new(place))
		s.Parent = modele
		souder(caisse, s)
	end

	-- Un seul gros faisceau (moins cher que deux pour les téléphones)
	local devant = Instance.new("Attachment")
	devant.Name = "Phares"
	devant.CFrame = CFrame.new(0, 1.6, -11) * CFrame.Angles(math.rad(-4), 0, 0)
	devant.Parent = chassis
	local faisceau = Instance.new("SpotLight")
	faisceau.Face = Enum.NormalId.Front
	faisceau.Angle = 75
	faisceau.Range = portee
	faisceau.Brightness = force
	faisceau.Color = Color3.fromRGB(255, 240, 208)
	faisceau.Shadows = false
	faisceau.Parent = devant

	-- L'articulation de la voiture remorquée, et la poulie d'où sort le câble
	local crochet = Instance.new("Attachment")
	crochet.Name = "Crochet"
	crochet.CFrame = CFrame.new(0, Attelage.CROCHET_Y - Depanneuse.HAUTEUR, Attelage.CROCHET_Z)
	crochet.Parent = chassis
	local poulie = Instance.new("Attachment")
	poulie.Name = "Poulie"
	poulie.CFrame = CFrame.new(0, 5.4, 10.8)
	poulie.Parent = chassis

	-- Reste droite toute seule : libre de tourner à gauche et à droite, jamais de se renverser
	local niveau = Instance.new("Attachment")
	niveau.Name = "Niveau"
	niveau.CFrame = CFrame.Angles(0, 0, math.rad(90)) -- son axe principal pointe vers le haut
	niveau.Parent = chassis
	local droite = Instance.new("AlignOrientation")
	droite.Mode = Enum.OrientationAlignmentMode.OneAttachment
	droite.Attachment0 = niveau
	droite.AlignType = Enum.AlignType.PrimaryAxisParallel
	droite.PrimaryAxis = Vector3.yAxis
	droite.MaxTorque = 5e6
	droite.Responsiveness = 25
	droite.Parent = chassis

	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = Depanneuse.GROUPE
		end
	end
	CollectionService:AddTag(modele, "Depanneuse")
	return modele
end

function Depanneuse.reglerPhares(modele: Model, niveau: number)
	local phares = modele:FindFirstChild("Phares", true)
	local faisceau = phares and phares:FindFirstChildOfClass("SpotLight")
	if faisceau then
		local force, angle = Economie.phares(niveau)
		faisceau.Brightness = force
		faisceau.Angle = angle
	end
end

return Depanneuse
