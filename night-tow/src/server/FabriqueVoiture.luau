--!strict
--[[
	FabriqueVoiture : les 5 voitures, en Parts simples. Aucune marque, aucun modèle réel.
	Même principe que la dépanneuse : un châssis invisible sur 4 boules, le reste est du décor.
	Tant qu'elle est abandonnée, seul le châssis est ancré : elle ne coûte aucun calcul.
	L'avant est vers -Z.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attelage = require(Partage.Attelage)
local Config = require(Partage.Config)

local FabriqueVoiture = {}

FabriqueVoiture.COULEURS = {
	Color3.fromRGB(78, 128, 176), Color3.fromRGB(176, 74, 66), Color3.fromRGB(196, 190, 172),
	Color3.fromRGB(86, 138, 100), Color3.fromRGB(206, 164, 72), Color3.fromRGB(122, 92, 152), Color3.fromRGB(112, 118, 128),
}
local SOMBRE, METAL = Color3.fromRGB(34, 36, 42), Color3.fromRGB(150, 154, 162)
local VERRE, ORANGE = Color3.fromRGB(56, 74, 92), Color3.fromRGB(255, 150, 40)
local ROUE = 1.5

function FabriqueVoiture.construire(genre: string): Model
	local f = (Config.Voitures :: any)[genre]
	local largeur: number, longueur: number, bas: number = f.Largeur, f.Longueur, f.Bas
	local H = Attelage.HAUTEUR_VOITURE
	local modele = Instance.new("Model")
	modele.Name = "Voiture_" .. genre
	modele.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	modele:SetAttribute("Genre", genre)
	modele:SetAttribute("Longueur", longueur)

	local function piece(nom: string, taille: Vector3, y: number, z: number, couleur: Color3, x: number?, matiere: Enum.Material?, forme: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Name = nom
		p.Shape = forme or Enum.PartType.Block
		p.Size = taille
		p.CFrame = CFrame.new(x or 0, y, z)
		p.Color = couleur
		p.Material = matiere or Enum.Material.SmoothPlastic
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = modele
		return p
	end
	local function lier(a: BasePart, b: BasePart, nom: string?)
		if nom then
			local m = Instance.new("Motor6D")
			m.Name = nom
			m.Part0 = a
			m.Part1 = b
			m.C0 = a.CFrame:ToObjectSpace(b.CFrame)
			m.Parent = a
		else
			local w = Instance.new("WeldConstraint")
			w.Part0 = a
			w.Part1 = b
			w.Parent = b
		end
	end

	local chassis = piece("Chassis", Vector3.new(largeur, 2.2, longueur), H, 0, SOMBRE)
	chassis.Transparency = 1
	chassis.Massless = false
	chassis.CanCollide = true
	chassis.CanQuery = true
	chassis.Anchored = true
	chassis.RootPriority = 50
	-- « allégée » : elle suit la dépanneuse sans la secouer
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.25, 0, 0, 100, 100)
	modele.PrimaryPart = chassis

	-- La carrosserie est tenue par un Motor6D : le nez se lève quand la voiture est accrochée
	local caisse = piece("Caisse", Vector3.one, H, longueur / 2 - 2.5, SOMBRE)
	caisse.Transparency = 1
	lier(chassis, caisse, "Suspension")
	local function carrosserie(nom: string, taille: Vector3, y: number, z: number, couleur: Color3, x: number?, matiere: Enum.Material?, forme: Enum.PartType?): Part
		local p = piece(nom, taille, y, z, couleur, x, matiere, forme)
		lier(caisse, p)
		return p
	end
	local function peinture(taille: Vector3, y: number, z: number, x: number?): Part
		local p = carrosserie("Peinture", taille, y, z, FabriqueVoiture.COULEURS[1], x)
		p:SetAttribute("Peinture", true)
		return p
	end

	local dessous = 1.1
	local haut = dessous + bas
	local verreY, verreH = haut + f.Cabine / 2, f.Cabine
	peinture(Vector3.new(largeur, bas, longueur), dessous + bas / 2, 0).CastShadow = true
	carrosserie("Vitres", Vector3.new(largeur - 0.7, verreH, f.CabineLongueur), verreY, f.CabineZ, VERRE, 0, Enum.Material.Glass)
	peinture(Vector3.new(largeur - 0.5, 0.4, f.CabineLongueur - 0.6), haut + verreH + 0.1, f.CabineZ).CastShadow = true
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			peinture(Vector3.new(0.35, verreH, 0.45), verreY, f.CabineZ + z * (f.CabineLongueur / 2 - 0.2), x * (largeur / 2 - 0.4))
		end
		peinture(Vector3.new(0.35, verreH, 0.4), verreY, f.CabineZ, x * (largeur / 2 - 0.4))
		carrosserie("Phare", Vector3.new(1.2, 0.6, 0.2), dessous + bas * 0.6, -longueur / 2 - 0.05, Color3.fromRGB(226, 226, 206), x * (largeur / 2 - 0.95))
		carrosserie("FeuArriere", Vector3.new(1.1, 0.5, 0.2), dessous + bas * 0.6, longueur / 2 + 0.05, Color3.fromRGB(150, 34, 30), x * (largeur / 2 - 0.85))
		for _, z in { -1, 1 } do -- les feux de détresse
			local c = carrosserie("Clignotant", Vector3.new(0.6, 0.6, 0.35), dessous + bas * 0.6, z * (longueur / 2 - 0.05), ORANGE, x * (largeur / 2 - 0.1), Enum.Material.Neon)
			c:SetAttribute("Clignote", true)
		end
	end
	carrosserie("Calandre", Vector3.new(largeur - 3.2, 0.7, 0.2), dessous + bas * 0.55, -longueur / 2 - 0.05, SOMBRE)
	carrosserie("ParechocAvant", Vector3.new(largeur + 0.2, 0.6, 0.6), dessous + 0.3, -longueur / 2 - 0.15, METAL, 0, Enum.Material.Metal)
	carrosserie("ParechocArriere", Vector3.new(largeur + 0.2, 0.6, 0.6), dessous + 0.3, longueur / 2 + 0.15, METAL, 0, Enum.Material.Metal)

	-- Ce qui rend chaque voiture reconnaissable de loin
	if genre == "Pickup" then
		carrosserie("Benne", Vector3.new(largeur - 1.2, 0.2, 6.2), haut + 0.02, longueur / 2 - 3.8, SOMBRE)
		for _, x in { -1, 1 } do
			peinture(Vector3.new(0.5, 1, 6.6), haut + 0.5, longueur / 2 - 3.6, x * (largeur / 2 - 0.25))
		end
		peinture(Vector3.new(largeur, 1, 0.5), haut + 0.5, longueur / 2 - 0.25)
	elseif genre == "Van" then
		for _, x in { -1, 1 } do -- côtés pleins derrière la porte
			peinture(Vector3.new(0.2, verreH, 8), verreY, f.CabineZ + 2.2, x * (largeur / 2 - 0.3))
		end
		carrosserie("Galerie", Vector3.new(largeur - 2, 0.25, 7), haut + verreH + 0.5, f.CabineZ + 1, METAL, 0, Enum.Material.Metal)
	elseif genre == "Sportive" then
		peinture(Vector3.new(largeur, 0.25, 1.4), haut + 1.4, longueur / 2 - 0.8)
		for _, x in { -2, 2 } do
			carrosserie("PiedAileron", Vector3.new(0.3, 1.3, 0.8), haut + 0.65, longueur / 2 - 0.8, SOMBRE, x)
		end
		carrosserie("Bande", Vector3.new(1.4, 0.06, 5.4), haut + 0.04, -longueur / 2 + 2.8, Color3.fromRGB(240, 240, 236))
	elseif genre == "Limousine" then
		for i = -1, 1 do
			carrosserie("Montant", Vector3.new(largeur - 0.6, verreH, 0.35), verreY, f.CabineZ + i * 3.8, SOMBRE)
		end
		carrosserie("Baguette", Vector3.new(largeur + 0.1, 0.2, longueur - 1), dessous + bas * 0.75, 0, METAL, 0, Enum.Material.Metal)
	else
		peinture(Vector3.new(largeur - 1, 0.3, 3), haut + 0.1, -longueur / 2 + 1.7)
	end

	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local rz = z * (longueur / 2 - 2.5)
			local appui = piece("Appui", Vector3.one * ROUE * 2, ROUE, rz, SOMBRE, x * (largeur / 2 - 1.2), nil, Enum.PartType.Ball)
			appui.Transparency = 1
			appui.CanCollide = true
			appui.CustomPhysicalProperties = PhysicalProperties.new(0.25, 0, 0, 100, 100)
			lier(chassis, appui)
			local roue = piece("Roue", Vector3.new(1.1, ROUE * 2, ROUE * 2), ROUE, rz, Color3.fromRGB(22, 22, 26), x * (largeur / 2 - 0.3), nil, Enum.PartType.Cylinder)
			lier(chassis, roue, "Roue")
			local jante = piece("Jante", Vector3.new(1.2, 0.5, 1.7), ROUE, rz, METAL, x * (largeur / 2 - 0.3), Enum.Material.Metal)
			lier(roue, jante)
		end
	end

	local lueur = Instance.new("PointLight")
	lueur.Name = "Lueur"
	lueur.Color = ORANGE
	lueur.Range = 26
	lueur.Brightness = 1.6
	lueur.Shadows = false
	lueur.Parent = chassis

	local anneau = Instance.new("Attachment")
	anneau.Name = "Anneau"
	anneau.CFrame = CFrame.new(0, Attelage.CROCHET_Y - H, -longueur / 2 - Attelage.BARRE)
	anneau.Parent = chassis
	local nez = Instance.new("Attachment") -- le bout du câble
	nez.Name = "Nez"
	nez.CFrame = CFrame.new(0, 0, -longueur / 2)
	nez.Parent = chassis
	local niveau = Instance.new("Attachment")
	niveau.Name = "Niveau"
	niveau.CFrame = CFrame.Angles(0, 0, math.rad(90))
	niveau.Parent = chassis
	local droite = Instance.new("AlignOrientation")
	droite.Mode = Enum.OrientationAlignmentMode.OneAttachment
	droite.Attachment0 = niveau
	droite.AlignType = Enum.AlignType.PrimaryAxisParallel
	droite.PrimaryAxis = Vector3.yAxis
	droite.MaxTorque = 1e6
	droite.Responsiveness = 25
	droite.Parent = chassis

	CollectionService:AddTag(modele, "Voiture")
	return modele
end

function FabriqueVoiture.peindre(modele: Model, couleur: Color3)
	for _, d in modele:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Peinture") then
			d.Color = couleur
		end
	end
end

-- Libre : solide, on ne roule pas à travers. Prise : elle ignore les dépanneuses et les autres voitures.
function FabriqueVoiture.groupe(modele: Model, groupe: string)
	for _, d in modele:GetChildren() do
		if d:IsA("BasePart") and d.CanCollide then
			d.CollisionGroup = groupe
		end
	end
end

return FabriqueVoiture
