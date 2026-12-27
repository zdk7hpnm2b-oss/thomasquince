--[[ LA TRADUCTION : le jeu est écrit en français, et traduit sur l'écran de chaque joueur dans la langue de son compte Roblox.
Français, anglais (ici), espagnol, portugais, allemand, italien (dans Langues.luau). Pour les autres langues, le jeu
s'affiche en anglais et Roblox le traduit lui-même (à activer sur create.roblox.com, page « Localization »).
Pour changer une phrase anglaise, modifie la partie de droite. {1}, {2}... = ce qui change (un nom, un nombre). ]]
local C = require(script.Parent:WaitForChild("Config"))
local Langues = require(script.Parent:WaitForChild("Langues"))
local L = {}

-- La langue du compte Roblox du joueur
local function choisir(locale)
	local code = string.lower(string.sub(tostring(locale), 1, 2))
	return if code == "fr" or code == "en" or Langues.codes[code] then code else nil
end
local compte, menus
pcall(function() compte = game:GetService("Players").LocalPlayer.LocaleId end)
pcall(function() menus = game:GetService("LocalizationService").RobloxLocaleId end)
-- Dans Studio seulement : le testeur de langue change la langue des menus, pas celle du compte
pcall(function()
	if game:GetService("RunService"):IsStudio() and type(menus) == "string" and string.lower(menus) ~= "en-us" then compte = menus end
end)
L.code = C.LANGUE or choisir(if type(compte) == "string" and #compte >= 2 then compte else menus) or "en"
local rang = Langues.codes[L.code] -- la colonne dans Langues.luau (rien = français ou anglais)

L.MOTS = {
	-- employés
	["+10 % d'argent et 1 employé par niveau"] = "+10% cash and 1 employee per level", ["Ils lavent pour toi !"] = "They wash for you!", ["Engager"] = "Hire", ["Employés"] = "Employees", ["MES EMPLOYÉS"] = "MY EMPLOYEES", ["CAISSE PLEINE"] = "CASH BOX FULL", ["CAISSE"] = "CASH BOX", ["Caisse"] = "Cash box", ["Prendre"] = "Collect", ["Nouvel employé !"] = "New employee!", ["Tu peux engager ton premier employé, devant ton garage !"] = "You can hire your first employee, in front of your garage!", ["Ça mousse bien !"] = "So much foam!", ["Au suivant !"] = "Next one!", ["Elle brille, patron !"] = "It's shining, boss!", ["On fait une bonne équipe !"] = "We make a great team!",
	["Quitter"] = "Leave", ["Place"] = "Seat", ["Sortir"] = "Get out", ["Entrer"] = "Get in", ["Échelle"] = "Ladder", ["Le kit"] = "Kit", ["Cadeau du jour"] = "Daily gift", -- tuiles du téléphone
	-- album, classement, style, coup de main, options, final
	["MEILLEURS DE LA SEMAINE"] = "TOP THIS WEEK", ["MA SEMAINE"] = "MY WEEK", ["Les 3 premiers portent un titre en or au-dessus de la tête, visible par tout le monde !"] = "The top 3 wear a gold title above their head that everyone can see!",
	["Album et style"] = "Album & style", ["Album"] = "Album", ["Classement"] = "Ranking",
	["Style"] = "Style", ["Coup de main"] = "Help out", ["Options"] = "Options",
	["Chrome"] = "Chrome", ["Arc-en-ciel"] = "Rainbow", ["Nouvel An"] = "New Year",
	["OR"] = "GOLD", ["CHROME"] = "CHROME", ["ARC-EN-CIEL"] = "RAINBOW",
	["NOUVEL AN"] = "NEW YEAR", ["AUTOCOLLANTS"] = "STICKERS", ["MOUSSES SPÉCIALES"] = "SPECIAL FOAMS",
	["NÉONS DU CAMION"] = "TRUCK NEONS", ["Gouttes"] = "Drops", ["Étoiles"] = "Stars",
	["Flammes"] = "Flames", ["Éclairs"] = "Lightning", ["Couronnes"] = "Crowns",
	["Mousse violette"] = "Purple foam", ["Mousse cerise"] = "Cherry foam", ["Mousse orange"] = "Orange foam",
	["Mousse arc-en-ciel"] = "Rainbow foam", ["Néons bleus"] = "Blue neons", ["Néons roses"] = "Pink neons",
	["Néons verts"] = "Green neons", ["Néons arc-en-ciel"] = "Rainbow neons", ["Pack Style VIP"] = "VIP Style Pack",
	["En place : clique pour enlever"] = "On: tap to remove", ["Clique pour le mettre"] = "Tap to equip", ["AIDE UN AUTRE LAVEUR"] = "HELP ANOTHER WASHER",
	["Va le voir, approche-toi de sa voiture : chaque coup de main te rapporte de l'argent."] = "Visit them and walk up to the car: every time you help, you earn cash.", ["Personne ne lave de voiture en ce moment. Invite tes amis !"] = "Nobody is washing a car right now. Invite your friends!", ["Y aller"] = "Go",
	["Donner un coup de main"] = "Help out", ["Bruitages"] = "Sound effects", ["Machines et ambiance"] = "Machines & ambience",
	["Vitesse de la caméra"] = "Camera speed", ["Graphismes légers"] = "Light graphics", ["Moins d'ombres et d'effets : à activer si le jeu rame sur ton téléphone"] = "Fewer shadows and effects: turn on if the game lags on your phone",
	["Désactivé"] = "Off", ["Graphismes légers activés"] = "Light graphics turned on", ["à changer dans les Options"] = "change it in Options",
	["ALBUM COMPLET !"] = "ALBUM COMPLETE!", ["APRÈS"] = "AFTER", ["TERMINÉ !"] = "DONE!",
	["Touche l'écran pour passer"] = "Tap to skip", ["Clique pour passer"] = "Click to skip", ["???"] = "???",
	-- étapes
	["MOUSSE"] = "FOAM", ["GANT"] = "MITT", ["JANTES"] = "RIMS", ["RINÇAGE"] = "RINSE", ["SÉCHAGE"] = "DRY", ["ASPIRATEUR"] = "VACUUM",
	["SIÈGES"] = "SEATS", ["POUSSIÈRE"] = "DUST", ["LUSTRAGE"] = "POLISH",
	["Recouvre tout de mousse"] = "Cover it all in foam", ["change de mousse au camion"] = "swap foam at your truck",
	["Frotte pour décoller la saleté"] = "Scrub the dirt off", ["Brosse les 4 jantes"] = "Brush all 4 rims",
	["Chasse la mousse au jet"] = "Blast the foam away", ["change de buse au camion"] = "swap nozzle at your truck",
	["Essuie les gouttes pour faire briller"] = "Wipe the drops to make it shine", ["Aspire toutes les miettes"] = "Vacuum up all the crumbs",
	["Frotte les taches des sièges"] = "Scrub the stains off the seats", ["Essuie le tableau de bord, les portes et les vitres"] = "Wipe the dashboard, doors and windows",
	["Applique le produit : la peinture devient un miroir"] = "Apply the polish: turn the paint into a mirror",
	-- missions
	["Jantes seulement"] = "Rims only", ["Séchage après la pluie"] = "Dry after the rain", ["Rinçage et séchage"] = "Rinse & dry", ["Coup d'aspirateur"] = "Quick vacuum",
	["Taches sur les sièges"] = "Seat stains", ["Lavage express"] = "Express wash", ["Intérieur seulement"] = "Interior only", ["Extérieur complet"] = "Full exterior",
	["Extérieur + intérieur"] = "Exterior + interior", ["RAPIDE"] = "QUICK", ["MOYEN"] = "MEDIUM", ["LONG"] = "LONG",
	["Juste les jantes, le reste est propre."] = "Just the rims, the rest is clean.",
	["Il vient de pleuvoir : séchez-la avant que ça marque !"] = "It just rained: dry it before it leaves marks!",
	["J'ai commencé à la savonner... vous pouvez finir ?"] = "I started soaping it up... can you finish?",
	["Un coup d'aspirateur, et c'est tout."] = "A quick vacuum, that's all.", ["Mes sièges sont tachés, au secours !"] = "My seats are stained, help!",
	["Un lavage express : mousse, gant, rinçage."] = "An express wash: foam, scrub, rinse.", ["Occupez-vous seulement de l'intérieur."] = "Just take care of the inside.",
	["Je veux tout l'extérieur, comme neuf."] = "I want the whole outside, like new.", ["Je veux tout : dehors et dedans."] = "I want it all: outside and inside.",
	-- boutique
	["Tout de suite !"] = "Get it now!", ["Mon garage"] = "My garage", ["+10 % d'argent par niveau"] = "+10% cash per level", ["Vieux garage"] = "Old garage", ["Garage rénové"] = "Renovated garage", ["Garage moderne"] = "Modern garage", ["Garage néon"] = "Neon garage", ["Garage de luxe"] = "Luxury garage", ["Garage de fou"] = "Insane garage", ["MON\nGARAGE"] = "MY\nGARAGE", ["Agrandir mon garage"] = "Upgrade my garage", ["Garage"] = "Garage",
	["Ma maison"] = "My house", ["Camion"] = "Truck", ["Canon à mousse"] = "Foam cannon", ["Gant de lavage"] = "Wash mitt", ["Brosse à jantes"] = "Rim brush",
	["Haute pression"] = "Pressure washer", ["Séchage"] = "Drying", ["Kit intérieur"] = "Interior kit", ["Cire"] = "Wax",
	["+10 % d'XP par niveau"] = "+10% XP per level", ["+20 % d'argent par niveau"] = "+20% cash per level", ["Jet de mousse plus large"] = "Wider foam spray",
	["Frotte une plus grande zone"] = "Scrubs a bigger area", ["Jantes propres plus vite"] = "Cleans rims faster", ["Jet plus large"] = "Wider jet",
	["Essuie une plus grande zone"] = "Wipes a bigger area", ["Aspire et frotte plus large"] = "Vacuums and scrubs wider", ["Pourboires et brillance"] = "Tips and shine",
	["Cabanon de plage"] = "Beach cabin", ["Petite maison"] = "Small house", ["Jolie maison"] = "Nice house", ["Maison moderne"] = "Modern house", ["Villa avec piscine"] = "Villa with pool", ["Palace de rêve"] = "Dream palace",
	["Camion d'occasion"] = "Used truck", ["Bandes de couleur + LED"] = "Color stripes + LEDs", ["Store et galerie"] = "Awning and roof rack", ["Jantes chromées + girophare"] = "Chrome rims + beacon", ["Édition Or"] = "Gold Edition",
	["Mousse blanche"] = "White foam", ["Mousse rose"] = "Pink foam", ["Mousse bleue"] = "Blue foam", ["Mousse verte"] = "Green foam", ["Mousse dorée"] = "Gold foam",
	["Vieille éponge"] = "Old sponge", ["Gant simple"] = "Basic mitt", ["Gant microfibre"] = "Microfiber mitt", ["Gant pro"] = "Pro mitt", ["Double gant pro"] = "Double pro mitt",
	["Petite brosse"] = "Small brush", ["Brosse dure"] = "Stiff brush", ["Brosse pro"] = "Pro brush", ["Brosse électrique"] = "Electric brush", ["Brosse turbo"] = "Turbo brush",
	["Petit nettoyeur"] = "Small washer", ["90 bars"] = "1,300 PSI", ["130 bars"] = "1,900 PSI", ["180 bars"] = "2,600 PSI", ["250 bars pro"] = "3,600 PSI pro",
	["Vieux chiffon"] = "Old rag", ["Microfibre"] = "Microfiber", ["Grande microfibre"] = "Large microfiber", ["Microfibre pro"] = "Pro microfiber", ["Microfibre XXL"] = "XXL microfiber",
	["Vieil aspirateur"] = "Old vacuum", ["Aspirateur compact"] = "Compact vacuum", ["Aspirateur puissant"] = "Powerful vacuum", ["Aspirateur pro"] = "Pro vacuum", ["Station pro complète"] = "Full pro station",
	["Aucune cire"] = "No wax", ["Cire simple"] = "Basic wax", ["Cire brillante"] = "Glossy wax", ["Cire céramique"] = "Ceramic wax", ["Cire diamant"] = "Diamond wax",
	["Buse rouge 15°"] = "Red nozzle 15°", ["Buse jaune 25°"] = "Yellow nozzle 25°", ["Buse verte 40°"] = "Green nozzle 40°", ["Buse blanche 65°"] = "White nozzle 65°", ["Buse turbo"] = "Turbo nozzle",
	["buse rouge 15°"] = "red nozzle", ["buse jaune 25°"] = "yellow nozzle", ["buse verte 40°"] = "green nozzle", ["buse blanche 65°"] = "white nozzle", ["buse turbo"] = "turbo nozzle",
	["jet fin et très puissant"] = "thin, very strong jet", ["jet puissant"] = "strong jet", ["jet équilibré"] = "balanced jet", ["jet très large, plus doux"] = "very wide, softer jet", ["large ET puissante"] = "wide AND strong",
	["Peinture d'origine"] = "Original paint", ["Rouge vif"] = "Bright red", ["Bleu nuit"] = "Midnight blue", ["Vert sapin"] = "Forest green", ["Rose bonbon"] = "Candy pink", ["Orange"] = "Orange",
	["Turquoise"] = "Turquoise", ["Violet"] = "Purple", ["Gris mat"] = "Matte gray", ["Or"] = "Gold",
	["couleur du camion"] = "truck color", ["Tablette"] = "Tablet", ["acheter du matériel"] = "buy equipment", ["couleur de ta mousse"] = "your foam color",
	["déjà en place"] = "already equipped", ["pas encore débloqué : clique pour voir le prix"] = "still locked: click to see the price", ["clique pour prendre"] = "click to equip", ["clique pour ouvrir"] = "click to open",
	["touche pour prendre"] = "tap to equip",
	-- notes et saleté
	["Euh... elle est encore sale !"] = "Uh... it's still dirty!", ["Bof, il reste beaucoup de traces."] = "Meh, there are lots of marks left.", ["C'est correct, merci."] = "It's okay, thanks.",
	["Très beau travail, merci !"] = "Great job, thank you!", ["Magnifique ! On dirait une voiture neuve !"] = "Gorgeous! It looks brand new!",
	["Un peu sale"] = "A bit dirty", ["Sale"] = "Dirty", ["Très sale"] = "Very dirty",
	["M. Martin"] = "Mr. Martin", ["Mme Petit"] = "Mrs. Petit", ["M. Dubois"] = "Mr. Dubois", ["Mme Garcia"] = "Mrs. Garcia", ["M. Moreau"] = "Mr. Moreau", ["Mme Rossi"] = "Mrs. Rossi",
	-- caractères
	["Cool"] = "Chill", ["Maniaque"] = "Neat freak", ["Pressé"] = "In a hurry", ["Influenceur"] = "Influencer", ["Collectionneur"] = "Collector", ["Bavard"] = "Chatty",
	["Salut ! Prends ton temps, je ne suis pas difficile."] = "Hey! Take your time, I'm not picky.", ["Nickel, merci ! T'es au top."] = "Spotless, thanks! You rock.", ["Bon... c'est pas grave, ça roule quand même."] = "Well... no big deal, it still drives.",
	["Tranquille, y a pas le feu."] = "Easy, there's no rush.", ["Ça sent bon ta mousse !"] = "Your foam smells great!", ["Pas mal du tout !"] = "Not bad at all!",
	["Bonjour. Je vous préviens : je vérifie TOUT, dans les moindres recoins."] = "Hello. Fair warning: I check EVERYTHING, every little corner.", ["J'ai cherché une trace partout... et je n'ai rien trouvé. Bravo."] = "I looked everywhere for a mark... and found nothing. Bravo.",
	["Je le savais. Ce n'est pas ce que j'avais demandé."] = "I knew it. That's not what I asked for.", ["Vous avez oublié un coin, là."] = "You missed a spot, there.", ["Je vous regarde..."] = "I'm watching you...", ["Attention aux finitions !"] = "Mind the details!",
	["Ah, enfin ! J'ai un rendez-vous, il faut faire vite !"] = "Ah, finally! I have a meeting, please be quick!", ["Déjà fini ? Incroyable, je serai à l'heure !"] = "Done already? Amazing, I'll be on time!", ["Bon, je suis en retard maintenant..."] = "Great, now I'm late...",
	["C'est bientôt fini ?"] = "Almost done?", ["Tic, tac, tic, tac..."] = "Tick, tock, tick, tock...", ["Je dois partir, moi !"] = "I've got to go!",
	["Coucou ! Je filme tout pour mes abonnés, alors il faut que ce soit BEAU."] = "Hi! I'm filming this for my followers, so make it look GOOD.", ["Oh là là, cette vidéo va exploser !"] = "Oh wow, this video is going to blow up!", ["Je vais devoir couper cette partie au montage..."] = "I'll have to cut that part out...",
	["Continue, c'est trop satisfaisant !"] = "Keep going, it's so satisfying!", ["Attends, je zoome !"] = "Wait, I'm zooming in!", ["Mes abonnés adorent !"] = "My followers love it!",
	["Bonjour. Cette voiture, c'est toute ma vie. Traitez-la avec respect."] = "Hello. This car is my whole life. Treat it with respect.", ["Elle est comme au premier jour. J'en ai la larme à l'œil."] = "It's like the day I got it. I'm tearing up.", ["Ma pauvre voiture... je suis déçu."] = "My poor car... I'm disappointed.",
	["Doucement, elle est précieuse."] = "Gently, it's precious.", ["Vous savez ce que vous faites ?"] = "Do you know what you're doing?", ["Quelle beauté..."] = "What a beauty...",
	["Ah, vous voilà ! Figurez-vous qu'un pigeon a visé ma voiture ce matin..."] = "Ah, there you are! You won't believe it, a pigeon hit my car this morning...", ["Superbe ! Je vais en parler à tous mes voisins !"] = "Superb! I'll tell all my neighbors!", ["Mon cousin aurait fait mieux, et pourtant, mon cousin..."] = "My cousin would've done better, and my cousin, well...",
	["Et là, je lui ai dit..."] = "And then I told him...", ["Vous ai-je parlé de mon chat ?"] = "Did I tell you about my cat?", ["Mon voisin va être jaloux !"] = "My neighbor will be so jealous!",
	-- demandes
	["Je veux des jantes impeccables."] = "I want spotless rims.", ["Jantes parfaites"] = "Perfect rims", ["Brosse les 4 jantes jusqu'au bout, sans passer l'étape."] = "Brush all 4 rims to the end, don't skip the step.",
	["Le toit est plein de feuilles et de pollen."] = "The roof is covered in leaves and pollen.", ["Toit impeccable"] = "Spotless roof", ["Sors l'échelle, et frotte plus longtemps les taches sombres du toit."] = "Get the ladder, and scrub the dark spots on the roof longer.",
	["Il y a plein de moucherons collés sur le capot."] = "There are bugs stuck all over the hood.", ["Capot impeccable"] = "Spotless hood", ["Frotte plus longtemps les taches sombres du capot."] = "Scrub the dark spots on the hood longer.",
	["L'arrière est vraiment dégoûtant."] = "The back is really disgusting.", ["Arrière impeccable"] = "Spotless back", ["Fais le tour : les taches sombres du coffre sont tenaces."] = "Walk around: the dark spots on the trunk are tough.",
	["Soignez les bas de caisse, ils sont pleins de boue."] = "Take care of the lower sides, they're full of mud.", ["Bas de caisse propres"] = "Clean lower sides", ["Baisse-toi du regard : la boue sèche est tout en bas."] = "Look down: the dried mud is at the very bottom.",
	["Ne sautez aucune étape, je le verrai."] = "Don't skip any step, I'll notice.", ["Aucune étape sautée"] = "No step skipped", ["Ne passe pas à l'étape suivante avant la fin."] = "Don't go to the next step before you're done.",
	["Mes enfants ont mangé des chips partout..."] = "My kids ate chips everywhere...", ["Plus une miette"] = "Not a crumb left", ["Aspire devant, puis passe à l'arrière. Regarde bien les tapis."] = "Vacuum the front, then the back. Check the floor mats.",
	["Quelqu'un a renversé son café sur les sièges."] = "Someone spilled coffee on the seats.", ["Sièges sans tache"] = "Stain-free seats", ["Frotte chaque tache jusqu'à ce que la mousse disparaisse."] = "Scrub each stain until the foam is gone.",
	["Le tableau de bord est plein de poussière."] = "The dashboard is full of dust.", ["Zéro poussière"] = "Zero dust", ["N'oublie ni les portes ni les vitres, devant comme derrière."] = "Don't forget the doors and windows, front and back.",
	["Il faut avoir fini à temps !"] = "You must finish on time!", ["Finir à temps"] = "Finish on time", ["Commence par les grandes surfaces. Le chrono tourne déjà !"] = "Start with the big areas. The clock is ticking!",
	["Prends la bonne mousse à l'arrière de ton camion avant de commencer."] = "Grab the right foam at the back of your truck before you start.", ["Change de buse à l'arrière de ton camion avant de rincer."] = "Switch nozzle at the back of your truck before rinsing.",
	["Alors, écoutez-moi bien :"] = "Alright, listen up:", ["Je vous rappelle ce que je veux :"] = "Let me remind you what I want:",
	-- quartiers, formules, packs
	["Petite rue"] = "Small street", ["Lotissement"] = "Suburbs", ["Beau quartier"] = "Nice district", ["Quartier chic"] = "Fancy district", ["Villas"] = "Villas", ["Manoir"] = "Manor",
	["Majesté"] = "Majesty", ["Hypernova Or"] = "Hypernova Gold", ["Familia Break"] = "Familia Wagon", ["Berlina S"] = "Berlina S",
	["Prestige"] = "Prestige", ["Diamant"] = "Diamond", ["DIAMANT"] = "DIAMOND", ["NORMALE"] = "NORMAL", ["ce que le client demande"] = "what the client asks for", ["tout + lustrage"] = "everything + polish",
	["Petite caisse"] = "Small Cash Pack", ["Grosse caisse"] = "Big Cash Pack", ["Coffre-fort"] = "Cash Vault",
	-- écran
	["Clients"] = "Clients", ["Améliorer"] = "Upgrade", ["Abandonner"] = "Give up", ["Rentrer chez moi"] = "Go home", ["Étape suivante"] = "Next step", ["LAVER"] = "WASH", ["Choisis ton prochain client"] = "Choose your next client",
	["J'y vais !"] = "Let's go!", ["bientôt en vente"] = "coming soon", ["Atelier : améliorer"] = "Workshop: upgrade", ["MAINTENANT"] = "NOW", ["APRÈS L'ACHAT"] = "AFTER UPGRADE",
	["C'est noté !"] = "Got it!", ["Un conseil ?"] = "Any tips?", ["VOITURE TERMINÉE !"] = "CAR DONE!", ["Propreté"] = "Cleanliness", ["Payé"] = "Pay", ["Pourboire"] = "Tip", ["Demandes"] = "Requests", ["Série"] = "Streak", ["Expérience"] = "Experience",
	["AVANT"] = "BEFORE", ["Client suivant"] = "Next client", ["Tu travailles pour les clients les plus riches de la ville !"] = "You work for the richest clients in town!", ["MAXIMUM"] = "MAX", ["NIVEAU MAX"] = "MAX LEVEL",
	["Niveau maximum atteint"] = "Max level reached", ["Tu as assez d'argent !"] = "You have enough cash!", ["Passer à l'avant"] = "Move to the front", ["Passer à l'arrière"] = "Move to the back", ["Ranger l'échelle"] = "Put ladder away", ["Sortir l'échelle"] = "Get the ladder",
	["Premier client !"] = "First client!", ["Va lui parler !"] = "Go talk to them!", ["Défi accepté !"] = "Challenge accepted!", ["demande respectée"] = "request fulfilled", ["pas parlé !"] = "didn't talk!", ["1 x 5 étoiles"] = "1 x 5 stars", ["à refaire !"] = "lost!", ["En route..."] = "On the way...",
	["changer de place"] = "switch seats", ["Ma base"] = "My base", ["LES PLUS GROS LAVEURS"] = "TOP CAR WASHERS", ["Débloquée !"] = "Unlocked!",
	["Bonjour ! Venez me voir une minute."] = "Hello! Come talk to me for a minute.", ["Merci de m'écouter !"] = "Thanks for listening!",
	["LAVAGE PREMIUM"] = "PREMIUM WASH", ["BOUTIQUE"] = "SHOP", ["clique ici"] = "click here", ["MOUSSES ET BUSES"] = "FOAMS & NOZZLES", ["CAR WASH"] = "CAR WASH",
	["Améliorer mon matériel"] = "Upgrade my gear", ["Établi"] = "Workbench", ["Choisir un client"] = "Choose a client", ["Ordinateur"] = "Computer", ["CLIENTS"] = "CLIENTS", ["3 demandes"] = "3 requests",
	["MA\nMAISON"] = "MY\nHOUSE", ["Agrandir ma maison"] = "Upgrade my house", ["Maison"] = "House", ["MON\nCAMION"] = "MY\nTRUCK", ["Améliorer mon camion"] = "Upgrade my truck", ["Parler"] = "Talk", ["Client"] = "Client",
	-- l'histoire du début
	["TON AMI"] = "YOUR FRIEND",
	["TOI"] = "YOU",
	["LE VENDEUR"] = "THE DEALER",
	["LE TRAVAIL"] = "THE JOB",
	["TON BUT"] = "YOUR GOAL",
	["J'ai une idée de business : laver des voitures !"] = "I've got a business idea: washing cars!",
	["On va directement chez les gens, et ils nous paient."] = "We go straight to people's homes, and they pay us.",
	["Pourquoi pas ! Mais il nous faut un camion."] = "Why not! But we need a truck.",
	["Ce camion est parfait, tout le matériel est dedans !"] = "This truck is perfect, all the gear is inside!",
	["Je le prends !"] = "I'll take it!",
	["Rends chaque voiture toute propre : le client te paie !"] = "Make every car spotless and the client pays you!",
	["Construis un garage de fou et agrandis ta maison !"] = "Build an insane garage and grow your house!",
	["Allez, on rentre à la maison et on commence !"] = "Come on, let's go home and get started!",
	["Passer"] = "Skip",
	["VENDU !"] = "SOLD!",
	["CAMIONS À VENDRE"] = "TRUCKS FOR SALE",
	["Revoir l'histoire"] = "Watch the story",
	["Termine d'abord ta voiture"] = "Finish your car first",
	-- le guide des premières minutes et la sauvegarde
	["Qualité des graphismes"] = "Graphics quality",
	["Au maximum dès l'ouverture. Choisis « Léger » seulement si le jeu rame."] = "Set to maximum from the start. Pick “Light” only if the game lags.",
	["Léger"] = "Light",
	["Maximum"] = "Maximum",
	["Image floue ? Dans le menu de Roblox, Paramètres : mets la qualité graphique en manuel, au maximum."] = "Blurry picture? In the Roblox menu, Settings: set graphics quality to manual, at maximum.",
	["Le jeu rame ?"] = "Is the game lagging?",
	["Choisis « Léger » dans Album, puis Options"] = "Pick “Light” in Album, then Options",
	["Bonjour ! C'est pour ma voiture."] = "Hello! It's for my car.",
	["À tout à l'heure !"] = "See you later!",
	["Merci !"] = "Thank you!",
	["Ton but : lave des voitures, gagne de l'argent et construis un garage de fou !"] = "Your goal: wash cars, earn cash and build an insane garage!",
	["Suis les flèches jaunes et touche « Parler »"] = "Follow the yellow arrows and tap “Talk”",
	["Suis les flèches jaunes et appuie sur T pour parler à ton client"] = "Follow the yellow arrows and press T to talk to your client",
	["Bienvenue ! Appuie sur T pour trouver ta première voiture"] = "Welcome! Press T to find your first car", ["Bienvenue ! Touche « Clients » pour trouver ta première voiture"] = "Welcome! Tap “Clients” to find your first car",
	["Choisis une voiture, puis clique sur « J'y vais ! »"] = "Pick a car, then press “Let's go!”", ["Va voir ton client et appuie sur T pour lui parler"] = "Go to your client and press T to talk", ["Va voir ton client et touche « Parler »"] = "Go to your client and tap “Talk”",
	["Vise la voiture et garde le clic gauche appuyé"] = "Aim at the car and hold left click", ["Vise la voiture et garde le doigt sur LAVER"] = "Aim at the car and hold WASH",
	["Fais le tour de la voiture, n'oublie aucun côté"] = "Walk around the car, don't miss a side", ["Le toit est trop haut ? Sors l'échelle !"] = "Roof too high? Get the ladder!",
	["Bouge la souris pour regarder partout, devant et derrière"] = "Move the mouse to look everywhere, front and back", ["Glisse ton doigt pour regarder partout, devant et derrière"] = "Swipe to look everywhere, front and back",
	["Continue jusqu'à 100 % : c'est comme ça qu'on gagne 5 étoiles !"] = "Keep going to 100%: that's how you get 5 stars!", ["Un cadeau t'attend : ouvre-le !"] = "A gift is waiting: open it!", ["Tu as assez d'argent pour ton premier achat !"] = "You can afford your first upgrade!",
	["Ta partie n'a pas pu être chargée. Quitte et rejoins le jeu : rien n'est perdu, mais cette partie ne sera pas sauvegardée."] = "Your save couldn't be loaded. Please leave and rejoin: nothing is lost, but this session won't be saved.",
	["On récupère ta partie, encore quelques secondes..."] = "Getting your save, just a few seconds...",
	["La sauvegarde a un souci. Reste dans le jeu, on réessaie tout seul..."] = "Saving isn't working right now. Stay in the game, we're retrying...", ["Test dans Studio : pas de sauvegarde (c'est normal)"] = "Studio test: no saving (this is normal)",
	-- le panneau Bonus
	["Cadeau prêt !"] = "Gift ready!",
	["Ta première voiture t'attend !"] = "Your first car is waiting!",
	["MISSIONS DU JOUR"] = "DAILY MISSIONS", ["COFFRE DU JOUR : récupère les 3 missions"] = "DAILY CHEST: claim all 3 missions", ["En cours"] = "In progress", ["Récupérer"] = "Claim", ["Reçu"] = "Claimed",
	["Ton garage : améliore-le jusqu'au garage de fou !"] = "Your garage: upgrade it into an insane garage!", ["Ton camion : il t'emmène chez tes clients"] = "Your truck: it takes you to your clients", ["Ta maison : agrandis-la jusqu'au palais !"] = "Your house: upgrade it into a palace!", ["La prochaine voiture à débloquer : monte de niveau !"] = "The next car to unlock: level up!", ["Parle d'abord à ton client !"] = "Talk to your client first!", ["Approche-toi de ton client"] = "Get closer to your client", ["Ton client t'attend : va lui parler"] = "Your client is waiting: go talk to them",
	["Ton ordinateur : ici, tu choisis tes clients"] = "Your computer: pick your clients here", ["Lave avec un ami :"] = "Wash with a friend:", ["Non merci"] = "No thanks", ["5 étoiles, bravo !"] = "5 stars, great job!", ["Le pack entouré d'or suffit"] = "The gold-framed pack covers it", ["Tu le retrouves quand tu veux dans « Bonus »."] = "Find it any time in \"Bonus\".",
	["JOUE AVEC TES AMIS"] = "PLAY WITH FRIENDS", ["Inviter"] = "Invite", ["Aucun ami ici"] = "No friends here", ["CODE CADEAU"] = "GIFT CODE", ["Écris ton code"] = "Type your code", ["Valider"] = "Redeem",
	["OFFRES"] = "OFFERS", ["Argent x2"] = "2x Cash", ["Chaque lavage rapporte le double, pour toujours"] = "Every wash pays double, forever", ["Pack de départ"] = "Starter Pack", ["Acheter"] = "Buy", ["Activé"] = "Active",
	["Bientôt en vente"] = "Coming soon", ["Ce code n'existe pas"] = "This code doesn't exist", ["Ce code est terminé"] = "This code has expired", ["Code déjà utilisé"] = "Code already used", ["Code accepté !"] = "Code redeemed!", ["Bonus"] = "Bonus",
	-- entrer et sortir de la voiture
	["Sortir de la voiture"] = "Exit the car", ["Entrer dans la voiture"] = "Enter the car", ["Prendre le kit"] = "Take the kit", ["Changer de place"] = "Switch seats", ["[C] changer de place"] = "[C] switch seats",
	["Va parler à ton client : il a les clés de la voiture"] = "Go talk to your client: they have the car keys", ["Prends le kit intérieur, posé derrière ton camion"] = "Grab the interior kit behind your truck", ["Tu as le kit : va à la voiture et entre dedans"] = "You have the kit: go to the car and get in",
	["Le client a les clés : va lui parler"] = "The client has the keys: go talk to them", ["Prends le kit intérieur derrière ton camion"] = "Grab the interior kit behind your truck", ["Entre dans la voiture"] = "Get in the car",
	["Parle d'abord au client : il a les clés !"] = "Talk to the client first: they have the keys!", ["Le kit est derrière ton camion"] = "The kit is behind your truck", ["Approche-toi de la voiture"] = "Get closer to the car",
	["Kit intérieur !"] = "Interior kit!", ["aspirateur, brosse et chiffon"] = "vacuum, brush and cloth", ["Tenez, voici les clés !"] = "Here, take the keys!",
	["Village"] = "Village", ["Dubaï"] = "Dubai", ["Campagne"] = "Countryside", ["Grande ville"] = "Big city", ["Montagne"] = "Mountains",
	-- le village
	["BOULANGERIE"] = "BAKERY", ["CAFÉ DE LA PLACE"] = "SQUARE CAFÉ", ["ÉPICERIE"] = "GROCERY", ["FLEURISTE"] = "FLORIST", ["PIZZERIA"] = "PIZZERIA", ["LIBRAIRIE"] = "BOOKSTORE", ["COIFFEUR"] = "HAIR SALON", ["FROMAGERIE"] = "CHEESE SHOP", ["GLACIER"] = "ICE CREAM", ["PIZZA"] = "PIZZA", ["SUSHI"] = "SUSHI", ["BURGER"] = "BURGER", ["TACOS"] = "TACOS", ["DONUTS"] = "DONUTS", ["SNEAKERS"] = "SNEAKERS", ["GAMING"] = "GAMING", ["OUVERT"] = "OPEN",
	["Un café, s'il vous plaît !"] = "A coffee, please!", ["Il fait bon aujourd'hui."] = "Lovely weather today.", ["Tu as vu cette voiture ?"] = "Did you see that car?", ["Ha ha ha !"] = "Ha ha ha!", ["Et toi, le travail ?"] = "So, how's work?", ["On prend un dessert ?"] = "Shall we get dessert?",
	["Et voilà !"] = "Here you go!", ["Ça sera tout ?"] = "Will that be all?", ["J'arrive tout de suite !"] = "I'll be right there!", ["On est bien, ici."] = "It's nice here.", ["Regarde les pigeons !"] = "Look at the pigeons!", ["Mon petit-fils adore ce village."] = "My grandson loves this town.", ["Ah, le soleil..."] = "Ah, the sun...",
	["Tu viens au marché ?"] = "Coming to the market?", ["Non, c'est pas vrai ?!"] = "No way, really?!", ["Ha ha, trop drôle !"] = "Ha ha, so funny!", ["On se retrouve à 18 h ?"] = "Meet at 6?", ["Le village est animé !"] = "The town is lively!",
	["Elles sont belles, mes tomates !"] = "Get your lovely tomatoes!", ["Goûtez-moi ça !"] = "Taste this!", ["Un kilo, s'il vous plaît."] = "Two pounds, please.", ["C'est tout frais de ce matin !"] = "Fresh from this morning!", ["Merci, bonne journée !"] = "Thanks, have a nice day!",
	["Doucement, les enfants !"] = "Careful, kids!", ["Pas sur la route !"] = "Not on the road!", ["Encore cinq minutes !"] = "Five more minutes!", ["À toi !"] = "Your turn!", ["Ouais !"] = "Yeah!", ["Trop fort !"] = "Too good!", ["Passe !"] = "Pass!", ["But !!"] = "Goal!!", ["Attrape !"] = "Catch!", ["Trop bien !"] = "So cool!",
	["Elles ont soif, mes fleurs !"] = "My flowers are thirsty!", ["Bonjour, voisin !"] = "Hello, neighbor!", ["Quel beau temps !"] = "What nice weather!", ["Vous avez vu ce lavage ?"] = "Did you see that wash?", ["Moi, je veux la même !"] = "I want one like that!", ["Et les enfants, ça va ?"] = "How are the kids?", ["Bonne journée !"] = "Have a nice day!", ["Il paraît qu'il est doué."] = "I hear they're talented.",
	["Quelle vue !"] = "What a view!", ["On va se baigner ?"] = "Want to go for a swim?", ["Tu as vu ce garage ?"] = "Did you see that garage?", ["J'adore ce quartier."] = "I love this neighborhood.",
	["Salut !"] = "Hey!", ["Ça va ?"] = "How are you?", ["Oh, ça fait longtemps !"] = "Oh, long time no see!", ["Tu vas au marché ?"] = "Going to the market?", ["Bonjour bonjour !"] = "Hello hello!", ["Quelle belle journée !"] = "What a beautiful day!", ["Et la famille ?"] = "How's the family?", ["On s'appelle !"] = "Call me!", ["Ha ha, sacré toi !"] = "Ha ha, classic you!",
	["Oh, regarde cette mousse !"] = "Oh, look at that foam!", ["Ça brille !"] = "It's shining!", ["Il est doué, ce laveur !"] = "That washer is good!", ["J'aimerais la même voiture..."] = "I'd love a car like that...", ["C'est satisfaisant à regarder."] = "It's so satisfying to watch.", ["Je devrais laver la mienne."] = "I should wash mine.",
	["Bonjour !"] = "Hello!", ["Bon courage !"] = "Good luck!", ["Salut, le laveur !"] = "Hey there, washer!",
}

-- Les phrases à trous, de la plus précise à la plus générale
L.MODELES = {
	{ "Engager : {1}", "Hire: {1}" }, { "Il faut le garage niveau {1}", "Requires garage level {1}" }, { "{1} par minute", "{1} per minute" }, { "Prendre {1}", "Collect {1}" },
	{ "Remise à zéro dans {1} jours", "Resets in {1} days" }, { "Remise à zéro dans {1} jour", "Resets in {1} day" }, { "Remise à zéro dans {1} j {2} h", "Resets in {1}d {2}h" }, { "Remise à zéro dans {1} h", "Resets in {1}h" }, { "Modèles : {1}", "Models: {1}" }, { "Rares : {1}", "Rares: {1}" }, { "VOITURE RARE : {1}", "RARE CAR: {1}" }, { "payée x{1}", "pays x{1}" }, { "Album : {1}", "Album: {1}" }, { "{1} t'aide !", "{1} is helping you!" },
	{ "Prochain quartier : {1}, au niveau {2}. Plus la voiture est propre, plus tu gagnes d'XP et d'argent.", "Next district: {1}, at level {2}. The cleaner the car, the more XP and cash you earn." },
	{ "Je veux cette mousse : {1} !", "I want this foam: {1}!" }, { "Pour le rinçage, prenez la {1}.", "For the rinse, use the {1}." }, { "Rincer : {1}", "Rinse: {1}" },
	{ "Nouveau quartier : {1} !", "New district: {1}!" }, { "Prime de niveau : {1}", "Level bonus: {1}" }, { "À laver dès le niveau {1}", "Wash it from level {1}" },
	{ "Lave {1} voitures", "Wash {1} cars" }, { "Obtiens {1} fois 5 étoiles", "Get 5 stars {1} times" }, { "Parle à {1} clients", "Talk to {1} clients" }, { "Respecte {1} demandes de clients", "Fulfill {1} client requests" },
	{ "Travaille dans {1} lieux différents", "Work in {1} different places" }, { "Gagne {1} en lavant", "Earn {1} from washing" }, { "+{1} % d'argent par ami sur le serveur", "+{1}% cash per friend in your server" },
	{ "Amis ici : {1}", "Friends here: {1}" }, { "Amis : {1}", "Friends: {1}" }, { "Argent x2 : {1}", "2x Cash: {1}" }, { "{1} coffrets Prestige", "{1} Prestige kits" },
	{ "Coffrets {1} : bientôt en vente", "{1} kits: coming soon" }, { "acheter {1} coffrets : {2} Robux", "buy {1} kits: {2} Robux" }, { "acheter {1} coffrets (Robux)", "buy {1} kits (Robux)" },
	{ "{1} coffrets", "{1} kits" }, { "{1} coffret", "{1} kit" }, { "paye x{1}", "pays x{1}" }, { "{1} : TERMINÉ", "{1}: DONE" }, { "Raté : {1}", "Missed: {1}" },
	{ "Défi en cours : +{1} %", "Challenge on: +{1}%" }, { "J'accepte le défi !  (+{1} %)", "Take the challenge!  (+{1}%)" }, { "+{1} % de paye pour chaque", "+{1}% pay for each" },
	{ "Encore {1} avant ton premier achat", "{1} to go before your first upgrade" }, { "Il te manque {1}", "You need {1} more" }, { "Acheter : {1}", "Buy: {1}" }, { "Cadeau dans {1}", "Gift in {1}" }, { "Cadeau prêt !\n{1}", "Gift ready!\n{1}" }, { "Cadeau du jour {1}", "Daily gift {1}" },
	{ "NIVEAU {1} !", "LEVEL {1}!" }, { "NIVEAU {1} > {2}", "LEVEL {1} > {2}" }, { "NIVEAU {1}", "LEVEL {1}" }, { "Niveau {1}", "Level {1}" },
	{ "{1} voitures lavées", "{1} cars washed" }, { "Note moyenne : {1}", "Average rating: {1}" }, { "{1} lavages", "{1} washes" }, { "{1} lavage", "{1} wash" }, { "série {1}", "streak {1}" },
	{ "{1} x 5 étoiles  {2}", "{1} x 5 stars  {2}" }, { "1er sur {1}", "1st of {1}" }, { "2e sur {1}", "2nd of {1}" }, { "3e sur {1}", "3rd of {1}" }, { "{1}e sur {2}", "{1}th of {2}" }, { "{1} gagnés", "{1} earned" },
	{ "+{1} % d'XP", "+{1}% XP" }, { "+{1} % d'argent", "+{1}% cash" }, { "Pourboire +{1} %", "Tips +{1}%" }, { "Vitesse × {1}", "Speed × {1}" }, { "Zone de {1} cm", "{1} cm area" },
	{ "Avant : {1} %", "Front: {1}%" }, { "Arrière : {1} %", "Back: {1}%" }, { "{1} • à domicile", "{1} • at your door" },
	{ "« {1} »", "“{1}”" }, { "•  {1}", "•  {1}" }, { "[E] {1}", "[E] {1}" }, { "{1}  [{2}]", "{1}  [{2}]" }, { "{1} VIP", "{1} VIP" }, { "{1}  (x{2})", "{1}  (x{2})" },
	{ "{1} !", "{1}!" }, { "{1}  {2}/{3}", "{1}  {2}/{3}" }, { "{1} : {2}", "{1}: {2}" }, { "{1}. {2}", "{1}. {2}" }, { "{1} Robux", "{1} Robux" },
}

local modeles = {}
for i, m in L.MODELES do
	local motif = string.gsub(m[1], "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	modeles[i] = { "^" .. string.gsub(motif, "{%d}", "(.-)") .. "$", if rang then Langues.modeles[i][rang] else m[2] }
end

-- « 12 500 $ » devient « $12,500 » en anglais, « $12.500 » en espagnol et portugais, « 12.500 $ » en allemand et italien
local MILLE = if rang then "." else ","
local APRES = L.code == "de" or L.code == "it"
local function argent(s)
	local signe, chiffres = string.match(s, "^([%+%-]?)(%d[%d ]*) %$$")
	if signe then
		local n = string.gsub(chiffres, " ", MILLE)
		return if APRES then signe .. n .. " $" else signe .. "$" .. n
	end
	if string.match(s, "^%d+ %d%d%d$") or string.match(s, "^%d+ %d%d%d %d%d%d$") then return (string.gsub(s, " ", MILLE)) end
	local part = string.match(s, "^([%+%-]?%d+) %%$")
	return if part then part .. (if L.code == "de" then " %" else "%") else nil
end

local traduire
local function couper(s, separateur)
	local morceaux = string.split(s, separateur)
	for i, m in morceaux do morceaux[i] = traduire(m) end
	return table.concat(morceaux, separateur)
end

local cache, nb = {}, 0
L.manquants = {} -- les textes sans traduction (pour vérifier que rien n'est oublié)
local function chercher(s)
	if L.MOTS[s] then
		local autre = rang and Langues.mots[s]
		return if autre then autre[rang] else L.MOTS[s]
	end
	if string.find(s, "\n", 1, true) then return couper(s, "\n") end
	if string.find(s, "<", 1, true) then -- on garde les balises de couleur et de taille
		return (string.gsub(string.gsub(">" .. s .. "<", ">([^<>]+)<", function(m) return ">" .. traduire(m) .. "<" end), "^>(.*)<$", "%1"))
	end
	if string.find(s, "  •  ", 1, true) then return couper(s, "  •  ") end
	local prix = argent(s)
	if prix then return prix end
	if not string.find(s, "%a") then return s end
	for _, m in modeles do
		local trous = table.pack(string.match(s, m[1]))
		if trous[1] and trous[1] ~= "" then
			return (string.gsub(m[2], "{(%d)}", function(k) return traduire(trous[tonumber(k)]) end))
		end
	end
	L.manquants[s] = true
	return s
end
function traduire(s)
	local t = cache[s]
	if t then return t end
	if nb > 3000 then cache, nb = {}, 0 end
	t = chercher(s)
	cache[s] = t
	nb += 1
	return t
end

function L.t(s)
	return if L.code == "fr" then s else traduire(s)
end
L.traduire = traduire
return L
