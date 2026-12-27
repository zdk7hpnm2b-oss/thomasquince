--!strict
--[[
	Config : TOUS les réglages du jeu sont ici.
	Change un nombre, enregistre, et relance le jeu.
	Unités : 1 « stud » = l'unité de longueur de Roblox. Les vitesses sont en studs par seconde
	(et affichées comme des km/h : c'est un jeu, pas un radar).
]]
local Config = {}

Config.NOM = "Night Tow"
Config.VERSION = 3 -- affichée en petit à l'écran : on sait tout de suite quelle version tourne

---------------------------------------------------------------------
-- LA DÉPANNEUSE (un véhicule LOURD : elle démarre et tourne doucement, sans drift)
---------------------------------------------------------------------
Config.Depanneuse = {
	VitesseMax = 62, -- vitesse de pointe
	VitesseRecul = 20, -- marche arrière
	Acceleration = 20, -- plus haut = démarre plus fort
	Freinage = 52, -- quand on freine
	RoueLibre = 11, -- ralentissement quand on ne touche à rien
	MonteePedale = 0.45, -- secondes pour que la pédale soit à fond (départ progressif)

	Rotation = 1.25, -- vitesse de rotation (radians par seconde) à vitesse moyenne
	RotationAFond = 0.62, -- part de rotation gardée à pleine vitesse (0.62 = 62 %)
	VitesseRotationPleine = 16, -- il faut rouler à cette vitesse pour tourner à fond
	Adherence = 7, -- plus haut = glisse moins sur le côté
	ReactiviteVolant = 5.5, -- vitesse à laquelle le volant suit ta commande
	RetourVolant = 8, -- vitesse à laquelle le volant revient au centre

	HorsRoute = 0.6, -- vitesse de pointe dans l'herbe (0.6 = 60 %)
	Roulis = 2.6, -- la cabine penche dans les virages (degrés)
	Tangage = 1.8, -- la cabine plonge au freinage (degrés)
}

-- Sur téléphone, on conduit au pouce : un peu moins vite, et le volant répond plus franchement
Config.Tactile = {
	Vitesse = 0.9,
	Rotation = 1.15,
	MonteeFleche = 0.4, -- secondes pour qu'une flèche tenue braque à fond
	DepartFleche = 0.35, -- petit appui = petit coup de volant
}

-- « Remettre droit »
Config.Redresser = {
	Attente = 2, -- secondes entre deux utilisations
	DistanceRoute = 45, -- plus loin que ça de la route : on revient dessus
	HauteurChute = -5, -- sous cette hauteur (dans la rivière), on est remis sur la route tout seul
}

---------------------------------------------------------------------
-- LA CAMÉRA
---------------------------------------------------------------------
Config.Camera = {
	Distance = 25,
	Hauteur = 10.5,
	RegardDevant = 14, -- on regarde un peu devant la dépanneuse
	Souplesse = 4.5, -- plus haut = suit plus vite
	Champ = 70,
	ChampVitesse = 7, -- le champ s'élargit un peu à pleine vitesse
	Rayon = 1.2, -- « grosseur » de la caméra : elle garde cette distance avec les murs
	RetourMur = 3, -- vitesse à laquelle elle reprend sa distance après un mur
}

---------------------------------------------------------------------
-- LA CARTE : une route en boucle (rectangle aux coins arrondis)
---------------------------------------------------------------------
Config.Carte = {
	DemiLongueur = 520, -- axe X
	DemiLargeur = 320, -- axe Z
	RayonVirage = 160,
	LargeurRoute = 38,
	Graine = 1987, -- même graine = même forêt à chaque partie
	Arbres = 320,
	-- La rivière coupe la partie nord de la route (sous le pont)
	RiviereX = -60,
	RiviereLargeur = 90,
	LacZ = -70, -- la rivière s'arrête ici, au milieu de la boucle
	-- Le tunnel, sur le côté ouest
	TunnelDemiLongueur = 95,
	TunnelHauteur = 21,
	-- La station-service, au nord-est
	StationX = 210,
	-- Le garage, au sud
	GarageZ = 398,
	Places = 4, -- une place par joueur (4 joueurs maximum par serveur)
	EcartPlaces = 19,
	-- Zone de livraison : toute la dalle, du bord de la route au fond du garage
	LivraisonDemiX = 44,
	LivraisonZ1 = 343,
	LivraisonZ2 = 442,
}

---------------------------------------------------------------------
-- LES VOITURES ABANDONNÉES (8 au maximum, et ce sont toujours les 8 mêmes qui resservent)
-- Charge : ce qu'il reste de la force de la dépanneuse quand elle tire (1 = on ne sent rien)
---------------------------------------------------------------------
Config.Voitures = {
	Citadine = { Largeur = 6, Longueur = 12, Bas = 2.2, Cabine = 2.2, CabineLongueur = 7, CabineZ = 0.8, Charge = 0.95 },
	Pickup = { Largeur = 7, Longueur = 16, Bas = 2.7, Cabine = 2.4, CabineLongueur = 5.4, CabineZ = -1.6, Charge = 0.86 },
	Van = { Largeur = 7, Longueur = 15.5, Bas = 3, Cabine = 3.6, CabineLongueur = 12.6, CabineZ = 1.2, Charge = 0.8 },
	Sportive = { Largeur = 6.8, Longueur = 14, Bas = 1.8, Cabine = 1.6, CabineLongueur = 5.6, CabineZ = 1.2, Charge = 0.92 },
	Limousine = { Largeur = 6.6, Longueur = 23, Bas = 2.2, Cabine = 2.1, CabineLongueur = 15.5, CabineZ = 0.8, Charge = 0.74 },
}
Config.Flotte = { "Citadine", "Pickup", "Van", "Sportive", "Limousine", "Citadine", "Pickup", "Van" }

Config.Treuil = {
	VitesseMax = 5, -- il faut être (presque) arrêté
	Marge = 0.3, -- petit temps d'attente pour que tous les écrans aient fini l'animation
}
Config.Remorque = {
	AngleMax = 52, -- pliage maximum entre la dépanneuse et la voiture (degrés)
	AideRecul = 2.2, -- en marche arrière, la voiture se remet dans l'axe toute seule
}
Config.Livraison = {
	VitesseMax = 22, -- au-dessus, on demande de ralentir
	Duree = 1.4, -- secondes de l'animation « livrée ! »
}

---------------------------------------------------------------------
-- L'AMBIANCE DE NUIT
---------------------------------------------------------------------
Config.Ambiance = {
	Heure = 0.4,
	Lumiere = 1.6,
	Ambiant = Color3.fromRGB(52, 60, 84),
	AmbiantExterieur = Color3.fromRGB(58, 68, 98),
	Exposition = 0.25,
	Brouillard = 0.42, -- densité (0 = aucun ; plus haut = on voit moins loin)
	CouleurBrouillard = Color3.fromRGB(92, 104, 134),
	PorteePhares = 60, -- (le maximum de Roblox)
}

---------------------------------------------------------------------
-- L'ARGENT ET LES AMÉLIORATIONS
---------------------------------------------------------------------
Config.Argent = {
	Paye = { Citadine = 100, Pickup = 130, Van = 150, Sportive = 180, Limousine = 220 },
	BonusDistance = 0.5, -- +50 % pour une voiture trouvée à l'opposé du garage
}
Config.NiveauMax = 10
-- Prix = premier niveau ; Hausse = multiplié à chaque niveau. Les couples vont du niveau 1 au niveau 10.
Config.Ameliorations = {
	Moteur = { Prix = 80, Hausse = 1.7, Vitesse = { 1, 1.28 }, Acceleration = { 1, 1.9 } },
	Treuil = { Prix = 60, Hausse = 1.7, Duree = { 2.4, 0.9 }, Portee = { 32, 46 } },
	Phares = { Prix = 70, Hausse = 1.7, Force = { 5, 11 }, Angle = { 75, 105 }, Brouillard = { 0.42, 0.28 } },
}

---------------------------------------------------------------------
-- LA SAUVEGARDE
---------------------------------------------------------------------
Config.Sauvegarde = {
	Nom = "NightTow_1", -- ne JAMAIS changer après la sortie du jeu : tout le monde repartirait de zéro
	Intervalle = 120, -- secondes entre deux sauvegardes
	Expiration = 300, -- un serveur planté garde le verrou 5 minutes au plus
	EssaisDiscrets = 4, -- essais avant de prévenir le joueur
	Reessai = 10, -- puis un essai toutes les 10 secondes
}

return Config
