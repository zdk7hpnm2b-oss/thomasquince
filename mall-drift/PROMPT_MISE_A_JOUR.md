# Prompt à coller dans une autre conversation (celle qui contrôle Roblox Studio)

Copie tout le bloc ci-dessous dans la conversation qui peut prendre le contrôle de ton ordinateur et de Roblox Studio.

```
Prends le contrôle de Roblox Studio sur mon ordinateur pour installer et publier la mise à jour « v2-relance » de mon jeu Golden Mall Drift. Tout le code est déjà écrit : tu n'as rien à coder, seulement à installer, régler, publier et vérifier.

OÙ EST LA MISE À JOUR
- Dépôt GitHub : zdk7hpnm2b-oss/thomasquince, branche claude/keen-meitner-7t3rd1
- Fichier du jeu prêt à ouvrir : mall-drift/GoldenMallDrift.rbxlx (il contient tous les scripts à jour)
- Code source des scripts : mall-drift/src/ (ReplicatedStorage, ServerScriptService, StarterPlayerScripts)
- Guides : mall-drift/README.md, mall-drift/PUBLICATION.md, mall-drift/RELANCE.md

CE QUE CONTIENT LA MISE À JOUR (pour que tu saches quoi vérifier)
1. Icônes : 58 icônes du Free Icon Pack v3.1, rangées DANS le jeu (module ReplicatedStorage > IconesDessin) et dessinées sur l'écran de chaque joueur (EditableImage). Avant, elles s'affichaient seulement pour moi et les autres joueurs voyaient des carrés gris ; maintenant tout le monde doit les voir. Si le dessin est refusé, l'emoji s'affiche à la place (jamais de carré gris).
2. Codes cadeaux : carte « Codes » dans le menu (colonne de droite). Codes : DRIFT (200 pièces), GOLDEN (300 pièces + 1 tour de roue), DUBAI (500 pièces), NOEL (1000 pièces + 2 tours, jusqu'au 6 janvier 2027). Une fois par joueur. Liste dans KartConfig > Config.Codes.
3. Bonus des amis : +10 % de pièces par ami présent dans le serveur, 4 au plus. Affiché sur la carte « Inviter des amis ».
4. Badges Roblox : Bienvenue, PremierDrift, Niveau5, Niveau10, Niveau20, AvecUnAmi, Code. Inactifs tant que leur numéro vaut 0 dans KartConfig > Config.Badges.
5. Titre doré « N°1 / N°2 / N°3 DE LA SEMAINE » au-dessus de la tête des 3 meilleurs du Drift Battle de la semaine.
6. Fenêtre « Nouveautés » montrée une fois aux joueurs qui reviennent (Config.Nouveautes).
7. Offres au bon moment (script StarterPlayerScripts > Offres) : pack de démarrage proposé une seule fois après 6 min de jeu ; au garage, « Il te manque X pièces » avec le pack de pièces conseillé.

ÉTAPES
1. Télécharge mall-drift/GoldenMallDrift.rbxlx depuis la branche claude/keen-meitner-7t3rd1 du dépôt (ou demande-moi de te le donner si tu n'as pas accès à GitHub), et ouvre-le dans Roblox Studio.
   ⚠️ Si mon jeu ouvert dans Studio contient des modifications faites à la main dans Studio après le 16 décembre 2026 (décor, objets…), NE LE REMPLACE PAS : demande-moi d'abord. Dans ce cas, remplace seulement les scripts un par un par ceux de mall-drift/src/ (même nom, même dossier), et ajoute les 2 nouveaux : ReplicatedStorage > IconesDessin (ModuleScript) et StarterPlayer > StarterPlayerScripts > Offres (LocalScript).
2. Fichier → Paramètres de l'expérience → Sécurité :
   - active « Accès Studio aux services d'API »
   - active « Autoriser les API Mesh / Image » (OBLIGATOIRE pour que tout le monde voie les icônes)
   - Enregistrer.
3. Test dans Studio (bouton Play) :
   - le menu affiche des icônes en image (pas des emojis, pas de carrés gris) ;
   - la carte « Codes » existe ; le code DRIFT donne 200 pièces, le même code une 2e fois répond « Tu as déjà utilisé ce code », un code inventé répond « Ce code n'existe pas » ;
   - la fenêtre Output n'affiche pas d'erreur rouge venant des scripts (copie-moi toute erreur rouge mot pour mot).
4. Publie : Fichier → Publier sur Roblox → choisis l'expérience EXISTANTE « Golden Mall Drift » (ne crée pas de nouveau jeu), création en équipe désactivée.
5. Badges : sur create.roblox.com → Golden Mall Drift → Engagement → Badges, crée les 7 badges (noms : Bienvenue, Premier drift, Niveau 5, Niveau 10, Niveau 20, Avec un ami, Code ; image : une icône du dossier mall-drift/icones/). Note chaque numéro, colle-les dans KartConfig > Config.Badges à la bonne ligne, puis republie. (Création gratuite jusqu'à 5 badges par jour : s'il en reste, fais les 2 derniers demain, ne paie pas de Robux sans me demander.)
6. Vérification en ligne : rejoins le jeu publié, et dis-moi si je dois le tester avec un deuxième compte pour confirmer que les icônes s'affichent chez les autres joueurs.

À LA FIN, dis-moi : ce qui a marché, ce qui a échoué (avec le message exact), et les numéros des badges créés. Ne dépense aucun Robux et ne change pas les prix sans me demander.
```
