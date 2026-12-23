--[[ SERVEUR : base du laveur, clients, lavage, notes, niveaux, argent, sauvegarde ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local C = require(ReplicatedStorage:WaitForChild("Config"))
local A = require(ReplicatedStorage:WaitForChild("Atelier"))
local D = require(ReplicatedStorage:WaitForChild("Decor"))
local Q = require(ReplicatedStorage:WaitForChild("Quartier"))
local H = require(ReplicatedStorage:WaitForChild("Horizon"))

local function evenement(nom)
	local e = Instance.new("RemoteEvent")
	e.Name = nom
	e.Parent = ReplicatedStorage
	return e
end
local evEtat = evenement("Etat")       -- serveur → joueur : tout ce qu'il faut afficher
local evOutil = evenement("Outil")     -- joueur → serveur : j'utilise mon outil ici
local evAction = evenement("Action")   -- joueur → serveur : boutons

---------------------------------------------------------------
-- LUMIÈRE RÉALISTE
---------------------------------------------------------------
local function effet(classe, parent, reglages)
	local e = Instance.new(classe)
	for nom, valeur in reglages do
		e[nom] = valeur
	end
	e.Parent = parent
end
Lighting.ClockTime = 15.6
Lighting.GeographicLatitude = 38
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(62, 66, 76)
Lighting.OutdoorAmbient = Color3.fromRGB(118, 126, 142)
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
Lighting.ShadowSoftness = 0.15
Lighting.ExposureCompensation = 0.1
-- Offset = 0 : le décor lointain se fond dans le ciel, on ne voit jamais le bout du monde
effet("Sky", Lighting, { SunAngularSize = 14, StarCount = 0 })
effet("Atmosphere", Lighting, { Density = 0.32, Offset = 0, Color = Color3.fromRGB(206, 220, 234), Decay = Color3.fromRGB(150, 172, 200), Glare = 0.2, Haze = 2 })
effet("BloomEffect", Lighting, { Intensity = 0.35, Size = 22, Threshold = 1.6 })
effet("SunRaysEffect", Lighting, { Intensity = 0.06, Spread = 0.6 })
effet("ColorCorrectionEffect", Lighting, { Contrast = 0.1, Saturation = 0.12, TintColor = Color3.fromRGB(255, 250, 243) })
pcall(function()
	effet("Clouds", workspace.Terrain, { Cover = 0.45, Density = 0.35, Color = Color3.fromRGB(255, 255, 255) })
end)

---------------------------------------------------------------
-- LA VILLE : la rue des clients, et plus loin le quartier de luxe où vivent les joueurs
---------------------------------------------------------------
for _, objet in workspace:GetDescendants() do
	if objet:IsA("SpawnLocation") then
		objet:Destroy()
	end
end
local rue = Instance.new("Folder")
rue.Name = "Rue"
rue.Parent = workspace
local chantiers = Instance.new("Folder")
chantiers.Name = "Chantiers"
chantiers.Parent = workspace
local bases = Instance.new("Folder")
bases.Name = "Bases"
bases.Parent = workspace

local ECART, ECART_BASES, LOIN = 150, 220, 12000
local largeur = C.NOMBRE_TERRAINS * ECART + 160
do
	local z0 = 0
	A.bloc(rue, Vector3.new(largeur, 2, 300), CFrame.new(0, -1, z0 + 20), Color3.fromRGB(92, 128, 62), Enum.Material.Grass)
	A.bloc(rue, Vector3.new(largeur, 0.3, 26), CFrame.new(0, 0.02, z0 + 58), Color3.fromRGB(58, 58, 62), Enum.Material.Asphalt)
	for _, z in { 41, 75 } do
		A.bloc(rue, Vector3.new(largeur, 0.5, 6), CFrame.new(0, 0.05, z0 + z), Color3.fromRGB(184, 182, 178), Enum.Material.Pavement)
	end
	for x = -largeur / 2 + 10, largeur / 2 - 10, 18 do
		A.bloc(rue, Vector3.new(8, 0.1, 0.5), CFrame.new(x, 0.16, z0 + 58), Color3.fromRGB(236, 236, 230))
	end
	-- Maisons d'en face
	for i = 1, C.NOMBRE_TERRAINS do
		local h = C.Quartiers[i % 3 + 1].maison
		D.maison(rue, h, CFrame.new((i - (C.NOMBRE_TERRAINS + 1) / 2) * ECART, 0, z0 + 96) * CFrame.Angles(0, math.pi, 0))
	end
end

local terrains, centres = {}, {}
for i = 1, C.NOMBRE_TERRAINS do
	local x = (i - (C.NOMBRE_TERRAINS + 1) / 2) * ECART
	local xb = (i - (C.NOMBRE_TERRAINS + 1) / 2) * ECART_BASES
	centres[i] = xb
	local s = Instance.new("SpawnLocation")
	s.Size = Vector3.new(6, 0.2, 6)
	s.CFrame = CFrame.new(xb + 6, 0.15, LOIN + 12)
	s.Anchored, s.Neutral, s.Transparency, s.CanCollide = true, true, 1, false
	s.Parent = rue
	terrains[i] = { sol = CFrame.new(x, 0, 0), base = CFrame.new(xb, 0, LOIN), depart = s }
end
Q.paysage(rue, LOIN, centres, ECART_BASES)
H.village(rue, largeur / 2)
H.bordDeMer(rue, LOIN, C.NOMBRE_TERRAINS * ECART_BASES / 2 + 80)
task.spawn(function()
	A.preparer()
	Q.voitures(rue, LOIN, centres, ECART_BASES)
end)

---------------------------------------------------------------
-- DONNÉES DES JOUEURS
---------------------------------------------------------------
local donnees = {}
local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("LavageDomicile_v2")
end)
local okRang, rangs = pcall(function()
	return DataStoreService:GetOrderedDataStore("LavageDomicile_gagne")
end)

local function moyenne(d)
	return if d.lavages > 0 then d.totalEtoiles / d.lavages else 0
end

local function envoyer(joueur)
	local d = donnees[joueur]
	if not d then return end
	d.aEnvoyer = false
	local ch = d.chantier
	evEtat:FireClient(joueur, {
		phase = d.phase, lieu = d.lieu, argent = d.argent, gagne = d.gagne, niveau = d.niveau, xp = d.xp, niveaux = d.niveaux,
		lavages = d.lavages, moyenne = moyenne(d), offres = d.offres, resultat = d.resultat, destination = d.destination,
		etape = ch and ch.etape, progression = ch and ch.progression, voiture = ch and ch.voiture.nom,
	})
end

local function afficherCarriere(d)
	d.argentStat.Value, d.niveauStat.Value, d.gagneStat.Value = d.argent, d.niveau, d.gagne
	if d.carriere then
		d.carriere.Text = string.format("NIVEAU %d\n%d voitures lavées\nNote moyenne : %.1f / 5", d.niveau, d.lavages, moyenne(d))
	end
end

-- Reconstruit le camion, là où il est garé, avec le matériel du joueur. Immédiat : il n'attend jamais la sculpture.
local function garerCamion(joueur)
	local d = donnees[joueur]
	if not d then return end
	local place = if d.lieu == "base" then d.placeCamion else d.terrain.sol * CFrame.new(-13, 0.2, 23) * CFrame.Angles(0, math.rad(-30), 0)
	local ancien = d.camion
	d.camion = D.camion(bases, place, d.niveaux, joueur.DisplayName)
	if ancien then ancien:Destroy() end
end

---------------------------------------------------------------
-- CLASSEMENT : l'argent gagné en lavant (jamais l'argent acheté en Robux)
---------------------------------------------------------------
local mondial = {} -- { { id, gagne } } lu dans le magasin de Roblox
local noms = {}
local function espacer(n)
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1 %2")
		if k == 0 then return s end
	end
end
local function afficherClassement()
	local liste, vus = {}, {}
	for joueur, d in donnees do -- les joueurs présents sont toujours à jour
		vus[joueur.UserId] = true
		table.insert(liste, { nom = joueur.DisplayName, gagne = d.gagne })
	end
	for _, m in mondial do
		if not vus[m.id] and noms[m.id] then
			table.insert(liste, { nom = noms[m.id], gagne = m.gagne })
		end
	end
	table.sort(liste, function(a, b) return a.gagne > b.gagne end)
	local lignes = { "<font color=\"#FFCA42\">LES PLUS GROS LAVEURS</font>" }
	for i = 1, 8 do
		local l = liste[i]
		lignes[i + 1] = if l then i .. ".  " .. l.nom .. "  •  " .. espacer(l.gagne) .. " $" else i .. ".  ..."
	end
	local contenu = table.concat(lignes, "\n")
	for _, d in donnees do
		if d.tableau then d.tableau.Text = contenu end
	end
end

-- (Re)construit la maison et l'atelier du joueur : son matériel y est exposé
local function construireBase(joueur)
	local d = donnees[joueur]
	local base = Instance.new("Folder")
	base.Name = "Base" .. joueur.UserId
	local neuf = D.base(base, d.terrain.base, joueur.DisplayName, d.niveaux)
	if d.base then d.base:Destroy() end
	d.base, d.carriere, d.tableau, d.placeCamion, d.placeBase = base, neuf.carriere, neuf.tableau, neuf.placeCamion, neuf.placeBase
	base.Parent = bases
	afficherCarriere(d)
	afficherClassement()
end

local function deplacer(joueur, cf)
	local perso = joueur.Character
	if perso then
		perso:PivotTo(cf)
	end
end
local function placeDuJoueur(d)
	return if d.lieu == "base" then d.placeBase else d.terrain.sol * CFrame.new(9, 3.4, 14) * CFrame.Angles(0, math.rad(30), 0)
end

---------------------------------------------------------------
-- UN CHANTIER (une voiture chez un client)
---------------------------------------------------------------
local AVANT, APRES = { 0, 1, nil, 2, 3 }, { 1, 2, nil, 3, 4 } -- état des taches avant / après chaque étape

local function proprete(ch)
	local propres, jantes = 0, 0
	for _, p in ch.plaques do
		if p.etat == 4 then propres += 1 end
	end
	for _, j in ch.jantes do
		jantes += 1 - j.pv
	end
	return 0.85 * propres / #ch.plaques + 0.15 * jantes / #ch.jantes
end

local function calculer(ch)
	local fait, total = 0, 0
	if ch.etape == 3 then
		for _, j in ch.jantes do
			total += 1
			fait += 1 - j.pv
		end
	else
		for _, p in ch.aFaire do
			total += 1
			if p.etat == APRES[ch.etape] then fait += 1 end
		end
	end
	ch.progression = if total == 0 then 1 else fait / total
	-- La peinture retrouve son éclat au rinçage puis au séchage
	local eclat = if ch.etape < 4 then 0 elseif ch.etape == 4 then ch.progression * 0.6 else 0.6 + ch.progression * 0.4
	A.briller(ch.peinture, C.RGB(ch.voiture.couleur), eclat, ch.cire)
end

local function preparerEtape(ch, etape)
	ch.etape = etape
	ch.aFaire = {}
	if etape ~= 3 then
		for _, p in ch.plaques do
			-- Au rinçage, la mousse jamais frottée s'en va : la saleté était encore dessous.
			if etape == 4 and p.etat == 1 then
				A.peindre(p, 0)
			end
			if p.etat == AVANT[etape] then
				p.pv = if etape == 2 then ch.salete else 1
				table.insert(ch.aFaire, p)
			end
		end
	end
	calculer(ch)
end

local function proposer(d)
	local max = C.QuartierDebloque(d.niveau)
	d.offres = {}
	local vues = {}
	for i, quartier in { max, max, math.max(1, max - 1) } do
		local q = C.Quartiers[quartier]
		local salete = math.random(1, 3)
		local modele = math.random(1, #q.voitures)
		for _ = 2, #q.voitures do -- évite de proposer deux fois la même voiture
			if vues[q.voitures[modele].nom] then modele = modele % #q.voitures + 1 end
		end
		vues[q.voitures[modele].nom] = true
		local bonus = 1 + C.BONUS_CAMION * (d.niveaux.camion - 1)
		d.offres[i] = {
			quartier = quartier, modele = modele, salete = salete,
			client = C.Prenoms[math.random(1, #C.Prenoms)],
			xp = math.floor(q.xp * (1 + C.BONUS_MAISON * (d.niveaux.maison - 1))),
			paye = math.floor(q.paye * C.Salete[salete].bonus * bonus * (0.9 + math.random() * 0.2)),
		}
	end
end

local function viderChantier(d)
	if d.dossier then
		d.dossier:Destroy()
		d.dossier = nil
	end
	d.chantier, d.resultat = nil, nil
end

local function commencer(joueur, offre)
	local d = donnees[joueur]
	local q = C.Quartiers[offre.quartier]
	local v = q.voitures[offre.modele]
	d.phase, d.destination = "trajet", q.nom
	envoyer(joueur)
	local arrivee = os.clock() + 1.8
	task.wait(0.5) -- l'écran devient noir
	A.attendre(v.style, 8)
	if donnees[joueur] ~= d then return end

	local ancien = d.dossier
	local dossier = Instance.new("Folder")
	dossier.Name = tostring(joueur.UserId)
	local bulle, jouer = D.chezClient(dossier, q, d.terrain.sol)
	local lavable = Instance.new("Folder")
	lavable.Name = "Lavable"
	lavable.Parent = dossier
	local sol = d.terrain.sol * CFrame.new(0, 0.2, 0)
	local _, formes, roues, peinture = A.vehicule(lavable, v.style, C.RGB(v.couleur), sol, offre.quartier >= 4)
	local plaques, jantes = A.salete(lavable, sol, formes, roues)
	for _, p in plaques do
		A.peindre(p, 0)
	end
	if donnees[joueur] ~= d then -- parti pendant le trajet
		dossier:Destroy()
		return
	end
	if ancien then ancien:Destroy() end
	d.dossier = dossier
	dossier.Parent = chantiers
	bulle.Text = "Bonjour ! Ma " .. v.nom .. " est " .. string.lower(C.Salete[offre.salete].nom) .. "..."
	d.lieu = "client"
	d.offres, d.resultat = nil, nil
	d.chantier = {
		offre = offre, voiture = v, salete = offre.salete, plaques = plaques, jantes = jantes, bulle = bulle,
		jouer = jouer, peinture = peinture, cire = d.niveaux.cire,
	}
	preparerEtape(d.chantier, 1)
	garerCamion(joueur)
	deplacer(joueur, placeDuJoueur(d))
	task.wait(math.max(0, arrivee - os.clock()))
	if donnees[joueur] ~= d then return end
	d.phase = "travail"
	envoyer(joueur)
	if jouer then jouer(507770239, false) end -- le client dit bonjour
end

local function rentrer(joueur)
	local d = donnees[joueur]
	d.phase, d.destination = "trajet", "Ma base"
	envoyer(joueur)
	task.wait(0.5)
	if donnees[joueur] ~= d then return end
	viderChantier(d)
	d.lieu = "base"
	garerCamion(joueur)
	deplacer(joueur, placeDuJoueur(d))
	task.wait(0.9)
	if donnees[joueur] ~= d then return end
	d.phase = "libre"
	proposer(d)
	envoyer(joueur)
end

local function terminer(joueur)
	local d = donnees[joueur]
	local ch = d.chantier
	local note = proprete(ch)
	local etoiles = 1
	for i, seuil in C.SeuilsEtoiles do
		if note >= seuil - 1e-6 then etoiles = i end
	end
	local paye = math.floor(ch.offre.paye * C.PartPayee[etoiles])
	local pourboire = if etoiles == 5 then math.floor(ch.offre.paye * C.Pourboire[d.niveaux.cire]) else 0
	local xp = math.floor(ch.offre.xp * C.PartXp[etoiles])
	local avant, niveauAvant, prime = C.QuartierDebloque(d.niveau), d.niveau, 0
	d.xp += xp
	while d.xp >= C.XpPour(d.niveau) do
		d.xp -= C.XpPour(d.niveau)
		d.niveau += 1
		prime += C.PRIME_NIVEAU * d.niveau
	end
	d.argent += paye + pourboire + prime
	d.gagne += paye + pourboire + prime
	d.lavages += 1
	d.totalEtoiles += etoiles
	local apres = C.QuartierDebloque(d.niveau)
	ch.bulle.Text = C.Reactions[etoiles]
	if ch.jouer and etoiles >= 4 then ch.jouer(507770677, false) end
	d.resultat = {
		etoiles = etoiles, proprete = note, paye = paye, pourboire = pourboire, xp = xp, prime = prime,
		reaction = C.Reactions[etoiles], client = ch.offre.client,
		niveau = if d.niveau > niveauAvant then d.niveau else nil,
		quartier = if apres > avant then C.Quartiers[apres].nom else nil,
	}
	d.phase = "resultat"
	proposer(d)
	afficherCarriere(d)
	afficherClassement()
	envoyer(joueur)
end

local function etapeSuivante(joueur)
	local ch = donnees[joueur].chantier
	if ch.etape >= #C.Etapes then
		terminer(joueur)
	else
		preparerEtape(ch, ch.etape + 1)
		envoyer(joueur)
	end
end

-- Le joueur utilise son outil à un endroit de la voiture
local VIOLET = Color3.fromRGB(150, 60, 170)
local function utiliser(joueur, position)
	local d = donnees[joueur]
	if not d or d.phase ~= "travail" or typeof(position) ~= "Vector3" or position ~= position then return end
	local ch = d.chantier
	local infos = C.Etapes[ch.etape]

	-- Sécurité : pas trop vite, pas de trop loin
	local maintenant = os.clock()
	if maintenant - d.dernierGeste < 0.06 then return end
	d.dernierGeste = maintenant
	local perso = joueur.Character
	if not perso or (perso:GetPivot().Position - position).Magnitude > infos.portee + 6 then return end

	local niveau = d.niveaux[infos.cle]
	if ch.etape == 3 then
		for _, j in ch.jantes do
			if j.pv > 0 and (j.part.Position - position).Magnitude < 2.2 then
				j.pv = math.max(0, j.pv - 0.075 * C.ForceBrosse[niveau])
				j.part.Color = j.part.Color:Lerp(VIOLET, 0.25) -- le produit à jantes devient violet
				j.part.Transparency = if j.pv <= 0 then 1 else (1 - j.pv) * 0.75
			end
		end
	else
		local rayon = C.Rayon[niveau]
		for _, p in ch.aFaire do
			if p.etat == AVANT[ch.etape] and (p.position - position).Magnitude <= rayon then
				p.pv -= 1
				if p.pv <= 0 then
					A.peindre(p, APRES[ch.etape], d.niveaux.mousse)
				elseif ch.etape == 2 then
					p.part.Size *= 0.78 -- la mousse s'écrase un peu à chaque passage
				end
			end
		end
	end

	calculer(ch)
	if ch.progression >= C.FINIR_SEUL then
		if ch.etape == 3 then
			for _, j in ch.jantes do
				j.pv = 0
				j.part.Transparency = 1
			end
		end
		for _, p in ch.aFaire do
			if p.etat == AVANT[ch.etape] then
				A.peindre(p, APRES[ch.etape], d.niveaux.mousse)
			end
		end
		calculer(ch)
		etapeSuivante(joueur)
	else
		d.aEnvoyer = true
	end
end
evOutil.OnServerEvent:Connect(utiliser)

---------------------------------------------------------------
-- BOUTONS
---------------------------------------------------------------
local niveauMax = {}
for _, article in C.Boutique do
	niveauMax[article.cle] = #article.niveaux
end

evAction.OnServerEvent:Connect(function(joueur, action, valeur)
	local d = donnees[joueur]
	if not d then return end
	local disponible = d.phase == "libre" or d.phase == "resultat"
	if action == "suivant" then
		if d.phase == "travail" and d.chantier.progression >= C.PASSER_DES then
			etapeSuivante(joueur)
		end
	elseif action == "rentrer" then
		if d.lieu == "client" and (disponible or d.phase == "travail") then
			rentrer(joueur)
		end
	elseif action == "accepter" then
		local offre = disponible and type(valeur) == "number" and d.offres and d.offres[valeur]
		if offre then
			commencer(joueur, offre)
		end
	elseif action == "acheter" then
		if type(valeur) ~= "string" or not niveauMax[valeur] then return end
		local niveau = d.niveaux[valeur]
		local prix = C.PrixDe(valeur, niveau)
		if niveau < niveauMax[valeur] and d.argent >= prix then
			d.argent -= prix
			d.niveaux[valeur] = niveau + 1
			construireBase(joueur) -- le nouveau matériel est exposé tout de suite dans l'atelier
			if valeur == "maison" and d.lieu == "base" and d.phase ~= "trajet" then
				deplacer(joueur, d.placeBase)
			end
			envoyer(joueur)
			if valeur ~= "maison" and d.phase ~= "trajet" then
				garerCamion(joueur) -- le nouveau matériel apparaît tout de suite dans le camion
			end
		end
	elseif action == "test" then
		if RunService:IsStudio() then -- jamais dans le jeu publié
			d.argent += 100000
			afficherCarriere(d)
			envoyer(joueur)
		end
	elseif action == "pret" then
		envoyer(joueur)
	end
end)

---------------------------------------------------------------
-- ARRIVÉE, DÉPART, SAUVEGARDE
---------------------------------------------------------------
local function sauver(joueur)
	local d = donnees[joueur]
	if not (d and d.peutSauver) then return false end
	if okRang then
		pcall(function()
			rangs:SetAsync(tostring(joueur.UserId), math.floor(d.gagne))
		end)
	end
	return (pcall(function()
		magasin:SetAsync("j_" .. joueur.UserId, {
			argent = d.argent, gagne = d.gagne, niveau = d.niveau, xp = d.xp, niveaux = d.niveaux,
			lavages = d.lavages, totalEtoiles = d.totalEtoiles, recus = d.recus,
		})
	end))
end

-- Packs de pièces achetés en Robux : jamais donnés deux fois, jamais perdus
local piecesDuPack = {}
for _, pack in C.Packs do
	if pack.id > 0 then piecesDuPack[pack.id] = pack.pieces end
end
MarketplaceService.ProcessReceipt = function(recu)
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	local d = joueur and donnees[joueur]
	local pieces = piecesDuPack[recu.ProductId]
	if not d or not pieces or not d.peutSauver then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(d.recus, recu.PurchaseId) then
		d.argent += pieces
		table.insert(d.recus, recu.PurchaseId)
		if #d.recus > 60 then table.remove(d.recus, 1) end
		afficherCarriere(d)
		envoyer(joueur)
	end
	return if sauver(joueur) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

local function arrivee(joueur)
	local lu, s = false, nil
	if okStore then
		lu, s = pcall(function()
			return magasin:GetAsync("j_" .. joueur.UserId)
		end)
	end
	if not lu or not s then s = {} end
	if not joueur.Parent then return end

	local terrain
	for _, t in terrains do
		if not t.proprietaire then
			terrain = t
			break
		end
	end
	if not terrain then
		joueur:Kick("Ce serveur est plein, relance le jeu pour en trouver un autre.")
		return
	end
	terrain.proprietaire = joueur

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local gagneStat = Instance.new("IntValue") -- la première colonne classe les joueurs
	gagneStat.Name = "Gagné"
	gagneStat.Parent = stats
	local niveauStat = Instance.new("IntValue")
	niveauStat.Name = "Niveau"
	niveauStat.Parent = stats
	local argentStat = Instance.new("IntValue")
	argentStat.Name = "Argent"
	argentStat.Parent = stats
	stats.Parent = joueur

	local niveaux = {}
	for _, article in C.Boutique do
		niveaux[article.cle] = math.clamp((s.niveaux or {})[article.cle] or 1, 1, #article.niveaux)
	end
	local d = {
		terrain = terrain, argentStat = argentStat, gagneStat = gagneStat, niveauStat = niveauStat, niveaux = niveaux,
		argent = s.argent or 0, gagne = s.gagne or 0, niveau = s.niveau or 1, xp = s.xp or 0, recus = s.recus or {},
		lavages = s.lavages or 0, totalEtoiles = s.totalEtoiles or 0,
		lieu = "base", phase = "libre", dernierGeste = 0,
		-- Si la lecture échoue, on ne sauvegarde pas : on n'écrase jamais une vraie partie.
		peutSauver = lu,
	}
	donnees[joueur] = d
	proposer(d)
	construireBase(joueur)
	garerCamion(joueur)

	joueur.RespawnLocation = terrain.depart
	joueur.CharacterAdded:Connect(function(perso)
		task.wait(0.2)
		if perso.Parent and donnees[joueur] == d then
			perso:PivotTo(placeDuJoueur(d))
		end
	end)
	deplacer(joueur, placeDuJoueur(d))
	envoyer(joueur)
end

local function depart(joueur)
	sauver(joueur)
	local d = donnees[joueur]
	donnees[joueur] = nil
	if not d then return end
	d.terrain.proprietaire = nil
	afficherClassement()
	d.base:Destroy()
	if d.camion then d.camion:Destroy() end
	viderChantier(d)
end

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end

task.spawn(function()
	while true do
		task.wait(0.12)
		for joueur, d in donnees do
			if d.aEnvoyer then envoyer(joueur) end
		end
	end
end)
-- Dès que la belle carrosserie du camion est sculptée, elle remplace la carrosserie simple
task.spawn(function()
	if A.attendre("camion", 300) then
		for joueur in table.clone(donnees) do
			garerCamion(joueur)
		end
	end
end)
-- Classement mondial, relu toutes les 2 minutes
task.spawn(function()
	while okRang do
		local ok, page = pcall(function()
			return rangs:GetSortedAsync(false, 10):GetCurrentPage()
		end)
		if ok then
			mondial = {}
			for _, l in page do
				local id = tonumber(l.key)
				if id and not noms[id] then
					local trouve, nom = pcall(function()
						return Players:GetNameFromUserIdAsync(id)
					end)
					noms[id] = if trouve then nom else nil
				end
				table.insert(mondial, { id = id, gagne = l.value })
			end
			afficherClassement()
		end
		task.wait(120)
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
