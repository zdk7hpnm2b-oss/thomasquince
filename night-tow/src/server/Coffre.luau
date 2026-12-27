--!strict
--[[
	Coffre : le seul endroit qui parle au DataStore. Toujours UpdateAsync, toujours avec un verrou.
	Le verrou porte le numéro de la VISITE : un joueur qui quitte et revient vite, même sur le même
	serveur, attend que sa visite précédente ait fini d'écrire. Aucune partie ne peut en écraser une autre.
]]
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)

local Coffre = {}

local S = Config.Sauvegarde
local magasin: DataStore? = nil

local function ouvrir(): DataStore
	local m = magasin or DataStoreService:GetDataStore(S.Nom) -- (erreur si le jeu n'est pas publié)
	magasin = m
	return m
end

local function cle(id: number): string
	return "J_" .. id
end

--[[
	Prend le verrou et lit. Renvoie :
	« ok » + les données (nil = nouveau joueur), « occupe » (une autre visite n'a pas fini), ou « erreur ».
]]
function Coffre.lire(id: number, visite: string): (string, any)
	local resultat: string, lu: any = "erreur", nil
	local ok, erreur = pcall(function()
		ouvrir():UpdateAsync(cle(id), function(ancien: any)
			-- (Roblox peut relancer cette fonction : on repart de zéro à chaque fois)
			resultat, lu = "erreur", nil
			if ancien ~= nil and (type(ancien) ~= "table" or type(ancien.d) ~= "table") then
				return nil -- données illisibles : on n'y touche surtout pas
			end
			local v = ancien and ancien.verrou
			if v and v.s ~= visite and os.time() - v.t < S.Expiration then
				resultat = "occupe"
				return nil
			end
			resultat, lu = "ok", ancien and ancien.d
			return { d = lu or {}, verrou = { s = visite, t = os.time() } }, { id }
		end)
	end)
	if not ok then
		warn("[Coffre] lecture : " .. tostring(erreur))
		return "erreur", nil
	end
	return resultat, lu
end

--[[
	Écrit, et rend le verrou si « finir ». Renvoie :
	« ok » SEULEMENT si les données sont vraiment écrites, « perdu » si le verrou n'est plus à nous, ou « erreur ».
]]
function Coffre.ecrire(id: number, visite: string, donnees: any, finir: boolean): string
	local resultat = "erreur"
	local ok, erreur = pcall(function()
		ouvrir():UpdateAsync(cle(id), function(ancien: any)
			resultat = "perdu"
			local v = type(ancien) == "table" and ancien.verrou
			if not v or v.s ~= visite then
				return nil
			end
			resultat = "ok"
			return { d = donnees, verrou = if finir then nil else { s = visite, t = os.time() } }, { id }
		end)
	end)
	if not ok then
		warn("[Coffre] écriture : " .. tostring(erreur))
		return "erreur"
	end
	return resultat
end

return Coffre
