--[[ BONUS : missions du jour, amis présents, codes cadeaux, avantage « Argent x2 » et pack de départ. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local B = {}

-- LES CODES : à écrire en majuscules. argent = $ du jeu, prestige / diamant = coffrets, fin = dernier jour (facultatif).
-- Chaque joueur utilise un code une seule fois. Pour en ajouter un : copie une ligne, puis publie le jeu.
local CODES = {
	FOAM = { argent = 300 },
	SHINE = { argent = 500 },
	DUBAI = { argent = 200, prestige = 1 },
	XMAS = { argent = 1000, fin = "2027-01-06" },
}

local donnees, envoyer, carriere

-- LES COMPTES : d'où vient l'argent du jeu et où il part (create.roblox.com → Statistiques → Économie).
-- montant = $ gagnés (ou dépensés, si négatif). L'argent est déjà compté dans d.argent.
local AnalyticsService = game:GetService("AnalyticsService")
function B.compta(d, montant, genre, quoi)
	if montant == 0 or montant ~= montant then return end
	pcall(function()
		AnalyticsService:LogEconomyEvent(d.argentStat.Parent.Parent, if montant > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			"Dollars", math.abs(montant), math.max(0, d.argent), Enum.AnalyticsEconomyTransactionType[genre].Name, quoi)
	end)
end
local retour = Instance.new("RemoteEvent") -- serveur → joueur : réponse à un code, récompense reçue
retour.Name = "Retour"
retour.Parent = ReplicatedStorage

local function jour()
	return os.time() // 86400
end
local function arrondi(n)
	return math.max(5, math.floor(n / 5 + 0.5) * 5)
end

---------------------------------------------------------------
-- MISSIONS DU JOUR
---------------------------------------------------------------
local function tirer(d)
	local paye = C.Quartiers[C.QuartierDebloque(d.niveau)].paye
	local restantes, liste = table.clone(C.MissionsJour), {}
	for _ = 1, 3 do
		local m = table.remove(restantes, math.random(1, #restantes))
		table.insert(liste, { cle = m.cle, n = if m.cle == "argent" then arrondi(paye * m.n) else m.n, fait = 0, prix = arrondi(paye * m.prix), vus = {} })
	end
	d.missions = { jour = jour(), liste = liste, prix = arrondi(paye * C.COFFRE_DU_JOUR) }
end
local function aJour(d)
	if d.missions.jour ~= jour() then tirer(d) end
end
local function avancer(d, cle, combien)
	for _, m in d.missions.liste do
		if m.cle == cle then m.fait = math.min(m.n, m.fait + combien) end
	end
end

-- Cadeau de présence : combien de secondes encore, et combien de $
local function presence(d)
	local c = C.Presence[(d.missions.presents or 0) + 1]
	if not c then return nil end
	return { reste = math.max(0, c.minutes * 60 - (os.clock() - d.depuis)), prix = arrondi(C.Quartiers[C.QuartierDebloque(d.niveau)].paye * c.paye) }
end

---------------------------------------------------------------
-- AMIS ET « ARGENT X2 »
---------------------------------------------------------------
local function compterAmis(joueur)
	local d = donnees[joueur]
	if not d then return end
	local n = 0
	for id in d.amisIci do
		local autre = Players:GetPlayerByUserId(id)
		if autre and donnees[autre] then n += 1 end
	end
	n = math.min(n, C.AMIS.max)
	if n ~= d.amis then
		d.amis = n
		envoyer(joueur)
	end
end
local function verifierPass(joueur, d)
	if C.PASS.id <= 0 then return end
	for essai = 1, 3 do
		local ok, a = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, C.PASS.id) end)
		if ok then
			if a and donnees[joueur] == d and not d.pass then
				d.pass = true
				envoyer(joueur)
			end
			return
		end
		task.wait(essai * 2)
	end
end

---------------------------------------------------------------
-- UTILISÉ PAR LE SERVEUR
---------------------------------------------------------------
function B.brancher(lesDonnees, envoi, afficher)
	donnees, envoyer, carriere = lesDonnees, envoi, afficher
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, id, achete)
		local d = donnees[joueur]
		if achete and d and id == C.PASS.id and id > 0 then
			d.pass = true
			envoyer(joueur)
		end
	end)
end

function B.charger(d, s)
	s = s or {}
	d.amis, d.amisIci, d.pass = 0, {}, false
	d.codes, d.depart = s.codes or {}, s.depart == true
	d.missions, d.depuis = s.missions, os.clock()
	d.propose = s.propose or {} -- les deux petites propositions : 1 = à montrer, 2 = déjà vue
	if not d.missions then tirer(d) end
	aJour(d)
end
function B.garder(d)
	return { codes = d.codes, depart = d.depart, missions = d.missions, propose = d.propose }
end

function B.arriver(joueur)
	local d = donnees[joueur]
	if not d then return end
	task.spawn(verifierPass, joueur, d)
	for _, autre in Players:GetPlayers() do
		if autre ~= joueur then
			task.spawn(function()
				local ok, ami = pcall(function() return joueur:IsFriendsWithAsync(autre.UserId) end)
				local a = donnees[autre]
				if ok and ami and a and donnees[joueur] == d then
					d.amisIci[autre.UserId], a.amisIci[joueur.UserId] = true, true
					compterAmis(joueur)
					compterAmis(autre)
				end
			end)
		end
	end
end
function B.partir(joueur) -- le joueur n'est déjà plus dans les données
	for autre, d in table.clone(donnees) do
		if d.amisIci[joueur.UserId] then
			d.amisIci[joueur.UserId] = nil
			compterAmis(autre)
		end
	end
end

-- Voiture finie. gains = ce que le client a payé. Renvoie le bonus des amis et celui de « Argent x2 ».
function B.voitureFinie(d, gains, etoiles, demandes, parle, lieu)
	aJour(d)
	avancer(d, "voitures", 1)
	if etoiles == 5 then
		avancer(d, "etoiles", 1)
		d.propose.ami = d.propose.ami or 1 -- sa première voiture parfaite : le bon moment pour inviter un ami
	end
	if parle then
		avancer(d, "parler", 1)
		avancer(d, "demandes", demandes)
	end
	for _, m in d.missions.liste do
		if m.cle == "lieux" and not table.find(m.vus, lieu) then
			table.insert(m.vus, lieu)
			m.fait = math.min(m.n, #m.vus)
		end
	end
	gains = math.max(0, gains)
	local amis = math.floor(gains * C.AMIS.bonus * d.amis)
	local pass = if d.pass then gains + amis else 0
	avancer(d, "argent", gains + amis + pass)
	return amis, pass
end

-- LE BADGE : niveau, titre et note, au-dessus de la tête. Les autres le voient, pas soi-même.
function B.badge(joueur, d, note)
	local tete = joueur.Character and joueur.Character:FindFirstChild("Head")
	if not tete then return end
	local titre = C.Titres[1]
	for _, t in C.Titres do
		if d.niveau >= t.niveau then titre = t end
	end
	local b = tete:FindFirstChild("Badge")
	if not b then
		b = Instance.new("BillboardGui")
		b.Name, b.Size, b.StudsOffsetWorldSpace = "Badge", UDim2.fromScale(6, 1.3), Vector3.new(0, 3.4, 0)
		b.MaxDistance, b.PlayerToHideFrom = 90, joueur
		local texte = Instance.new("TextLabel")
		texte.Name, texte.Size, texte.BackgroundTransparency = "Titre", UDim2.fromScale(1, 1), 1
		texte.Font, texte.TextScaled = Enum.Font.BuilderSansExtraBold, true
		local trait = Instance.new("UIStroke")
		trait.Thickness, trait.Color = 2, Color3.fromRGB(15, 18, 27)
		trait.Parent = texte
		texte.Parent = b
		b.Parent = tete
	end
	-- Les 3 meilleurs de la semaine ont leur ligne en or
	b.Size = UDim2.fromScale(6, if d.podium then 1.9 else 1.3)
	b.Titre.TextColor3 = if d.podium then Color3.fromRGB(255, 202, 66) else Color3.fromRGB(table.unpack(titre.couleur))
	b.Titre.Text = (if d.podium then "#" .. d.podium .. " THIS WEEK\n" else "") .. titre.nom .. "  •  Lv " .. d.niveau .. (if d.lavages > 0 then string.format("\n★ %.1f", note) else "")
end

function B.etat(d)
	aJour(d)
	return { missions = d.missions.liste, prix = d.missions.prix, pris = d.missions.pris == true, amis = d.amis, pass = d.pass, depart = d.depart, presence = presence(d),
		propose = { ami = d.propose.ami == 1, depart = C.DEPART.id > 0 and d.lavages >= 2 and not d.depart and d.propose.depart ~= 2 and d.sauvegarde ~= "lecture" } }
end

-- Pack de départ reçu. Acheté deux fois par erreur, il est quand même donné : on ne garde jamais l'argent sans rien donner.
function B.packDeDepart(d)
	d.argent += C.DEPART.pieces
	d.coffrets.prestige += C.DEPART.prestige
	d.depart = true
end

local function donner(joueur, d, argent, texte, quoi)
	d.argent += argent
	B.compta(d, argent, "TimedReward", quoi)
	carriere(d)
	retour:FireClient(joueur, true, texte)
	envoyer(joueur)
end

function B.action(joueur, d, action, valeur)
	aJour(d)
	if action == "mission" and type(valeur) == "number" then
		local m = d.missions.liste[valeur]
		if m and m.fait >= m.n and not m.pris then
			m.pris = true
			donner(joueur, d, m.prix, "+" .. m.prix .. " $", "mission")
		end
	elseif action == "presence" then
		local c = presence(d)
		if c and c.reste <= 0 then
			d.missions.presents = (d.missions.presents or 0) + 1
			d.depuis = os.clock()
			donner(joueur, d, c.prix, "+" .. c.prix .. " $", "presence")
		end
	elseif action == "vu" and (valeur == "ami" or valeur == "depart") then -- montrée une fois, plus jamais ensuite
		if d.propose[valeur] ~= 2 then
			d.propose[valeur] = 2
			pcall(function() AnalyticsService:LogCustomEvent(joueur, if valeur == "ami" then "Invitation proposée" else "Pack de départ proposé") end)
		end
	elseif action == "coffreDuJour" then
		for _, m in d.missions.liste do
			if not m.pris then return end
		end
		if not d.missions.pris then
			d.missions.pris = true
			donner(joueur, d, d.missions.prix, "+" .. d.missions.prix .. " $", "coffre du jour")
		end
	elseif action == "code" and type(valeur) == "string" and #valeur <= 30 then
		local maintenant = os.clock()
		if maintenant - (d.dernierCode or -9) < 1 then return end
		d.dernierCode = maintenant
		local nom = string.upper((string.gsub(valeur, "%s", "")))
		local c = CODES[nom]
		if not c then
			retour:FireClient(joueur, false, "Ce code n'existe pas")
		elseif c.fin and os.date("!%Y-%m-%d") > c.fin then
			retour:FireClient(joueur, false, "Ce code est terminé")
		elseif table.find(d.codes, nom) then
			retour:FireClient(joueur, false, "Code déjà utilisé")
		else
			table.insert(d.codes, nom)
			for _, cle in { "prestige", "diamant" } do
				if c[cle] then d.coffrets[cle] += c[cle] end
			end
			donner(joueur, d, c.argent or 0, "Code accepté !", "code")
		end
	end
end

return B
