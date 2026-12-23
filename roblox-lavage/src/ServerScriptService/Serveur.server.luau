--[[ SERVEUR : clients, lavage, notes, argent, boutique, sauvegarde ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")

local C = require(ReplicatedStorage:WaitForChild("Config"))
local F = require(ReplicatedStorage:WaitForChild("Fabrique"))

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
-- LA RUE
---------------------------------------------------------------
for _, objet in workspace:GetDescendants() do
	if objet:IsA("SpawnLocation") then
		objet:Destroy()
	end
end
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.5
local rue = Instance.new("Folder")
rue.Name = "Rue"
rue.Parent = workspace
local chantiers = Instance.new("Folder")
chantiers.Name = "Chantiers"
chantiers.Parent = workspace

local ECART = 130
local largeur = C.NOMBRE_TERRAINS * ECART + 100
F.bloc(rue, Vector3.new(largeur, 2, 260), CFrame.new(0, -1, 0), Color3.fromRGB(100, 165, 80), Enum.Material.Grass)
F.bloc(rue, Vector3.new(largeur, 0.3, 30), CFrame.new(0, 0.05, 54), Color3.fromRGB(60, 60, 66), Enum.Material.Asphalt)
F.bloc(rue, Vector3.new(largeur, 0.4, 5), CFrame.new(0, 0.1, 37), Color3.fromRGB(190, 190, 195), Enum.Material.Concrete)
for x = -largeur / 2 + 10, largeur / 2 - 10, 16 do
	F.bloc(rue, Vector3.new(7, 0.1, 0.8), CFrame.new(x, 0.22, 54), Color3.new(1, 1, 1))
end

local terrains = {}
for i = 1, C.NOMBRE_TERRAINS do
	local sol = CFrame.new((i - (C.NOMBRE_TERRAINS + 1) / 2) * ECART, 0, 0)
	local s = Instance.new("SpawnLocation")
	s.Size = Vector3.new(6, 0.2, 6)
	s.CFrame = sol * CFrame.new(0, 0.12, 24)
	s.Anchored = true
	s.Neutral = true
	s.Transparency = 1
	s.CanCollide = false
	s.Parent = rue
	terrains[i] = { sol = sol, depart = s }
end

---------------------------------------------------------------
-- DONNÉES DES JOUEURS
---------------------------------------------------------------
local donnees = {}
local okStore, magasin = pcall(function()
	return DataStoreService:GetDataStore("LavageDomicile_v1")
end)

local function envoyer(joueur)
	local d = donnees[joueur]
	if not d then return end
	d.aEnvoyer = false
	local ch = d.chantier
	evEtat:FireClient(joueur, {
		phase = d.phase, argent = d.argent, reputation = d.reputation, niveaux = d.niveaux,
		lavages = d.lavages, moyenne = if d.lavages > 0 then d.totalEtoiles / d.lavages else 0,
		etape = ch and ch.etape, progression = ch and ch.progression, voiture = ch and ch.voiture.nom,
		offres = d.offres, resultat = d.resultat,
	})
end

---------------------------------------------------------------
-- ASPECT DE LA SALETÉ : 0 sale, 1 mousse, 2 savon, 3 mouillé, 4 propre
---------------------------------------------------------------
local function peindre(p, etat, niveauMousse)
	local part = p.part
	p.etat = etat
	local epaisseur = 0
	if etat == 0 then
		local n = math.random(-14, 14)
		part.Color = Color3.fromRGB(104 + n, 78 + n, 50 + n)
		part.Material = Enum.Material.Ground
		part.Transparency = 0
	elseif etat == 1 then
		local mousse = C.RGB(C.CouleurMousse[niveauMousse])
		part.Color = mousse:Lerp(Color3.new(1, 1, 1), math.random() * 0.45)
		part.Material = Enum.Material.Snow
		part.Transparency = 0
		epaisseur = 0.25 + math.random() * 0.35
	elseif etat == 2 then
		part.Color = Color3.fromRGB(235, 240, 245)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.6
	elseif etat == 3 then
		part.Color = Color3.fromRGB(95, 175, 240)
		part.Material = Enum.Material.SmoothPlastic
		part.Transparency = 0.55
	else
		part.Transparency = 1
	end
	part.Size = p.base + p.normale * epaisseur
end

---------------------------------------------------------------
-- UN CHANTIER (une voiture chez un client)
---------------------------------------------------------------
local ETAT_APRES = { 1, 2, nil, 3, 4 } -- état obtenu par chaque étape (l'étape 3 = jantes)
local AVANT = { 0, 1, nil, 2, 3 }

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
			if p.etat == ETAT_APRES[ch.etape] then fait += 1 end
		end
	end
	ch.progression = if total == 0 then 1 else fait / total
end

local function preparerEtape(ch, etape)
	ch.etape = etape
	ch.aFaire = {}
	if etape ~= 3 then
		for _, p in ch.plaques do
			-- Au rinçage, la mousse jamais frottée s'en va : la saleté était encore dessous.
			if etape == 4 and p.etat == 1 then
				peindre(p, 0)
			end
			if p.etat == AVANT[etape] then
				p.pv = if etape == 2 then ch.salete else 1
				table.insert(ch.aFaire, p)
			end
		end
	end
	calculer(ch)
end

local function commencer(joueur, offre)
	local d = donnees[joueur]
	local t = d.terrain
	if t.dossier then t.dossier:Destroy() end
	local q = C.Quartiers[offre.quartier]
	local v = q.voitures[offre.modele]
	local dossier = Instance.new("Folder")
	dossier.Name = tostring(joueur.UserId)
	t.dossier = dossier
	local sol = t.sol * CFrame.new(0, 0.2, 0)
	local bulle = F.decor(dossier, q, t.sol)
	local lavable = Instance.new("Folder")
	lavable.Name = "Lavable"
	lavable.Parent = dossier
	local _, boites, roues = F.voiture(lavable, v, sol)
	local plaques, jantes = F.salete(lavable, sol, boites, roues)
	for _, p in plaques do
		peindre(p, 0)
	end
	bulle.Text = "Bonjour ! Ma " .. v.nom .. " est " .. string.lower(C.Salete[offre.salete].nom) .. "..."
	dossier.Parent = chantiers

	d.chantier = { offre = offre, voiture = v, salete = offre.salete, plaques = plaques, jantes = jantes, bulle = bulle }
	d.phase = "travail"
	d.offres, d.resultat = nil, nil
	preparerEtape(d.chantier, 1)
	local perso = joueur.Character
	if perso then
		perso:PivotTo(t.depart.CFrame * CFrame.new(0, 3.5, 0))
	end
	envoyer(joueur)
end

local function proposer(joueur)
	local d = donnees[joueur]
	local max = C.QuartierDebloque(d.reputation)
	d.offres = {}
	for i, quartier in { max, max, math.max(1, max - 1) } do
		local q = C.Quartiers[quartier]
		local salete = math.random(1, 3)
		d.offres[i] = {
			quartier = quartier, modele = math.random(1, #q.voitures), salete = salete,
			client = C.Prenoms[math.random(1, #C.Prenoms)],
			paye = math.floor(q.paye * C.Salete[salete].bonus * (0.9 + math.random() * 0.2)),
		}
	end
	d.phase = "offres"
	envoyer(joueur)
end

local function terminer(joueur)
	local d = donnees[joueur]
	local ch = d.chantier
	-- Propreté : les plaques comptent pour 85 %, les jantes pour 15 %
	local propres = 0
	for _, p in ch.plaques do
		if p.etat == 4 then propres += 1 end
	end
	local jantes = 0
	for _, j in ch.jantes do
		jantes += 1 - j.pv
	end
	local proprete = 0.85 * propres / #ch.plaques + 0.15 * jantes / #ch.jantes
	local etoiles = 1
	for i, seuil in C.SeuilsEtoiles do
		if proprete >= seuil - 1e-6 then etoiles = i end
	end
	local paye = math.floor(ch.offre.paye * C.PartPayee[etoiles])
	local pourboire = if etoiles == 5 then math.floor(ch.offre.paye * C.Pourboire[d.niveaux.cire]) else 0
	local avant = C.QuartierDebloque(d.reputation)
	d.argent += paye + pourboire
	d.reputation = math.max(0, d.reputation + C.Reputation[etoiles])
	d.lavages += 1
	d.totalEtoiles += etoiles
	local apres = C.QuartierDebloque(d.reputation)
	ch.bulle.Text = C.Reactions[etoiles]
	d.resultat = {
		etoiles = etoiles, proprete = proprete, paye = paye, pourboire = pourboire,
		reaction = C.Reactions[etoiles], client = ch.offre.client,
		nouveau = if apres > avant then C.Quartiers[apres].nom else nil,
	}
	d.phase = "resultat"
	joueur:SetAttribute("Etoiles", etoiles)
	d.argentStat.Value = d.argent
	d.reputationStat.Value = d.reputation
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
			if j.pv > 0 and (j.part.Position - position).Magnitude < 2.6 then
				j.pv = math.max(0, j.pv - 0.09 * C.ForceBrosse[niveau])
				j.part.Transparency = 1 - j.pv
			end
		end
	else
		local rayon = C.Rayon[niveau]
		for _, p in ch.aFaire do
			if p.etat == AVANT[ch.etape] and (p.part.Position - position).Magnitude <= rayon then
				p.pv -= 1
				if p.pv <= 0 then
					peindre(p, ETAT_APRES[ch.etape], d.niveaux.mousse)
				elseif ch.etape == 2 then
					p.part.Transparency = 0.35
				end
			end
		end
	end

	calculer(ch)
	if ch.progression >= C.FINIR_SEUL then
		for _, j in if ch.etape == 3 then ch.jantes else {} do
			j.pv = 0
			j.part.Transparency = 1
		end
		for _, p in ch.aFaire do
			if p.etat == AVANT[ch.etape] then
				peindre(p, ETAT_APRES[ch.etape], d.niveaux.mousse)
			end
		end
		etapeSuivante(joueur)
	else
		d.aEnvoyer = true
	end
end
evOutil.OnServerEvent:Connect(utiliser)

---------------------------------------------------------------
-- BOUTONS
---------------------------------------------------------------
local estCle = {}
for _, article in C.Boutique do
	estCle[article.cle] = true
end

evAction.OnServerEvent:Connect(function(joueur, action, valeur)
	local d = donnees[joueur]
	if not d then return end
	if action == "suivant" then
		if d.phase == "travail" and d.chantier.progression >= C.PASSER_DES then
			etapeSuivante(joueur)
		end
	elseif action == "continuer" then
		if d.phase == "resultat" then
			proposer(joueur)
		end
	elseif action == "accepter" then
		local offre = d.phase == "offres" and type(valeur) == "number" and d.offres[valeur]
		if offre then
			commencer(joueur, offre)
		end
	elseif action == "acheter" then
		if type(valeur) ~= "string" or not estCle[valeur] then return end
		local niveau = d.niveaux[valeur]
		local prix = C.PrixNiveau[niveau]
		if niveau < C.NIVEAU_MAX and d.argent >= prix then
			d.argent -= prix
			d.niveaux[valeur] = niveau + 1
			d.argentStat.Value = d.argent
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
	if not (d and d.peutSauver) then return end
	pcall(function()
		magasin:SetAsync("j_" .. joueur.UserId, {
			argent = d.argent, reputation = d.reputation, niveaux = d.niveaux,
			lavages = d.lavages, totalEtoiles = d.totalEtoiles,
		})
	end)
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
	local argentStat = Instance.new("IntValue")
	argentStat.Name = "Argent"
	argentStat.Parent = stats
	local reputationStat = Instance.new("IntValue")
	reputationStat.Name = "Réputation"
	reputationStat.Parent = stats
	stats.Parent = joueur

	local niveaux = {}
	for _, article in C.Boutique do
		niveaux[article.cle] = math.clamp((s.niveaux or {})[article.cle] or 1, 1, C.NIVEAU_MAX)
	end
	local d = {
		terrain = terrain, argentStat = argentStat, reputationStat = reputationStat,
		argent = s.argent or 0, reputation = s.reputation or 0, niveaux = niveaux,
		lavages = s.lavages or 0, totalEtoiles = s.totalEtoiles or 0,
		dernierGeste = 0, phase = "offres",
		-- Si la lecture échoue, on ne sauvegarde pas : on n'écrase jamais une vraie partie.
		peutSauver = lu,
	}
	donnees[joueur] = d
	argentStat.Value, reputationStat.Value = d.argent, d.reputation

	joueur.RespawnLocation = terrain.depart
	joueur.CharacterAdded:Connect(function(perso)
		task.wait(0.2)
		if perso.Parent and donnees[joueur] == d then
			perso:PivotTo(terrain.depart.CFrame * CFrame.new(0, 3.5, 0))
		end
	end)

	-- Le premier client attend déjà : on joue tout de suite.
	local max = C.QuartierDebloque(d.reputation)
	commencer(joueur, {
		quartier = max, modele = math.random(1, #C.Quartiers[max].voitures), salete = 1,
		client = C.Prenoms[math.random(1, #C.Prenoms)], paye = C.Quartiers[max].paye,
	})
end

local function depart(joueur)
	sauver(joueur)
	local d = donnees[joueur]
	donnees[joueur] = nil
	if not d then return end
	d.terrain.proprietaire = nil
	if d.terrain.dossier then
		d.terrain.dossier:Destroy()
		d.terrain.dossier = nil
	end
end

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, joueur in Players:GetPlayers() do
	task.spawn(arrivee, joueur)
end

task.spawn(function()
	while true do
		task.wait(0.15)
		for joueur, d in donnees do
			if d.aEnvoyer then envoyer(joueur) end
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
