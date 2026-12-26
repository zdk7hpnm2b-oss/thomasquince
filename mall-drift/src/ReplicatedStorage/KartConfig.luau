--[[
	KartConfig  (ModuleScript)
	À placer dans : ReplicatedStorage   — nom exact : KartConfig

	Le fichier des RÉGLAGES. Change les chiffres ici pour modifier le jeu
	sans toucher au reste du code.
]]

local Lighting = game:GetService("Lighting")

local Config = {}

Config.NomDuJeu = "Mall Drift"
Config.Lieu = "Dubaï"

---------------------------------------------------------------------
-- LES PLACES DE L'EXPÉRIENCE (lobby + places de jeu)
-- Mets ici le numéro (PlaceId) de chaque place, visible sur le Creator Hub.
-- Tant que Lobby = 0, tout le jeu tourne dans UNE seule place (pratique pour
-- tester dans Studio). Le même fichier est publié dans toutes les places :
-- chacune reconnaît son rôle grâce à son PlaceId.
---------------------------------------------------------------------
Config.Places = {
	Lobby = 0, -- la place de départ (publique) : garage + menu + matchmaking
	Entrainement = 0, -- drift libre avec la police bot
	PoliceFugitifs = 0, -- les manches en équipes (serveurs privés créés par le matchmaking)
	DriftBattle = 0, -- le défi solo + classement mondial
	Jeu4 = 0, -- (réservée pour un 4e mode de jeu)
}

-- Le rôle de la place où tourne le jeu : "Lobby", "Entrainement", "PoliceFugitifs",
-- "DriftBattle", "Jeu4", ou "ToutEnUn" (tout dans une seule place)
function Config.TypeDePlace(): string
	if Config.Places.Lobby == 0 then
		return "ToutEnUn"
	end
	for nom, id in pairs(Config.Places) do
		if id ~= 0 and id == game.PlaceId then
			return nom
		end
	end
	return "ToutEnUn" -- (place inconnue, par exemple un fichier pas encore publié)
end

---------------------------------------------------------------------
-- LES KARTS  (Niveau = niveau du joueur nécessaire ; Prix = pièces 💰 pour l'acheter ensuite)
-- VitesseMax     : vitesse de pointe (≈ km/h affichés)
-- Acceleration   : vitesse pour atteindre la vitesse max
-- Freinage       : puissance du frein
-- Rotation       : vitesse de rotation en conduite normale
-- RotationDrift  : multiplicateur de rotation en drift (360 !)
-- Adherence      : plus c'est haut, moins ça glisse (conduite normale)
-- AdherenceDrift : adhérence en drift (bas = grosse glissade)
-- Boost          : vitesse gagnée après un beau drift (2 étoiles ou +)
---------------------------------------------------------------------
Config.Karts = {
	Basique = {
		Nom = "Kart Basique", Niveau = 1, Ordre = 1,
		Description = "Équilibré, parfait pour apprendre.",
		VitesseMax = 50, Acceleration = 32, Freinage = 70,
		Rotation = 2.5, RotationDrift = 2.1, Adherence = 2.6, AdherenceDrift = 0.35, Boost = 16,
	},
	Chariot = {
		Nom = "Chariot Turbo", Niveau = 3, Ordre = 2, Prix = 1500,
		Description = "Un caddie motorisé. Glisse énormément !",
		VitesseMax = 46, Acceleration = 30, Freinage = 60,
		Rotation = 3.1, RotationDrift = 2.3, Adherence = 1.8, AdherenceDrift = 0.2, Boost = 15,
	},
	Bolide = {
		Nom = "Bolide Sport", Niveau = 6, Ordre = 3, Prix = 7500,
		Description = "Rapide et précis, avec un aileron.",
		VitesseMax = 66, Acceleration = 42, Freinage = 80,
		Rotation = 2.6, RotationDrift = 2.2, Adherence = 3, AdherenceDrift = 0.3, Boost = 22,
	},
	ProDubai = {
		Nom = "Kart Pro Dubaï", Niveau = 10, Ordre = 4, Prix = 30000,
		Description = "Le kart des champions. Finitions dorées.",
		VitesseMax = 74, Acceleration = 48, Freinage = 85,
		Rotation = 2.8, RotationDrift = 2.3, Adherence = 3.3, AdherenceDrift = 0.28, Boost = 26,
	},
	-- ✨ KART EXCLUSIF : seulement en Robux (pas de niveau requis). Carrosserie
	-- arc-en-ciel animée, ailes néon, corne dorée, paillettes d'étoiles et
	-- traînée arc-en-ciel. Crée un « Produit pour développeurs » et mets son numéro ici.
	Galaxie = {
		Nom = "Licorne Galaxie", Niveau = 1, Ordre = 5,
		Exclusif = true, ProduitId = 0, PrixAffiche = "R$ 399",
		Description = "LE PLUS RAPIDE ✨ 76 km/h : la police ne te rattrape plus !",
		VitesseMax = 76, Acceleration = 50, Freinage = 85,
		Rotation = 2.9, RotationDrift = 2.4, Adherence = 3.2, AdherenceDrift = 0.26, Boost = 28,
	},
	-- 🎄 KART DE NOËL : le traîneau (patins dorés, clochettes, sac de cadeaux). En vente à Noël.
	Traineau = {
		Nom = "Traîneau de Noël", Niveau = 1, Ordre = 6,
		Exclusif = true, ProduitId = 0, PrixAffiche = "R$ 199",
		Description = "ÉDITION NOËL 🎄 72 km/h : tu sèmes la police !",
		VitesseMax = 72, Acceleration = 46, Freinage = 82,
		Rotation = 2.8, RotationDrift = 2.4, Adherence = 3, AdherenceDrift = 0.24, Boost = 26,
	},
}
for id, k in pairs(Config.Karts) do
	k.Kart = id -- (pratique pour les achats)
end

---------------------------------------------------------------------
-- PERSONNALISATION (le garage VIP)
---------------------------------------------------------------------
-- Les couleurs s'ACHÈTENT avec des pièces 💰 (Prix = 0 : gratuite). Une couleur
-- achetée sert partout : carrosserie, jantes, siège, bandes.
Config.Couleurs = {
	{ Nom = "Blanc", Couleur = Color3.fromRGB(240, 240, 240), Niveau = 1, Prix = 0 },
	{ Nom = "Noir", Couleur = Color3.fromRGB(25, 25, 28), Niveau = 1, Prix = 0 },
	{ Nom = "Bleu", Couleur = Color3.fromRGB(35, 105, 215), Niveau = 1, Prix = 0 },
	{ Nom = "Gris", Couleur = Color3.fromRGB(140, 145, 155), Niveau = 1, Prix = 50 },
	{ Nom = "Rouge", Couleur = Color3.fromRGB(215, 35, 40), Niveau = 1, Prix = 100 },
	{ Nom = "Jaune", Couleur = Color3.fromRGB(250, 205, 30), Niveau = 1, Prix = 100 },
	{ Nom = "Orange", Couleur = Color3.fromRGB(245, 130, 30), Niveau = 1, Prix = 300 },
	{ Nom = "Vert", Couleur = Color3.fromRGB(40, 170, 80), Niveau = 1, Prix = 300 },
	{ Nom = "Turquoise", Couleur = Color3.fromRGB(30, 200, 200), Niveau = 1, Prix = 300 },
	{ Nom = "Bleu nuit", Couleur = Color3.fromRGB(20, 35, 90), Niveau = 1, Prix = 500 },
	{ Nom = "Bordeaux", Couleur = Color3.fromRGB(110, 20, 40), Niveau = 1, Prix = 500 },
	{ Nom = "Rose", Couleur = Color3.fromRGB(245, 120, 180), Niveau = 1, Prix = 500 },
	{ Nom = "Violet", Couleur = Color3.fromRGB(130, 70, 200), Niveau = 1, Prix = 1000 },
	{ Nom = "Sable", Couleur = Color3.fromRGB(215, 190, 140), Niveau = 1, Prix = 1000 },
	{ Nom = "Vert menthe", Couleur = Color3.fromRGB(150, 230, 190), Niveau = 1, Prix = 1500 },
	{ Nom = "Or", Couleur = Color3.fromRGB(225, 175, 45), Niveau = 1, Prix = 2500 },
}

---------------------------------------------------------------------
-- LA MONNAIE DU JEU : les pièces 💰 (gagnées en jouant)
---------------------------------------------------------------------
Config.Monnaie = {
	-- ⚖️ ÉQUILIBRE : 1er kart (Chariot) en ~40 min, Bolide en ~3-4 h, Kart Pro Dubaï en ~12-15 h
	-- de jeu (moins avec la roue, les cadeaux et les modes). Des petites couleurs pas chères
	-- pour se faire plaisir tout de suite, et un vrai objectif long pour les fidèles.
	PointsParPiece = 150, -- 1 pièce pour 150 points de drift (≈ 25-50 💰 par minute de drift)
	PointsParXP = 10, -- 1 XP pour 10 points de drift (les modes, eux, donnent leur XP en entier)
	XPParPiece = 25, -- et 1 pièce pour 25 XP gagnés dans les modes (victoires, défis…)
}

---------------------------------------------------------------------
-- LES PEINTURES PREMIUM (Robux) et LE MAGASIN
-- Crée chaque produit sur le Creator Hub (ton expérience > Monétisation >
-- Produits pour développeurs), puis colle son numéro dans ProduitId.
-- Tant que ProduitId = 0 : dans Studio, l'achat est GRATUIT (pour tester).
---------------------------------------------------------------------
Config.PeinturesPremium = {
	{ Nom = "Chrome miroir", Couleur = Color3.fromRGB(225, 228, 235), Materiau = Enum.Material.Foil, Reflet = 0.6, ProduitId = 0, PrixAffiche = "R$ 49" },
	{ Nom = "Or 24 carats", Couleur = Color3.fromRGB(240, 185, 40), Materiau = Enum.Material.Foil, Reflet = 0.45, ProduitId = 0, PrixAffiche = "R$ 49" },
	{ Nom = "Arc-en-ciel", Couleur = Color3.fromRGB(255, 80, 80), Materiau = Enum.Material.SmoothPlastic, Reflet = 0.2, ProduitId = 0, PrixAffiche = "R$ 99", ArcEnCiel = true },
	{ Nom = "Rouge bonbon", Couleur = Color3.fromRGB(200, 10, 30), Materiau = Enum.Material.SmoothPlastic, Reflet = 0.4, ProduitId = 0, PrixAffiche = "R$ 29" },
	{ Nom = "Cyan néon", Couleur = Color3.fromRGB(40, 230, 255), Materiau = Enum.Material.Neon, Reflet = 0, ProduitId = 0, PrixAffiche = "R$ 39" },
	{ Nom = "Vert toxique", Couleur = Color3.fromRGB(110, 255, 60), Materiau = Enum.Material.Neon, Reflet = 0, ProduitId = 0, PrixAffiche = "R$ 39" },
	-- ✦ Couleurs EXCLUSIVES
	{ Nom = "Licorne pastel", Couleur = Color3.fromRGB(255, 170, 230), Materiau = Enum.Material.SmoothPlastic, Reflet = 0.3, ProduitId = 0, PrixAffiche = "R$ 99", ArcEnCiel = true, Pastel = true, Exclusive = true },
	{ Nom = "Galaxie", Couleur = Color3.fromRGB(95, 40, 200), Materiau = Enum.Material.Glass, Reflet = 0.5, ProduitId = 0, PrixAffiche = "R$ 79", Exclusive = true },
	{ Nom = "Lave", Couleur = Color3.fromRGB(255, 90, 20), Materiau = Enum.Material.Neon, Reflet = 0, ProduitId = 0, PrixAffiche = "R$ 59", Exclusive = true },
	{ Nom = "Glace polaire", Couleur = Color3.fromRGB(170, 225, 255), Materiau = Enum.Material.Ice, Reflet = 0.3, ProduitId = 0, PrixAffiche = "R$ 59", Exclusive = true },
	{ Nom = "Carbone", Couleur = Color3.fromRGB(35, 35, 40), Materiau = Enum.Material.DiamondPlate, Reflet = 0.15, ProduitId = 0, PrixAffiche = "R$ 49", Exclusive = true },
	{ Nom = "Bonbon rose", Couleur = Color3.fromRGB(255, 70, 170), Materiau = Enum.Material.SmoothPlastic, Reflet = 0.45, ProduitId = 0, PrixAffiche = "R$ 39", Exclusive = true },
}

-- 🌈 TRAÎNÉES : un effet qui suit le kart quand il roule (achat en Robux)
local function sequence(...): ColorSequence
	local couleurs = { ... }
	local points = {}
	for k, c in ipairs(couleurs) do
		table.insert(points, ColorSequenceKeypoint.new((k - 1) / math.max(#couleurs - 1, 1), c))
	end
	return ColorSequence.new(points)
end
Config.Trainees = {
	{ Nom = "Aucune", Icone = "∅" },
	{ Nom = "Feu", Icone = "🔥", Couleurs = sequence(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 140, 20), Color3.fromRGB(220, 30, 20)), Particules = "Feu" },
	{ Nom = "Arc-en-ciel", Icone = "🌈", Couleurs = sequence(Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 200, 60), Color3.fromRGB(80, 230, 110), Color3.fromRGB(70, 160, 255), Color3.fromRGB(190, 90, 255)) },
	{ Nom = "Étoiles", Icone = "✨", Couleurs = sequence(Color3.fromRGB(255, 240, 160), Color3.fromRGB(255, 255, 255)), Particules = "Etoiles" },
	{ Nom = "Éclair", Icone = "⚡", Couleurs = sequence(Color3.fromRGB(220, 250, 255), Color3.fromRGB(60, 200, 255), Color3.fromRGB(40, 90, 255)), Particules = "Eclair" },
	{ Nom = "Cœurs", Icone = "💖", Couleurs = sequence(Color3.fromRGB(255, 200, 230), Color3.fromRGB(255, 70, 170)), Particules = "Coeurs" },
	{ Nom = "Galaxie", Icone = "🌌", Couleurs = sequence(Color3.fromRGB(255, 120, 230), Color3.fromRGB(130, 70, 255), Color3.fromRGB(20, 20, 80)), Particules = "Etoiles" },
	{ Nom = "Flocons", Icone = "❄️", Couleurs = sequence(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 230, 255), Color3.fromRGB(120, 190, 255)), Particules = "Flocons" },
	-- 🆓 Traînées GRATUITES : débloquées en montant de niveau (Niveau = niveau nécessaire)
	{ Nom = "Fumée", Icone = "💨", Couleurs = sequence(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 180)), Niveau = 3 },
	{ Nom = "Néon", Icone = "💠", Couleurs = sequence(Color3.fromRGB(60, 240, 255), Color3.fromRGB(255, 60, 220)), Niveau = 8 },
	{ Nom = "Menthe", Icone = "🍃", Couleurs = sequence(Color3.fromRGB(200, 255, 220), Color3.fromRGB(40, 220, 140)), Niveau = 14 },
	{ Nom = "Doré", Icone = "🏆", Couleurs = sequence(Color3.fromRGB(255, 250, 200), Color3.fromRGB(255, 200, 40), Color3.fromRGB(200, 130, 10)), Particules = "Etoiles", Niveau = 22 },
	{ Nom = "Plasma", Icone = "🟣", Couleurs = sequence(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 80, 255), Color3.fromRGB(60, 20, 160)), Particules = "Eclair", Niveau = 35 },
}
-- Une traînée est à toi si : « Aucune », achetée / gagnée à la roue, ou ton niveau la débloque
function Config.TraineeDispo(nom: string?, niveau: number, possedees: { [string]: any }?): boolean
	if nom == nil or nom == "Aucune" then
		return true
	end
	local t = Config.Trainee(nom)
	if not t then
		return false
	end
	if t.Niveau and niveau >= t.Niveau then
		return true
	end
	return type(possedees) == "table" and possedees[nom] == true
end

-- 🎄 NOËL : la boutique de Noël est ouverte du 1er décembre au 6 janvier
-- (les objets achetés restent à toi pour toujours)
local function noelEnCours(): boolean
	local d = os.date("!*t")
	return d.month == 12 or (d.month == 1 and d.day <= 6)
end
Config.Noel = { Actif = noelEnCours() }

-- 🛒 LE MAGASIN (Robux). Catégories : Offres, Traînées, Roue, Pièces.
-- Pour chaque offre : crée un « Produit pour développeurs » et mets son numéro dans ProduitId
-- (tant que c'est 0, l'achat est gratuit dans Studio pour tester).
Config.Boutique = {
	-- ⭐ OFFRES
	{ Id = "KartGalaxie", Icone = "🦄", Couleur = Color3.fromRGB(230, 70, 200), Badge = "EXCLUSIF", Categorie = "Offres", Nom = "🦄 Kart Licorne Galaxie", Description = "Le kart le PLUS RAPIDE (76 km/h) : la police ne te rattrape plus !", Kart = "Galaxie", ProduitId = 0, PrixAffiche = "R$ 399", Promo = true },
	{ Id = "PassVIP", Icone = "👑", Couleur = Color3.fromRGB(255, 185, 0), Badge = "MEILLEURE OFFRE", Categorie = "Offres", Nom = "👑 Pass VIP", Description = "Pièces x2 À VIE + 2 tours de roue gratuits par jour + 👑 VIP", ProduitId = 0, PrixAffiche = "R$ 299", Unique = true },
	{ Id = "PackLegende", AleatoirePayant = true, Icone = "🏆", Couleur = Color3.fromRGB(255, 120, 20), Badge = "LÉGENDAIRE", Categorie = "Offres", Nom = "🏆 Méga pack Légende", Description = "10 000 💰 + Chrome miroir + Lave + traînée de Feu + 5 tours de roue", Pieces = 10000, Premiums = { "Chrome miroir", "Lave" }, Trainee = "Feu", Tours = 5, ProduitId = 0, PrixAffiche = "R$ 799", Unique = true },
	{ Id = "PackDemarrage", AleatoirePayant = true, Icone = "🎁", Couleur = Color3.fromRGB(150, 70, 255), Badge = "PROMO", Categorie = "Offres", Nom = "🎁 Pack de démarrage", Description = "1 000 💰 + la peinture Or 24 carats + 2 tours de roue", Pieces = 1000, Premium = "Or 24 carats", Tours = 2, ProduitId = 0, PrixAffiche = "R$ 45", Unique = true },
	-- 🎄 NOËL (seulement pendant les fêtes)
	{ Id = "PackNoel", Icone = "🎁", Couleur = Color3.fromRGB(200, 25, 40), Badge = "-25%", Categorie = "Noël", Nom = "🎁 Pack Noël", Description = "Le Traîneau de Noël (72 km/h, sème la police) + traînée Flocons + tenue de Noël", Kart = "Traineau", Trainee = "Flocons", Tenue = "Noel", Pack = true, ProduitId = 0, PrixAffiche = "R$ 249", Unique = true },
	{ Id = "KartTraineau", Icone = "🛷", Couleur = Color3.fromRGB(220, 40, 50), Badge = "NOËL", Categorie = "Noël", Nom = "🛷 Traîneau de Noël", Description = "Patins dorés, clochettes et sac de cadeaux : le kart des fêtes !", Kart = "Traineau", ProduitId = 0, PrixAffiche = "R$ 199" },
	{ Id = "TraineeFlocons", Icone = "❄️", Couleur = Color3.fromRGB(90, 170, 255), Categorie = "Noël", Nom = "❄️ Traînée Flocons", Description = "Des flocons de neige derrière ton kart", Trainee = "Flocons", ProduitId = 0, PrixAffiche = "R$ 79", Unique = true },
	{ Id = "TenueNoel", Icone = "🎅", Couleur = Color3.fromRGB(30, 150, 70), Categorie = "Noël", Nom = "🎅 Tenue de Noël", Description = "Bonnet et écharpe de Noël pour ton pilote", Tenue = "Noel", ProduitId = 0, PrixAffiche = "R$ 49", Unique = true },
	-- 🌈 TRAÎNÉES
	{ Id = "TraineeFeu", Icone = "🔥", Couleur = Color3.fromRGB(255, 100, 20), Categorie = "Traînées", Nom = "🔥 Traînée de feu", Description = "Des flammes derrière ton kart", Trainee = "Feu", ProduitId = 0, PrixAffiche = "R$ 79", Unique = true },
	{ Id = "TraineeArcEnCiel", Icone = "🌈", Couleur = Color3.fromRGB(255, 80, 160), Categorie = "Traînées", Nom = "🌈 Traînée arc-en-ciel", Description = "Un arc-en-ciel qui te suit partout", Trainee = "Arc-en-ciel", ProduitId = 0, PrixAffiche = "R$ 99", Unique = true },
	{ Id = "TraineeEtoiles", Icone = "✨", Couleur = Color3.fromRGB(240, 190, 40), Categorie = "Traînées", Nom = "✨ Traînée d'étoiles", Description = "Une pluie d'étoiles dorées", Trainee = "Étoiles", ProduitId = 0, PrixAffiche = "R$ 99", Unique = true },
	{ Id = "TraineeEclair", Icone = "⚡", Couleur = Color3.fromRGB(40, 150, 255), Categorie = "Traînées", Nom = "⚡ Traînée éclair", Description = "Des étincelles électriques bleues", Trainee = "Éclair", ProduitId = 0, PrixAffiche = "R$ 69", Unique = true },
	{ Id = "TraineeCoeurs", Icone = "💖", Couleur = Color3.fromRGB(255, 70, 160), Categorie = "Traînées", Nom = "💖 Traînée de cœurs", Description = "Des cœurs roses partout derrière toi", Trainee = "Cœurs", ProduitId = 0, PrixAffiche = "R$ 59", Unique = true },
	{ Id = "TraineeGalaxie", Icone = "🌌", Couleur = Color3.fromRGB(110, 60, 230), Categorie = "Traînées", Nom = "🌌 Traînée galaxie", Description = "Le cosmos derrière ton kart", Trainee = "Galaxie", ProduitId = 0, PrixAffiche = "R$ 129", Unique = true },
	-- 🎡 ROUE
	{ Id = "Tours3", AleatoirePayant = true, Icone = "🎡", Couleur = Color3.fromRGB(255, 170, 0), Categorie = "Roue", Nom = "🎡 3 tours de roue", Description = "3 tours de la roue des cadeaux", Tours = 3, ProduitId = 0, PrixAffiche = "R$ 49" },
	{ Id = "Tours10", AleatoirePayant = true, Icone = "🎡", Couleur = Color3.fromRGB(255, 120, 0), Badge = "-30%", Categorie = "Roue", Nom = "🎡 10 tours de roue", Description = "10 tours : le meilleur prix !", Tours = 10, ProduitId = 0, PrixAffiche = "R$ 129" },
	-- 💰 PIÈCES
	{ Id = "Pieces1000", Icone = "💰", Couleur = Color3.fromRGB(40, 190, 90), Categorie = "Pièces", Nom = "💰 1 500 pièces", Description = "Le Chariot Turbo tout de suite !", Pieces = 1500, ProduitId = 0, PrixAffiche = "R$ 49" },
	{ Id = "Pieces5000", Icone = "💰", Couleur = Color3.fromRGB(20, 170, 120), Badge = "POPULAIRE", Categorie = "Pièces", Nom = "💰 7 500 pièces", Description = "Le Bolide Sport tout de suite !", Pieces = 7500, ProduitId = 0, PrixAffiche = "R$ 149" },
	{ Id = "Pieces15000", Icone = "💎", Couleur = Color3.fromRGB(0, 170, 210), Badge = "+ DE VALEUR", Categorie = "Pièces", Nom = "💰 30 000 pièces", Description = "Le coffre géant : le Kart Pro Dubaï (74 km/h) tout de suite !", Pieces = 30000, ProduitId = 0, PrixAffiche = "R$ 449" },
}
-- 👑 PASS VIP en GAME PASS (recommandé) : crée un « Pass » sur le Creator Hub (ton expérience >
-- Monétisation > Passes), mets son numéro ici. Un Game Pass apparaît aussi dans l'onglet
-- « Boutique » de la page du jeu (les joueurs peuvent l'acheter avant même d'entrer).
-- Tant que c'est 0, on utilise le ProduitId de l'offre « PassVIP » ci-dessus.
Config.GamePassVIP = 2109398491

-- 💰 1er ACHAT DE PIÈCES : pièces x2 (une seule fois par joueur). Le plus dur, c'est le
-- premier achat : un vrai bonus clair (sans faux compte à rebours) aide à le déclencher.
Config.MultiplicateurPremierAchat = 2

-- ⭐ ABONNÉS ROBLOX PREMIUM : +1 tour de roue gratuit par jour (petit bonus honnête ;
-- Roblox rémunère aussi le temps de jeu des abonnés Premium via les Creator Rewards).
Config.ToursBonusPremium = 1

-- ❤️ Proposer de mettre le jeu en FAVORI (une fois par session, après X minutes de jeu,
-- SANS récompense : récompenser un favori ou un like est interdit par Roblox)
Config.MinutesAvantFavori = 12

Config.CategoriesBoutique = if Config.Noel.Actif then { "Noël", "Offres", "Traînées", "Roue", "Pièces" } else { "Offres", "Traînées", "Roue", "Pièces" }

-- 🖼️ ICÔNES du menu : les images PNG sont dans le dossier « icones » du projet.
-- Importe-les dans Studio (Affichage > Gestionnaire de ressources > Importation groupée),
-- clic droit sur chaque image > « Copier l'ID », et colle le numéro ici.
-- (ou plus rapide : outils/envoyer_icones.py les envoie toutes et remplit les numéros tout seul)
-- Tant que c'est 0, l'emoji s'affiche à la place. Icônes : Free Icon Pack de @gvesster (256 px, contour).
Config.Icones = {
	-- ID des IMAGES sur Roblox (rbxassetid), remplis par outils/envoyer_icones.py.
	-- 0 = pas encore envoyée : l'emoji reste affiché.
	-- (Jamais d'adresse rbxthumb:// de Decal : elle ne s'affichait que pour le créateur du jeu,
	--  les autres joueurs voyaient des carrés gris barrés.)
	Garage = 0, Roue = 0, Magasin = 0, Tuto = 0, Entrainement = 0, EnLigne = 0, Battle = 0,
	Cadeau = 0, Serie = 0, Amis = 0, Notif = 0, Groupe = 0, Pieces = 0, VIP = 0,
	Trophee = 0, MedailleOr = 0, MedailleArgent = 0, MedailleBronze = 0, Etoile = 0,
	Cadenas = 0, Eclair = 0, Attention = 0, Exclamation = 0, Croix = 0, Valide = 0,
	Question = 0, Horloge = 0, Maison = 0, Coeur = 0, Crane = 0, De = 0, Diamant = 0,
	Reapparaitre = 0, Robux = 0, Burger = 0, Pizza = 0, Chat = 0,
	Reglages = 0, Cible = 0, Ameliorer = 0, Musique = 0, Son = 0, Stats = 0, Repere = 0,
	Loupe = 0, Banane = 0, Fusee = 0, Cle = 0, Coffre = 0, Ticket = 0, Billets = 0, Sac = 0,
	Ballon = 0, Bouclier = 0, Info = 0, Passer = 0, Plus = 0, Code = 0,
}
-- L'emoji remplacé par chaque icône
Config.IconeDeLEmoji = {
	["🔧"] = "Garage", ["🎡"] = "Roue", ["🛒"] = "Magasin", ["📖"] = "Tuto",
	["🏁"] = "Entrainement", ["🌐"] = "EnLigne", ["🔥"] = "Battle",
	["🎁"] = "Cadeau", ["📅"] = "Serie", ["👥"] = "Amis", ["🔔"] = "Notif", ["👪"] = "Groupe",
	["💰"] = "Pieces", ["👑"] = "VIP",
	["🏆"] = "Trophee", ["🥇"] = "MedailleOr", ["🥈"] = "MedailleArgent", ["🥉"] = "MedailleBronze",
	["⭐"] = "Etoile", ["★"] = "Etoile", ["🔒"] = "Cadenas", ["⚡"] = "Eclair",
	["⚠️"] = "Attention", ["⚠"] = "Attention", ["❗"] = "Exclamation", ["✕"] = "Croix",
	["✔"] = "Valide", ["✅"] = "Valide", ["❓"] = "Question",
	["⏱️"] = "Horloge", ["⏱"] = "Horloge", ["⏳"] = "Horloge", ["🏠"] = "Maison",
	["❤️"] = "Coeur", ["💖"] = "Coeur", ["💀"] = "Crane", ["🎲"] = "De", ["💎"] = "Diamant",
	["🔄"] = "Reapparaitre", ["R$"] = "Robux", ["🍔"] = "Burger", ["🍕"] = "Pizza", ["🐱"] = "Chat",
	["⚙️"] = "Reglages", ["⚙"] = "Reglages", ["🎯"] = "Cible", ["⬆"] = "Ameliorer", ["⬆️"] = "Ameliorer",
	["🎵"] = "Musique", ["🎶"] = "Musique", ["🔊"] = "Son", ["📊"] = "Stats", ["📍"] = "Repere",
	["🔎"] = "Loupe", ["🔍"] = "Loupe", ["🍌"] = "Banane", ["🚀"] = "Fusee", ["🔑"] = "Cle",
	["🧰"] = "Coffre", ["🎟️"] = "Ticket", ["🎟"] = "Ticket", ["💵"] = "Billets", ["🛍️"] = "Sac",
	["🛍"] = "Sac", ["🎈"] = "Ballon", ["🛡️"] = "Bouclier", ["🛡"] = "Bouclier", ["ℹ️"] = "Info",
	["⏩"] = "Passer", ["➕"] = "Plus", ["🔢"] = "Code",
}
-- true : les icônes s'affichent en image ; false : emojis partout.
Config.IconesActives = true
-- Images que CE joueur n'a pas pu charger (rempli par le script Prechargement) : emoji à la place,
-- jamais de carré gris.
Config.IconesEnEchec = {} :: { [string]: boolean }

-- ICÔNES DESSINÉES DANS LE JEU (comme dans Lavage à domicile) : les pixels sont rangés dans
-- le module IconesDessin et dessinés sur l'écran de chaque joueur. Rien à envoyer sur Roblox,
-- pas de modération : tout le monde voit les mêmes icônes que toi.
-- ⚠️ Il faut activer dans Studio : Paramètres de l'expérience > Sécurité >
--    « Autoriser les API Mesh / Image » (Allow Mesh / Image APIs), puis enregistrer.
local dessins: { [string]: any } = {} -- nom → Content (ou false si impossible)
local dessinRefuse = false
local function dessiner(nom: string): any
	if dessins[nom] ~= nil then
		return dessins[nom] or nil
	end
	dessins[nom] = false
	if dessinRefuse or not game:GetService("RunService"):IsClient() then
		return nil
	end
	local ok, resultat = pcall(function()
		local Dessin = require(script.Parent:WaitForChild("IconesDessin"))
		local source = Dessin.images[nom]
		if not source then
			return nil
		end
		local n = Dessin.taille
		local couleursDe = {}
		for i = 1, #Dessin.lettres do
			local hex = string.sub(source[1], i * 8 - 7, i * 8)
			if #hex == 8 then
				local r, v, b, a = string.match(hex, "(..)(..)(..)(..)")
				couleursDe[string.sub(Dessin.lettres, i, i)] = tonumber(a .. b .. v .. r, 16)
			end
		end
		local pixels, place = buffer.create(n * n * 4), 0
		for lettre, fois in string.gmatch(source[2], "(%D)(%d*)") do
			for _ = 1, tonumber(fois) or 1 do
				buffer.writeu32(pixels, place, couleursDe[lettre])
				place += 4
			end
		end
		local image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(n, n) })
		if not image then
			error("mémoire des images pleine", 0)
		end
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), pixels)
		return Content.fromObject(image)
	end)
	if ok and resultat then
		dessins[nom] = resultat
		return resultat
	end
	if not ok then
		dessinRefuse = true -- (une seule alerte au lieu d'une par icône)
		warn("[Icônes] dessin impossible (active « Autoriser les API Mesh / Image » dans Paramètres de l'expérience > Sécurité) :", resultat)
	end
	return nil
end

-- Renvoie l'image d'une icône (ou nil s'il faut garder l'emoji) :
-- d'abord l'icône dessinée dans le jeu, sinon l'image envoyée sur Roblox (Config.Icones).
-- Pour la poser : Config.PoserIcone(imageLabel, image)
function Config.ImageIcone(emojiOuNom: string): any
	if not Config.IconesActives then
		return nil
	end
	local nom = Config.IconeDeLEmoji[emojiOuNom] or emojiOuNom
	local dessin = dessiner(nom)
	if dessin then
		return dessin
	end
	local id = Config.Icones[nom]
	if type(id) == "number" and id > 0 then
		local adresse = "rbxassetid://" .. id
		if Config.IconesEnEchec[adresse] then
			return nil
		end
		return adresse
	end
	return nil
end

-- Pose une image renvoyée par Config.ImageIcone sur une ImageLabel / ImageButton
function Config.PoserIcone(label: any, image: any)
	if typeof(image) == "string" then
		label.Image = image
	else
		label.ImageContent = image
	end
end

-- ⏱ COURSE CHRONO : 3 tours du mall en passant par les portes lumineuses
Config.Chrono = {
	Tours = 1, -- 1 seul tour : rez-de-chaussée, montée au 1er étage, tour de l'étage, redescente
	DureeMax = 180, -- secondes maximum pour une course
	TourMinimum = 24, -- un tour plus rapide que ça est refusé (anti-triche)
	DistancePorte = 13, -- distance pour valider une porte
	-- Médailles selon ton MEILLEUR tour (secondes) + pièces gagnées
	Medailles = {
		{ Nom = "OR", Icone = "🥇", Temps = 68, Pieces = 100 },
		{ Nom = "ARGENT", Icone = "🥈", Temps = 84, Pieces = 50 },
		{ Nom = "BRONZE", Icone = "🥉", Temps = 104, Pieces = 25 },
	},
	-- Récompenses du classement de la SEMAINE (Drift Battle) : 1er, 2e, 3e… 10e
	RecompensesSemaine = { 2000, 1200, 800, 500, 500, 500, 500, 500, 500, 500 },
	-- Classement CHRONO de la semaine (meilleur tour) : 1er, 2e… 10e
	RecompensesChronoSemaine = { 1500, 900, 600, 300, 300, 300, 300, 300, 300, 300 },
	-- 🏁 COURSE À PLUSIEURS (choix « EN LIGNE » sur la carte CHRONO)
	ToursCourse = 1, -- tours pour une course à plusieurs
	PilotesMax = 6, -- pilotes au maximum sur la grille
	AttenteCourse = 15, -- secondes avant le départ dès qu'on est 2
	AttenteSeul = 35, -- personne ne vient : départ en solo au bout de…
	GainsCourse = { 300, 180, 110, 70, 50, 50 }, -- pièces selon la place (1er, 2e…)
}

-- 🗺️ LES 5 CIRCUITS CHRONO (portes dans l'ordre ; Y = 0 rez-de-chaussée, 25 = 1er étage)
--   Recul : distance de la ligne de départ derrière la 1re porte
--   Store : nom du classement des records (le Grand Tour garde l'ancien : records conservés)
--   Le classement de la SEMAINE se joue sur « le circuit de la semaine » (il change chaque lundi)
do
	local E = 25
	local function m(o: number, a: number, b: number)
		return {
			{ Nom = "OR", Icone = "🥇", Temps = o, Pieces = 100 },
			{ Nom = "ARGENT", Icone = "🥈", Temps = a, Pieces = 50 },
			{ Nom = "BRONZE", Icone = "🥉", Temps = b, Pieces = 25 },
		}
	end
	Config.Chrono.Circuits = {
		{
			Id = "grand", Nom = "Le Grand Tour", Icone = "🏬", Description = "Tout le mall : rez-de-chaussée + 1er étage",
			Store = "Chrono_MeilleurTour_v2", TourMinimum = 24, Medailles = m(68, 84, 104),
			Portes = {
				Vector3.new(60, 0, 137), Vector3.new(160, 0, 137), Vector3.new(173, 0, 40), Vector3.new(173, 0, -60),
				Vector3.new(120, 0, -137), Vector3.new(0, 0, -137), Vector3.new(-120, 0, -137), Vector3.new(-173, 0, -60),
				Vector3.new(-173, 0, 40), Vector3.new(-160, 0, 137), Vector3.new(-50, 0, 137),
				Vector3.new(-14, 0, 116), Vector3.new(-14, E, 2),
				Vector3.new(-30, E, -60), Vector3.new(0, E, -137), Vector3.new(99, E, -80), Vector3.new(70, E, 0),
				Vector3.new(14, E, 6), Vector3.new(14, 0, 118),
			},
		},
		{
			Id = "anneau", Nom = "L'Anneau de vitesse", Icone = "💨", Description = "Le grand ovale du rez-de-chaussée : pied au plancher !",
			Store = "Chrono_Anneau_v1", TourMinimum = 15, Medailles = m(45, 56, 69),
			Portes = {
				Vector3.new(40, 0, 137), Vector3.new(140, 0, 137), Vector3.new(173, 0, 60), Vector3.new(173, 0, -60),
				Vector3.new(120, 0, -137), Vector3.new(0, 0, -137), Vector3.new(-120, 0, -137), Vector3.new(-173, 0, -60),
				Vector3.new(-173, 0, 60), Vector3.new(-120, 0, 137),
			},
		},
		{
			Id = "serpent", Nom = "Le Serpent", Icone = "🐍", Description = "Zigzag entre les îlots : virages serrés, drifts à gogo",
			Store = "Chrono_Serpent_v1", TourMinimum = 17, Medailles = m(54, 66, 82),
			Portes = {
				Vector3.new(60, 0, 137), Vector3.new(99, 0, 137), Vector3.new(99, 0, 70), Vector3.new(99, 0, 0),
				Vector3.new(173, 0, 0), Vector3.new(173, 0, -70), Vector3.new(173, 0, -137), Vector3.new(99, 0, -137),
				Vector3.new(30, 0, -137), Vector3.new(-40, 0, -137), Vector3.new(-99, 0, -137), Vector3.new(-99, 0, -70),
				Vector3.new(-99, 0, 0), Vector3.new(-173, 0, 0), Vector3.new(-173, 0, 70), Vector3.new(-173, 0, 137),
				Vector3.new(-99, 0, 137),
			},
		},
		{
			Id = "coulisses", Nom = "Les Coulisses", Icone = "🤫", Description = "Raccourci secret, rampe, 1er étage et monte-charge",
			Store = "Chrono_Coulisses_v1", TourMinimum = 12, Medailles = m(42, 52, 64), Recul = 40,
			Portes = {
				Vector3.new(-140, 0, 137), Vector3.new(-99, 0, 137), Vector3.new(-99, 0, 73),
				Vector3.new(-62, 0, 73), -- (à travers les 2 boutiques : le raccourci secret)
				Vector3.new(-29, 0, 120), Vector3.new(-14, 0, 116), Vector3.new(-14, E, 2),
				Vector3.new(-30, E, -60), Vector3.new(-30, E, -137), Vector3.new(-120, E, -137),
				Vector3.new(-173, E, -60), Vector3.new(-173, E, 60),
				Vector3.new(-195, E, 137), -- (le monte-charge qui redescend)
			},
		},
		{
			Id = "express", Nom = "Montée express", Icone = "🛗", Description = "Monte-charge, tour de l'étage et grande descente",
			Store = "Chrono_Express_v1", TourMinimum = 14, Medailles = m(44, 55, 68),
			Portes = {
				Vector3.new(40, 0, 137), Vector3.new(120, 0, 137), Vector3.new(180, 0, 80), Vector3.new(185, 0, -60),
				Vector3.new(195, 0, -137), -- (le monte-charge qui monte)
				Vector3.new(150, E, -137), Vector3.new(60, E, -137), Vector3.new(-99, E, -137), Vector3.new(-99, E, -60),
				Vector3.new(-99, E, 0), Vector3.new(-40, E, 0), Vector3.new(14, E, 6), Vector3.new(14, 0, 118),
			},
		},
	}
end
function Config.CircuitChrono(id: any)
	for _, c in ipairs(Config.Chrono.Circuits) do
		if c.Id == id then
			return c
		end
	end
	return nil
end
-- Le circuit de la semaine (classement hebdo) : change chaque semaine, à tour de rôle
function Config.CircuitDeLaSemaine(numeroSemaine: number?)
	local n = numeroSemaine or os.time() // 604800
	local liste = Config.Chrono.Circuits
	return liste[n % #liste + 1]
end

-- 🎁 CADEAUX GRATUITS (ce qui fait revenir les joueurs chaque jour)
Config.Cadeaux = {
	-- Cadeaux de temps de jeu (à chaque partie) : plus on reste, plus c'est gros
	TempsDeJeu = {
		{ Minutes = 5, Pieces = 10 },
		{ Minutes = 15, Pieces = 25 },
		{ Minutes = 30, Pieces = 50 },
		{ Minutes = 60, Tours = 1 },
	},
	-- Série de connexion : 1 cadeau par jour, de plus en plus gros (jour 7 = énorme)
	Serie = {
		{ Pieces = 10 }, { Pieces = 15 }, { Pieces = 20 }, { Pieces = 25 },
		{ Tours = 1 }, { Pieces = 40 }, { Pieces = 150, Tours = 1 }, -- (jour 7 = le seul gros cadeau)
	},
	-- ⚡ JACKPOT DIRECT : on paie pour récupérer TOUT DE SUITE tous les jours restants de la série
	-- (jusqu'au gros cadeau du jour 7). Produit pour développeurs : mets son numéro ici (0 = gratuit dans Studio).
	ProduitJackpot = 0,
	PrixJackpot = "R$ 49",
	BonusAmi = 150, -- 💰 pour toi ET ton ami quand vous jouez ensemble (1 fois par serveur)
	-- 👥 BONUS DES AMIS (comme dans Car Wash) : +10 % de pièces par ami présent dans le serveur,
	-- 4 amis au plus (+40 %). Ça donne envie d'inviter ses amis, donc plus de joueurs.
	BonusAmisPourcent = 10,
	AmisMax = 4,
	GroupeId = 0, -- numéro de ton groupe Roblox (0 = pas de bonus de groupe)
	BonusGroupe = 500, -- 💰 une seule fois pour avoir rejoint le groupe
}
-- 🎟️ CODES CADEAUX (comme dans Car Wash) : à donner dans tes TikToks, ta description, ton groupe…
-- À écrire en MAJUSCULES. Pieces = 💰, Tours = tours de roue 🎡, Fin = dernier jour (facultatif, "AAAA-MM-JJ").
-- Chaque joueur utilise un code une seule fois. Pour en ajouter un : copie une ligne, puis publie le jeu.
Config.Codes = {
	DRIFT = { Pieces = 200 },
	GOLDEN = { Pieces = 300, Tours = 1 },
	DUBAI = { Pieces = 500 },
	NOEL = { Pieces = 1000, Tours = 2, Fin = "2027-01-06" },
}

-- 🆕 NOUVEAUTÉS : fenêtre montrée UNE fois à chaque joueur quand la Version change.
-- À chaque grosse mise à jour : change Version (ex. "v2", "v3"…) et la liste des Lignes.
-- (Les joueurs qui reviennent voient tout de suite qu'il y a du nouveau → ils restent.)
Config.Nouveautes = {
	Version = "v2-relance",
	Titre = "🆕 GROSSE MISE À JOUR !",
	Lignes = {
		"🎟️ CODES CADEAUX : essaie le code DRIFT !",
		"👥 +10 % de pièces par ami dans ton serveur",
		"🏆 Top 3 de la semaine : titre doré au-dessus de la tête",
		"🏅 Nouveaux badges à collectionner",
		"✨ Nouvelles icônes partout dans le jeu",
	},
}

-- 💡 OFFRES AU BON MOMENT (comme dans Car Wash) : chacune n'est montrée qu'une seule fois.
Config.Offres = {
	MinutesAvantPackDepart = 6, -- le pack de démarrage est proposé après 6 min de jeu (s'il n'est pas déjà acheté)
	MinutesEntreManquePieces = 4, -- « il te manque X 💰 » + le pack de pièces conseillé : au plus toutes les 4 min
}

-- 🏅 BADGES ROBLOX (comme dans Car Wash) : crée-les sur create.roblox.com > ton expérience >
-- Engagement > Badges, puis colle leur numéro ici. 0 = badge pas encore créé (rien ne se passe).
-- Les badges s'affichent sur la page du jeu et sur le profil des joueurs : c'est de la pub gratuite.
Config.Badges = {
	Bienvenue = 3044369747592686, -- 1re visite
	PremierDrift = 3106410686458182, -- 1er drift réussi
	Niveau5 = 606228747152636,
	Niveau10 = 3482843761474346,
	Niveau20 = 1658790653760851,
	AvecUnAmi = 3341520786671093, -- jouer dans le même serveur qu'un ami
	Code = 3129647559967033, -- utiliser un code cadeau
}

function Config.TexteCadeau(c): string
	local morceaux = {}
	if c.Pieces then
		table.insert(morceaux, ("%d 💰"):format(c.Pieces))
	end
	if c.Tours then
		table.insert(morceaux, ("%d tour%s 🎡"):format(c.Tours, if c.Tours > 1 then "s" else ""))
	end
	return table.concat(morceaux, " + ")
end

-- 🎡 LA ROUE DU JOUR : 1 tour gratuit par jour (2 avec le Pass VIP) + les tours achetés.
-- Poids = chances en % (total 100, affichées dans le jeu : c'est obligatoire sur Roblox).
-- 82 % de petits gains · 500 💰 = 1 chance sur 50 · traînée + jackpot = 1 chance sur 50 à eux deux.
Config.Roue = {
	{ Nom = "25 💰", Type = "Pieces", Valeur = 25, Poids = 45, Couleur = Color3.fromRGB(60, 130, 230) },
	{ Nom = "75 💰", Type = "Pieces", Valeur = 75, Poids = 25, Couleur = Color3.fromRGB(230, 60, 70) },
	{ Nom = "300 XP", Type = "XP", Valeur = 300, Poids = 12, Couleur = Color3.fromRGB(60, 190, 110) },
	{ Nom = "COULEUR 🎨", Type = "Couleur", Valeur = 200, Poids = 8, Couleur = Color3.fromRGB(240, 150, 30) },
	{ Nom = "200 💰", Type = "Pieces", Valeur = 200, Poids = 6, Couleur = Color3.fromRGB(150, 70, 220) },
	{ Nom = "500 💰", Type = "Pieces", Valeur = 500, Poids = 2, Couleur = Color3.fromRGB(230, 60, 160) },
	{ Nom = "TRAÎNÉE ✨", Type = "Trainee", Valeur = 1500, Poids = 1.5, Couleur = Color3.fromRGB(40, 190, 210) },
	{ Nom = "🦄 JACKPOT", Type = "Kart", Valeur = 3000, Poids = 0.5, Couleur = Color3.fromRGB(255, 200, 40) },
}
-- (Valeur des cadeaux « objet » : pièces données à la place si on l'a déjà)


-- Finition de la peinture (aspect réaliste)
Config.Finitions = {
	{ Nom = "Brillant", Materiau = Enum.Material.SmoothPlastic, Reflet = 0.12, Niveau = 1 },
	{ Nom = "Mat", Materiau = Enum.Material.SmoothPlastic, Reflet = 0, Niveau = 2 },
	{ Nom = "Métallisé", Materiau = Enum.Material.Metal, Reflet = 0.1, Niveau = 4 },
	{ Nom = "Nacré", Materiau = Enum.Material.SmoothPlastic, Reflet = 0.35, Niveau = 8 },
	{ Nom = "Chrome", Materiau = Enum.Material.Foil, Reflet = 0.55, Niveau = 12 },
}

-- Néons sous le kart (ils éclairent le sol, comme dans les vidéos TikTok)
Config.Neons = {
	{ Nom = "Aucun", Couleur = Color3.new(0, 0, 0), Niveau = 1 },
	{ Nom = "Bleu", Couleur = Color3.fromRGB(40, 110, 255), Niveau = 1 },
	{ Nom = "Violet", Couleur = Color3.fromRGB(170, 60, 255), Niveau = 1 },
	{ Nom = "Rose", Couleur = Color3.fromRGB(255, 60, 200), Niveau = 2 },
	{ Nom = "Cyan", Couleur = Color3.fromRGB(40, 230, 255), Niveau = 3 },
	{ Nom = "Vert", Couleur = Color3.fromRGB(60, 255, 110), Niveau = 4 },
	{ Nom = "Rouge", Couleur = Color3.fromRGB(255, 40, 50), Niveau = 5 },
	{ Nom = "Blanc", Couleur = Color3.fromRGB(240, 245, 255), Niveau = 6 },
	{ Nom = "Or", Couleur = Color3.fromRGB(255, 190, 50), Niveau = 9 },
	{ Nom = "Arc-en-ciel", Couleur = Color3.fromRGB(255, 255, 255), Niveau = 12 }, -- change de couleur en continu
}

-- Autocollants sur les flancs du kart
Config.Autocollants = {
	{ Nom = "Aucun", Texte = "", Niveau = 1 },
	{ Nom = "Étoile", Texte = "⭐", Niveau = 1 },
	{ Nom = "Lunettes", Texte = "😎", Niveau = 2 },
	{ Nom = "Chat", Texte = "🐱", Niveau = 3 },
	{ Nom = "Donut", Texte = "🍩", Niveau = 5 },
	{ Nom = "Éclair", Texte = "⚡", Niveau = 7 },
	{ Nom = "Couronne", Texte = "👑", Niveau = 9 },
	{ Nom = "Diamant", Texte = "💎", Niveau = 12 },
}

-- Le kart d'un nouveau joueur
-- 📱 Conduite sur téléphone (au doigt, c'est plus dur qu'au clavier)
Config.Mobile = {
	Vitesse = 0.82, -- vitesse de pointe x0,82
	Acceleration = 0.7, -- accélération x0,7 (départ plus doux)
}

Config.PersoParDefaut = {
	Kart = "Basique",
	Carrosserie = "Noir",
	Finition = "Brillant",
	Jantes = "Blanc",
	Siege = "Bleu",
	Bandes = "Blanc",
	BandesActives = false,
	Autocollant = "Étoile",
	Numero = 7,
	Neon = "Bleu",
	Trainee = "Aucune",
}

-- Petites fonctions pour retrouver un élément par son nom
local function chercher(liste, nom)
	for _, element in ipairs(liste) do
		if element.Nom == nom then
			return element
		end
	end
	return nil
end
function Config.Couleur(nom: string) return chercher(Config.Couleurs, nom) end
function Config.PeinturePremium(nom: string) return chercher(Config.PeinturesPremium, nom) end
function Config.Finition(nom: string) return chercher(Config.Finitions, nom) end
function Config.Autocollant(nom: string) return chercher(Config.Autocollants, nom) end
function Config.Neon(nom: string) return chercher(Config.Neons, nom) end
function Config.Trainee(nom: string) return chercher(Config.Trainees, nom) end
function Config.OffreBoutique(id: string)
	for _, offre in ipairs(Config.Boutique) do
		if offre.Id == id then
			return offre
		end
	end
	return nil
end
function Config.OffreTrainee(nom: string) -- l'offre du magasin qui vend cette traînée seule
	for _, offre in ipairs(Config.Boutique) do
		if offre.Categorie == "Traînées" and offre.Trainee == nom then
			return offre
		end
	end
	return nil
end

---------------------------------------------------------------------
-- PROGRESSION : les drifts donnent de l'XP → le niveau du joueur monte
-- → débloque karts, couleurs, finitions, autocollants
---------------------------------------------------------------------
Config.NiveauMax = 30
function Config.XPPourNiveauSuivant(niveau: number): number
	-- niv.1→2 : 1000 XP, 2→3 : 1640, 5→6 : 4040… niveau 3 ≈ 10 min, niveau 6 ≈ 45 min,
	-- niveau 10 ≈ 2 h, niveau 30 ≈ 25 h de jeu
	local n = niveau - 1
	return 1000 + 600 * n + 40 * n * n
end
function Config.NiveauDepuisXP(xp: number): (number, number, number)
	local niveau = 1
	local reste = xp
	while niveau < Config.NiveauMax and reste >= Config.XPPourNiveauSuivant(niveau) do
		reste -= Config.XPPourNiveauSuivant(niveau)
		niveau += 1
	end
	return niveau, reste, Config.XPPourNiveauSuivant(niveau)
end

---------------------------------------------------------------------
-- LA SÉCURITÉ DU MALL (les gardes qui veulent t'arrêter)
-- Les gardes ne s'occupent que des karts : à pied, tu es un client normal.
-- Dehors (parking, garage), tu es en sécurité.
---------------------------------------------------------------------
Config.Securite = {
	Policiers = 3, -- nombre de policiers au rez-de-chaussée (ils patrouillent à pied)
	PoliciersEtage = 2, -- nombre de policiers au 1er étage
	VitessePatrouille = 10, -- à pied, en patrouille
	TempsMonteeKart = 1.4, -- quand il te voit, il saute dans son kart de police (secondes)
	VitessePoursuite = 40, -- en kart de police (le kart Basique monte à 50 : ça se joue à peu !)
	Rattrapage = 8, -- vitesse en plus quand le policier est loin derrière (il ne lâche rien)
	Sprint = 5, -- petit coup d'accélération dans les derniers mètres pour te toucher
	DistanceVue = 90, -- jusqu'où un policier voit
	AngleVue = 60, -- largeur du regard (degrés de chaque côté)
	DistanceOuie = 20, -- trop près = il t'entend même de dos
	Radio = 3, -- secondes pendant lesquelles il sait encore où tu es après t'avoir perdu de vue
	DistanceRenfort = 160, -- les collègues à cette distance viennent en renfort
	DistanceArrestation = 6.5, -- il doit vraiment toucher ton kart (un kart fait 6 de long), au même niveau, sans rien entre vous
	TempsPourSemer = 6, -- secondes sans être vu pour le semer
	DureeGlissade = 2.5, -- un policier sur le sol mouillé glisse et tombe
	BonusSemer = 150, -- XP gagnée quand tu sèmes la police
	BonusGlissade = 100, -- XP gagnée quand un policier qui te poursuit glisse
}

---------------------------------------------------------------------
-- LE MODE EN LIGNE « POLICE CONTRE FUGITIFS »
-- Dès qu'il y a assez de joueurs : tirage au sort des équipes (moitié police,
-- moitié fugitifs), puis une manche. La police doit attraper tous les fugitifs
-- avant la fin du temps ; sinon, les fugitifs gagnent.
---------------------------------------------------------------------
Config.Partie = {
	JoueursMin = 2, -- joueurs nécessaires pour lancer une manche
	Intermission = 12, -- secondes sur la page d'attente avant le tirage au sort
	DureeManche = 300, -- durée d'une manche (5 minutes)
	AvanceFugitifs = 12, -- secondes d'avance des fugitifs (la police reste bloquée après le vert)
	DistanceArrestation = 8, -- distance entre les centres des deux karts (un kart fait 6 de long) : ils se touchent = arrestation
	XPVictoire = 300, -- XP pour chaque joueur de l'équipe gagnante
	XPParticipation = 50, -- XP pour tous les participants
	XPArrestation = 100, -- XP pour le policier qui arrête un fugitif
	XPRoiDuDrift = 150, -- bonus pour le joueur qui a fait le plus de points de drift dans la manche
	-- ❤️ VIES : chaque joueur (police ET fugitifs) a 3 vies. Quand on en perd une, on choisit :
	--   • RÉAPPARAÎTRE (gratuit)   • ⚡ VENGEANCE (payant) : celui qui t'a eu perd une vie
	Vies = 3,
	DelaiChoix = 12, -- secondes pour choisir (sinon on réapparaît tout seul)
	ProtectionReapparition = 8, -- secondes où l'on ne peut pas être arrêté après être revenu
	ProduitVengeance = 0, -- numéro du Produit pour développeurs « Vengeance » (0 = gratuit dans Studio)
	PrixVengeance = "R$ 25",
	-- DRIFT BATTLE (défi solo, se lance tout de suite depuis le menu) : pas de police,
	-- 1 minute pour faire le plus de points de drift. XP = 50 + score / 20.
	DureeBattle = 60, -- 1 minute (mets 30 pour des parties encore plus courtes)
	-- BOTS DE TEST : s'il manque des joueurs, des bots complètent la partie
	-- (pratique pour tester seul). Mets 0 pour les désactiver.
	BotsTest = 1, -- (seulement dans Studio : dans le jeu publié, jamais de bots en ligne)
	VitesseBotPolice = 40, -- vitesse d'un bot policier (ton kart Basique monte à 50)
	VitesseBotFugitif = 36, -- vitesse d'un bot fugitif
}

---------------------------------------------------------------------
-- LES TAPIS ROULANTS (les rampes entre les 2 étages)
---------------------------------------------------------------------
Config.Tapis = {
	Vitesse = 32, -- vitesse minimum à laquelle le tapis t'emporte (montée ou descente)
}

---------------------------------------------------------------------
-- LES GENS DANS LE MALL (vendeurs à la caisse, clients dans les boutiques)
---------------------------------------------------------------------
Config.PNJ = {
	Max = 140, -- nombre maximum de personnes (220 avant : baissé pour que le jeu soit plus fluide, surtout sur téléphone)
	ChanceClient = 0.75, -- chance qu'il y ait un client dans une boutique
}

---------------------------------------------------------------------
-- LE SOL MOUILLÉ
---------------------------------------------------------------------
-- La glisse en fonction de la vitesse : à fond, les pneus accrochent moins
Config.Glisse = {
	PerteAdherenceAFond = 0.45, -- à vitesse max, l'adhérence est multipliée par (1 - 0.45)
	CoupDeVolant = 0.8, -- l'arrière décroche quand on déclenche le drift en tournant (plus bas = entrée plus douce)
	-- DRIFT ARCADE (régulier) : au début du drift, le sens est verrouillé et le kart prend
	-- un angle de glisse cible. Le volant l'élargit (braquer) ou le resserre (contre-braquer).
	AngleDrift = 32, -- angle de glisse de base (degrés) — plus grand = ça glisse plus
	AngleVolant = 16, -- en plus (ou en moins) selon le volant
	AngleMouille = 10, -- en plus sur le sol mouillé
	RapiditeDrift = 4, -- vitesse à laquelle le kart prend son angle (plus grand = plus sec)
	EntreeDrift = 0.5, -- secondes pour passer de 40 % à 100 % de l'angle au début du drift (entrée progressive)
}

Config.Mouille = {
	Adherence = 0.3, -- adhérence x0.3 = encore 3x plus glissant
	Acceleration = 0.5, -- on accélère 2x moins bien sur l'eau
	BonusPoints = 1.5, -- un drift sur l'eau rapporte x1,5
}

---------------------------------------------------------------------
-- LE SCORE DE DRIFT
---------------------------------------------------------------------
Config.Score = {
	VitesseMin = 10, -- en dessous, pas de points
	AngleMin = 12, -- angle de glisse minimum (degrés)
	Tolerance = 0.35, -- secondes sans glisser avant d'encaisser le drift
	ComboParSeconde = 0.6, -- le multiplicateur monte de 0.6 par seconde
	ComboMax = 5,
	PointsParStud = 0.5,
	Bonus360 = 150, -- bonus par 360° (x combo)
	SeuilChoc = 22, -- perte de vitesse brutale = choc = drift perdu
	Minimum = 20,
	Etoiles = { 150, 500, 1200 }, -- points pour 1, 2, 3 étoiles
	DureeBoost = 1.5,
	-- Un beau drift = un BOOST, selon les étoiles (durée en secondes, puissance x le Boost du kart)
	BoostEtoiles = {
		[1] = { Duree = 0.8, Force = 0.6 },
		[2] = { Duree = 1.4, Force = 1 },
		[3] = { Duree = 2.2, Force = 1.4 },
	},
	-- BOOST PROGRESSIF : chaque drift réussi donne un boost, de plus en plus gros selon
	-- la puissance du drift. Puissance = points du drift / points des 3 étoiles
	-- (1 = drift 3 étoiles ; un drift énorme peut aller jusqu'à PuissanceMax).
	BoostProgressif = {
		-- (réglé plus doux : avant, le boost envoyait dans les murs)
		PuissanceMax = 1.5,
		DureeMin = 0.5, DureeParPuissance = 1.2, -- durée (s) = 0,5 + 1,2 x puissance
		ForceMin = 0.3, ForceParPuissance = 0.45, -- force = 0,3 + 0,45 x puissance (x le Boost du kart)
		PousseeMin = 2, PousseeParPuissance = 4, -- petite poussée au déclenchement (donnée en douceur, sur ~0,3 s)
		AccelerationBoost = 1.6, -- pendant le boost, le kart accélère 1,6x plus fort
	},
	BoostEvasion = 1.5, -- si la police te poursuit, le boost est multiplié par 1,5
	MaxParDrift = 8000, -- sécurité anti-triche côté serveur
}

---------------------------------------------------------------------
-- SONS (optionnel) : colle un identifiant de la Boîte à outils > Audio
-- ex. "rbxassetid://1234567". Vide = pas de son.
---------------------------------------------------------------------
-- 🔊 SONS : tous SOUS LICENCE ROBLOX (publiés par Roblox / ProSoundEffects / APM sur le
-- Creator Store : gratuits et autorisés dans les jeux publics). "" = pas de son.
-- 🔒 PARTIES PRIVÉES : un serveur rien que pour toi et tes amis (code à 6 chiffres)
Config.PartiePrivee = {
	MaxJoueurs = 8, -- (4 contre 4 au maximum : serveurs de 8)
	DureeCodeHeures = 12, -- le code reste valable 12 h
}

Config.Sons = {
	-- (tous sous licence Roblox / Pro Sound Effects : utilisables librement dans le jeu)
	Moteur = "rbxassetid://9112908932", -- moteur ÉLECTRIQUE : sifflement qui monte avec la vitesse (Pro Sound Effects)
	Roulement = "rbxassetid://9112887000", -- Tires Constant On Bridge 1 : le bruit des pneus qui roulent
	Drift = "rbxassetid://9120398885", -- Vehicle Skids Long Corner Skids 1 : crissement de pneus en virage
	Boost = "rbxassetid://12222095", -- Rocket whoosh 01 (Roblox) : coupé net quand le boost s'arrête
	Eclaboussure = "rbxassetid://9125703162", -- Mud Puddle Splash (ProSoundEffects)
	-- Régime du moteur (vitesse de lecture) : au ralenti → à fond
	RegimeRalenti = 0.6, -- (électrique : grave et discret à l'arrêt…)
	RegimeMax = 1.55, -- (… sifflement aigu à pleine vitesse)
	-- 🚓 Police
	Sirene = "rbxassetid://9112871822", -- Siren Composite 1 : la sirène qui te suit pendant la poursuite
	SireneCoup = "rbxassetid://9119164345", -- Siren Variety 5 : coup de sirène quand on se fait attraper
	Menottes = "rbxassetid://9114764435", -- Handcuff Movement 19 : clic des menottes
	Radio = "rbxassetid://9125773804", -- Police Radio Call : la radio de la police
	Barreaux = "rbxassetid://9114885622", -- Jail Cell Door 13 : la porte de la cellule
	Tampon = "rbxassetid://9114026047", -- Date Stamp : le tampon « ATTRAPÉ ! » sur la fiche
}
-- 🔉 Groupes de sons (côté joueur) : « Musique » et « Effets ». Leur volume se règle
-- dans la page ⚙️ RÉGLAGES (attributs VolumeMusique / VolumeEffets du joueur).
function Config.GroupeSon(nom: string): SoundGroup
	local SoundService = game:GetService("SoundService")
	local g = SoundService:FindFirstChild("Groupe" .. nom)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = "Groupe" .. nom
		g.Volume = 1
		g.Parent = SoundService
	end
	return g :: SoundGroup
end
-- ⚙️ RÉGLAGES DU JOUEUR (page RÉGLAGES du menu) : valeurs par défaut + vérification
-- (le serveur n'accepte que ces clés, avec des valeurs dans ces limites)
Config.ReglagesParDefaut = {
	VolumeMusique = 1, -- 0 à 1
	VolumeEffets = 1, -- 0 à 1 (sons du kart + ambiance du mall)
	SensibiliteVolant = 1, -- 0.5 à 1.5
	CameraDefaut = "derriere", -- "derriere" ou "gopro"
	Graphismes = "auto", -- "auto", "beau" ou "fluide"
	GazAuto = true, -- accélération automatique (téléphone)
	-- 📱 CONDUITE SUR TÉLÉPHONE / TABLETTE
	ModeTactile = "joystick", -- "joystick", "fleches" (boutons ◀ ▶), "volant" (volant à l'écran), "inclinaison" (pencher le téléphone)
	DriftTactile = "maintenir", -- "maintenir" (garder le doigt sur DRIFT), "appui" (1 appui = ON, 1 appui = OFF), "auto" (drift en braquant fort)
	InverserInclinaison = false, -- (si le kart tourne à l'envers en penchant le téléphone)
	CommandesInversees = false, -- pédales / DRIFT à gauche, direction à droite
	TailleBoutons = 1, -- 0.8 (petits) à 1.25 (grands)
	-- 🤖 ASSISTANCE DE CONDUITE : "aucune", "auto" (légère sur téléphone seulement), "legere", "forte"
	AssistanceConduite = "auto",
	AstuceReglagesVue = false, -- (la flèche « ⚙️ RÉGLAGES » après le 1er tuto : montrée une seule fois)
}
function Config.NettoyerReglages(r: any): { [string]: any }?
	if type(r) ~= "table" then
		return nil
	end
	local propre = {}
	local function nombre(cle: string, mini: number, maxi: number)
		if type(r[cle]) == "number" and r[cle] == r[cle] then
			propre[cle] = math.clamp(math.floor(r[cle] * 100 + 0.5) / 100, mini, maxi)
		end
	end
	nombre("VolumeMusique", 0, 1)
	nombre("VolumeEffets", 0, 1)
	nombre("SensibiliteVolant", 0.5, 1.5)
	if r.CameraDefaut == "derriere" or r.CameraDefaut == "gopro" then
		propre.CameraDefaut = r.CameraDefaut
	end
	if r.Graphismes == "auto" or r.Graphismes == "beau" or r.Graphismes == "fluide" then
		propre.Graphismes = r.Graphismes
	end
	if type(r.GazAuto) == "boolean" then
		propre.GazAuto = r.GazAuto
	end
	if r.ModeTactile == "joystick" or r.ModeTactile == "fleches" or r.ModeTactile == "volant" or r.ModeTactile == "inclinaison" then
		propre.ModeTactile = r.ModeTactile
	end
	if r.DriftTactile == "maintenir" or r.DriftTactile == "appui" or r.DriftTactile == "auto" then
		propre.DriftTactile = r.DriftTactile
	end
	if type(r.InverserInclinaison) == "boolean" then
		propre.InverserInclinaison = r.InverserInclinaison
	end
	if type(r.CommandesInversees) == "boolean" then
		propre.CommandesInversees = r.CommandesInversees
	end
	nombre("TailleBoutons", 0.8, 1.25)
	if r.AssistanceConduite == "aucune" or r.AssistanceConduite == "auto" or r.AssistanceConduite == "legere" or r.AssistanceConduite == "forte" then
		propre.AssistanceConduite = r.AssistanceConduite
	end
	if type(r.AstuceReglagesVue) == "boolean" then
		propre.AstuceReglagesVue = r.AstuceReglagesVue
	end
	return propre
end
-- 🏬 AMBIANCE DU MALL (entendue partout dans le mall, plus fort près de la fontaine)
Config.Ambiance = {
	Foule = "rbxassetid://9112821242", -- Las Vegas Shopping Mall 1 (ProSoundEffects) : foule, pas, brouhaha
	Fontaine = "rbxassetid://9120557629", -- Water Fountain 1 (ProSoundEffects)
	Annonce = "rbxassetid://1840084286", -- Musical Doorbell (APM) : le « ding-dong » des annonces
	MinutesEntreAnnonces = 3,
}

-- 🎵 MUSIQUE DE FOND : morceaux SOUS LICENCE ROBLOX (catalogue APM, gratuits et autorisés
-- dans les jeux publics). Ils s'enchaînent en boucle. Pour en changer : Creator Store >
-- Audio > Musique, prends un morceau publié par « APMOfficial » et colle son numéro ici.
Config.Musique = {
	Morceaux = {
		1847785418, -- « I Like To Disco B » (disco-house)
		1839705126, -- « Hype » (électro-pop)
		1845397575, -- « Speed Freak » (techno)
	},
	VolumeMenu = 0.35,
	VolumeConduite = 0, -- (coupée au volant : on entend le moteur, les pneus et le boost ; elle revient dans le menu)
}

---------------------------------------------------------------------
-- JOUR / NUIT
---------------------------------------------------------------------
Config.NuitParDefaut = false -- le jeu démarre de jour (touche N pour passer en nuit)

---------------------------------------------------------------------
-- CAMÉRA (elle suit le kart toute seule)
---------------------------------------------------------------------
Config.Camera = {
	VueParDefaut = "derriere", -- "derriere" (3e personne, derrière le kart) ou "gopro" (caméra sur la poitrine)
	ChampGoPro = 100, -- grand angle de la GoPro (degrés)
	Distance = 9.5, -- distance derrière le kart (plus petit = plus proche)
	Hauteur = 6.5, -- hauteur au-dessus du kart (plus grand = on voit mieux par-dessus)
	Souplesse = 4, -- plus c'est haut, plus la caméra suit vite (bas = plus "cinéma")
	SuiviGlisse = 0.5, -- 0 = regarde où pointe le kart, 1 = regarde où il glisse (on voit bien l'angle du drift)
	-- SENSATIONS : la caméra vit avec le kart
	ReculAcceleration = 0.03, -- la caméra recule quand on accélère fort (et avance au freinage)
	RoulisDrift = 0.005, -- la caméra penche dans les drifts
	TremblementVitesse = 0.05, -- petit tremblement à pleine vitesse
	TremblementBoost = 0.3, -- tremblement pendant le boost
	ChampBoost = 16, -- le champ de vision « s'ouvre » au boost (effet de vitesse)
}

function Config.AppliquerAmbiance(nuit: boolean)
	-- Rendu « poussé » : à utiliser avec Lighting.Technology = Future (réglé dans
	-- le fichier .rbxlx). Ombres douces, reflets sur le carrelage, brume de Dubaï.
	-- L'intérieur du mall reste bien éclairé jour et nuit (comme un vrai centre).
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.15 -- (ombres plus nettes)
	Lighting.EnvironmentDiffuseScale = 1
	-- (0,4 et pas 1 : les matériaux lisses reflètent le CIEL de la carte, pas l'intérieur du mall
	-- → on voyait des « nuages » au plafond du rez-de-chaussée)
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GeographicLatitude = 25 -- Dubaï
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Parent = Lighting
	local ciel = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	ciel.SunAngularSize = 14
	ciel.MoonAngularSize = 9
	ciel.StarCount = 3500
	ciel.Parent = Lighting
	if nuit then
		Lighting.ClockTime = 21.5
		Lighting.Brightness = 1.2
		Lighting.ExposureCompensation = 0.1
		Lighting.Ambient = Color3.fromRGB(70, 72, 90)
		Lighting.OutdoorAmbient = Color3.fromRGB(60, 62, 92)
		Lighting.ColorShift_Top = Color3.fromRGB(120, 140, 255)
		Lighting.ColorShift_Bottom = Color3.fromRGB(40, 30, 80)
		-- Brume TRÈS légère : dans un mall (intérieur), une brume forte voile tout ce qui est
		-- à plus de quelques dizaines de mètres → l'image paraissait floue au loin
		atmo.Density = 0.07
		atmo.Offset = 0.1
		atmo.Color = Color3.fromRGB(70, 80, 130)
		atmo.Decay = Color3.fromRGB(40, 30, 90)
		atmo.Glare = 0
		atmo.Haze = 0 -- (pas de voile : net jusqu'au bout des allées)
	else
		Lighting.ClockTime = 15.2 -- soleil un peu bas : ombres longues, lumière dorée
		Lighting.Brightness = 3
		Lighting.ExposureCompensation = -0.1
		Lighting.Ambient = Color3.fromRGB(105, 100, 95)
		Lighting.OutdoorAmbient = Color3.fromRGB(135, 128, 118)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 225, 170)
		Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
		atmo.Density = 0.06
		atmo.Offset = 0.25
		atmo.Color = Color3.fromRGB(235, 205, 160) -- brume de sable
		atmo.Decay = Color3.fromRGB(150, 110, 75)
		atmo.Glare = 0
		atmo.Haze = 0 -- (pas de voile : net jusqu'au bout des allées)
	end
	-- Effets d'image (créés une seule fois, réglés selon jour / nuit)
	local function effet(classe: string, nom: string): any
		local e = Lighting:FindFirstChild(nom)
		if not e then
			e = Instance.new(classe)
			e.Name = nom
			e.Parent = Lighting
		end
		return e
	end
	local bloom = effet("BloomEffect", "HaloMallDrift")
	bloom.Intensity = if nuit then 0.45 else 0.2 -- (halo discret : il adoucissait toute l'image)
	bloom.Size = 12 -- (halo serré : les néons brillent sans « baver » sur l'image)
	bloom.Threshold = if nuit then 0.95 else 1.2 -- les néons et enseignes « brillent »
	local rayons = effet("SunRaysEffect", "RayonsMallDrift")
	rayons.Intensity = if nuit then 0 else 0.07
	rayons.Spread = 0.75
	local cc = effet("ColorCorrectionEffect", "CouleursMallDrift")
	cc.Saturation = if nuit then 0.2 else 0.15
	cc.Contrast = 0.16 -- (un peu plus de contraste : les détails ressortent)
	cc.Brightness = if nuit then 0.02 else 0
	cc.TintColor = if nuit then Color3.fromRGB(235, 238, 255) else Color3.fromRGB(255, 248, 238)
	local flou = effet("DepthOfFieldEffect", "ProfondeurMallDrift")
	-- Pas de profondeur de champ : elle floutait tout le décor (surtout sur téléphone).
	-- Les jeux de course les plus joués gardent une image 100 % nette.
	flou.Enabled = false
	flou.FarIntensity = 0
	flou.NearIntensity = 0
	Lighting:SetAttribute("Nuit", nuit)
end

---------------------------------------------------------------------
-- PRODUITS ROBUX BRANCHÉS TOUT SEULS
-- Crée chaque produit sur create.roblox.com avec le NOM de PRODUITS_A_CREER.md
-- (emojis, accents et majuscules ne comptent pas) : le serveur lit la liste des
-- produits du jeu au démarrage et remplit les ProduitId restés à 0.
---------------------------------------------------------------------
local ACCENTS = {
	["à"] = "a", ["â"] = "a", ["ä"] = "a", ["á"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e",
	["î"] = "i", ["ï"] = "i", ["í"] = "i", ["ô"] = "o", ["ö"] = "o", ["ó"] = "o", ["ù"] = "u", ["û"] = "u",
	["ü"] = "u", ["ú"] = "u", ["ç"] = "c", ["ñ"] = "n", ["œ"] = "oe", ["æ"] = "ae",
	["À"] = "a", ["Â"] = "a", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Î"] = "i", ["Ô"] = "o", ["Û"] = "u", ["Ç"] = "c",
}
function Config.NomProduitNormal(nom: string): string
	local s = string.lower(nom)
	for accent, lettre in pairs(ACCENTS) do
		s = string.gsub(s, accent, lettre)
	end
	s = string.gsub(s, "[^%w]", "") -- (plus d'emojis, d'espaces ni de ponctuation)
	return string.lower(s)
end
function Config.BrancherProduits(ids: { [string]: number })
	local function trouver(...: string): number?
		for _, nom in ipairs({ ... }) do
			local id = ids[Config.NomProduitNormal(nom)]
			if id then
				return id
			end
		end
		return nil
	end
	for _, offre in ipairs(Config.Boutique or {}) do
		if (offre.ProduitId or 0) == 0 then
			offre.ProduitId = trouver(offre.Nom, offre.Id) or 0
		end
	end
	for _, pp in ipairs(Config.PeinturesPremium or {}) do
		if (pp.ProduitId or 0) == 0 then
			pp.ProduitId = trouver(pp.Nom, "Peinture " .. pp.Nom) or 0
		end
	end
	for _, k in pairs(Config.Karts) do
		if k.Exclusif and (k.ProduitId or 0) == 0 then
			k.ProduitId = trouver("Kart " .. k.Nom, k.Nom) or 0
		end
	end
	if Config.Cadeaux and (Config.Cadeaux.ProduitJackpot or 0) == 0 then
		Config.Cadeaux.ProduitJackpot = trouver("Jackpot de la série", "Jackpot") or 0
	end
	if Config.Partie and (Config.Partie.ProduitVengeance or 0) == 0 then
		Config.Partie.ProduitVengeance = trouver("Vengeance") or 0
	end
end
if game:GetService("RunService"):IsClient() then
	-- (côté joueur : le serveur publie la liste dans un attribut de ReplicatedStorage)
	local RS = game:GetService("ReplicatedStorage")
	local function lire()
		local json = RS:GetAttribute("ProduitsRoblox")
		if type(json) == "string" then
			local ok, ids = pcall(function()
				return game:GetService("HttpService"):JSONDecode(json)
			end)
			if ok and type(ids) == "table" then
				Config.BrancherProduits(ids)
			end
		end
	end
	RS:GetAttributeChangedSignal("ProduitsRoblox"):Connect(lire)
	task.defer(lire)
	-- RÈGLE ROBLOX : dans certains pays, les objets ALÉATOIRES payants (tours de roue
	-- achetés en Robux) sont interdits. On le demande à Roblox pour ce joueur ;
	-- les offres marquées AleatoirePayant sont alors retirées du magasin.
	task.spawn(function()
		local joueur = game:GetService("Players").LocalPlayer
		local PolicyService = game:GetService("PolicyService")
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(joueur)
		end)
		local interdit = if ok then (type(info) == "table" and info.ArePaidRandomItemsRestricted == true) else not game:GetService("RunService"):IsStudio()
		if interdit then
			joueur:SetAttribute("AleatoirePayantInterdit", true)
		end
	end)
end

return Config
