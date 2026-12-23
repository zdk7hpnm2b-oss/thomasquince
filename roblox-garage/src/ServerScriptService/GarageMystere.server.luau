-- GARAGE MYSTÈRE : prototype n°1
-- Où le coller : ServerScriptService > Script (remplacer tout le contenu)
-- Le script fabrique tout seul les garages, les voitures, la boue et les boutons.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

---------------------------------------------------------------
-- RÉGLAGES : tu peux changer ces nombres
---------------------------------------------------------------
-- chance : plus le nombre est grand, plus la voiture est fréquente
-- vente : argent si on la vend / revenu : argent par seconde si on l'expose
local VOITURES = {
	{ nom = "Épave rouillée",   rarete = "Commune",    chance = 300, vente = 25,    revenu = 1,   forme = "citadine",  couleur = { 140, 85, 55 } },
	{ nom = "Citadine",         rarete = "Commune",    chance = 240, vente = 40,    revenu = 2,   forme = "citadine",  couleur = { 90, 170, 235 } },
	{ nom = "Camionnette",      rarete = "Commune",    chance = 160, vente = 65,    revenu = 3,   forme = "camion",    couleur = { 235, 235, 235 } },
	{ nom = "Taxi",             rarete = "Peu commune", chance = 110, vente = 110,  revenu = 5,   forme = "taxi",      couleur = { 255, 200, 30 } },
	{ nom = "Voiture de police", rarete = "Rare",      chance = 75,  vente = 200,   revenu = 9,   forme = "police",    couleur = { 30, 45, 90 } },
	{ nom = "Voiture de sport", rarete = "Rare",       chance = 50,  vente = 400,   revenu = 16,  forme = "sport",     couleur = { 225, 40, 40 } },
	{ nom = "Limousine",        rarete = "Épique",     chance = 30,  vente = 800,   revenu = 30,  forme = "limousine", couleur = { 25, 25, 30 } },
	{ nom = "Supercar",         rarete = "Légendaire", chance = 18,  vente = 1800,  revenu = 60,  forme = "sport",     couleur = { 130, 60, 255 } },
	{ nom = "Voiture de glace", rarete = "Mythique",   chance = 6,   vente = 6000,  revenu = 180, forme = "sport",     couleur = { 150, 235, 255 }, matiere = Enum.Material.Ice },
	{ nom = "Voiture en or",    rarete = "SECRÈTE",    chance = 1,   vente = 30000, revenu = 800, forme = "limousine", couleur = { 255, 205, 50 }, matiere = Enum.Material.Metal },
}
local PREMIERE_VOITURE = 5 -- la toute première voiture d'un nouveau joueur (5 = police)

local EPONGES = {
	{ nom = "Petite éponge", rayon = 0.5, prix = 0 },
	{ nom = "Grosse éponge", rayon = 3.4, prix = 250 },
	{ nom = "Jet d'eau",     rayon = 5.5, prix = 2500 },
}
local PLACES_DEPART, PLACES_MAX = 3, 10
local PRIX_PLACE, HAUSSE_PLACE = 150, 2.1
local PRIX_LAVEUR, HAUSSE_LAVEUR, LAVEUR_MAX = 400, 1.8, 10
local ATTENTE_VOITURE = 1.5 -- secondes avant la voiture suivante
local NOMBRE_GARAGES = 8    -- à la publication, mets aussi 8 joueurs maximum par serveur

local COULEUR_RARETE = {
	["Commune"] = Color3.fromRGB(230, 230, 230),
	["Peu commune"] = Color3.fromRGB(120, 230, 120),
	["Rare"] = Color3.fromRGB(90, 170, 255),
	["Épique"] = Color3.fromRGB(200, 110, 255),
	["Légendaire"] = Color3.fromRGB(255, 170, 40),
	["Mythique"] = Color3.fromRGB(110, 245, 255),
	["SECRÈTE"] = Color3.fromRGB(255, 230, 60),
}

---------------------------------------------------------------
-- OUTILS
---------------------------------------------------------------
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

local function ecrire(parent, texte)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Font = Enum.Font.FredokaOne
	t.Text = texte
	t.Parent = parent
	return t
end

local function affiche(parent, largeur, hauteur, decalage, distance)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(largeur, hauteur)
	b.StudsOffsetWorldSpace = Vector3.new(0, decalage, 0)
	b.MaxDistance = distance
	b.AlwaysOnTop = true
	b.Parent = parent
	return ecrire(b, "")
end

local function invite(parent, action, objet, touche)
	local i = Instance.new("ProximityPrompt")
	i.ActionText = action
	i.ObjectText = objet
	i.KeyboardKeyCode = touche or Enum.KeyCode.E
	i.MaxActivationDistance = 13
	i.RequiresLineOfSight = false
	i.Parent = parent
	return i
end

---------------------------------------------------------------
-- VOITURES
---------------------------------------------------------------
local function construireVoiture(parent, numero, sol)
	local infos = VOITURES[numero]
	local couleur = Color3.fromRGB(infos.couleur[1], infos.couleur[2], infos.couleur[3])
	local matiere = infos.matiere or Enum.Material.SmoothPlastic
	local vitre = Color3.fromRGB(45, 60, 80)
	local modele = Instance.new("Model")
	modele.Name = infos.nom

	local function piece(x, y, z, dx, dy, dz, c, m)
		return bloc(modele, Vector3.new(x, y, z), sol * CFrame.new(dx, dy, dz), c, m)
	end

	local forme = infos.forme
	local longueur = if forme == "limousine" then 15 elseif forme == "citadine" then 11 else 13.5
	local basse = forme == "sport"
	local hautCaisse = if basse then 1.8 else 2.4
	local caisse = piece(7, hautCaisse, longueur, 0, 1 + hautCaisse / 2, 0, couleur, matiere)
	modele.PrimaryPart = caisse
	local dessus = 1 + hautCaisse

	if forme == "camion" then
		piece(6.6, 2.2, 4, 0, dessus + 1.1, 3.8, vitre)
		piece(7, 2.6, 8.5, 0, dessus + 1.3, -2.5, couleur, matiere)
	else
		local h = if basse then 1.3 else 1.9
		local long = if forme == "limousine" then 10 else 6
		piece(6, h, long, 0, dessus + h / 2, -0.8, vitre)
		piece(6.2, 0.3, long - 1, 0, dessus + h + 0.15, -0.8, couleur, matiere)
		if forme == "taxi" then
			piece(2.4, 0.7, 1, 0, dessus + h + 0.65, -0.8, Color3.new(1, 1, 1), Enum.Material.Neon)
		elseif forme == "police" then
			piece(1.8, 0.6, 1, -1, dessus + h + 0.6, -0.8, Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
			piece(1.8, 0.6, 1, 1, dessus + h + 0.6, -0.8, Color3.fromRGB(50, 90, 255), Enum.Material.Neon)
			piece(7.1, 1.2, 4, 0, 2.4, 0, Color3.new(1, 1, 1))
		elseif basse then
			piece(6.8, 0.3, 1.4, 0, dessus + 1.3, -longueur / 2 + 0.8, Color3.fromRGB(25, 25, 25))
			piece(0.4, 1.2, 0.6, -2.5, dessus + 0.6, -longueur / 2 + 0.8, Color3.fromRGB(25, 25, 25))
			piece(0.4, 1.2, 0.6, 2.5, dessus + 0.6, -longueur / 2 + 0.8, Color3.fromRGB(25, 25, 25))
		end
	end
	for _, cote in { -1, 1 } do
		piece(1.2, 0.6, 0.3, cote * 2.5, 2.2, longueur / 2 + 0.1, Color3.fromRGB(255, 250, 200), Enum.Material.Neon)
		piece(1.2, 0.5, 0.3, cote * 2.5, 2.2, -longueur / 2 - 0.1, Color3.fromRGB(255, 30, 30), Enum.Material.Neon)
		for _, bout in { -1, 1 } do
			local roue = piece(1, 2.4, 2.4, cote * 3.4, 1.2, bout * (longueur / 2 - 2.4), Color3.fromRGB(30, 30, 30))
			roue.Shape = Enum.PartType.Cylinder
		end
	end
	modele.Parent = parent
	return modele
end

local totalChances = 0
for _, v in VOITURES do
	totalChances += v.chance
end

local function tirerVoiture()
	local tirage = math.random() * totalChances
	for numero, v in VOITURES do
		tirage -= v.chance
		if tirage < 0 then
			return numero
		end
	end
	return 1
end

---------------------------------------------------------------
-- LES GARAGES
---------------------------------------------------------------
for _, objet in workspace:GetDescendants() do
	if objet:IsA("SpawnLocation") then
		objet:Destroy()
	end
end
Lighting.ClockTime = 14
bloc(monde, Vector3.new(560, 1, 420), CFrame.new(0, -0.3, 0), Color3.fromRGB(110, 185, 95))
bloc(monde, Vector3.new(560, 1, 26), CFrame.new(0, -0.1, 0), Color3.fromRGB(75, 75, 85))

local garages = {}

local function creerGarage(centre)
	local g = { centre = centre, places = {} }
	local dossier = Instance.new("Folder")
	dossier.Name = "Garage"
	dossier.Parent = monde
	local contenu = Instance.new("Folder") -- tout ce qui disparaît quand le joueur part
	contenu.Name = "Contenu"
	contenu.Parent = dossier
	g.contenu = contenu

	local function fixe(taille, x, y, z, couleur, matiere)
		return bloc(dossier, taille, centre * CFrame.new(x, y, z), couleur, matiere)
	end
	local mur = Color3.fromRGB(70, 110, 170)
	fixe(Vector3.new(78, 1, 92), 0, -0.5, 0, Color3.fromRGB(185, 190, 200))
	local fond = fixe(Vector3.new(78, 14, 2), 0, 7, -46, mur)
	fixe(Vector3.new(2, 14, 92), -39, 7, 0, mur)
	fixe(Vector3.new(2, 14, 92), 39, 7, 0, mur)
	g.enseigne = affiche(fond, 420, 60, 11, 300)
	g.enseigne.Text = "GARAGE LIBRE"

	-- Zone de lavage
	local zone = fixe(Vector3.new(14, 0.2, 21), 0, 0.1, 14, Color3.fromRGB(90, 200, 255))
	g.lavage = centre * CFrame.new(0, 0.2, 14)
	g.panneau = affiche(zone, 320, 70, 12, 120)

	-- Places d'exposition
	for i = 1, PLACES_MAX do
		local colonne = (i - 1) % 5
		local rangee = math.floor((i - 1) / 5)
		local x, z = -28 + colonne * 14, -16 - rangee * 18
		local sol = fixe(Vector3.new(10, 0.2, 16.5), x, 0.1, z, Color3.fromRGB(120, 120, 130))
		g.places[i] = { sol = sol, cframe = centre * CFrame.new(x, 0.2, z), texte = affiche(sol, 150, 40, 8, 60) }
	end

	-- Boutons d'achat
	local function achat(x, z, couleur)
		local socle = fixe(Vector3.new(7, 1.5, 7), x, 0.75, z, couleur, Enum.Material.Neon)
		return invite(socle, "Acheter", ""), affiche(socle, 210, 60, 6, 80)
	end
	g.achatEponge, g.texteEponge = achat(-30, 28, Color3.fromRGB(255, 210, 60))
	g.achatPlace, g.textePlace = achat(-30, 10, Color3.fromRGB(80, 210, 120))
	g.achatLaveur, g.texteLaveur = achat(30, 19, Color3.fromRGB(255, 120, 90))

	local apparition = Instance.new("SpawnLocation")
	apparition.Size = Vector3.new(8, 0.4, 8)
	apparition.CFrame = centre * CFrame.new(0, 0.2, 38)
	apparition.Anchored = true
	apparition.Neutral = true
	apparition.Color = Color3.fromRGB(240, 240, 255)
	apparition.Parent = dossier
	g.apparition = apparition
	return g
end

for i = 1, NOMBRE_GARAGES do
	local colonne = math.floor((i - 1) / 2)
	local x = -135 + colonne * 90
	if i % 2 == 1 then
		garages[i] = creerGarage(CFrame.new(x, 1, -64))
	else
		garages[i] = creerGarage(CFrame.new(x, 1, 64) * CFrame.Angles(0, math.pi, 0))
	end
end

---------------------------------------------------------------
-- JOUEURS
---------------------------------------------------------------
local donnees = {} -- donnees[joueur]

local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("GarageMystere_v1")
end)

local function prixPlace(d) return math.floor(PRIX_PLACE * HAUSSE_PLACE ^ (d.places - PLACES_DEPART)) end
local function prixLaveur(d) return math.floor(PRIX_LAVEUR * HAUSSE_LAVEUR ^ d.laveur) end

local function revenu(d)
	local total = 0
	for _, numero in d.exposees do
		total += VOITURES[numero].revenu
	end
	return total
end

local function nombreDecouvertes(d)
	local n = 0
	for _ in d.album do n += 1 end
	return n
end

local function rafraichir(joueur)
	local d = donnees[joueur]
	if not d then return end
	local g = d.garage
	d.argentStat.Value = d.argent
	d.albumStat.Value = nombreDecouvertes(d)
	d.infos.Text = string.format("%d $    +%d $/s    Voitures découvertes : %d/%d", d.argent, revenu(d), nombreDecouvertes(d), #VOITURES)

	local suivante = EPONGES[d.eponge + 1]
	g.texteEponge.Text = if suivante then suivante.nom .. "\n" .. suivante.prix .. " $" else EPONGES[d.eponge].nom .. "\nMAX"
	g.textePlace.Text = if d.places < PLACES_MAX then "Agrandir (" .. d.places .. " places)\n" .. prixPlace(d) .. " $" else "Garage\nMAX"
	g.texteLaveur.Text = if d.laveur >= LAVEUR_MAX then "Laveur\nMAX"
		elseif d.laveur == 0 then "Embaucher un laveur\n" .. prixLaveur(d) .. " $"
		else "Laveur niv. " .. (d.laveur + 1) .. "\n" .. prixLaveur(d) .. " $"
end

local function message(joueur, texte, duree, couleur)
	local d = donnees[joueur]
	if not d then return end
	d.message.Text = texte
	d.message.TextColor3 = couleur or Color3.new(1, 1, 1)
	task.delay(duree or 3, function()
		if d.message.Text == texte then
			d.message.Text = ""
		end
	end)
end

local function payer(joueur, cout)
	local d = donnees[joueur]
	if d.argent < cout then
		message(joueur, "Il te manque " .. (cout - d.argent) .. " $", 2)
		return false
	end
	d.argent -= cout
	return true
end

---------------------------------------------------------------
-- EXPOSITION
---------------------------------------------------------------
local function afficherPlaces(joueur)
	local d = donnees[joueur]
	for i, place in d.garage.places do
		if i > d.places then
			place.sol.Color = Color3.fromRGB(120, 120, 130)
			place.texte.Text = ""
		else
			place.sol.Color = Color3.fromRGB(80, 210, 120)
			local numero = d.exposees[i]
			place.texte.Text = if numero then "+" .. VOITURES[numero].revenu .. " $/s" else "Libre"
		end
	end
end

local function poserVoiture(joueur, i, numero)
	local d = donnees[joueur]
	d.exposees[i] = numero
	local modele = construireVoiture(d.garage.contenu, numero, d.garage.places[i].cframe)
	local vendre = invite(modele.PrimaryPart, "Vendre " .. VOITURES[numero].vente .. " $", VOITURES[numero].nom)
	vendre.HoldDuration = 0.8
	vendre.MaxActivationDistance = 9
	vendre.Triggered:Connect(function(qui)
		if qui ~= joueur or donnees[joueur] ~= d or d.exposees[i] ~= numero or not modele.Parent then return end
		d.exposees[i] = nil
		d.argent += VOITURES[numero].vente
		modele:Destroy()
		afficherPlaces(joueur)
		rafraichir(joueur)
	end)
end

---------------------------------------------------------------
-- LAVAGE
---------------------------------------------------------------
local nouvelleVoiture

local function reveler(joueur)
	local d = donnees[joueur]
	local v = d.lavage
	v.propre = true
	for _, boue in v.boue do
		boue:Destroy()
	end
	v.boue = {}

	local infos = VOITURES[v.numero]
	local couleur = COULEUR_RARETE[infos.rarete]
	local nouvelle = not d.album[v.numero]
	d.album[v.numero] = true
	d.lavees += 1
	d.garage.panneau.Text = infos.nom .. "\n" .. infos.rarete
	d.garage.panneau.TextColor3 = couleur
	message(joueur, (if nouvelle then "NOUVELLE : " else "") .. infos.nom .. " (" .. infos.rarete .. ") !", 4, couleur)

	local lumiere = Instance.new("Highlight")
	lumiere.FillColor = couleur
	lumiere.FillTransparency = 0.4
	lumiere.OutlineColor = couleur
	lumiere.Parent = v.modele
	Debris:AddItem(lumiere, 1.2)

	if v.numero >= 8 then
		for autre in donnees do
			if autre ~= joueur then
				message(autre, joueur.DisplayName .. " a trouvé : " .. infos.nom .. " !", 5, couleur)
			end
		end
	end

	local vendre = invite(v.modele.PrimaryPart, "Vendre " .. infos.vente .. " $", infos.nom, Enum.KeyCode.E)
	local exposer = invite(v.modele.PrimaryPart, "Exposer +" .. infos.revenu .. " $/s", infos.nom, Enum.KeyCode.F)
	vendre.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	exposer.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	exposer.UIOffset = Vector2.new(0, 80)

	local function finir()
		d.lavage = nil
		v.modele:Destroy()
		afficherPlaces(joueur)
		rafraichir(joueur)
		task.delay(ATTENTE_VOITURE, nouvelleVoiture, joueur, d)
	end
	vendre.Triggered:Connect(function(qui)
		if qui ~= joueur or donnees[joueur] ~= d or d.lavage ~= v then return end
		d.argent += infos.vente
		finir()
	end)
	exposer.Triggered:Connect(function(qui)
		if qui ~= joueur or donnees[joueur] ~= d or d.lavage ~= v then return end
		for i = 1, d.places do
			if not d.exposees[i] then
				poserVoiture(joueur, i, v.numero)
				finir()
				return
			end
		end
		message(joueur, "Garage plein ! Agrandis-le ou vends une voiture.", 3)
	end)
	rafraichir(joueur)
end

-- Enlève la boue autour d'un point
local function frotter(joueur, position, rayon)
	local d = donnees[joueur]
	local v = d and d.lavage
	if not v or v.propre then return end
	for i = #v.boue, 1, -1 do
		local boue = v.boue[i]
		if (boue.Position - position).Magnitude <= rayon then
			table.remove(v.boue, i)
			boue:ClearAllChildren()
			boue.CanQuery = false
			boue.Anchored = false
			boue.AssemblyLinearVelocity = (boue.Position - v.centre).Unit * 14 + Vector3.new(0, 12, 0)
			Debris:AddItem(boue, 0.7)
		end
	end
	d.garage.panneau.Text = "???\n" .. math.floor(100 * (1 - #v.boue / v.total)) .. " % propre"
	if #v.boue <= 3 then
		reveler(joueur)
	end
end

function nouvelleVoiture(joueur, d)
	if donnees[joueur] ~= d or d.lavage then return end
	local g = d.garage
	local numero = if d.lavees == 0 then PREMIERE_VOITURE else tirerVoiture()
	local v = { numero = numero, boue = {}, propre = false, centre = g.lavage.Position + Vector3.new(0, 3, 0) }
	v.modele = construireVoiture(g.contenu, numero, g.lavage)
	d.lavage = v
	g.panneau.TextColor3 = Color3.new(1, 1, 1)
	g.panneau.Text = "???\nFrotte la boue !"

	local function plaque(taille, x, y, z)
		local nuance = math.random(-12, 12)
		local p = bloc(v.modele, taille, g.lavage * CFrame.new(x, y, z), Color3.fromRGB(95 + nuance, 65 + nuance, 38 + nuance), Enum.Material.Mud)
		p.CanCollide = false
		p.CastShadow = false
		local clic = Instance.new("ClickDetector")
		clic.MaxActivationDistance = 28
		clic.Parent = p
		local function passer(qui)
			if qui == joueur and donnees[joueur] == d and d.lavage == v and p.Anchored then
				frotter(joueur, p.Position, EPONGES[d.eponge].rayon)
			end
		end
		clic.MouseHoverEnter:Connect(passer) -- ordinateur : passer la souris
		clic.MouseClick:Connect(passer)      -- téléphone : toucher
		table.insert(v.boue, p)
	end

	-- Une coque de boue qui cache complètement la voiture (9 x 6.6 x 17)
	local e = function() return 0.8 + math.random() * 0.7 end
	for iz = 0, 5 do
		local z = -7.1 + iz * 2.84
		for iy = 0, 1 do
			plaque(Vector3.new(e(), 3.4, 2.9), -4.3, 1.7 + iy * 3.3, z)
			plaque(Vector3.new(e(), 3.4, 2.9), 4.3, 1.7 + iy * 3.3, z)
		end
		for ix = 0, 3 do
			plaque(Vector3.new(2.3, e(), 2.9), -3.3 + ix * 2.2, 6.7, z)
		end
	end
	for ix = 0, 3 do
		for iy = 0, 1 do
			plaque(Vector3.new(2.3, 3.4, e()), -3.3 + ix * 2.2, 1.7 + iy * 3.3, -8.5)
			plaque(Vector3.new(2.3, 3.4, e()), -3.3 + ix * 2.2, 1.7 + iy * 3.3, 8.5)
		end
	end
	v.total = #v.boue
end

---------------------------------------------------------------
-- LE LAVEUR (il frotte tout seul)
---------------------------------------------------------------
local function montrerLaveur(d)
	if d.laveur == 0 or d.laveurVisible then return end
	d.laveurVisible = true
	local pied = d.garage.centre * CFrame.new(9, 0, 14)
	local bleu = Color3.fromRGB(50, 110, 220)
	local peau = Color3.fromRGB(255, 205, 160)
	local c = d.garage.contenu
	bloc(c, Vector3.new(1.8, 2, 1), pied * CFrame.new(0, 1, 0), Color3.fromRGB(40, 50, 80))
	local corps = bloc(c, Vector3.new(2, 2, 1), pied * CFrame.new(0, 3, 0), bleu)
	bloc(c, Vector3.new(1.3, 1.3, 1.3), pied * CFrame.new(0, 4.7, 0), peau)
	bloc(c, Vector3.new(1.5, 0.5, 1.7), pied * CFrame.new(0, 5.5, 0), bleu)
	bloc(c, Vector3.new(2, 0.8, 0.8), pied * CFrame.new(-1.6, 3.5, 0), peau)
	bloc(c, Vector3.new(0.8, 1, 1.4), pied * CFrame.new(-2.8, 3.5, 0), Color3.fromRGB(255, 225, 80))
	affiche(corps, 120, 30, 4, 60).Text = "Laveur"
end

local function boucleLaveur(joueur, d)
	while donnees[joueur] == d do
		if d.laveur == 0 then
			task.wait(1)
		else
			task.wait(1.6 * 0.8 ^ (d.laveur - 1))
			local v = d.lavage
			if donnees[joueur] == d and v and not v.propre and #v.boue > 0 then
				frotter(joueur, v.boue[math.random(1, #v.boue)].Position, 0.5)
			end
		end
	end
end

---------------------------------------------------------------
-- ACHATS
---------------------------------------------------------------
for _, g in garages do
	g.achatEponge.Triggered:Connect(function(joueur)
		local d = donnees[joueur]
		if not d or d.garage ~= g then return end
		local suivante = EPONGES[d.eponge + 1]
		if suivante and payer(joueur, suivante.prix) then
			d.eponge += 1
			message(joueur, suivante.nom .. " achetée !", 2)
			rafraichir(joueur)
		end
	end)
	g.achatPlace.Triggered:Connect(function(joueur)
		local d = donnees[joueur]
		if not d or d.garage ~= g or d.places >= PLACES_MAX then return end
		if payer(joueur, prixPlace(d)) then
			d.places += 1
			message(joueur, "Garage agrandi : " .. d.places .. " places !", 2)
			afficherPlaces(joueur)
			rafraichir(joueur)
		end
	end)
	g.achatLaveur.Triggered:Connect(function(joueur)
		local d = donnees[joueur]
		if not d or d.garage ~= g or d.laveur >= LAVEUR_MAX then return end
		if payer(joueur, prixLaveur(d)) then
			d.laveur += 1
			message(joueur, "Laveur niveau " .. d.laveur .. " !", 2)
			montrerLaveur(d)
			rafraichir(joueur)
		end
	end)
end

---------------------------------------------------------------
-- ARRIVÉE, DÉPART, SAUVEGARDE
---------------------------------------------------------------
local function sauver(joueur)
	local d = donnees[joueur]
	if not (d and d.peutSauver) then return end
	-- Les listes sont enregistrées avec des clés en texte, comme Roblox le demande.
	local exposees, album = {}, {}
	for i, numero in d.exposees do exposees[tostring(i)] = numero end
	for numero in d.album do album[tostring(numero)] = true end
	pcall(function()
		magasin:SetAsync("j_" .. joueur.UserId, {
			argent = d.argent, eponge = d.eponge, places = d.places, laveur = d.laveur,
			lavees = d.lavees, exposees = exposees, album = album,
		})
	end)
end

local function placer(joueur, perso)
	local d = donnees[joueur]
	if not d then return end
	task.wait(0.2)
	if perso.Parent and donnees[joueur] == d then
		perso:PivotTo(d.garage.apparition.CFrame * CFrame.new(0, 4, 0))
	end
end

local function arrivee(joueur)
	-- 1. Lire la sauvegarde
	local lu, sauvegarde = false, nil
	if okStore then
		lu, sauvegarde = pcall(function()
			return magasin:GetAsync("j_" .. joueur.UserId)
		end)
	end
	local s = if lu and sauvegarde then sauvegarde else {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "Infos"
	gui.ResetOnSpawn = false
	local function ligne(position, taille)
		local t = ecrire(gui, "")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = position
		t.Size = taille
		return t
	end
	local infos = ligne(UDim2.new(0.5, 0, 1, -44), UDim2.new(0.8, 0, 0, 32))
	local titre = ligne(UDim2.new(0.5, 0, 0.12, 0), UDim2.new(0.7, 0, 0, 48))
	gui.Parent = joueur:WaitForChild("PlayerGui")
	if not joueur.Parent then return end

	-- 2. Donner un garage libre
	local garage
	for _, g in garages do
		if not g.proprietaire then
			garage = g
			break
		end
	end
	if not garage then
		titre.Text = "Serveur plein : change de serveur !"
		return
	end
	garage.proprietaire = joueur
	garage.enseigne.Text = "GARAGE DE " .. string.upper(joueur.DisplayName)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local argentStat = Instance.new("IntValue")
	argentStat.Name = "Argent"
	argentStat.Parent = stats
	local albumStat = Instance.new("IntValue")
	albumStat.Name = "Voitures"
	albumStat.Parent = stats
	stats.Parent = joueur

	local d = {
		garage = garage, infos = infos, message = titre, argentStat = argentStat, albumStat = albumStat,
		argent = s.argent or 0, eponge = s.eponge or 1, places = s.places or PLACES_DEPART,
		laveur = s.laveur or 0, lavees = s.lavees or 0, exposees = {}, album = {},
		-- Si la lecture échoue, on ne sauvegarde pas : on n'écrase jamais une vraie partie.
		peutSauver = lu,
	}
	donnees[joueur] = d
	for numero in s.album or {} do
		d.album[tonumber(numero)] = true
	end
	for i, numero in s.exposees or {} do
		poserVoiture(joueur, tonumber(i), numero)
	end

	joueur.RespawnLocation = garage.apparition
	joueur.CharacterAdded:Connect(function(perso) placer(joueur, perso) end)
	if joueur.Character then
		task.spawn(placer, joueur, joueur.Character)
	end
	montrerLaveur(d)
	afficherPlaces(joueur)
	rafraichir(joueur)
	message(joueur, "Frotte la boue pour découvrir ta voiture !", 8)
	nouvelleVoiture(joueur, d)
	task.spawn(boucleLaveur, joueur, d)
end

local function depart(joueur)
	sauver(joueur)
	local d = donnees[joueur]
	donnees[joueur] = nil
	if not d then return end
	local g = d.garage
	g.contenu:ClearAllChildren()
	g.proprietaire = nil
	g.enseigne.Text = "GARAGE LIBRE"
	g.panneau.Text = ""
	g.texteEponge.Text, g.textePlace.Text, g.texteLaveur.Text = "", "", ""
	for _, place in g.places do
		place.sol.Color = Color3.fromRGB(120, 120, 130)
		place.texte.Text = ""
	end
end

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end

-- Les voitures exposées rapportent chaque seconde
task.spawn(function()
	while true do
		task.wait(1)
		for joueur, d in donnees do
			local gain = revenu(d)
			if gain > 0 then
				d.argent += gain
				rafraichir(joueur)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(120)
		for joueur in table.clone(donnees) do
			sauver(joueur)
		end
	end
end)

game:BindToClose(function()
	local restants = 0
	for joueur in table.clone(donnees) do
		restants += 1
		task.spawn(function()
			sauver(joueur)
			restants -= 1
		end)
	end
	while restants > 0 do
		task.wait(0.1)
	end
end)
