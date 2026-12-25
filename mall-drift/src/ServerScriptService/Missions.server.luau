--[[
	Missions  (Script)
	À placer dans : ServerScriptService   — nom conseillé : Missions

	🎯 LES MISSIONS DU JOUR
	  • 3 missions par jour (les mêmes pour tout le monde) : 1 de DRIFT, 1 de MODE DE JEU,
	    1 d'EXPLORATION. Elles changent chaque jour à minuit (heure UTC).
	  • Chaque mission terminée → bouton RÉCLAMER (pièces + XP).
	  • Les 3 réclamées → BONUS du jour.
	  • Sauvegardées à part (DataStore « MissionsJour_v1 ») : marche dans toutes les places.

	Les autres scripts font avancer les missions avec le BindableEvent
	ServerStorage.ProgresMission:Fire(joueur, cle, quantite)
	  cle : "chrono", "course", "partie", "battle", "seme"
	Ce script surveille lui-même : les drifts, les monte-charges, les raccourcis, la zone de drift.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)

-- La liste des missions possibles. but = objectif, gain = pièces (l'XP = gain / 2)
-- (toutes faisables en une session de 15-20 minutes : pas de « grind » forcé)
local unePlace = Config.Places.Lobby == 0 -- (la zone de drift du parking n'existe que dans la place « tout en un »)
local POOL = {
	drift = {
		{ id = "driftTotal1", cle = "driftTotal", but = 25000, texte = "Fais %s points de drift", gain = 150 },
		{ id = "driftTotal2", cle = "driftTotal", but = 50000, texte = "Fais %s points de drift", gain = 220 },
		{ id = "driftMax1", cle = "driftMax", but = 4000, texte = "Réussis UN drift de %s points", gain = 180 },
		{ id = "driftMax2", cle = "driftMax", but = 8000, texte = "Réussis UN drift de %s points", gain = 260 },
		{ id = "driftNb", cle = "driftNb", but = 40, texte = "Fais %s drifts", gain = 160 },
	},
	mode = {
		{ id = "chrono", cle = "chrono", but = 1, texte = "Termine une course CHRONO", gain = 200 },
		{ id = "course", cle = "course", but = 1, texte = "Termine une course chrono À PLUSIEURS", gain = 260 },
		{ id = "partie", cle = "partie", but = 1, texte = "Joue une partie EN LIGNE", gain = 250 },
		{ id = "battle", cle = "battle", but = 1, texte = "Joue un DRIFT BATTLE", gain = 200 },
		{ id = "seme", cle = "seme", but = 1, texte = "Sème la sécurité du mall", gain = 220 },
	},
	explore = {
		{ id = "cargo", cle = "cargo", but = 1, texte = "Prends un monte-charge", gain = 150 },
		{ id = "raccourci", cle = "raccourci", but = 2, texte = "Passe %s fois par un raccourci secret", gain = 170 },
		{ id = "zoneDrift", cle = "zoneDrift", but = 1, texte = "Va dans la zone de drift du parking P1", gain = 150, unePlace = true },
	},
}
local BONUS = { Pieces = 300, XP = 250 }

local function jour(): number
	return os.time() // 86400
end

-- Les 3 missions du jour n (tirées avec le numéro du jour : les mêmes pour tout le monde)
local function missionsDuJour(n: number): { any }
	local hasard = Random.new(n * 7919 + 17)
	local liste = {}
	for _, categorie in ipairs({ "drift", "mode", "explore" }) do
		local choix = {}
		for _, m in ipairs(POOL[categorie]) do
			if not m.unePlace or unePlace then
				table.insert(choix, m)
			end
		end
		table.insert(liste, choix[hasard:NextInteger(1, #choix)])
	end
	return liste
end

---------------------------------------------------------------------
-- Les données de chaque joueur : { jour, prog = { [cle] = n }, pris = { [i] = true }, bonus }
---------------------------------------------------------------------
local store = (function()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore("MissionsJour_v1")
	end)
	return if ok then s else nil
end)()

type Donnees = { jour: number, prog: { [string]: number }, pris: { [string]: boolean }, bonus: boolean, sale: boolean }
local donnees: { [Player]: Donnees } = {}

local function neuves(): Donnees
	return { jour = jour(), prog = {}, pris = {}, bonus = false, sale = false }
end

local function charger(joueur: Player)
	local d = neuves()
	if store then
		local ok, v = pcall(function()
			return store:GetAsync("u_" .. joueur.UserId)
		end)
		if ok and type(v) == "table" and v.jour == jour() then
			d.prog = type(v.prog) == "table" and v.prog or {}
			d.pris = type(v.pris) == "table" and v.pris or {}
			d.bonus = v.bonus == true
		end
	end
	if joueur.Parent then
		donnees[joueur] = d
	end
end

local function sauver(joueur: Player)
	local d = donnees[joueur]
	if not d or not d.sale or not store then
		return
	end
	d.sale = false
	pcall(function()
		store:SetAsync("u_" .. joueur.UserId, { jour = d.jour, prog = d.prog, pris = d.pris, bonus = d.bonus })
	end)
end

-- (minuit passé pendant la partie : nouvelles missions)
local function a_jour(joueur: Player): Donnees?
	local d = donnees[joueur]
	if d and d.jour ~= jour() then
		d = neuves()
		donnees[joueur] = d
	end
	return d
end

local MissionsRemote = Instance.new("RemoteFunction")
MissionsRemote.Name = "Missions"
MissionsRemote.Parent = remotes
local MissionsMaj = Instance.new("RemoteEvent")
MissionsMaj.Name = "MissionsMaj"
MissionsMaj.Parent = remotes

local function etat(joueur: Player): any
	local d = a_jour(joueur)
	if not d then
		return nil
	end
	local liste = {}
	local nbPris = 0
	for i, m in ipairs(missionsDuJour(d.jour)) do
		local fait = math.min(d.prog[m.cle] or 0, m.but)
		local pris = d.pris[tostring(i)] == true
		if pris then
			nbPris += 1
		end
		table.insert(liste, {
			texte = if string.find(m.texte, "%%s") then m.texte:format(if m.but >= 1000 then ("%d %03d"):format(m.but // 1000, m.but % 1000) else tostring(m.but)) else m.texte,
			fait = fait, but = m.but, gain = m.gain, pret = fait >= m.but and not pris, pris = pris,
		})
	end
	return {
		missions = liste, bonus = BONUS, bonusPret = nbPris >= #liste and not d.bonus, bonusPris = d.bonus,
		finDans = (d.jour + 1) * 86400 - os.time(),
	}
end

local dernierEnvoi: { [Player]: number } = {}
local function prevenir(joueur: Player)
	-- (pas plus de 2 mises à jour par seconde : les drifts arrivent vite)
	local t = os.clock()
	if dernierEnvoi[joueur] and t - dernierEnvoi[joueur] < 0.5 then
		return
	end
	dernierEnvoi[joueur] = t
	MissionsMaj:FireClient(joueur, etat(joueur))
end

local function progresser(joueur: Player, cle: string, quantite: number, maximum: boolean?)
	local d = a_jour(joueur)
	if not d then
		return
	end
	local concernee = nil
	for _, m in ipairs(missionsDuJour(d.jour)) do
		if m.cle == cle then
			concernee = m
		end
	end
	if not concernee then
		return -- (pas une mission d'aujourd'hui)
	end
	local avant = d.prog[cle] or 0
	if avant >= concernee.but then
		return
	end
	d.prog[cle] = if maximum then math.max(avant, quantite) else avant + quantite
	d.sale = true
	if d.prog[cle] >= concernee.but then
		MissionsMaj:FireClient(joueur, { type = "terminee", texte = concernee.texte, gain = concernee.gain })
		dernierEnvoi[joueur] = nil
	end
	prevenir(joueur)
end

local ProgresMission = Instance.new("BindableEvent")
ProgresMission.Name = "ProgresMission"
ProgresMission.Parent = ServerStorage
ProgresMission.Event:Connect(function(joueur: Player, cle: string, quantite: number?)
	if typeof(joueur) == "Instance" and joueur:IsA("Player") and type(cle) == "string" then
		progresser(joueur, cle, quantite or 1)
	end
end)

-- Les drifts (envoyés par MallDriftServer à chaque drift validé)
local DriftEnregistre = ServerStorage:WaitForChild("DriftEnregistre", 120) :: BindableEvent
DriftEnregistre.Event:Connect(function(joueur: Player, points: number)
	if type(points) ~= "number" or points <= 0 then
		return
	end
	progresser(joueur, "driftTotal", math.floor(points))
	progresser(joueur, "driftMax", math.floor(points), true)
	progresser(joueur, "driftNb", 1)
end)

-- RÉCLAMER (le serveur vérifie tout)
MissionsRemote.OnServerInvoke = function(joueur: Player, action: any, indice: any)
	local d = a_jour(joueur)
	if not d then
		return nil
	end
	local liste = missionsDuJour(d.jour)
	if action == "prendre" and type(indice) == "number" then
		local m = liste[indice]
		local cle = tostring(indice)
		if m and not d.pris[cle] and (d.prog[m.cle] or 0) >= m.but then
			d.pris[cle] = true
			d.sale = true
			local donner = ServerStorage:FindFirstChild("AjouterPieces") :: BindableEvent?
			local xp = ServerStorage:FindFirstChild("AjouterXP") :: BindableEvent?
			if donner then
				donner:Fire(joueur, m.gain, ("🎯 MISSION RÉUSSIE ! +%d 💰"):format(m.gain))
			end
			if xp then
				xp:Fire(joueur, m.gain // 2)
			end
			task.spawn(sauver, joueur)
		end
	elseif action == "bonus" then
		local tout = true
		for i = 1, #liste do
			if not d.pris[tostring(i)] then
				tout = false
			end
		end
		if tout and not d.bonus then
			d.bonus = true
			d.sale = true
			local donner = ServerStorage:FindFirstChild("AjouterPieces") :: BindableEvent?
			local xp = ServerStorage:FindFirstChild("AjouterXP") :: BindableEvent?
			if donner then
				donner:Fire(joueur, BONUS.Pieces, ("🏆 TOUTES LES MISSIONS ! +%d 💰"):format(BONUS.Pieces))
			end
			if xp then
				xp:Fire(joueur, BONUS.XP)
			end
			task.spawn(sauver, joueur)
		end
	end
	return etat(joueur)
end

---------------------------------------------------------------------
-- Ce que le serveur voit tout seul : monte-charges, raccourcis, zone de drift
---------------------------------------------------------------------
local derniere: { [Player]: Vector3 } = {}
local dansRaccourci: { [Player]: boolean } = {}
local function dansBoite(part: BasePart, pos: Vector3): boolean
	local l = part.CFrame:PointToObjectSpace(pos)
	local t = part.Size / 2
	return math.abs(l.X) <= t.X and math.abs(l.Y) <= t.Y and math.abs(l.Z) <= t.Z
end
task.spawn(function()
	while true do
		task.wait(0.5)
		local carte = workspace:FindFirstChild("GoldenMall")
		local raccourcis = carte and carte:FindFirstChild("Raccourcis")
		local teleporteurs = carte and carte:FindFirstChild("Teleporteurs")
		for joueur, _ in pairs(donnees) do
			local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine then
				local pos = racine.Position
				-- Zone de drift (parking P1, très loin à l'est)
				if pos.X > 1200 then
					progresser(joueur, "zoneDrift", 1, true)
				end
				-- Monte-charge : un grand saut juste à côté de l'arrivée d'un monte-charge
				local avant = derniere[joueur]
				if avant and teleporteurs and (pos - avant).Magnitude > 40 then
					for _, z in ipairs(teleporteurs:GetChildren()) do
						local dest = z:GetAttribute("Destination")
						if typeof(dest) == "CFrame" and z.Name:find("MonteCharge") and (dest.Position - pos).Magnitude < 25 then
							progresser(joueur, "cargo", 1)
						end
					end
				end
				derniere[joueur] = pos
				-- Raccourci : on compte une fois par passage
				local dedans = false
				if raccourcis then
					for _, z in ipairs(raccourcis:GetChildren()) do
						if z.Name == "ZoneRaccourci" and z:IsA("BasePart") and dansBoite(z, pos) then
							dedans = true
						end
					end
				end
				if dedans and not dansRaccourci[joueur] then
					progresser(joueur, "raccourci", 1)
				end
				dansRaccourci[joueur] = dedans
			end
		end
	end
end)

Players.PlayerAdded:Connect(charger)
for _, j in ipairs(Players:GetPlayers()) do
	task.spawn(charger, j)
end
Players.PlayerRemoving:Connect(function(joueur)
	sauver(joueur)
	donnees[joueur] = nil
	derniere[joueur] = nil
	dansRaccourci[joueur] = nil
	dernierEnvoi[joueur] = nil
end)
-- Sauvegarde régulière (si le serveur plante, on ne perd pas tout)
task.spawn(function()
	while true do
		task.wait(90)
		for joueur, _ in pairs(donnees) do
			task.spawn(sauver, joueur)
		end
	end
end)
game:BindToClose(function()
	for joueur, _ in pairs(donnees) do
		task.spawn(sauver, joueur)
	end
	task.wait(2)
end)

print("[Golden Mall] Missions du jour prêtes.")
