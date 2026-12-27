-- Argent et sauvegarde : deux faux serveurs, un faux DataStore qu'on peut mettre en panne,
-- et une horloge qu'on avance à la main.
local O = require("./lib/outils")

-- Un petit ordonnanceur : task.wait, task.spawn et task.delay, sur le temps de O.horloge
local dormeurs = {}
local function lancer(co, ...)
	local ok, attente = coroutine.resume(co, ...)
	if not ok then error(attente) end
	if coroutine.status(co) ~= "dead" then table.insert(dormeurs, { co = co, a = O.horloge + (attente or 0) }) end
end
O.tache.wait = function(t) coroutine.yield(math.max(t or 0, 0.03)) return t end
O.tache.spawn = function(f, ...) lancer(coroutine.create(f), ...) end
O.tache.delay = function(t, f) table.insert(dormeurs, { co = coroutine.create(f), a = O.horloge + t }) end
local function avancer(duree)
	local fin = O.horloge + duree
	while true do
		local i
		for k, d in dormeurs do if d.a <= fin and (not i or d.a < dormeurs[i].a) then i = k end end
		if not i then break end
		local d = table.remove(dormeurs, i)
		O.horloge = math.max(O.horloge, d.a)
		lancer(d.co)
	end
	O.horloge = fin
end

-- Le faux DataStore (partagé par tous les serveurs)
local disque, panne, lenteur, avantRetour, ecritures = {}, false, 0, nil, 0
local function copie(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in t do c[k] = copie(v) end
	return c
end
local magasin = {}
function magasin:UpdateAsync(cle, f)
	if lenteur > 0 then O.tache.wait(lenteur) end
	if panne then error("503 : panne") end
	f(copie(disque[cle])) -- Roblox peut appeler la fonction plusieurs fois : on le fait exprès
	local v = f(copie(disque[cle]))
	if v ~= nil then disque[cle] = copie(v) ecritures += 1 end
	if avantRetour then avantRetour() end
	return v
end
local studio, guid = false, 0
O.services.DataStoreService = { GetDataStore = function() return magasin end }
O.services.RunService = { IsStudio = function() return studio end }
O.services.HttpService = { GenerateGUID = function() guid += 1 return "visite" .. guid end }

local function serveur()
	for _, m in { "server/Coffre", "server/Comptes" } do O.oublier(m) end
	local s = { joueurs = {} }
	O.services.Players = {
		GetPlayers = function() return s.joueurs end,
		PlayerAdded = { Connect = function(_, f) s.arrivee = f end },
		PlayerRemoving = { Connect = function(_, f) s.depart = f end },
	}
	s.comptes = O.charger("server/Comptes")
	s.comptes.demarrer()
	s.fermeture = O.fermeture
	function s.entrer(id)
		local a = {}
		local j = { UserId = id, Name = "J", GetAttribute = function(_, k) return a[k] end, SetAttribute = function(_, k, v) a[k] = v end }
		O.tache.spawn(s.arrivee, j)
		return j
	end
	function s.sortir(j) O.tache.spawn(s.depart, j) end
	return s
end
local S1, S2 = serveur(), serveur()
local function argent(j) return j:GetAttribute("Argent") end
local function etat(j) return j:GetAttribute("Sauvegarde") end
local function surDisque(id) return disque["J_" .. id] end

print("ÉCONOMIE")
local Eco, Config = O.charger("shared/Economie"), O.charger("shared/Config")
local moins = math.huge
for genre in Config.Voitures do moins = math.min(moins, Eco.paye(genre, 0)) end
local plusCher, total = 0, 0
for _, nom in Eco.NOMS do
	plusCher = math.max(plusCher, Eco.prix(nom, 1))
	local avant = 0
	for n = 1, 9 do
		local p = Eco.prix(nom, n)
		O.verifier(p > avant, nom .. " " .. n + 1 .. " : " .. p .. " $")
		avant = p total += p
	end
	O.verifier(Eco.prix(nom, 10) == nil, nom .. " : 10 est le maximum")
end
O.verifier(plusCher <= moins, "la toute première paye (" .. moins .. " $) suffit pour n'importe quelle amélioration")
print(string.format("       tout au maximum : %d $, soit environ %d livraisons", total, total / 190))
O.verifier(Eco.niveau(0 / 0) == 1 and Eco.niveau("x") == 1 and Eco.niveau(999) == 10 and Eco.niveau(-5) == 1, "niveaux abîmés corrigés")

print("SAUVEGARDE")
local j = S1.entrer(1)
O.verifier(etat(j) == "ok" and argent(j) == 0, "nouveau joueur")
S1.comptes.livraison(j, 100)
O.verifier(S1.comptes.ameliorer(j, "Moteur") == nil and argent(j) == 20 and j:GetAttribute("NiveauMoteur") == 2, "achat : 100 - 80 = 20 $, moteur niveau 2")
O.verifier(S1.comptes.ameliorer(j, "Moteur") == "REFUS_ARGENT" and argent(j) == 20, "pas assez d'argent : refusé, rien n'est pris")
avancer(125)
O.verifier(surDisque(1).d.argent == 20, "sauvegarde automatique toutes les 2 minutes")
S1.comptes.livraison(j, 200)
S1.sortir(j)
avancer(1)
O.verifier(surDisque(1).d.argent == 220 and surDisque(1).verrou == nil, "départ : écrit, verrou rendu")

-- Changement rapide de serveur, avec un DataStore lent
j = S1.entrer(1)
S1.comptes.livraison(j, 100)
lenteur = 1.5
S1.sortir(j)
local k = S2.entrer(1)
O.verifier(argent(k) == 0 and etat(k) == "chargement", "changement rapide de serveur : on attend l'ancien")
lenteur = 0
avancer(6)
O.verifier(etat(k) == "ok" and argent(k) == 320, "puis les 320 $ arrivent, rien de perdu")
-- L'ancien serveur ne peut plus rien écraser
local Coffre = O.charger("server/Coffre")
O.verifier(Coffre.ecrire(1, "vieille visite", { argent = 999999 }, false) == "perdu" and surDisque(1).d.argent == 320, "un autre serveur essaie d'écrire : bloqué ET signalé comme raté")

-- Quitter et revenir très vite sur le MÊME serveur
S2.comptes.livraison(k, 80)
lenteur = 1
S2.sortir(k)
k = S2.entrer(1)
avancer(8)
lenteur = 0
O.verifier(etat(k) == "ok" and argent(k) == 400, "parti et revenu aussitôt sur le même serveur : 400 $")

-- Panne au chargement
panne = true
S2.sortir(k)
avancer(10)
local avant = copie(surDisque(1))
j = S1.entrer(1)
avancer(20)
O.verifier(etat(j) == "attente", "panne : le joueur est prévenu et peut quand même jouer")
S1.comptes.livraison(j, 150)
O.verifier(S1.comptes.ameliorer(j, "Treuil") == "REFUS_PROGRESSION", "pas d'achat tant que ses vrais niveaux sont inconnus")
avancer(130)
O.verifier(S1.comptes.sauvegarder(j) == false and surDisque(1).d.argent == avant.d.argent, "aucune écriture pendant ce temps")
panne = false
avancer(400) -- (le verrou de la visite précédente, jamais rendu à cause de la panne, expire)
O.verifier(etat(j) == "ok" and argent(j) == 550 and j:GetAttribute("NiveauMoteur") == 2, "fin de la panne : 400 + 150 = 550 $, niveaux retrouvés")

-- Panne à l'écriture : jamais « réussi »
panne = true
local reponse
O.tache.spawn(function() reponse = S1.comptes.sauvegarder(j) end)
avancer(10)
O.verifier(reponse == false, "écriture ratée : la sauvegarde répond « raté », jamais « réussi »")
panne = false
O.tache.spawn(function() reponse = S1.comptes.sauvegarder(j) end)
O.verifier(reponse == true and surDisque(1).d.argent == 550, "écriture faite : « réussi »")

-- Verrou volé pendant qu'il joue
surDisque(1).verrou.s = "autre"
S1.comptes.livraison(j, 1000)
O.verifier(S1.comptes.sauvegarder(j) == false and etat(j) == "perdue" and surDisque(1).d.argent == 550, "verrou repris ailleurs : plus rien n'est écrit, joueur prévenu")
S1.sortir(j)
avancer(2)
O.verifier(surDisque(1).verrou.s == "autre", "son départ ne touche pas au verrou de l'autre")

-- Départ pendant le chargement
lenteur = 2
j = S1.entrer(2)
S1.comptes.livraison(j, 100)
avancer(0.5)
S1.sortir(j)
avancer(10)
lenteur = 0
O.verifier(surDisque(2).verrou == nil and surDisque(2).d.argent == 100, "parti pendant le chargement : verrou rendu, gain gardé")

-- Données illisibles
disque["J_3"] = "n'importe quoi"
j = S1.entrer(3)
avancer(200)
S1.sortir(j)
avancer(20)
O.verifier(disque["J_3"] == "n'importe quoi", "données illisibles : jamais écrasées")
disque["J_4"] = { d = { argent = 0 / 0, livraisons = -3, niveaux = { Moteur = 99 }, album = { a = 1 } } }
j = S1.entrer(4)
O.verifier(argent(j) == 0 and j:GetAttribute("Livraisons") == 0 and j:GetAttribute("NiveauMoteur") == 10, "valeurs abîmées corrigées")

-- Fermeture du serveur avec 4 joueurs, DataStore lent
local liste = {}
for id = 11, 13 do liste[id] = S1.entrer(id) end
for id = 11, 13 do S1.comptes.livraison(liste[id], id) end
S1.comptes.livraison(j, 14)
lenteur = 3
local fini = false
local debut = O.horloge
O.tache.spawn(function() S1.fermeture() fini = O.horloge - debut end)
avancer(26)
lenteur = 0
local bons = 0
for id = 11, 13 do if surDisque(id).d.argent == id and surDisque(id).verrou == nil then bons += 1 end end
O.verifier(bons == 3 and surDisque(4).d.argent == 14 and surDisque(4).d.album.a == 1, "fermeture du serveur : 4 joueurs sauvegardés, données inconnues gardées")
O.verifier(fini and fini < 10, "fermeture en " .. string.format("%.1f", fini or -1) .. " s (30 au maximum)")

-- Studio sans accès aux sauvegardes
studio, panne = true, true
local n = ecritures
j = S2.entrer(20)
S2.comptes.livraison(j, 100)
O.verifier(etat(j) == "essai" and S2.comptes.ameliorer(j, "Phares") == nil, "Studio sans DataStore : on peut jouer et acheter")
S2.sortir(j)
avancer(5)
O.verifier(ecritures == n, "… et rien n'est écrit")

-- Le moteur
local Modele = O.charger("shared/ModeleConduite")
local function pointe(n)
	local e, v, t50 = Modele.nouveau(), 0, nil
	local a, b = Eco.moteur(n)
	for i = 1, 900 do
		v = Modele.avancer(e, { dt = 1 / 60, gaz = 1, volant = 0, avant = v, cote = 0, auSol = true, surRoute = true, tactile = false, vitesseMoteur = a, forceMoteur = b })
		if v > 50 and not t50 then t50 = i / 60 end
	end
	return v, t50
end
local v1, t1 = pointe(1)
local v10, t10 = pointe(10)
O.verifier(math.abs(v1 - 62) < 0.5 and v10 > 78 and v10 < 80 and t10 < t1, string.format("moteur : %.0f puis %.0f de pointe, 0 à 50 en %.1f s puis %.1f s", v1, v10, t1, t10))
O.fin()
