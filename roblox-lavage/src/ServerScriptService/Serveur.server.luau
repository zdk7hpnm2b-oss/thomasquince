--[[ SERVEUR : base du laveur, clients, lavage, notes, niveaux, argent, sauvegarde ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local AnalyticsService = game:GetService("AnalyticsService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local C = require(ReplicatedStorage:WaitForChild("Config"))
local A = require(ReplicatedStorage:WaitForChild("Atelier"))
local L = require(ReplicatedStorage:WaitForChild("Lavage"))
local N = require(ReplicatedStorage:WaitForChild("Cabine"))
local Formes = require(ReplicatedStorage:WaitForChild("Carrosseries"))
local D = require(ReplicatedStorage:WaitForChild("Decor"))
local Q = require(ReplicatedStorage:WaitForChild("Quartier"))
local X = require(ReplicatedStorage:WaitForChild("Lieux"))
local V = require(ReplicatedStorage:WaitForChild("Village"))
local P = require(ReplicatedStorage:WaitForChild("Personnages"))
local H = require(ReplicatedStorage:WaitForChild("Horizon"))
local B = require(script.Parent:WaitForChild("Bonus"))
local G = require(script.Parent:WaitForChild("Progres"))
G.compta = B.compta
local Equipe = require(script.Parent:WaitForChild("Employes"))
local Sauvegarde = require(script.Parent:WaitForChild("Sauvegarde"))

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
	e.Name = classe
	for nom, valeur in reglages do
		e[nom] = valeur
	end
	e.Parent = parent
end
Lighting.ClockTime = 15.6
Lighting.GeographicLatitude = 38
-- Image nette : soleil moins fort (le blanc ne brûle plus), ombres bien découpées, très peu de brume et de halo
Lighting.Brightness = 2.6
Lighting.Ambient = Color3.fromRGB(80, 82, 86)
Lighting.OutdoorAmbient = Color3.fromRGB(146, 147, 150)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 1
Lighting.ShadowSoftness = 0.05
Lighting.ExposureCompensation = 0
-- Offset = 0 : le décor lointain se fond dans le ciel, on ne voit jamais le bout du monde
effet("Sky", Lighting, { SunAngularSize = 14, StarCount = 0 })
effet("Atmosphere", Lighting, { Density = 0.13, Offset = 0, Color = Color3.fromRGB(206, 220, 234), Decay = Color3.fromRGB(150, 172, 200), Glare = 0, Haze = 0.3 })
effet("BloomEffect", Lighting, { Intensity = 0.06, Size = 8, Threshold = 2.2 })
effet("SunRaysEffect", Lighting, { Intensity = 0.02, Spread = 0.4 })
effet("ColorCorrectionEffect", Lighting, { Contrast = 0.12, Saturation = 0.12, TintColor = Color3.fromRGB(255, 252, 247) })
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
-- Ce qui reste toujours chargé : le sol et l'horizon. Tout le reste n'est envoyé que près du joueur (téléphones).
local socle = Instance.new("Model")
socle.Name = "Socle"
socle.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
socle.Parent = workspace
-- Le chantier, la maison et le camion d'un joueur sont toujours complets sur SON écran
local function dossierDe(joueur, m)
	m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	m:AddPersistentPlayer(joueur)
	return m
end
-- Avant un trajet : on charge déjà l'endroit où il arrive
local function precharger(joueur, position)
	task.spawn(function()
		pcall(function() joueur:RequestStreamAroundAsync(position, 6) end)
	end)
end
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
	A.bloc(socle, Vector3.new(largeur, 2, 300), CFrame.new(0, -1, z0 + 20), Color3.fromRGB(92, 128, 62), Enum.Material.Grass)
	A.bloc(socle, Vector3.new(largeur, 0.3, 26), CFrame.new(0, 0.02, z0 + 58), Color3.fromRGB(58, 58, 62), Enum.Material.Asphalt)
	for _, z in { 41.5, 74.5 } do
		A.bloc(socle, Vector3.new(largeur, 0.5, 7), CFrame.new(0, 0.05, z0 + z), Color3.fromRGB(184, 182, 178), Enum.Material.Pavement)
	end
	for x = -largeur / 2 + 10, largeur / 2 - 10, 18 do
		A.bloc(rue, Vector3.new(8, 0.1, 0.5), CFrame.new(x, 0.16, z0 + 53.2), Color3.fromRGB(236, 236, 230))
	end
	V.construire(rue, C.NOMBRE_TERRAINS, largeur, socle)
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
	local vide = V.maisonVide(CFrame.new(x, 0, 0), i) -- habitée, jusqu'à ce qu'un laveur arrive
	vide.Parent = rue
	terrains[i] = { vide = vide, sol = CFrame.new(x, 0, 0), base = CFrame.new(xb, 0, LOIN), depart = s }
end
Q.paysage(rue, LOIN, centres, ECART_BASES, socle)
H.village(socle, largeur / 2)
V.scenesPlage(LOIN, centres)
-- Les autres lieux : chacun son monde. L'horizon n'est envoyé qu'aux joueurs qui s'y trouvent.
local horizons = {}
for k = 2, #C.Lieux do
	local lieu = C.Lieux[k]
	local m = X.construire(lieu.cle, rue, socle, D, V.scene)
	m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	m.Parent = workspace
	horizons[lieu.cle] = m
end
for i, t in terrains do
	t.sols, t.vides = { village = t.sol }, { village = t.vide }
	for k = 2, #C.Lieux do
		local lieu = C.Lieux[k]
		t.sols[lieu.cle] = CFrame.new(t.sol.Position.X, 0, lieu.z)
		t.vides[lieu.cle] = X.maisonVide(lieu.cle, D, t.sols[lieu.cle], i)
		t.vides[lieu.cle].Parent = rue
	end
end
-- Change de lieu : montre le bon horizon à ce joueur, et cache l'ancien
local function allerA(joueur, d, cle)
	if horizons[d.decor] then horizons[d.decor]:RemovePersistentPlayer(joueur) end
	d.decor = cle
	if cle then d.terrain.sol, d.terrain.vide = d.terrain.sols[cle], d.terrain.vides[cle] end
	if horizons[cle] then horizons[cle]:AddPersistentPlayer(joueur) end
end
V.publier(ReplicatedStorage)
P.preparer() -- les habitants : chaque joueur les anime sur son écran (Habitants.luau)
H.bordDeMer(socle, LOIN, C.NOMBRE_TERRAINS * ECART_BASES / 2 + 80)
task.spawn(function()
	A.preparer()
	Q.voitures(rue, LOIN, centres, ECART_BASES)
	V.garer(rue, C.NOMBRE_TERRAINS)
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

-- L'état de la voiture, visible par tous. Seuls les paquets qui ont changé sont envoyés.
local function publier(ch)
	for k = 1, math.ceil(#ch.plaques / L.PAQUET) do
		local texte = L.coder(ch.plaques, k)
		if ch.publie[k] ~= texte then
			ch.publie[k] = texte
			ch.lavable:SetAttribute("e" .. k, texte)
		end
	end
	local texte = L.coderRoues(ch.jantes)
	if ch.publie.roues ~= texte then
		ch.publie.roues = texte
		ch.lavable:SetAttribute("roues", texte)
	end
	if ch.interieur and ch.etape > C.EXTERIEUR then
		for k = 1, math.ceil(#ch.interieur / L.PAQUET) do
			local dedans = L.coder(ch.interieur, k)
			if ch.publie["i" .. k] ~= dedans then
				ch.publie["i" .. k] = dedans
				ch.lavable:SetAttribute("i" .. k, dedans)
			end
		end
	end
end

-- LES DEMANDES DU CLIENT : où en est chacune ? ok = respectée, rate = ratée, part = avancée de 0 à 1
local DEDANS = { tapis = 6, sieges = 7, poussiere = 8 } -- demandes sur l'intérieur : l'étape qui les règle
local function bilan(ch, fini)
	local liste = {}
	for i, dem in ch.demandes do
		local cle, ok, rate, part, reste = dem.cle, false, false, 0, nil
		if L.ZONES[cle] then
			local propres, total = 0, 0
			for _, p in ch.plaques do
				if L.ZONES[cle](p) then
					total += 1
					part += math.min(1, (p.e + p.q) / ch.fin)
					if p.e >= ch.fin then propres += 1 end
				end
			end
			part = if total > 0 then part / total else 1
			ok = total == 0 or propres / total >= 0.98
		elseif DEDANS[cle] then
			local e, propres, total = DEDANS[cle], 0, 0
			for _, p in ch.interieur do
				if p.etape == e then
					total += 1
					part += if p.e == 4 then 1 else p.q
					if p.e == 4 then propres += 1 end
				end
			end
			part /= total
			ok = propres / total >= 0.98
			rate = ch.etape > e and not ok
		elseif cle == "jantes" then
			ok = true
			for _, j in ch.jantes do
				part += (1 - j.pv) / #ch.jantes
				if j.pv > 0 then ok = false end
			end
			rate = ch.etape > 3 and not ok
		elseif cle == "soin" then
			rate = ch.saute == true
			ok = fini and not rate
			part = (ch.rang - 1 + ch.progression) / #ch.etapes
		elseif cle == "vite" then
			reste = math.max(0, ch.limite - (os.clock() - ch.debut))
			rate = reste <= 0
			ok = fini and not rate
		else -- bonne mousse, bonne buse
			local e = if cle == "mousse" then 1 else 4
			part = if dem.coups > 0 then dem.bons / dem.coups else 0
			ok = (ch.etape > e or fini) and part >= 0.8
			rate = (ch.etape > e or fini) and not ok
		end
		if fini and not ok then rate = true end
		liste[i] = { cle = cle, court = dem.court, phrase = dem.phrase, conseil = C.Demandes[cle].conseil, ok = ok, rate = rate, part = part, reste = reste }
	end
	return liste
end

-- LES PREMIERS PAS des nouveaux joueurs, comptés par Roblox (create.roblox.com → Statistiques → Entonnoir) :
-- on y voit à quel moment ils abandonnent.
local PAS = { "Arrivée", "Premier client choisi", "A parlé au client", "Première étape finie", "Première voiture finie", "Deuxième voiture finie", "Premier achat" }
local function compter(joueur, pas)
	local d = donnees[joueur]
	if not (d and d.nouveau) or pas <= (d.pas or 0) then return end
	d.pas = pas
	pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(joueur, pas, PAS[pas]) end)
end

local function envoyer(joueur)
	local d = donnees[joueur]
	if not d then return end
	d.aEnvoyer = false
	local ch = d.chantier
	if ch then publier(ch) end
	evEtat:FireClient(joueur, {
		sauvegarde = d.sauvegarde, coffrets = d.coffrets, formule = ch and ch.offre.formule or 1,
		choix = d.choix, serie = d.serie, cadeau = d.cadeau, jours = d.jours, bonus = B.etat(d), progres = G.etat(d),
		echelle = ch ~= nil and ch.echelle ~= nil,
		assis = ch and ch.assis, kit = ch and ch.kit,
		client = ch and { nom = ch.offre.client, caractere = ch.offre.caractere, vip = ch.offre.vip, parle = ch.parle, defi = ch.defi,
			salut = C.Caracteres[ch.offre.caractere].salut .. "\n" .. C.Missions[ch.offre.mission].phrase, demandes = if ch.parle then bilan(ch, false) else nil },
		phase = d.phase, lieu = d.lieu, decor = if d.lieu == "client" then d.decor else nil, argent = d.argent, gagne = d.gagne, niveau = d.niveau, xp = d.xp, niveaux = d.niveaux,
		lavages = d.lavages, moyenne = moyenne(d), offres = d.offres, resultat = d.resultat, destination = d.destination,
		etapes = ch and ch.etapes, rang = ch and ch.rang, etape = ch and ch.etape, progression = ch and ch.progression, voiture = ch and ch.voiture.nom, rare = ch and ch.offre.rare, mission = ch and ch.offre.mission,
	})
end

local function afficherCarriere(d)
	d.argentStat.Value, d.niveauStat.Value, d.gagneStat.Value = d.argent, d.niveau, d.gagne
	B.badge(d.argentStat.Parent.Parent, d, moyenne(d))
	if d.carriere then
		d.carriere.Text = string.format("NIVEAU %d\n%d voitures lavées\nNote moyenne : %.1f / 5", d.niveau, d.lavages, moyenne(d))
	end
end

local PLACE_CAMION = CFrame.new(-13, 0.2, 23) * CFrame.Angles(0, math.rad(-30), 0) -- devant chez le client
local choisir
-- Reconstruit le camion, là où il est garé, avec le matériel du joueur. Immédiat : il n'attend jamais la sculpture.
local function garerCamion(joueur)
	local d = donnees[joueur]
	if not d then return end
	local place = if d.lieu == "base" then d.placeCamion else d.terrain.sol * PLACE_CAMION
	local ancien = d.camion
	local choix = table.clone(d.choix)
	choix.style = d.style
	choix.kit = d.chantier ~= nil and d.chantier.interieur ~= nil and not d.chantier.kit -- le kit attend derrière le camion
	d.camion = D.camion(nil, place, d.niveaux, joueur.DisplayName, choix)
	d.camion.Name = "Camion" .. joueur.UserId
	dossierDe(joueur, d.camion)
	d.camion.Parent = bases
	for _, clic in d.camion:GetDescendants() do -- les objets à prendre dans le camion
		if clic:IsA("ClickDetector") then
			local objet = clic.Parent
			clic.MouseClick:Connect(function(qui)
				if qui == joueur then choisir(joueur, objet:GetAttribute("cle"), objet:GetAttribute("valeur")) end
			end)
		end
	end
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
	-- Le panneau montre tour à tour les plus gros gains depuis toujours, et ceux de la semaine
	local semaine, fin = G.classer()
	if os.time() // 12 % 2 == 0 then
		lignes = { "<font color=\"#40CDFF\">MEILLEURS DE LA SEMAINE</font>" }
		for i = 1, 7 do
			local l = semaine[i]
			lignes[i + 1] = if l then i .. ".  " .. l.nom .. "  •  " .. espacer(l.gagne) .. " $" else i .. ".  ..."
		end
		local jours = math.ceil(fin / 86400)
		table.insert(lignes, "<font color=\"#A8B8D4\">Remise à zéro dans " .. jours .. (if jours > 1 then " jours" else " jour") .. "</font>")
	end
	local contenu = table.concat(lignes, "\n")
	for _, d in donnees do
		if d.tableau then d.tableau.Text = contenu end
	end
end

-- (Re)construit la maison et l'atelier du joueur : son matériel y est exposé
local function construireBase(joueur)
	local d = donnees[joueur]
	local base = dossierDe(joueur, Instance.new("Model"))
	base.Name = "Base" .. joueur.UserId
	local neuf = D.base(base, d.terrain.base, joueur.DisplayName, d.niveaux, d.niveau)
	d.vitrine = C.QuartierDebloque(d.niveau)
	if d.base then d.base:Destroy() end
	d.base, d.carriere, d.tableau, d.placeCamion, d.placeBase = base, neuf.carriere, neuf.tableau, neuf.placeCamion, neuf.placeBase
	base.Parent = bases
	Equipe.installer(joueur, d, neuf.poste)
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
local AVANT, APRES = L.AVANT, L.APRES

-- La note ne compte que ce que le client a demandé
local function proprete(ch)
	local somme, poids = 0, 0
	local function compter(part, p)
		somme += part * p
		poids += p
	end
	if ch.demande.peinture then
		local propres = 0
		for _, p in ch.plaques do
			if p.e >= ch.fin then propres += 1 end
		end
		compter(propres / #ch.plaques, 0.85)
	end
	if ch.demande[3] then
		local jantes = 0
		for _, j in ch.jantes do jantes += 1 - j.pv end
		compter(jantes / #ch.jantes, 0.15)
	end
	if ch.interieur then
		local propres, total = 0, 0
		for _, p in ch.interieur do
			if ch.demande[p.etape] then
				total += 1
				if p.e == 4 then propres += 1 end
			end
		end
		compter(propres / total, 0.55)
	end
	return somme / poids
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
			fait += if p.e == APRES[ch.etape] then 1 else p.q
		end
	end
	ch.progression = if total == 0 then 1 else fait / total
	if C.Dedans(ch.etape) then return end
	-- La peinture retrouve son éclat au rinçage puis au séchage
	local eclat = if ch.depart >= 4 then 1 elseif ch.etape < 4 then 0 elseif ch.etape == 4 then ch.progression * 0.6 else 0.6 + ch.progression * 0.4
	local lustre = 0
	if ch.etape > C.EXTERIEUR then
		eclat, lustre = 1, ch.progression * C.Formules[ch.offre.formule].eclat
	end
	A.briller(ch.peinture, ch.couleur, eclat, ch.cire + lustre)
end

local function preparerEtape(ch, etape)
	ch.etape = etape
	ch.aFaire = {}
	if C.Dedans(etape) then
		for _, p in ch.interieur do
			if p.etape == etape and p.e == 0 then table.insert(ch.aFaire, p) end
		end
	elseif etape ~= 3 then
		for _, p in ch.plaques do
			-- Au rinçage, la mousse jamais frottée s'en va : la saleté était encore dessous.
			if etape == 4 and p.e == 1 then p.e = 0 end
			p.q = 0
			if p.e == AVANT[etape] then
				table.insert(ch.aFaire, p)
			end
		end
	end
	calculer(ch)
end

-- Trois missions différentes à chaque fois : une rapide, une plus longue, une surprise, dans le désordre
local function tirerMissions(d)
	if d.lavages == 0 then return { 6, 1, 8 } end -- pour découvrir : express, jantes, extérieur complet
	local prises = {}
	local function tirer(filtre)
		local total = 0
		for i, m in C.Missions do
			if not prises[i] and i ~= d.derniereMission and filtre(m) then total += m.chance end
		end
		local hasard = math.random() * total
		for i, m in C.Missions do
			if not prises[i] and i ~= d.derniereMission and filtre(m) then
				hasard -= m.chance
				if hasard <= 0 then
					prises[i] = true
					return i
				end
			end
		end
		return 8
	end
	local liste = { tirer(function(m) return m.duree == 1 end), tirer(function(m) return m.duree >= 2 end), tirer(function() return true end) }
	for i = 3, 2, -1 do
		local k = math.random(1, i)
		liste[i], liste[k] = liste[k], liste[i]
	end
	return liste
end

local function proposer(d)
	local missions = tirerMissions(d)
	local max = C.QuartierDebloque(d.niveau)
	local lieux = {} -- trois lieux différents, et jamais celui d'où l'on revient
	for _, l in C.Lieux do
		if l.cle ~= d.dernierLieu and max >= (l.des or 1) and max <= (l.jusqua or 6) then table.insert(lieux, math.random(1, #lieux + 1), l) end
	end
	d.offres = {}
	local vues, rare = {}, false
	for i, quartier in { max, max, math.max(1, max - 1) } do
		local q = C.Quartiers[quartier]
		local salete = math.random(1, 3)
		local modele = math.random(1, #q.voitures)
		for _ = 2, #q.voitures do -- évite de proposer deux fois la même voiture
			if vues[q.voitures[modele].nom] then modele = modele % #q.voitures + 1 end
		end
		vues[q.voitures[modele].nom] = true
		local bonus = 1 + C.BONUS_CAMION * (d.niveaux.camion - 1) + C.BONUS_GARAGE * (d.niveaux.garage - 1)
		local m = C.Missions[missions[i]]
		-- prix et XP d'un lavage extérieur normal ; la mission en donne une part
		local prix = q.paye * C.Salete[salete].bonus * bonus * (0.9 + math.random() * 0.2)
		local xp = q.xp * (1 + C.BONUS_MAISON * (d.niveaux.maison - 1))
		d.offres[i] = {
			graine = math.random(1, 1e6),
			quartier = quartier, modele = modele, salete = salete, mission = missions[i], prix = prix, xpBase = xp,
			client = C.Prenoms[math.random(1, #C.Prenoms)],
			-- La toute première cliente est toujours facile à satisfaire
			caractere = if d.lavages == 0 then 1 else math.random(1, #C.Caracteres),
			xp = math.floor(xp * m.xp), paye = math.floor(prix * m.paye),
		}
		local o = d.offres[i]
		if i == 1 and d.lavages >= 3 and math.random() < C.VIP.chance then
			o.vip = true
			o.prix *= C.VIP.paye
			o.paye *= C.VIP.paye
		end
		rare = G.tirer(d, o, i, rare) or rare
	end
	-- Plus le lieu est luxueux, plus la voiture est luxueuse
	lieux = { lieux[1], lieux[2], lieux[3] }
	table.sort(lieux, function(a, b) return a.luxe > b.luxe end)
	local rang = { 1, 2, 3 }
	table.sort(rang, function(a, b)
		local x, y = d.offres[a], d.offres[b]
		return x.quartier * 10 + x.modele > y.quartier * 10 + y.modele
	end)
	for k, i in rang do d.offres[i].lieu = lieux[k].cle end
end

-- Tire au sort ce que veut le client, selon son caractère
local BESOIN = { jantes = 3, toit = 2, capot = 2, arriere = 2, bas = 2, mousse = 1, buse = 4, tapis = 6, sieges = 7, poussiere = 8 } -- l'étape qu'il faut pour chaque demande
local function inventerDemandes(d, offre, etapes)
	local car = C.Caracteres[offre.caractere]
	local reste, demandes, dedans, principale = {}, {}, {}, nil
	local function possible(cle)
		if cle == "soin" then return #etapes >= 3 end
		return BESOIN[cle] == nil or table.find(etapes, BESOIN[cle]) ~= nil
	end
	for i, cle in car.aime do
		if possible(cle) then
			table.insert(reste, cle)
			if i == 1 and car.fixe then principale = cle end
		end
	end
	for _, cle in { "tapis", "sieges", "poussiere" } do
		if possible(cle) then table.insert(dedans, cle) end
	end
	if #reste + #dedans == 0 then table.insert(reste, "vite") end -- petite mission : il faut juste aller vite
	local nb = math.min(if #etapes <= 2 then 1 else 3, car.nb + if offre.vip then 1 else 0, #reste + #dedans)
	for i = 1, nb do
		local cle
		if #dedans > 0 and (i == nb or #reste == 0) then -- la dernière demande porte sur l'intérieur
			cle = table.remove(dedans, math.random(1, #dedans))
		else
			cle = table.remove(reste, if i == 1 and principale then 1 else math.random(1, #reste))
		end
		local dem = { cle = cle, coups = 0, bons = 0 }
		local nom
		if cle == "mousse" then -- seulement une mousse que le joueur possède
			dem.valeur = math.random(1, d.niveaux.mousse)
			nom = C.Article("mousse").niveaux[dem.valeur]
		elseif cle == "buse" then
			dem.valeur = ({ 1, 2, 4 })[math.random(1, 3)]
			nom = string.lower(C.Buses[dem.valeur].nom)
		end
		local texte = C.Demandes[cle]
		dem.phrase = if nom then string.format(texte.phrase, nom) else texte.phrase
		dem.court = if nom then string.format(texte.court, nom) else texte.court
		demandes[i] = dem
	end
	return demandes
end

-- Assis dans la voiture, le personnage attend à côté de la portière sans bouger
local function figer(joueur, oui)
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if racine then racine.Anchored = oui end
end

local function viderChantier(d)
	if d.dossier then
		d.dossier:Destroy()
		d.dossier = nil
		d.terrain.vide.Parent = rue
	end
	d.chantier, d.resultat = nil, nil
end

-- Pose l'échelle contre la voiture, du côté où se trouve « ici » (position vue depuis la voiture).
-- Renvoie l'endroit où se tenir, au pied des barreaux.
local function poserEchelle(d, ici)
	local ch = d.chantier
	local f = ch.forme
	local demiL, demil = f.L / 2, f.l / 2
	local place
	if math.abs(ici.Z) - demiL > math.abs(ici.X) - demil then -- devant ou derrière
		local sens = if ici.Z > 0 then 1 else -1
		place = CFrame.new(math.clamp(ici.X, -demil + 1, demil - 1), 0, sens * (demiL + 1.7)) * CFrame.Angles(0, -sens * math.pi / 2, 0)
	else
		local sens = if ici.X > 0 then 1 else -1
		place = CFrame.new(sens * (demil + 2), 0, math.clamp(ici.Z, -demiL + 1, demiL - 1)) * CFrame.Angles(0, if sens > 0 then 0 else math.pi, 0)
	end
	ch.echelle = D.echelle(d.dossier, ch.sol * place)
	return ch.sol * place * CFrame.new(4.4, 3.2, 0) * CFrame.Angles(0, math.pi / 2, 0)
end

-- Le joueur monte dans la voiture ou en descend
local function installer(joueur, ch, dedans)
	if dedans == (ch.assis == true) then return end
	ch.assis = dedans
	if dedans then
		if ch.echelle then
			ch.echelle:Destroy()
			ch.echelle = nil
		end
		deplacer(joueur, ch.sol * CFrame.new(ch.forme.l / 2 + 2.6, 3, 1) * CFrame.Angles(0, math.pi / 2, 0))
	end
	figer(joueur, dedans)
end

local function commencer(joueur, offre, formule)
	local d = donnees[joueur]
	local f = type(formule) == "number" and C.Formules[formule]
	offre.formule = if f and f.cle and d.coffrets[f.cle] > 0 then formule else 1
	if offre.formule > 1 then -- le haut de gamme comprend toujours tout, dehors et dedans
		offre.mission = C.MISSION_COMPLETE
		offre.paye, offre.xp = math.floor(offre.prix * C.Missions[offre.mission].paye), math.floor(offre.xpBase * C.Missions[offre.mission].xp)
	end
	local mission = C.Missions[offre.mission]
	d.derniereMission = offre.mission
	local etapes = table.clone(mission.etapes)
	if offre.formule > 1 then table.insert(etapes, #C.Etapes) end -- le lustrage
	local q = C.Quartiers[offre.quartier]
	local v = q.voitures[offre.modele]
	d.phase, d.destination, d.chez = "trajet", C.Lieux[C.LIEU[offre.lieu]].nom, nil
	d.dernierLieu = offre.lieu
	envoyer(joueur)
	precharger(joueur, d.terrain.sols[offre.lieu].Position)
	local arrivee = os.clock() + 2.9 -- le temps de la petite scène du camion
	task.wait(0.5) -- l'écran devient noir
	A.attendre(v.style, 8)
	if donnees[joueur] ~= d then return end
	viderChantier(d) -- l'ancien terrain reprend sa maison habitée
	allerA(joueur, d, offre.lieu)

	local dossier = dossierDe(joueur, Instance.new("Model"))
	dossier.Name = tostring(joueur.UserId)
	local bulle, client, parler = D.chezClient(dossier, q, d.terrain.sol, offre.lieu, offre.graine)
	local lavable = Instance.new("Folder")
	lavable.Name = "Lavable"
	lavable.Parent = dossier
	local sol = d.terrain.sol * CFrame.new(0, 0.2, 0)
	local rare = C.RARE[offre.rare]
	local couleur = C.RGB(if rare then rare.couleur else v.couleur)
	local _, peinture = A.vehicule(lavable, v.style, couleur, sol, offre.quartier >= 4 or rare ~= nil)
	-- Chaque écran dessine lui-même la boue, la mousse et l'eau (Lavage.luau) à partir de ces informations
	lavable:SetAttribute("style", v.style)
	lavable:SetAttribute("sol", sol)
	lavable:SetAttribute("salete", offre.salete)
	lavable:SetAttribute("mousse", d.choix.teinte)
	lavable:SetAttribute("rare", offre.rare)
	local demandes, zones = inventerDemandes(d, offre, etapes), {}
	for _, dem in demandes do table.insert(zones, dem.cle) end
	lavable:SetAttribute("zones", table.concat(zones, ","))
	lavable:SetAttribute("joueur", joueur.UserId)
	lavable:SetAttribute("quartier", offre.quartier)
	if donnees[joueur] ~= d then -- parti pendant le trajet
		dossier:Destroy()
		return
	end
	d.dossier = dossier
	d.terrain.vide.Parent = nil
	dossier.Parent = chantiers
	bulle.Text = "Bonjour ! C'est pour ma voiture."
	d.lieu = "client"
	d.offres, d.resultat = nil, nil
	d.chantier = {
		offre = offre, voiture = v, salete = offre.salete, plaques = L.points(v.style, sol), jantes = L.roues(v.style, sol), lavable = lavable, publie = {}, bulle = bulle,
		forme = Formes[v.style], sol = sol, client = client, peinture = peinture, couleur = couleur, cire = d.niveaux.cire + (if rare then rare.eclat else 0),
	}
	local ch = d.chantier
	ch.demandes, ch.parler, ch.debut = demandes, parler, os.clock()
	ch.etapes, ch.rang, ch.depart, ch.fin, ch.demande = etapes, 1, mission.depart, 4, {}
	local dehors = 0 -- nombre d'étapes faites sur la carrosserie
	for _, e in etapes do
		ch.demande[e] = true
		if e <= C.EXTERIEUR then dehors += 1 end
		if e ~= 3 and e <= C.EXTERIEUR then
			ch.demande.peinture = true
			ch.fin = APRES[e] -- une voiture rincée mais pas séchée est quand même « finie » si c'est ce qui était demandé
		elseif C.Dedans(e) then
			ch.demande.dedans = true
		end
	end
	for _, p in ch.plaques do p.e = mission.depart end
	if not ch.demande[3] then
		for _, j in ch.jantes do j.pv = 0 end
	end
	if ch.demande.dedans then
		ch.interieur = N.points(v.style, sol)
		for _, p in ch.interieur do
			if not ch.demande[p.etape] then p.e = 4 end
		end
	end
	ch.limite = C.TEMPS_PRESSE.fixe * (0.4 + 0.12 * math.min(5, #etapes)) + C.TEMPS_PRESSE.parPoint * (#ch.plaques * dehors / C.EXTERIEUR + (if ch.interieur then #ch.interieur * (#etapes - dehors) / 3 + 25 else 0)) -- 25 s pour aller chercher le kit
	L.marquer(ch.plaques, table.concat(zones, ","))
	preparerEtape(ch, etapes[1])
	publier(ch)
	garerCamion(joueur)
	deplacer(joueur, placeDuJoueur(d))
	task.wait(math.max(0, arrivee - os.clock()))
	if donnees[joueur] ~= d then return end
	d.phase = "travail"
	ch.debut = os.clock()
	parler.Enabled = true
	envoyer(joueur)
	if client then client:SetAttribute("scene", "arrive") end -- le client sort de chez lui
end

local function rentrer(joueur)
	local d = donnees[joueur]
	figer(joueur, false)
	d.phase, d.destination, d.chez = "trajet", "Ma base", nil
	envoyer(joueur)
	precharger(joueur, d.terrain.base.Position)
	task.wait(0.5)
	if donnees[joueur] ~= d then return end
	viderChantier(d)
	allerA(joueur, d, nil)
	d.lieu = "base"
	if d.vitrine ~= C.QuartierDebloque(d.niveau) then construireBase(joueur) end -- une nouvelle voiture sur le podium
	garerCamion(joueur)
	deplacer(joueur, placeDuJoueur(d))
	task.wait(1.5)
	if donnees[joueur] ~= d then return end
	d.phase = "libre"
	proposer(d)
	envoyer(joueur)
end

local function terminer(joueur)
	local d = donnees[joueur]
	figer(joueur, false)
	local ch = d.chantier
	local note, inspection = proprete(ch), bilan(ch, true) -- avant de toucher à quoi que ce soit
	if ch.fin < 4 then -- lavage express : les dernières gouttes sèchent au soleil
		for _, p in ch.plaques do
			if p.e == ch.fin then p.e, p.q = 4, 0 end
		end
		A.briller(ch.peinture, ch.couleur, 1, ch.cire)
	end
	local etoiles = 1
	for i, seuil in C.SeuilsEtoiles do
		if note >= seuil - 1e-6 then etoiles = i end
	end
	local formule = C.Formules[ch.offre.formule]
	if formule.cle then d.coffrets[formule.cle] -= 1 end -- le coffret est utilisé seulement quand la voiture est finie
	local prixClient = ch.offre.paye * formule.paye
	local paye = math.floor(prixClient * C.PartPayee[etoiles])
	local pourboire = if etoiles == 5 then math.floor(prixClient * C.Pourboire[d.niveaux.cire]) else 0
	-- Le client inspecte ce qu'il avait demandé (il faut lui avoir parlé pour toucher le bonus)
	local car = C.Caracteres[ch.offre.caractere]
	local reussies = 0
	for _, i in inspection do
		if i.ok then reussies += 1 end
	end
	local tout = reussies == #inspection
	local bonus = if ch.parle then math.floor(paye * car.bonus * reussies) else 0
	local defi = if ch.defi then (if tout then math.floor(paye * C.DEFI) else 0) else 0
	d.serie = if etoiles == 5 then d.serie + 1 else 0
	local bonusSerie = math.floor(paye * C.SERIE.bonus * math.clamp(d.serie - 1, 0, C.SERIE.max))
	local reaction = if etoiles <= 2 then C.Reactions[etoiles] elseif not ch.parle then C.Reactions[etoiles]
		elseif tout then car.content elseif reussies == 0 then car.decu else C.Reactions[etoiles]
	local xp = math.floor(ch.offre.xp * C.PartXp[etoiles])
	local avant, niveauAvant, prime = C.QuartierDebloque(d.niveau), d.niveau, 0
	d.xp += xp
	while d.xp >= C.XpPour(d.niveau) do
		d.xp -= C.XpPour(d.niveau)
		d.niveau += 1
		prime += C.PRIME_NIVEAU * d.niveau
	end
	local total = paye + pourboire + prime + bonus + defi + bonusSerie
	local bonusAmis, bonusPass = B.voitureFinie(d, total - prime, etoiles, reussies, ch.parle, ch.offre.lieu)
	d.argent += total + bonusAmis + bonusPass
	B.compta(d, total + bonusAmis + bonusPass, "Gameplay", "lavage")
	local merite = prime + math.floor((total - prime) / formule.paye) -- le classement ne compte pas l'avantage acheté en Robux
	d.gagne += merite
	d.lavages += 1
	local album = G.voitureFinie(joueur, d, ch.offre, merite, etoiles)
	compter(joueur, if d.lavages == 1 then 5 else 6)
	d.totalEtoiles += etoiles
	local apres = C.QuartierDebloque(d.niveau)
	ch.bulle.Text = if etoiles >= 3 and not string.find(reaction, "erci") then "Merci !  •  " .. reaction else reaction
	ch.parler.Enabled = false
	if ch.client then -- il ressort de chez lui
		ch.client:SetAttribute("ravi", etoiles >= 4)
		ch.client:SetAttribute("scene", "fini")
	end
	d.resultat = {
		etoiles = etoiles, proprete = note, paye = paye, pourboire = pourboire, xp = xp, prime = prime,
		reaction = reaction, client = ch.offre.client, inspection = inspection, parle = ch.parle, bonus = bonus, defi = defi,
		serie = d.serie, bonusSerie = bonusSerie, bonusAmis = bonusAmis, bonusPass = bonusPass, formule = ch.offre.formule, album = album, rare = ch.offre.rare, aide = ch.aide,
		avant = { quartier = ch.offre.quartier, modele = ch.offre.modele, salete = ch.offre.salete, mission = ch.offre.mission }, -- photo « avant »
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
	if ch.rang >= #ch.etapes then
		terminer(joueur)
	else
		compter(joueur, 4)
		ch.rang += 1
		preparerEtape(ch, ch.etapes[ch.rang])
		if ch.assis and not C.Dedans(ch.etape) then installer(joueur, ch, false) end
		local remarques = C.Caracteres[ch.offre.caractere].remarques
		ch.bulle.Text = remarques[math.random(1, #remarques)]
		envoyer(joueur)
	end
end

local avancer
-- Le joueur utilise son outil à un endroit de la voiture
local function utiliser(joueur, position, axe)
	local d = donnees[joueur]
	if not d or d.phase ~= "travail" or typeof(position) ~= "Vector3" or position ~= position then return end
	local ch = d.chantier
	local infos = C.Etapes[ch.etape]

	-- Sécurité : pas trop vite, pas de trop loin
	local maintenant = os.clock()
	if maintenant - d.dernierGeste < 0.06 then return end
	d.dernierGeste = maintenant
	local perso = joueur.Character
	local dedans = C.Dedans(ch.etape)
	if dedans and not ch.assis then return end
	local depuis = if dedans then ch.sol.Position else perso and perso:GetPivot().Position
	if not depuis or (depuis - position).Magnitude > infos.portee + 6 then return end

	if typeof(axe) ~= "Vector3" or axe ~= axe or math.abs(axe.Magnitude - 1) > 0.1 then axe = Vector3.yAxis end
	if dedans then
		N.frapper(ch.interieur, ch.etape, position, N.reglage(d.niveaux.interieur))
	elseif ch.etape == 3 then
		L.frapperRoue(ch.jantes, position, C.ForceBrosse[d.niveaux.brosse])
	else
		for _, dem in ch.demandes do -- le client regarde quelle mousse et quelle buse on utilise
			if (dem.cle == "mousse" and ch.etape == 1) or (dem.cle == "buse" and ch.etape == 4) then
				dem.coups += 1
				if d.choix[dem.cle] == dem.valeur then dem.bons += 1 end
			end
		end
		L.frapper(ch.plaques, ch.etape, position, axe, L.reglage(ch.etape, d.niveaux, d.choix.buse, ch.salete))
	end

	avancer(joueur, d, ch)
end
evOutil.OnServerEvent:Connect(utiliser)

-- L'étape a avancé : on recompte, et on passe à la suite si c'est fini
function avancer(joueur, d, ch)
	calculer(ch)
	if ch.progression >= C.FINIR_SEUL then
		if ch.etape == 3 then
			for _, j in ch.jantes do j.pv = 0 end
		end
		for _, p in ch.aFaire do
			if p.e == AVANT[ch.etape] then p.e, p.q = APRES[ch.etape], 0 end
		end
		calculer(ch)
		etapeSuivante(joueur)
	else
		d.aEnvoyer = true
	end
end

---------------------------------------------------------------
-- COUP DE MAIN : aller voir un autre joueur qui travaille, et l'aider
---------------------------------------------------------------
local function placeChez(ch) -- à côté de la voiture de l'autre joueur, face à elle
	return ch.sol * CFrame.new(ch.forme.l / 2 + 7, 3.2, 3) * CFrame.Angles(0, math.pi / 2, 0)
end
local function visiter(joueur, d, id)
	local autre = type(id) == "number" and Players:GetPlayerByUserId(id)
	local a = autre and donnees[autre]
	if not a or a == d or d.phase ~= "libre" or a.phase ~= "travail" then return end
	d.phase, d.destination, d.chez = "trajet", autre.DisplayName, id
	envoyer(joueur)
	precharger(joueur, a.chantier.sol.Position)
	task.wait(1)
	if donnees[joueur] ~= d then return end
	if donnees[autre] ~= a or a.phase ~= "travail" then -- il est parti pendant le trajet
		d.phase = "libre"
		if d.lieu == "base" then d.chez = nil end
		envoyer(joueur)
		return
	end
	allerA(joueur, d, a.decor)
	d.lieu = "client"
	deplacer(joueur, placeChez(a.chantier))
	task.wait(0.8)
	if donnees[joueur] ~= d then return end
	d.phase = "libre"
	envoyer(joueur)
end
local function coupDeMain(joueur, d)
	local autre = d.chez and Players:GetPlayerByUserId(d.chez)
	local a = autre and donnees[autre]
	local perso, maintenant = joueur.Character, os.clock()
	if not a or d.phase ~= "libre" or a.phase ~= "travail" or not perso then return end
	local ch = a.chantier
	if (perso:GetPivot().Position - ch.sol.Position).Magnitude > 26 or maintenant - (d.dernierCoup or -99) < C.AIDE.attente then return end
	ch.aides = ch.aides or {}
	local fois = ch.aides[joueur.UserId] or 0
	if fois >= C.AIDE.max then return end
	d.dernierCoup, ch.aides[joueur.UserId] = maintenant, fois + 1
	if ch.etape == 3 then
		for _, j in ch.jantes do
			if j.pv > 0 then
				j.pv = 0
				break
			end
		end
	else -- les endroits les plus proches de celui qui aide
		local ici, reste = perso:GetPivot().Position, {}
		for _, p in ch.aFaire do
			if p.e == AVANT[ch.etape] or C.Dedans(ch.etape) and p.e ~= 4 then table.insert(reste, p) end
		end
		table.sort(reste, function(x, y) return (x.position - ici).Magnitude < (y.position - ici).Magnitude end)
		for i = 1, math.min(#reste, math.ceil(#ch.aFaire * C.AIDE.part)) do reste[i].e, reste[i].q = APRES[ch.etape], 0 end
	end
	local gain = math.max(1, math.floor(ch.offre.paye * C.AIDE.paye))
	d.argent += gain
	B.compta(d, gain, "Gameplay", "coup de main")
	ch.aide = joueur.DisplayName
	G.annoncer(joueur, "+" .. gain .. " $", "argent")
	G.annoncer(autre, joueur.DisplayName .. " t'aide !", "bravo")
	afficherCarriere(d)
	envoyer(joueur)
	avancer(autre, a, ch)
end

---------------------------------------------------------------
-- BOUTONS
---------------------------------------------------------------
-- Le joueur a cliqué sur un objet de son camion : mousse, buse ou peinture
function choisir(joueur, cle, valeur)
	local d = donnees[joueur]
	if not d or d.phase == "trajet" or type(valeur) ~= "number" then return end
	if cle == "kit" then
		if d.phase == "travail" and d.chantier.interieur and not d.chantier.kit then
			d.chantier.kit = true
			garerCamion(joueur)
			envoyer(joueur)
		end
		return
	end
	local permis = if cle == "mousse" then valeur <= d.niveaux.mousse
		elseif cle == "buse" then C.Buses[valeur] ~= nil and C.Buses[valeur].jet <= d.niveaux.jet
		elseif cle == "peinture" then valeur <= C.PeinturesOuvertes(d.niveaux.camion) else false
	if not permis or d.choix[cle] == valeur and not (cle == "mousse" and d.style.mousse) then return end
	d.choix[cle] = valeur
	if cle == "mousse" then d.style.mousse = nil end -- il reprend une mousse normale
	G.teinter(d)
	garerCamion(joueur)
	envoyer(joueur)
end

local niveauMax = {}
for _, article in C.Boutique do
	niveauMax[article.cle] = #article.niveaux
end

evAction.OnServerEvent:Connect(function(joueur, action, valeur, formule)
	local d = donnees[joueur]
	if not d then return end
	local disponible = d.phase == "libre" or d.phase == "resultat"
	if action == "suivant" then
		if d.phase == "travail" and d.chantier.progression >= C.PASSER_DES then
			d.chantier.saute = true
			etapeSuivante(joueur)
		end
	elseif action == "rentrer" then
		if d.lieu == "client" and (disponible or d.phase == "travail") then
			rentrer(joueur)
		end
	elseif action == "parler" then
		local ch, perso = d.chantier, joueur.Character
		if d.phase == "travail" and perso and not ch.parle and (perso:GetPivot().Position - ch.parler.Parent.Position).Magnitude < 40 then
			ch.parle = true
			if ch.client then ch.client:SetAttribute("scene", "parle") end
			ch.bulle.Text = if ch.interieur then "Tenez, voici les clés !" else "Merci de m'écouter !"
			compter(joueur, 3)
			envoyer(joueur)
		end
	elseif action == "defi" then
		-- Le défi se prend avant de commencer à frotter
		if d.phase == "travail" and d.chantier.parle and not d.chantier.defi and d.chantier.rang == 1 then
			d.chantier.defi = true
			d.chantier.bulle.Text = "Défi accepté !"
			envoyer(joueur)
		end
	elseif action == "cadeau" then
		if d.cadeau then
			d.argent += d.cadeau
			B.compta(d, d.cadeau, "TimedReward", "cadeau du jour")
			d.cadeau = nil
			d.jourCadeau = d.aujourdhui
			afficherCarriere(d)
			envoyer(joueur)
		end
	elseif action == "entrer" then -- monter dans la voiture ou en descendre
		local ch, perso, maintenant = d.chantier, joueur.Character, os.clock()
		if d.phase == "travail" and C.Dedans(ch.etape) and perso and maintenant - (d.dernierePorte or 0) > 0.6 then
			local pres = (perso:GetPivot().Position - ch.sol.Position).Magnitude < 22
			if ch.assis or (ch.parle and ch.kit and pres) then
				d.dernierePorte = maintenant
				installer(joueur, ch, not ch.assis)
				envoyer(joueur)
			end
		end
	elseif action == "kit" then -- ramassé avec la touche, à côté du camion
		local perso = joueur.Character
		if d.phase == "travail" and perso and (perso:GetPivot().Position - (d.terrain.sol * PLACE_CAMION * D.PLACE_KIT).Position).Magnitude < 16 then
			choisir(joueur, "kit", 1)
		end
	elseif action == "echelle" then
		local perso, maintenant = joueur.Character, os.clock()
		if d.phase == "travail" and not C.Dedans(d.chantier.etape) and perso and maintenant - (d.derniereEchelle or 0) > 0.6 then
			local ici = d.chantier.sol:PointToObjectSpace(perso:GetPivot().Position)
			d.derniereEchelle = maintenant
			if d.chantier.echelle then -- déjà sortie : on la range
				d.chantier.echelle:Destroy()
				d.chantier.echelle = nil
				envoyer(joueur)
			elseif ici.Magnitude < 40 then
				deplacer(joueur, poserEchelle(d, ici))
				envoyer(joueur)
			end
		end
	elseif action == "accepter" then
		local offre = disponible and type(valeur) == "number" and d.offres and d.offres[valeur]
		if offre then
			compter(joueur, 2)
			commencer(joueur, offre, formule)
		end
	elseif action == "acheter" then
		if type(valeur) ~= "string" or not niveauMax[valeur] then return end
		local niveau = d.niveaux[valeur]
		local prix = C.PrixDe(valeur, niveau)
		if niveau < niveauMax[valeur] and d.argent >= prix then
			d.argent -= prix
			B.compta(d, -prix, "Shop", valeur)
			d.niveaux[valeur] = niveau + 1
			compter(joueur, 7)
			if valeur == "mousse" then -- on essaie tout de suite la nouvelle mousse
				d.choix.mousse = niveau + 1
				d.style.mousse = nil
				G.teinter(d)
			end
			construireBase(joueur) -- le nouveau matériel est exposé tout de suite dans l'atelier
			if (valeur == "maison" or valeur == "garage") and d.lieu == "base" and d.phase ~= "trajet" then
				deplacer(joueur, d.placeBase)
			end
			envoyer(joueur)
			if valeur ~= "maison" and valeur ~= "garage" and d.phase ~= "trajet" then
				garerCamion(joueur) -- le nouveau matériel apparaît tout de suite dans le camion
			end
		end
	elseif action == "test" then
		if RunService:IsStudio() then -- jamais dans le jeu publié
			d.argent += 100000
			for cle in d.coffrets do d.coffrets[cle] += 3 end
			afficherCarriere(d)
			envoyer(joueur)
		end
	elseif action == "pret" then
		envoyer(joueur)
	elseif action == "visiter" then
		visiter(joueur, d, valeur)
	elseif action == "coupDeMain" then
		coupDeMain(joueur, d)
	else
		B.action(joueur, d, action, valeur)
		G.action(joueur, d, action, valeur)
	end
end)

---------------------------------------------------------------
-- ARRIVÉE, DÉPART, SAUVEGARDE
---------------------------------------------------------------
local function contenu(d)
	return {
		argent = d.argent, gagne = d.gagne, niveau = d.niveau, xp = d.xp, niveaux = d.niveaux, choix = d.choix,
		lavages = d.lavages, totalEtoiles = d.totalEtoiles, recus = d.recus, coffrets = d.coffrets, serie = d.serie, jourCadeau = d.jourCadeau, jours = d.jours, bonus = B.garder(d), progres = G.garder(d), employes = Equipe.garder(d),
	}
end
local function ecrire(joueur, d, fin)
	for essai = 1, 3 do -- Roblox a parfois un petit souci : on insiste avant d'abandonner
		local r = Sauvegarde.ecrire(magasin, "j_" .. joueur.UserId, d.session, function() return contenu(d) end, fin)
		if r == "perdu" then -- le joueur a une partie plus récente sur un autre serveur : celle-ci n'écrit plus rien
			d.peutSauver = false
			if joueur.Parent and not fin then
				joueur:Kick("Your game is open on another server, please rejoin!  •  Ta partie est ouverte sur un autre serveur, relance le jeu !")
			end
			return false
		end
		if r == "ok" then
			if d.sauvegarde then
				d.sauvegarde = nil
				envoyer(joueur)
			end
			G.sauver(joueur, d)
			if okRang then
				pcall(function()
					rangs:SetAsync(tostring(joueur.UserId), math.floor(d.gagne))
				end)
			end
			return true
		end
		if essai < 3 then task.wait(essai) end
	end
	if not d.sauvegarde then -- le joueur est prévenu, et on réessaie toutes les 20 secondes
		d.sauvegarde = "ecriture"
		envoyer(joueur)
	end
	return false
end
-- Une seule écriture à la fois par joueur. dernier = il s'en va : après celle-là, plus rien n'est écrit.
local function sauver(joueur, dernier)
	local d = donnees[joueur]
	if not (d and d.peutSauver) then return false end
	while d.ecrit do task.wait(0.1) end
	if d.parti then return dernier == true end
	if not d.peutSauver then return false end
	dernier = dernier or not joueur.Parent -- déjà parti : cette écriture ferme aussi la partie
	d.ecrit = true
	local sansErreur, ok = pcall(ecrire, joueur, d, dernier)
	d.ecrit = nil
	ok = sansErreur and ok
	d.parti = dernier and ok
	return ok
end

-- Packs de pièces achetés en Robux : jamais donnés deux fois, jamais perdus
local piecesDuPack = {}
for _, pack in C.Packs do
	if pack.id > 0 then piecesDuPack[pack.id] = pack.pieces end
end
local coffretDuProduit = {}
for _, f in C.Formules do
	if f.id and f.id > 0 then coffretDuProduit[f.id] = f end
end
MarketplaceService.ProcessReceipt = function(recu)
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	local d = joueur and donnees[joueur]
	local pieces = piecesDuPack[recu.ProductId]
	local coffret = coffretDuProduit[recu.ProductId]
	local depart = C.DEPART.id > 0 and recu.ProductId == C.DEPART.id
	local style = C.STYLE.id > 0 and recu.ProductId == C.STYLE.id
	if not d or not (pieces or coffret or depart or style) or not d.peutSauver then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not table.find(d.recus, recu.PurchaseId) then
		if depart then
			B.packDeDepart(d)
			B.compta(d, C.DEPART.pieces, "IAP", "pack de départ")
		elseif style then
			G.packStyle(d)
			task.spawn(garerCamion, joueur)
		elseif coffret then
			d.coffrets[coffret.cle] += coffret.lot
		else
			d.argent += pieces
			B.compta(d, pieces, "IAP", "pack " .. pieces)
		end
		table.insert(d.recus, recu.PurchaseId)
		if #d.recus > 60 then table.remove(d.recus, 1) end
		afficherCarriere(d)
		envoyer(joueur)
	end
	return if sauver(joueur) then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

local function arrivee(joueur)
	local cle = "j_" .. joueur.UserId
	local lu, s, nouveau, session = false, nil, false, nil
	if okStore then lu, s, nouveau, session = Sauvegarde.ouvrir(magasin, cle, joueur) end
	s = s or {}
	local function refermer() -- il ne jouera pas ici : on rend sa partie telle qu'on l'a lue
		if not lu then return end
		s.session = nil
		for essai = 1, 3 do
			if Sauvegarde.ecrire(magasin, cle, session, function() return s end, true) ~= "echec" then break end
			task.wait(essai)
		end
	end
	if not joueur.Parent then
		refermer()
		return
	end

	local terrain
	-- On remplit la rue en partant du centre : le premier arrivé est au cœur du village
	local ordre = table.clone(terrains)
	table.sort(ordre, function(a, b) return math.abs(a.sol.Position.X + 1) < math.abs(b.sol.Position.X + 1) end)
	for _, t in ordre do
		if not t.proprietaire then
			terrain = t
			break
		end
	end
	if not terrain then
		joueur:Kick("This server is full, please rejoin!  •  Ce serveur est plein, relance le jeu !")
		refermer()
		return
	end
	terrain.proprietaire = joueur

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local gagneStat = Instance.new("IntValue") -- la première colonne classe les joueurs
	gagneStat.Name = "Earned"
	gagneStat.Parent = stats
	local niveauStat = Instance.new("IntValue")
	niveauStat.Name = "Level"
	niveauStat.Parent = stats
	local argentStat = Instance.new("IntValue")
	argentStat.Name = "Cash"
	argentStat.Parent = stats
	stats.Parent = joueur

	local niveaux = {}
	for _, article in C.Boutique do
		niveaux[article.cle] = math.clamp((s.niveaux or {})[article.cle] or 1, 1, #article.niveaux)
	end
	local c = s.choix or {}
	local choix = {
		mousse = math.clamp(c.mousse or niveaux.mousse, 1, niveaux.mousse),
		buse = if C.Buses[c.buse] and C.Buses[c.buse].jet <= niveaux.jet then c.buse else C.BUSE_DEPART,
		peinture = math.clamp(c.peinture or 1, 1, math.min(#C.Peintures, C.PeinturesOuvertes(niveaux.camion))),
	}
	local d = {
		choix = choix,
		terrain = terrain, argentStat = argentStat, gagneStat = gagneStat, niveauStat = niveauStat, niveaux = niveaux,
		argent = s.argent or 0, gagne = s.gagne or 0, niveau = s.niveau or 1, xp = s.xp or 0, recus = s.recus or {},
		lavages = s.lavages or 0, totalEtoiles = s.totalEtoiles or 0,
		lieu = "base", phase = "libre", dernierGeste = 0,
		-- Si la lecture échoue, on ne sauvegarde pas : on n'écrase jamais une vraie partie.
		peutSauver = lu, nouveau = nouveau, session = session,
		sauvegarde = if lu then nil elseif RunService:IsStudio() then "studio" else "lecture",
	}
	d.coffrets = {}
	for _, f in C.Formules do
		if f.cle then d.coffrets[f.cle] = math.max(0, (s.coffrets or {})[f.cle] or 0) end
	end
	d.serie, d.jours, d.jourCadeau = s.serie or 0, s.jours or 0, s.jourCadeau or 0
	d.aujourdhui = os.time() // 86400
	if lu and d.jourCadeau < d.aujourdhui then -- cadeau du jour : il grossit si on revient tous les jours
		d.jours = if d.jourCadeau == d.aujourdhui - 1 then math.min(C.CADEAU.joursMax, d.jours + 1) else 1
		d.cadeau = math.floor(C.Quartiers[C.QuartierDebloque(d.niveau)].paye * (1 + C.CADEAU.parJour * d.jours))
	end
	B.charger(d, s.bonus)
	G.charger(d, s.progres)
	Equipe.charger(d, s.employes)
	donnees[joueur] = d
	compter(joueur, 1)
	proposer(d)
	construireBase(joueur)
	garerCamion(joueur)

	joueur.RespawnLocation = terrain.depart
	joueur.CharacterAdded:Connect(function(perso)
		task.wait(0.2)
		if perso.Parent and donnees[joueur] == d then
			B.badge(joueur, d, moyenne(d))
			perso:PivotTo(placeDuJoueur(d))
			if d.chantier and d.chantier.assis then -- réapparu : il n'est plus dans la voiture
				d.chantier.assis = false
				envoyer(joueur)
			end
		end
	end)
	deplacer(joueur, placeDuJoueur(d))
	envoyer(joueur)
	B.badge(joueur, d, moyenne(d))
	B.arriver(joueur)
end

local function depart(joueur)
	sauver(joueur, true)
	local d = donnees[joueur]
	donnees[joueur] = nil
	if not d then return end
	B.partir(joueur)
	d.terrain.proprietaire = nil
	afficherClassement()
	d.base:Destroy()
	if d.camion then d.camion:Destroy() end
	viderChantier(d)
end

B.brancher(donnees, envoyer, afficherCarriere)
G.brancher(donnees, envoyer, afficherCarriere, garerCamion)
Equipe.brancher(donnees, envoyer, afficherCarriere, B.compta, G.annoncer)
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
		end
		G.lire()
		afficherClassement()
		task.wait(120)
	end
end)
task.spawn(function() -- les employés travaillent
	while true do
		task.wait(5)
		Equipe.tour()
	end
end)
task.spawn(function() -- le panneau tourne
	while true do
		task.wait(12)
		afficherClassement()
	end
end)
task.spawn(function()
	local tour = 0
	while true do
		task.wait(20)
		tour += 1
		for joueur, d in table.clone(donnees) do -- toutes les 2 minutes, ou 20 secondes après un échec
			if tour % 6 == 0 or d.sauvegarde == "ecriture" then task.spawn(sauver, joueur) end
		end
	end
end)
game:BindToClose(function()
	local restants = 0
	for joueur in table.clone(donnees) do
		restants += 1
		task.spawn(function()
			sauver(joueur, true)
			restants -= 1
		end)
	end
	while restants > 0 do
		task.wait(0.1)
	end
end)
