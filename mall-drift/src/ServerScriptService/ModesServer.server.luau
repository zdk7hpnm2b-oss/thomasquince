--[[
	ModesServer  (Script)
	À placer dans : ServerScriptService   — nom conseillé : ModesServer

	  ⏱ COURSE CHRONO : 3 tours du mall en passant par les portes lumineuses,
	    meilleur tour enregistré (classement mondial des meilleurs tours).
	  🏆 CLASSEMENT DE LA SEMAINE (Drift Battle) : chaque semaine repart à zéro.
	    Le top 10 de la semaine passée reçoit des pièces à sa prochaine connexion.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local TYPE = Config.TypeDePlace()
local C = Config.Chrono or {}
local SOL = 1

---------------------------------------------------------------------
-- Les données (classements)
---------------------------------------------------------------------
local function store(nom: string): OrderedDataStore?
	local ok, s = pcall(function()
		return DataStoreService:GetOrderedDataStore(nom)
	end)
	return if ok then s else nil
end
local function semaine(): number
	return os.time() // 604800
end
local function storeSemaine(n: number): OrderedDataStore?
	return store("DriftBattle_Semaine_" .. n)
end
local function storeChronoSemaine(n: number): OrderedDataStore?
	return store("Chrono_Semaine_" .. n) -- (⏱ classement chrono de la semaine : en ms, plus petit = mieux)
end
-- Records de chaque circuit (en millisecondes : plus petit = mieux)
local CIRCUITS = C.Circuits or {}
local storesCircuits: { [string]: OrderedDataStore? } = {}
for _, circuit in ipairs(CIRCUITS) do
	storesCircuits[circuit.Id] = store(circuit.Store or ("Chrono_" .. circuit.Id .. "_v1"))
end
local paiements = (function()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("Recompenses_Semaine_v1")
	end)
	return if ok then s else nil
end)()

local nomsCache: { [number]: string } = {}
local function nomDe(id: number): string
	if nomsCache[id] then
		return nomsCache[id]
	end
	local j = Players:GetPlayerByUserId(id)
	local nom = if j then j.DisplayName else nil
	if not nom then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		nom = if ok then n else ("Joueur " .. id)
	end
	nomsCache[id] = nom :: string
	return nom :: string
end

-- Le Drift Battle signale chaque score de fin de défi (ManchesServer)
local ScoreBattleSemaine = Instance.new("BindableEvent")
ScoreBattleSemaine.Name = "ScoreBattleSemaine"
ScoreBattleSemaine.Parent = ServerStorage
ScoreBattleSemaine.Event:Connect(function(joueur: Player, score: number)
	local s = storeSemaine(semaine())
	if not s or type(score) ~= "number" or score <= 0 then
		return
	end
	pcall(function()
		s:UpdateAsync(tostring(joueur.UserId), function(ancien)
			return math.max(tonumber(ancien) or 0, math.floor(score))
		end)
	end)
end)

-- Récompenses du top 10 de la semaine passée (versées à la connexion suivante)
--   🔥 Drift Battle (plus gros score)  ·  ⏱ Chrono (meilleur tour, plus petit = mieux)
local RECOMPENSES = C.RecompensesSemaine or { 5000, 3000, 2000, 1000, 1000, 1000, 1000, 1000, 1000, 1000 }
local RECOMPENSES_CHRONO = C.RecompensesChronoSemaine or { 1500, 900, 600, 300, 300, 300, 300, 300, 300, 300 }
local function verserSemainePassee(joueur: Player, s: OrderedDataStore?, croissant: boolean, prefixe: string, gains: { number }, titre: string)
	local passee = semaine() - 1
	if not s or not paiements or not joueur.Parent then
		return
	end
	local ok, page = pcall(function()
		return s:GetSortedAsync(croissant, 10):GetCurrentPage()
	end)
	if not ok then
		return
	end
	for rang, entree in ipairs(page) do
		if tonumber(entree.key) == joueur.UserId then
			local dejaPaye = false
			pcall(function()
				paiements:UpdateAsync(prefixe .. joueur.UserId, function(ancien)
					if ancien == passee then
						dejaPaye = true
						return nil
					end
					return passee
				end)
			end)
			if not dejaPaye then
				local gain = gains[rang] or 0
				local donner = ServerStorage:FindFirstChild("AjouterPieces") :: BindableEvent?
				if donner and gain > 0 then
					donner:Fire(joueur, gain, (titre .. " +%d 💰"):format(rang, gain))
				end
			end
			break
		end
	end
end
Players.PlayerAdded:Connect(function(joueur: Player)
	task.wait(6) -- (le temps que le profil soit chargé)
	local passee = semaine() - 1
	verserSemainePassee(joueur, storeSemaine(passee), false, "u_", RECOMPENSES, "🏆 %de DE LA SEMAINE (DRIFT BATTLE) !")
	task.wait(2)
	verserSemainePassee(joueur, storeChronoSemaine(passee), true, "c_", RECOMPENSES_CHRONO, "⏱ %de DE LA SEMAINE (CHRONO) !")
end)

-- Le client demande les classements (page 🏆 du menu)
local Classements = Instance.new("RemoteFunction")
Classements.Name = "Classements"
Classements.Parent = remotes
local cache: { [string]: { temps: number, top: { any } } } = {}
local function top10(nom: string, s: OrderedDataStore?, croissant: boolean): { any }
	local c = cache[nom]
	if c and os.clock() - c.temps < 30 then
		return c.top
	end
	local liste = {}
	if s then
		pcall(function()
			for rang, entree in ipairs(s:GetSortedAsync(croissant, 10):GetCurrentPage()) do
				table.insert(liste, { rang = rang, nom = nomDe(tonumber(entree.key) or 0), score = entree.value, id = tonumber(entree.key) })
			end
		end)
	end
	cache[nom] = { temps = os.clock(), top = liste }
	return liste
end
-- 🏆 TOP 3 DE LA SEMAINE (Drift Battle) : attribut « Top3Semaine » = 1, 2 ou 3 sur les joueurs
-- présents → titre doré au-dessus de leur tête (MallDriftServer). Vérifié toutes les 2 minutes.
task.spawn(function()
	task.wait(20)
	while true do
		local top = top10("semaine" .. semaine(), storeSemaine(semaine()), false)
		local rangs: { [number]: number } = {}
		for _, e in ipairs(top) do
			if e.id and e.rang <= 3 then
				rangs[e.id] = e.rang
			end
		end
		for _, j in ipairs(Players:GetPlayers()) do
			j:SetAttribute("Top3Semaine", rangs[j.UserId])
		end
		task.wait(120)
	end
end)

Classements.OnServerInvoke = function(joueur: Player)
	local n = semaine()
	local s = storeSemaine(n)
	local sc = storeChronoSemaine(n)
	local monScore, monTourSemaine = 0, nil
	pcall(function()
		if s then
			monScore = s:GetAsync(tostring(joueur.UserId)) or 0
		end
		if sc then
			monTourSemaine = sc:GetAsync(tostring(joueur.UserId))
		end
	end)
	-- Les records de chaque circuit (le top 10 est en cache 30 s ; mon temps : 1 lecture par circuit)
	local circuits = {}
	for _, circuit in ipairs(CIRCUITS) do
		local sto = storesCircuits[circuit.Id]
		local monTour = nil
		pcall(function()
			if sto then
				monTour = sto:GetAsync(tostring(joueur.UserId))
			end
		end)
		table.insert(circuits, { id = circuit.Id, top = top10("chrono_" .. circuit.Id, sto, true), monTour = monTour })
	end
	local circuitSemaine = Config.CircuitDeLaSemaine(n)
	local finDans = (n + 1) * 604800 - os.time()
	return {
		semaine = { top = top10("semaine" .. n, s, false), monScore = monScore, finDans = finDans, recompenses = RECOMPENSES },
		chronoSemaine = { top = top10("chronoSemaine" .. n, sc, true), monTour = monTourSemaine, finDans = finDans, recompenses = RECOMPENSES_CHRONO, circuit = circuitSemaine and circuitSemaine.Id },
		chrono = { circuits = circuits },
	}
end

---------------------------------------------------------------------
-- ⏱ LA COURSE CHRONO
---------------------------------------------------------------------
if TYPE == "Lobby" then
	return -- (au lobby, on ne roule pas : la course se lance dans la place Entraînement)
end

-- Les portes lumineuses des 5 circuits (une sous-dossier par circuit, invisibles hors course)
local dossierPortes = Instance.new("Folder")
dossierPortes.Name = "ChronoPortes"
dossierPortes.Parent = workspace
local OR = Color3.fromRGB(255, 200, 60)
for _, circuit in ipairs(CIRCUITS) do
	local dossierCircuit = Instance.new("Folder")
	dossierCircuit.Name = circuit.Id
	dossierCircuit.Parent = dossierPortes
	local portes = circuit.Portes
	for i, pos in ipairs(portes) do
		local suivante = portes[i % #portes + 1]
		local sens = Vector3.new(suivante.X - pos.X, 0, suivante.Z - pos.Z).Unit
		local cf = CFrame.lookAt(pos + Vector3.new(0, SOL, 0), pos + Vector3.new(0, SOL, 0) + sens)
		local porte = Instance.new("Model")
		porte.Name = "Porte" .. i
		porte:SetAttribute("Ordre", i)
		local function piece(nom: string, taille: Vector3, decalage: CFrame)
			local p = Instance.new("Part")
			p.Name = nom
			p.Size = taille
			p.CFrame = cf * decalage
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Material = Enum.Material.Neon
			p.Color = OR
			p.Transparency = 1 -- (le client les montre seulement pendant une course)
			p.CastShadow = false
			p.Parent = porte
			return p
		end
		-- Une arche : deux piliers + une barre en haut (assez large pour passer en drift)
		piece("Pilier", Vector3.new(1, 12, 1), CFrame.new(-11, 6, 0))
		piece("Pilier", Vector3.new(1, 12, 1), CFrame.new(11, 6, 0))
		piece("Barre", Vector3.new(23, 1, 1), CFrame.new(0, 12, 0))
		porte.PrimaryPart = porte:FindFirstChild("Barre") :: BasePart
		porte.Parent = dossierCircuit
	end
end
-- Un circuit AU HASARD (jamais 2 fois de suite le même pour un joueur)
local dernierCircuit: { [Player]: string } = {}
local function circuitAuHasard(joueur: Player?): any
	local choix = {}
	for _, c in ipairs(CIRCUITS) do
		if not joueur or c.Id ~= dernierCircuit[joueur] then
			table.insert(choix, c)
		end
	end
	if #choix == 0 then
		choix = CIRCUITS
	end
	return choix[math.random(1, #choix)]
end
local function circuitOuDefaut(id: any, joueur: Player?)
	local c = Config.CircuitChrono(id) or circuitAuHasard(joueur)
	if joueur then
		dernierCircuit[joueur] = c.Id
	end
	return c
end

local Chrono = Instance.new("RemoteEvent")
Chrono.Name = "Chrono"
Chrono.Parent = remotes
local PlacerKart = ServerStorage:WaitForChild("PlacerKart", 120) :: BindableFunction
local RetirerKart = ServerStorage:WaitForChild("RetirerKart", 120) :: BindableFunction
local AjouterXP = ServerStorage:WaitForChild("AjouterXP", 120) :: BindableEvent
local TOURS = C.Tours or 1
local DUREE_MAX = C.DureeMax or 240


local ProgresMission = function(joueur: Player, cle: string) -- (🎯 missions du jour)
	local b = ServerStorage:FindFirstChild("ProgresMission") :: BindableEvent?
	if b then
		b:Fire(joueur, cle, 1)
	end
end

-- 🏁 COURSE À PLUSIEURS : les joueurs du serveur qui choisissent « EN LIGNE » attendent
-- dans une SALLE ; dès qu'ils sont 2 (6 au maximum), départ dans 15 s, tous sur la grille.
local TOURS_COURSE = C.ToursCourse or 1
local MAX_COURSE = C.PilotesMax or 6
local ATTENTE_COURSE = C.AttenteCourse or 15 -- (secondes avant le départ, dès qu'on est 2)
local ATTENTE_SEUL = C.AttenteSeul or 35 -- (personne ne vient : départ en solo)
local DELAI_ARRIVEE = 40 -- (le 1er arrivé : les autres ont encore 40 s pour finir)
local GAINS_COURSE = C.GainsCourse or { 300, 180, 110, 70, 50, 50 }

type EnCourse = { debut: number, tours: number, meilleur: number?, course: number?, passees: number, tPassee: number, circuit: any }
local enCourse: { [Player]: EnCourse } = {}
type Course = { joueurs: { Player }, arrivees: { Player }, fin: number?, nb: number, circuit: any, resultats: { [Player]: any }?, podiumFait: boolean? }
local courses: { [number]: Course } = {}
local prochaineCourse = 0
local salle = { joueurs = {} :: { Player }, ouverte = 0, depart = nil :: number?, attendus = 0, dernierN = 0, circuit = CIRCUITS[1] }

local function finCourse(joueur: Player, abandon: boolean, place: number?, nb: number?)
	local c = enCourse[joueur]
	if not c then
		return
	end
	enCourse[joueur] = nil
	-- (on garde son résultat pour le podium de fin de course)
	do
		local co = c.course and courses[c.course]
		if co then
			co.resultats = co.resultats or {}
			;(co.resultats :: any)[joueur] = { meilleur = c.meilleur, place = place, passees = c.passees, abandon = abandon }
		end
	end
	if joueur.Parent then
		joueur:SetAttribute("Role", nil)
		RetirerKart:Invoke(joueur)
		local garage = workspace:FindFirstChild("GoldenMall") and workspace.GoldenMall:FindFirstChild("GarageVIP")
		local apparition = garage and garage:FindFirstChild("ApparitionGarage") :: BasePart?
		task.delay(0.2, function()
			if apparition and joueur.Character then
				joueur.Character:PivotTo(apparition.CFrame + Vector3.new(0, 4, 0))
			end
		end)
		local medaille = nil
		local gainPlace = 0
		if not abandon then
			AjouterXP:Fire(joueur, 160 + c.tours * 40) -- (course plus courte : un peu plus d'XP de base)
			-- Médaille selon le meilleur tour (et des pièces)
			for _, m in ipairs(c.circuit.Medailles or C.Medailles or {}) do
				if c.meilleur and c.meilleur <= m.Temps * 1000 then
					medaille = m
					break
				end
			end
			local donner = ServerStorage:FindFirstChild("AjouterPieces") :: BindableEvent?
			if medaille and donner then
				donner:Fire(joueur, medaille.Pieces)
			end
			-- Course à plusieurs : des pièces selon la place (et de l'XP pour le podium)
			if place and nb and nb >= 2 then
				gainPlace = GAINS_COURSE[place] or 0
				if donner and gainPlace > 0 then
					donner:Fire(joueur, gainPlace, ("🏁 %s ! +%d 💰"):format(if place == 1 then "VICTOIRE" else ("%de PLACE"):format(place), gainPlace))
				end
				if place <= 3 then
					AjouterXP:Fire(joueur, ({ 250, 150, 80 })[place])
				end
				ProgresMission(joueur, "course")
			end
			ProgresMission(joueur, "chrono")
		end
		Chrono:FireClient(joueur, {
			type = "fin", meilleur = c.meilleur, abandon = abandon, medaille = medaille and medaille.Nom or nil,
			place = place, nb = nb, gainPlace = gainPlace,
		})
	end
end

-- Le classement en direct d'une course (arrivés d'abord, puis le plus de portes passées)
local function envoyerPositions(id: number)
	local co = courses[id]
	if not co then
		return
	end
	local liste = {}
	for k, j in ipairs(co.arrivees) do
		table.insert(liste, { id = j.UserId, nom = j.DisplayName, arrive = k })
	end
	local enRoute = {}
	for _, j in ipairs(co.joueurs) do
		local c = enCourse[j]
		if c and c.course == id then
			table.insert(enRoute, { j = j, c = c })
		end
	end
	table.sort(enRoute, function(a, b)
		if a.c.passees ~= b.c.passees then
			return a.c.passees > b.c.passees
		end
		return a.c.tPassee < b.c.tPassee
	end)
	for _, e in ipairs(enRoute) do
		table.insert(liste, { id = e.j.UserId, nom = e.j.DisplayName, passees = e.c.passees })
	end
	for _, j in ipairs(co.joueurs) do
		if j.Parent then
			Chrono:FireClient(j, { type = "positions", liste = liste, total = TOURS_COURSE * #co.circuit.Portes, nb = co.nb })
		end
	end
end

-- Place un joueur sur la ligne de départ (k = sa place sur la grille, nil = seul au milieu)
-- Départ lancé : derrière la 1re porte, dans l'axe de la 1re ligne droite
local function cfGrille(circuit: any, k: number?): CFrame
	local p1, p2 = circuit.Portes[1], circuit.Portes[2]
	local axe = Vector3.new(p2.X - p1.X, 0, p2.Z - p1.Z).Unit
	local cote = axe:Cross(Vector3.yAxis)
	local rang = if k then (k - 1) // 2 else 0
	local decalage = if k then (if (k - 1) % 2 == 0 then -5.5 else 5.5) else 0
	local depart = Vector3.new(p1.X, p1.Y + SOL + 0.6, p1.Z) - axe * ((circuit.Recul or 55) + rang * 10) + cote * decalage
	return CFrame.lookAt(depart, depart + axe)
end
local function placerAuDepart(joueur: Player, cfDepart: CFrame, circuit: any): any
	joueur:SetAttribute("Pret", false)
	joueur:SetAttribute("Role", "Chrono")
	RetirerKart:Invoke(joueur)
	local kart = PlacerKart:Invoke(joueur, true, true) -- (3, 2, 1)
	if kart then
		task.wait(0.1)
		kart:PivotTo(cfDepart)
	end
	local record = nil
	pcall(function()
		local sto = storesCircuits[circuit.Id]
		if sto then
			record = sto:GetAsync(tostring(joueur.UserId))
		end
	end)
	return record
end
local function libre(joueur: Player): boolean
	return not enCourse[joueur] and joueur:GetAttribute("Role") == nil and not joueur:GetAttribute("EnSalle") and not joueur:GetAttribute("EnTuto")
end

local function lancerSolo(joueur: Player, idCircuit: any)
	local circuit = circuitOuDefaut(idCircuit, joueur)
	local cfDepart = cfGrille(circuit, nil)
	enCourse[joueur] = { debut = os.clock(), tours = 0, meilleur = nil, course = nil, passees = 0, tPassee = 0, circuit = circuit }
	local record = placerAuDepart(joueur, cfDepart, circuit)
	Chrono:FireClient(joueur, { type = "debut", tours = TOURS, portes = #circuit.Portes, record = record, depart = cfDepart, circuit = circuit.Id })
	task.delay(DUREE_MAX, function()
		if enCourse[joueur] then
			finCourse(joueur, true)
		end
	end)
end

-- 🏆 LE PODIUM DE FIN DE COURSE (à partir de 2 pilotes) : 2,5 s après la fin,
-- les 3 premiers sur le podium avec leur coupe, les 4e-6e qui dansent, puis les STATS, puis le menu
local function formaterTemps(ms: number?): string
	if not ms then
		return "—"
	end
	local s = ms / 1000
	return ("%d:%05.2f"):format(math.floor(s / 60), s % 60)
end

local function lancerPodiumCourse(co: Course)
	if co.podiumFait or co.nb < 2 then
		return
	end
	co.podiumFait = true
	local res = co.resultats or {}
	-- Ordre : les arrivés dans l'ordre, puis les autres (le plus de portes passées)
	local ordre = {}
	for _, j in ipairs(co.arrivees) do
		table.insert(ordre, j)
	end
	local autres = {}
	for _, j in ipairs(co.joueurs) do
		if not table.find(co.arrivees, j) then
			table.insert(autres, j)
		end
	end
	table.sort(autres, function(a, b)
		local ra, rb = res[a], res[b]
		return (ra and ra.passees or 0) > (rb and rb.passees or 0)
	end)
	for _, j in ipairs(autres) do
		table.insert(ordre, j)
	end
	local gagnants, perdants, spectateurs, lignes = {}, {}, {}, {}
	for i, j in ipairs(ordre) do
		local r = res[j]
		local arrive = table.find(co.arrivees, j) ~= nil
		local temps = if arrive and r then "⏱ " .. formaterTemps(r.meilleur) else "🏳️ pas fini"
		if j.Parent then
			local e = { joueur = j, nom = j.DisplayName, ligne2 = temps }
			table.insert(if #gagnants < 3 then gagnants else perdants, e)
			-- (seuls ceux qui ne sont pas déjà repartis dans une autre partie voient la cinématique)
			if not (r and r.abandon) and not j:GetAttribute("Role") and not j:GetAttribute("EnSalle") and not j:GetAttribute("EnTuto") then
				table.insert(spectateurs, j)
			end
		end
		table.insert(lignes, {
			texte = ("%d. %s — %s"):format(i, j.DisplayName, if arrive and r then formaterTemps(r.meilleur) else "pas fini"),
			id = j.UserId,
		})
	end
	if #gagnants == 0 or #spectateurs == 0 then
		return
	end
	local lancer = ServerStorage:FindFirstChild("LancerPodium") :: BindableEvent?
	if not lancer then
		return
	end
	task.delay(2.5, function()
		lancer:Fire({
			type = "chrono",
			titre = "🏆 PODIUM",
			sous = co.circuit and co.circuit.Nom and ("Course · " .. tostring(co.circuit.Nom)) or "Course en ligne",
			gagnants = gagnants, perdants = perdants, spectateurs = spectateurs,
			stats = { titre = "📊 RÉSULTATS DE LA COURSE", lignes = lignes, pied = "Temps = ton meilleur tour" },
		})
	end)
end

local function lancerCourse(pilotes: { Player }, circuit: any)
	prochaineCourse += 1
	local id = prochaineCourse
	local co: Course = { joueurs = pilotes, arrivees = {}, fin = nil, nb = #pilotes, circuit = circuit }
	courses[id] = co
	for k, j in ipairs(pilotes) do
		enCourse[j] = { debut = os.clock(), tours = 0, meilleur = nil, course = id, passees = 0, tPassee = 0, circuit = circuit }
		task.spawn(function()
			local cfDepart = cfGrille(circuit, k)
			local record = placerAuDepart(j, cfDepart, circuit)
			Chrono:FireClient(j, { type = "debut", tours = TOURS_COURSE, portes = #circuit.Portes, record = record, depart = cfDepart, multi = true, nb = #pilotes, grille = k, circuit = circuit.Id })
		end)
	end
	task.delay(1, envoyerPositions, id)
	task.delay(DUREE_MAX, function()
		for _, j in ipairs(co.joueurs) do
			if enCourse[j] and enCourse[j].course == id then
				finCourse(j, true)
			end
		end
		if courses[id] then
			lancerPodiumCourse(co)
		end
		courses[id] = nil
	end)
end

local function retirerDeSalle(joueur: Player)
	for i, j in ipairs(salle.joueurs) do
		if j == joueur then
			table.remove(salle.joueurs, i)
			break
		end
	end
end
local function dansSalle(joueur: Player): boolean
	return table.find(salle.joueurs, joueur) ~= nil
end

-- La salle d'attente, vérifiée chaque seconde
task.spawn(function()
	while true do
		task.wait(1)
		for i = #salle.joueurs, 1, -1 do
			local j = salle.joueurs[i]
			if not j.Parent or j:GetAttribute("EnSalle") or (j:GetAttribute("Role") ~= nil) then
				table.remove(salle.joueurs, i)
			end
		end
		local n = #salle.joueurs
		local maintenant = os.clock()
		if n == 0 then
			salle.depart = nil
			salle.attendus = 0
		elseif n == 1 then
			salle.depart = nil
			if maintenant - salle.ouverte >= ATTENTE_SEUL then
				local j = table.remove(salle.joueurs, 1) :: Player
				Chrono:FireClient(j, { type = "seul" })
				task.spawn(lancerSolo, j, salle.circuit.Id)
				n = 0
			end
		else
			if not salle.depart then
				salle.depart = maintenant + ATTENTE_COURSE
			end
			-- Tout le groupe venu du lobby est là, ou la grille est pleine : on part plus tôt
			if (salle.attendus >= 2 and n >= salle.attendus) or n >= MAX_COURSE then
				salle.depart = math.min(salle.depart :: number, maintenant + 4)
			end
			if maintenant >= (salle.depart :: number) then
				local pilotes = salle.joueurs
				salle.joueurs = {}
				salle.depart = nil
				salle.attendus = 0
				lancerCourse(pilotes, salle.circuit)
				n = 0
			end
		end
		-- Tout le monde voit la salle (les joueurs libres reçoivent une invitation)
		if n > 0 or salle.dernierN ~= 0 then
			local noms = {}
			for _, j in ipairs(salle.joueurs) do
				table.insert(noms, j.DisplayName)
			end
			Chrono:FireAllClients({
				type = "salle", n = n, max = MAX_COURSE, noms = noms, circuit = salle.circuit.Id,
				reste = if salle.depart then math.max(0, math.ceil(salle.depart - maintenant)) else nil,
				resteSeul = if n == 1 then math.max(0, math.ceil(ATTENTE_SEUL - (maintenant - salle.ouverte))) else nil,
			})
		end
		salle.dernierN = n
		-- Les courses : le 1er est arrivé depuis 40 s → les retardataires sont arrêtés
		for id, co in pairs(courses) do
			local restants = 0
			for _, j in ipairs(co.joueurs) do
				if enCourse[j] and enCourse[j].course == id then
					restants += 1
					if co.fin and maintenant >= co.fin then
						finCourse(j, false, nil, co.nb) -- (pas classé, mais la course compte)
						restants -= 1
					end
				end
			end
			if restants == 0 then
				lancerPodiumCourse(co)
				courses[id] = nil
			end
		end
	end
end)

Chrono.OnServerEvent:Connect(function(joueur: Player, action: any, valeur: any)
	if action == "lancer" then
		if not libre(joueur) then
			return
		end
		retirerDeSalle(joueur)
		lancerSolo(joueur, nil) -- (circuit au hasard)
	elseif action == "rejoindre" then
		if not libre(joueur) or dansSalle(joueur) or #salle.joueurs >= MAX_COURSE then
			return
		end
		if #salle.joueurs == 0 then
			salle.ouverte = os.clock()
			salle.circuit = circuitAuHasard(joueur) -- (un circuit au hasard pour chaque course)
		end
		table.insert(salle.joueurs, joueur)
		if type(valeur) == "number" and valeur == valeur then
			salle.attendus = math.clamp(math.floor(valeur), 0, MAX_COURSE)
		end
	elseif action == "annuler" then
		retirerDeSalle(joueur)
		Chrono:FireClient(joueur, { type = "salle", n = #salle.joueurs, max = MAX_COURSE, noms = {}, annule = true })
	elseif action == "porte" and type(valeur) == "number" then
		-- Course à plusieurs : nombre de portes passées (pour les positions en direct)
		local c = enCourse[joueur]
		if not c or not c.course or valeur ~= valeur then
			return
		end
		local v = math.floor(valeur)
		if v > c.passees and v <= c.passees + 2 and os.clock() - c.debut > 3 then
			c.passees = v
			c.tPassee = os.clock()
			envoyerPositions(c.course)
		end
	elseif action == "tour" and type(valeur) == "number" then
		local c = enCourse[joueur]
		if not c or valeur ~= valeur or valeur < (c.circuit.TourMinimum or 14) then
			return -- (temps impossible : ignoré)
		end
		c.tours += 1
		local ms = math.floor(valeur * 1000)
		if not c.meilleur or ms < c.meilleur then
			c.meilleur = ms
		end
		-- Record du circuit + classement de la semaine (seulement sur le circuit de la semaine)
		local aEnregistrer = { storesCircuits[c.circuit.Id] }
		local circuitSemaine = Config.CircuitDeLaSemaine(semaine())
		if circuitSemaine and circuitSemaine.Id == c.circuit.Id then
			table.insert(aEnregistrer, storeChronoSemaine(semaine()))
		end
		for _, s in ipairs(aEnregistrer) do
			pcall(function()
				(s :: OrderedDataStore):UpdateAsync(tostring(joueur.UserId), function(ancien)
					local a = tonumber(ancien)
					return if a and a <= ms then nil else ms
				end)
			end)
		end
		local id = c.course
		local co = id and courses[id]
		if co then
			if c.tours >= TOURS_COURSE then
				table.insert(co.arrivees, joueur)
				local place = #co.arrivees
				if place == 1 then
					co.fin = os.clock() + DELAI_ARRIVEE
				end
				finCourse(joueur, false, place, co.nb)
				envoyerPositions(id :: number)
			end
		elseif c.tours >= TOURS then
			finCourse(joueur, false)
		end
	elseif action == "quitter" then
		retirerDeSalle(joueur)
		local c = enCourse[joueur]
		finCourse(joueur, true)
		if c and c.course then
			envoyerPositions(c.course)
		end
	end
end)
Players.PlayerRemoving:Connect(function(joueur)
	dernierCircuit[joueur] = nil
	local c = enCourse[joueur]
	enCourse[joueur] = nil
	retirerDeSalle(joueur)
	if c and c.course then
		envoyerPositions(c.course)
	end
end)

print("[Golden Mall] Course chrono et classement de la semaine prêts.")
