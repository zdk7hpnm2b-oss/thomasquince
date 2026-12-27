--[[
	Langue (ModuleScript, dans ReplicatedStorage)

	Le jeu est écrit en français. Ce module traduit chaque texte affiché en
	ANGLAIS ou en ESPAGNOL (le script « Traduction » l'applique à tout l'écran,
	aux panneaux du mall et aux invites).

	• Langue.Actuelle()          : "fr", "en" ou "es"
	• Langue.T(texte, langue?)   : le texte traduit (inchangé si inconnu)
	• Langue.Source(objet)       : le texte FRANÇAIS d'origine d'un TextLabel
	                               (pour les scripts qui comparent un texte)

	Pour ajouter une phrase : une ligne { "français", "english", "español" }.
	Les %d / %s / %.1f sont des valeurs (nombres, noms) : on les garde dans le
	même ordre. Pour changer l'ordre, écrire {1}, {2}… à la place.
]]

local Players = game:GetService("Players")

local Langue = {}

local D: { { string } } = {
	-- MENU PRINCIPAL ------------------------------------------------------
	{ "JOUER", "PLAY", "JUGAR" },
	{ "Choisis ton mode", "Choose your mode", "Elige tu modo" },
	{ "ENTRAÎNEMENT", "TRAINING", "ENTRENAMIENTO" },
	{ "Drift libre", "Free drift", "Drift libre" },
	{ "EN LIGNE", "ONLINE", "EN LÍNEA" },
	{ "● EN LIGNE", "● ONLINE", "● EN LÍNEA" },
	{ "Police contre Fugitifs", "Police vs Runaways", "Policía contra Fugitivos" },
	{ "POLICE vs FUGITIFS", "POLICE vs RUNAWAYS", "POLICÍA vs FUGITIVOS" },
	{ "⚔️ 4 CONTRE 4 · de VRAIS joueurs !", "⚔️ 4 VS 4 · REAL players!", "⚔️ 4 CONTRA 4 · ¡jugadores REALES!" },
	{ "GO ▶", "GO ▶", "¡VAMOS! ▶" },
	{ "DRIFT BATTLE", "DRIFT BATTLE", "DRIFT BATTLE" },
	{ "1 minute, meilleur score", "1 minute, best score", "1 minuto, mejor puntuación" },
	{ "CHRONO", "TIME TRIAL", "CONTRARRELOJ" },
	{ "1 tour du mall + l'étage", "1 lap of the mall + upper floor", "1 vuelta al centro + la planta alta" },
	{ "RETOUR AU LOBBY", "BACK TO LOBBY", "VOLVER AL LOBBY" },
	{ "Change de mode ou personnalise ton kart", "Change mode or customize your kart", "Cambia de modo o personaliza tu kart" },
	{ "GARAGE", "GARAGE", "GARAJE" },
	{ "Personnalise ton kart", "Customize your kart", "Personaliza tu kart" },
	{ "ROUE DU JOUR", "DAILY WHEEL", "RULETA DEL DÍA" },
	{ "1 tour gratuit par jour", "1 free spin a day", "1 giro gratis al día" },
	{ "MAGASIN", "SHOP", "TIENDA" },
	{ "Karts, traînées, packs", "Karts, trails, packs", "Karts, estelas, packs" },
	{ "CLASSEMENT", "LEADERBOARD", "CLASIFICACIÓN" },
	{ "Top 10 de la semaine", "Top 10 of the week", "Top 10 de la semana" },
	{ "TUTO", "TUTORIAL", "TUTORIAL" },
	{ "Apprends à drifter", "Learn to drift", "Aprende a derrapar" },
	{ "EXCLUSIF", "EXCLUSIVE", "EXCLUSIVO" },
	{ "VOIR", "SEE", "VER" },
	{ "☰ MENU", "☰ MENU", "☰ MENÚ" },
	{ "Le plus grand mall de Dubaï", "The biggest mall in Dubai", "El centro comercial más grande de Dubái" },
	{ "💰 %d pièces", "💰 %d coins", "💰 %d monedas" },
	{ "%s💰 %d pièces  ·  Niveau %d", "%s💰 %d coins  ·  Level %d", "%s💰 %d monedas  ·  Nivel %d" },
	{ "👑 VIP  ·  ", "👑 VIP  ·  ", "👑 VIP  ·  " },
	{ "🔴 EN DIRECT · %s", "🔴 LIVE · %s", "🔴 EN DIRECTO · %s" },
	{ "🚓 Police du mall", "🚓 Mall police", "🚓 Policía del centro" },
	{ "QUITTER LA FILE", "LEAVE QUEUE", "SALIR DE LA COLA" },
	{ "Dans la file… (clique pour quitter)", "In queue… (click to leave)", "En la cola… (pulsa para salir)" },
	{ "✅ Tu es dans la file… (clique pour quitter)", "✅ You're in the queue… (click to leave)", "✅ Estás en la cola… (pulsa para salir)" },
	{ "☰ MENU · ✅ EN FILE", "☰ MENU · ✅ IN QUEUE", "☰ MENÚ · ✅ EN COLA" },
	{ "Tu as quitté la file d'attente.", "You left the queue.", "Has salido de la cola." },
	{ "🌐 Tu es dans la file pour Police contre Fugitifs !", "🌐 You're in the queue for Police vs Runaways!", "🌐 ¡Estás en la cola de Policía contra Fugitivos!" },
	{ "👥 %d joueur%s connecté%s · rejoins la prochaine manche", "👥 {1} player{2} online · join the next round", "👥 {1} jugador{2} conectado{3} · únete a la próxima ronda" },
	{ "🌐 Dans la file Police vs Fugitifs : %d/%d joueurs… la partie arrive !", "🌐 Police vs Runaways queue: %d/%d players… the match is coming!", "🌐 Cola Policía vs Fugitivos: %d/%d jugadores… ¡la partida llega!" },
	{ "🏠 LOBBY · Police vs Fugitifs : %d joueur(s) dans la file · ☰ MENU pour jouer", "🏠 LOBBY · Police vs Runaways: %d player(s) in queue · ☰ MENU to play", "🏠 LOBBY · Policía vs Fugitivos: %d jugador(es) en cola · ☰ MENÚ para jugar" },
	{ "Erreur de voyage", "Travel error", "Error de viaje" },
	{ "OK", "OK", "OK" },
	{ "🌐 LANGUE", "🌐 LANGUAGE", "🌐 IDIOMA" },

	-- CADEAUX -------------------------------------------------------------
	{ "CADEAUX", "GIFTS", "REGALOS" },
	{ "Cadeau gratuit", "Free gift", "Regalo gratis" },
	{ "Série du jour", "Daily streak", "Racha diaria" },
	{ "Inviter des amis", "Invite friends", "Invitar amigos" },
	{ "+%d pièces chacun", "+%d coins each", "+%d monedas cada uno" },
	{ "+%d % de pièces par ami", "+%d% coins per friend", "+%d % de monedas por amigo" },
	{ "%d ami%s ici : +%d % 💰", "%d friend%s here: +%d% 💰", "%d amigo%s aquí: +%d % 💰" },
	{ "👥 %d ami%s ici : +%d % de pièces !", "👥 %d friend%s here: +%d% coins!", "👥 ¡%d amigo%s aquí: +%d % de monedas!" },
	{ "Codes", "Codes", "Códigos" },
	{ "Entre un code cadeau", "Enter a gift code", "Introduce un código" },
	{ "🎟️ CODE CADEAU", "🎟️ GIFT CODE", "🎟️ CÓDIGO DE REGALO" },
	{ "Ton code ici", "Your code here", "Tu código aquí" },
	{ "❌ Ce code n'existe pas", "❌ This code doesn't exist", "❌ Este código no existe" },
	{ "⏳ Ce code a expiré", "⏳ This code has expired", "⏳ Este código ha caducado" },
	{ "✔ Tu as déjà utilisé ce code", "✔ You already used this code", "✔ Ya usaste este código" },
	{ "Réessaie dans un instant", "Try again in a moment", "Inténtalo de nuevo en un momento" },
	{ "🆕 GROSSE MISE À JOUR !", "🆕 BIG UPDATE!", "🆕 ¡GRAN ACTUALIZACIÓN!" },
	{ "SUPER !", "AWESOME!", "¡GENIAL!" },
	{ "🎟️ CODES CADEAUX : essaie le code DRIFT !", "🎟️ GIFT CODES: try the code DRIFT!", "🎟️ CÓDIGOS DE REGALO: ¡prueba el código DRIFT!" },
	{ "👥 +10 % de pièces par ami dans ton serveur", "👥 +10% coins per friend in your server", "👥 +10 % de monedas por amigo en tu servidor" },
	{ "🏆 Top 3 de la semaine : titre doré au-dessus de la tête", "🏆 Weekly top 3: golden title above your head", "🏆 Top 3 de la semana: título dorado sobre tu cabeza" },
	{ "🏅 Nouveaux badges à collectionner", "🏅 New badges to collect", "🏅 Nuevas insignias para coleccionar" },
	{ "✨ Nouvelles icônes partout dans le jeu", "✨ New icons all over the game", "✨ Nuevos iconos en todo el juego" },
	{ "Proposée une seule fois !", "Offered only once!", "¡Solo se ofrece una vez!" },
	{ "Drifte pour en gagner… ou prends tout de suite :", "Drift to earn more… or get it right now:", "Derrapa para ganar más… o consíguelo ya:" },
	{ "🎁 OFFRE DE BIENVENUE", "🎁 WELCOME OFFER", "🎁 OFERTA DE BIENVENIDA" },
	{ "NON MERCI", "NO THANKS", "NO, GRACIAS" },
	{ "PLUS TARD", "LATER", "MÁS TARDE" },
	{ "VOIR LES PACKS", "SEE PACKS", "VER PACKS" },
	{ "VOIR · %s", "VIEW · %s", "VER · %s" },
	{ "💰 IL TE MANQUE %d 💰", "💰 YOU NEED %d MORE 💰", "💰 TE FALTAN %d 💰" },
	{ "🥇 N°1 DE LA SEMAINE", "🥇 #1 OF THE WEEK", "🥇 N.º 1 DE LA SEMANA" },
	{ "🥈 N°2 DE LA SEMAINE", "🥈 #2 OF THE WEEK", "🥈 N.º 2 DE LA SEMANA" },
	{ "🥉 N°3 DE LA SEMAINE", "🥉 #3 OF THE WEEK", "🥉 N.º 3 DE LA SEMANA" },
	{ "M'avertir", "Notify me", "Avisarme" },
	{ "Ne rate aucune mise à jour", "Never miss an update", "No te pierdas ninguna novedad" },
	{ "Rejoins le groupe", "Join the group", "Únete al grupo" },
	{ "+%d 💰 une seule fois", "+%d 💰 one time only", "+%d 💰 una sola vez" },
	{ "← RETOUR", "← BACK", "← VOLVER" },
	{ "Après %d min de jeu", "After %d min of play", "Tras %d min de juego" },
	{ "✔ PRIS", "✔ CLAIMED", "✔ RECOGIDO" },
	{ "RÉCUPÉRER", "CLAIM", "RECOGER" },
	{ "SÉRIE · JOUR %d", "STREAK · DAY %d", "RACHA · DÍA %d" },
	{ "JOUR %d", "DAY %d", "DÍA %d" },
	{ "✔ Merci ! Tu seras averti", "✔ Thanks! You'll be notified", "✔ ¡Gracias! Te avisaremos" },
	{ "Pas disponible ici", "Not available here", "No disponible aquí" },
	{ "Prêt à récupérer !", "Ready to claim!", "¡Listo para recoger!" },
	{ "Prochain dans %s", "Next in %s", "Siguiente en %s" },
	{ "Tout récupéré, bravo !", "All claimed, well done!", "¡Todo recogido, bravo!" },
	{ "Jour %d · cadeau prêt !", "Day %d · gift ready!", "Día %d · ¡regalo listo!" },
	{ "Jour %d · reviens demain", "Day %d · come back tomorrow", "Día %d · vuelve mañana" },

	-- GARAGE --------------------------------------------------------------
	{ "PERSONNALISER", "CUSTOMIZE", "PERSONALIZAR" },
	{ "Karts", "Karts", "Karts" },
	{ "🔒 NIV %d", "🔒 LVL %d", "🔒 NIV %d" },
	{ "ACTUEL", "CURRENT", "ACTUAL" },
	{ "👀 Aperçu %s · clique encore pour l'acheter (%s)", "👀 Preview %s · click again to buy (%s)", "👀 Vista previa %s · pulsa otra vez para comprar (%s)" },
	{ "🔒 %s : débloqué au niveau %d (continue à drifter !)", "🔒 %s: unlocked at level %d (keep drifting!)", "🔒 %s: se desbloquea en el nivel %d (¡sigue derrapando!)" },
	{ "PEINTURE", "PAINT", "PINTURA" },
	{ "FINITIONS", "FINISHES", "ACABADOS" },
	{ "DÉCO", "DECOR", "DECO" },
	{ "⭐ OFFRES", "⭐ OFFERS", "⭐ OFERTAS" },
	{ "CARROSSERIE", "BODY", "CARROCERÍA" },
	{ "JANTES", "RIMS", "LLANTAS" },
	{ "SIÈGE", "SEAT", "ASIENTO" },
	{ "BANDES", "STRIPES", "FRANJAS" },
	{ "Acheter « %s » pour %d 💰 ? Clique encore pour confirmer", "Buy \"%s\" for %d 💰? Click again to confirm", "¿Comprar «%s» por %d 💰? Pulsa otra vez para confirmar" },
	{ "Aucun", "None", "Ninguno" },
	{ "AUCUN", "NONE", "NINGUNO" },
	{ "Aucune", "None", "Ninguna" },
	{ "AUCUNE", "NONE", "NINGUNA" },
	{ "Couleurs", "Colors", "Colores" },
	{ "COULEURS", "COLORS", "COLORES" },
	{ "Carrosserie", "Body", "Carrocería" },
	{ "🔒 Débloqué au niveau %d (continue à drifter !)", "🔒 Unlocked at level %d (keep drifting!)", "🔒 Se desbloquea en el nivel %d (¡sigue derrapando!)" },
	{ "Premium", "Premium", "Premium" },
	{ "PEINTURE PREMIUM", "PREMIUM PAINT", "PINTURA PREMIUM" },
	{ "✦ COULEURS EXCLUSIVES", "✦ EXCLUSIVE COLORS", "✦ COLORES EXCLUSIVOS" },
	{ "BANDES DE COURSE : OUI ✔", "RACING STRIPES: YES ✔", "FRANJAS DE CARRERA: SÍ ✔" },
	{ "BANDES DE COURSE : NON ✕", "RACING STRIPES: NO ✕", "FRANJAS DE CARRERA: NO ✕" },
	{ "FINITION DE LA PEINTURE", "PAINT FINISH", "ACABADO DE LA PINTURA" },
	{ "🔒 %s · NIV %d", "🔒 %s · LVL %d", "🔒 %s · NIV %d" },
	{ "Finition : %s", "Finish: %s", "Acabado: %s" },
	{ "(Une peinture premium a sa propre finition.)", "(A premium paint has its own finish.)", "(Una pintura premium tiene su propio acabado.)" },
	{ "NÉONS SOUS LE KART", "UNDER-KART NEONS", "NEONES BAJO EL KART" },
	{ "🌈 TRAÎNÉES (derrière ton kart)", "🌈 TRAILS (behind your kart)", "🌈 ESTELAS (detrás de tu kart)" },
	{ "Traînée : %s", "Trail: %s", "Estela: %s" },
	{ "Gagne-la à la 🎡 ROUE DU JOUR !", "Win it on the 🎡 DAILY WHEEL!", "¡Gánala en la 🎡 RULETA DEL DÍA!" },
	{ "AUTOCOLLANT", "STICKER", "PEGATINA" },
	{ "NUMÉRO", "NUMBER", "NÚMERO" },
	{ "⭐ OFFRES : clique pour ESSAYER sur ton kart", "⭐ OFFERS: click to TRY on your kart", "⭐ OFERTAS: pulsa para PROBAR en tu kart" },
	{ "Traînées", "Trails", "Estelas" },
	{ "TRAÎNÉES", "TRAILS", "ESTELAS" },
	{ "Offres", "Offers", "Ofertas" },
	{ "OFFRES", "OFFERS", "OFERTAS" },
	{ "✔ À TOI", "✔ YOURS", "✔ TUYO" },
	{ "ACHETER %s", "BUY %s", "COMPRAR %s" },
	{ "✔ %s : équipé !", "✔ %s: equipped!", "✔ %s: ¡equipado!" },
	{ "👀 Regarde ton kart ! Reclique pour acheter (%s)", "👀 Look at your kart! Click again to buy (%s)", "👀 ¡Mira tu kart! Pulsa otra vez para comprar (%s)" },
	{ "%s · clique encore pour acheter (%s)", "%s · click again to buy (%s)", "%s · pulsa otra vez para comprar (%s)" },
	{ "RÉINIT.", "RESET", "REINICIAR" },
	{ "ENREGISTRER", "SAVE", "GUARDAR" },
	{ "ROULER 🏁", "DRIVE 🏁", "CONDUCIR 🏁" },
	{ "Retour au look enregistré", "Back to the saved look", "Volver al estilo guardado" },
	{ "  ·  NIV %d", "  ·  LVL %d", "  ·  NIV %d" },
	{ "%s · look actuel", "%s · current look", "%s · estilo actual" },
	{ "(Les objets en aperçu non achetés ont été retirés)", "(Previewed items you didn't buy were removed)", "(Se quitaron los objetos de prueba no comprados)" },
	{ "✔ Kart enregistré !", "✔ Kart saved!", "✔ ¡Kart guardado!" },
	{ "★ GARAGE VIP ★", "★ VIP GARAGE ★", "★ GARAJE VIP ★" },
	{ "GARAGE VIP", "VIP GARAGE", "GARAJE VIP" },
	{ "Borne violette : E = personnaliser  ·  F = prendre ton kart", "Purple kiosk: E = customize  ·  F = take your kart", "Puesto morado: E = personalizar  ·  F = coger tu kart" },
	{ "🎨 PERSONNALISER (E)", "🎨 CUSTOMIZE (E)", "🎨 PERSONALIZAR (E)" },
	{ "Personnaliser mon kart", "Customize my kart", "Personalizar mi kart" },
	{ "Atelier", "Workshop", "Taller" },
	{ "Conduire", "Drive", "Conducir" },
	{ "Kart de %s", "%s's kart", "Kart de %s" },

	-- KARTS, COULEURS, OBJETS ------------------------------------------------
	{ "Kart Basique", "Basic Kart", "Kart Básico" },
	{ "Basique", "Basic", "Básico" },
	{ "Équilibré, parfait pour apprendre.", "Balanced, perfect for learning.", "Equilibrado, perfecto para aprender." },
	{ "Chariot Turbo", "Turbo Cart", "Carrito Turbo" },
	{ "Un caddie motorisé. Glisse énormément !", "A motorized shopping cart. Slides like crazy!", "Un carrito con motor. ¡Derrapa muchísimo!" },
	{ "Bolide Sport", "Sports Racer", "Bólido Sport" },
	{ "Rapide et précis, avec un aileron.", "Fast and precise, with a spoiler.", "Rápido y preciso, con alerón." },
	{ "Kart Pro Dubaï", "Dubai Pro Kart", "Kart Pro Dubái" },
	{ "Le kart des champions. Finitions dorées.", "The champions' kart. Golden finish.", "El kart de los campeones. Acabados dorados." },
	{ "Licorne Galaxie", "Galaxy Unicorn", "Unicornio Galaxia" },
	{ "ÉDITION EXCLUSIVE ✨ Arc-en-ciel animé, ailes néon, paillettes d'étoiles !", "EXCLUSIVE EDITION ✨ Animated rainbow, neon wings, star glitter!", "EDICIÓN EXCLUSIVA ✨ ¡Arcoíris animado, alas de neón, brillos de estrellas!" },
	{ "Rouge", "Red", "Rojo" },
	{ "Rose", "Pink", "Rosa" },
	{ "Bleu", "Blue", "Azul" },
	{ "Jaune", "Yellow", "Amarillo" },
	{ "Vert", "Green", "Verde" },
	{ "Violet", "Purple", "Morado" },
	{ "Blanc", "White", "Blanco" },
	{ "Noir", "Black", "Negro" },
	{ "Gris", "Gray", "Gris" },
	{ "Orange", "Orange", "Naranja" },
	{ "Cyan", "Cyan", "Cian" },
	{ "Turquoise", "Turquoise", "Turquesa" },
	{ "Bordeaux", "Burgundy", "Burdeos" },
	{ "Sable", "Sand", "Arena" },
	{ "Bleu nuit", "Midnight blue", "Azul noche" },
	{ "Vert menthe", "Mint green", "Verde menta" },
	{ "Chrome miroir", "Mirror chrome", "Cromo espejo" },
	{ "Or 24 carats", "24-carat gold", "Oro de 24 quilates" },
	{ "Arc-en-ciel", "Rainbow", "Arcoíris" },
	{ "Rouge bonbon", "Candy red", "Rojo caramelo" },
	{ "Cyan néon", "Neon cyan", "Cian neón" },
	{ "Vert toxique", "Toxic green", "Verde tóxico" },
	{ "Licorne pastel", "Pastel unicorn", "Unicornio pastel" },
	{ "Galaxie", "Galaxy", "Galaxia" },
	{ "Lave", "Lava", "Lava" },
	{ "Glace polaire", "Polar ice", "Hielo polar" },
	{ "Bonbon rose", "Pink candy", "Caramelo rosa" },
	{ "Métallisé", "Metallic", "Metalizado" },
	{ "Mat", "Matte", "Mate" },
	{ "Brillant", "Glossy", "Brillante" },
	{ "Nacré", "Pearl", "Nacarado" },
	{ "Carbone", "Carbon", "Carbono" },
	{ "Chrome", "Chrome", "Cromo" },
	{ "Feu", "Fire", "Fuego" },
	{ "Étoiles", "Stars", "Estrellas" },
	{ "Étoile", "Star", "Estrella" },
	{ "Éclair", "Lightning", "Rayo" },
	{ "Cœurs", "Hearts", "Corazones" },
	{ "Couronne", "Crown", "Corona" },
	{ "Lunettes", "Glasses", "Gafas" },
	{ "Chat", "Cat", "Gato" },
	{ "Diamant", "Diamond", "Diamante" },
	{ "Donut", "Donut", "Dónut" },
	{ "Or", "Gold", "Oro" },
	{ "OR", "GOLD", "ORO" },
	{ "ARGENT", "SILVER", "PLATA" },
	{ "BRONZE", "BRONZE", "BRONCE" },
	{ "✨ %s · EXCLUSIF", "✨ %s · EXCLUSIVE", "✨ %s · EXCLUSIVO" },
	{ "%s · EXCLUSIF", "%s · EXCLUSIVE", "%s · EXCLUSIVO" },
	{ "%s · NIVEAU %d", "%s · LEVEL %d", "%s · NIVEL %d" },

	-- MAGASIN -------------------------------------------------------------
	{ "🎄 NOËL", "🎄 CHRISTMAS", "🎄 NAVIDAD" },
	{ "NOËL", "CHRISTMAS", "NAVIDAD" },
	{ "Traîneau de Noël", "Christmas Sleigh", "Trineo de Navidad" },
	{ "🛷 Traîneau de Noël", "🛷 Christmas Sleigh", "🛷 Trineo de Navidad" },
	{ "ÉDITION NOËL 🎄 Patins dorés, clochettes et sac de cadeaux !", "CHRISTMAS EDITION 🎄 Golden runners, bells and a sack of gifts!", "EDICIÓN NAVIDAD 🎄 ¡Patines dorados, cascabeles y saco de regalos!" },
	{ "Patins dorés, clochettes et sac de cadeaux : le kart des fêtes !", "Golden runners, bells and a sack of gifts: the holiday kart!", "Patines dorados, cascabeles y saco de regalos: ¡el kart de las fiestas!" },
	{ "🎁 Pack Noël", "🎁 Christmas Pack", "🎁 Pack Navidad" },
	{ "Le Traîneau de Noël + la traînée Flocons + la tenue de Noël du pilote", "The Christmas Sleigh + the Snowflake trail + the driver's Christmas outfit", "El Trineo de Navidad + la estela Copos + el traje navideño del piloto" },
	{ "❄️ Traînée Flocons", "❄️ Snowflake trail", "❄️ Estela Copos" },
	{ "Flocons", "Snowflakes", "Copos" },
	{ "Des flocons de neige derrière ton kart", "Snowflakes behind your kart", "Copos de nieve detrás de tu kart" },
	{ "🎅 Tenue de Noël", "🎅 Christmas outfit", "🎅 Traje de Navidad" },
	{ "Bonnet et écharpe de Noël pour ton pilote", "Christmas hat and scarf for your driver", "Gorro y bufanda de Navidad para tu piloto" },
	{ "🦄 Kart Licorne Galaxie", "🦄 Galaxy Unicorn Kart", "🦄 Kart Unicornio Galaxia" },
	{ "Le kart EXCLUSIF : arc-en-ciel animé, ailes néon, paillettes !", "The EXCLUSIVE kart: animated rainbow, neon wings, glitter!", "El kart EXCLUSIVO: ¡arcoíris animado, alas de neón, brillos!" },
	{ "MEILLEURE OFFRE", "BEST DEAL", "MEJOR OFERTA" },
	{ "👑 Pass VIP", "👑 VIP Pass", "👑 Pase VIP" },
	{ "Pièces x2 À VIE + 2 tours de roue gratuits par jour + 👑 VIP", "x2 coins FOREVER + 2 free wheel spins a day + 👑 VIP", "Monedas x2 PARA SIEMPRE + 2 giros gratis al día + 👑 VIP" },
	{ "LÉGENDAIRE", "LEGENDARY", "LEGENDARIO" },
	{ "🏆 Méga pack Légende", "🏆 Mega Legend pack", "🏆 Mega pack Leyenda" },
	{ "10 000 💰 + Chrome miroir + Lave + traînée de Feu + 5 tours de roue", "10,000 💰 + Mirror chrome + Lava + Fire trail + 5 wheel spins", "10 000 💰 + Cromo espejo + Lava + estela de Fuego + 5 giros" },
	{ "PROMO", "SALE", "OFERTA" },
	{ "🎁 Pack de démarrage", "🎁 Starter pack", "🎁 Pack de inicio" },
	{ "1 000 💰 + la peinture Or 24 carats + 2 tours de roue", "1,000 💰 + 24-carat gold paint + 2 wheel spins", "1 000 💰 + pintura Oro de 24 quilates + 2 giros" },
	{ "🔥 Traînée de feu", "🔥 Fire trail", "🔥 Estela de fuego" },
	{ "Des flammes derrière ton kart", "Flames behind your kart", "Llamas detrás de tu kart" },
	{ "🌈 Traînée arc-en-ciel", "🌈 Rainbow trail", "🌈 Estela arcoíris" },
	{ "Un arc-en-ciel qui te suit partout", "A rainbow that follows you everywhere", "Un arcoíris que te sigue a todas partes" },
	{ "✨ Traînée d'étoiles", "✨ Star trail", "✨ Estela de estrellas" },
	{ "Une pluie d'étoiles dorées", "A shower of golden stars", "Una lluvia de estrellas doradas" },
	{ "⚡ Traînée éclair", "⚡ Lightning trail", "⚡ Estela rayo" },
	{ "Des étincelles électriques bleues", "Blue electric sparks", "Chispas eléctricas azules" },
	{ "💖 Traînée de cœurs", "💖 Heart trail", "💖 Estela de corazones" },
	{ "Des cœurs roses partout derrière toi", "Pink hearts everywhere behind you", "Corazones rosas detrás de ti" },
	{ "🌌 Traînée galaxie", "🌌 Galaxy trail", "🌌 Estela galaxia" },
	{ "Le cosmos derrière ton kart", "The cosmos behind your kart", "El cosmos detrás de tu kart" },
	{ "🎡 3 tours de roue", "🎡 3 wheel spins", "🎡 3 giros de ruleta" },
	{ "3 tours de la roue des cadeaux", "3 spins of the gift wheel", "3 giros de la ruleta de regalos" },
	{ "🎡 10 tours de roue", "🎡 10 wheel spins", "🎡 10 giros de ruleta" },
	{ "10 tours : le meilleur prix !", "10 spins: the best price!", "10 giros: ¡el mejor precio!" },
	{ "Pièces", "Coins", "Monedas" },
	{ "PIÈCES", "COINS", "MONEDAS" },
	{ "💰 1 500 pièces", "💰 1,500 coins", "💰 1 500 monedas" },
	{ "💰 7 500 pièces", "💰 7,500 coins", "💰 7 500 monedas" },
	{ "💰 30 000 pièces", "💰 30,000 coins", "💰 30 000 monedas" },
	{ "Le Chariot Turbo tout de suite !", "The Turbo Cart right away!", "¡El Carrito Turbo ya mismo!" },
	{ "POPULAIRE", "POPULAR", "POPULAR" },
	{ "Le Bolide Sport tout de suite !", "The Sports Racer right away!", "¡El Bólido Sport ya mismo!" },
	{ "+ DE VALEUR", "BEST VALUE", "+ VALOR" },
	{ "Le coffre géant : le Kart Pro Dubaï tout de suite !", "The giant chest: the Pro Dubai Kart right away!", "El cofre gigante: ¡el Kart Pro Dubái ya mismo!" },
	{ "ROUE", "WHEEL", "RULETA" },
	{ "APERÇU", "PREVIEW", "VISTA PREVIA" },
	{ "✔ ACHETÉ", "✔ BOUGHT", "✔ COMPRADO" },
	{ "✔ DÉJÀ À TOI", "✔ ALREADY YOURS", "✔ YA ES TUYO" },
	{ "ACHETER · %s", "BUY · %s", "COMPRAR · %s" },
	{ "✔ Tu l'as déjà !", "✔ You already have it!", "✔ ¡Ya lo tienes!" },
	{ "Tu l'as déjà !", "You already have it!", "¡Ya lo tienes!" },
	{ "Patiente un instant…", "Hang on a moment…", "Espera un momento…" },
	{ "Fenêtre d'achat Roblox ouverte…", "Roblox purchase window open…", "Ventana de compra de Roblox abierta…" },
	{ "Oups, réessaie !", "Oops, try again!", "¡Uy, inténtalo otra vez!" },
	{ "✔ Merci ! C'est à toi", "✔ Thanks! It's yours", "✔ ¡Gracias! Es tuyo" },
	{ "Achat annulé", "Purchase cancelled", "Compra cancelada" },
	{ "👀 Ton kart EN VRAI, avec l'objet : regarde-le drifter !", "👀 Your kart FOR REAL, with the item: watch it drift!", "👀 Tu kart DE VERDAD, con el objeto: ¡míralo derrapar!" },
	{ "PIÈCES x2 À VIE", "x2 COINS FOREVER", "MONEDAS x2 PARA SIEMPRE" },
	{ "+%d TOURS 🎡", "+%d SPINS 🎡", "+%d GIROS 🎡" },
	{ "Couleur inconnue.", "Unknown color.", "Color desconocido." },
	{ "Il te manque %d 💰 : drifte pour en gagner !", "You need %d more 💰: drift to earn some!", "Te faltan %d 💰: ¡derrapa para ganar más!" },
	{ "%s achetée ! -%d 💰", "%s bought! -%d 💰", "¡%s comprado! -%d 💰" },
	{ "Ce produit n'est pas encore en vente.", "This item isn't on sale yet.", "Este producto aún no está a la venta." },
	{ "Produit inconnu.", "Unknown item.", "Producto desconocido." },
	{ "Achat inconnu.", "Unknown purchase.", "Compra desconocida." },
	{ "%s débloqué !", "%s unlocked!", "¡%s desbloqueado!" },
	{ "(Test Studio : gratuit) %s", "(Studio test: free) %s", "(Prueba en Studio: gratis) %s" },
	{ "Profil pas encore chargé…", "Profile not loaded yet…", "Perfil aún no cargado…" },

	-- ROUE DU JOUR --------------------------------------------------------
	{ "TOURNER", "SPIN", "GIRAR" },
	{ "Chances : %s", "Odds: %s", "Probabilidades: %s" },
	{ "🛒 Acheter des tours en plus", "🛒 Buy extra spins", "🛒 Comprar más giros" },
	{ "🎁 %d tour%s GRATUIT aujourd'hui%s", "🎁 {1} FREE spin{2} today{3}", "🎁 {1} giro{2} GRATIS hoy{3}" },
	{ "🎁 %d tour%s GRATUIT%s aujourd'hui%s", "🎁 {1} FREE spin{2} today{4}", "🎁 {1} giro{2} GRATIS hoy{4}" },
	{ " + %d achetés", " + %d bought", " + %d comprados" },
	{ " + %d acheté", " + %d bought", " + %d comprado" },
	{ "🎡 %d tours en réserve", "🎡 %d spins saved", "🎡 %d giros guardados" },
	{ "🎡 %d tour en réserve", "🎡 %d spin saved", "🎡 %d giro guardado" },
	{ " + %d acheté(s)", " + %d bought", " + %d comprado(s)" },
	{ "🎡 %d tour(s) en réserve", "🎡 %d spin(s) saved", "🎡 %d giro(s) guardado(s)" },
	{ "⏳ Prochain tour gratuit dans %dh %02dmin", "⏳ Next free spin in %dh %02dmin", "⏳ Próximo giro gratis en %dh %02dmin" },
	{ "Plus de tour : reviens demain ou achète des tours !", "No spins left: come back tomorrow or buy spins!", "Sin giros: ¡vuelve mañana o compra giros!" },
	{ "%d tour%s 🎡", "%d spin%s 🎡", "%d giro%s 🎡" },
	{ "COULEUR 🎨", "COLOR 🎨", "COLOR 🎨" },
	{ "TRAÎNÉE ✨", "TRAIL ✨", "ESTELA ✨" },
	{ "🦄 JACKPOT", "🦄 JACKPOT", "🦄 PREMIO GORDO" },
	{ "Nouvelle couleur : %s 🎨", "New color: %s 🎨", "Nuevo color: %s 🎨" },
	{ " (tu as déjà toutes les couleurs)", " (you already have every color)", " (ya tienes todos los colores)" },
	{ "Traînée %s débloquée ! ✨", "%s trail unlocked! ✨", "¡Estela %s desbloqueada! ✨" },
	{ " (tu as déjà toutes les traînées)", " (you already have every trail)", " (ya tienes todas las estelas)" },
	{ "🦄 JACKPOT ! Le kart Licorne Galaxie est à toi !", "🦄 JACKPOT! The Galaxy Unicorn kart is yours!", "🦄 ¡PREMIO GORDO! ¡El kart Unicornio Galaxia es tuyo!" },
	{ "La roue tourne encore !", "The wheel is still spinning!", "¡La ruleta sigue girando!" },
	{ "Plus de tour aujourd'hui : reviens demain, ou achète des tours au magasin !", "No more spins today: come back tomorrow, or buy spins in the shop!", "No quedan giros hoy: ¡vuelve mañana o compra giros en la tienda!" },

	-- HUD DE CONDUITE -------------------------------------------------------
	{ "Maj : drift  ·  V : caméra  ·  R : redresser  ·  P : tournage  ·  MENU en haut à droite", "Shift: drift  ·  V: camera  ·  R: flip  ·  P: film mode  ·  MENU top right", "Mayús: drift  ·  V: cámara  ·  R: enderezar  ·  P: rodaje  ·  MENÚ arriba a la derecha" },
	{ "Maj : drift  ·  V : caméra  ·  R : redresser  ·  P : tournage", "Shift: drift  ·  V: camera  ·  R: flip  ·  P: film mode", "Mayús: drift  ·  V: cámara  ·  R: enderezar  ·  P: rodaje" },
	{ "SCORE  %d", "SCORE  %d", "PUNTOS  %d" },
	{ "RECORD  %d", "BEST  %d", "RÉCORD  %d" },
	{ "NIV. %d", "LVL %d", "NIV. %d" },
	{ "NIVEAU MAX !", "MAX LEVEL!", "¡NIVEL MÁX.!" },
	{ "NIVEAU %d ! 🎉", "LEVEL %d! 🎉", "¡NIVEL %d! 🎉" },
	{ "Nouveautés au GARAGE VIP !", "New stuff at the VIP GARAGE!", "¡Novedades en el GARAJE VIP!" },
	{ "PETIT DRIFT", "SMALL DRIFT", "DRIFT PEQUEÑO" },
	{ "JOLI DRIFT", "NICE DRIFT", "BUEN DRIFT" },
	{ "SUPER DRIFT", "GREAT DRIFT", "SÚPER DRIFT" },
	{ "SUPER DRIFT !", "GREAT DRIFT!", "¡SÚPER DRIFT!" },
	{ "DRIFT DE LÉGENDE", "LEGENDARY DRIFT", "DRIFT DE LEYENDA" },
	{ "🚨 BOOST D'ÉVASION x%.1f !", "🚨 ESCAPE BOOST x%.1f!", "🚨 ¡BOOST DE FUGA x%.1f!" },
	{ "BOOST x%.1f %s", "BOOST x%.1f %s", "BOOST x%.1f %s" },
	{ "OUPS ! DRIFT PERDU  -%d", "OOPS! DRIFT LOST  -%d", "¡UY! DRIFT PERDIDO  -%d" },
	{ "LA FONTAINE", "THE FOUNTAIN", "LA FUENTE" },
	{ "L'AQUARIUM GÉANT", "THE GIANT AQUARIUM", "EL ACUARIO GIGANTE" },
	{ "LES BOUTIQUES", "THE SHOPS", "LAS TIENDAS" },
	{ "LE FOOD COURT", "THE FOOD COURT", "LA ZONA DE COMIDA" },
	{ "LES SOLDES", "THE SALES", "LAS REBAJAS" },
	{ "*CAMÉRA GOPRO* 🎥", "*GOPRO CAM* 🎥", "*CÁMARA GOPRO* 🎥" },
	{ "*VUE ARRIÈRE* 🎥", "*REAR VIEW* 🎥", "*VISTA TRASERA* 🎥" },
	{ "MODE NUIT 🌙", "NIGHT MODE 🌙", "MODO NOCHE 🌙" },
	{ "MODE JOUR ☀️", "DAY MODE ☀️", "MODO DÍA ☀️" },
	{ "🏎️ CONDUIRE  (F)", "🏎️ DRIVE  (F)", "🏎️ CONDUCIR  (F)" },
	{ "★ EN PLACE SUR LA LIGNE ! ★", "★ ON THE START LINE! ★", "★ ¡EN LA LÍNEA DE SALIDA! ★" },
	{ "%s · c'est parti !", "%s · let's go!", "%s · ¡vamos!" },
	{ "PARTEZ ! 🏁", "GO! 🏁", "¡YA! 🏁" },
	{ "🚓 DÉPART DANS %d", "🚓 START IN %d", "🚓 SALIDA EN %d" },
	{ "🚓 GO ! ATTRAPE-LES !", "🚓 GO! CATCH THEM!", "🚓 ¡YA! ¡ATRÁPALOS!" },
	{ "  💧 BONUS EAU", "  💧 WATER BONUS", "  💧 BONUS AGUA" },
	{ "%d TR/MIN", "%d RPM", "%d RPM" },
	{ "1500 TR/MIN", "1500 RPM", "1500 RPM" },
	{ "MOUILLÉ", "WET", "MOJADO" },
	{ "SEC", "DRY", "SECO" },
	{ "BOOST !", "BOOST!", "¡BOOST!" },
	{ "⚠ KART BLOQUÉ : %s · appuie sur R", "⚠ KART STUCK: %s · press R", "⚠ KART ATASCADO: %s · pulsa R" },
	{ "⚠ KART BLOQUÉ : %s · touche COINCÉ ?", "⚠ KART STUCK: %s · tap STUCK?", "⚠ KART ATASCADO: %s · toca ¿ATASCADO?" },
	{ "le kart est bloqué (ancré)", "the kart is locked (anchored)", "el kart está bloqueado (anclado)" },
	{ "le kart ne touche pas le sol", "the kart isn't touching the ground", "el kart no toca el suelo" },
	{ "le serveur n'a pas donné le contrôle du kart", "the server didn't give kart control", "el servidor no dio el control del kart" },
	{ "obstacle devant le kart ?", "obstacle in front of the kart?", "¿obstáculo delante del kart?" },
	{ "🎬 MODE TOURNAGE · C : plan suivant · B : effets · X : caméra fixe ici · P : quitter", "🎬 FILM MODE · C: next shot · B: effects · X: fixed camera here · P: exit", "🎬 MODO RODAJE · C: siguiente plano · B: efectos · X: cámara fija aquí · P: salir" },
	{ "🚨 POLICE !", "🚨 POLICE!", "🚨 ¡POLICÍA!" },
	{ "🎬 POURSUITE", "🎬 CHASE", "🎬 PERSECUCIÓN" },
	{ "🎬 RAS DU SOL", "🎬 LOW ANGLE", "🎬 A RAS DE SUELO" },
	{ "🎬 CÔTÉ", "🎬 SIDE", "🎬 LATERAL" },
	{ "🎬 FACE", "🎬 FRONT", "🎬 FRONTAL" },
	{ "🎬 DRONE", "🎬 DRONE", "🎬 DRON" },
	{ "🎬 FIXE", "🎬 FIXED", "🎬 FIJA" },
	{ "🎬 ORBITE", "🎬 ORBIT", "🎬 ÓRBITA" },
	{ "✨ EFFETS CINÉMA : OUI", "✨ CINEMA EFFECTS: ON", "✨ EFECTOS CINE: SÍ" },
	{ "✨ EFFETS CINÉMA : NON", "✨ CINEMA EFFECTS: OFF", "✨ EFECTOS CINE: NO" },
	{ "+%d XP", "+%d XP", "+%d XP" },
	{ " (VIP x2)", " (VIP x2)", " (VIP x2)" },
	{ "👥 TU JOUES AVEC TON AMI ! +%d 💰", "👥 YOU'RE PLAYING WITH YOUR FRIEND! +%d 💰", "👥 ¡JUEGAS CON TU AMIGO! +%d 💰" },

	-- CHRONO / CLASSEMENT ---------------------------------------------------
	{ "🏁 COURSE TERMINÉE", "🏁 RACE FINISHED", "🏁 CARRERA TERMINADA" },
	{ "%s MÉDAILLE %s  +%d 💰", "%s %s MEDAL  +%d 💰", "%s MEDALLA DE %s  +%d 💰" },
	{ "Pas de médaille… réessaie !", "No medal… try again!", "Sin medalla… ¡inténtalo otra vez!" },
	{ "Tour %d : %s%s", "Lap %d: %s%s", "Vuelta %d: %s%s" },
	{ "Objectifs : %s", "Targets: %s", "Objetivos: %s" },
	{ "Record : %s", "Record: %s", "Récord: %s" },
	{ "Pas encore de record", "No record yet", "Aún sin récord" },
	{ "Meilleur : —", "Best: —", "Mejor: —" },
	{ "Meilleur : %s", "Best: %s", "Mejor: %s" },
	{ "PRÊT ?", "READY?", "¿LISTO?" },
	{ "TOUR %d/%d", "LAP %d/%d", "VUELTA %d/%d" },
	{ "PORTE %d/%d", "GATE %d/%d", "PUERTA %d/%d" },
	{ "TOUR %d · %s%s", "LAP %d · %s%s", "VUELTA %d · %s%s" },
	{ "  🏆 RECORD !", "  🏆 RECORD!", "  🏆 ¡RÉCORD!" },
	{ "SEMAINE · DRIFT BATTLE", "WEEK · DRIFT BATTLE", "SEMANA · DRIFT BATTLE" },
	{ "CHRONO · MEILLEUR TOUR", "TIME TRIAL · BEST LAP", "CONTRARRELOJ · MEJOR VUELTA" },
	{ "Chargement…", "Loading…", "Cargando…" },
	{ "🏆 1er %s 💰 · 2e %s · 3e %s · 4e à 10e %s  —  fin dans %dj %dh", "🏆 1st %s 💰 · 2nd %s · 3rd %s · 4th–10th %s  —  ends in %dd %dh", "🏆 1.º %s 💰 · 2.º %s · 3.º %s · 4.º a 10.º %s  —  termina en %dd %dh" },
	{ "Ton meilleur score de la semaine : %d pts", "Your best score this week: %d pts", "Tu mejor puntuación de la semana: %d pts" },
	{ "Les meilleurs tours de tous les joueurs", "The best laps of all players", "Las mejores vueltas de todos los jugadores" },
	{ "Ton meilleur tour : %s", "Your best lap: %s", "Tu mejor vuelta: %s" },
	{ "Fais une course CHRONO pour entrer dans le classement !", "Do a TIME TRIAL race to get on the leaderboard!", "¡Haz una carrera CONTRARRELOJ para entrar en la clasificación!" },
	{ "Personne pour l'instant… sois le premier !", "Nobody yet… be the first!", "Nadie todavía… ¡sé el primero!" },
	{ "%d pts", "%d pts", "%d pts" },
	{ "🏆 %de DE LA SEMAINE ! +%d 💰", "🏆 #%d OF THE WEEK! +%d 💰", "🏆 ¡%d.º DE LA SEMANA! +%d 💰" },
	{ "🏆 CLASSEMENT MONDIAL · DRIFT BATTLE", "🏆 WORLD LEADERBOARD · DRIFT BATTLE", "🏆 CLASIFICACIÓN MUNDIAL · DRIFT BATTLE" },
	{ "Tu es %der ! · ton record : %d pts", "You're #%d! · your record: %d pts", "¡Eres %d.º! · tu récord: %d pts" },
	{ "Tu es %de ! · ton record : %d pts", "You're #%d! · your record: %d pts", "¡Eres %d.º! · tu récord: %d pts" },
	{ "%s %d. %s   ·   %d pts   ·   meilleur drift %d", "%s %d. %s   ·   %d pts   ·   best drift %d", "%s %d. %s   ·   %d pts   ·   mejor drift %d" },

	-- PARTIE EN LIGNE ---------------------------------------------------------
	{ "🚓 POLICE  vs  FUGITIFS 🏃", "🚓 POLICE  vs  RUNAWAYS 🏃", "🚓 POLICÍA  vs  FUGITIVOS 🏃" },
	{ "Le tirage au sort décide de ton équipe. Les fugitifs partent au sud, la police au nord !", "A random draw picks your team. Runaways start in the south, police in the north!", "El sorteo decide tu equipo. ¡Los fugitivos salen por el sur, la policía por el norte!" },
	{ "Joueurs : %s", "Players: %s", "Jugadores: %s" },
	{ "  (+%d bot de test 🤖)", "  (+%d test bot 🤖)", "  (+%d bot de prueba 🤖)" },
	{ "RÉAPPARAÎTRE", "RESPAWN", "REAPARECER" },
	{ "Gratuit", "Free", "Gratis" },
	{ "VENGEANCE", "REVENGE", "VENGANZA" },
	{ "%s T'A EU !", "%s GOT YOU!", "¡%s TE ATRAPÓ!" },
	{ "%s · %s perd une vie !", "%s · %s loses a life!", "%s · ¡%s pierde una vida!" },
	{ "Il te reste %d vie%s · choisis (%d s)", "Lives left: {1} · choose ({3} s)", "Vidas restantes: {1} · elige ({3} s)" },
	{ "Gratuit · retour en piste", "Free · back on track", "Gratis · vuelta a la pista" },
	{ "📡 Le radar de la police vous a repérés ! Bouge !", "📡 The police radar spotted you! Move!", "📡 ¡El radar de la policía os ha visto! ¡Muévete!" },
	{ "📡 RADAR : les fugitifs sont visibles à travers les murs !", "📡 RADAR: runaways are visible through walls!", "📡 RADAR: ¡los fugitivos se ven a través de las paredes!" },
	{ "👀 SPECTATEUR · en attente…", "👀 SPECTATOR · waiting…", "👀 ESPECTADOR · esperando…" },
	{ "✅ Prêt ! En attente de joueurs (%d/%d prêts)", "✅ Ready! Waiting for players (%d/%d ready)", "✅ ¡Listo! Esperando jugadores (%d/%d listos)" },
	{ "🏁 ENTRAÎNEMENT · Police vs Fugitifs : %d/%d dans la file · ☰ MENU pour jouer en ligne", "🏁 TRAINING · Police vs Runaways: %d/%d in queue · ☰ MENU to play online", "🏁 ENTRENAMIENTO · Policía vs Fugitivos: %d/%d en cola · ☰ MENÚ para jugar en línea" },
	{ "🔥 Départ dans %d s", "🔥 Start in %d s", "🔥 Salida en %d s" },
	{ "🎲 Tirage au sort dans %d s", "🎲 Team draw in %d s", "🎲 Sorteo en %d s" },
	{ "🔥 DRIFT BATTLE 🔥", "🔥 DRIFT BATTLE 🔥", "🔥 DRIFT BATTLE 🔥" },
	{ "1 minute pour faire le plus de points de drift. Les plus longs drifts rapportent le plus !", "1 minute to score as many drift points as you can. The longest drifts score the most!", "1 minuto para hacer el máximo de puntos de drift. ¡Los drifts más largos dan más puntos!" },
	{ "🔥 DRIFT BATTLE · départ dans %d s", "🔥 DRIFT BATTLE · start in %d s", "🔥 DRIFT BATTLE · salida en %d s" },
	{ "🚓 POLICE vs FUGITIFS 🏃 · tirage au sort dans %d s", "🚓 POLICE vs RUNAWAYS 🏃 · team draw in %d s", "🚓 POLICÍA vs FUGITIVOS 🏃 · sorteo en %d s" },
	{ "🌐 Une partie en ligne commence dans %d s · ☰ MENU > JOUER EN LIGNE pour la rejoindre", "🌐 An online match starts in %d s · ☰ MENU > PLAY ONLINE to join", "🌐 Una partida en línea empieza en %d s · ☰ MENÚ > JUGAR EN LÍNEA para unirte" },
	{ " · 🤖 + bot de test", " · 🤖 + test bot", " · 🤖 + bot de prueba" },
	{ "🔥 DRIFT BATTLE · %s   ·   %d pts   ·   record %d", "🔥 DRIFT BATTLE · %s   ·   %d pts   ·   record %d", "🔥 DRIFT BATTLE · %s   ·   %d pts   ·   récord %d" },
	{ "⏱ %s   ·   🏃 %d/%d fugitifs libres", "⏱ %s   ·   🏃 %d/%d runaways free", "⏱ %s   ·   🏃 %d/%d fugitivos libres" },
	{ "TIRAGE AU SORT...", "TEAM DRAW...", "SORTEO..." },
	{ "🚓 POLICE", "🚓 POLICE", "🚓 POLICÍA" },
	{ "🏃 FUGITIF", "🏃 RUNAWAY", "🏃 FUGITIVO" },
	{ "TU ES POLICIER ! (%d policier%s contre %d fugitif%s)", "YOU'RE A COP! ({1} cop{2} vs {3} runaway{4})", "¡ERES POLICÍA! ({1} policía{2} contra {3} fugitivo{4})" },
	{ "Attrape TOUS les fugitifs avant la fin du temps ! Fonce sur leur kart pour les arrêter.", "Catch ALL the runaways before time runs out! Ram their kart to arrest them.", "¡Atrapa a TODOS los fugitivos antes de que acabe el tiempo! Choca con su kart para arrestarlos." },
	{ "TU ES FUGITIF ! (%d fugitif%s contre %d policier%s)", "YOU'RE A RUNAWAY! ({1} runaway{2} vs {3} cop{4})", "¡ERES FUGITIVO! ({1} fugitivo{2} contra {3} policía{4})" },
	{ "Échappe à la police jusqu'à la fin du temps ! Ne te laisse pas coller par un kart de police.", "Escape the police until time runs out! Don't let a police kart touch you.", "¡Escapa de la policía hasta que acabe el tiempo! Que no te toque un kart de policía." },
	{ "DÉFI SOLO", "SOLO CHALLENGE", "DESAFÍO EN SOLITARIO" },
	{ "🔥 DRIFT BATTLE", "🔥 DRIFT BATTLE", "🔥 DRIFT BATTLE" },
	{ "%d secondes pour faire le plus de points de drift !", "%d seconds to score as many drift points as you can!", "¡%d segundos para hacer el máximo de puntos de drift!" },
	{ "🏆 NOUVEAU RECORD !", "🏆 NEW RECORD!", "🏆 ¡NUEVO RÉCORD!" },
	{ "Ton record : %d pts", "Your record: %d pts", "Tu récord: %d pts" },
	{ "🔥 %d POINTS", "🔥 %d POINTS", "🔥 %d PUNTOS" },
	{ "Meilleur drift : %d", "Best drift: %d", "Mejor drift: %d" },
	{ "🚔 %s a arrêté %s !", "🚔 %s arrested %s!", "🚔 ¡%s ha arrestado a %s!" },
	{ "⚡ VENGEANCE ! %s se venge de %s !", "⚡ REVENGE! %s gets back at %s!", "⚡ ¡VENGANZA! ¡%s se venga de %s!" },
	{ "💀 ÉLIMINÉ PAR %s", "💀 ELIMINATED BY %s", "💀 ELIMINADO POR %s" },
	{ "LA POLICE", "THE POLICE", "LA POLICÍA" },
	{ "PLUS DE VIES !", "NO LIVES LEFT!", "¡SIN VIDAS!" },
	{ "Tu regardes la fin de la manche en spectateur. Courage à ton équipe !", "You're spectating the end of the round. Go team!", "Ves el final de la ronda como espectador. ¡Ánimo a tu equipo!" },
	{ "🏆 VICTOIRE ! +%d XP", "🏆 VICTORY! +%d XP", "🏆 ¡VICTORIA! +%d XP" },
	{ "Dommage... la prochaine sera la bonne !", "Too bad... you'll get the next one!", "Lástima... ¡la próxima será la buena!" },
	{ "🚓 LA POLICE GAGNE !", "🚓 THE POLICE WIN!", "🚓 ¡GANA LA POLICÍA!" },
	{ "🏃 LES FUGITIFS GAGNENT !", "🏃 THE RUNAWAYS WIN!", "🏃 ¡GANAN LOS FUGITIVOS!" },
	{ "Tous les fugitifs ont été arrêtés.", "All the runaways were arrested.", "Todos los fugitivos han sido arrestados." },
	{ "Au moins un fugitif a échappé à la police !", "At least one runaway escaped the police!", "¡Al menos un fugitivo escapó de la policía!" },
	{ "👑 ROI DU DRIFT : %s", "👑 DRIFT KING: %s", "👑 REY DEL DRIFT: %s" },
	{ "🏆 CLASSEMENT DES DRIFTS", "🏆 DRIFT RANKING", "🏆 CLASIFICACIÓN DE DRIFTS" },
	{ "💀 %s n'a plus de vies !", "💀 %s is out of lives!", "💀 ¡%s no tiene más vidas!" },
	{ "🏃 Les fugitifs ont %d secondes d'avance !", "🏃 The runaways have a %d-second head start!", "🏃 ¡Los fugitivos tienen %d segundos de ventaja!" },
	{ "🚓 La police est lancée !", "🚓 The police are on the move!", "🚓 ¡La policía ha salido!" },
	{ "Impossible de rejoindre la partie. Réessaie !", "Couldn't join the match. Try again!", "No se pudo unir a la partida. ¡Inténtalo otra vez!" },
	{ "Le voyage a échoué. Réessaie !", "The trip failed. Try again!", "El viaje falló. ¡Inténtalo otra vez!" },
	{ "Retour au lobby…", "Back to the lobby…", "Volviendo al lobby…" },
	{ "Direction l'entraînement…", "Heading to training…", "Rumbo al entrenamiento…" },
	{ "Direction le Drift Battle…", "Heading to Drift Battle…", "Rumbo al Drift Battle…" },
	{ "Recherche d'une partie en ligne…", "Looking for an online match…", "Buscando una partida en línea…" },
	{ "🚓 Partie trouvée ! %d joueur%s, c'est parti…", "🚓 Match found! %d player%s, here we go…", "🚓 ¡Partida encontrada! {1} jugador{2}, vamos…" },
	{ "Impossible de créer la partie. Réessaie !", "Couldn't create the match. Try again!", "No se pudo crear la partida. ¡Inténtalo otra vez!" },
	{ "👑 VIP", "👑 VIP", "👑 VIP" },
	{ "🔥 ROI DU DRIFT", "🔥 DRIFT KING", "🔥 REY DEL DRIFT" },
	{ "⭐ PILOTE PRO", "⭐ PRO DRIVER", "⭐ PILOTO PRO" },
	{ "PILOTE", "DRIVER", "PILOTO" },
	{ "POLICE", "POLICE", "POLICÍA" },
	{ "STOP ✋", "STOP ✋", "ALTO ✋" },

	-- SÉCURITÉ DU MALL ------------------------------------------------------
	{ "  SÉCURITÉ À TES TROUSSES !", "  SECURITY IS ON YOUR TAIL!", "  ¡LA SEGURIDAD TE PERSIGUE!" },
	{ "🚔 ATTRAPÉ !", "🚔 BUSTED!", "🚔 ¡ATRAPADO!" },
	{ "par %s", "by %s", "por %s" },
	{ "La sécurité du mall t'a eu…", "Mall security got you…", "La seguridad del centro te atrapó…" },
	{ "🚨 LA SÉCURITÉ T'A REPÉRÉ ! 🚨", "🚨 SECURITY SPOTTED YOU! 🚨", "🚨 ¡LA SEGURIDAD TE HA VISTO! 🚨" },
	{ "RENFORTS EN APPROCHE !", "BACKUP INCOMING!", "¡REFUERZOS EN CAMINO!" },
	{ "TU AS SEMÉ LA SÉCURITÉ ! 😎  +%d XP", "YOU LOST SECURITY! 😎  +%d XP", "¡TE HAS LIBRADO DE LA SEGURIDAD! 😎  +%d XP" },
	{ "LE GARDE A GLISSÉ ! 😂  +%d XP", "THE GUARD SLIPPED! 😂  +%d XP", "¡EL GUARDIA SE RESBALÓ! 😂  +%d XP" },

	-- TUTO ----------------------------------------------------------------
	{ "Passer le tuto ✕", "Skip tutorial ✕", "Saltar tutorial ✕" },
	{ "📖 TUTO · EN PISTE !", "📖 TUTORIAL · ON TRACK!", "📖 TUTORIAL · ¡A LA PISTA!" },
	{ "ACCÉLÈRE ET TOURNE", "ACCELERATE AND TURN", "ACELERA Y GIRA" },
	{ "Joystick : vers le haut pour accélérer, à gauche / à droite pour tourner", "Joystick: up to accelerate, left / right to turn", "Joystick: arriba para acelerar, izquierda / derecha para girar" },
	{ "Touche le joystick : le kart accélère tout seul ⚡ Gauche / droite pour tourner, vers le bas pour freiner", "Touch the joystick: the kart speeds up by itself ⚡ Left / right to turn, down to brake", "Toca el joystick: el kart acelera solo ⚡ Izquierda / derecha para girar, abajo para frenar" },
	{ "⚡ AUTO", "⚡ AUTO", "⚡ AUTO" },
	{ "🕹️ MANUEL", "🕹️ MANUAL", "🕹️ MANUAL" },
	{ "⚡ ACCÉLÉRATION AUTO", "⚡ AUTO ACCELERATION", "⚡ ACELERACIÓN AUTO" },
	{ "🕹️ JOYSTICK : VERS LE HAUT POUR ACCÉLÉRER", "🕹️ JOYSTICK: UP TO ACCELERATE", "🕹️ JOYSTICK: ARRIBA PARA ACELERAR" },
	{ "Z pour accélérer (S pour freiner), Q et D pour tourner", "W to accelerate (S to brake), A and D to turn", "W para acelerar (S para frenar), A y D para girar" },
	{ "DRIFTE !", "DRIFT!", "¡DERRAPA!" },
	{ "Bouton DRIFT + tourne : atteins %d points ⭐", "DRIFT button + turn: reach %d points ⭐", "Botón DRIFT + gira: llega a %d puntos ⭐" },
	{ "Maintiens SHIFT en tournant : atteins %d points ⭐", "Hold SHIFT while turning: reach %d points ⭐", "Mantén SHIFT mientras giras: llega a %d puntos ⭐" },
	{ "BOOST ! 🔥", "BOOST! 🔥", "¡BOOST! 🔥" },
	{ "Lâche le drift : tes étoiles se transforment en BOOST de vitesse", "Release the drift: your stars turn into a speed BOOST", "Suelta el drift: tus estrellas se convierten en un BOOST de velocidad" },
	{ "TUTO  ·  ÉTAPE %d / 3", "TUTORIAL  ·  STEP %d / 3", "TUTORIAL  ·  PASO %d / 3" },
	{ "☰ MENU (en bas à droite) pour lancer une partie", "☰ MENU (bottom right) to start a match", "☰ MENÚ (abajo a la derecha) para empezar una partida" },
	{ "Gagne des 💰 et personnalise ton kart au GARAGE !", "Earn 💰 and customize your kart at the GARAGE!", "¡Gana 💰 y personaliza tu kart en el GARAJE!" },
	{ "TUTO TERMINÉ", "TUTORIAL COMPLETE", "TUTORIAL TERMINADO" },
	{ "TU ES PRÊT ! 🏁", "YOU'RE READY! 🏁", "¡ESTÁS LISTO! 🏁" },
	{ "BIEN JOUÉ !", "WELL DONE!", "¡BIEN HECHO!" },
	{ "BRAVO !", "BRAVO!", "¡BRAVO!" },

	-- PANNEAUX DU MALL ----------------------------------------------------
	{ "🚨 MANCHE EN COURS 🚨", "🚨 ROUND IN PROGRESS 🚨", "🚨 RONDA EN CURSO 🚨" },
	{ "MODE URBAINE", "URBAN FASHION", "MODA URBANA" },
	{ "MÉGA JOUETS", "MEGA TOYS", "MEGA JUGUETES" },
	{ "AURUM JOAILLERIE", "AURUM JEWELRY", "AURUM JOYERÍA" },
	{ "GLACES POLAIRES", "POLAR ICE CREAM", "HELADOS POLARES" },
	{ "MAISON DORÉE", "GOLDEN HOUSE", "CASA DORADA" },
	{ "MARCHÉ FRAIS", "FRESH MARKET", "MERCADO FRESCO" },
	{ "ÉPICERIE DU MALL", "MALL GROCERY", "TIENDA DEL CENTRO" },
	{ "CABINES D'ESSAYAGE", "FITTING ROOMS", "PROBADORES" },
	{ "FRITES · BOISSONS", "FRIES · DRINKS", "PATATAS · BEBIDAS" },
	{ "SAUCES MAISON", "HOMEMADE SAUCES", "SALSAS CASERAS" },
	{ "POULET CROUSTI", "CRISPY CHICKEN", "POLLO CRUJIENTE" },
	{ "WINGS · FRITES", "WINGS · FRIES", "ALITAS · PATATAS" },
	{ "CAFÉ · THÉ · PÂTISSERIES", "COFFEE · TEA · PASTRIES", "CAFÉ · TÉ · PASTELES" },
	{ "NOUVEAUTÉS 🎮", "NEW RELEASES 🎮", "NOVEDADES 🎮" },
	{ "GLACES ARTISANALES 🍦", "ARTISAN ICE CREAM 🍦", "HELADOS ARTESANOS 🍦" },
	{ "⬆ MONTÉE · 1er ÉTAGE", "⬆ UP · 1st FLOOR", "⬆ SUBIDA · 1.ª PLANTA" },
	{ "⛔ SENS INTERDIT", "⛔ NO ENTRY", "⛔ PROHIBIDO EL PASO" },
	{ "⬇ DESCENTE · REZ-DE-CHAUSSÉE", "⬇ DOWN · GROUND FLOOR", "⬇ BAJADA · PLANTA BAJA" },
	{ "1er ÉTAGE ✦ BOUTIQUES", "1st FLOOR ✦ SHOPS", "1.ª PLANTA ✦ TIENDAS" },
	{ "LUNE BLEUE", "BLUE MOON", "LUNA AZUL" },
	{ "FALCON MONTRES", "FALCON WATCHES", "FALCON RELOJES" },
	{ "SABLE & SOIE", "SAND & SILK", "ARENA Y SEDA" },
	{ "PERLE D'ORIENT", "PEARL OF THE ORIENT", "PERLA DE ORIENTE" },
	{ "DATTES ROYALES", "ROYAL DATES", "DÁTILES REALES" },
	{ "OPTIQUE LUNE", "MOON OPTICS", "ÓPTICA LUNA" },
	{ "ÉCLAT BEAUTÉ", "BEAUTY GLOW", "BRILLO BELLEZA" },
	{ "VOYAGES SOLEIL", "SUNNY TRAVEL", "VIAJES SOL" },
	{ "PHARMACIE", "PHARMACY", "FARMACIA" },
	{ "PRESSING", "DRY CLEANER", "TINTORERÍA" },
	{ "FLEURS DU DÉSERT", "DESERT FLOWERS", "FLORES DEL DESIERTO" },
	{ "CORDONNERIE", "SHOE REPAIR", "ZAPATERÍA" },
	{ "BARBE À PAPA", "COTTON CANDY", "ALGODÓN DE AZÚCAR" },
	{ "🏁 DÉPART 🏁", "🏁 START 🏁", "🏁 SALIDA 🏁" },
	{ "AQUARIUM GÉANT", "GIANT AQUARIUM", "ACUARIO GIGANTE" },
	{ "⚠\nATTENTION\nSOL GLISSANT", "⚠\nCAUTION\nSLIPPERY FLOOR", "⚠\nCUIDADO\nSUELO MOJADO" },
	{ "SOLDES\n-70%", "SALE\n-70%", "REBAJAS\n-70%" },
	{ "SOLDES\n-50%", "SALE\n-50%", "REBAJAS\n-50%" },
	{ "🚧 TRAVAUX 🚧", "🚧 ROADWORKS 🚧", "🚧 OBRAS 🚧" },
	{ "⚠ NETTOYAGE", "⚠ CLEANING", "⚠ LIMPIEZA" },
	{ "🔧 ATELIER", "🔧 WORKSHOP", "🔧 TALLER" },
	{ "NOUVEAU : COURSE CHRONO", "NEW: TIME TRIAL", "NUEVO: CONTRARRELOJ" },
	{ "TOP 10 DE LA SEMAINE", "TOP 10 OF THE WEEK", "TOP 10 DE LA SEMANA" },
	{ "BATS LE RECORD DU DRIFT BATTLE", "BEAT THE DRIFT BATTLE RECORD", "SUPERA EL RÉCORD DEL DRIFT BATTLE" },
	{ "ATTENTION : POLICE DU MALL", "WARNING: MALL POLICE", "ATENCIÓN: POLICÍA DEL CENTRO" },
	{ "NOUVELLE\nCOLLECTION", "NEW\nCOLLECTION", "NUEVA\nCOLECCIÓN" },
	{ "-30%\nSUR TOUT", "-30%\nON EVERYTHING", "-30%\nEN TODO" },
	{ "PROMO\nDU JOUR", "DEAL\nOF THE DAY", "OFERTA\nDEL DÍA" },
	{ "LICORNE GALAXIE · EXCLUSIF au MAGASIN", "GALAXY UNICORN · EXCLUSIVE in the SHOP", "UNICORNIO GALAXIA · EXCLUSIVO en la TIENDA" },
	{ "KART PRO DUBAÏ · débloqué au NIVEAU %d", "DUBAI PRO KART · unlocked at LEVEL %d", "KART PRO DUBÁI · se desbloquea en el NIVEL %d" },
	{ "💨 DRIFTE · BOOSTE · GAGNE", "💨 DRIFT · BOOST · WIN", "💨 DERRAPA · ACELERA · GANA" },
	{ "DRIFTE · BOOSTE · GAGNE", "DRIFT · BOOST · WIN", "DERRAPA · ACELERA · GANA" },
	{ "🏁 BATS TON RECORD", "🏁 BEAT YOUR RECORD", "🏁 SUPERA TU RÉCORD" },
	{ "BATS TON RECORD", "BEAT YOUR RECORD", "SUPERA TU RÉCORD" },
	{ "🚓 ÉCHAPPE À LA POLICE", "🚓 ESCAPE THE POLICE", "🚓 ESCAPA DE LA POLICÍA" },
	{ "ÉCHAPPE À LA POLICE", "ESCAPE THE POLICE", "ESCAPA DE LA POLICÍA" },
	{ "🚓 FUIS !", "🚓 RUN!", "🚓 ¡HUYE!" },
	{ "FUIS !", "RUN!", "¡HUYE!" },
	{ "🏆 DEVIENS LE ROI DU DRIFT", "🏆 BECOME THE DRIFT KING", "🏆 CONVIÉRTETE EN EL REY DEL DRIFT" },
	{ "DEVIENS LE ROI DU DRIFT", "BECOME THE DRIFT KING", "CONVIÉRTETE EN EL REY DEL DRIFT" },
	{ "🏆 ROI", "🏆 KING", "🏆 REY" },
	{ "ROI", "KING", "REY" },
	{ "🦄 KART LICORNE AU MAGASIN", "🦄 UNICORN KART IN THE SHOP", "🦄 KART UNICORNIO EN LA TIENDA" },
	{ "KART LICORNE AU MAGASIN", "UNICORN KART IN THE SHOP", "KART UNICORNIO EN LA TIENDA" },
	{ "🦄 MAGASIN", "🦄 SHOP", "🦄 TIENDA" },
	{ "MENU MAXI 7€", "MAXI MEAL 7€", "MENÚ MAXI 7€" },
	{ "MENU 9€", "MEAL 9€", "MENÚ 9€" },
	{ "MENU 8€", "MEAL 8€", "MENÚ 8€" },
	{ "🚔 ARRÊTÉ !", "🚔 ARRESTED!", "🚔 ¡ARRESTADO!" },
	{ "%s est arrêté · +%d XP", "%s is arrested · +%d XP", "%s está arrestado · +%d XP" },
	{ "%s acheté ! -%d 💰", "%s bought! -%d 💰", "¡%s comprado! -%d 💰" },
	{ "Il te manque %d 💰 : drifte ou passe au magasin !", "You need %d more 💰: drift or visit the shop!", "Te faltan %d 💰: ¡derrapa o visita la tienda!" },
	{ "🔒 %s : à acheter %d 💰 (clique encore pour l'acheter)", "🔒 %s: buy for %d 💰 (click again to buy)", "🔒 %s: cómpralo por %d 💰 (haz clic otra vez)" },
	{ "1er ACHAT x2", "1st BUY x2", "1ª COMPRA x2" },
	{ "💰 1er achat de pièces : x2 ! +%d 💰", "💰 First coin purchase: x2! +%d 💰", "💰 Primera compra de monedas: ¡x2! +%d 💰" },
	{ "⭐ Premium : +1 tour de roue gratuit chaque jour !", "⭐ Premium: +1 free wheel spin every day!", "⭐ Premium: ¡+1 giro de ruleta gratis cada día!" },
	{ "👑 VIP activé : pièces x2 !", "👑 VIP activated: x2 coins!", "👑 VIP activado: ¡monedas x2!" },
	{ "ⓘ Infos de la roue", "ⓘ Wheel info", "ⓘ Info de la ruleta" },
	{ "👥 Tu es dans la même équipe que %s", "👥 You're on the same team as %s", "👥 Estás en el mismo equipo que %s" },
	{ "👥 %s cherche une partie EN LIGNE : rejoins-le !", "👥 %s is looking for an ONLINE match: join them!", "👥 %s busca una partida EN LÍNEA: ¡únete!" },
	{ "⚙️ RÉGLAGES", "⚙️ SETTINGS", "⚙️ AJUSTES" },
	{ "🎵 Musique", "🎵 Music", "🎵 Música" },
	{ "🔊 Effets et ambiance", "🔊 Effects & ambience", "🔊 Efectos y ambiente" },
	{ "🎮 Sensibilité du volant", "🎮 Steering sensitivity", "🎮 Sensibilidad del volante" },
	{ "🎥 Caméra au départ", "🎥 Starting camera", "🎥 Cámara inicial" },
	{ "✨ Graphismes", "✨ Graphics", "✨ Gráficos" },
	{ "⚡ Accélération auto", "⚡ Auto-accelerate", "⚡ Aceleración auto" },
	{ "Arrière", "Behind", "Detrás" },
	{ "Beau", "Pretty", "Bonito" },
	{ "Fluide", "Smooth", "Fluido" },
	{ "Oui", "Yes", "Sí" },
	{ "Non", "No", "No" },
	{ "🔒 PARTIE PRIVÉE", "🔒 PRIVATE GAME", "🔒 PARTIDA PRIVADA" },
	{ "PARTIE PRIVÉE", "PRIVATE GAME", "PARTIDA PRIVADA" },
	{ "Joue seulement avec tes amis", "Play only with your friends", "Juega solo con tus amigos" },
	{ "Code %s · invite tes amis", "Code %s · invite your friends", "Código %s · invita a tus amigos" },
	{ "Un serveur rien que pour toi et tes amis : aucun inconnu ne peut entrer.", "A server just for you and your friends: no strangers can join.", "Un servidor solo para ti y tus amigos: ningún desconocido puede entrar." },
	{ "➕ CRÉER UNE PARTIE PRIVÉE", "➕ CREATE A PRIVATE GAME", "➕ CREAR UNA PARTIDA PRIVADA" },
	{ "— ou rejoindre avec un code —", "— or join with a code —", "— o únete con un código —" },
	{ "REJOINDRE", "JOIN", "UNIRSE" },
	{ "Code à donner à tes amis :", "Code to give your friends:", "Código para tus amigos:" },
	{ "📨 INVITER DES AMIS", "📨 INVITE FRIENDS", "📨 INVITAR AMIGOS" },
	{ "🚓 LANCER POLICE CONTRE FUGITIFS (pour tout le monde)", "🚓 START POLICE VS RUNAWAYS (for everyone)", "🚓 LANZAR POLICÍA VS FUGITIVOS (para todos)" },
	{ "👥 Joueurs : %d/%d", "👥 Players: %d/%d", "👥 Jugadores: %d/%d" },
	{ "🚪 QUITTER LA PARTIE PRIVÉE", "🚪 LEAVE THE PRIVATE GAME", "🚪 SALIR DE LA PARTIDA PRIVADA" },
	{ "🔒 Création de ta partie privée…", "🔒 Creating your private game…", "🔒 Creando tu partida privada…" },
	{ "🔎 Recherche de la partie…", "🔎 Looking for the game…", "🔎 Buscando la partida…" },
	{ "✈️ C'est parti…", "✈️ Here we go…", "✈️ ¡Vamos!…" },
	{ "🚪 Retour au jeu public…", "🚪 Back to the public game…", "🚪 Volviendo al juego público…" },
	{ "Le code fait 6 chiffres.", "The code has 6 digits.", "El código tiene 6 cifras." },
	{ "Le serveur ne répond pas. Réessaie !", "The server isn't responding. Try again!", "El servidor no responde. ¡Inténtalo de nuevo!" },
	{ "Donne ce code à tes amis : %s", "Give this code to your friends: %s", "Da este código a tus amigos: %s" },
	{ "🚓 %s lance Police contre Fugitifs !", "🚓 %s is starting Police vs Runaways!", "🚓 ¡%s lanza Policía vs Fugitivos!" },
	{ "🔒 %s a rejoint la partie privée !", "🔒 %s joined the private game!", "🔒 ¡%s se unió a la partida privada!" },
	{ "👑 %s est maintenant l'hôte de la partie privée.", "👑 %s is now the host of the private game.", "👑 %s es ahora el anfitrión de la partida privada." },
	{ "🚪 L'hôte t'a retiré de la partie privée.", "🚪 The host removed you from the private game.", "🚪 El anfitrión te sacó de la partida privada." },
	{ "🔒 Cette partie privée est pleine.", "🔒 This private game is full.", "🔒 Esta partida privada está llena." },
	{ "🔒 Direction la partie privée de ton ami…", "🔒 Heading to your friend's private game…", "🔒 Rumbo a la partida privada de tu amigo…" },
	{ "Les parties privées marchent seulement dans le jeu publié (pas dans Studio).", "Private games only work in the published game (not in Studio).", "Las partidas privadas solo funcionan en el juego publicado (no en Studio)." },
	{ "Code introuvable (ou partie terminée). Vérifie les 6 chiffres !", "Code not found (or game over). Check the 6 digits!", "Código no encontrado (o partida terminada). ¡Revisa las 6 cifras!" },
	{ "Tu es déjà dans cette partie privée !", "You're already in this private game!", "¡Ya estás en esta partida privada!" },
	{ "Seul l'hôte peut exclure un joueur.", "Only the host can remove a player.", "Solo el anfitrión puede sacar a un jugador." },
	{ "Seul l'hôte peut lancer la partie pour tout le monde.", "Only the host can start the game for everyone.", "Solo el anfitrión puede lanzar la partida para todos." },
	{ "Doucement… réessaie dans une seconde.", "Easy… try again in a second.", "Despacio… inténtalo en un segundo." },
	{ "🚓 POLICE DU GOLDEN MALL", "🚓 GOLDEN MALL POLICE", "🚓 POLICÍA DEL GOLDEN MALL" },
	{ "Dossier n° %d", "Case no. %d", "Expediente n.º %d" },
	{ "Motif : excès de drift", "Charge: excessive drifting", "Motivo: exceso de derrape" },
	{ "Motif : délit de fuite en kart", "Charge: hit-and-run in a kart", "Motivo: fuga en kart" },
	{ "Motif : dérapage dans le food court", "Charge: drifting in the food court", "Motivo: derrape en el patio de comidas" },
	{ "Motif : course poursuite dans le mall", "Charge: car chase in the mall", "Motivo: persecución en el centro comercial" },
	{ "Motif : trop de style au volant", "Charge: too much style behind the wheel", "Motivo: demasiado estilo al volante" },
	{ "Arrêté par : %s", "Arrested by: %s", "Arrestado por: %s" },
	{ "Arrêté par : la sécurité du mall", "Arrested by: mall security", "Arrestado por: la seguridad del centro comercial" },
	{ "📱 CONDUITE SUR TÉLÉPHONE", "📱 MOBILE DRIVING", "📱 CONDUCCIÓN EN MÓVIL" },
	{ "🎮 Pour tourner", "🎮 Steering", "🎮 Para girar" },
	{ "🕹️ Joystick", "🕹️ Joystick", "🕹️ Joystick" },
	{ "◀ ▶ Flèches", "◀ ▶ Arrows", "◀ ▶ Flechas" },
	{ "🛞 Volant", "🛞 Wheel", "🛞 Volante" },
	{ "📱 Pencher", "📱 Tilt", "📱 Inclinar" },
	{ "⚡ Accélération", "⚡ Acceleration", "⚡ Aceleración" },
	{ "Auto", "Auto", "Auto" },
	{ "Manuelle", "Manual", "Manual" },
	{ "💨 Drift", "💨 Drift", "💨 Derrape" },
	{ "Maintenir", "Hold", "Mantener" },
	{ "Appui", "Tap", "Toque" },
	{ "↔️ Inverser l'inclinaison", "↔️ Invert tilt", "↔️ Invertir inclinación" },
	{ "Joystick à gauche pour tourner (et accélérer en mode manuel).", "Joystick on the left to steer (and accelerate in manual mode).", "Joystick a la izquierda para girar (y acelerar en modo manual)." },
	{ "Boutons ◀ ▶ à gauche pour tourner, GAZ et FREIN à droite.", "◀ ▶ buttons on the left to steer, GAS and BRAKE on the right.", "Botones ◀ ▶ a la izquierda para girar, GAS y FRENO a la derecha." },
	{ "Pose ton pouce sur le volant à gauche et fais-le tourner.", "Put your thumb on the wheel on the left and turn it.", "Pon el pulgar en el volante de la izquierda y gíralo." },
	{ "Penche le téléphone comme un volant. GAZ et FREIN à droite.", "Tilt your phone like a steering wheel. GAS and BRAKE on the right.", "Inclina el móvil como un volante. GAS y FRENO a la derecha." },
	{ "📱 Penche le téléphone pour tourner", "📱 Tilt your phone to steer", "📱 Inclina el móvil para girar" },
	{ "GAZ", "GAS", "GAS" },
	{ "FREIN", "BRAKE", "FRENO" },
	{ "DRIFT ON", "DRIFT ON", "DERRAPE ON" },
	{ "⏳ Attends un peu avant de réapparaître encore.", "⏳ Wait a bit before respawning again.", "⏳ Espera un poco antes de reaparecer otra vez." },
	{ "🚓 Impossible : la police est trop près !", "🚓 Can't do that: the police are too close!", "🚓 Imposible: ¡la policía está demasiado cerca!" },
	{ "🛡️ Protégé %d secondes : file !", "🛡️ Protected for %d seconds: go go go!", "🛡️ Protegido %d segundos: ¡corre!" },
	{ "📦 RÉSERVE", "📦 STOCKROOM", "📦 ALMACÉN" },
	{ "🤫 PERSONNEL", "🤫 STAFF ONLY", "🤫 PERSONAL" },
	{ "🫣 CACHETTE", "🫣 HIDEOUT", "🫣 ESCONDITE" },
	{ "⬆ MONTE-CHARGE", "⬆ FREIGHT LIFT", "⬆ MONTACARGAS" },
	{ "⬇ MONTE-CHARGE", "⬇ FREIGHT LIFT", "⬇ MONTACARGAS" },
	{ "⬆ MONTE-CHARGE : 1er ÉTAGE !", "⬆ FREIGHT LIFT: 1st FLOOR!", "⬆ MONTACARGAS: ¡1er PISO!" },
	{ "⬇ MONTE-CHARGE : REZ-DE-CHAUSSÉE !", "⬇ FREIGHT LIFT: GROUND FLOOR!", "⬇ MONTACARGAS: ¡PLANTA BAJA!" },
	{ "🅿️ ZONE DRIFT · P1 ⬇", "🅿️ DRIFT ZONE · P1 ⬇", "🅿️ ZONA DRIFT · P1 ⬇" },
	{ "🅿️ ZONE DRIFT : drifte autour des cônes !", "🅿️ DRIFT ZONE: drift around the cones!", "🅿️ ZONA DRIFT: ¡derrapa entre los conos!" },
	{ "⬆ SORTIE : RETOUR AU MALL", "⬆ EXIT: BACK TO THE MALL", "⬆ SALIDA: VOLVER AL CENTRO" },
	{ "⬆ RETOUR AU GOLDEN MALL", "⬆ BACK TO THE GOLDEN MALL", "⬆ DE VUELTA AL GOLDEN MALL" },
	{ "⚠ MÉNAGE", "⚠ CLEANING", "⚠ LIMPIEZA" },
	{ "LIVRAISON", "DELIVERY", "ENTREGA" },
	{ "🌊 CASCADE D'OR", "🌊 GOLDEN WATERFALL", "🌊 CASCADA DORADA" },
	{ "🕰️ LA GRANDE HORLOGE", "🕰️ THE GREAT CLOCK", "🕰️ EL GRAN RELOJ" },
	{ "← 🌊 CASCADE     ↑ DÉPART     🕰️ HORLOGE →", "← 🌊 WATERFALL     ↑ START     🕰️ CLOCK →", "← 🌊 CASCADA     ↑ SALIDA     🕰️ RELOJ →" },
	{ "← 🕰️ HORLOGE     ↑ AQUARIUM     🌊 CASCADE →", "← 🕰️ CLOCK     ↑ AQUARIUM     🌊 WATERFALL →", "← 🕰️ RELOJ     ↑ ACUARIO     🌊 CASCADA →" },
	{ "🫣 Caché ! Personne ne peut t'arrêter… %d secondes maximum !", "🫣 Hidden! Nobody can arrest you… %d seconds max!", "🫣 ¡Escondido! Nadie puede arrestarte… ¡%d segundos máximo!" },
	{ "🚨 %s a été débusqué de sa cachette !", "🚨 %s was found in their hideout!", "🚨 ¡%s fue descubierto en su escondite!" },
	{ "CYCLE JOUR / NUIT 🌗", "DAY / NIGHT CYCLE 🌗", "CICLO DÍA / NOCHE 🌗" },
	{ "Attention !", "Watch out!", "¡Cuidado!" },
	{ "Hé !", "Hey!", "¡Eh!" },
	{ "🍅 SPLATCH !", "🍅 SPLAT!", "🍅 ¡PLAF!" },
	{ "🍌 GLISSADE !", "🍌 SLIP!", "🍌 ¡RESBALÓN!" },
	{ "Doucement !", "Slow down!", "¡Despacio!" },
	{ "Hé ho !", "Hey you!", "¡Oye tú!" },
	{ "Tiens, prends ça !", "Here, take that!", "¡Toma esto!" },
	{ "Non mais !", "Seriously?!", "¡¿En serio?!" },
	{ "🅿️ ZONE DRIFT", "🅿️ DRIFT ZONE", "🅿️ ZONA DRIFT" },
	{ "Missions du jour", "Daily missions", "Misiones del día" },
	{ "🎯 MISSIONS DU JOUR", "🎯 DAILY MISSIONS", "🎯 MISIONES DEL DÍA" },
	{ "Fais %s points de drift", "Score %s drift points", "Haz %s puntos de derrape" },
	{ "Réussis UN drift de %s points", "Land ONE drift worth %s points", "Logra UN derrape de %s puntos" },
	{ "Fais %s drifts", "Do %s drifts", "Haz %s derrapes" },
	{ "Termine une course CHRONO", "Finish a TIME TRIAL race", "Termina una carrera CRONO" },
	{ "Termine une course chrono À PLUSIEURS", "Finish a MULTIPLAYER time trial race", "Termina una carrera crono MULTIJUGADOR" },
	{ "Joue une partie EN LIGNE", "Play an ONLINE match", "Juega una partida EN LÍNEA" },
	{ "Joue un DRIFT BATTLE", "Play a DRIFT BATTLE", "Juega un DRIFT BATTLE" },
	{ "Sème la sécurité du mall", "Escape the mall security", "Escapa de la seguridad del centro" },
	{ "Prends un monte-charge", "Take a freight lift", "Toma un montacargas" },
	{ "Passe %s fois par un raccourci secret", "Go through a secret shortcut %s times", "Pasa %s veces por un atajo secreto" },
	{ "Va dans la zone de drift du parking P1", "Go to the P1 parking drift zone", "Ve a la zona de derrape del parking P1" },
	{ "RÉCLAMER", "CLAIM", "RECLAMAR" },
	{ "EN COURS", "IN PROGRESS", "EN CURSO" },
	{ "🏆 BONUS : les 3 missions → +%d 💰 +%d XP", "🏆 BONUS: all 3 missions → +%d 💰 +%d XP", "🏆 BONUS: las 3 misiones → +%d 💰 +%d XP" },
	{ "Réclame les 3 récompenses pour débloquer le bonus", "Claim all 3 rewards to unlock the bonus", "Reclama las 3 recompensas para desbloquear el bonus" },
	{ "Nouvelles missions dans %dh %02dmin", "New missions in %dh %02dmin", "Nuevas misiones en %dh %02dmin" },
	{ "les mêmes pour tous les joueurs", "the same for every player", "las mismas para todos" },
	{ "✔ Tout est fait, reviens demain !", "✔ All done, come back tomorrow!", "✔ ¡Todo hecho, vuelve mañana!" },
	{ "🎁 Récompense à réclamer !", "🎁 Reward to claim!", "🎁 ¡Recompensa por reclamar!" },
	{ "%d/%d terminées", "%d/%d done", "%d/%d completadas" },
	{ "🎯 MISSION TERMINÉE !", "🎯 MISSION COMPLETE!", "🎯 ¡MISIÓN COMPLETADA!" },
	{ "Réclame +%d 💰 dans le menu (Missions du jour)", "Claim +%d 💰 in the menu (Daily missions)", "Reclama +%d 💰 en el menú (Misiones del día)" },
	{ "🎯 MISSION RÉUSSIE ! +%d 💰", "🎯 MISSION COMPLETE! +%d 💰", "🎯 ¡MISIÓN LOGRADA! +%d 💰" },
	{ "🏆 TOUTES LES MISSIONS ! +%d 💰", "🏆 ALL MISSIONS DONE! +%d 💰", "🏆 ¡TODAS LAS MISIONES! +%d 💰" },
	{ "Solo ou course en ligne", "Solo or online race", "Solo o carrera en línea" },
	{ "⏱️ COURSE CHRONO", "⏱️ TIME TRIAL", "⏱️ CARRERA CRONO" },
	{ "Bats ton fantôme et ton record", "Beat your ghost and your record", "Supera a tu fantasma y tu récord" },
	{ "Course contre d'autres joueurs (2 à 6)", "Race other players (2 to 6)", "Carrera contra otros jugadores (2 a 6)" },
	{ "🏁 RECHERCHE DE PILOTES…", "🏁 LOOKING FOR DRIVERS…", "🏁 BUSCANDO PILOTOS…" },
	{ "La course part dès qu'on est 2", "The race starts as soon as there are 2", "La carrera empieza en cuanto seamos 2" },
	{ "ANNULER", "CANCEL", "CANCELAR" },
	{ "🏁 COURSE EN LIGNE · %d/%d pilotes", "🏁 ONLINE RACE · %d/%d drivers", "🏁 CARRERA EN LÍNEA · %d/%d pilotos" },
	{ "Départ dans %d s", "Start in %d s", "Salida en %d s" },
	{ "En attente d'un adversaire… (solo dans %d s)", "Waiting for an opponent… (solo in %d s)", "Esperando a un rival… (solo en %d s)" },
	{ "En attente d'un adversaire…", "Waiting for an opponent…", "Esperando a un rival…" },
	{ "🏁 %s lance une course chrono !", "🏁 %s is starting a time trial race!", "🏁 ¡%s lanza una carrera crono!" },
	{ "%d/%d pilotes · départ dans %d s", "%d/%d drivers · start in %d s", "%d/%d pilotos · salida en %d s" },
	{ "%d/%d pilotes · rejoins-le !", "%d/%d drivers · join in!", "%d/%d pilotos · ¡únete!" },
	{ "Personne n'est venu : course en SOLO !", "Nobody came: SOLO race!", "Nadie vino: ¡carrera en SOLO!" },
	{ "🏁 RECHERCHE DE PILOTES · %d en file", "🏁 LOOKING FOR DRIVERS · %d in queue", "🏁 BUSCANDO PILOTOS · %d en cola" },
	{ "Départ vers la course dans %d s max", "Heading to the race in %d s max", "Salida hacia la carrera en %d s máx" },
	{ "🏁 %d pilotes trouvés, en route vers la ligne de départ…", "🏁 %d drivers found, heading to the start line…", "🏁 %d pilotos encontrados, rumbo a la salida…" },
	{ "🏁 Direction la ligne de départ…", "🏁 Heading to the start line…", "🏁 Rumbo a la línea de salida…" },
	{ "📍 POSITION %d/%d", "📍 POSITION %d/%d", "📍 POSICIÓN %d/%d" },
	{ "📍 POSITION ?/%d", "📍 POSITION ?/%d", "📍 POSICIÓN ?/%d" },
	{ "🏆 VICTOIRE ! 1er sur %d", "🏆 VICTORY! 1st of %d", "🏆 ¡VICTORIA! 1º de %d" },
	{ "🏁 %de sur %d", "🏁 %dth of %d", "🏁 %dº de %d" },
	{ "🏁 COURSE TERMINÉE (hors délai)", "🏁 RACE OVER (time's up)", "🏁 CARRERA TERMINADA (fuera de tiempo)" },
	{ "Place : +%d 💰", "Place: +%d 💰", "Puesto: +%d 💰" },
	{ "🏁 VICTOIRE ! +%d 💰", "🏁 VICTORY! +%d 💰", "🏁 ¡VICTORIA! +%d 💰" },
	{ "🔥 DRIFT BATTLE · SEMAINE", "🔥 DRIFT BATTLE · WEEK", "🔥 DRIFT BATTLE · SEMANA" },
	{ "⏱ CHRONO · SEMAINE", "⏱ TIME TRIAL · WEEK", "⏱ CRONO · SEMANA" },
	{ "⏱ CHRONO · RECORDS", "⏱ TIME TRIAL · RECORDS", "⏱ CRONO · RÉCORDS" },
	{ "Ton meilleur tour de la semaine : %s", "Your best lap this week: %s", "Tu mejor vuelta de la semana: %s" },
	{ "Fais une course CHRONO cette semaine pour entrer dans le classement !", "Do a TIME TRIAL this week to enter the leaderboard!", "¡Haz una carrera CRONO esta semana para entrar en la clasificación!" },
	{ "🏆 %de DE LA SEMAINE (DRIFT BATTLE) ! +%d 💰", "🏆 #%d OF THE WEEK (DRIFT BATTLE)! +%d 💰", "🏆 ¡%dº DE LA SEMANA (DRIFT BATTLE)! +%d 💰" },
	{ "⏱ %de DE LA SEMAINE (CHRONO) ! +%d 💰", "⏱ #%d OF THE WEEK (TIME TRIAL)! +%d 💰", "⏱ ¡%dº DE LA SEMANA (CRONO)! +%d 💰" },
	{ "Vitrine des karts", "Kart showcase", "Vitrina de karts" },
	{ "🏎️ VITRINE DES KARTS", "🏎️ KART SHOWCASE", "🏎️ VITRINA DE KARTS" },
	{ "Les karts des pilotes de ce serveur", "Karts of the drivers on this server", "Los karts de los pilotos de este servidor" },
	{ "tes amis en premier", "your friends first", "tus amigos primero" },
	{ "❤️ pour aimer un kart", "❤️ to like a kart", "❤️ para dar me gusta a un kart" },
	{ "Les karts des %d pilote%s du serveur", "Karts of the %d driver%s on the server", "Los karts de los %d piloto%s del servidor" },
	{ "Les karts des %d pilotes du serveur", "Karts of the %d drivers on the server", "Los karts de los %d pilotos del servidor" },
	{ "Ton kart · invite des amis pour voir les leurs", "Your kart · invite friends to see theirs", "Tu kart · invita a amigos para ver los suyos" },
	{ "❤️ %d · %d pilote%s ici", "❤️ %d · %d driver%s here", "❤️ %d · %d piloto%s aquí" },
	{ "❤️ J'AIME", "❤️ LIKE", "❤️ ME GUSTA" },
	{ "✔ AIMÉ", "✔ LIKED", "✔ TE GUSTA" },
	{ "👥 AMI", "👥 FRIEND", "👥 AMIGO" },
	{ "%s (TOI)", "%s (YOU)", "%s (TÚ)" },
	{ "Niv. %d · %s", "Lv. %d · %s", "Niv. %d · %s" },
	{ "❤️ %s aime ton kart !", "❤️ %s likes your kart!", "❤️ ¡A %s le gusta tu kart!" },
	{ "Tu es seul sur ce serveur… invite tes amis pour voir leurs karts !", "You're alone on this server… invite your friends to see their karts!", "Estás solo en este servidor… ¡invita a tus amigos para ver sus karts!" },
	{ "🔒 Traînée %s : débloquée GRATUITEMENT au niveau %d !", "🔒 %s trail: unlocked for FREE at level %d!", "🔒 Estela %s: ¡desbloqueada GRATIS en el nivel %d!" },
	{ "Le Grand Tour", "The Grand Tour", "La Gran Vuelta" },
	{ "L'Anneau de vitesse", "The Speed Ring", "El Anillo de velocidad" },
	{ "Le Serpent", "The Snake", "La Serpiente" },
	{ "Les Coulisses", "Backstage", "Entre bastidores" },
	{ "Montée express", "Express Climb", "Subida exprés" },
	{ "Un des 5 circuits au hasard, contre ton fantôme", "One of the 5 tracks at random, against your ghost", "Uno de los 5 circuitos al azar, contra tu fantasma" },
	{ "⭐ Circuit de la semaine : %s %s", "⭐ Track of the week: %s %s", "⭐ Circuito de la semana: %s %s" },
	{ "👀 Aperçu %s · 🔒 débloqué au niveau %d", "👀 Preview %s · 🔒 unlocked at level %d", "👀 Vista previa %s · 🔒 se desbloquea en el nivel %d" },
	{ "👀 Aperçu %s · clique encore pour l'acheter (%d 💰)", "👀 Preview %s · click again to buy (%d 💰)", "👀 Vista previa %s · pulsa otra vez para comprar (%d 💰)" },
	{ "👀 Aperçu %s · il te faut %d 💰 (tu as %d)", "👀 Preview %s · you need %d 💰 (you have %d)", "👀 Vista previa %s · necesitas %d 💰 (tienes %d)" },
	{ "Pas assez de pièces : %d 💰 (tu as %d)", "Not enough coins: %d 💰 (you have %d)", "No tienes suficientes monedas: %d 💰 (tienes %d)" },
	{ "👀 Aperçu autocollant · 🔒 débloqué au niveau %d", "👀 Sticker preview · 🔒 unlocked at level %d", "👀 Vista previa de la pegatina · 🔒 se desbloquea en el nivel %d" },
	{ "👀 Aperçu %s · 🔒 gratuite au niveau %d", "👀 Preview %s · 🔒 free at level %d", "👀 Vista previa %s · 🔒 gratis en el nivel %d" },
	{ "👀 Aperçu %s · à gagner à la 🎡 ROUE DU JOUR", "👀 Preview %s · win it on the 🎡 DAILY WHEEL", "👀 Vista previa %s · gánala en la 🎡 RULETA DEL DÍA" },
	{ "📱 CONDUITE SUR TÉLÉPHONE / TABLETTE", "📱 PHONE / TABLET DRIVING", "📱 CONDUCCIÓN EN MÓVIL / TABLETA" },
	{ "(S'applique quand tu joues sur un écran tactile.)", "(Applies when you play on a touch screen.)", "(Se aplica cuando juegas en una pantalla táctil.)" },
	{ "x%.1f  🌀 TOUPIE : points réduits", "x%.1f  🌀 SPINNING: fewer points", "x%.1f  🌀 TROMPO: menos puntos" },
	{ "🤖 Aide à la conduite (évite les murs, ralentit avant les virages)", "🤖 Driving assist (avoids walls, slows down before turns)", "🤖 Ayuda a la conducción (evita las paredes, frena antes de las curvas)" },
	{ "📱 Auto", "📱 Auto", "📱 Auto" },
	{ "Légère", "Light", "Ligera" },
	{ "Forte", "Strong", "Fuerte" },
	{ "🔄 Côté des pédales", "🔄 Pedals side", "🔄 Lado de los pedales" },
	{ "À droite", "Right", "Derecha" },
	{ "À gauche", "Left", "Izquierda" },
	{ "🔘 Taille des boutons", "🔘 Button size", "🔘 Tamaño de los botones" },
	{ "Petits", "Small", "Pequeños" },
	{ "Normaux", "Normal", "Normales" },
	{ "Grands", "Large", "Grandes" },
	{ "🤖 Aide à la conduite", "🤖 Driving assist", "🤖 Ayuda a la conducción" },
	{ "Évite les murs et ralentit avant les virages.", "Avoids walls and slows down before turns.", "Evita las paredes y frena antes de las curvas." },
	{ "Auto : le kart accélère tout seul (sur téléphone).", "Auto: the kart accelerates by itself (on phone).", "Auto: el kart acelera solo (en el móvil)." },
	{ "Moins = le kart tourne plus doucement.", "Less = the kart turns more gently.", "Menos = el kart gira más suave." },
	{ "Arrière : derrière le kart. GoPro : vue du pilote.", "Behind: behind the kart. GoPro: driver's view.", "Detrás: detrás del kart. GoPro: vista del piloto." },
	{ "🕹️ Pour tourner", "🕹️ To steer", "🕹️ Para girar" },
	{ "Joystick pour tourner (et accélérer en mode manuel).", "Joystick to steer (and accelerate in manual mode).", "Joystick para girar (y acelerar en modo manual)." },
	{ "Boutons ◀ ▶ pour tourner, GAZ et FREIN de l'autre côté.", "◀ ▶ buttons to steer, GAS and BRAKE on the other side.", "Botones ◀ ▶ para girar, GAS y FRENO al otro lado." },
	{ "Pose ton pouce sur le volant et fais-le tourner.", "Put your thumb on the wheel and turn it.", "Pon el pulgar en el volante y gíralo." },
	{ "Penche le téléphone comme un volant.", "Tilt the phone like a steering wheel.", "Inclina el móvil como un volante." },
	{ "Mets GAZ, FREIN et DRIFT à gauche si tu préfères.", "Put GAS, BRAKE and DRIFT on the left if you prefer.", "Pon GAS, FRENO y DERRAPE a la izquierda si prefieres." },
	{ "Plus grands = plus faciles à toucher.", "Bigger = easier to tap.", "Más grandes = más fáciles de tocar." },
	{ "Maintenir : garde le doigt. Appui : ON/OFF. Auto : en braquant fort.", "Hold: keep your finger. Tap: ON/OFF. Auto: by steering hard.", "Mantener: deja el dedo. Toque: ON/OFF. Auto: girando fuerte." },
	{ "Si le kart tourne à l'envers en penchant.", "If the kart turns the wrong way when tilting.", "Si el kart gira al revés al inclinar." },
	{ "Le volume de la musique.", "The music volume.", "El volumen de la música." },
	{ "Moteur, drift et bruits du mall.", "Engine, drift and mall sounds.", "Motor, derrape y sonidos del centro comercial." },
	{ "Fluide : pour les téléphones qui rament. Beau : plus de détails.", "Smooth: for slow phones. Pretty: more details.", "Fluido: para móviles lentos. Bonito: más detalles." },
	{ "Niveau de conduite :", "Driving level:", "Nivel de conducción:" },
	{ "🧒 Facile", "🧒 Easy", "🧒 Fácil" },
	{ "🙂 Normal", "🙂 Normal", "🙂 Normal" },
	{ "Pro 🏆", "Pro 🏆", "Pro 🏆" },
	{ "Facile : l'aide évite les murs, accélération et drift automatiques.", "Easy: the assist avoids walls, automatic acceleration and drift.", "Fácil: la ayuda evita las paredes, aceleración y derrape automáticos." },
	{ "Normal : un peu d'aide sur téléphone, accélération automatique.", "Normal: a little help on phone, automatic acceleration.", "Normal: un poco de ayuda en el móvil, aceleración automática." },
	{ "Pro : aucune aide, tu gères tout toi-même.", "Pro: no help, you handle everything yourself.", "Pro: sin ayuda, lo controlas todo tú." },
	{ "Réglages personnalisés (choisis un niveau pour tout régler d'un coup).", "Custom settings (pick a level to set everything at once).", "Ajustes personalizados (elige un nivel para ajustarlo todo de una vez)." },
	{ "🎮 Conduite", "🎮 Driving", "🎮 Conducción" },
	{ "📱 Tactile", "📱 Touch", "📱 Táctil" },
	{ "🔊 Son", "🔊 Sound", "🔊 Sonido" },
	{ "✨ Image", "✨ Display", "✨ Imagen" },
	{ "↺ Par défaut", "↺ Default", "↺ Por defecto" },
	{ "✅ OK", "✅ OK", "✅ OK" },
	{ "① Choisis ton niveau (ça règle tout d'un coup) :", "① Pick your level (sets everything at once):", "① Elige tu nivel (lo ajusta todo de una vez):" },
	{ "② Ou règle chaque option toi-même :", "② Or set each option yourself:", "② O ajusta cada opción tú mismo:" },
	{ "📱 Téléphone", "📱 Phone", "📱 Móvil" },
	{ "✅ Enregistré !", "✅ Saved!", "✅ ¡Guardado!" },
	{ "Règle ici la difficulté (Facile, Normal, Pro) et les commandes du kart !", "Set the difficulty (Easy, Normal, Pro) and the kart controls here!", "¡Ajusta aquí la dificultad (Fácil, Normal, Pro) y los controles del kart!" },
	{ "👍 Compris", "👍 Got it", "👍 Entendido" },
	{ "Quitter la partie ?", "Leave the game?", "¿Salir de la partida?" },
	{ "Tu reviens au menu pour choisir un autre jeu.", "You go back to the menu to pick another game.", "Vuelves al menú para elegir otro juego." },
	{ "Tu reviens au menu. Tu ne gagnes pas les récompenses de cette manche.", "You go back to the menu. You won't get this round's rewards.", "Vuelves al menú. No ganas las recompensas de esta ronda." },
	{ "Oui, quitter", "Yes, leave", "Sí, salir" },
	{ "Non, je reste", "No, I'll stay", "No, me quedo" },
	{ "🏆 PODIUM", "🏆 PODIUM", "🏆 PODIO" },
	{ "Course en ligne", "Online race", "Carrera en línea" },
	{ "📊 RÉSULTATS DE LA COURSE", "📊 RACE RESULTS", "📊 RESULTADOS DE LA CARRERA" },
	{ "Temps = ton meilleur tour", "Time = your best lap", "Tiempo = tu mejor vuelta" },
	{ "🏳️ pas fini", "🏳️ did not finish", "🏳️ no terminó" },
	{ "🏆 VICTOIRE", "🏆 VICTORY", "🏆 VICTORIA" },
	{ "VICTOIRE DE LA POLICE", "POLICE WIN", "VICTORIA DE LA POLICÍA" },
	{ "VICTOIRE DES FUGITIFS", "RUNAWAYS WIN", "VICTORIA DE LOS FUGITIVOS" },
	{ "📊 CLASSEMENT DES DRIFTS", "📊 DRIFT RANKING", "📊 CLASIFICACIÓN DE DERRAPES" },
	{ "🚓 Police", "🚓 Police", "🚓 Policía" },
	{ "🏃 Fugitif", "🏃 Runaway", "🏃 Fugitivo" },
	{ "⚠️ Roblox n'a pas pu charger ta sauvegarde. Reviens dans quelques minutes : ta progression est en sécurité.", "⚠️ Roblox couldn't load your save. Come back in a few minutes: your progress is safe.", "⚠️ Roblox no pudo cargar tu partida. Vuelve en unos minutos: tu progreso está a salvo." },
	{ "Kart inconnu.", "Unknown kart.", "Kart desconocido." },
	{ "Roi du drift : %s (%d pts)", "Drift king: %s (%d pts)", "Rey del drift: %s (%d pts)" },
	{ "+%d XP de participation", "+%d XP for taking part", "+%d XP por participar" },
	{ "+%d XP pour les gagnants", "+%d XP for the winners", "+%d XP para los ganadores" },
	{ "%d pts (meilleur drift %d)", "%d pts (best drift %d)", "%d pts (mejor drift %d)" },
	{ "pas fini", "did not finish", "no terminó" },
	{ "Course", "Race", "Carrera" },
	{ "Touche la borne violette pour personnaliser ton kart", "Tap the purple kiosk to customize your kart", "Toca el puesto morado para personalizar tu kart" },
	{ "COINCÉ ?", "STUCK?", "¿ATASCADO?" },
	{ "🚓 POLICE DU MALL", "🚓 MALL POLICE", "🚓 POLICÍA DEL MALL" },
	{ "MALL DRIFT ✦ DUBAÏ", "MALL DRIFT ✦ DUBAI", "MALL DRIFT ✦ DUBÁI" },
	{ "Le kart le PLUS RAPIDE (76 km/h) : la police ne te rattrape plus !", "The FASTEST kart (76 km/h): the police can't catch you anymore!", "El kart MÁS RÁPIDO (76 km/h): ¡la policía ya no te alcanza!" },
	{ "Le Traîneau de Noël (72 km/h, sème la police) + traînée Flocons + tenue de Noël", "The Christmas Sleigh (72 km/h, loses the police) + Snowflake trail + Christmas outfit", "El Trineo de Navidad (72 km/h, despista a la policía) + estela Copos + traje navideño" },
	{ "Le coffre géant : le Kart Pro Dubaï (74 km/h) tout de suite !", "The giant chest: the Pro Dubai Kart (74 km/h) right away!", "El cofre gigante: ¡el Kart Pro Dubái (74 km/h) ya mismo!" },
	{ "LE PLUS RAPIDE ✨ 76 km/h : la police ne te rattrape plus !", "THE FASTEST ✨ 76 km/h: the police can't catch you anymore!", "EL MÁS RÁPIDO ✨ 76 km/h: ¡la policía ya no te alcanza!" },
	{ "ÉDITION NOËL 🎄 72 km/h : tu sèmes la police !", "CHRISTMAS EDITION 🎄 72 km/h: you lose the police!", "EDICIÓN NAVIDAD 🎄 72 km/h: ¡despistas a la policía!" },
	{ "💡 Un kart plus rapide sème la police : GARAGE !", "💡 A faster kart loses the police: GARAGE!", "💡 Un kart más rápido despista a la policía: ¡GARAJE!" },
	{ "LE BUT DU JEU", "HOW TO PLAY", "CÓMO SE JUEGA" },
	{ "🏁 DRIFTE dans le mall : chaque drift te rapporte des 💰 et de l'XP", "🏁 DRIFT in the mall: every drift earns you 💰 and XP", "🏁 DERRAPA en el mall: cada derrape te da 💰 y XP" },
	{ "🚓 La POLICE te poursuit : reste hors de sa vue 6 s pour la semer", "🚓 The POLICE chase you: stay out of sight for 6 s to lose them", "🚓 La POLICÍA te persigue: escóndete 6 s para despistarla" },
	{ "🏎️ Avec tes 💰, achète des karts PLUS RAPIDES au GARAGE", "🏎️ Spend your 💰 on FASTER karts in the GARAGE", "🏎️ Con tus 💰, compra karts MÁS RÁPIDOS en el GARAJE" },
	{ "🌐 EN LIGNE : Police contre Fugitifs, attrape-les ou échappe-toi !", "🌐 ONLINE: Police vs Runaways, catch them or escape!", "🌐 EN LÍNEA: Policía contra Fugitivos, ¡atrápalos o escapa!" },
	{ "J'AI COMPRIS !", "GOT IT!", "¡ENTENDIDO!" },
	{ "MENU 7€", "MEAL 7€", "MENÚ 7€" },
	{ "%s pour accélérer (%s pour freiner), %s et %s pour tourner", "%s to accelerate (%s to brake), %s and %s to steer", "%s para acelerar (%s para frenar), %s y %s para girar" },
	{ "Fais un drift puis relâche le bouton DRIFT : BOOST de vitesse !", "Drift, then release the DRIFT button: speed BOOST!", "Derrapa y suelta el botón DRIFT: ¡TURBO de velocidad!" },
	{ "Fais un drift puis relâche SHIFT : BOOST de vitesse !", "Drift, then release SHIFT: speed BOOST!", "Derrapa y suelta SHIFT: ¡TURBO de velocidad!" },
	{ "Tu sais drifter : place aux vraies courses dans le mall !", "You know how to drift: time for real races in the mall!", "Ya sabes derrapar: ¡a las carreras de verdad en el mall!" },
	{ "🏁 ÉCOLE DE DRIFT", "🏁 DRIFT SCHOOL", "🏁 ESCUELA DE DRIFT" },
	{ "PARKING · NIVEAU P1", "PARKING · LEVEL P1", "PARKING · NIVEL P1" },
	{ "GOLDEN MALL ✦ DUBAÏ", "GOLDEN MALL ✦ DUBAI", "GOLDEN MALL ✦ DUBÁI" },
	-- PREMIÈRE MINUTE : tuto, récompenses, roue ------------------------------------
	{ "TOUR GRATUIT !", "FREE SPIN!", "¡GIRO GRATIS!" },
	{ "Ta roue du jour t'attend : tente le 🦄 JACKPOT", "Your daily wheel is waiting: go for the 🦄 JACKPOT", "Tu ruleta del día te espera: ve por el 🦄 JACKPOT" },
	{ "TOURNER LA ROUE", "SPIN THE WHEEL", "GIRAR LA RULETA" },
	{ "Plus tard", "Later", "Más tarde" },
	{ "PASSER  ›", "SKIP  ›", "SALTAR  ›" },
	{ "PASSER LE TUTO  ›", "SKIP TUTORIAL  ›", "SALTAR TUTORIAL  ›" },
	{ "Bouton DRIFT + tourne pour glisser !", "DRIFT button + steer to slide!", "¡Botón DRIFT + gira para derrapar!" },
	{ "Maintiens SHIFT en tournant pour glisser !", "Hold SHIFT while turning to slide!", "¡Mantén SHIFT mientras giras para derrapar!" },
	{ "🎁 CE QUE TU PEUX GAGNER", "🎁 WHAT YOU CAN WIN", "🎁 LO QUE PUEDES GANAR" },
	{ "📅 SÉRIE DU JOUR · reviens chaque jour, le jour 7 est énorme", "📅 DAILY STREAK · come back every day, day 7 is huge", "📅 RACHA DIARIA · vuelve cada día, el día 7 es enorme" },
	{ "🎁 CADEAUX EN JOUANT · plus tu restes, plus c'est gros", "🎁 PLAYTIME GIFTS · the longer you stay, the bigger they get", "🎁 REGALOS POR JUGAR · cuanto más te quedas, más grandes son" },
	{ "⚡ JACKPOT DIRECT", "⚡ INSTANT JACKPOT", "⚡ JACKPOT DIRECTO" },
	{ "Tous les jours restants d'un coup : %s", "All remaining days at once: %s", "Todos los días restantes de golpe: %s" },
	{ "🏆 JOUR %d", "🏆 DAY %d", "🏆 DÍA %d" },
	-- ÉCRAN DE RECHERCHE EN LIGNE ------------------------------------------------
	{ "RECHERCHE DE JOUEURS", "SEARCHING FOR PLAYERS", "BUSCANDO JUGADORES" },
	{ "PARTIE TROUVÉE !", "MATCH FOUND!", "¡PARTIDA ENCONTRADA!" },
	{ "✕ ANNULER", "✕ CANCEL", "✕ CANCELAR" },
	{ "%d joueurs · chargement de la partie…", "%d players · loading the match…", "%d jugadores · cargando la partida…" },
	{ "%d joueur · chargement de la partie…", "%d player · loading the match…", "%d jugador · cargando la partida…" },
	{ "%d joueurs · départ dans %d s", "%d players · start in %d s", "%d jugadores · salida en %d s" },
	{ "%d joueur · départ dans %d s", "%d player · start in %d s", "%d jugador · salida en %d s" },
	{ "%d / %d joueurs · la partie va commencer !", "%d / %d players · the match is about to start!", "%d / %d jugadores · ¡la partida va a empezar!" },
	{ "%d / %d joueurs · il en faut au moins %d", "%d / %d players · at least %d needed", "%d / %d jugadores · se necesitan al menos %d" },
	{ "Astuce : un drift qui dure longtemps donne un gros BOOST", "Tip: a long drift gives a big BOOST", "Consejo: un derrape largo da un gran TURBO" },
	{ "Astuce : les fugitifs gagnent un boost d'évasion en drift", "Tip: runaways earn an escape boost by drifting", "Consejo: los fugitivos ganan un turbo de escape derrapando" },
	{ "Astuce : cache-toi derrière les boutiques, la police ne voit pas à travers les murs", "Tip: hide behind the shops, the police can't see through walls", "Consejo: escóndete detrás de las tiendas, la policía no ve a través de las paredes" },
	{ "Astuce : la police gagne de l'XP pour chaque arrestation", "Tip: the police earn XP for every arrest", "Consejo: la policía gana XP por cada arresto" },
	{ "Astuce : monte au 1er étage par le tapis roulant pour semer la police", "Tip: take the escalator to the 1st floor to lose the police", "Consejo: sube a la 1.ª planta por la escalera mecánica para despistar a la policía" },
}

-- Slogans du mur végétal / des corniches (s'ils existent dans le décor)
local SUPPLEMENTS: { { string } } = {
	{ "PROMO -50%", "SALE -50%", "OFERTA -50%" },
	{ "DESSERTS", "DESSERTS", "POSTRES" },
}
for _, l in ipairs(SUPPLEMENTS) do
	table.insert(D, l)
end

---------------------------------------------------------------------
-- MAJUSCULES avec accents (string.upper ne connaît pas « é », « ñ »…)
local ACCENTS = {
	["à"] = "À", ["â"] = "Â", ["ä"] = "Ä", ["á"] = "Á", ["ç"] = "Ç", ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë",
	["í"] = "Í", ["î"] = "Î", ["ï"] = "Ï", ["ñ"] = "Ñ", ["ó"] = "Ó", ["ô"] = "Ô", ["ö"] = "Ö", ["ú"] = "Ú", ["ù"] = "Ù",
	["û"] = "Û", ["ü"] = "Ü", ["œ"] = "Œ",
}
local function majuscules(s: string): string
	s = string.upper(s)
	for petit, grand in pairs(ACCENTS) do
		s = string.gsub(s, petit, grand)
	end
	return s
end

---------------------------------------------------------------------
-- Les tables de recherche
local INDEX = { en = 2, es = 3 }
local exact: { [string]: { string } } = {} -- texte français → ligne
local exactMaj: { [string]: { string } } = {} -- même chose en MAJUSCULES (panneaux)
local modeles: { { motif: string, ligne: { string }, longueur: number } } = {}

local function echapper(s: string): string
	return (string.gsub(s, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- « Tour %d : %s » → motif Lua « ^Tour (%-?%d+) : (.-)$ »
local function versMotif(fr: string): string?
	if not string.find(fr, "%%[%d%.]*[dsf]") then
		return nil
	end
	local morceaux = {}
	local i = 1
	while i <= #fr do
		local a, b, spec = string.find(fr, "%%[0-9]*%.?[0-9]*([dsf])", i)
		if not a then
			table.insert(morceaux, echapper(string.sub(fr, i)))
			break
		end
		table.insert(morceaux, echapper(string.sub(fr, i, a - 1)))
		if spec == "d" then
			table.insert(morceaux, "(%-?%d+)")
		elseif spec == "f" then
			table.insert(morceaux, "(%-?[%d%.]+)")
		else
			table.insert(morceaux, "(.-)")
		end
		i = b + 1
	end
	return "^" .. table.concat(morceaux) .. "$"
end

for _, ligne in ipairs(D) do
	local fr = ligne[1]
	local motif = versMotif(fr)
	if motif then
		table.insert(modeles, { motif = motif, ligne = ligne, longueur = #fr })
	else
		exact[fr] = ligne
		exactMaj[majuscules(fr)] = ligne
	end
end
-- Les modèles les plus longs d'abord (les plus précis)
table.sort(modeles, function(a, b)
	return a.longueur > b.longueur
end)

---------------------------------------------------------------------
local function remplir(format: string, valeurs: { string }): string
	if string.find(format, "{%d}") then
		return (string.gsub(format, "{(%d)}", function(n)
			return valeurs[tonumber(n)] or ""
		end))
	end
	local k = 0
	return (string.gsub(format, "%%[0-9]*%.?[0-9]*[dsf]", function()
		k += 1
		return valeurs[k] or ""
	end))
end

local traduire: (string, string, number) -> string?

local function chercher(texte: string, langue: string, profondeur: number): string?
	local col = INDEX[langue]
	local l = exact[texte]
	if l then
		return l[col]
	end
	l = exactMaj[texte]
	if l then
		return majuscules(l[col])
	end
	-- Les phrases avec des valeurs (nombres, noms)
	for _, m in ipairs(modeles) do
		local captures = { string.match(texte, m.motif) }
		if #captures > 0 then
			for i, c in ipairs(captures) do
				-- (un mot dans la valeur peut lui aussi se traduire : « MÉDAILLE OR »)
				captures[i] = if profondeur < 2 then (traduire(c, langue, profondeur + 1) or c) else c
			end
			return remplir(m.ligne[col], captures)
		end
	end
	return nil
end

traduire = function(texte: string, langue: string, profondeur: number): string?
	if texte == "" or not string.find(texte, "%a%a") then
		return nil
	end
	local r = chercher(texte, langue, profondeur)
	if r then
		return r
	end
	-- Plusieurs morceaux séparés (« A · B », lignes) : chacun à part
	for _, sep in ipairs({ "\n", "   ·   ", "  ·  ", " · ", " — " }) do
		if string.find(texte, sep, 1, true) then
			local parties = string.split(texte, sep)
			local change = false
			for i, p in ipairs(parties) do
				local t = traduire(p, langue, profondeur + 1)
				if t then
					parties[i] = t
					change = true
				end
			end
			return if change then table.concat(parties, sep) else nil
		end
	end
	-- Des emojis / espaces autour d'un texte connu
	local avant, coeur, apres = string.match(texte, "^([^%a]*)(.-)([^%a]*)$")
	if coeur and coeur ~= "" and coeur ~= texte then
		local t = chercher(coeur, langue, profondeur)
		if t then
			return avant .. t .. apres
		end
	end
	return nil
end

---------------------------------------------------------------------
local memo: { [string]: { [string]: string } } = { en = {}, es = {} }
local tailleMemo = 0

function Langue.T(texte: string, langue: string?): string
	local l = langue or Langue.Actuelle()
	if l == "fr" or type(texte) ~= "string" then
		return texte
	end
	local m = memo[l]
	local deja = m[texte]
	if deja then
		return deja
	end
	local r = traduire(texte, l, 0) or texte
	tailleMemo += 1
	if tailleMemo > 4000 then -- (textes qui changent tout le temps : chrono, vitesse…)
		memo = { en = {}, es = {} }
		m = memo[l]
		tailleMemo = 0
	end
	m[texte] = r
	return r
end

-- Langue par défaut : celle du compte Roblox, sinon le pays du joueur
local defaut: string? = nil

function Langue.Detecter(): string
	-- La langue du COMPTE ROBLOX du joueur, et rien d'autre (pas de choix dans le menu) :
	--   • français / anglais / espagnol → nos traductions faites main
	--   • toute autre langue (allemand, portugais, italien, turc, japonais…) → le jeu s'affiche
	--     en anglais et la TRADUCTION AUTOMATIQUE de Roblox le met dans la langue du joueur
	if defaut then
		return defaut
	end
	local LocalizationService = game:GetService("LocalizationService")
	local joueur = Players.LocalPlayer
	local id = LocalizationService.RobloxLocaleId
	if (id == nil or id == "") and joueur then
		id = joueur.LocaleId
	end
	local locale = string.lower(string.sub(id or "", 1, 2))
	defaut = if locale == "fr" or locale == "es" then locale else "en"
	Langue.AutreLangue = locale ~= "" and locale ~= "fr" and locale ~= "es" and locale ~= "en"
	return defaut :: string
end

function Langue.Actuelle(): string
	local joueur = Players.LocalPlayer
	local choisie = joueur and joueur:GetAttribute("Langue")
	if choisie == "fr" or choisie == "en" or choisie == "es" then
		return choisie
	end
	return defaut or "fr"
end

-- Le texte français d'origine d'un objet traduit (rempli par le script Traduction)
Langue.Sources = setmetatable({}, { __mode = "k" }) :: { [Instance]: { [string]: string } }
function Langue.Source(objet: Instance, propriete: string?): string
	local s = Langue.Sources[objet]
	local p = propriete or "Text"
	return (s and s[p]) or (objet :: any)[p]
end

return Langue
