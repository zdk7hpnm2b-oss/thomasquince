-- MAISON EN DESCENTE : prototype n°1
-- Où le coller : ServerScriptService > Script (remplacer tout le contenu)
-- Le script fabrique tout seul la colline, la maison, les obstacles et les boutons.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local PhysicsService = game:GetService("PhysicsService")
local Lighting = game:GetService("Lighting")

---------------------------------------------------------------
-- RÉGLAGES : tu peux changer ces nombres
---------------------------------------------------------------
local LONGUEUR = 4000          -- longueur de la colline
local LARGEUR = 110            -- largeur de la colline
local PENTE = 14               -- pente, en degrés
local VITESSE_DEPART = 55      -- vitesse au niveau 1
local VITESSE_PAR_NIVEAU = 8   -- vitesse gagnée par niveau
local VITESSE_COTE = 38        -- vitesse pour tourner
local MORCEAUX_PERDUS = 6      -- morceaux perdus par choc au niveau 1
local ESPACE_OBSTACLES = 45    -- plus petit = plus d'obstacles
local PRIX_DEPART = 100        -- prix de la première amélioration
local BONUS_ARRIVEE = 1000     -- argent gagné en bas de la colline
local NIVEAU_MAX = 15

---------------------------------------------------------------
-- DÉCOR
---------------------------------------------------------------
local HAUTEUR = 1100
local HAUT = CFrame.new(0, HAUTEUR, 0) * CFrame.Angles(-math.rad(PENTE), 0, 0)
local DEPART = CFrame.new(0, HAUTEUR + 4, 45)

local function surColline(x, h, distance)
	return HAUT * CFrame.new(x, h, -distance)
end

local monde = Instance.new("Folder")
monde.Name = "Monde"
monde.Parent = workspace

local function bloc(parent, taille, cframe, couleur, matiere)
	local p = Instance.new("Part")
	p.Size = taille
	p.CFrame = cframe
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end

for _, objet in workspace:GetDescendants() do
	if objet:IsA("SpawnLocation") then
		objet:Destroy()
	end
end

local GLISSANT = PhysicalProperties.new(0.7, 0, 0, 100, 100)
local couleursZones = {
	Color3.fromRGB(105, 190, 90),  -- herbe
	Color3.fromRGB(235, 205, 125), -- sable
	Color3.fromRGB(240, 245, 255), -- neige
	Color3.fromRGB(95, 75, 85),    -- volcan
}

local SEGMENT = 500
for i = 1, math.ceil(LONGUEUR / SEGMENT) do
	local milieu = (i - 0.5) * SEGMENT
	local couleur = couleursZones[math.min(#couleursZones, math.ceil(i / 2))]
	local sol = bloc(monde, Vector3.new(LARGEUR, 4, SEGMENT), surColline(0, -2, milieu), couleur)
	sol.CustomPhysicalProperties = GLISSANT
	for _, cote in { -1, 1 } do
		local mur = bloc(monde, Vector3.new(4, 24, SEGMENT), surColline(cote * (LARGEUR / 2 + 2), 10, milieu), couleur:Lerp(Color3.new(0, 0, 0), 0.25))
		mur.CustomPhysicalProperties = GLISSANT
	end
end

-- Panneaux de distance
for d = 500, LONGUEUR, 500 do
	local panneau = bloc(monde, Vector3.new(LARGEUR, 8, 2), surColline(0, 42, d), Color3.fromRGB(255, 200, 40))
	panneau.CanCollide = false
	local ecran = Instance.new("SurfaceGui")
	ecran.Face = Enum.NormalId.Back
	ecran.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	ecran.PixelsPerStud = 20
	ecran.Parent = panneau
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.TextScaled = true
	texte.Font = Enum.Font.FredokaOne
	texte.Text = if d == LONGUEUR then "ARRIVÉE" else d .. " m"
	texte.Parent = ecran
end

-- Plateforme de départ
local plateforme = bloc(monde, Vector3.new(LARGEUR, 4, 80), CFrame.new(0, HAUTEUR - 2, 40), Color3.fromRGB(120, 125, 140))
plateforme.Name = "Plateforme"
for _, cote in { -1, 1 } do
	bloc(monde, Vector3.new(4, 24, 80), CFrame.new(cote * (LARGEUR / 2 + 2), HAUTEUR + 10, 40), Color3.fromRGB(80, 85, 100))
end
bloc(monde, Vector3.new(LARGEUR, 24, 4), CFrame.new(0, HAUTEUR + 10, 82), Color3.fromRGB(80, 85, 100))

-- Plateforme d'arrivée
local basCF = surColline(0, 0, LONGUEUR)
bloc(monde, Vector3.new(LARGEUR, 4, 200), CFrame.new(0, basCF.Position.Y - 2, basCF.Position.Z - 100), Color3.fromRGB(255, 200, 40))

local spawnPoint = Instance.new("SpawnLocation")
spawnPoint.Size = Vector3.new(14, 1, 14)
spawnPoint.CFrame = CFrame.new(0, HAUTEUR + 0.5, 45)
spawnPoint.Anchored = true
spawnPoint.Neutral = true
spawnPoint.Color = Color3.fromRGB(90, 170, 255)
spawnPoint.Parent = monde

Lighting.ClockTime = 14

-- Un bouton au sol : le joueur s'approche et appuie
local function bouton(x, z, couleur, titre, action)
	local socle = bloc(monde, Vector3.new(10, 2, 10), CFrame.new(x, HAUTEUR + 1, z), couleur, Enum.Material.Neon)
	local affiche = Instance.new("BillboardGui")
	affiche.Size = UDim2.fromOffset(220, 50)
	affiche.StudsOffset = Vector3.new(0, 7, 0)
	affiche.AlwaysOnTop = true
	affiche.MaxDistance = 150
	affiche.Parent = socle
	local texte = Instance.new("TextLabel")
	texte.Size = UDim2.fromScale(1, 1)
	texte.BackgroundTransparency = 1
	texte.TextScaled = true
	texte.TextColor3 = Color3.new(1, 1, 1)
	texte.TextStrokeTransparency = 0
	texte.Font = Enum.Font.FredokaOne
	texte.Text = titre
	texte.Parent = affiche
	local invite = Instance.new("ProximityPrompt")
	invite.ActionText = action
	invite.ObjectText = titre
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = socle
	return invite
end

local boutonLancer = bouton(0, 14, Color3.fromRGB(255, 70, 70), "LANCER MA MAISON", "Lancer")
local boutonSolide = bouton(-35, 40, Color3.fromRGB(70, 200, 110), "PLUS SOLIDE", "Acheter")
local boutonVitesse = bouton(35, 40, Color3.fromRGB(80, 140, 255), "PLUS RAPIDE", "Acheter")

---------------------------------------------------------------
-- JOUEURS : argent, niveaux, sauvegarde
---------------------------------------------------------------
local donnees = {}  -- donnees[joueur]
local descentes = {} -- descentes[modele de maison]

local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("MaisonEnDescente_v1")
end)

local function prix(niveau)
	return math.floor(PRIX_DEPART * 1.6 ^ (niveau - 1))
end

local function textePrix(niveau)
	return if niveau >= NIVEAU_MAX then "MAX" else prix(niveau) .. " $"
end

local function rafraichir(joueur)
	local d = donnees[joueur]
	if not d then return end
	d.argentStat.Value = d.argent
	d.recordStat.Value = d.record
	d.infos.Text = string.format(
		"%d $   |   Solidité niv. %d (suivant : %s)   |   Vitesse niv. %d (suivant : %s)",
		d.argent, d.solide, textePrix(d.solide), d.vitesse, textePrix(d.vitesse)
	)
end

local function message(joueur, texte, duree)
	local d = donnees[joueur]
	if not d then return end
	d.message.Text = texte
	if duree then
		task.delay(duree, function()
			if d.message.Text == texte then
				d.message.Text = ""
			end
		end)
	end
end

local function etiquette(parent, position, taille)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.Position = position
	t.Size = taille
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Font = Enum.Font.FredokaOne
	t.Text = ""
	t.Parent = parent
	return t
end

local function arrivee(joueur)
	if donnees[joueur] then return end

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local argentStat = Instance.new("IntValue")
	argentStat.Name = "Argent"
	argentStat.Parent = stats
	local recordStat = Instance.new("IntValue")
	recordStat.Name = "Record"
	recordStat.Parent = stats
	stats.Parent = joueur

	local gui = Instance.new("ScreenGui")
	gui.Name = "Infos"
	gui.ResetOnSpawn = false
	local infos = etiquette(gui, UDim2.new(0.5, 0, 1, -40), UDim2.new(0.8, 0, 0, 28))
	local titre = etiquette(gui, UDim2.new(0.5, 0, 0.12, 0), UDim2.new(0.7, 0, 0, 50))
	gui.Parent = joueur:WaitForChild("PlayerGui")

	local d = {
		argent = 0, record = 0, solide = 1, vitesse = 1,
		argentStat = argentStat, recordStat = recordStat,
		infos = infos, message = titre,
		peutSauver = false,
	}
	donnees[joueur] = d

	if okStore then
		local ok, sauvegarde = pcall(function()
			return magasin:GetAsync("j_" .. joueur.UserId)
		end)
		-- Si la lecture échoue, on ne sauvegarde pas : on n'écrase jamais une vraie partie.
		d.peutSauver = ok
		if ok and sauvegarde then
			d.argent += sauvegarde.argent or 0
			d.record = math.max(d.record, sauvegarde.record or 0)
			d.solide = math.max(d.solide, sauvegarde.solide or 1)
			d.vitesse = math.max(d.vitesse, sauvegarde.vitesse or 1)
		end
	end
	rafraichir(joueur)
	message(joueur, "Va sur le bouton rouge et lance ta maison !", 8)
end

local function sauver(joueur)
	local d = donnees[joueur]
	if not (d and d.peutSauver) then return end
	pcall(function()
		magasin:SetAsync("j_" .. joueur.UserId, {
			argent = d.argent, record = d.record, solide = d.solide, vitesse = d.vitesse,
		})
	end)
end

local function acheter(joueur, cle)
	local d = donnees[joueur]
	if not d then return end
	if d[cle] >= NIVEAU_MAX then
		message(joueur, "Niveau maximum !", 2)
		return
	end
	local cout = prix(d[cle])
	if d.argent < cout then
		message(joueur, "Il te manque " .. (cout - d.argent) .. " $", 2)
		return
	end
	d.argent -= cout
	d[cle] += 1
	message(joueur, "Amélioré ! Niveau " .. d[cle], 2)
	rafraichir(joueur)
end

boutonSolide.Triggered:Connect(function(joueur) acheter(joueur, "solide") end)
boutonVitesse.Triggered:Connect(function(joueur) acheter(joueur, "vitesse") end)

---------------------------------------------------------------
-- LA MAISON
---------------------------------------------------------------
PhysicsService:RegisterCollisionGroup("Maisons")
PhysicsService:CollisionGroupSetCollidable("Maisons", "Maisons", false)

local function construireMaison(cframe)
	local maison = Instance.new("Model")
	maison.Name = "Maison"

	local function piece(taille, decalage, couleur, matiere)
		local p = bloc(maison, taille, cframe * decalage, couleur, matiere)
		p.CollisionGroup = "Maisons"
		return p
	end

	local socle = piece(Vector3.new(16, 2, 18), CFrame.new(0, 1, 0), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
	socle.Name = "Socle"
	socle.CustomPhysicalProperties = GLISSANT
	maison.PrimaryPart = socle

	local function souder(p)
		p.Massless = true
		p.CanCollide = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = socle
		w.Part1 = p
		w.Parent = p
	end

	-- La cheminée ne casse jamais : le joueur est assis dessus
	souder(piece(Vector3.new(3, 15, 3), CFrame.new(0, 9.5, 0), Color3.fromRGB(150, 60, 50), Enum.Material.Brick))
	local siege = Instance.new("VehicleSeat")
	siege.Size = Vector3.new(3, 1, 3)
	siege.CFrame = cframe * CFrame.new(0, 17.5, 0)
	siege.Color = Color3.fromRGB(60, 60, 60)
	siege.HeadsUpDisplay = false
	siege.Anchored = true
	siege.CollisionGroup = "Maisons"
	siege.Parent = maison
	souder(siege)

	local morceaux = {}
	local function morceau(taille, decalage, couleur, matiere)
		local p = piece(taille, decalage, couleur, matiere)
		souder(p)
		table.insert(morceaux, p)
	end

	local mur = Color3.fromRGB(255, 235, 200)
	local vitre = Color3.fromRGB(120, 210, 255)
	for etage = 0, 1 do
		local y = 4 + etage * 4
		for i = -1, 1 do
			local couleur = if etage == 1 and i ~= 0 then vitre else mur
			morceau(Vector3.new(5, 4, 1), CFrame.new(i * 5, y, -8), couleur)
			morceau(Vector3.new(5, 4, 1), CFrame.new(i * 5, y, 8), couleur)
			morceau(Vector3.new(1, 4, 5), CFrame.new(-7.5, y, i * 5), couleur)
			morceau(Vector3.new(1, 4, 5), CFrame.new(7.5, y, i * 5), couleur)
		end
	end
	-- Toit
	for _, cote in { -1, 1 } do
		for _, z in { -5, 5 } do
			morceau(Vector3.new(11, 1, 10), CFrame.new(cote * 4.6, 12.6, z) * CFrame.Angles(0, 0, -cote * math.rad(30)), Color3.fromRGB(220, 70, 60))
		end
	end

	maison.Parent = workspace
	return maison, socle, siege, morceaux
end

local function arracher(morceau, vitesse)
	local soudure = morceau:FindFirstChildOfClass("WeldConstraint")
	if soudure then soudure:Destroy() end
	morceau.Parent = workspace
	morceau.Massless = false
	morceau.CanCollide = true
	morceau.AssemblyLinearVelocity = vitesse * 0.6 + Vector3.new(math.random(-45, 45), math.random(35, 75), math.random(0, 30))
	morceau.AssemblyAngularVelocity = Vector3.new(math.random(-12, 12), math.random(-12, 12), math.random(-12, 12))
	Debris:AddItem(morceau, 4)
end

---------------------------------------------------------------
-- UNE DESCENTE
---------------------------------------------------------------
local function terminer(descente, raison)
	if descente.finie then return end
	descente.finie = true
	descentes[descente.maison] = nil

	local joueur = descente.joueur
	local d = donnees[joueur]
	if d then
		d.enDescente = false
		local distance = math.floor(descente.distance)
		local gain = math.floor(distance / 5)
		if raison == "arrivee" then
			gain += BONUS_ARRIVEE
		end
		local nouveauRecord = distance > d.record
		d.argent += gain
		d.record = math.max(d.record, distance)
		rafraichir(joueur)
		local debut = if raison == "arrivee" then "INCROYABLE, TU ES ARRIVÉ ! " elseif raison == "detruite" then "MAISON DÉTRUITE ! " else ""
		message(joueur, debut .. distance .. " m  =  +" .. gain .. " $" .. (if nouveauRecord then "  RECORD !" else ""), 6)
	end

	task.wait(1.5)
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if humain then
		humain.Sit = false
	end
	descente.maison:Destroy()
	if humain and humain.Health > 0 then
		task.wait(0.1)
		pcall(function() joueur:RequestStreamAroundAsync(DEPART.Position, 3) end)
		perso:PivotTo(DEPART)
	end
end

local function toucher(descente, position)
	if descente.finie or os.clock() - descente.dernierChoc < 0.35 then return false end
	descente.dernierChoc = os.clock()
	descente.elan = 0.55

	local morceaux = descente.morceaux
	table.sort(morceaux, function(a, b)
		return (a.Position - position).Magnitude < (b.Position - position).Magnitude
	end)
	local vitesse = descente.socle.AssemblyLinearVelocity
	for _ = 1, math.min(descente.perte, #morceaux) do
		arracher(table.remove(morceaux, 1), vitesse)
	end
	if #morceaux == 0 then
		task.spawn(terminer, descente, "detruite")
	end
	return true
end

local function lancer(joueur)
	local d = donnees[joueur]
	local perso = joueur.Character
	local humain = perso and perso:FindFirstChildOfClass("Humanoid")
	if not d or d.enDescente or not humain or humain.Health <= 0 then return end
	d.enDescente = true

	local maison, socle, siege, morceaux = construireMaison(surColline(math.random(-30, 30), 0.2, 25))
	local vitesseMax = VITESSE_DEPART + (d.vitesse - 1) * VITESSE_PAR_NIVEAU
	local descente = {
		joueur = joueur, maison = maison, socle = socle, morceaux = morceaux,
		perte = math.ceil(MORCEAUX_PERDUS / (1 + 0.35 * (d.solide - 1))),
		distance = 0, dernierChoc = 0, elan = 0.3, finie = false,
	}
	descentes[maison] = descente

	siege:Sit(humain)
	message(joueur, "3")
	task.wait(0.7)
	message(joueur, "2")
	task.wait(0.7)
	message(joueur, "1")
	task.wait(0.7)
	if siege.Occupant ~= humain then
		terminer(descente, "tombe")
		return
	end

	local attache = Instance.new("Attachment")
	attache.Parent = socle
	local moteur = Instance.new("LinearVelocity")
	moteur.Attachment0 = attache
	moteur.RelativeTo = Enum.ActuatorRelativeTo.World
	moteur.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	moteur.PrimaryTangentAxis = HAUT.RightVector
	moteur.SecondaryTangentAxis = HAUT.LookVector
	moteur.MaxForce = 1e6
	moteur.Parent = socle
	local equilibre = Instance.new("AlignOrientation")
	equilibre.Mode = Enum.OrientationAlignmentMode.OneAttachment
	equilibre.Attachment0 = attache
	equilibre.MaxTorque = 1e8
	equilibre.Responsiveness = 15
	equilibre.CFrame = HAUT.Rotation
	equilibre.Parent = socle

	for _, p in maison:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	pcall(function() socle:SetNetworkOwner(joueur) end)
	message(joueur, "C'EST PARTI ! Évite les obstacles !", 2)

	local debut = os.clock()
	while not descente.finie do
		local dt = task.wait(0.05)
		if descente.finie then break end
		if not joueur.Parent or siege.Occupant ~= humain or humain.Health <= 0 then
			terminer(descente, "tombe")
			break
		end
		descente.elan = math.min(1, descente.elan + dt * 0.5)
		local direction = siege.SteerFloat
		moteur.PlaneVelocity = Vector2.new(direction * VITESSE_COTE, vitesseMax * descente.elan)
		equilibre.CFrame = HAUT.Rotation * CFrame.Angles(0, -direction * 0.3, 0)

		local place = HAUT:PointToObjectSpace(socle.Position)
		descente.distance = math.clamp(-place.Z - 25, descente.distance, LONGUEUR)
		if os.clock() - debut > 2 and os.clock() - descente.dernierChoc > 1 then
			d.message.Text = math.floor(descente.distance) .. " m"
		end
		if -place.Z >= LONGUEUR then
			descente.distance = LONGUEUR
			terminer(descente, "arrivee")
		elseif place.Y < -40 or os.clock() - debut > 240 then
			terminer(descente, "tombe")
		end
	end
end

boutonLancer.Triggered:Connect(lancer)

---------------------------------------------------------------
-- OBSTACLES
---------------------------------------------------------------
local function creerObstacle(x, distance)
	local obstacle = Instance.new("Model")
	obstacle.Name = "Obstacle"
	local visuels = {}
	local function visuel(taille, h, couleur, forme)
		local p = bloc(obstacle, taille, surColline(x, h, distance), couleur)
		if forme then p.Shape = forme end
		p.CanCollide = false
		p.CanTouch = false
		table.insert(visuels, p)
	end

	local genre = math.random(1, 3)
	if genre == 1 then -- arbre
		visuel(Vector3.new(3, 12, 3), 6, Color3.fromRGB(110, 75, 45))
		visuel(Vector3.new(11, 11, 11), 15, Color3.fromRGB(50, 140, 60), Enum.PartType.Ball)
	elseif genre == 2 then -- rocher
		visuel(Vector3.new(11, 11, 11), 3, Color3.fromRGB(130, 130, 135), Enum.PartType.Ball)
	else -- voiture
		visuel(Vector3.new(8, 4, 14), 3, Color3.fromHSV(math.random(), 0.8, 0.95))
		visuel(Vector3.new(7, 3, 7), 6.5, Color3.fromRGB(40, 45, 55))
	end

	local zone = bloc(obstacle, Vector3.new(8, 14, 8), surColline(x, 7, distance), Color3.new(1, 0, 0))
	zone.Transparency = 1
	zone.CanCollide = false
	obstacle.Parent = monde

	local actif = true
	zone.Touched:Connect(function(autre)
		local descente = actif and descentes[autre.Parent]
		if not descente or not toucher(descente, zone.Position) then return end
		actif = false
		for _, v in visuels do
			local vole = v:Clone()
			vole.Anchored = false
			vole.Parent = workspace
			vole.AssemblyLinearVelocity = Vector3.new(math.random(-60, 60), math.random(70, 110), -math.random(60, 110))
			vole.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), math.random(-15, 15))
			Debris:AddItem(vole, 3)
			v.Transparency = 1
		end
		task.delay(6, function()
			for _, v in visuels do
				v.Transparency = 0
			end
			actif = true
		end)
	end)
end

for distance = 200, LONGUEUR - 100, ESPACE_OBSTACLES do
	-- Plus on descend, plus il y a d'obstacles, mais il reste toujours un passage.
	local nombre = 1 + math.floor(distance / 1400)
	local voies = { -44, -22, 0, 22, 44 }
	for _ = 1, nombre do
		local voie = table.remove(voies, math.random(1, #voies))
		creerObstacle(voie + math.random(-4, 4), distance + math.random(-8, 8))
	end
end

---------------------------------------------------------------
-- DÉMARRAGE
---------------------------------------------------------------
Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(function(joueur)
	sauver(joueur)
	donnees[joueur] = nil
end)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
	task.spawn(function() joueur:LoadCharacter() end)
end

-- Un joueur qui tombe à pied dans la colline est ramené en haut
task.spawn(function()
	while true do
		task.wait(1)
		for joueur, d in donnees do
			local perso = joueur.Character
			if perso and not d.enDescente and perso:GetPivot().Position.Y < HAUTEUR - 25 then
				perso:PivotTo(DEPART)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for joueur in donnees do
			sauver(joueur)
		end
	end
end)

game:BindToClose(function()
	for joueur in donnees do
		sauver(joueur)
	end
end)
