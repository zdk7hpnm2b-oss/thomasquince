--[[ PROGRÈS : album des voitures (et voitures rares), classement de la semaine, style du camion, options, badges Roblox, coup de main. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local BadgeService = game:GetService("BadgeService")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local G = {}

local donnees, envoyer, carriere, camion
local annonce = Instance.new("RemoteEvent") -- serveur → joueur : un message à l'écran
annonce.Name = "Annonce"
annonce.Parent = ReplicatedStorage

local MODELES = 0
for _, q in C.Quartiers do MODELES += #q.voitures end

function G.brancher(lesDonnees, envoi, afficher, garer)
	donnees, envoyer, carriere, camion = lesDonnees, envoi, afficher, garer
end

---------------------------------------------------------------
-- LA SEMAINE : elle commence le lundi à 0 h (heure universelle)
---------------------------------------------------------------
local function semaine()
	return (os.time() // 86400 + 3) // 7
end
local function finSemaine() -- secondes avant la remise à zéro
	return ((semaine() + 1) * 7 - 3) * 86400 - os.time()
end
local function aJour(d)
	if d.semaine.n ~= semaine() then d.semaine = { n = semaine(), gagne = 0 } end
end
local magasins = {}
local function rangs(n)
	if magasins[n] == nil then
		local ok, m = pcall(function() return DataStoreService:GetOrderedDataStore("LavageDomicile_semaine_" .. n) end)
		magasins[n] = ok and m or false
	end
	return magasins[n]
end
function G.sauver(joueur, d) -- écrit seulement si le total a changé
	aJour(d)
	local total, m = math.floor(d.semaine.gagne), rangs(d.semaine.n)
	if not m or total <= 0 or d.semaineEcrite == total then return end
	if pcall(function() m:SetAsync(tostring(joueur.UserId), total) end) then d.semaineEcrite = total end
end

local lus, noms, classement = { n = 0, liste = {} }, {}, {}
function G.lire()
	local n = semaine()
	local m = rangs(n)
	if not m then return end
	local ok, page = pcall(function() return m:GetSortedAsync(false, 10):GetCurrentPage() end)
	if not ok then return end
	local liste = {}
	for _, l in page do
		local id = tonumber(l.key)
		if id and not noms[id] then
			local trouve, nom = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
			noms[id] = if trouve then nom else nil
		end
		if id and noms[id] then table.insert(liste, { id = id, nom = noms[id], gagne = l.value }) end
	end
	lus = { n = n, liste = liste }
end
-- Les 10 meilleurs de la semaine. Les joueurs présents sont toujours à jour. Renvoie aussi la place des 3 premiers.
function G.classer()
	local liste, vus = {}, {}
	for joueur, d in donnees do
		aJour(d)
		vus[joueur.UserId] = true
		if d.semaine.gagne > 0 then table.insert(liste, { id = joueur.UserId, nom = joueur.DisplayName, gagne = math.floor(d.semaine.gagne) }) end
	end
	if lus.n == semaine() then
		for _, l in lus.liste do
			if not vus[l.id] then table.insert(liste, l) end
		end
	end
	table.sort(liste, function(a, b) return if a.gagne == b.gagne then a.id < b.id else a.gagne > b.gagne end)
	classement = {}
	local podium = {}
	for i = 1, math.min(10, #liste) do
		classement[i] = liste[i]
		if i <= 3 then podium[liste[i].id] = i end
	end
	for joueur, d in donnees do
		if d.podium ~= podium[joueur.UserId] then
			d.podium = podium[joueur.UserId]
			carriere(d) -- le titre au-dessus de la tête change
		end
	end
	return classement, finSemaine()
end

---------------------------------------------------------------
-- BADGES
---------------------------------------------------------------
local function badge(joueur, d, cle)
	local id = C.BADGES[cle]
	if not id or id <= 0 or d.badges[cle] then return end
	d.badges[cle] = true
	task.spawn(function()
		local ok = pcall(function()
			if not BadgeService:UserHasBadgeAsync(joueur.UserId, id) then BadgeService:AwardBadgeAsync(joueur.UserId, id) end
		end)
		if not ok then d.badges[cle] = nil end -- on réessaiera à la prochaine voiture
	end)
end

---------------------------------------------------------------
-- SAUVEGARDE
---------------------------------------------------------------
function G.teinter(d) -- la mousse qui sort vraiment du canon
	local x = C.STYLE_PAR_CLE[d.style.mousse]
	d.choix.teinte = if x then x.teinte else d.choix.mousse
	if d.chantier then d.chantier.lavable:SetAttribute("mousse", d.choix.teinte) end
end
local OPTIONS = { bruits = { 0, 1, 1 }, machines = { 0, 1, 1 }, camera = { 0.4, 2, 1 } }
local function regler(o, s)
	s = if type(s) == "table" then s else {}
	for cle, r in OPTIONS do
		local v = s[cle]
		if type(v) == "number" and v == v then o[cle] = math.clamp(v, r[1], r[2]) elseif o[cle] == nil then o[cle] = r[3] end
	end
	-- « leger » (avant la version 14) pouvait s'activer tout seul : on ne le relit pas, tout le monde repart au maximum
	if type(s.allege) == "boolean" then o.allege = s.allege end
	if s.vu == true then o.vu = true end -- l'histoire du début a été vue
	return o
end
function G.charger(d, s)
	s = s or {}
	d.album, d.semaine, d.badges = s.album or {}, s.semaine or { n = semaine(), gagne = 0 }, {}
	d.albumFini = s.albumFini == true
	d.style = { eus = (s.style or {}).eus or {} }
	for _, genre in { "autocollant", "mousse", "neon" } do -- seulement ce qu'il possède vraiment
		local cle = (s.style or {})[genre]
		local x = cle and C.STYLE_PAR_CLE[cle]
		if x and x.genre == genre and d.style.eus[cle] then d.style[genre] = cle end
	end
	d.options = regler({}, s.options)
	G.teinter(d)
	aJour(d)
end
function G.garder(d)
	return { album = d.album, albumFini = d.albumFini, semaine = d.semaine, style = d.style, options = d.options }
end

---------------------------------------------------------------
-- VOITURES RARES ET ALBUM
---------------------------------------------------------------
-- Appelé pour chaque offre : une chance d'avoir une voiture rare. Une seule par choix de clients, et jamais une VIP.
function G.tirer(d, offre, i, deja)
	if deja or offre.vip or d.lavages == 0 then return false end
	local rare
	if d.lavages == C.RARE_OFFERTE and not d.album.vuRare then
		if i == 2 then rare = C.RARE["or"] end
	else
		local hasard = math.random()
		for _, r in C.Rares do
			if not (r.fin and os.date("!%Y-%m-%d") > r.fin) then
				hasard -= r.chance
				if hasard <= 0 then
					rare = r
					break
				end
			end
		end
	end
	if not rare then return false end
	offre.rare = rare.cle
	offre.prix *= rare.paye
	offre.paye *= rare.paye
	return true
end

function G.voitureFinie(joueur, d, offre, gagne, etoiles)
	aJour(d)
	d.semaine.gagne += math.max(0, gagne)
	badge(joueur, d, "premiere")
	if d.lavages >= 10 then badge(joueur, d, "dix") end
	if d.lavages >= 100 then badge(joueur, d, "cent") end
	if etoiles < 3 then return nil end -- une voiture mal lavée n'entre pas dans l'album
	local nom = C.Quartiers[offre.quartier].voitures[offre.modele].nom
	local carte = d.album[nom]
	local paye = C.Quartiers[offre.quartier].paye
	local info
	if not carte then
		carte = { n = 0, rares = {} }
		d.album[nom] = carte
		info = { nom = nom, prime = math.floor(paye * C.ALBUM.modele) }
	end
	carte.n += 1
	if offre.rare then
		badge(joueur, d, "rare")
		d.album.vuRare = true
		if not table.find(carte.rares, offre.rare) then
			table.insert(carte.rares, offre.rare)
			info = { nom = nom, rare = offre.rare, prime = math.floor(paye * C.ALBUM.rare) + (if info then info.prime else 0) }
		end
	end
	local n = 0
	for _, x in d.album do
		if type(x) == "table" then n += 1 end
	end
	if n >= MODELES then
		badge(joueur, d, "album")
		if not d.albumFini then
			d.albumFini = true
			info = info or { nom = nom, prime = 0 }
			info.complet = true
			info.prime += math.floor(paye * C.ALBUM.complet)
		end
	end
	if info then
		d.argent += info.prime
		G.compta(d, info.prime, "Gameplay", "album")
	end
	return info
end

---------------------------------------------------------------
-- CE QUE LE JOUEUR VOIT ET DEMANDE
---------------------------------------------------------------
-- Pendant le lavage, l'état part plusieurs fois par seconde : on n'y met que l'essentiel.
function G.etat(d)
	if d.phase == "travail" then return nil end
	local voisins = {}
	for joueur, autre in donnees do
		if autre ~= d and autre.phase == "travail" then
			local ch = autre.chantier
			table.insert(voisins, { id = joueur.UserId, nom = joueur.DisplayName, voiture = ch.voiture.nom, rare = ch.offre.rare, fait = (ch.rang - 1 + ch.progression) / #ch.etapes })
		end
	end
	return { album = d.album, total = MODELES, style = d.style, options = d.options, voisins = voisins, chez = d.chez,
		semaine = { liste = classement, moi = math.floor(d.semaine.gagne), fin = finSemaine() } }
end

function G.packStyle(d)
	for _, x in C.Styles do
		if x.vip then d.style.eus[x.cle] = true end
	end
	d.style.autocollant, d.style.mousse, d.style.neon = "couronnes", "arc", "neonarc"
	G.teinter(d)
end

function G.action(joueur, d, action, valeur)
	if action == "style" and type(valeur) == "string" then
		local x = C.STYLE_PAR_CLE[valeur]
		if not x or d.phase == "trajet" then return end
		if not d.style.eus[valeur] then -- pas encore à lui : il l'achète, et on le pose tout de suite
			if x.vip or d.argent < x.prix then return end
			d.argent -= x.prix
			G.compta(d, -x.prix, "Shop", "style " .. x.cle)
			d.style.eus[valeur] = true
			d.style[x.genre] = valeur
			carriere(d)
		else
			d.style[x.genre] = if d.style[x.genre] == valeur then nil else valeur -- un deuxième clic l'enlève
		end
		G.teinter(d)
		camion(joueur)
		envoyer(joueur)
	elseif action == "options" then
		regler(d.options, valeur)
	elseif action == "progres" then
		local maintenant = os.clock()
		if maintenant - (d.dernierProgres or -9) < 1 then return end
		d.dernierProgres = maintenant
		envoyer(joueur)
	end
end

function G.annoncer(joueur, texte, son)
	annonce:FireClient(joueur, texte, son)
end

return G
