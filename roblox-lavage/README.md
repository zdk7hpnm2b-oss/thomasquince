# 🧽 Car Wash — jeu Roblox

Tu laves les voitures des particuliers, chez eux. Plus la voiture est propre, meilleure est la note. Plus ta réputation monte, plus tes clients sont riches.

## ⚡ Jouer dans Studio (1 minute)

1. Télécharge **[`LavageDomicile.rbxlx`](LavageDomicile.rbxlx)**.
2. **Double-clique** dessus : Roblox Studio l'ouvre.
3. Clique sur **Play** ▶️.

Au lancement, les véhicules ont une forme simple. Les belles carrosseries les remplacent dès que Roblox a fini de les sculpter.

## 🎮 Commandes

| Action | Ordinateur | Téléphone | Manette |
|---|---|---|---|
| Choisir un client | T (ou l'ordinateur de l'atelier) | bouton vert | flèche haut |
| Maison, camion et matériel | B (ou l'établi, la borne, le panneau de la maison) | bouton bleu | Y |
| Laver | maintenir le clic gauche | bouton LAVER | R2 |
| Parler au client | T | toucher « Parler » | croix haut |
| Sortir ou ranger l'échelle | E | bouton orange | X |
| Intérieur : prendre le kit, entrer dans la voiture, en sortir | E | bouton orange | X |
| Dans la voiture : passer à l'avant ou à l'arrière | C | bouton bleu | B |
| Prendre un objet du camion | viser et cliquer | toucher | viser et R2 |
| Étape suivante (dès 60 %) | F | bouton vert | flèche droite |
| +100 000 $ et 3 coffrets de chaque formule (test, Studio seulement) | G | | |
| Abandonner et rentrer | R | bouton gris | |

## 🔧 Modifier le jeu

Tous les réglages (quartiers, voitures, prix, XP, sons, textes) sont dans `src/ReplicatedStorage/Config.luau`.
Pour refabriquer le fichier Studio :

    python3 outils/make_place.py src LavageDomicile.rbxlx

| Fichier | Rôle |
|---|---|
| `Config.luau` | Réglages |
| `Carrosseries.luau` | Formes des véhicules, fabriquées par `outils/carrosseries.py` |
| `Atelier.luau` | Sculpte les véhicules et leurs roues |
| `Village.luau` | Le village : maisons, commerces, placettes, mobilier |
| `Lieux.luau` | Dubaï, la campagne, la grande ville, la montagne, et la maison de chaque client tirée au hasard |
| `Ambiance.client.luau` | La lumière, la brume et la neige selon le lieu |
| `Personnages.luau` | Fabrique les clients et les habitants |
| `Vie.client.luau` | Anime passants, chiens, voitures et discussions autour du joueur |
| `Lavage.luau` | Physique du lavage : boue, mousse qui coule, eau, force des outils |
| `Cabine.luau` | L'intérieur des voitures : sièges, tableau de bord, miettes, taches, poussière |
| `Objets.luau` | Le matériel en 3D à chaque niveau (atelier et boutique) |
| `Images.luau` | Icônes et photos 3D de l'écran |
| `Icones.luau` | Icônes, fabriquées par `outils/icones.py` |
| `Quartier.luau` | Quartier de luxe du lobby : villas, plage, mer, gratte-ciel, cabanon de plage, boulevard |
| `Horizon.luau` | Prolonge le village, la ville et la mer jusqu'à l'horizon |
| `Guide.luau` | Conseils des premières minutes et message de sauvegarde |
| `Langue.luau` | Choisit la langue du joueur ; toutes les phrases en anglais |
| `Langues.luau` | Les phrases en espagnol, portugais, allemand et italien |
| `Figer.luau` | Libère la mémoire des icônes et des formes une fois dessinées |
| `Traduction.client.luau` | Traduit les textes sur l'écran de chaque joueur |
| `Garage.luau` | Le garage du joueur : 6 niveaux, voitures exposées, pont, néons, étages vitrés, voiture en or |
| `Decor.luau` | Maison du joueur (6 niveaux), atelier, camion équipé, maisons, clients |
| `Bonus.luau` | Missions du jour, codes cadeaux, cadeaux de présence, amis, badge, Argent x2, pack de départ |
| `Employes.luau` | Employés : prix, caisse, une place par niveau de garage (réglages : `C.EMPLOYES` dans Config) |
| `Bonus.client.luau` | Bouton et panneau « Bonus » |
| `Ecran.luau` | Taille et place de l'affichage sur téléphone, tablette et ordinateur |
| `Sauvegarde.luau` | Une seule partie ouverte par joueur : un ancien serveur ne peut pas écraser la nouvelle |
| `Serveur.server.luau` | Clients, lavage, notes, niveaux, argent, sauvegarde |
| `Joueur.client.luau` | Écran, outil en main, effets, sons, caméra |

## 💎 Les produits en Robux

Les 5 produits sont créés sur create.roblox.com et branchés dans `C.Packs` et `C.Formules` (`Config.luau`) : Small Cash Pack (49), Big Cash Pack (249), Cash Vault (799), 10 Prestige Kits (499), 10 Diamond Kits (1 199). Pour changer un prix, fais-le sur create.roblox.com : le jeu l'affiche tout seul.

## 🎁 Les bonus
- **3 missions par jour** et un coffre du jour quand elles sont faites (`C.MissionsJour`).
- **Cadeaux de présence** : un compte à rebours, 5 cadeaux par jour, de plus en plus gros (`C.Presence`).
- **Codes** : FOAM, SHINE, DUBAI, XMAS (jusqu'au 6 janvier 2027). La liste est en haut de `Bonus.luau`.
- **Amis** : +10 % d'argent par ami présent, 4 au plus (`C.AMIS`), et un bouton pour inviter.
- **Badge** au-dessus de la tête, vu par les autres joueurs (`C.Titres`).
- **Argent x2** (pass, `C.PASS`) et **pack de départ** (produit, `C.DEPART`) : invisibles en jeu tant que leur numéro vaut 0.
- **Deux propositions**, montrées une seule fois chacune : inviter un ami (après la première voiture à 5 étoiles) et le pack de départ (après 2 voitures). Dans l'atelier, le plus petit pack de pièces qui suffit s'entoure d'or quand il manque de l'argent.
- **Statistiques** : les premiers pas des nouveaux joueurs, et d'où vient et où part l'argent du jeu (`B.compta`), sur create.roblox.com → Statistiques.
- **Nouveau joueur** : après l'histoire, une visite de 17 secondes montre le garage (`G.VISITE` dans `Guide.luau`), puis sa première voiture démarre toute seule. Le guide s'arrête après cette première voiture.
- **Chez le client** : rien dans les mains tant qu'on ne lui a pas parlé ; l'outil arrive ensuite.

## 📖 Album, style, coup de main et options (touche K)

- **Album** : chaque modèle lavé (3 étoiles minimum) y entre. Voitures rares et événement du Nouvel An : `C.Rares` (chance, paye, date de fin).
- **Classement de la semaine** : remis à zéro le lundi à 0 h (heure universelle). Les 3 premiers ont une ligne en or au-dessus de la tête.
- **Style du camion** : `C.Styles` (autocollants, mousses, néons). Pack VIP en Robux : `C.STYLE`, caché en jeu tant que son numéro vaut 0.
- **Coup de main** : aller chez un joueur qui travaille et avancer son lavage. Réglages : `C.AIDE`.
- **Options** : volumes, vitesse de la caméra, graphismes légers.
- **Badges** : crée-les sur create.roblox.com, puis colle les numéros dans `C.BADGES`.
- **L'histoire du début** (5 scènes, 20 secondes, première partie seulement, à revoir dans Album > Options) : `Intro.luau`.
- **Le trajet** : `Trajet.luau`, la petite scène du camion (les portes se ferment, il roule, on arrive). **Le client** sort de chez lui, rentre et revient dire merci : `Vie.client.luau`. **Les flèches** de la première voiture : `Guide.luau`.
- **Le final** avant/après de chaque lavage : `Final.luau`. Mousse et boue en 3D : `Matiere.luau` (même autorisation « Mesh / Image APIs » que les icônes ; sans elle, formes simples).

## 📱 Le téléphone
LAVER est placé à gauche du bouton de saut de Roblox, et se cale sur sa vraie position. En gardant le doigt dessus, on peut le glisser pour viser. Les menus trop hauts glissent au doigt.

## 🎲 Les missions

Chaque client demande autre chose, tiré au hasard : jantes seulement, coup d'aspirateur, taches sur les sièges, séchage après la pluie, rinçage et séchage (rapides) ; lavage express, intérieur seul, extérieur complet (moyens) ; extérieur + intérieur (long). Le joueur a toujours le choix entre trois missions différentes, dont une rapide et une plus longue. Réglages : `C.Missions` (`Config.luau`).

## 🗺️ Les lieux

Les trois clients proposés habitent trois lieux différents, et jamais celui d'où l'on revient : campagne, village, grande ville, montagne, Dubaï (à partir du niveau 6). Plus le lieu est luxueux, plus la voiture l'est. La maison (murs, toit, volets, taille) et le jardin sont tirés au hasard à chaque client. Tout se règle dans `C.Lieux` (`Config.luau`) : `luxe`, `des` et `jusqua` (premier et dernier quartier, de 1 à 6), heure, couleurs.

## 👋 Les premières minutes et la sauvegarde

- Un nouveau joueur est guidé par une bulle en bas de l'écran jusqu'à son premier achat. Textes : `Guide.luau`.
- Une fois le jeu publié, Roblox compte les premiers pas des nouveaux joueurs (premier client, première voiture, premier achat). Tu vois où ils abandonnent dans les statistiques du jeu, sur create.roblox.com.
- Si la sauvegarde échoue, le jeu réessaie et prévient le joueur. Si une partie n'a pas pu être lue, elle n'est jamais écrasée et les achats en Robux sont bloqués.

## 🌍 Les langues

Le jeu suit la langue du **compte Roblox** de chaque joueur : français, anglais, espagnol, portugais, allemand ou italien. Pour toutes les autres langues, il s'affiche en anglais et Roblox peut le traduire (page « Localization » de create.roblox.com, langue source : anglais). Pour tester une langue : `C.LANGUE = "es"` tout en haut de `Config.luau`, puis remets `nil`. Si tu ajoutes un texte français, ajoute sa traduction dans `Langue.luau` et `Langues.luau`. Le nom et la description du jeu dans chaque langue sont dans `page/descriptions.md`.

## 💺 L'intérieur et les formules

- Pour l'intérieur : on parle au client (il a les clés), on prend le kit posé derrière le camion, puis on entre dans la voiture. On peut en sortir et y revenir quand on veut, le travail fait est gardé.
- **Prestige** et **Diamant** : tout est nettoyé, puis la peinture est lustrée. Le client paye 2 ou 3 fois plus. Chaque voiture terminée utilise 1 coffret, acheté en Robux.
- Le classement ne compte pas ce supplément : il reste juste pour tout le monde.

## 🔊 Les sons

Tous viennent de la bibliothèque gratuite de Roblox. Bruits courts : `C.Sons`. Bruits continus (jet, mousse, aspirateur, rue, mer) : `C.Boucles`, avec leur volume.
Les bruits de main (gant, tissu) suivent le geste, et `aigu` retire du souffle.

## 🚀 Publier

1. **Fichier → Publier sur Roblox** → *Créer une nouvelle expérience*. ⚠️ Ne choisis pas un jeu existant : il serait remplacé.
2. **Paramètres du jeu → Sécurité** → active l'accès Studio aux services d'API (sauvegardes).
3. **Paramètres du jeu → Places** → **8 joueurs maximum** (il y a 8 terrains).
4. Laisse le jeu en **Privé** jusqu'à la fin des tests.
5. **Icônes** : dans le jeu publié, elles ont besoin de l'autorisation « Mesh / Image APIs » (Paramètres du jeu → Sécurité). Sans elle, le jeu affiche des emojis à la place. Autre solution : importe les images du pack sur create.roblox.com et colle leurs numéros dans `C.ImagesIcones` (`Config.luau`).

## 🚚 À l'arrière du camion

Chaque joueur clique sur les objets de **son** camion : 5 mousses, 5 buses, 10 peintures et une tablette pour la boutique. Réglages : `C.Buses` et `C.Peintures` (`Config.luau`).

## 🗣️ Les clients

Chaque client a un caractère (cool, maniaque, pressé, influenceur, collectionneur, bavard) et 1 à 3 demandes. On va lui parler, on coche ses demandes pendant le lavage, il inspecte à la fin. Chaque demande respectée augmente la paye, mais seulement si on lui a parlé.

Tout se règle dans `Config.luau` : `C.Caracteres` (phrases, nombre de demandes, bonus), `C.Demandes`, `C.TEMPS_PRESSE`, `C.DEFI` (le défi : +30 % si tout est respecté, rien à perdre), `C.SERIE` (5 étoiles d'affilée), `C.VIP` et `C.CADEAU` (cadeau du jour).

## 🏘️ La vie du village

Les habitants sont animés sur l'écran de chaque joueur, seulement autour de lui. Si le jeu rame, baisse `C.VIE` dans `Config.luau` (nombre de passants et de voitures).

## 🏆 Classement et prix

- Le garage et la maison s'améliorent séparément : prix dans `C.Prix`, bonus d'argent du garage dans `C.BONUS_GARAGE`.
- Bouton « Tout de suite » : le joueur achète en Robux le plus petit pack de `C.Packs` qui suffit, puis l'article est pris tout seul. Un pack avec `id = 0` est caché.
- Le panneau devant chaque maison classe les joueurs selon l'argent **gagné en lavant** (jamais l'argent acheté en Robux).
- Tous les prix sont dans `C.Prix` (`Config.luau`). Réglage actuel : environ 15 heures de jeu pour le palace (estimation).

## 🙏 Crédits

Icônes : *Free Icon Pack* de [@gvesster](https://linktr.ee/gvesster), utilisées dans le jeu selon sa licence. Ne pas les revendre ni les redistribuer comme pack.
- **Musique de l'histoire du début** : « Sunny Pop » (Kosinus, APM Music), bibliothèque audio de Roblox, à n'utiliser que dans Roblox.
