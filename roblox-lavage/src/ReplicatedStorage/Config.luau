--[[ RÉGLAGES DU JEU : tu peux changer les nombres et les textes ici ]]
local C = {}

C.NOMBRE_TERRAINS = 8 -- à la publication, mets aussi 8 joueurs maximum par serveur

-- LES 5 ÉTAPES DU LAVAGE (portee = distance maximum de l'outil)
C.Etapes = {
	{ cle = "mousse", titre = "MOUSSE", consigne = "Recouvre toute la voiture de mousse", portee = 22 },
	{ cle = "gant", titre = "GANT", consigne = "Frotte la mousse pour décoller la saleté", portee = 12 },
	{ cle = "brosse", titre = "JANTES", consigne = "Brosse les 4 jantes", portee = 11 },
	{ cle = "jet", titre = "RINÇAGE", consigne = "Rince tout au jet haute pression", portee = 24 },
	{ cle = "serviette", titre = "SÉCHAGE", consigne = "Essuie l'eau avec la microfibre", portee = 12 },
}
C.PASSER_DES = 0.6     -- on peut passer à l'étape suivante à partir de 60 %
C.FINIR_SEUL = 0.97    -- à 97 %, les derniers petits bouts se font tout seuls

-- BOUTIQUE : ordre d'affichage, noms des niveaux
C.Boutique = {
	{ cle = "mousse", icone = "🫧", titre = "Canon à mousse", niveaux = { "Mousse blanche", "Mousse rose", "Mousse bleue", "Mousse verte", "Mousse dorée" } },
	{ cle = "gant", icone = "🧤", titre = "Gant de lavage", niveaux = { "Vieille éponge", "Gant simple", "Gant microfibre", "Gant pro", "Double gant pro" } },
	{ cle = "brosse", icone = "🪥", titre = "Brosse à jantes", niveaux = { "Petite brosse", "Brosse dure", "Brosse pro", "Brosse électrique", "Brosse turbo" } },
	{ cle = "jet", icone = "💦", titre = "Jet d'eau", niveaux = { "Tuyau d'arrosage", "Petit nettoyeur", "Haute pression", "Très haute pression", "Jet pro" } },
	{ cle = "serviette", icone = "🧻", titre = "Séchage", niveaux = { "Vieux chiffon", "Microfibre", "Grande microfibre", "Microfibre pro", "Microfibre XXL" } },
	{ cle = "cire", icone = "✨", titre = "Cire (pourboires)", niveaux = { "Aucune cire", "Cire simple", "Cire brillante", "Cire céramique", "Cire diamant" } },
}
C.NIVEAU_MAX = 5
C.PrixNiveau = { 60, 260, 1100, 4500 }          -- pour passer au niveau 2, 3, 4, 5
C.Rayon = { 1.35, 1.8, 2.4, 3.1, 4 }            -- taille de la zone nettoyée
C.ForceBrosse = { 1, 1.5, 2.2, 3.2, 5 }
C.Pourboire = { 0, 0.15, 0.3, 0.5, 0.8 }        -- avec une note de 5 étoiles
C.CouleurMousse = { { 245, 248, 255 }, { 255, 120, 200 }, { 90, 190, 255 }, { 120, 235, 130 }, { 255, 205, 70 } }

-- NOTE DU CLIENT
C.SeuilsEtoiles = { 0, 0.55, 0.75, 0.88, 0.97 } -- propreté nécessaire pour 1, 2, 3, 4, 5 étoiles
C.PartPayee = { 0.2, 0.4, 0.7, 0.9, 1 }         -- part du prix payée selon les étoiles
C.Reputation = { -1, 0, 1, 2, 3 }               -- réputation gagnée selon les étoiles
C.Reactions = {
	"Euh... elle est encore sale !",
	"Bof, il reste beaucoup de traces.",
	"C'est correct, merci.",
	"Très beau travail, merci !",
	"Magnifique ! On dirait une voiture neuve !",
}

C.Salete = { { nom = "Un peu sale", bonus = 1 }, { nom = "Sale", bonus = 1.2 }, { nom = "Très sale", bonus = 1.5 } }
C.Prenoms = { "M. Martin", "Mme Petit", "Karim", "Léa", "M. Dubois", "Mme Garcia", "Hugo", "Inès", "M. Moreau", "Mme Rossi", "Tom", "Sofia" }

-- LES QUARTIERS : du moins riche au plus riche
-- voiture : L longueur, l largeur, h hauteur caisse, cl/ch cabine, cz position cabine, roue diamètre
C.Quartiers = {
	{ nom = "Petite rue", reputation = 0, paye = 45,
		maison = { l = 30, h = 11, mur = { 205, 190, 165 }, toit = { 165, 90, 65 }, plat = false, garages = 1 },
		sol = { 125, 105, 80 }, matiereSol = "Ground", arbre = "arbre",
		voitures = {
			{ nom = "Pico 1.0", couleur = { 190, 60, 50 }, L = 10, l = 6, h = 2.2, cl = 4.6, ch = 1.9, cz = -0.8, roue = 2.1 },
			{ nom = "Zesta", couleur = { 175, 200, 40 }, L = 10.5, l = 6, h = 2.2, cl = 4.8, ch = 2, cz = -0.8, roue = 2.1 },
			{ nom = "Mini-Fourgon", couleur = { 225, 225, 220 }, L = 11.5, l = 6.4, h = 2.6, cl = 7, ch = 2.8, cz = -1.5, roue = 2.2 },
		} },
	{ nom = "Lotissement", reputation = 6, paye = 120,
		maison = { l = 36, h = 13, mur = { 240, 235, 220 }, toit = { 190, 85, 60 }, plat = false, garages = 1 },
		sol = { 95, 95, 100 }, matiereSol = "Asphalt", arbre = "arbre",
		voitures = {
			{ nom = "Familia Break", couleur = { 60, 95, 160 }, L = 13, l = 6.4, h = 2.3, cl = 7, ch = 1.9, cz = -1.6, roue = 2.4 },
			{ nom = "Compacta", couleur = { 150, 155, 165 }, L = 11.5, l = 6.4, h = 2.3, cl = 5.4, ch = 1.9, cz = -0.8, roue = 2.3 },
		} },
	{ nom = "Beau quartier", reputation = 18, paye = 300,
		maison = { l = 42, h = 16, mur = { 250, 248, 240 }, toit = { 70, 75, 85 }, plat = false, garages = 2 },
		sol = { 165, 155, 140 }, matiereSol = "Cobblestone", arbre = "haie",
		voitures = {
			{ nom = "Berlina S", couleur = { 25, 30, 45 }, L = 14, l = 6.6, h = 2.2, cl = 5.6, ch = 1.7, cz = -0.8, roue = 2.6 },
			{ nom = "Titan 4x4", couleur = { 45, 70, 55 }, L = 13.5, l = 7, h = 3, cl = 7.4, ch = 2.1, cz = -1.4, roue = 3 },
		} },
	{ nom = "Quartier chic", reputation = 36, paye = 800,
		maison = { l = 46, h = 18, mur = { 245, 245, 245 }, toit = { 50, 52, 58 }, plat = true, garages = 2 },
		sol = { 140, 142, 150 }, matiereSol = "Slate", arbre = "haie",
		voitures = {
			{ nom = "Vento GT", couleur = { 210, 30, 35 }, L = 13.5, l = 6.8, h = 1.8, cl = 4.4, ch = 1.4, cz = -1.2, roue = 2.7, aileron = true },
			{ nom = "Imperator SUV", couleur = { 30, 30, 34 }, L = 14.5, l = 7.2, h = 3.1, cl = 8, ch = 2, cz = -1.4, roue = 3.2 },
		} },
	{ nom = "Villas", reputation = 60, paye = 2100,
		maison = { l = 50, h = 20, mur = { 255, 255, 255 }, toit = { 35, 38, 45 }, plat = true, garages = 2, balcon = true },
		sol = { 185, 185, 190 }, matiereSol = "Pavement", arbre = "palmier",
		voitures = {
			{ nom = "Furia V10", couleur = { 255, 140, 20 }, L = 14, l = 7.2, h = 1.6, cl = 4.2, ch = 1.3, cz = -0.6, roue = 2.8, aileron = true },
			{ nom = "Tempesta", couleur = { 60, 220, 200 }, L = 14, l = 7.2, h = 1.6, cl = 4.4, ch = 1.3, cz = -0.4, roue = 2.8, aileron = true },
		} },
	{ nom = "Manoir", reputation = 90, paye = 6000,
		maison = { l = 58, h = 24, mur = { 250, 240, 220 }, toit = { 45, 60, 80 }, plat = true, garages = 3, balcon = true, fontaine = true },
		sol = { 225, 215, 195 }, matiereSol = "Marble", arbre = "palmier",
		voitures = {
			{ nom = "Hypernova One", couleur = { 120, 60, 240 }, L = 14.5, l = 7.4, h = 1.6, cl = 4.4, ch = 1.2, cz = -0.4, roue = 3, aileron = true },
			{ nom = "Majesté Limousine", couleur = { 245, 240, 225 }, L = 20, l = 7.2, h = 2.4, cl = 13, ch = 1.8, cz = -1.6, roue = 2.8 },
			{ nom = "Hypernova Or", couleur = { 255, 200, 60 }, L = 14.5, l = 7.4, h = 1.6, cl = 4.4, ch = 1.2, cz = -0.4, roue = 3, aileron = true },
		} },
}

function C.RGB(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Le quartier le plus riche débloqué avec cette réputation
function C.QuartierDebloque(reputation)
	local meilleur = 1
	for i, q in C.Quartiers do
		if reputation >= q.reputation then
			meilleur = i
		end
	end
	return meilleur
end

return C
