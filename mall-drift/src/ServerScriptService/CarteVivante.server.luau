--[[
	CarteVivante (Script, dans ServerScriptService)

	Les nouveautés de la carte, ajoutées une fois le mall construit par MallDriftServer :

	🤫 RACCOURCIS SECRETS
	  • 2 « traversées » : deux boutiques dos à dos ont une porte de réserve au fond
	    (rideau à lanières) → on traverse l'îlot d'une allée à l'autre
	  • 2 MONTE-CHARGES de service : on fonce dans la porte grise → on ressort à l'autre étage
	🫣 CACHETTES (partie en ligne) : 3 réserves fermées par un rideau à lanières.
	  Un fugitif caché ne peut pas être arrêté… mais pas plus de quelques secondes
	  (la logique est dans ManchesServer : elle lit les pièces « ZoneCachette »)
	🧹 OBSTACLES QUI BOUGENT : chariots de ménage, transpalettes, robots aspirateurs
	  (le serveur les pose ; chaque joueur les anime chez lui, en douceur : script CarteVivante)
	🗺️ REPÈRES : la CASCADE D'OR (bout est), la GRANDE HORLOGE (bout ouest),
	  panneaux de direction sous la passerelle, et la VERRIÈRE de l'atrium ouverte sur le ciel
	🅿️ ZONE DRIFT : en mode libre, le parking souterrain P1 (celui du tuto) est ouvert
	⚡ OPTIMISATION : pas d'ombres pour les petits objets, collisions « tactiles » coupées,
	  lignes du carrelage et du parking fusionnées (beaucoup moins d'objets à dessiner)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

ReplicatedStorage:WaitForChild("MallDriftRemotes", 120) -- (= le mall est construit)
local carte = workspace:WaitForChild("GoldenMall", 60)
if not carte then
	return
end
task.wait(0.5)

local TYPE = Config.TypeDePlace()
local SOL = 1
local HAUT_B = 14
local ETAGE = 25 -- dessus du plancher du 1er étage
local OR = Color3.fromRGB(225, 175, 45)
local NOIR = Color3.fromRGB(22, 22, 26)

local function bloc(nom: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or carte
	return p
end

local function deco(p: BasePart): BasePart
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function texte(part: BasePart, face: Enum.NormalId, txt: string, couleur: Color3?): TextLabel
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.Brightness = 1.5
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextColor3 = couleur or Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.Text = txt
	l.Parent = sg
	return l
end

-- Une zone invisible (pas de collision, pas de rayon : n'est jamais prise pour le sol)
local function zone(nom: string, taille: Vector3, cf: CFrame, parent: Instance): Part
	local z = deco(bloc(nom, taille, cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, parent)) :: Part
	z.Transparency = 1
	z.CastShadow = false
	return z
end

-- Rideau à lanières de plastique (on passe au travers en kart)
local function lanieres(cf: CFrame, largeur: number, hauteur: number, parent: Instance, opaque: boolean)
	local n = math.floor(largeur / 1.15)
	for i = 0, n - 1 do
		local x = -largeur / 2 + (i + 0.5) * (largeur / n)
		local l = deco(bloc("Laniere", Vector3.new(largeur / n - 0.08, hauteur, 0.08), cf * CFrame.new(x, 0, (i % 2) * 0.1), Color3.fromRGB(205, 220, 230), Enum.Material.SmoothPlastic, parent))
		l.Transparency = if opaque then 0.12 else 0.35
		l.CastShadow = false
	end
end

---------------------------------------------------------------------
-- Retrouver une boutique (construite par MallDriftServer) par sa façade
---------------------------------------------------------------------
-- Structure de la boutique (gardée) ; tout le reste = mobilier (peut être enlevé)
local STRUCTURE = {
	Etage = true, MurFond = true, MurGauche = true, MurDroit = true, SolBoutique = true, Vitrine = true,
	Pilier = true, Montant = true, Bandeau = true, Fronton = true, FiletOr = true, Applique = true,
	Enseigne = true, Plafonnier = true,
}

-- Repère local de la boutique : x = largeur, +z = vers le fond, y = hauteur au-dessus du sol
local function trouverBoutique(xFacade: number, zCentre: number, yEtage: number): (Model?, CFrame?)
	for _, m in ipairs(carte:GetChildren()) do
		if m:IsA("Model") and string.sub(m.Name, 1, 9) == "Boutique_" then
			local enseigne = m:FindFirstChild("Enseigne")
			if enseigne and enseigne:IsA("BasePart") then
				local base = enseigne.CFrame * CFrame.new(0, -(SOL + HAUT_B + 4.5), 0.25)
				if math.abs(base.X - xFacade) < 2 and math.abs(base.Z - zCentre) < 2 and math.abs(base.Y - yEtage) < 3 then
					return m, base
				end
			end
		end
	end
	return nil, nil
end

-- Les endroits vidés : on enlèvera aussi les passants posés là par PNJServer
local zonesVidees: { { base: CFrame, demiLargeur: number } } = {}

local function viderMobilier(m: Model, base: CFrame, demiLargeur: number)
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") then
			local p = base:PointToObjectSpace(d.Position)
			if d.Name == "RideauMetallique" or d.Name == "Coffre" then
				d:Destroy() -- (boutique « fermée » : le rideau métallique est relevé)
			elseif not STRUCTURE[d.Name] and math.abs(p.X) < demiLargeur and p.Z > 0 and p.Y < SOL + 11 then
				d:Destroy()
			end
		end
	end
	table.insert(zonesVidees, { base = base, demiLargeur = demiLargeur })
end

-- Les passants : PNJServer en pose pendant les premières secondes → on nettoie plusieurs fois
task.spawn(function()
	for _, attente in ipairs({ 2, 6, 15, 40 }) do
		task.wait(attente)
		local pnj = workspace:FindFirstChild("PNJ")
		if pnj then
			for _, perso in ipairs(pnj:GetChildren()) do
				local racine = perso:FindFirstChild("HumanoidRootPart")
				if racine and racine:IsA("BasePart") then
					for _, z in ipairs(zonesVidees) do
						local p = z.base:PointToObjectSpace(racine.Position)
						if math.abs(p.X) < z.demiLargeur + 1 and p.Z > -1 and p.Z < 25 and p.Y < SOL + 9 then
							perso:Destroy()
							break
						end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- 🤫 RACCOURCI SECRET n°1 : traverser un îlot par les réserves de 2 boutiques dos à dos
---------------------------------------------------------------------
local raccourcis = Instance.new("Folder")
raccourcis.Name = "Raccourcis"
raccourcis.Parent = carte

local function ouvrirMurFond(m: Model)
	local mur = m:FindFirstChild("MurFond")
	if not mur or not mur:IsA("BasePart") then
		return
	end
	local cf, couleur, matiere = mur.CFrame, mur.Color, mur.Material
	local larg, haut = mur.Size.X, mur.Size.Y
	local ouverture, hauteurPassage = 12, 10
	local cote = (larg - ouverture) / 2
	for _, s in ipairs({ -1, 1 }) do
		bloc("MurFond", Vector3.new(cote, haut, 1), cf * CFrame.new(s * (ouverture / 2 + cote / 2), 0, 0), couleur, matiere, m)
	end
	bloc("MurFond", Vector3.new(ouverture, haut - hauteurPassage, 1), cf * CFrame.new(0, hauteurPassage / 2, 0), couleur, matiere, m)
	mur:Destroy()
	-- Le rideau à lanières de la réserve, et la petite plaque « PERSONNEL »
	lanieres(cf * CFrame.new(0, -haut / 2 + hauteurPassage / 2, -0.7), ouverture, hauteurPassage, m, false)
	local plaque = deco(bloc("PlaquePersonnel", Vector3.new(5, 1.1, 0.15), cf * CFrame.new(0, -haut / 2 + hauteurPassage + 1, -0.6), Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic, m))
	plaque.CastShadow = false
	texte(plaque, Enum.NormalId.Back, "🤫 PERSONNEL", Color3.fromRGB(255, 220, 120))
	texte(plaque, Enum.NormalId.Front, "🤫 PERSONNEL", Color3.fromRGB(255, 220, 120))
end

local function traversee(xFacadeA: number, xFacadeB: number, z: number)
	for _, x in ipairs({ xFacadeA, xFacadeB }) do
		local m, base = trouverBoutique(x, z, 0)
		if m and base then
			viderMobilier(m, base, 8) -- (un couloir libre de la porte jusqu'au fond)
			ouvrirMurFond(m)
		end
	end
	-- Zone invisible au milieu du passage (les MISSIONS DU JOUR comptent les passages)
	zone("ZoneRaccourci", Vector3.new(14, 10, 12), CFrame.new((xFacadeA + xFacadeB) / 2, SOL + 5, z), raccourcis)
end
traversee(38, 86, -73) -- îlot est, moitié nord : de la place centrale à l'allée x ≈ 99
traversee(-86, -38, 73) -- îlot ouest, moitié sud : de l'allée x ≈ -99 à la place centrale

---------------------------------------------------------------------
-- Les « téléporteurs » (monte-charges, parking P1) : le joueur les déclenche chez lui
-- (script CarteVivante côté joueur) quand son kart passe dans la zone.
--   Destination (CFrame) · Condition : "tous" ou "libre" (pas pendant une partie / le tuto)
---------------------------------------------------------------------
local teleporteurs = Instance.new("Folder")
teleporteurs.Name = "Teleporteurs"
teleporteurs.Parent = carte

local function teleporteur(nom: string, centre: Vector3, taille: Vector3, destination: CFrame, condition: string, message: string, parent: Instance?)
	local z = zone(nom, taille, CFrame.new(centre), parent or teleporteurs)
	z:SetAttribute("Teleporteur", true)
	z:SetAttribute("Destination", destination)
	z:SetAttribute("Condition", condition)
	z:SetAttribute("Message", message)
	return z
end

-- Une porte de service grise contre un mur (le kart « rentre » dedans)
--   mur : x du mur ; sens : +1 si la porte regarde vers +X
local function porteService(xMur: number, sens: number, z: number, yEtage: number, titre: string, couleurTitre: Color3)
	local regard = Vector3.new(sens, 0, 0)
	local pied = Vector3.new(xMur + sens * 1, SOL + yEtage, z)
	local base = CFrame.lookAt(pied, pied + regard) -- (-Z local = vers l'allée)
	local m = Instance.new("Model")
	m.Name = "MonteCharge"
	m.Parent = raccourcis
	-- Encadrement jaune et noir + 2 battants gris qui ne bloquent pas (on passe au travers)
	for _, s in ipairs({ -1, 1 }) do
		bloc("Montant", Vector3.new(1.2, 13, 0.8), base * CFrame.new(s * 8.6, 6.5, 0), Color3.fromRGB(255, 200, 20), Enum.Material.SmoothPlastic, m)
		local battant = deco(bloc("Battant", Vector3.new(8, 12, 0.3), base * CFrame.new(s * 4, 6, 0.2), Color3.fromRGB(120, 124, 132), Enum.Material.DiamondPlate, m))
		battant.CastShadow = false
	end
	bloc("Linteau", Vector3.new(18.4, 1.2, 0.8), base * CFrame.new(0, 12.6, 0), Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic, m)
	local fond = deco(bloc("FondCabine", Vector3.new(16, 12, 0.2), base * CFrame.new(0, 6, 0.6), Color3.fromRGB(12, 12, 14), Enum.Material.SmoothPlastic, m))
	fond.CastShadow = false
	local panneau = deco(bloc("PanneauMonteCharge", Vector3.new(12, 2.2, 0.2), base * CFrame.new(0, 14.4, -0.3), NOIR, Enum.Material.SmoothPlastic, m))
	texte(panneau, Enum.NormalId.Front, titre, couleurTitre)
	-- Bandes jaunes au sol devant la porte
	for k = 0, 3 do
		local bande = deco(bloc("BandeSol", Vector3.new(16, 0.05, 0.8), base * CFrame.new(0, 0.03, -1.5 - k * 2), if k % 2 == 0 then Color3.fromRGB(255, 200, 20) else Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic, m))
		bande.CastShadow = false
	end
	-- Le voyant qui clignote (animé chez le joueur)
	local voyant = deco(bloc("VoyantMonteCharge", Vector3.new(1, 1, 0.3), base * CFrame.new(0, 16, -0.3), Color3.fromRGB(255, 140, 0), Enum.Material.Neon, m))
	voyant.CastShadow = false
	return base
end

-- ⬆ Allée NORD, bout EST (rez-de-chaussée) → 1er étage
porteService(210, -1, -137, 0, "⬆ MONTE-CHARGE", Color3.fromRGB(255, 210, 60))
do
	local arrivee = Vector3.new(194, SOL + ETAGE + 2, -132)
	teleporteur("MonteChargeHaut", Vector3.new(205.5, SOL + 4, -137), Vector3.new(7, 8, 16), CFrame.lookAt(arrivee, arrivee + Vector3.new(-1, 0, 0)), "tous", "⬆ MONTE-CHARGE : 1er ÉTAGE !")
end
-- ⬇ Allée SUD du 1er étage, bout OUEST → rez-de-chaussée
porteService(-210, 1, 137, ETAGE, "⬇ MONTE-CHARGE", Color3.fromRGB(255, 210, 60))
do
	local arrivee = Vector3.new(-194, SOL + 2, 134)
	teleporteur("MonteChargeBas", Vector3.new(-205.5, SOL + ETAGE + 4, 137), Vector3.new(7, 8, 16), CFrame.lookAt(arrivee, arrivee + Vector3.new(1, 0, 0)), "tous", "⬇ MONTE-CHARGE : REZ-DE-CHAUSSÉE !")
end

---------------------------------------------------------------------
-- 🅿️ ZONE DRIFT : le parking souterrain P1 ouvert en mode libre
---------------------------------------------------------------------
if TYPE == "ToutEnUn" then
	task.spawn(function()
		local parking = workspace:WaitForChild("ParkingTuto", 30)
		local depart = parking and parking:WaitForChild("DepartTuto", 30)
		if not parking or not depart or not depart:IsA("BasePart") then
			return
		end
		-- Entrée : allée SUD, bout EST (rez-de-chaussée)
		teleporteur("EntreeZoneDrift", Vector3.new(205.5, SOL + 4, 137), Vector3.new(7, 8, 16), depart.CFrame, "libre", "🅿️ ZONE DRIFT : drifte autour des cônes !")
		-- ✨ UNE ENTRÉE QU'ON NE PEUT PAS RATER
		local CYAN = Color3.fromRGB(70, 220, 255)
		local entree = Instance.new("Model")
		entree.Name = "EntreeZoneDrift"
		entree.Parent = raccourcis
		-- Cadre néon autour de la porte + lumière cyan qui inonde le bout de l'allée
		for _, s in ipairs({ -1, 1 }) do
			local montant = deco(bloc("NeonZoneDrift", Vector3.new(0.6, 14, 0.6), CFrame.new(208.2, SOL + 7, 137 + s * 9.6), CYAN, Enum.Material.Neon, entree))
			montant.CastShadow = false
		end
		local haut = deco(bloc("NeonZoneDrift", Vector3.new(0.6, 0.6, 19.8), CFrame.new(208.2, SOL + 14, 137), CYAN, Enum.Material.Neon, entree))
		haut.CastShadow = false
		local lumiere = Instance.new("PointLight")
		lumiere.Color = CYAN
		lumiere.Range = 34
		lumiere.Brightness = 2.5
		lumiere.Parent = haut
		-- Grand panneau suspendu au-dessus de l'allée, visible de loin (des deux côtés)
		local panneau = deco(bloc("GrandPanneauZoneDrift", Vector3.new(0.4, 4.5, 22), CFrame.new(196, SOL + 19, 137), Color3.fromRGB(10, 14, 24), Enum.Material.SmoothPlastic, entree))
		panneau.CastShadow = false
		texte(panneau, Enum.NormalId.Left, "🅿️ ZONE DRIFT", CYAN)
		texte(panneau, Enum.NormalId.Right, "🅿️ ZONE DRIFT", CYAN)
		for _, dy in ipairs({ -2.35, 2.35 }) do
			deco(bloc("NeonZoneDrift", Vector3.new(0.5, 0.25, 22.4), CFrame.new(196, SOL + 19 + dy, 137), CYAN, Enum.Material.Neon, entree)).CastShadow = false
		end
		for _, s in ipairs({ -1, 1 }) do
			deco(bloc("CableZoneDrift", Vector3.new(0.1, 4, 0.1), CFrame.new(196, SOL + 23.2, 137 + s * 9), Color3.fromRGB(40, 40, 44), Enum.Material.Metal, entree)).CastShadow = false
		end
		-- 🎭 LE PORTAIL : un fond lumineux (on voit que ça s'ouvre sur quelque chose), des RIDEAUX
		-- rouges qui s'écartent et une BARRIÈRE de parking qui se lève quand ton kart arrive
		-- (animés chez le joueur : script CarteVivante côté joueur)
		do
			local pied = Vector3.new(209, SOL, 137)
			local base = CFrame.lookAt(pied, pied + Vector3.new(-1, 0, 0)) -- (-Z local = vers l'allée)
			local portail = Instance.new("Model")
			portail.Name = "PortailZoneDrift"
			portail:SetAttribute("Base", base)
			portail.Parent = entree
			-- Encadrement noir et jaune + linteau
			for _, sx in ipairs({ -1, 1 }) do
				bloc("Montant", Vector3.new(1.2, 13, 0.8), base * CFrame.new(sx * 8.6, 6.5, 0), Color3.fromRGB(255, 200, 20), Enum.Material.SmoothPlastic, portail)
			end
			bloc("Linteau", Vector3.new(18.4, 1.2, 0.8), base * CFrame.new(0, 12.6, 0), Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic, portail)
			-- Fond LUMINEUX (plus de mur noir) : dégradé cyan, comme une rampe éclairée qui descend
			local fond = deco(bloc("FondLumineux", Vector3.new(16, 12, 0.2), base * CFrame.new(0, 6, 0.75), Color3.fromRGB(20, 150, 200), Enum.Material.Neon, portail))
			fond.CastShadow = false
			local degrade = Instance.new("SurfaceGui")
			degrade.Face = Enum.NormalId.Front
			degrade.LightInfluence = 0
			degrade.Brightness = 2
			degrade.Parent = fond
			local cadreDegrade = Instance.new("Frame")
			cadreDegrade.Size = UDim2.fromScale(1, 1)
			cadreDegrade.BackgroundColor3 = Color3.new(1, 1, 1)
			cadreDegrade.Parent = degrade
			local g = Instance.new("UIGradient")
			g.Rotation = 90
			g.Color = ColorSequence.new(Color3.fromRGB(150, 240, 255), Color3.fromRGB(10, 90, 150))
			g.Parent = cadreDegrade
			local entreeTexte = Instance.new("TextLabel")
			entreeTexte.Size = UDim2.fromScale(0.8, 0.3)
			entreeTexte.Position = UDim2.fromScale(0.1, 0.35)
			entreeTexte.BackgroundTransparency = 1
			entreeTexte.Font = Enum.Font.GothamBlack
			entreeTexte.TextScaled = true
			entreeTexte.TextColor3 = Color3.new(1, 1, 1)
			entreeTexte.Text = "P1 ⬇"
			entreeTexte.Parent = cadreDegrade
			-- Les rideaux (velours rouge, galon doré) : Cote = -1 / 1
			for _, sx in ipairs({ -1, 1 }) do
				local rideau = deco(bloc("Rideau", Vector3.new(8.2, 11.8, 0.3), base * CFrame.new(sx * 4.1, 6, 0.3), Color3.fromRGB(190, 20, 40), Enum.Material.Fabric, portail))
				rideau.CastShadow = false
				rideau:SetAttribute("Cote", sx)
				local galon = deco(bloc("GalonRideau", Vector3.new(8.2, 0.5, 0.35), base * CFrame.new(sx * 4.1, 0.45, 0.28), Color3.fromRGB(255, 200, 60), Enum.Material.Foil, portail))
				galon.CastShadow = false
				galon:SetAttribute("Cote", sx)
			end
			-- La barrière de parking (rayée rouge et blanc) qui se lève : pivot sur le poteau
			local pivot = base * CFrame.new(9.6, 3.4, -3)
			portail:SetAttribute("Pivot", pivot)
			bloc("PoteauBarriere", Vector3.new(1.2, 3.6, 1.2), base * CFrame.new(9.6, 1.8, -3), Color3.fromRGB(255, 200, 20), Enum.Material.SmoothPlastic, portail)
			for k = 0, 5 do
				local decalage = CFrame.new(-1.5 - k * 3, 0, 0)
				local segment = deco(bloc("BarreBarriere", Vector3.new(3, 0.5, 0.35), pivot * decalage, if k % 2 == 0 then Color3.fromRGB(220, 30, 40) else Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, portail))
				segment.CastShadow = false
				segment:SetAttribute("Decalage", decalage)
			end
			-- Feu VERT « entrée libre » au-dessus de la porte
			local feu = deco(bloc("FeuVert", Vector3.new(1.6, 1.6, 0.4), base * CFrame.new(-6.5, 14.6, -0.3), Color3.fromRGB(40, 255, 110), Enum.Material.Neon, portail))
			feu.CastShadow = false
			local panneauEntree = deco(bloc("PanneauEntree", Vector3.new(10, 2.2, 0.2), base * CFrame.new(1.5, 14.6, -0.3), NOIR, Enum.Material.SmoothPlastic, portail))
			texte(panneauEntree, Enum.NormalId.Front, "ENTRÉE LIBRE", Color3.fromRGB(80, 255, 140))
			-- Au sol : une zone d'accès cyan (cadre lumineux) devant la porte
			for _, sx in ipairs({ -1, 1 }) do
				deco(bloc("CadreSol", Vector3.new(0.6, 0.05, 12), base * CFrame.new(sx * 7.5, 0.04, -7), Color3.fromRGB(70, 220, 255), Enum.Material.Neon, portail)).CastShadow = false
			end
			deco(bloc("CadreSol", Vector3.new(15.6, 0.05, 0.6), base * CFrame.new(0, 0.04, -13), Color3.fromRGB(70, 220, 255), Enum.Material.Neon, portail)).CastShadow = false
		end
		-- Étincelles devant la porte
		local etincelles = Instance.new("ParticleEmitter")
		etincelles.Color = ColorSequence.new(CYAN, Color3.new(1, 1, 1))
		etincelles.LightEmission = 1
		etincelles.Size = NumberSequence.new(0.4, 0)
		etincelles.Lifetime = NumberRange.new(0.8, 1.4)
		etincelles.Rate = 18
		etincelles.Speed = NumberRange.new(2, 5)
		etincelles.SpreadAngle = Vector2.new(70, 70)
		etincelles.Parent = haut
		-- Sortie : contre le mur ouest du parking (une porte dans le béton)
		local C = depart.Position - Vector3.new(-14, 3, 36) -- (centre du parking : voir ParkingTuto)
		local mur = C + Vector3.new(-85, 0, 0)
		local base = CFrame.lookAt(Vector3.new(mur.X + 0.1, SOL, mur.Z), Vector3.new(mur.X + 1, SOL, mur.Z))
		local sortie = Instance.new("Model")
		sortie.Name = "SortieZoneDrift"
		sortie.Parent = parking
		local fond = deco(bloc("FondSortie", Vector3.new(14, 9, 0.2), base * CFrame.new(0, 4.5, 0.2), Color3.fromRGB(10, 10, 12), Enum.Material.SmoothPlastic, sortie))
		fond.CastShadow = false
		for _, s in ipairs({ -1, 1 }) do
			deco(bloc("Montant", Vector3.new(0.8, 9.5, 0.6), base * CFrame.new(s * 7.3, 4.75, 0), Color3.fromRGB(255, 200, 20), Enum.Material.Neon, sortie))
		end
		local panneau = deco(bloc("PanneauSortie", Vector3.new(13, 2, 0.2), base * CFrame.new(0, 10.6, -0.2), NOIR, Enum.Material.SmoothPlastic, sortie))
		texte(panneau, Enum.NormalId.Front, "⬆ SORTIE : RETOUR AU MALL", Color3.fromRGB(120, 220, 255))
		local retour = Vector3.new(188, SOL + 2, 134)
		teleporteur("SortieZoneDrift", Vector3.new(mur.X + 2.5, SOL + 4, mur.Z), Vector3.new(4, 8, 13), CFrame.lookAt(retour, retour + Vector3.new(-1, 0, 0)), "libre", "⬆ RETOUR AU GOLDEN MALL", sortie)
	end)
end

---------------------------------------------------------------------
-- 🫣 LES CACHETTES (réserves fermées par un rideau à lanières)
---------------------------------------------------------------------
local cachettes = Instance.new("Folder")
cachettes.Name = "Cachettes"
cachettes.Parent = carte

local function cachette(xFacade: number, zCentre: number)
	local m, base = trouverBoutique(xFacade, zCentre, 0)
	if not m or not base then
		return
	end
	viderMobilier(m, base, 17)
	local function ici(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, SOL + y, z)
	end
	-- Vitrines dépolies : on ne voit plus l'intérieur depuis l'allée
	for _, d in ipairs(m:GetChildren()) do
		if d:IsA("BasePart") and d.Name == "Vitrine" then
			d.Material = Enum.Material.SmoothPlastic
			d.Color = Color3.fromRGB(215, 222, 228)
			d.Transparency = 0.05
		elseif d:IsA("BasePart") and d.Name == "Plafonnier" then
			d.Color = Color3.fromRGB(150, 140, 120)
			local l = d:FindFirstChildOfClass("PointLight")
			if l then
				l.Brightness = 0.35
			end
		end
	end
	-- L'enseigne devient « RÉSERVE »
	local enseigne = m:FindFirstChild("Enseigne")
	local etiquette = enseigne and enseigne:FindFirstChildWhichIsA("TextLabel", true)
	if etiquette then
		etiquette.Text = "📦 RÉSERVE"
		etiquette.TextColor3 = Color3.fromRGB(255, 200, 90)
	end
	-- Rideau à lanières opaque dans la porte
	lanieres(ici(0, 5.25, 0.9), 13.6, 10.5, m, true)
	-- Des cartons le long des murs (sans bloquer le passage)
	for _, c in ipairs({ { -14, 4 }, { -14, 9 }, { -14, 14 }, { 14, 16 }, { 14, 21 }, { -9, 21 }, { 0, 21.5 }, { 8, 21 } }) do
		local h = 2.2 + ((c[1] + c[2]) % 3) * 1.1
		local carton = bloc("Carton", Vector3.new(3.2, h, 3.2), ici(c[1], h / 2, c[2]), Color3.fromRGB(176, 132, 84), Enum.Material.Cardboard, m)
		carton.CastShadow = false
	end
	-- Petit panneau sur le côté de la porte (pour que les fugitifs la repèrent)
	local plaque = deco(bloc("PlaqueCachette", Vector3.new(4.5, 1.4, 0.15), ici(-11.5, 6.5, -0.35), Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic, m))
	plaque.CastShadow = false
	texte(plaque, Enum.NormalId.Front, "🫣 CACHETTE", Color3.fromRGB(255, 170, 60))
	-- La zone (lue par ManchesServer)
	zone("ZoneCachette", Vector3.new(30, 10, 21), ici(0, 5, 12.5), cachettes)
end
cachette(186, 107) -- bout est, moitié sud
cachette(-112, -39) -- îlot ouest, moitié nord
cachette(112, 39) -- îlot est, moitié sud

---------------------------------------------------------------------
-- 🧹 OBSTACLES QUI BOUGENT (animés chez chaque joueur, à partir de l'heure du serveur :
-- tout le monde les voit au même endroit). Côté serveur ils ne bloquent rien.
--   A, B : les deux bouts du trajet (au sol) · Duree : le trajet · Pause : arrêt aux bouts
---------------------------------------------------------------------
local mobiles = Instance.new("Folder")
mobiles.Name = "ObstaclesMobiles"
mobiles.Parent = carte

local function obstacle(nom: string, a: Vector3, b: Vector3, duree: number, pause: number, decalage: number): (Model, CFrame)
	local m = Instance.new("Model")
	m.Name = nom
	local base = CFrame.lookAt(a, b)
	local socle = zone("Socle", Vector3.new(1, 0.2, 1), base, m)
	m.PrimaryPart = socle
	m:SetAttribute("A", a)
	m:SetAttribute("B", b)
	m:SetAttribute("Duree", duree)
	m:SetAttribute("Pause", pause)
	m:SetAttribute("Decalage", decalage)
	m.Parent = mobiles
	return m, base
end

local function piece(m: Model, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material?): Part
	local p = bloc(nom, taille, cf, couleur, matiere, m)
	p.CanCollide = false -- (le joueur active la collision chez lui)
	p.CanTouch = false
	p:SetAttribute("Solide", true)
	return p
end

local function chariotMenage(a: Vector3, b: Vector3, duree: number, decalage: number)
	local m, base = obstacle("ChariotMenage", a, b, duree, 2.5, decalage)
	piece(m, "Chassis", Vector3.new(2.6, 0.4, 4.4), base * CFrame.new(0, 0.6, 0), Color3.fromRGB(70, 110, 190))
	piece(m, "Etagere", Vector3.new(2.6, 3, 0.3), base * CFrame.new(0, 2.3, 2), Color3.fromRGB(70, 110, 190))
	piece(m, "Poubelle", Vector3.new(2.2, 2.6, 1.8), base * CFrame.new(0, 2.1, 0.9), Color3.fromRGB(25, 25, 28), Enum.Material.Fabric)
	local seau = piece(m, "Seau", Vector3.new(1.6, 1.8, 1.8), base * CFrame.new(0, 1.7, -1.2) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 205, 20))
	seau.Shape = Enum.PartType.Cylinder
	local manche = deco(bloc("Balai", Vector3.new(0.2, 5, 0.2), base * CFrame.new(0.6, 3.4, -1.2) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(200, 200, 205), Enum.Material.Metal, m))
	manche.CastShadow = false
	local panneau = deco(bloc("PanneauMenage", Vector3.new(1.6, 1, 0.1), base * CFrame.new(0, 4.2, 2.1), Color3.fromRGB(255, 205, 0), Enum.Material.SmoothPlastic, m))
	texte(panneau, Enum.NormalId.Back, "⚠ MÉNAGE", NOIR)
	texte(panneau, Enum.NormalId.Front, "⚠ MÉNAGE", NOIR)
end

local function transpalette(a: Vector3, b: Vector3, duree: number, decalage: number)
	local m, base = obstacle("Transpalette", a, b, duree, 3, decalage)
	piece(m, "Palette", Vector3.new(4, 0.6, 4), base * CFrame.new(0, 0.4, 0), Color3.fromRGB(170, 130, 80), Enum.Material.Wood)
	piece(m, "Cartons", Vector3.new(3.8, 3.2, 3.8), base * CFrame.new(0, 2.3, 0), Color3.fromRGB(180, 136, 88), Enum.Material.Cardboard)
	piece(m, "Fourche", Vector3.new(1.6, 0.4, 1.2), base * CFrame.new(0, 0.3, -2.6), Color3.fromRGB(230, 60, 40))
	local timon = deco(bloc("Timon", Vector3.new(0.25, 3.4, 0.25), base * CFrame.new(0, 1.9, -3.2) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(30, 30, 30), Enum.Material.Metal, m))
	timon.CastShadow = false
	local etiquette = deco(bloc("EtiquettePromo", Vector3.new(3.6, 1.2, 0.05), base * CFrame.new(0, 2.6, -1.93), Color3.fromRGB(230, 40, 50), Enum.Material.SmoothPlastic, m))
	texte(etiquette, Enum.NormalId.Front, "LIVRAISON", Color3.new(1, 1, 1))
end

local function robot(a: Vector3, b: Vector3, duree: number, decalage: number)
	local m, base = obstacle("RobotAspirateur", a, b, duree, 1.5, decalage)
	local corps = piece(m, "Corps", Vector3.new(0.9, 3.2, 3.2), base * CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 42, 48))
	corps.Shape = Enum.PartType.Cylinder
	local anneau = deco(bloc("Anneau", Vector3.new(0.2, 3.3, 3.3), base * CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 200, 255), Enum.Material.Neon, m))
	anneau.Shape = Enum.PartType.Cylinder
	anneau.CastShadow = false
	local oeil = deco(bloc("Oeil", Vector3.new(0.6, 0.3, 0.3), base * CFrame.new(0, 1.1, -1.3), Color3.fromRGB(60, 255, 140), Enum.Material.Neon, m))
	oeil.CastShadow = false
end

local Y0, Y1 = SOL, SOL + ETAGE -- dessus du sol au rez-de-chaussée / au 1er étage
chariotMenage(Vector3.new(108, Y0, -100), Vector3.new(108, Y0, -22), 13, 0) -- (contre les boutiques : avant, en plein milieu de l'allée de MAISON DORÉE)
chariotMenage(Vector3.new(173, Y0, 22), Vector3.new(173, Y0, 100), 12, 5)
chariotMenage(Vector3.new(99, Y1, 22), Vector3.new(99, Y1, 100), 13, 3)
chariotMenage(Vector3.new(-173, Y1, -100), Vector3.new(-173, Y1, -22), 12, 8)
transpalette(Vector3.new(-100, Y0, -148), Vector3.new(-100, Y0, -126), 5, 0)
transpalette(Vector3.new(100, Y0, 126), Vector3.new(100, Y0, 148), 5, 4)
robot(Vector3.new(-160, Y0, 9), Vector3.new(-62, Y0, 9), 22, 0)
robot(Vector3.new(-60, Y1, -131), Vector3.new(100, Y1, -131), 30, 7)

---------------------------------------------------------------------
-- 🗺️ LES GRANDS REPÈRES (on sait toujours où on est, même sur un petit écran)
---------------------------------------------------------------------
local reperes = Instance.new("Folder")
reperes.Name = "Reperes"
reperes.Parent = carte

-- 🌊 LA CASCADE D'OR : au bout est de l'allée centrale (rez-de-chaussée)
do
	local x = 209.4
	local mur = bloc("RocheCascade", Vector3.new(1.2, 22, 22), CFrame.new(x, SOL + 11, 0), Color3.fromRGB(40, 38, 44), Enum.Material.Slate, reperes)
	mur.CastShadow = false
	for _, s in ipairs({ -1, 1 }) do
		bloc("CadreOr", Vector3.new(1.4, 23, 1), CFrame.new(x - 0.3, SOL + 11.5, s * 11.5), OR, Enum.Material.Foil, reperes)
	end
	bloc("CadreOr", Vector3.new(1.4, 1, 24), CFrame.new(x - 0.3, SOL + 22.5, 0), OR, Enum.Material.Foil, reperes)
	local eau = deco(bloc("NappeCascade", Vector3.new(0.3, 21, 19), CFrame.new(x - 0.9, SOL + 11.5, 0), Color3.fromRGB(120, 190, 235), Enum.Material.Glass, reperes))
	eau.Transparency = 0.35
	eau.Reflectance = 0.3
	eau.CastShadow = false
	local gouttes = Instance.new("ParticleEmitter")
	gouttes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	gouttes.Color = ColorSequence.new(Color3.fromRGB(220, 240, 255))
	gouttes.LightEmission = 0.6
	gouttes.Size = NumberSequence.new(0.35, 0.15)
	gouttes.Transparency = NumberSequence.new(0.2, 0.9)
	gouttes.Lifetime = NumberRange.new(1, 1.3)
	gouttes.Rate = 60
	gouttes.Speed = NumberRange.new(14, 18)
	gouttes.EmissionDirection = Enum.NormalId.Bottom
	gouttes.Acceleration = Vector3.new(0, -20, 0)
	gouttes.Parent = eau
	-- Le bassin (bordure en marbre : attention, ça cogne !)
	local bassinX = x - 3.2
	local fondBassin = deco(bloc("EauBassin", Vector3.new(4.4, 0.2, 20), CFrame.new(bassinX + 0.4, SOL + 0.8, 0), Color3.fromRGB(90, 170, 225), Enum.Material.Glass, reperes))
	fondBassin.Transparency = 0.25
	fondBassin.Reflectance = 0.35
	local mousse = Instance.new("ParticleEmitter")
	mousse.Color = ColorSequence.new(Color3.new(1, 1, 1))
	mousse.Size = NumberSequence.new(1.2, 2.4)
	mousse.Transparency = NumberSequence.new(0.5, 1)
	mousse.Lifetime = NumberRange.new(0.6, 1)
	mousse.Rate = 25
	mousse.Speed = NumberRange.new(1, 3)
	mousse.SpreadAngle = Vector2.new(60, 60)
	mousse.Parent = fondBassin
	bloc("BordBassin", Vector3.new(0.8, 1.4, 21.6), CFrame.new(bassinX - 1.8, SOL + 0.7, 0), Color3.fromRGB(242, 236, 224), Enum.Material.Marble, reperes)
	for _, s in ipairs({ -1, 1 }) do
		bloc("BordBassin", Vector3.new(4.6, 1.4, 0.8), CFrame.new(bassinX + 0.4, SOL + 0.7, s * 10.4), Color3.fromRGB(242, 236, 224), Enum.Material.Marble, reperes)
	end
	local lumiere = Instance.new("SpotLight")
	lumiere.Face = Enum.NormalId.Left
	lumiere.Range = 26
	lumiere.Angle = 90
	lumiere.Brightness = 2
	lumiere.Color = Color3.fromRGB(150, 210, 255)
	lumiere:SetAttribute("LumiereZone", true)
	lumiere.Parent = eau
	local titre = deco(bloc("TitreCascade", Vector3.new(0.3, 2.2, 16), CFrame.new(x - 1, SOL + 21, 0), NOIR, Enum.Material.SmoothPlastic, reperes))
	texte(titre, Enum.NormalId.Left, "🌊 CASCADE D'OR", OR)
end

-- 🕰️ LA GRANDE HORLOGE : au bout ouest de l'allée centrale (ses aiguilles suivent
-- l'heure du jour et de la nuit : voir le script CarteVivante côté joueur)
do
	local horloge = Instance.new("Model")
	horloge.Name = "GrandeHorloge"
	horloge.Parent = reperes
	local centre = CFrame.new(-209.3, SOL + 12.5, 0)
	horloge:SetAttribute("Centre", centre)
	local cadran = bloc("Cadran", Vector3.new(0.4, 16, 16), centre, Color3.fromRGB(250, 246, 236), Enum.Material.Marble, horloge)
	cadran.Shape = Enum.PartType.Cylinder
	cadran.CastShadow = false
	local tour = bloc("TourOr", Vector3.new(0.3, 17.4, 17.4), centre * CFrame.new(-0.1, 0, 0), OR, Enum.Material.Foil, horloge)
	tour.Shape = Enum.PartType.Cylinder
	for h = 1, 12 do
		local angle = math.rad(h * 30)
		local long = if h % 3 == 0 then 1.6 else 0.9
		deco(bloc("Repere", Vector3.new(0.2, long, 0.45), centre * CFrame.Angles(-angle, 0, 0) * CFrame.new(0.25, 6.6, 0), NOIR, Enum.Material.SmoothPlastic, horloge)).CastShadow = false
	end
	local function aiguille(nom: string, longueur: number, largeur: number, couleur: Color3)
		local a = deco(bloc(nom, Vector3.new(0.15, longueur, largeur), centre * CFrame.new(0.35, longueur / 2, 0), couleur, Enum.Material.Metal, horloge))
		a.CastShadow = false
		a:SetAttribute("Longueur", longueur)
	end
	aiguille("AiguilleHeures", 4.6, 0.55, NOIR)
	aiguille("AiguilleMinutes", 6.6, 0.35, OR)
	local axe = deco(bloc("Axe", Vector3.new(0.5, 0.8, 0.8), centre * CFrame.new(0.4, 0, 0), OR, Enum.Material.Foil, horloge))
	axe.Shape = Enum.PartType.Cylinder
	local titre = deco(bloc("TitreHorloge", Vector3.new(0.3, 2.2, 16), CFrame.new(-209.3, SOL + 22, 0), NOIR, Enum.Material.SmoothPlastic, horloge))
	texte(titre, Enum.NormalId.Right, "🕰️ LA GRANDE HORLOGE", OR)
	local halo = Instance.new("SurfaceLight")
	halo.Face = Enum.NormalId.Right
	halo.Range = 14
	halo.Brightness = 0.8
	halo.Color = Color3.fromRGB(255, 225, 170)
	halo:SetAttribute("LumiereZone", true)
	halo.Parent = cadran
end

-- Panneaux de direction suspendus sous la passerelle (au-dessus de la fontaine)
do
	for _, sens in ipairs({ -1, 1 }) do
		local z = sens * 13.4
		local p = deco(bloc("PanneauDirection", Vector3.new(30, 2.4, 0.3), CFrame.new(0, SOL + 21.4, z), NOIR, Enum.Material.SmoothPlastic, reperes))
		p.CastShadow = false
		local face = if sens < 0 then Enum.NormalId.Front else Enum.NormalId.Back
		local txt = if sens < 0 then "← 🌊 CASCADE     ↑ DÉPART     🕰️ HORLOGE →" else "← 🕰️ HORLOGE     ↑ AQUARIUM     🌊 CASCADE →"
		texte(p, face, txt, OR)
	end
end

-- 🌤️ LA VERRIÈRE DE L'ATRIUM S'OUVRE SUR LE CIEL : on découpe le plafond au-dessus
-- des 4 grands panneaux de l'atrium et on remplace le panneau lumineux par du vrai verre
do
	local plafond = carte:FindFirstChild("Plafond")
	if plafond and plafond:IsA("BasePart") then
		local y = plafond.Position.Y
		local couleur, matiere = plafond.Color, plafond.Material
		local X1, X2 = -plafond.Size.X / 2, plafond.Size.X / 2
		local Z1, Z2 = -plafond.Size.Z / 2, plafond.Size.Z / 2
		local function dalle(x1: number, x2: number, z1: number, z2: number)
			local d = bloc("Plafond", Vector3.new(x2 - x1, 1, z2 - z1), CFrame.new((x1 + x2) / 2, y, (z1 + z2) / 2), couleur, matiere)
			d.CastShadow = false
		end
		dalle(X1, -11, Z1, Z2)
		dalle(11, X2, Z1, Z2)
		local coupures = { Z1, -125, -95, -75, -45, 45, 75, 95, 125, Z2 } -- (plein, trou, plein, trou…)
		for i = 1, #coupures - 1, 2 do
			dalle(-11, 11, coupures[i], coupures[i + 1])
		end
		plafond:Destroy()
		local puits = carte:FindFirstChild("PuitsDeLumiere")
		if puits then
			for _, p in ipairs(puits:GetChildren()) do
				if p:IsA("BasePart") and p.Name == "PuitsDeLumiere" and p.Size.X > 20 and p.Position.Y > 40 then
					p.Material = Enum.Material.Glass
					p.Color = Color3.fromRGB(200, 225, 240)
					p.Transparency = 0.6
					p.Reflectance = 0.15
					p:SetAttribute("Verriere", true)
				elseif p:IsA("BasePart") and p.Name == "CadrePuits" and p.Size.X > 22 and p.Position.Y > 40 then
					-- (le cadre était une plaque pleine : on garde seulement le tour, en 4 barres)
					local cf, t = p.CFrame, p.Size
					for _, b in ipairs({
						{ Vector3.new(t.X, 0.4, 0.6), CFrame.new(0, 0, t.Z / 2) },
						{ Vector3.new(t.X, 0.4, 0.6), CFrame.new(0, 0, -t.Z / 2) },
						{ Vector3.new(0.6, 0.4, t.Z), CFrame.new(t.X / 2, 0, 0) },
						{ Vector3.new(0.6, 0.4, t.Z), CFrame.new(-t.X / 2, 0, 0) },
					}) do
						deco(bloc("CadreVerriere", b[1], cf * b[2], p.Color, p.Material, puits)).CastShadow = false
					end
					p:Destroy()
				end
			end
		end
	end
end

---------------------------------------------------------------------
-- ⚡ OPTIMISATION (une fois tout le décor posé, y compris FinitionsMall)
---------------------------------------------------------------------
task.wait(3)
-- 1) Pas d'ombres pour les petits objets / le verre, et plus d'événements « toucher »
--    (aucun script n'utilise Touched sur la carte : chaque contact coûtait pour rien)
local n = 0
for _, d in ipairs(carte:GetDescendants()) do
	if d:IsA("BasePart") then
		d.CanTouch = false
		local s = d.Size
		if d.CastShadow and (math.max(s.X, s.Y, s.Z) < 5 or d.Transparency > 0.5 or d.Material == Enum.Material.Neon) then
			d.CastShadow = false
		end
		n += 1
		if n % 1500 == 0 then
			task.wait()
		end
	end
end
-- 2) Fusion des lignes répétées (carrelage, parking) : 1 objet au lieu de dizaines
local GeometryService = game:GetService("GeometryService")
local function fusionner(pieces: { BasePart }, nom: string)
	if #pieces < 2 then
		return
	end
	local ok, resultats = pcall(function()
		return GeometryService:UnionAsync(pieces[1], { table.unpack(pieces, 2) }, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = false,
		})
	end)
	if ok and resultats and resultats[1] then
		local union = resultats[1]
		union.Name = nom
		union.Anchored = true
		union.CanCollide = false
		union.CanQuery = false
		union.CanTouch = false
		union.CastShadow = false
		union.UsePartColor = true
		union.Color = pieces[1].Color
		union.Parent = pieces[1].Parent
		for _, p in ipairs(pieces) do
			p:Destroy()
		end
	end
end
local joints = carte:FindFirstChild("JointsCarrelage")
if joints then
	local enX, enZ = {}, {}
	for _, j in ipairs(joints:GetChildren()) do
		if j:IsA("BasePart") then
			table.insert(if j.Size.X < 1 then enX else enZ, j)
		end
	end
	fusionner(enX, "JointsX") -- (les lignes d'un même sens ne se croisent pas : fusion simple)
	fusionner(enZ, "JointsZ")
end
local exterieur = carte:FindFirstChild("Exterieur")
if exterieur then
	local lignes = {}
	for _, l in ipairs(exterieur:GetChildren()) do
		if l:IsA("BasePart") and l.Name == "LigneParking" then
			table.insert(lignes, l)
		end
	end
	fusionner(lignes, "LignesParking")
end
carte:SetAttribute("CarteVivantePrete", true)
