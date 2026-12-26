--[[ RÉGLAGES DU JEU : tu peux changer les nombres et les textes ici ]]
local C = {}

-- LANGUE : nil = automatique, celle du compte Roblox de chaque joueur (à laisser pour publier).
-- Pour en tester une dans Studio : "fr", "en", "es", "pt", "de" ou "it".
C.LANGUE = nil
C.VERSION = 31 -- écrit en bas du menu Album > Options : on sait tout de suite si le téléphone a la dernière version

C.NOMBRE_TERRAINS = 8 -- à la publication, mets aussi 8 joueurs maximum par serveur

-- LES ÉTAPES DU LAVAGE (portee = distance maximum de l'outil)
C.Etapes = {
	{ cle = "mousse", titre = "MOUSSE", consigne = "Recouvre tout de mousse  •  change de mousse au camion", portee = 24 },
	{ cle = "gant", titre = "GANT", consigne = "Frotte pour décoller la saleté", portee = 13 },
	{ cle = "brosse", titre = "JANTES", consigne = "Brosse les 4 jantes", portee = 12 },
	{ cle = "jet", titre = "RINÇAGE", consigne = "Chasse la mousse au jet  •  change de buse au camion", portee = 26 },
	{ cle = "serviette", titre = "SÉCHAGE", consigne = "Essuie les gouttes pour faire briller", portee = 13 },
	-- L'intérieur (seulement si le client le demande). kit = l'article de la boutique qui améliore ces 3 outils
	{ cle = "aspirateur", kit = "interieur", titre = "ASPIRATEUR", consigne = "Aspire toutes les miettes", portee = 12 },
	{ cle = "shampoing", kit = "interieur", titre = "SIÈGES", consigne = "Frotte les taches des sièges", portee = 12 },
	{ cle = "chiffon", kit = "interieur", titre = "POUSSIÈRE", consigne = "Essuie le tableau de bord, les portes et les vitres", portee = 12 },
	-- La finition des formules haut de gamme
	{ cle = "lustrage", titre = "LUSTRAGE", consigne = "Applique le produit : la peinture devient un miroir", portee = 13 },
}
C.EXTERIEUR = 5        -- les 5 premières étapes se font dehors, les suivantes assis dans la voiture
function C.Dedans(etape)
	return etape > C.EXTERIEUR and etape <= C.EXTERIEUR + 3
end

-- LES MISSIONS : ce que demande le client, tiré au hasard. Des rapides, des moyennes, des longues, pour ne jamais se lasser.
-- etapes = numéros des étapes ci-dessus. depart = état de la voiture au début (0 sale, 2 déjà savonnée, 3 mouillée, 4 propre dehors).
-- paye / xp = part du prix normal. chance = plus le nombre est grand, plus la mission revient souvent.
C.Missions = {
	{ cle = "jantes", nom = "Jantes seulement", duree = 1, etapes = { 3 }, depart = 4, paye = 0.3, xp = 0.35, chance = 3, phrase = "Juste les jantes, le reste est propre." },
	{ cle = "pluie", nom = "Séchage après la pluie", duree = 1, etapes = { 5 }, depart = 3, paye = 0.35, xp = 0.4, chance = 2, phrase = "Il vient de pleuvoir : séchez-la avant que ça marque !" },
	{ cle = "savon", nom = "Rinçage et séchage", duree = 1, etapes = { 4, 5 }, depart = 2, paye = 0.5, xp = 0.55, chance = 2, phrase = "J'ai commencé à la savonner... vous pouvez finir ?" },
	{ cle = "miettes", nom = "Coup d'aspirateur", duree = 1, etapes = { 6 }, depart = 4, paye = 0.35, xp = 0.4, chance = 2, phrase = "Un coup d'aspirateur, et c'est tout." },
	{ cle = "taches", nom = "Taches sur les sièges", duree = 1, etapes = { 7 }, depart = 4, paye = 0.4, xp = 0.45, chance = 2, phrase = "Mes sièges sont tachés, au secours !" },
	{ cle = "express", nom = "Lavage express", duree = 2, etapes = { 1, 2, 4 }, depart = 0, paye = 0.7, xp = 0.75, chance = 3, phrase = "Un lavage express : mousse, gant, rinçage." },
	{ cle = "interieur", nom = "Intérieur seulement", duree = 2, etapes = { 6, 7, 8 }, depart = 4, paye = 0.85, xp = 0.85, chance = 3, phrase = "Occupez-vous seulement de l'intérieur." },
	{ cle = "exterieur", nom = "Extérieur complet", duree = 2, etapes = { 1, 2, 3, 4, 5 }, depart = 0, paye = 1, xp = 1, chance = 3, phrase = "Je veux tout l'extérieur, comme neuf." },
	{ cle = "complet", nom = "Extérieur + intérieur", duree = 3, etapes = { 1, 2, 3, 4, 5, 6, 7, 8 }, depart = 0, paye = 1.6, xp = 1.5, chance = 3, phrase = "Je veux tout : dehors et dedans." },
}
C.COUPS = 3.2 -- coups de brosse par seconde sur les jantes
C.Durees = { { nom = "RAPIDE", couleur = { 52, 199, 110 } }, { nom = "MOYEN", couleur = { 64, 205, 255 } }, { nom = "LONG", couleur = { 255, 160, 60 } } }
C.MISSION_COMPLETE = 9 -- numéro de la mission faite avec les formules haut de gamme (plus le lustrage)
C.PASSER_DES = 0.6     -- on peut passer à l'étape suivante à partir de 60 %
C.FINIR_SEUL = 0.97    -- à 97 %, les derniers petits bouts se font tout seuls

-- BOUTIQUE DU CAMION : tout se paie avec les pièces gagnées
C.Boutique = {
	{ cle = "garage", titre = "Mon garage", effet = "+10 % d'argent et 1 employé par niveau", niveaux = { "Vieux garage", "Garage rénové", "Garage moderne", "Garage néon", "Garage de luxe", "Garage de fou" } },
	{ cle = "maison", titre = "Ma maison", effet = "+10 % d'XP par niveau", niveaux = { "Cabanon de plage", "Petite maison", "Jolie maison", "Maison moderne", "Villa avec piscine", "Palace de rêve" } },
	{ cle = "camion", titre = "Camion", effet = "+20 % d'argent par niveau", niveaux = { "Camion d'occasion", "Bandes de couleur + LED", "Store et galerie", "Jantes chromées + girophare", "Édition Or" } },
	{ cle = "mousse", titre = "Canon à mousse", effet = "Jet de mousse plus large", niveaux = { "Mousse blanche", "Mousse rose", "Mousse bleue", "Mousse verte", "Mousse dorée" } },
	{ cle = "gant", titre = "Gant de lavage", effet = "Frotte une plus grande zone", niveaux = { "Vieille éponge", "Gant simple", "Gant microfibre", "Gant pro", "Double gant pro" } },
	{ cle = "brosse", titre = "Brosse à jantes", effet = "Jantes propres plus vite", niveaux = { "Petite brosse", "Brosse dure", "Brosse pro", "Brosse électrique", "Brosse turbo" } },
	{ cle = "jet", titre = "Haute pression", effet = "Jet plus large", niveaux = { "Petit nettoyeur", "90 bars", "130 bars", "180 bars", "250 bars pro" } },
	{ cle = "serviette", titre = "Séchage", effet = "Essuie une plus grande zone", niveaux = { "Vieux chiffon", "Microfibre", "Grande microfibre", "Microfibre pro", "Microfibre XXL" } },
	{ cle = "interieur", titre = "Kit intérieur", effet = "Aspire et frotte plus large", niveaux = { "Vieil aspirateur", "Aspirateur compact", "Aspirateur puissant", "Aspirateur pro", "Station pro complète" } },
	{ cle = "cire", titre = "Cire", effet = "Pourboires et brillance", niveaux = { "Aucune cire", "Cire simple", "Cire brillante", "Cire céramique", "Cire diamant" } },
}
-- PRIX : pour passer au niveau 2, 3, 4, 5 (et 6 pour le garage et la maison). Le jeu doit durer des heures : monte ou baisse ces nombres.
C.Prix = {
	mousse = { 180, 2000, 25000, 200000 },
	gant = { 150, 1700, 21000, 170000 },
	brosse = { 130, 1500, 18000, 150000 },
	jet = { 260, 3000, 36000, 240000 },
	serviette = { 140, 1600, 20000, 160000 },
	interieur = { 200, 2400, 28000, 210000 },
	cire = { 400, 4800, 40000, 250000 },
	camion = { 1500, 18000, 180000, 1400000 },
	garage = { 800, 12000, 150000, 1000000, 5000000 },
	maison = { 2500, 30000, 250000, 1400000, 8000000 },
}
-- EMPLOYÉS : prix du 1er, du 2e... (une place par niveau de garage). part = ce que chacun rapporte par minute (x la paye du quartier).
-- minutes = au bout de ce temps sans la vider, la caisse est pleine.
C.EMPLOYES = { prix = { 200, 2500, 25000, 200000, 900000, 3500000 }, part = 0.2, minutes = 15 }
C.BONUS_MAISON = 0.1
C.BONUS_CAMION = 0.2
C.BONUS_GARAGE = 0.1
C.Rayon = { 1.5, 1.9, 2.4, 3.1, 4 }             -- taille de la zone nettoyée
C.ForceBrosse = { 1, 1.5, 2.2, 3.2, 5 }
C.Pourboire = { 0, 0.15, 0.3, 0.5, 0.8 }        -- avec une note de 5 étoiles
C.CouleurMousse = { { 245, 248, 255 }, { 255, 130, 200 }, { 110, 195, 255 }, { 140, 235, 150 }, { 255, 210, 90 } }
-- À CHOISIR EN CLIQUANT DANS LE CAMION ---------------------------------
-- Buses du nettoyeur (comme les vraies) : large = taille du jet, force = puissance, jet = niveau de haute pression nécessaire
C.Buses = {
	{ nom = "Buse rouge 15°", effet = "jet fin et très puissant", couleur = { 214, 40, 36 }, large = 0.6, force = 2.5, jet = 1 },
	{ nom = "Buse jaune 25°", effet = "jet puissant", couleur = { 246, 200, 40 }, large = 0.85, force = 1.5, jet = 1 },
	{ nom = "Buse verte 40°", effet = "jet équilibré", couleur = { 40, 170, 84 }, large = 1.1, force = 1, jet = 1 },
	{ nom = "Buse blanche 65°", effet = "jet très large, plus doux", couleur = { 244, 246, 250 }, large = 1.6, force = 0.55, jet = 1 },
	{ nom = "Buse turbo", effet = "large ET puissante", couleur = { 60, 66, 78 }, large = 1.5, force = 1.8, jet = 3 },
}
C.BUSE_DEPART = 3
-- Peintures du camion : 2 de plus à chaque niveau du camion
C.Peintures = {
	{ nom = "Peinture d'origine" }, { nom = "Rouge vif", couleur = { 190, 28, 32 } },
	{ nom = "Bleu nuit", couleur = { 22, 40, 84 } }, { nom = "Vert sapin", couleur = { 24, 78, 56 } },
	{ nom = "Rose bonbon", couleur = { 240, 120, 180 } }, { nom = "Orange", couleur = { 240, 112, 26 } },
	{ nom = "Turquoise", couleur = { 28, 170, 176 } }, { nom = "Violet", couleur = { 104, 52, 176 } },
	{ nom = "Gris mat", couleur = { 92, 96, 104 } }, { nom = "Or", couleur = { 214, 166, 60 } },
}
function C.PeinturesOuvertes(niveauCamion)
	return niveauCamion * 2
end

C.CouleurCamion = { { 236, 238, 240 }, { 244, 247, 250 }, { 40, 105, 200 }, { 28, 30, 36 }, { 24, 22, 24 } }
C.CouleurBande = { { 120, 130, 140 }, { 30, 150, 235 }, { 255, 255, 255 }, { 0, 200, 255 }, { 240, 185, 60 } }

function C.PrixDe(cle, niveau)
	return C.Prix[cle][niveau]
end

-- Ce que change chaque niveau : texte affiché dans la boutique, et force de 0 à 1 pour la jauge
function C.Effet(cle, niveau)
	if cle == "maison" then
		return string.format("+%d %% d'XP", C.BONUS_MAISON * (niveau - 1) * 100), niveau / 6
	elseif cle == "garage" then
		return string.format("+%d %% d'argent", C.BONUS_GARAGE * (niveau - 1) * 100), niveau / 6
	elseif cle == "camion" then
		return string.format("+%d %% d'argent", C.BONUS_CAMION * (niveau - 1) * 100), niveau / 5
	elseif cle == "cire" then
		return string.format("Pourboire +%d %%", C.Pourboire[niveau] * 100), niveau / 5
	elseif cle == "brosse" then
		return string.format("Vitesse × %.1f", C.ForceBrosse[niveau]), niveau / 5
	end
	return string.format("Zone de %d cm", C.Rayon[niveau] * 28 + 0.5), niveau / 5
end

-- NIVEAU DU JOUEUR : plus la note est bonne, plus on gagne d'expérience (XP)
function C.XpPour(niveau) -- XP nécessaire pour finir ce niveau
	return math.floor(60 * niveau ^ 1.55 / 10 + 0.5) * 10
end
function C.Article(cle)
	for _, article in C.Boutique do
		if article.cle == cle then return article end
	end
	return nil
end
C.PRIME_NIVEAU = 25 -- pièces offertes à chaque niveau (× le niveau)

-- NOTE DU CLIENT
C.SeuilsEtoiles = { 0, 0.55, 0.75, 0.88, 0.97 } -- propreté nécessaire pour 1, 2, 3, 4, 5 étoiles
C.PartPayee = { 0.2, 0.4, 0.7, 0.9, 1 }         -- part du prix payée selon les étoiles
C.PartXp = { 0.1, 0.3, 0.6, 0.8, 1 }            -- part de l'XP gagnée selon les étoiles
C.Reactions = {
	"Euh... elle est encore sale !",
	"Bof, il reste beaucoup de traces.",
	"C'est correct, merci.",
	"Très beau travail, merci !",
	"Magnifique ! On dirait une voiture neuve !",
}
C.Salete = { { nom = "Un peu sale", bonus = 1 }, { nom = "Sale", bonus = 1.2 }, { nom = "Très sale", bonus = 1.5 } }
C.Prenoms = { "M. Martin", "Mme Petit", "Karim", "Léa", "M. Dubois", "Mme Garcia", "Hugo", "Inès", "M. Moreau", "Mme Rossi", "Tom", "Sofia" }

-- LA VIE DU VILLAGE, autour de chaque joueur. Si le jeu rame, baisse ces nombres (sur téléphone, il y en a déjà moins).
C.VIE = { passants = 14, voitures = 4 }

-- LE CARACTÈRE DES CLIENTS. nb = nombre de demandes, bonus = part de la paye gagnée par demande respectée.
-- aime = demandes possibles (la première est toujours choisie si « fixe » est vrai)
C.Caracteres = {
	{ nom = "Cool", couleur = { 92, 200, 130 }, nb = 1, bonus = 0.12, aime = { "jantes", "capot", "toit", "bas" },
		salut = "Salut ! Prends ton temps, je ne suis pas difficile.",
		content = "Nickel, merci ! T'es au top.", decu = "Bon... c'est pas grave, ça roule quand même.",
		remarques = { "Tranquille, y a pas le feu.", "Ça sent bon ta mousse !", "Pas mal du tout !" } },
	{ nom = "Maniaque", couleur = { 226, 74, 74 }, nb = 3, bonus = 0.16, aime = { "soin", "toit", "bas", "arriere", "capot", "jantes" }, fixe = true,
		salut = "Bonjour. Je vous préviens : je vérifie TOUT, dans les moindres recoins.",
		content = "J'ai cherché une trace partout... et je n'ai rien trouvé. Bravo.", decu = "Je le savais. Ce n'est pas ce que j'avais demandé.",
		remarques = { "Vous avez oublié un coin, là.", "Je vous regarde...", "Attention aux finitions !" } },
	{ nom = "Pressé", couleur = { 244, 150, 40 }, nb = 2, bonus = 0.18, aime = { "vite", "jantes", "capot", "arriere" }, fixe = true,
		salut = "Ah, enfin ! J'ai un rendez-vous, il faut faire vite !",
		content = "Déjà fini ? Incroyable, je serai à l'heure !", decu = "Bon, je suis en retard maintenant...",
		remarques = { "C'est bientôt fini ?", "Tic, tac, tic, tac...", "Je dois partir, moi !" } },
	{ nom = "Influenceur", couleur = { 232, 92, 190 }, nb = 2, bonus = 0.16, aime = { "mousse", "jantes", "capot", "toit" }, fixe = true,
		salut = "Coucou ! Je filme tout pour mes abonnés, alors il faut que ce soit BEAU.",
		content = "Oh là là, cette vidéo va exploser !", decu = "Je vais devoir couper cette partie au montage...",
		remarques = { "Continue, c'est trop satisfaisant !", "Attends, je zoome !", "Mes abonnés adorent !" } },
	{ nom = "Collectionneur", couleur = { 226, 176, 60 }, nb = 2, bonus = 0.2, aime = { "buse", "soin", "bas", "toit", "arriere" }, fixe = true,
		salut = "Bonjour. Cette voiture, c'est toute ma vie. Traitez-la avec respect.",
		content = "Elle est comme au premier jour. J'en ai la larme à l'œil.", decu = "Ma pauvre voiture... je suis déçu.",
		remarques = { "Doucement, elle est précieuse.", "Vous savez ce que vous faites ?", "Quelle beauté..." } },
	{ nom = "Bavard", couleur = { 92, 160, 240 }, nb = 2, bonus = 0.14, aime = { "arriere", "bas", "capot", "toit", "jantes" },
		salut = "Ah, vous voilà ! Figurez-vous qu'un pigeon a visé ma voiture ce matin...",
		content = "Superbe ! Je vais en parler à tous mes voisins !", decu = "Mon cousin aurait fait mieux, et pourtant, mon cousin...",
		remarques = { "Et là, je lui ai dit...", "Vous ai-je parlé de mon chat ?", "Mon voisin va être jaloux !" } },
}
-- LES DEMANDES. phrase = ce que dit le client, court = liste à cocher, conseil = réponse à « Un conseil ? »
C.Demandes = {
	jantes = { phrase = "Je veux des jantes impeccables.", court = "Jantes parfaites", conseil = "Brosse les 4 jantes jusqu'au bout, sans passer l'étape." },
	toit = { phrase = "Le toit est plein de feuilles et de pollen.", court = "Toit impeccable", conseil = "Sors l'échelle, et frotte plus longtemps les taches sombres du toit." },
	capot = { phrase = "Il y a plein de moucherons collés sur le capot.", court = "Capot impeccable", conseil = "Frotte plus longtemps les taches sombres du capot." },
	arriere = { phrase = "L'arrière est vraiment dégoûtant.", court = "Arrière impeccable", conseil = "Fais le tour : les taches sombres du coffre sont tenaces." },
	bas = { phrase = "Soignez les bas de caisse, ils sont pleins de boue.", court = "Bas de caisse propres", conseil = "Baisse-toi du regard : la boue sèche est tout en bas." },
	soin = { phrase = "Ne sautez aucune étape, je le verrai.", court = "Aucune étape sautée", conseil = "Ne passe pas à l'étape suivante avant la fin." },
	tapis = { phrase = "Mes enfants ont mangé des chips partout...", court = "Plus une miette", conseil = "Aspire devant, puis passe à l'arrière. Regarde bien les tapis." },
	sieges = { phrase = "Quelqu'un a renversé son café sur les sièges.", court = "Sièges sans tache", conseil = "Frotte chaque tache jusqu'à ce que la mousse disparaisse." },
	poussiere = { phrase = "Le tableau de bord est plein de poussière.", court = "Zéro poussière", conseil = "N'oublie ni les portes ni les vitres, devant comme derrière." },
	vite = { phrase = "Il faut avoir fini à temps !", court = "Finir à temps", conseil = "Commence par les grandes surfaces. Le chrono tourne déjà !" },
	mousse = { phrase = "Je veux cette mousse : %s !", court = "%s", conseil = "Prends la bonne mousse à l'arrière de ton camion avant de commencer." },
	buse = { phrase = "Pour le rinçage, prenez la %s.", court = "Rincer : %s", conseil = "Change de buse à l'arrière de ton camion avant de rincer." },
}
C.TEMPS_PRESSE = { fixe = 90, parPoint = 0.3 } -- secondes laissées par un client pressé (+ selon la taille de la voiture)
C.DEFI = 0.3          -- défi : +30 % si tout est respecté, rien à perdre sinon
C.SERIE = { bonus = 0.03, max = 10 } -- chaque 5 étoiles d'affilée ajoute 3 % (30 % au maximum)
C.VIP = { chance = 0.12, paye = 2 }  -- clients VIP : rares, payés double
C.CADEAU = { parJour = 0.6, joursMax = 7 } -- cadeau du jour, plus gros si on revient chaque jour

-- PACKS DE PIÈCES EN ROBUX : id = numéro du produit sur create.roblox.com (c'est là-bas qu'on change le prix).
-- Avec un id à 0, le pack est caché.
C.Packs = {
	{ id = 3750700885, pieces = 5000, nom = "Petite caisse" },
	{ id = 3750701149, pieces = 40000, nom = "Grosse caisse" },
	{ id = 3750701467, pieces = 250000, nom = "Coffre-fort" },
	{ id = 3751399897, pieces = 1500000, nom = "Camion blindé" },
	{ id = 3751400099, pieces = 10000000, nom = "Banque" },
}

-- LES DEUX OFFRES. PASS = un « Pass » (create.roblox.com → Monétisation → Passes), acheté une fois, gardé à vie.
-- DEPART = un produit pour développeurs, proposé une seule fois à chaque joueur. Avec un id à 0, l'offre est cachée.
C.PASS = { id = 2132017965 }
C.DEPART = { id = 3750723645, pieces = 10000, prestige = 3 }

-- AMIS : bonus d'argent par ami présent sur le serveur (0.1 = +10 %), compté pour 4 amis au maximum
C.AMIS = { bonus = 0.1, max = 4 }

-- MISSIONS DU JOUR : 3 tirées au hasard chaque jour. n = objectif, prix = récompense (× la paye du quartier).
C.MissionsJour = {
	{ cle = "voitures", n = 3, prix = 1.5 }, { cle = "etoiles", n = 2, prix = 1.5 }, { cle = "parler", n = 3, prix = 1 },
	{ cle = "demandes", n = 4, prix = 1.5 }, { cle = "lieux", n = 3, prix = 1.5 }, { cle = "argent", n = 5, prix = 1.5 },
}
-- LE BADGE au-dessus de la tête, vu par les autres joueurs : titre et couleur à partir de ce niveau
C.Titres = {
	{ niveau = 1, nom = "Rookie", couleur = { 200, 210, 225 } }, { niveau = 3, nom = "Washer", couleur = { 64, 205, 255 } }, { niveau = 6, nom = "Pro", couleur = { 52, 199, 110 } },
	{ niveau = 10, nom = "Expert", couleur = { 180, 124, 255 } }, { niveau = 15, nom = "LEGEND", couleur = { 255, 202, 66 } },
}
-- CADEAUX DE PRÉSENCE : plus on reste, plus ils sont gros. minutes = attente, paye = x le prix d'un lavage. Remis à zéro chaque jour.
C.Presence = {
	{ minutes = 4, paye = 1 }, { minutes = 6, paye = 1.5 }, { minutes = 8, paye = 2 }, { minutes = 10, paye = 3 }, { minutes = 12, paye = 5 },
}
-- L'ALBUM : chaque modèle lavé y entre. Les voitures rares sont tirées au hasard, et payées plus cher.
-- chance = pour chaque client proposé, paye = x le prix normal, fin = dernier jour (facultatif, pour un événement).
C.Rares = {
	{ cle = "or", nom = "Or", chance = 0.035, paye = 3, couleur = { 236, 178, 44 }, eclat = 7 },
	{ cle = "chrome", nom = "Chrome", chance = 0.02, paye = 4, couleur = { 206, 214, 224 }, eclat = 14 },
	{ cle = "arc", nom = "Arc-en-ciel", chance = 0.008, paye = 8, couleur = { 255, 84, 170 }, eclat = 5 },
	{ cle = "fete", nom = "Nouvel An", chance = 0.06, paye = 3, couleur = { 40, 46, 170 }, eclat = 8, fin = "2027-01-06" },
}
C.RARE = {}
for i, r in C.Rares do C.RARE[r.cle] = r; r.rang = i end
C.RARE_OFFERTE = 3 -- la 4e voiture proposée à un nouveau joueur est en or, pour qu'il découvre les voitures rares
C.ALBUM = { modele = 1, rare = 2, complet = 25 } -- récompenses (x la paye du quartier) : nouveau modèle, nouvelle rare, tous les modèles

-- LE STYLE DU CAMION : autocollants, mousses spéciales et néons. prix = $ du jeu. vip = dans le « Pack Style VIP » (Robux).
-- STYLE = produit pour développeurs. Avec un id à 0, le pack est caché dans le jeu publié.
C.STYLE = { id = 3750747892 }
C.Styles = {
	{ cle = "gouttes", genre = "autocollant", nom = "Gouttes", motif = "💧", prix = 1500 },
	{ cle = "etoiles", genre = "autocollant", nom = "Étoiles", motif = "⭐", prix = 6000 },
	{ cle = "flammes", genre = "autocollant", nom = "Flammes", motif = "🔥", prix = 25000 },
	{ cle = "eclairs", genre = "autocollant", nom = "Éclairs", motif = "⚡", prix = 90000 },
	{ cle = "couronnes", genre = "autocollant", nom = "Couronnes", motif = "👑", vip = true },
	{ cle = "violette", genre = "mousse", nom = "Mousse violette", teinte = 6, prix = 3000 },
	{ cle = "cerise", genre = "mousse", nom = "Mousse cerise", teinte = 7, prix = 12000 },
	{ cle = "lave", genre = "mousse", nom = "Mousse orange", teinte = 8, prix = 45000 },
	{ cle = "arc", genre = "mousse", nom = "Mousse arc-en-ciel", teinte = 9, vip = true },
	{ cle = "neonbleu", genre = "neon", nom = "Néons bleus", couleur = { 40, 170, 255 }, prix = 5000 },
	{ cle = "neonrose", genre = "neon", nom = "Néons roses", couleur = { 255, 70, 190 }, prix = 18000 },
	{ cle = "neonvert", genre = "neon", nom = "Néons verts", couleur = { 70, 255, 120 }, prix = 60000 },
	{ cle = "neonarc", genre = "neon", nom = "Néons arc-en-ciel", vip = true },
}
C.STYLE_PAR_CLE = {}
for _, x in C.Styles do C.STYLE_PAR_CLE[x.cle] = x end
for _, t in { { 168, 96, 255 }, { 255, 60, 90 }, { 255, 140, 40 }, { 255, 120, 220 } } do table.insert(C.CouleurMousse, t) end
C.TEINTE_ARC = 9 -- la mousse qui change de couleur le long de la voiture

-- BADGES ROBLOX (create.roblox.com → ton jeu → Badges : 5 gratuits par jour). Avec un id à 0, le badge n'est pas donné.
C.BADGES = { premiere = 207479343644950, dix = 4464043280991469, cent = 2393311029420809, rare = 656338564161208, album = 2675444735002992 }

-- COUP DE MAIN : aller chez un autre joueur et l'aider. part = ce qui avance d'un coup, paye = part du prix pour celui qui aide.
C.AIDE = { part = 0.12, paye = 0.06, attente = 8, max = 5 }

C.COFFRE_DU_JOUR = 4 -- en plus, quand les 3 missions sont faites

-- LES FORMULES DE NETTOYAGE. Le client demande un lavage extérieur, ou extérieur + intérieur (gratuit pour le joueur).
-- Le joueur peut proposer mieux : tout est nettoyé, puis la peinture est lustrée, et le client paye plus cher.
-- Chaque voiture faite en haut de gamme utilise 1 coffret de produits. Les coffrets s'achètent en Robux.
-- id = numéro du produit sur create.roblox.com (c'est là-bas qu'on change le prix).
-- Avec un id à 0, la formule est cachée dans le jeu publié. Dans Studio, la touche G donne 3 coffrets.
C.Formules = {
	{ nom = "Normale", paye = 1 },
	{ nom = "Prestige", cle = "prestige", paye = 2, eclat = 3, id = 3750701689, lot = 10, couleur = { 206, 170, 92 } },
	{ nom = "Diamant", cle = "diamant", paye = 3, eclat = 6, id = 3750701909, lot = 10, couleur = { 120, 206, 250 } },
}

-- ICÔNES : le jeu les dessine tout seul (Icones.luau). Si elles n'apparaissent pas dans le jeu PUBLIÉ,
-- importe l'image du pack sur create.roblox.com et colle son numéro ici. Exemple : C.ImagesIcones.argent = 123456789
C.ImagesIcones = {}

-- SONS : vrais bruitages de la bibliothèque gratuite de Roblox (auteur ProSoundEffects).
-- Plusieurs numéros entre accolades = le jeu en prend un au hasard, pour ne jamais répéter le même bruit.
C.Sons = {
	brosse = { 9113597474, 9113597552, 9113597626, 9113597625 },  -- vrais coups de brosse à poils durs, mouillée (jantes)
	shampoing = { 9125408271, 9125408260, 9125408272 },           -- brosse douce sur un siège
	aspirateur = { 9113945492, 9113945582, 9113946444 },          -- le suceur qui frotte
	seau = 9126208482, gouttes = 9120548576,                      -- le gant plongé dans le seau ; l'eau qui dégouline
	bulle = 9112872244, ding = 9126076030, etape = 9119447936, argent = 9113728049, bravo = 9114682955,
	passage = 9126229255, portiere = 9113204855, echelle = 9125673182, demarrage = 9125346573,
}
-- Sons continus : volume, vitesse, partie du son qui tourne en boucle (en secondes).
-- aigu = on retire du souffle (en décibels), pour un bruit plus rond et moins fatigant.
C.Boucles = {
	jet = { id = 9113726050, volume = 0.42, vitesse = 1, debut = 8, fin = 18, aigu = -4 },             -- lance haute pression d'une station de lavage
	carrosserie = { id = 9120591781, volume = 0.3, vitesse = 1, debut = 1, fin = 9.5, aigu = -3 },    -- l'eau qui frappe la tôle
	mousse = { id = 9119063369, volume = 0.6, vitesse = 1, debut = 2, fin = 29 },                     -- mousse qui sort et gonfle
	petille = { id = 9125410096, volume = 0.3, vitesse = 1, debut = 1, fin = 12 },                    -- bulles de savon
	gant = { id = 9119054810, volume = 0.65, vitesse = 1, debut = 3, fin = 30 },                      -- shampoing qu'on malaxe
	tissu = { id = 9113837269, volume = 0.6, vitesse = 1, debut = 1, fin = 16 },                      -- tissu qui glisse
	aspirateur = { id = 9120361375, volume = 0.3, vitesse = 1, debut = 8, fin = 60, aigu = -4 },
	aspire = { id = 9126149838, volume = 0.5, vitesse = 1, debut = 1, fin = 18 },                     -- les miettes dans le tuyau
	oiseaux = { id = 9112835068, volume = 0.16 }, rue = { id = 9112833822, volume = 0.2 },            -- quartier calme
	mer = { id = 9119677305, volume = 0.22 }, mouettes = { id = 9112870623, volume = 0.05 },
}
-- LA BANDE-SON DE L'HISTOIRE DU DÉBUT : volume dans chaque scène (1 à 5). Musique sous licence Roblox (APM Music), bruitages ProSoundEffects.
C.SonsHistoire = {
	musique = { id = 1839765827, scenes = { 0.32, 0.26, 0.24, 0.36, 0.34 } },                 -- « Sunny Pop », Kosinus
	cabriolet = { id = 9112734197, scenes = { 0.4, 0, 0, 0, 0 }, debut = 12, fin = 34 },      -- un cabriolet qui roule
	camion = { id = 9112886237, scenes = { 0, 0, 0, 0, 0.35 }, debut = 2, fin = 25 },
	oiseaux = { id = 9112835068, scenes = { 0, 0, 0.2, 0.2, 0 } },
	jet = { id = 9113726050, scenes = { 0, 0, 0.4, 0, 0 }, debut = 8, fin = 18 },             -- seulement pendant que l'eau coule
	mousse = { id = 9119063369, scenes = { 0, 0, 0.5, 0, 0 }, debut = 2, fin = 29 },
}
C.SonFontaine, C.SonPigeons, C.SonVoiture = 9120557577, 9113444620, 9112886237

-- LES QUARTIERS : du moins riche au plus riche (niveau = niveau du joueur nécessaire)
-- style = carrosserie dessinée dans outils/carrosseries.py
-- Les lieux où habitent les clients : un décor différent à chaque trajet. z = où il se trouve dans le monde (jamais deux au même endroit)
-- luxe : plus il est haut, plus la voiture à laver est belle. des / jusqua = premiers et derniers quartiers (1 à 6) où l'on y va
C.Lieux = {
	{ cle = "village", luxe = 2, nom = "Village", z = 0, trottoirs = { 41, 75.2 }, voies = { 49, 57.4 } },
	{ cle = "dubai", luxe = 5, des = 3, nom = "Dubaï", z = 23000, trottoirs = { 41, 75.2 }, voies = { 49, 61 }, heure = 17.1, teinte = { 255, 238, 212 }, brume = { 240, 218, 184 }, densite = 0.13 },
	{ cle = "campagne", luxe = 1, jusqua = 3, nom = "Campagne", z = -11000, trottoirs = { 41, 75.2 }, voies = { 50, 62 }, heure = 10.4, teinte = { 255, 252, 238 }, brume = { 206, 224, 236 }, densite = 0.12 },
	{ cle = "ville", luxe = 3, nom = "Grande ville", z = -22000, trottoirs = { 41, 75.2 }, voies = { 49, 61 }, heure = 14, teinte = { 248, 248, 252 }, brume = { 196, 208, 222 }, densite = 0.15 },
	{ cle = "montagne", luxe = 4, nom = "Montagne", z = -33000, trottoirs = { 41, 75.2 }, voies = { 50, 62 }, heure = 11.2, teinte = { 240, 246, 255 }, brume = { 214, 228, 246 }, densite = 0.14, neige = true },
}
C.LIEU = {}
for i, l in C.Lieux do C.LIEU[l.cle] = i end

C.Quartiers = {
	{ nom = "Petite rue", niveau = 1, paye = 45, xp = 40, sol = { 128, 124, 118 }, matiereSol = "Concrete", arbre = "arbre",
		maison = { l = 34, h = 11, mur = { 214, 196, 168 }, matMur = "Brick", toit = { 158, 88, 64 }, matToit = "ClayRoofTiles", garages = 1, volets = { 92, 116, 92 } },
		voitures = {
			{ nom = "Pico 1.0", style = "citadine", couleur = { 178, 44, 36 } },
			{ nom = "Zesta", style = "citadine", couleur = { 150, 176, 60 } },
			{ nom = "Utilo", style = "fourgonnette", couleur = { 226, 226, 220 } },
		} },
	{ nom = "Lotissement", niveau = 3, paye = 95, xp = 70, sol = { 92, 92, 96 }, matiereSol = "Asphalt", arbre = "arbre",
		maison = { l = 40, h = 12, mur = { 240, 232, 214 }, matMur = "Plaster", toit = { 176, 92, 66 }, matToit = "ClayRoofTiles", garages = 1, volets = { 60, 96, 140 } },
		voitures = {
			{ nom = "Compacta", style = "compacte", couleur = { 128, 140, 156 } },
			{ nom = "Familia Break", style = "break", couleur = { 36, 76, 142 } },
		} },
	{ nom = "Beau quartier", niveau = 6, paye = 210, xp = 120, sol = { 168, 158, 144 }, matiereSol = "Concrete", arbre = "haie",
		maison = { l = 46, h = 19, mur = { 246, 242, 232 }, matMur = "Plaster", toit = { 74, 78, 88 }, matToit = "RoofShingles", garages = 2, volets = { 52, 56, 64 } },
		voitures = {
			{ nom = "Berlina S", style = "berline", couleur = { 24, 32, 56 } },
			{ nom = "Titan 4x4", style = "suv", couleur = { 38, 62, 48 } },
		} },
	{ nom = "Quartier chic", niveau = 10, paye = 460, xp = 200, sol = { 150, 152, 158 }, matiereSol = "Concrete", arbre = "haie",
		maison = { l = 50, h = 20, mur = { 244, 244, 242 }, matMur = "Plaster", toit = { 48, 50, 56 }, matToit = "Concrete", plat = true, garages = 2, accent = "WoodPlanks" },
		voitures = {
			{ nom = "Vento GT", style = "sport", couleur = { 196, 20, 28 } },
			{ nom = "Imperator SUV", style = "suv", couleur = { 22, 22, 26 } },
		} },
	{ nom = "Villas", niveau = 14, paye = 1050, xp = 320, sol = { 190, 188, 184 }, matiereSol = "Concrete", arbre = "palmier",
		maison = { l = 54, h = 21, mur = { 252, 252, 250 }, matMur = "Plaster", toit = { 36, 38, 44 }, matToit = "Concrete", plat = true, garages = 2, balcon = true, piscine = true, accent = "Slate" },
		voitures = {
			{ nom = "Furia V10", style = "supercar", couleur = { 255, 122, 16 } },
			{ nom = "Tempesta", style = "supercar", couleur = { 24, 170, 160 } },
		} },
	{ nom = "Manoir", niveau = 19, paye = 2500, xp = 500, sol = { 226, 218, 200 }, matiereSol = "Concrete", arbre = "palmier",
		maison = { l = 62, h = 24, mur = { 248, 238, 218 }, matMur = "Limestone", toit = { 44, 56, 76 }, matToit = "RoofShingles", garages = 3, colonnes = true, fontaine = true, volets = { 44, 56, 76 } },
		voitures = {
			{ nom = "Hypernova One", style = "supercar", couleur = { 86, 40, 190 } },
			{ nom = "Majesté", style = "limousine", couleur = { 236, 228, 206 } },
			{ nom = "Hypernova Or", style = "supercar", couleur = { 226, 170, 48 } },
		} },
}

function C.RGB(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Le quartier le plus riche débloqué à ce niveau
function C.QuartierDebloque(niveau)
	local meilleur = 1
	for i, q in C.Quartiers do
		if niveau >= q.niveau then
			meilleur = i
		end
	end
	return meilleur
end

return C
