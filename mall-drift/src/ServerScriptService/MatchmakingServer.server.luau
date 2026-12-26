--[[
	MatchmakingServer  (Script)
	À placer dans : ServerScriptService   — nom conseillé : MatchmakingServer

	LE MATCHMAKING ENTRE LES PLACES DE L'EXPÉRIENCE
	  • Dans le LOBBY (place de départ, publique) :
	      - 🏁 Entraînement : on part tout de suite vers la place Entraînement
	      - 🔥 Drift Battle : on part tout de suite vers la place Drift Battle
	      - 🌐 Police contre Fugitifs : on entre dans une FILE D'ATTENTE. Dès qu'il y
	        a assez de joueurs (ou avec les bots de test), le matchmaking crée un
	        serveur privé et y envoie le groupe (jusqu'à 20 joueurs) ENSEMBLE.
	  • Dans les PLACES DE JEU : le bouton « Retour au lobby ».
	Rien ne se passe en mode « ToutEnUn » (KartConfig > Config.Places pas rempli).
	Les téléportations ne marchent que dans le jeu publié (pas dans Studio).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)

local TYPE = Config.TypeDePlace()
local P = Config.Partie or {}
local JOUEURS_MIN = P.JoueursMin or 2
local MAX_PAR_PARTIE = 8 -- (4 contre 4 au maximum : serveurs de 8)
local ATTENTE_BOTS = 8 -- seul dans la file avec les bots de test : départ au bout de 8 s

local Voyage = Instance.new("RemoteEvent")
Voyage.Name = "Voyage"
Voyage.Parent = remotes

if TYPE == "ToutEnUn" then
	return -- tout se joue dans cette place : pas de téléportation
end

---------------------------------------------------------------------
-- Téléporter des joueurs vers une place
---------------------------------------------------------------------
local function teleporter(joueurs: { Player }, placeId: number, donnees: { [string]: any }, codeServeurPrive: string?): boolean
	if placeId == 0 or #joueurs == 0 then
		return false
	end
	-- 🔒 Partie privée : le code du salon suit le groupe, et le retour au lobby
	-- ramène dans LE salon privé (pas dans un lobby public)
	local salon = joueurs[1]:GetAttribute("SalonPrive")
	if type(salon) == "string" then
		donnees.salon = salon
		if placeId == Config.Places.Lobby and not codeServeurPrive then
			local accesSalon = game:GetService("ServerStorage"):FindFirstChild("AccesSalonPrive")
			if accesSalon then
				local ok, codeAcces = pcall(function()
					return (accesSalon :: BindableFunction):Invoke(salon)
				end)
				if ok and type(codeAcces) == "string" then
					codeServeurPrive = codeAcces
				end
			end
		end
	end
	local options = Instance.new("TeleportOptions")
	if codeServeurPrive then
		options.ReservedServerAccessCode = codeServeurPrive
	end
	options:SetTeleportData(donnees)
	local ok, erreur = pcall(function()
		TeleportService:TeleportAsync(placeId, joueurs, options)
	end)
	if not ok then
		warn("[Matchmaking] Téléportation impossible : " .. tostring(erreur))
		for _, j in ipairs(joueurs) do
			Voyage:FireClient(j, { type = "erreur", texte = "Impossible de rejoindre la partie. Réessaie !" })
		end
	end
	return ok
end

TeleportService.TeleportInitFailed:Connect(function(joueur: Player)
	joueur:SetAttribute("Pret", false)
	Voyage:FireClient(joueur, { type = "erreur", texte = "Le voyage a échoué. Réessaie !" })
end)

---------------------------------------------------------------------
-- Dans une PLACE DE JEU : retour au lobby
---------------------------------------------------------------------
if TYPE ~= "Lobby" then
	Voyage.OnServerEvent:Connect(function(joueur: Player, info)
		if type(info) ~= "table" then
			return
		end
		if info.mode == "Lobby" then
			Voyage:FireClient(joueur, { type = "depart", texte = "Retour au lobby…" })
			teleporter({ joueur }, Config.Places.Lobby, { ouvrirMenu = true })
		elseif (info.mode == "Entrainement" or info.mode == "DriftBattle") and info.mode ~= TYPE then
			-- Le menu d'accueil marche aussi ici : on part directement vers l'autre mode
			Voyage:FireClient(joueur, { type = "depart", texte = if info.mode == "Entrainement" then "Direction l'entraînement…" else "Direction le Drift Battle…" })
			teleporter({ joueur }, Config.Places[info.mode] or 0, { mode = info.mode, chrono = info.chrono == true, circuit = if type(info.circuit) == "string" then string.sub(info.circuit, 1, 20) else nil, course = info.course == true })
		elseif info.mode == "PoliceFugitifs" then
			-- La file d'attente est au lobby : on y va, et on entre dans la file tout seul
			Voyage:FireClient(joueur, { type = "depart", texte = "Recherche d'une partie en ligne…" })
			teleporter({ joueur }, Config.Places.Lobby, { fileAuto = true })
		end
	end)
	print(("[Matchmaking] Place de jeu « %s » : retour au lobby prêt."):format(TYPE))
	return
end

---------------------------------------------------------------------
-- Dans le LOBBY : départs directs + file d'attente Police contre Fugitifs
---------------------------------------------------------------------
local file: { Player } = {}
local entreeDansLaFile: { [Player]: number } = {}

local function retirerDeLaFile(joueur: Player)
	for i, j in ipairs(file) do
		if j == joueur then
			table.remove(file, i)
			break
		end
	end
	entreeDansLaFile[joueur] = nil
	joueur:SetAttribute("Pret", false)
end

-- Amitiés Roblox (mises en cache : la file est vérifiée toutes les secondes)
local amities: { [string]: boolean } = {}
local function cleAmitie(a: Player, b: Player): string
	return if a.UserId < b.UserId then a.UserId .. ":" .. b.UserId else b.UserId .. ":" .. a.UserId
end
local function sontAmis(a: Player, b: Player): boolean
	return amities[cleAmitie(a, b)] == true
end
local function verifierAmities(joueur: Player)
	for _, autre in ipairs(file) do
		if autre ~= joueur and amities[cleAmitie(joueur, autre)] == nil then
			local ok, amis = pcall(function()
				return joueur:IsFriendsWith(autre.UserId)
			end)
			amities[cleAmitie(joueur, autre)] = ok and amis == true
		end
	end
end

-- 🏁 COURSE CHRONO À PLUSIEURS : une petite file à part. Dès qu'il y a 2 pilotes (6 au max),
-- on les envoie ENSEMBLE dans un serveur privé de la place Entraînement (la course part
-- dès que tout le groupe est arrivé). Seul au bout de 25 s : on part dans un serveur
-- public (d'autres joueurs peuvent y rejoindre la course, sinon départ en solo).
local fileCourse: { Player } = {}
local entreeCourse: { [Player]: number } = {}
local function retirerDeFileCourse(joueur: Player)
	local i = table.find(fileCourse, joueur)
	if i then
		table.remove(fileCourse, i)
	end
	entreeCourse[joueur] = nil
end
Players.PlayerRemoving:Connect(retirerDeFileCourse)
task.spawn(function()
	local C = Config.Chrono or {}
	local MAX = C.PilotesMax or 6
	while true do
		task.wait(1)
		for i = #fileCourse, 1, -1 do
			if not fileCourse[i].Parent then
				table.remove(fileCourse, i)
			end
		end
		if #fileCourse >= 2 then
			local groupe = {}
			for _ = 1, math.min(#fileCourse, MAX) do
				local j = table.remove(fileCourse, 1) :: Player
				entreeCourse[j] = nil
				table.insert(groupe, j)
			end
			for _, j in ipairs(groupe) do
				Voyage:FireClient(j, { type = "depart", texte = ("🏁 %d pilotes trouvés, en route vers la ligne de départ…"):format(#groupe) })
			end
			local ok, code = pcall(function()
				return TeleportService:ReserveServer(Config.Places.Entrainement)
			end)
			if ok and code then
				teleporter(groupe, Config.Places.Entrainement, { mode = "Entrainement", chrono = true, course = true, attendus = #groupe }, code)
			else
				teleporter(groupe, Config.Places.Entrainement, { mode = "Entrainement", chrono = true, course = true })
			end
		elseif #fileCourse == 1 and os.clock() - (entreeCourse[fileCourse[1]] or os.clock()) >= 25 then
			local j = table.remove(fileCourse, 1) :: Player
			entreeCourse[j] = nil
			Voyage:FireClient(j, { type = "depart", texte = "🏁 Direction la ligne de départ…" })
			teleporter({ j }, Config.Places.Entrainement, { mode = "Entrainement", chrono = true, course = true })
		end
		for _, j in ipairs(fileCourse) do
			Voyage:FireClient(j, { type = "fileCourse", n = #fileCourse, reste = math.max(0, 25 - math.floor(os.clock() - (entreeCourse[j] or os.clock()))) })
		end
	end
end)

Voyage.OnServerEvent:Connect(function(joueur: Player, info)
	if type(info) ~= "table" then
		return
	end
	if info.mode == "CourseChrono" then
		retirerDeLaFile(joueur)
		if not table.find(fileCourse, joueur) then
			table.insert(fileCourse, joueur)
			entreeCourse[joueur] = os.clock()
		end
		return
	elseif info.mode == "CourseAnnuler" then
		retirerDeFileCourse(joueur)
		Voyage:FireClient(joueur, { type = "fileCourse", n = 0, annule = true })
		return
	end
	retirerDeFileCourse(joueur)
	if info.mode == "Entrainement" or info.mode == "DriftBattle" then
		retirerDeLaFile(joueur)
		Voyage:FireClient(joueur, { type = "depart", texte = if info.mode == "Entrainement" then "Direction l'entraînement…" else "Direction le Drift Battle…" })
		teleporter({ joueur }, Config.Places[info.mode], { mode = info.mode, chrono = info.chrono == true, circuit = if type(info.circuit) == "string" then string.sub(info.circuit, 1, 20) else nil })
	elseif info.mode == "PoliceFugitifs" then
		if joueur:GetAttribute("Pret") then
			retirerDeLaFile(joueur) -- (recliquer = quitter la file)
		else
			table.insert(file, joueur)
			entreeDansLaFile[joueur] = os.clock()
			joueur:SetAttribute("Pret", true)
			task.spawn(verifierAmities, joueur)
		end
	end
end)

Players.PlayerRemoving:Connect(retirerDeLaFile)

task.spawn(function()
	while true do
		task.wait(1)
		-- On retire les joueurs partis
		for i = #file, 1, -1 do
			if not file[i].Parent then
				table.remove(file, i)
			end
		end
		-- Assez de monde ? (ou un joueur seul depuis 8 s, avec les bots de test)
		local plusAncien = file[1] and entreeDansLaFile[file[1]] or os.clock()
		-- (bots de test seulement dans Studio : en ligne, que des vraies personnes)
		local avecBots = game:GetService("RunService"):IsStudio() and (P.BotsTest or 0) > 0 and #file >= 1 and os.clock() - plusAncien >= ATTENTE_BOTS
		if #file >= JOUEURS_MIN or avecBots then
			-- 👥 Les AMIS restent ensemble : on range la file pour que chaque joueur soit suivi
			-- de ses amis (ordre d'arrivée respecté pour le reste), puis on prend les premiers
			local rangee: { Player } = {}
			local place: { [Player]: boolean } = {}
			for _, j in ipairs(file) do
				if not place[j] then
					local aTraiter = { j }
					place[j] = true
					while #aTraiter > 0 do
						local x = table.remove(aTraiter, 1) :: Player
						table.insert(rangee, x)
						for _, y in ipairs(file) do
							if not place[y] and sontAmis(x, y) then
								place[y] = true
								table.insert(aTraiter, y)
							end
						end
					end
				end
			end
			local groupe = {}
			for i = 1, math.min(#rangee, MAX_PAR_PARTIE) do
				table.insert(groupe, rangee[i])
			end
			for _, j in ipairs(groupe) do
				-- (d'abord « trouvée », puis on quitte la file : l'écran de recherche ne clignote pas)
				Voyage:FireClient(j, { type = "depart", trouve = true, n = #groupe, texte = ("🚓 Partie trouvée ! %d joueur%s, c'est parti…"):format(#groupe, if #groupe > 1 then "s" else "") })
				retirerDeLaFile(j)
			end
			local ok, code = pcall(function()
				return TeleportService:ReserveServer(Config.Places.PoliceFugitifs)
			end)
			if ok and code then
				teleporter(groupe, Config.Places.PoliceFugitifs, { mode = "PoliceFugitifs", attendus = #groupe }, code)
			else
				warn("[Matchmaking] Impossible de créer le serveur privé : " .. tostring(code))
				for _, j in ipairs(groupe) do
					Voyage:FireClient(j, { type = "erreur", texte = "Impossible de créer la partie. Réessaie !" })
				end
			end
		end
		Voyage:FireAllClients({ type = "file", n = #file, min = JOUEURS_MIN })
	end
end)

print("[Matchmaking] Lobby prêt : Entraînement, Drift Battle, file Police contre Fugitifs.")
