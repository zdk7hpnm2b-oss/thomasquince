--[[
	PartiesPrivees (Script, dans ServerScriptService)

	🔒 LES PARTIES PRIVÉES ENTRE AMIS
	  • « Créer une partie privée » : le jeu réserve un SERVEUR RIEN QUE POUR TOI
	    (aucun inconnu ne peut y entrer) et te donne un CODE À 6 CHIFFRES.
	  • Tes amis te rejoignent :
	      - avec le bouton « Inviter » (invitation Roblox : ils arrivent directement chez toi)
	      - ou en tapant le code dans « Rejoindre avec un code »
	  • Dans la partie privée, tout le jeu marche normalement (entraînement, chrono, battle,
	    Police contre Fugitifs) mais uniquement entre vous. Après une manche, le groupe reste
	    ensemble. L'HÔTE peut lancer Police contre Fugitifs pour tout le monde et exclure quelqu'un.
	  • 10 joueurs au maximum.
	Les codes sont gardés dans MemoryStoreService (partagé entre tous les serveurs du jeu).
	⚠️ Les téléportations ne marchent que dans le jeu PUBLIÉ (pas dans Studio).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local R = Config.PartiePrivee or {}
local MAX_JOUEURS = R.MaxJoueurs or 10
local DUREE_CODE = (R.DureeCodeHeures or 12) * 3600

local TYPE = Config.TypeDePlace()
-- La place où vit le salon privé : le lobby (ou la place unique en « ToutEnUn »)
local PLACE_SALON = if TYPE == "ToutEnUn" then game.PlaceId else (Config.Places.Lobby or 0)
-- Ce serveur est-il un serveur réservé (= une partie privée) ?
local SERVEUR_PRIVE = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0

local fonction = Instance.new("RemoteFunction")
fonction.Name = "PartiePrivee"
fonction.Parent = remotes
local annonce = Instance.new("RemoteEvent")
annonce.Name = "AnnoncePrivee"
annonce.Parent = remotes

-- (pour les autres scripts : code → accès au serveur réservé, pour y revenir après un mode)
local acces = Instance.new("BindableFunction")
acces.Name = "AccesSalonPrive"
acces.Parent = ServerStorage

-- (créé APRÈS les remotes : si MemoryStore est indisponible — Studio sans accès API —
--  la page s'ouvre quand même et affiche un message clair au lieu de ne rien faire)
local okCodes, codes = pcall(function()
	return MemoryStoreService:GetHashMap("PartiesPriveesMallDrift")
end)
if not okCodes then
	warn("[PartiesPrivees] MemoryStore indisponible : " .. tostring(codes))
	codes = nil
end

type InfoSalon = { a: string, p: number, h: number }

local function lire(code: string): InfoSalon?
	if not codes then
		return nil
	end
	local ok, info = pcall(function()
		return codes:GetAsync(code)
	end)
	if ok and type(info) == "table" and type(info.a) == "string" then
		return info
	end
	return nil
end
acces.OnInvoke = function(code: any): (string?, number?)
	if type(code) ~= "string" then
		return nil
	end
	local info = lire(code)
	if info then
		return info.a, info.p
	end
	return nil
end

local function nettoyerCode(code: any): string?
	if type(code) ~= "string" and type(code) ~= "number" then
		return nil
	end
	local chiffres = tostring(code):gsub("%D", "")
	if #chiffres ~= 6 then
		return nil
	end
	return chiffres
end

local function teleporter(joueur: Player, placeId: number, codeAcces: string?, donnees: { [string]: any }): (boolean, string?)
	if RunService:IsStudio() then
		return false, "Les parties privées marchent seulement dans le jeu publié (pas dans Studio)."
	end
	if placeId == 0 then
		return false, "Partie privée indisponible."
	end
	local options = Instance.new("TeleportOptions")
	if codeAcces then
		options.ReservedServerAccessCode = codeAcces
	end
	options:SetTeleportData(donnees)
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(placeId, { joueur }, options)
	end)
	if not ok then
		warn("[PartiesPrivees] Téléportation impossible : " .. tostring(err))
		return false, "Le voyage a échoué. Réessaie !"
	end
	return true
end

-- Envoie dans la partie privée du code donné
local function rejoindre(joueur: Player, code: string): (boolean, string?)
	if SERVEUR_PRIVE and workspace:GetAttribute("SalonCode") == code then
		return false, "Tu es déjà dans cette partie privée !"
	end
	local info = lire(code)
	if not info then
		return false, "Code introuvable (ou partie terminée). Vérifie les 6 chiffres !"
	end
	return teleporter(joueur, info.p, info.a, { salon = code, ouvrirMenu = true })
end

---------------------------------------------------------------------
-- LES DEMANDES DES JOUEURS
---------------------------------------------------------------------
local dernierAppel: { [Player]: number } = {}
local exclus: { [number]: boolean } = {}

local function estHote(joueur: Player): boolean
	return SERVEUR_PRIVE and workspace:GetAttribute("SalonHote") == joueur.UserId
end

fonction.OnServerInvoke = function(joueur: Player, action: any, valeur: any): (boolean, string?)
	-- (anti-spam : une demande à la fois)
	local maintenant = os.clock()
	if dernierAppel[joueur] and maintenant - dernierAppel[joueur] < 1.5 then
		return false, "Doucement… réessaie dans une seconde."
	end
	dernierAppel[joueur] = maintenant

	if action == "creer" then
		if RunService:IsStudio() then
			return false, "Les parties privées marchent seulement dans le jeu publié (pas dans Studio)."
		end
		if PLACE_SALON == 0 then
			return false, "Partie privée indisponible."
		end
		local ok, codeAcces = pcall(function()
			return TeleportService:ReserveServer(PLACE_SALON)
		end)
		if not ok or type(codeAcces) ~= "string" then
			warn("[PartiesPrivees] ReserveServer : " .. tostring(codeAcces))
			return false, "Impossible de créer la partie. Réessaie !"
		end
		-- Un code à 6 chiffres libre
		local code
		for _ = 1, 8 do
			local essai = ("%06d"):format(math.random(0, 999999))
			if essai:sub(1, 1) ~= "0" and not lire(essai) then
				code = essai
				break
			end
		end
		if not code then
			return false, "Impossible de créer la partie. Réessaie !"
		end
		local enregistre = codes ~= nil and pcall(function()
			codes:SetAsync(code, { a = codeAcces, p = PLACE_SALON, h = joueur.UserId }, DUREE_CODE)
		end)
		if not enregistre then
			return false, "Impossible de créer la partie. Réessaie !"
		end
		return teleporter(joueur, PLACE_SALON, codeAcces, { salon = code, hote = joueur.UserId, ouvrirMenu = true })
	elseif action == "rejoindre" then
		local code = nettoyerCode(valeur)
		if not code then
			return false, "Le code fait 6 chiffres."
		end
		return rejoindre(joueur, code)
	elseif action == "quitter" then
		if not SERVEUR_PRIVE then
			return false
		end
		return teleporter(joueur, PLACE_SALON, nil, { ouvrirMenu = true })
	elseif action == "exclure" then
		if not estHote(joueur) then
			return false, "Seul l'hôte peut exclure un joueur."
		end
		local cible = Players:GetPlayerByUserId(tonumber(valeur) or 0)
		if not cible or cible == joueur then
			return false
		end
		exclus[cible.UserId] = true
		annonce:FireClient(cible, { type = "message", texte = "🚪 L'hôte t'a retiré de la partie privée." })
		task.delay(1.5, function()
			if cible.Parent then
				local ok = teleporter(cible, PLACE_SALON, nil, { ouvrirMenu = true })
				if not ok then
					cible:Kick("Tu as été retiré de la partie privée.")
				end
			end
		end)
		return true
	elseif action == "lancer" then
		if not estHote(joueur) then
			return false, "Seul l'hôte peut lancer la partie pour tout le monde."
		end
		for _, j in ipairs(Players:GetPlayers()) do
			annonce:FireClient(j, { type = "lancer", hote = joueur.DisplayName })
		end
		return true
	end
	return false
end

---------------------------------------------------------------------
-- ARRIVÉES ET DÉPARTS
---------------------------------------------------------------------
local function arrivee(joueur: Player)
	local donnees = joueur:GetJoinData()
	local tp = donnees and donnees.TeleportData
	local salon = if type(tp) == "table" then nettoyerCode(tp.salon) else nil
	if salon then
		-- (retenu dans toutes les places : pour revenir dans le salon après un mode)
		joueur:SetAttribute("SalonPrive", salon)
	end

	if SERVEUR_PRIVE then
		if salon and workspace:GetAttribute("SalonCode") == nil then
			workspace:SetAttribute("SalonCode", salon)
			local hote = if type(tp) == "table" then tonumber(tp.hote) else nil
			workspace:SetAttribute("SalonHote", hote or joueur.UserId)
		end
		if workspace:GetAttribute("SalonHote") == nil then
			workspace:SetAttribute("SalonHote", joueur.UserId)
		end
		-- Exclu, ou partie pleine : retour au jeu public
		if exclus[joueur.UserId] or #Players:GetPlayers() > MAX_JOUEURS then
			task.delay(3, function()
				if joueur.Parent then
					annonce:FireClient(joueur, { type = "message", texte = "🔒 Cette partie privée est pleine." })
					task.wait(2)
					if not teleporter(joueur, PLACE_SALON, nil, { ouvrirMenu = true }) then
						joueur:Kick("Cette partie privée est pleine.")
					end
				end
			end)
			return
		end
		task.delay(4, function()
			for _, j in ipairs(Players:GetPlayers()) do
				if j ~= joueur then
					annonce:FireClient(j, { type = "message", texte = ("🔒 %s a rejoint la partie privée !"):format(joueur.DisplayName) })
				end
			end
		end)
	end

	-- Arrivé par une INVITATION (le code est dans les données de lancement) :
	-- direction la partie privée de l'ami
	local code = nettoyerCode(donnees and donnees.LaunchData)
	if code and workspace:GetAttribute("SalonCode") ~= code then
		task.delay(4, function()
			if not joueur.Parent then
				return
			end
			annonce:FireClient(joueur, { type = "message", texte = "🔒 Direction la partie privée de ton ami…" })
			local ok, erreur = rejoindre(joueur, code)
			if not ok and erreur then
				annonce:FireClient(joueur, { type = "message", texte = erreur })
			end
		end)
	end
end
Players.PlayerAdded:Connect(arrivee)
for _, j in ipairs(Players:GetPlayers()) do
	task.spawn(arrivee, j)
end

Players.PlayerRemoving:Connect(function(joueur)
	dernierAppel[joueur] = nil
	-- L'hôte part : le joueur suivant devient l'hôte
	if SERVEUR_PRIVE and workspace:GetAttribute("SalonHote") == joueur.UserId then
		for _, j in ipairs(Players:GetPlayers()) do
			if j ~= joueur then
				workspace:SetAttribute("SalonHote", j.UserId)
				annonce:FireClient(j, { type = "message", texte = ("👑 %s est maintenant l'hôte de la partie privée."):format(j.DisplayName) })
				break
			end
		end
	end
end)

-- (la partie privée vit tant que quelqu'un y joue : on prolonge le code)
if SERVEUR_PRIVE then
	task.spawn(function()
		while true do
			task.wait(1800)
			local code = workspace:GetAttribute("SalonCode")
			if type(code) == "string" and #Players:GetPlayers() > 0 then
				local info = lire(code)
				if info and codes then
					pcall(function()
						codes:SetAsync(code, info, DUREE_CODE)
					end)
				end
			end
		end
	end)
end
